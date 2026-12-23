import Foundation
import LoomCore

final class ClientGalleryStrip {
    private static let prefix = "media:"
    private static let side: CGFloat = 80

    private weak var screen: Screen?
    private let media: ClientMedia
    private let picker = LoomDocumentEvaluator(id: "gallery.thumbnail-selection", document: try? LoomScreenSource.bundled(id: "gallery.thumbnail-selection", bundle: .module).bundledDocument(), trust: .app)
    private var items: [String: ClientItem] = [:]
    private var revision = 0
    private var last = Value.null

    init(_ screen: Screen, media: ClientMedia) { (self.screen, self.media) = (screen, media) }

    deinit { items.values.forEach { media.release($0, side: edge) } }

    private let edge = Double(ClientGalleryStrip.side) * Screen.scale

    func show(_ entries: [ClientGallery.Entry], index: Int) {
        let facts: [Value] = entries.map { entry in
            ["kind": "message", "group": entry.message.groupInfo.map { .int(Int($0.stableId)) } ?? .null, "messageId": .int(Int(entry.message.id.id)), "peer": .string(String(entry.message.id.peerId.toInt64())), "rich": false]
        }
        let found = picker.value("select", [.list(facts), .int(index)], slot: "selection")?.fields ?? [:]
        let start = found["start"]?.asInt ?? 0, end = found["end"]?.asInt ?? 0
        let shown = start < end && entries.indices.contains(start) && end <= entries.count ? Array(entries[start ..< end]) : []
        let next = Dictionary(shown.map { ($0.id, $0.item) }) { first, _ in first }
        for (id, item) in items where next[id] == nil { media.release(item, side: edge) }
        items = next
        let state: Value = ["index": .int(index), "total": .int(entries.count), "items": .list(shown.map { ["id": .string($0.id), "hasImage": true, "protected": .bool($0.item.isGuarded)] }),
                            "selectedKey": shown.contains { $0.id == entries[index].id } ? .string(entries[index].id) : .null]
        guard state != last, case var .record(fields) = state else { return }
        fields["animated"] = .bool(last != .null)
        last = state
        revision += 1
        fields["revision"] = .int(revision)
        screen?.send("stripChanged", [.record(fields)])
    }

    func draw(_ name: String, _ canvas: Canvas, _ rect: CGRect) -> Bool {
        guard name.hasPrefix(Self.prefix), let item = items[String(name.dropFirst(Self.prefix.count))] else { return false }
        guard let image = media.small(item, side: edge) else { return true }
        let size = image.size.aspectFilled(rect.size)
        image.draw(canvas, rect, picture: CGRect(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2, width: size.width, height: size.height))
        return true
    }
}
