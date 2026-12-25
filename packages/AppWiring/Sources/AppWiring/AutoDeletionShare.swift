import ChatModeTypes
import FeatureScreensUI
import InputView
import Postbox
import SwiftSignalKit
import TelegramContext
import TelegramCore
import TelegramTheme

final class AutoDeletionShare: ShareObject, ShareAutoDeletionPicker {
    let autoDeletionTimeout: Int32
    private let apply: ([PeerId]) -> Signal<Never, NoError>

    init(_ context: any AppAccountContext, timeout: Int32, apply: @escaping ([PeerId]) -> Signal<Never, NoError>) {
        autoDeletionTimeout = timeout
        self.apply = apply
        super.init(context)
    }

    override var hasCaptionView: Bool { false }
    override var blockCaptionView: Bool { true }
    override var hasFolders: Bool { false }
    override var alwaysEnableDone: Bool { true }

    override func perform(to peerIds: [PeerId], threadId: Int64?, comment: ChatTextInputState? = nil, sendPaidMessageStars: [PeerId: StarsAmount] = [:]) -> Signal<Never, String> {
        apply(peerIds) |> castError(String.self)
    }

    override func possibilityPerformTo(_ peer: Peer) -> Bool {
        !peer.isSecretChat && !peer.isBot && (peer.isUser || peer.groupAccess.canEditGroupInfo)
    }
}
