import Foundation
import LoomCore; import LoomUI
import PlatformServices
import Postbox
import SwiftSignalKit
import TelegramCore
import TelegramUtils

public protocol LoomPeerAvatarSource: LoomImageSource {
    var loadsPlaceholdersSynchronously: Bool { get set }
    var inlineEmoji: ((_ id: String, _ size: CGSize, _ tint: LoomColor) -> LoomInlineMedia?)? { get set }
    func peer(_ peerId: PeerId) -> Peer?
    func update(_ peers: [Peer])
    func replacePeers(_ peers: [Peer])
    func updateAccount(_ account: Account, peer: Peer)
}

public extension LoomPeerAvatarSource {
    func replacePeers<S: Sequence>(_ peers: S) where S.Element == Peer { replacePeers(Array(peers)) }
}

public enum LoomPeerAvatars {
    public static var makeProvider: ((Account, LoomImageSource?, Bool, @escaping (CGSize) -> LoomFont) -> any LoomPeerAvatarSource)?
    public static var savedLookNameProvider: ((PeerId, PeerId) -> String)?
    public static func make(account: Account, fallback: LoomImageSource? = nil, roundsForumAvatars: Bool = false, placeholderFont: @escaping (CGSize) -> LoomFont = { _ in .avatar(.text) }) -> any LoomPeerAvatarSource {
        makeProvider?(account, fallback, roundsForumAvatars, placeholderFont) ?? FallbackPeerAvatars(fallback: fallback)
    }
    public static func name(_ peerId: PeerId) -> String { "peer:\(peerId.toInt64())" }
    public static func savedLookName(_ peerId: PeerId, accountPeerId: PeerId) -> String { savedLookNameProvider?(peerId, accountPeerId) ?? name(peerId) }
    public static func inline(account: Account, peer: Peer, size: CGSize, side: CGFloat) -> LoomInlineMedia { InlinePeerAvatar(account: account, peer: peer, size: size, side: side) }
}

final class InlinePeerAvatar: LoomHostedArtwork {
    private let disposable = MetaDisposable()

    init(account: Account, peer: Peer, size: CGSize, side: CGFloat) {
        super.init(playsMedia: false)
        layer.contentsGravity = .resize
        let photo: PeerPhoto = .peer(peer, peer.smallProfileImage, peer.namePeerColor, peerDisplayLetters(peer), nil, nil)
        let scale = System.backingScale
        disposable.set((peerAvatarImage(account: account, photo: photo, displayDimensions: CGSize(width: side, height: side), scale: scale, font: .avatar(side / 3 + 3))
            |> map { Self.placed($0.0, size: size, side: side, scale: scale) }
            |> deliverOnMainQueue).start(next: { [weak self] in self?.layer.contents = $0 }))
    }

    deinit { disposable.dispose() }

    static func placed(_ avatar: LoomPixelImage?, size: CGSize, side: CGFloat, scale: CGFloat) -> LoomPixelImage? {
        guard let avatar else { return nil }
        var drawing = LoomPictureDrawing(size: size, scale: scale)
        drawing.draw(avatar, in: CGRect(x: 0, y: size.height - 3 - side, width: side, height: side))
        return drawing.image()
    }
}

private final class FallbackPeerAvatars: LoomPeerAvatarSource {
    private let fallback: LoomImageSource?
    var loadsPlaceholdersSynchronously = false
    var inlineEmoji: ((_ id: String, _ size: CGSize, _ tint: LoomColor) -> LoomInlineMedia?)?
    init(fallback: LoomImageSource?) { self.fallback = fallback }
    func peer(_ peerId: PeerId) -> Peer? { nil }
    func update(_ peers: [Peer]) {}
    func replacePeers(_ peers: [Peer]) {}
    func updateAccount(_ account: Account, peer: Peer) {}
    private func owns(_ name: String) -> Bool { name.hasPrefix("peer:") || name.hasPrefix("peerLook:") }
    private func target(_ name: String) -> LoomImageSource? { owns(name) ? nil : fallback }
    func handles(_ name: String) -> Bool { owns(name) || fallback?.handles(name) == true }
    func appliesTransforms(_ name: String) -> Bool { target(name)?.appliesTransforms(name) == true }
    func drawsRowThumbInWindowSpace(_ name: String) -> Bool { target(name)?.drawsRowThumbInWindowSpace(name) == true }
    func imageSize(_ name: String, scale: CGFloat) -> CGSize? { target(name)?.imageSize(name, scale: scale) }
    func inlineMedia(_ id: String, size: CGSize, tint: LoomColor) -> LoomInlineMedia? { inlineEmoji?(id, size, tint) ?? fallback?.inlineMedia(id, size: size, tint: tint) }
    func loadImage(_ name: String, size: CGSize, scale: CGFloat, options: LoomImageOptions, update: @escaping (LoomPixelImage?, Bool) -> Void) -> LoomImageRequest? {
        guard let fb = target(name) else { return nil }
        return fb.appliesTransforms(name) ? fb.loadImage(name, size: size, scale: scale, options: options, update: update) : fb.loadImage(name, size: size, scale: scale, update: update)
    }
    func loadImage(_ name: String, size: CGSize, scale: CGFloat, update: @escaping (LoomPixelImage?, Bool) -> Void) -> LoomImageRequest? { target(name)?.loadImage(name, size: size, scale: scale, update: update) }
}
