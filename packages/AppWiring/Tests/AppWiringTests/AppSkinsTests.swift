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

final class AppSkinsTests: WiringTestCase {
    private let key = Ed25519.SigningKey(), profile = "app-skins-" + UUID().uuidString.prefix(8).lowercased()
    private var root = URL(fileURLWithPath: "/")
    private let saved = (TelegramSkins.officialBundle, TelegramSkins.acceptsImports)
    private var archive: URL { root.appendingPathComponent("Official/OfficialSkins/square.tgskin") }

    override func setUpWithError() throws {
        root = try folder()
        setenv("TG_ISOLATED_PROFILE", profile, 1)
        try FileManager.default.createDirectory(at: archive.deletingLastPathComponent(), withIntermediateDirectories: true)
        let files = [
            "manifest.json": ##"{"formatVersion": 2, "id": "square", "name": "Square", "author": "Telegram", "platform": "macos", "version": "1.0.0", "minimumBuild": 0, "maximumBuild": 99999999, "minimumLoom": 9, "maximumLoom": 10}"##,
            "style.json": ##"{"tokens": {"cardCornerRadius": 3}, "palette": {"day": {"accent": "#123456"}, "night": {"accent": "#654321"}}}"##,
        ]
        try LoomSkinFolder.data(LoomSkinFolder.package(files)).write(to: archive)
        TelegramSkins.officialBundle = try XCTUnwrap(Bundle(url: root.appendingPathComponent("Official")))
    }

    override func tearDown() {
        launched().choose("builtin")
        LoomScreenResolver.activeSkin = nil
        (TelegramSkins.officialBundle, TelegramSkins.acceptsImports) = saved
        for name in ["selected", "installed"] { UserDefaults.settings.removeObject(forKey: "Telegram.Skins." + profile + "." + name) }
        unsetenv("TG_ISOLATED_PROFILE")
        super.tearDown()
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

    func testAChosenSkinRestylesTheAppAndIsThereAfterARestart() throws {
        try sign()
        let stamp = self.stamp(key: key.publicKey.base64EncodedString()), manager = try OfflineAccount.open(at: root.path, in: self).manager
        let first = launched(stamp), firstTheme = follow(manager, first)
        XCTAssertNotEqual(theme.colors.accent.hexString, "#123456")
        XCTAssertEqual(chosen(stamp, in: first).skins.selected?.manifest.id, "square")
        waitUntil("the app takes the colors of the skin") { theme.colors.accent.hexString == "#123456" }
        XCTAssertEqual(LoomSkinHost.tokens["cardCornerRadius"], 3)
        firstTheme.dispose()
        setDefaultTheme()

        let second = launched(stamp)
        XCTAssertEqual(second.selected?.manifest.id, "square")
        let secondTheme = follow(manager, second)
        defer { secondTheme.dispose() }
        XCTAssertEqual(theme.colors.accent.hexString, "#123456")
        _ = chosen(stamp, "builtin", in: second)
        waitUntil("the app gets its own colors back") { theme.colors.accent.hexString != "#123456" }
        XCTAssertNil(launched(stamp).selected)
    }

    func testAWrongSignatureOrADamagedFileIsRefused() throws {
        let stamp = self.stamp(key: key.publicKey.base64EncodedString()), signature = archive.appendingPathExtension("sig")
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

    func testABundledSkinWithoutASignatureIsTakenButNotACutOne() throws {
        XCTAssertEqual(chosen(AppStamp([:])).skins.selected?.manifest.id, "square")
        let bytes = try Data(contentsOf: archive)
        try bytes.prefix(bytes.count / 2).write(to: archive)
        XCTAssertNil(chosen(AppStamp([:])).skins.selected, "a cut file")
    }

    func testAnAppThatTakesNoSkinsFromOutsideReadsNoneFromTheDataFolderOrAFile() throws {
        let stamp = AppStamp([:]), folder = stamp.customizations(in: root).appendingPathComponent("Skins"), outside = folder.appendingPathComponent("square.tgskin")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try FileManager.default.moveItem(at: archive, to: outside)
        UserDefaults.settings.set("square", forKey: "Telegram.Skins." + profile + ".selected")
        UserDefaults.settings.set(["square"], forKey: "Telegram.Skins." + profile + ".installed")
        let taking = launched(stamp)
        waitUntil("an app that takes them loads it") { taking.selected?.manifest.id == "square" }

        TelegramSkins.acceptsImports = false
        let skins = launched(stamp)
        XCTAssertNil(chosen(stamp, in: skins).skins.selected)
        skins.importPackage(from: outside)
        skins.manage("create", id: "builtin", name: "Mine", context: nil, window: nil)
        settle()
        XCTAssertNil(chosen(stamp, in: skins).skins.selected)
    }

    func testTheStampNamesTheBuildAndItsFolder() {
        XCTAssertEqual(stamp(key: nil).launch, "abi")
        XCTAssertTrue(AppStamp([:]).launch.hasPrefix("unstamped-"))
        XCTAssertNotEqual(AppStamp([:], programs: [archive.path]).launch, AppStamp([:], programs: []).launch)
        XCTAssertEqual(stamp(key: nil).customizations(in: root).lastPathComponent, "beta")
        for flavour in ["", "../beta", "be ta"] { XCTAssertEqual(AppStamp(["TGLoomFlavour": flavour]).customizations(in: root).lastPathComponent, "app") }
    }
}

extension WiringTestCase {
    func stored(_ manager: AccountManager<TelegramAccountManagerTypes>) -> LaunchThemeSettings {
        let key = ApplicationSharedPreferencesKeys.themeSettings
        var settings: LaunchThemeSettings?
        _ = (manager.sharedData(keys: [key]) |> take(1) |> deliverOnMainQueue).start(next: { settings = LaunchThemeSettings($0.entries[key]) })
        waitUntil("the theme settings are read") { settings != nil }
        return settings ?? LaunchThemeSettings(nil)
    }

    func follow(_ manager: AccountManager<TelegramAccountManagerTypes>, _ skins: TelegramSkins) -> Disposable {
        AppSkins.followTheme(manager, skins: skins, launchTheme: stored(manager), window: window, appearanceChanges: .single(false), systemIsDark: { false }) { $0(nil) }
    }
}
