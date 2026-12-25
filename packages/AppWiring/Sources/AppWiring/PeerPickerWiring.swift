import ChatModeTypes
import TelegramContext
import TelegramEngineBackend
import TelegramScreenBackend

public func peerPickerHooks() -> PeerPickerHooks {
    var hooks = PeerPickerHooks()
    hooks.openChat = { $0.openChat(.peer($1)) }
    return hooks
}
