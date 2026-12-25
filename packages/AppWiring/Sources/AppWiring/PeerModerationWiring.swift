import AppAnalytics
import ChatCore
import ChatHistoryModel
import ChatUI
import Foundation
import PeerModerationUI
import Postbox
import TelegramCore
import TelegramUtils

func peerModerationHooks() -> PeerModerationHooks {
    var hooks = PeerModerationHooks()
    hooks.makeTagPreviewItem = { width, context, peer, tag, rankType, previewMessage, presentation, getGradientOffsetRect in
        let groupPeerId = PeerId(namespace: Namespaces.Peer.CloudGroup, id: ._internalFromInt64Value(0))
        let groupPeer = TelegramGroup(id: groupPeerId, title: "", photo: [], participantCount: 0, role: .member, membership: .Member, flags: [], defaultBannedRights: nil, migrationReference: nil, creationDate: 0, version: 0)

        let chatInteraction = ChatInteraction(chatLocation: .peer(groupPeerId), context: context, isLogInteraction: true, disableSelectAbility: true)
        chatInteraction.inheritedAnalyticsContext = Analytics.shared.unresolvedContext()
        chatInteraction.isMemberTagPreview = true
        chatInteraction.getGradientOffsetRect = getGradientOffsetRect

        let fromUser = TelegramUser(id: PeerId(namespace: Namespaces.Peer.CloudUser, id: ._internalFromInt64Value(peer.id.id._internalGetInt64Value() % 7 * 100)), accessHash: nil, firstName: peer.compactDisplayTitle, lastName: "", username: nil, phone: nil, photo: peer.profileImageRepresentations, botInfo: nil, restrictionInfo: nil, flags: [], emojiStatus: peer.emojiStatus, usernames: [], storiesHidden: nil, nameColor: peer.nameColor, backgroundEmojiId: peer.backgroundEmojiId, profileColor: peer.profileColor, profileBackgroundEmojiId: peer.profileBackgroundEmojiId, subscriberCount: nil, verificationIconFileId: nil)

        let rank = tag.isEmpty ? nil : tag
        let badgeType: AdminBadgeType = switch rankType {
        case .none: .none
        case .admin: .admin
        case .owner: .owner
        }
        let message = Message(stableId: 0, stableVersion: 0, id: MessageId(peerId: groupPeerId, namespace: 0, id: 0), globallyUniqueId: 0, groupingKey: 0, groupInfo: nil, threadId: nil, timestamp: 60 * 22 + 60 * 60 * 18, flags: [.Incoming], tags: [], globalTags: [], localTags: [], customTags: [], forwardInfo: nil, author: fromUser, text: previewMessage, attributes: [], media: [], peers: SimpleDictionary([fromUser.id: fromUser, groupPeerId: groupPeer]), associatedMessages: SimpleDictionary(), associatedMessageIds: [], associatedMedia: [:], associatedThreadInfo: nil, associatedStories: [:])

        let entry: ChatHistoryEntry = .MessageEntry(message, MessageIndex(message), true, presentation.bubbled ? .bubble : .list, .Full(rank: rank, rankType: rank != nil ? badgeType : .none, header: .normal), nil, ChatHistoryEntryData(nil, MessageEntryAdditionalData(), .defaultSettings))

        return ChatMessagePreview.makeRow(CGSize(width: width + 40, height: 0), entry: entry, interaction: chatInteraction, presentation: presentation)
    }
    return hooks
}
