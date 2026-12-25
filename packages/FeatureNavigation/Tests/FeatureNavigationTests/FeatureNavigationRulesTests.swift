import Foundation
import XCTest
import FeatureNavigation
import Postbox
import SwiftSignalKit
import TelegramCore

private func peerId(_ value: Int64) -> PeerId {
    PeerId(namespace: Namespaces.Peer.CloudUser, id: ._internalFromInt64Value(value))
}

private func user(_ value: Int64, username: String?) -> TelegramUser {
    TelegramUser(id: peerId(value), accessHash: nil, firstName: "Alice", lastName: nil, username: username, phone: nil, photo: [], botInfo: nil, restrictionInfo: nil, flags: [], emojiStatus: nil, usernames: [], storiesHidden: nil, nameColor: nil, backgroundEmojiId: nil, profileColor: nil, profileBackgroundEmojiId: nil, subscriberCount: nil, verificationIconFileId: nil)
}

final class FeatureNavigationRulesTests: XCTestCase {
    func testUntilHooksAreInstalledLocationIsDisabledAndNothingIsModal() {
        let hooks = FeatureNavigationHooks()
        var disabled = false
        _ = hooks.requestUserLocation().start(next: { if case .disabled = $0 { disabled = true } })
        XCTAssertTrue(disabled)
        XCTAssertFalse(hooks.hasFeatureModal(.premiumBoarding, nil))
        XCTAssertFalse(hooks.hasFeatureModal(.previewSender, nil))
    }

    func testAPeerTitleComesFromTheInstalledProvider() {
        let previous = FeaturePeerAvatars.peerDisplayTitleProvider
        defer { FeaturePeerAvatars.peerDisplayTitleProvider = previous }
        FeaturePeerAvatars.peerDisplayTitleProvider = nil
        XCTAssertEqual(FeaturePeerAvatars.peerDisplayTitle(user(1, username: nil)), "Alice")
        FeaturePeerAvatars.peerDisplayTitleProvider = { _ in "Saved Messages" }
        XCTAssertEqual(FeaturePeerAvatars.peerDisplayTitle(user(1, username: nil)), "Saved Messages")
    }
}
