import AppWiring
import FeatureNavigation
import GroupCallScreenUI
import Localization
import LoomUI
import PollResultsUI
import TelegramCore
import XCTest

final class PageWiringTests: XCTestCase {
    func testTheTextsOfTheEngineFollowTheLanguageOfTheApp() {
        func speak(_ code: String, _ texts: [String: String]) {
            applyUILocalization(.init(primaryComponent: .init(languageCode: code, localizedName: code, localization: .init(version: 1, entries: texts.map { .string(key: $0, value: $1) }), customPluralizationCode: nil), secondaryComponent: nil))
        }
        defer { speak("en", [:]) }
        AppHooks.installTexts()
        speak("ru", ["Modal.Cancel": "Отмена", "VoiceOver.Common.BackTo": "Назад: %1$@"])
        XCTAssertEqual(localizedString("Modal.Cancel"), "Отмена")
        XCTAssertEqual(String(format: localizedString("VoiceOver.Common.BackTo"), "Чаты"), "Назад: Чаты")
        speak("en", [:])
        XCTAssertEqual(localizedString("Modal.Cancel"), "Cancel")
    }

    func testPollsGroupCallsAndFeaturesAreConnectedForEveryApp() {
        AppHooks.install { nil }
        XCTAssertNotNil(PollResultsHooks.shared.pollComposer)
        XCTAssertNil(PollResultsHooks.shared.agentRewrite)
        XCTAssertNotNil(GroupCallScreenUIHooks.shared.callRoom)
        XCTAssertNotNil(GroupCallScreenUIHooks.shared.settingsSession)
        XCTAssertNil(GroupCallScreenUIHooks.shared.findRichInput(LoomHostView(frame: .zero), "missing"))
        XCTAssertFalse(FeatureNavigationHooks.shared.hasFeatureModal(.previewSender, nil))
    }
}
