@testable import ClientSecurity
import Foundation
import PlatformServices
import XCTest

final class ClientStorageTests: XCTestCase {
    private let root = FileManager.default.temporaryDirectory.appendingPathComponent("client-storage-" + UUID().uuidString)
    private var file: URL { root.appendingPathComponent("storage.key") }
    private var warnings: [String] = []

    override func setUpWithError() throws {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: root)
    }

    private func vault(_ secrets: PlatformSecrets?, root: URL? = nil) throws -> ClientVault {
        try ClientVault(root: (root ?? self.root).path, secrets: secrets, warn: { self.warnings.append($0) }, rounds: 2)
    }

    private func load(_ secrets: PlatformSecrets?, root: URL? = nil) throws -> ClientStorageKey {
        let made = try vault(secrets, root: root)
        return try XCTUnwrap(made.key)
    }

    func testANewKeyLivesOnlyInTheKeyring() throws {
        let keyring = Keyring(), made = try load(keyring)
        XCTAssertEqual(try load(keyring), made)
        XCTAssertEqual(keyring.kept.count, 1)
        XCTAssertThrowsError(try load(Keyring()))
        XCTAssertThrowsError(try load(nil))
        XCTAssertNil(try? JSONDecoder().decode(ClientStorageKey.self, from: Data(contentsOf: file)))
        XCTAssertEqual(warnings, [])
    }

    func testFoldersHaveTheirOwnKeys() throws {
        let keyring = Keyring(), other = root.appendingPathComponent("other")
        try FileManager.default.createDirectory(at: other, withIntermediateDirectories: true)
        let first = try load(keyring), second = try load(keyring, root: other)
        XCTAssertNotEqual(first, second)
        XCTAssertEqual(try load(keyring), first)
        XCTAssertEqual(try load(keyring, root: other), second)
    }

    func testAPlainKeyMovesToTheKeyring() throws {
        let plain = try load(nil), keyring = Keyring()
        XCTAssertEqual(try load(nil), plain)
        XCTAssertEqual(try load(keyring), plain)
        XCTAssertThrowsError(try load(nil))
        XCTAssertEqual(try load(keyring), plain)
        XCTAssertEqual(keyring.kept.count, 1)
    }

    func testAPlainKeyStaysWhenTheKeyringDoesNotTakeIt() throws {
        let plain = try load(nil), before = try Data(contentsOf: file)
        for error in [PlatformSecretsError.unavailable, .cancelled, .failed] {
            XCTAssertEqual(try load(Keyring(error)), plain)
        }
        let forgetful = Keyring()
        forgetful.forgets = true
        XCTAssertEqual(try load(forgetful), plain)
        XCTAssertEqual(try Data(contentsOf: file), before)
        XCTAssertEqual(warnings.count, 4)
    }

    func testWithoutAKeyringANewKeyIsAFileWithAWarning() throws {
        let made = try load(UnavailableSecrets())
        XCTAssertEqual(warnings.count, 1)
        XCTAssertEqual(try load(nil), made)
    }

    func testALockedKeyringMakesNoKey() throws {
        XCTAssertThrowsError(try load(Keyring(.cancelled)))
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
    }

    func testAMissingOrSilentKeyringNeverReplacesTheKey() throws {
        let keyring = Keyring(), made = try load(keyring), before = try Data(contentsOf: file)
        for other in [Keyring(), Keyring(.cancelled), Keyring(.unavailable), Keyring(.failed)] {
            XCTAssertThrowsError(try load(other))
            XCTAssertEqual(other.kept, [:])
        }
        XCTAssertEqual(try Data(contentsOf: file), before)
        XCTAssertEqual(try load(keyring), made)
    }

    func testThePasscodeSealsTheKeyInTheSameEntry() throws {
        let keyring = Keyring(), first = try vault(keyring), key = try XCTUnwrap(first.key), entry = keyring.kept.keys, named = try Data(contentsOf: file)
        try first.enable("right")
        XCTAssertEqual(keyring.kept.keys, entry)
        XCTAssertFalse(keyring.kept.values.contains { $0.range(of: key.key.base64EncodedData()) != nil })
        let second = try vault(keyring)
        XCTAssertNil(second.key)
        XCTAssertEqual(try second.disable("right"), .accepted)
        XCTAssertEqual(keyring.kept.keys, entry)
        XCTAssertEqual(try load(keyring), key)
        XCTAssertEqual(try Data(contentsOf: file), named)
    }

    func testAPasscodeIsSetChangedAndTurnedOffInTheKeyring() throws {
        let keyring = Keyring(), key = try load(keyring), named = try Data(contentsOf: file)
        try vault(keyring).enable("first")
        XCTAssertEqual(try vault(keyring).change("first", to: "second"), .accepted)
        let changed = try vault(keyring)
        XCTAssertEqual(changed.unlock("first"), .rejected)
        XCTAssertEqual(changed.unlock("second"), .accepted)
        XCTAssertEqual(changed.key, key)
        XCTAssertEqual(try vault(keyring).disable("second"), .accepted)
        XCTAssertEqual(try load(keyring), key)
        XCTAssertEqual(keyring.kept.count, 1)
        XCTAssertEqual(try Data(contentsOf: file), named)
        XCTAssertEqual(warnings, [])
    }

    func testAKeyringThatRefusesAReplaceKeepsWhatItHas() throws {
        let refusals: [(Keyring) -> Void] = [{ $0.error = .cancelled }, { $0.error = .failed }, { $0.refuses = true }, { $0.garbles = true }]
        for refuse in refusals {
            let keyring = Keyring(), folder = root.appendingPathComponent(UUID().uuidString), made = try vault(keyring, root: folder), key = made.key
            func whileRefusing(_ work: () throws -> Void) {
                let before = keyring.kept
                refuse(keyring)
                XCTAssertThrowsError(try work())
                (keyring.error, keyring.refuses, keyring.garbles) = (nil, false, false)
                XCTAssertEqual(keyring.kept, before)
            }
            whileRefusing { try made.enable("first") }
            XCTAssertNil(made.passcode)
            XCTAssertEqual(try load(keyring, root: folder), key)
            try made.enable("first")
            let id = made.passcode
            whileRefusing { _ = try made.change("first", to: "second") }
            whileRefusing { _ = try made.disable("first") }
            XCTAssertEqual(made.passcode, id)
            let next = try vault(keyring, root: folder)
            XCTAssertEqual(next.unlock("first"), .accepted)
            XCTAssertEqual(next.key, key)
        }
    }

    func testAReplaceThatWasOnlyNotConfirmedCounts() throws {
        let keyring = Keyring(), made = try vault(keyring), key = made.key
        keyring.isMute = true
        try made.enable("right")
        XCTAssertEqual(warnings.count, 1)
        let next = try vault(keyring)
        XCTAssertEqual(next.unlock("right"), .accepted)
        XCTAssertEqual(next.key, key)
    }

    func testASealedFileMovesToTheKeyring() throws {
        let plain = try vault(nil), key = plain.key, keyring = Keyring()
        try plain.enable("right")
        let moved = try vault(keyring)
        XCTAssertNil(moved.key)
        XCTAssertEqual(moved.passcode, plain.passcode)
        XCTAssertEqual(keyring.kept.count, 1)
        XCTAssertThrowsError(try vault(nil))
        XCTAssertEqual(moved.unlock("right"), .accepted)
        XCTAssertEqual(moved.key, key)
        XCTAssertEqual(try vault(keyring).disable("right"), .accepted)
        XCTAssertEqual(try load(keyring), key)
    }

    func testASealedFileStaysWhenTheKeyringDoesNotTakeIt() throws {
        let plain = try vault(nil), key = plain.key
        try plain.enable("right")
        let before = try Data(contentsOf: file), forgetful = Keyring()
        forgetful.forgets = true
        for keyring in [Keyring(.unavailable), Keyring(.cancelled), Keyring(.failed), forgetful] {
            let made = try vault(keyring)
            XCTAssertEqual(made.unlock("right"), .accepted)
            XCTAssertEqual(made.key, key)
            XCTAssertEqual(try Data(contentsOf: file), before)
        }
        XCTAssertEqual(warnings.count, 4)
        let last = try vault(forgetful)
        XCTAssertEqual(try last.disable("right"), .accepted)
        XCTAssertEqual(try load(nil), key)
    }

    func testAKeyringThatDoesNotAnswerStopsTheStartWithOrWithoutAPasscode() throws {
        let keyring = Keyring(), made = try vault(keyring)
        for passcode in [nil, "right"] {
            if let passcode { try made.enable(passcode) }
            for (error, text) in [(.cancelled, "keyring is locked"), (.unavailable, "doesn't answer"), (.failed, "doesn't answer")] as [(PlatformSecretsError, String)] {
                keyring.error = error
                XCTAssertThrowsError(try vault(keyring)) { XCTAssertTrue("\($0)".contains(text), "\($0)") }
            }
            keyring.error = nil
            XCTAssertThrowsError(try vault(Keyring())) { XCTAssertTrue("\($0)".contains("no longer has"), "\($0)") }
        }
    }

    func testAnInterruptedChangeNeverLosesTheKey() throws {
        let changes: [(from: String?, to: String?, change: (ClientVault) throws -> Void)] = [
            (nil, "new", { try $0.enable("new") }), ("old", "new", { _ = try $0.change("old", to: "new") }), ("old", nil, { _ = try $0.disable("old") }),
        ]
        for (from, to, change) in changes {
            for calls in 0 ... 4 {
                let folder = root.appendingPathComponent(UUID().uuidString), keyring = Keyring(), made = try vault(keyring, root: folder), key = made.key
                if let from { try made.enable(from) }
                keyring.left = calls
                try? change(made)
                keyring.left = nil
                let next = try vault(keyring, root: folder)
                if next.passcode != nil { XCTAssertTrue([from, to].compactMap { $0 }.contains { next.unlock($0) == .accepted }, "\(calls)") } else { XCTAssertTrue(from == nil || to == nil) }
                XCTAssertEqual(next.key, key, "\(calls)")
            }
        }
    }

    func testAnInterruptedMoveNeverLosesTheKey() throws {
        for passcode in [nil, "right"] {
            for calls in 0 ... 3 {
                let folder = root.appendingPathComponent(UUID().uuidString), plain = try vault(nil, root: folder), key = plain.key, keyring = Keyring()
                if let passcode { try plain.enable(passcode) }
                keyring.left = calls
                _ = try? vault(keyring, root: folder)
                keyring.left = nil
                let next = try vault(keyring, root: folder)
                if let passcode { XCTAssertEqual(next.unlock(passcode), .accepted) }
                XCTAssertEqual(next.key, key, "\(calls)")
            }
        }
    }

    func testErasingRemovesTheEntry() throws {
        let keyring = Keyring(), made = try vault(keyring), other = try vault(keyring, root: root.appendingPathComponent("other"))
        try made.enable("right")
        try ClientEraser.begin(made)
        XCTAssertEqual(keyring.kept.count, 1)
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
        try ClientEraser.finish(root.path, secrets: keyring)
        XCTAssertNotEqual(try load(keyring), made.key)
        XCTAssertEqual(try load(keyring, root: root.appendingPathComponent("other")), other.key)
    }

    func testAKeyringThatDoesNotRemoveTheEntryStopsTheErase() throws {
        let keyring = Keyring(), made = try vault(keyring), key = made.key
        try made.enable("right")
        for error in [PlatformSecretsError.cancelled, .unavailable, .failed] {
            keyring.error = error
            XCTAssertThrowsError(try ClientEraser.begin(made))
            keyring.error = nil
            XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: root.path), ["storage.key"])
        }
        try ClientEraser.finish(root.path, secrets: keyring)
        let next = try vault(keyring)
        XCTAssertEqual(next.unlock("right"), .accepted)
        XCTAssertEqual(next.key, key)
    }

    func testAnInterruptedEraseIsFinishedWithTheEntry() throws {
        let keyring = Keyring(), made = try vault(keyring), marker = root.appendingPathComponent(ClientEraser.marker), data = root.appendingPathComponent("accounts-metadata")
        try made.enable("right")
        try FileManager.default.createDirectory(at: data, withIntermediateDirectories: true)
        try Data("1".utf8).write(to: marker)
        for error in [PlatformSecretsError.cancelled, .unavailable] {
            XCTAssertThrowsError(try ClientEraser.finish(root.path, secrets: Keyring(error)))
            XCTAssertFalse(FileManager.default.fileExists(atPath: data.path))
            XCTAssertTrue(FileManager.default.fileExists(atPath: marker.path))
        }
        XCTAssertEqual(keyring.kept.count, 1)
        try ClientEraser.finish(root.path, secrets: keyring)
        XCTAssertEqual(keyring.kept, [:])
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: root.path), [])
    }
}

private final class Keyring: PlatformSecrets {
    var kept: [String: Data] = [:]
    var error: PlatformSecretsError?
    var left: Int?
    var forgets = false, refuses = false, garbles = false, isMute = false

    init(_ error: PlatformSecretsError? = nil) { self.error = error }

    private func answer() throws {
        if let error { throw error }
        guard let left else { return }
        guard left > 0 else { throw PlatformSecretsError.unavailable }
        self.left = left - 1
    }

    func accounts(service: String) throws -> [String] {
        try answer()
        return kept.keys.filter { $0.hasPrefix(service + "/") }.map { String($0.dropFirst(service.count + 1)) }
    }

    func read(service: String, account: String) throws -> Data? {
        try answer()
        return kept[service + "/" + account]
    }

    func add(_ secret: Data, service: String, account: String) throws {
        try answer()
        if !forgets { kept[service + "/" + account] = secret }
    }

    func replace(_ secret: Data, service: String, account: String) throws -> Bool {
        try answer()
        guard !refuses, kept[service + "/" + account] != nil else { return false }
        kept[service + "/" + account] = garbles ? Data(secret.dropLast()) : secret
        garbles = false
        if isMute { throw PlatformSecretsError.failed }
        return true
    }

    func remove(service: String, account: String) throws {
        try answer()
        kept[service + "/" + account] = nil
    }
}
