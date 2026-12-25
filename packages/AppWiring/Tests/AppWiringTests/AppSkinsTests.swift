import AppWiring
import ContentDigest
import Foundation
import InAppSettings
import InputDataUI
import LoomCompilerServer
import LoomCompilerXPC
import LoomCore
import LoomTelegram
import LoomUI
import PlatformServices
import Postbox
@testable import SettingsUI
import SwiftSignalKit
import TelegramCore
import TelegramTheme
import ThemeSettings
import XCTest

final class AppSkinsTests: AppThemeTestCase {
    private let key = Ed25519.SigningKey()
    private let saved = (TelegramSkins.officialBundle, TelegramSkins.requiresSignature)
    private var archive: URL { root.appendingPathComponent("Official/OfficialSkins/square.tgskin") }

    override func setUpWithError() throws {
        try super.setUpWithError()
        setenv("TG_ISOLATED_PROFILE", profile, 1)
        try FileManager.default.createDirectory(at: archive.deletingLastPathComponent(), withIntermediateDirectories: true)
        let files = [
            "manifest.json": ##"{"formatVersion": 2, "id": "square", "name": "Square", "author": "Telegram", "platform": "macos", "version": "1.0.0", "minimumBuild": 0, "maximumBuild": 99999999, "minimumLoom": 9, "maximumLoom": 10}"##,
            "style.json": ##"{"tokens": {"cardCornerRadius": 3}, "palette": {"day": {"accent": "#123456"}, "night": {"accent": "#654321"}}}"##,
        ]
        try LoomSkinFolder.data(LoomSkinFolder.package(files)).write(to: archive)
        TelegramSkins.officialBundle = try XCTUnwrap(Bundle(url: root.appendingPathComponent("Official")))
    }

    override func tearDownWithError() throws {
        launched().choose("builtin")
        LoomScreenResolver.activeSkin = nil
        (TelegramSkins.officialBundle, TelegramSkins.requiresSignature) = saved
        for name in ["selected", "installed"] { UserDefaults.standard.removeObject(forKey: "Telegram.Skins." + profile + "." + name) }
        unsetenv("TG_ISOLATED_PROFILE")
        try super.tearDownWithError()
    }

    private func sign(_ content: Data? = nil, by signer: Ed25519.SigningKey? = nil) throws {
        let signed = try Data("Telegram macOS Official Skin v1\0".utf8) + (content ?? Data(contentsOf: archive))
        try (signer ?? key).signature(for: signed).write(to: archive.appendingPathExtension("sig"))
    }

    private func stamp(key: String?, abi: String? = "abi") -> AppStamp {
        AppStamp(["SUPublicEDKey": key, "TGLoomABI": abi, "TGLoomFlavour": "beta", "CFBundleVersion": "100"].compactMapValues { $0 })
    }

    private func launched(_ stamp: AppStamp = AppStamp([:])) -> TelegramSkins {
        let skins = TelegramSkins(), service = HeadlessIsolatedHelpers.service(.loomCompile) { request, _ in LoomCompileService.answer(request) }
        skins.compiler = LoomCompilerClient { service }
        AppSkins.install(skins, resolver: LoomScreenResolver(directory: stamp.customizations(in: root), prelude: LoomPrelude.telegram, requireSignatures: true), stamp: stamp,
                         makeImage: { LoomPixelImage(width: $0, height: $1, bytesPerRow: $0 * 4, pixels: [UInt8]($2)) }) { Ed25519.isValidSignature($1, for: $0, publicKey: $2) }
        skins.launch()
        return skins
    }

    private func chosen(_ stamp: AppStamp, _ id: String = "square", in given: TelegramSkins? = nil) -> (skins: TelegramSkins, catalog: Value) {
        let skins = given ?? launched(stamp), listed = expectation(description: "listed"), settled = expectation(description: "settled")
        var catalog = Value.null, stage = 0
        let stop = skins.observeCatalog { value in
            catalog = value
            guard case let .record(fields) = value, fields["busy"] == .bool(false) else { return }
            if stage == 0 { stage = 1; listed.fulfill() } else if stage == 2 { stage = 3; settled.fulfill() }
        }
        wait(for: [listed], timeout: 60)
        stage = 2
        skins.choose(id)
        if stage == 2, case let .record(fields) = catalog, fields["busy"] == .bool(false) { stage = 3; settled.fulfill() }
        wait(for: [settled], timeout: 60)
        stop()
        return (skins, catalog)
    }

    private func waitForAccent(_ matches: @escaping (String) -> Bool) {
        let shown = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in matches(theme.colors.accent.hexString) }, object: nil)
        wait(for: [shown], timeout: 30)
    }

    func testAChosenSkinRestylesTheAppAndIsThereAfterARestart() throws {
        try sign()
        let stamp = self.stamp(key: key.publicKey.base64EncodedString()), manager = accounts()
        let first = launched(stamp), firstTheme = follow(manager, first)
        XCTAssertNotEqual(theme.colors.accent.hexString, "#123456")
        XCTAssertEqual(chosen(stamp, in: first).skins.selected?.manifest.id, "square")
        waitForAccent { $0 == "#123456" }
        XCTAssertEqual(LoomSkinHost.tokens["cardCornerRadius"], 3)
        firstTheme.dispose()
        setDefaultTheme()

        let second = launched(stamp)
        XCTAssertEqual(second.selected?.manifest.id, "square")
        let secondTheme = follow(manager, second)
        defer { secondTheme.dispose() }
        XCTAssertEqual(theme.colors.accent.hexString, "#123456")
        _ = chosen(stamp, "builtin", in: second)
        waitForAccent { $0 != "#123456" }
        XCTAssertNil(launched(stamp).selected)
    }

    func testAWrongSignatureOrADamagedFileIsRefused() throws {
        let stamp = self.stamp(key: key.publicKey.base64EncodedString()), signature = archive.appendingPathExtension("sig")
        XCTAssertNil(chosen(stamp).skins.selected, "no signature in a stamped build")
        try sign(by: Ed25519.SigningKey())
        XCTAssertNil(chosen(stamp).skins.selected, "another key")
        try sign()
        var bytes = try Data(contentsOf: archive)
        bytes[bytes.count / 2] ^= 1
        try bytes.write(to: archive)
        XCTAssertNil(chosen(stamp).skins.selected, "a damaged file")
        try Data(contentsOf: signature).prefix(63).write(to: signature)
        XCTAssertNil(chosen(stamp).skins.selected, "a short signature")
    }

    func testWithoutAKeyASignedSkinIsNotLoaded() throws {
        try sign()
        for key in [nil, "", "short", Data(count: 31).base64EncodedString()] { XCTAssertNil(chosen(stamp(key: key, abi: nil)).skins.selected) }
    }

    func testOnlyABuildWithoutAnABITakesABundledSkinWithoutASignature() throws {
        XCTAssertEqual(chosen(AppStamp([:])).skins.selected?.manifest.id, "square")
        XCTAssertNil(chosen(stamp(key: nil)).skins.selected)
        TelegramSkins.requiresSignature = false
        let bytes = try Data(contentsOf: archive)
        try bytes.prefix(bytes.count / 2).write(to: archive)
        XCTAssertNil(chosen(AppStamp([:])).skins.selected, "a cut file")
    }

    func testTheStampNamesTheBuildAndItsFolder() {
        XCTAssertEqual(stamp(key: nil).launch, "abi")
        XCTAssertTrue(AppStamp([:]).launch.hasPrefix("unstamped-"))
        XCTAssertNotEqual(AppStamp([:], programs: [archive.path]).launch, AppStamp([:], programs: []).launch)
        XCTAssertEqual(stamp(key: nil).customizations(in: root).lastPathComponent, "beta")
        for flavour in ["", "../beta", "be ta"] { XCTAssertEqual(AppStamp(["TGLoomFlavour": flavour]).customizations(in: root).lastPathComponent, "app") }
    }
}
