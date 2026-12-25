import AppWiring
import ColorPalette
import Foundation
import Postbox
import SettingsUI
import SwiftSignalKit
import TelegramCore
import TelegramTheme
import ThemeSettings
import XCTest

final class AppCloudThemeTests: AppThemeTestCase {
    private var manager: AccountManager<TelegramAccountManagerTypes>!
    private var account: Account!
    private let disposables = DisposableSet()

    override func setUpWithError() throws {
        try super.setUpWithError()
        manager = accounts(isTemporary: false)
        account = try account(manager)
    }

    override func tearDownWithError() throws {
        disposables.dispose()
        (account, manager) = (nil, nil)
        try super.tearDownWithError()
    }

    private func cloudTheme(accent: UInt32 = 0x123456, wallpaper: TelegramWallpaper? = .color(0x203040), file: TelegramMediaFile? = nil) -> TelegramTheme {
        let settings = TelegramThemeSettings(baseTheme: .classic, accentColor: accent, outgoingAccentColor: nil, messageColors: [], animateMessageColors: false, wallpaper: wallpaper)
        return TelegramTheme(id: 7, accessHash: 1, slug: "seven", emoticon: nil, title: "Seven", file: file, settings: file == nil ? [settings] : nil, isCreator: false, isDefault: false, installCount: nil)
    }

    private func file(_ text: String) -> TelegramMediaFile {
        let resource = LocalFileMediaResource(fileId: .random(in: 1 ... .max))
        account.postbox.mediaBox.storeResourceData(resource.id, data: Data(text.utf8), synchronous: true)
        return TelegramMediaFile(fileId: MediaId(namespace: 0, id: resource.fileId), partialReference: nil, resource: resource, previewRepresentations: [], videoThumbnails: [], immediateThumbnailData: nil,
                                 mimeType: "application/x-tgtheme-macos", size: nil, attributes: [], alternativeRepresentations: [])
    }

    private func palette(_ wallpaper: String) -> String {
        "name = Seven\nisDark = 1\nparent = dark\naccent = #654321\nwallpaper = \(wallpaper)\n"
    }

    @discardableResult private func apply(_ cloudTheme: TelegramTheme, install: Bool = true, completes: Bool = true, line: UInt = #line) -> ThemePaletteSettings {
        var completed = false
        disposables.add(AppCloudTheme.apply(cloudTheme, install: install, account: account, accountManager: manager).start(completed: { completed = true }))
        if completes { wait("applied", line: line) { completed } } else { settle() }
        XCTAssertEqual(completed, completes, line: line)
        return stored(manager).settings
    }

    func testAThemeWithSettingsStoresItsWallpaperPaletteAndAccent() {
        let cloudTheme = cloudTheme(), settings = apply(cloudTheme)
        XCTAssertEqual(settings.cloudTheme, cloudTheme)
        XCTAssertEqual(settings.palette.accent.hexString, "#123456")
        XCTAssertEqual(settings.wallpaper.wallpaper, .color(0x203040))
        XCTAssertEqual(settings.wallpaper.associated?.cloud, .color(0x203040))
        XCTAssertEqual(settings.defaultDay.cloud?.cloud, cloudTheme)
        XCTAssertEqual(settings.defaultDay.cloud?.wallpaper.wallpaper, .color(0x203040))
        XCTAssertEqual(settings.accents.map(\.color.accent.hexString), ["#123456"])
        XCTAssertEqual(settings.associated.compactMap(\.cloud?.cloud), [cloudTheme])
    }

    func testAThemeFileStoresItsPaletteAndWallpaper() {
        for (text, wallpaper) in [("none", Wallpaper.none), ("#203040", .color(0xff203040)), ("https://t.me/bg/112233-445566?rotation=45", .gradient(nil, [0x112233, 0x445566], 45))] {
            let cloudTheme = cloudTheme(file: file(palette(text))), settings = apply(cloudTheme)
            XCTAssertEqual(settings.cloudTheme, cloudTheme)
            XCTAssertEqual(settings.palette.accent.hexString, "#654321")
            XCTAssertTrue(settings.palette.isDark && settings.defaultIsDark)
            XCTAssertEqual(settings.wallpaper.wallpaper, wallpaper)
            XCTAssertEqual(settings.defaultDark.cloud?.palette.accent.hexString, "#654321")
            XCTAssertEqual(settings.accents.count, 0)
        }
    }

    func testAThemeFileThatCannotBeReadChangesNothing() {
        let before = stored(manager).settings
        XCTAssertEqual(apply(cloudTheme(file: file("not a theme")), completes: false), before)
        XCTAssertEqual(apply(cloudTheme(file: file(palette("none") + String(repeating: "/", count: 1 << 20))), completes: false), before)
    }

    func testOnlyAnInstalledThemeReplacesTheWallpaperOfThePerson() {
        let own = ThemePaletteSettings.defaultTheme.updateWallpaper { _ in ThemeWallpaper(wallpaper: .color(0x010203), associated: nil) }
        telegramUpdateTheme(updateTheme(with: own), window: nil, animated: false)
        let written = expectation(description: "written")
        _ = updateThemeInteractivetly(accountManager: manager, f: { _ in own }).start(completed: { written.fulfill() })
        wait(for: [written], timeout: 20)
        let updated = apply(cloudTheme(), install: false)
        XCTAssertEqual(updated.palette.accent.hexString, "#123456")
        XCTAssertEqual(updated.wallpaper.wallpaper, .color(0x010203))
        XCTAssertEqual(apply(cloudTheme()).wallpaper.wallpaper, .color(0x203040))
    }

    func testAThemeThatChangesInTheCloudIsAppliedAgainAndALocalOneEndsIt() {
        disposables.add(follow(manager, .shared))
        var applied: [Bool] = []
        disposables.add(followCloudTheme(account: account, accountManager: manager, apply: { [account, manager] in
            applied.append($1)
            return AppCloudTheme.apply($0, install: $1, account: account!, accountManager: manager!).start()
        }))
        settle()
        XCTAssertEqual(applied, [])
        apply(cloudTheme())
        wait("the theme is shown and kept as the current one") { theme.colors.accent.hexString == "#123456" && self.current()?.id == 7 }

        let changed = cloudTheme(accent: 0x445566, wallpaper: .color(0x708090))
        _ = manager.transaction { $0.updateSharedData(SharedDataKeys.themeSettings) { _ in PreferencesEntry(ThemeSettings(currentTheme: changed)) } }.start()
        wait("the changed theme is shown") { theme.colors.accent.hexString == "#445566" && theme.wallpaper.wallpaper == .color(0x708090) }
        XCTAssertEqual(stored(manager).settings.cloudTheme, changed)
        XCTAssertFalse(applied.isEmpty || applied.contains(true))

        _ = updateThemeInteractivetly(accountManager: manager, f: { $0.selectingLocalPalette(whitePalette) }).start()
        wait("no cloud theme is current") { self.current() == nil && theme.cloudTheme == nil }
    }

    private func current() -> TelegramTheme? {
        let read = expectation(description: "read")
        var current: TelegramTheme?
        _ = (manager.sharedData(keys: [SharedDataKeys.themeSettings]) |> take(1) |> deliverOnMainQueue).start(next: {
            current = $0.entries[SharedDataKeys.themeSettings]?.get(ThemeSettings.self)?.currentTheme
            read.fulfill()
        })
        wait(for: [read], timeout: 20)
        return current
    }
}
