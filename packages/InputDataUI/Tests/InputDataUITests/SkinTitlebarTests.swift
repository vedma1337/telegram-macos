import InputDataUI
import LoomCore
import SwiftSignalKit
import TelegramTheme
import XCTest

final class SkinTitlebarTests: XCTestCase {
    func testTheBarFollowsTheLookTheThemeAndTheUnreadCount() {
        let day = LoomSkinMenuStyle.color("#F1F1F1"), night = LoomSkinMenuStyle.color("#242F3D"), unread = ValuePromise<Int32>(3)
        var color: LoomColor?, titles: [String?] = []
        func use(_ bar: (text: String, day: LoomColor?, night: LoomColor?, unread: Bool)?, dark: Bool = false) {
            LoomSkinHost.titlebar = bar
            NotificationCenter.default.post(name: LoomSkinHost.changed, object: nil)
            telegramUpdateTheme(updateTheme(with: .defaultTheme.withUpdatedToDefault(dark: dark)), animated: false)
        }
        use(nil)
        let bar = LoomSkinHost.followTitlebar(unreadCount: unread.get()) { (color, titles) = ($0, titles + [$1]) }
        XCTAssertEqual(titles, [], "the built-in look keeps the bar of the system")
        use(("Telegram", day, night, true))
        XCTAssertEqual([titles.last, "\(color == day)"], ["Telegram (3)", "true"])
        use(("Telegram", day, night, true), dark: true)
        unread.set(0)
        XCTAssertEqual([titles.last, "\(color == night)"], ["Telegram", "true"])
        use(("Telegram", nil, nil, false))
        XCTAssertEqual(color, theme.colors.background.cgColor)
        use(nil)
        XCTAssertTrue(titles.last == .some(nil) && color == theme.colors.grayBackground.cgColor)
        bar.dispose()
        use(("Telegram", day, night, true))
        XCTAssertEqual(titles.last, .some(nil))
        use(nil)
    }
}
