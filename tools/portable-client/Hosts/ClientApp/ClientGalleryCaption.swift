import CLoomHost
import Foundation
import LoomCore
import Postbox
import TelegramCore

final class ClientGalleryCaption {
    let screen: Screen
    var visited: ((String) -> Void)?
    var changed: (() -> Void)?
    var isHovered: (() -> Bool)?
    private(set) var opacity = 0.0
    private var paragraphs: [ClientParagraph] = []
    private var content = CGSize.zero
    private var height: CGFloat = 0
    private var width: CGFloat?

    init(_ app: ClientApp, media: ClientMedia) throws {
        screen = try app.screen("gallery.caption", background: "#00000000", libraries: { _ in })
        screen.draw { [weak screen] in media.draw($0, $1, $2, on: screen) }
        screen.emitted = { [weak self] in self?.handle($0, $1) ?? false }
    }

    var hasText: Bool { !paragraphs.isEmpty }
    var size: CGSize { CGSize(width: GalleryCaptionScroll.panelSize(content: content).width, height: height) }

    func show(_ message: Message) {
        paragraphs = message.text.isEmpty ? [] : ClientParagraph.read(message.text, message.textEntitiesAttribute?.entities ?? [], side: "incoming").map(Self.recoloured)
        (width, opacity) = (nil, 0)
        screen.send("scrollTo", [0])
    }

    private static func recoloured(_ paragraph: ClientParagraph) -> ClientParagraph {
        var result = paragraph
        for index in result.runs.indices {
            result.runs[index].color = ["palette.linkBubble_incoming": "palette.link", "palette.monospacedCodeBubble_incoming": "palette.monospacedCode"][result.runs[index].color] ?? "#ffffff"
        }
        return result
    }

    func height(for width: CGFloat) -> CGFloat? {
        hasText ? paragraphs.reduce(0) { $0 + $1.measure(screen, width).size.height } : nil
    }

    func lay(width: CGFloat) {
        guard hasText, width != self.width else { return }
        self.width = width
        content = .zero
        let sections = paragraphs.enumerated().map { index, paragraph -> Value in
            let block = paragraph.measure(screen, width), size = CGSize(width: ceil(block.size.width), height: block.size.height), serial = index + 1
            content = CGSize(width: max(content.width, size.width), height: content.height + size.height)
            return ["key": .string("s\(serial)"), "id": .string("captionSection.\(serial)"), "index": .int(index), "textId": .string("caption.\(serial)"), "text": paragraph.spans(block),
                    "width": .double(Double(size.width)), "height": .double(Double(size.height)), "textWidth": .double(Double(size.width)), "textHeight": .double(Double(size.height)), "quote": false, "disclosureBlocks": [],
                    "collapsed": false, "fadeLineBottom": .null, "headers": [], "spoken": .string(paragraph.runs.map(\.text).joined())]
        }
        height = GalleryCaptionScroll.panelSize(content: content).height
        screen.show(["caption": ["sections": .list(sections), "photo": [], "photoWidth": 0, "photoHeight": 0, "spoken": ""]])
    }

    func takes(_ point: CGPoint, in size: CGSize) -> Bool {
        CGRect(origin: .zero, size: size).contains(point) && GalleryCaptionScroll.contentRect(content: content, offset: offset).contains(point)
    }

    private var offset: CGFloat { CGFloat(screen.value("offset").asDouble ?? 0) }

    func wheel(_ delta: CGFloat) {
        screen.send("wheel", [.double(Double(delta)), .double(Double(height)), .double(Double(GalleryCaptionScroll.documentHeight(content: content))), .double(Double(offset)), false])
    }

    func fade(_ opacity: Double) {
        guard opacity != self.opacity else { return }
        self.opacity = opacity
        changed?()
    }

    private func handle(_ name: String, _ arguments: [Value]) -> Bool {
        switch name {
        case "captionRested": screen.send("captionIdle", [.bool(isHovered?() == true)])
        case "captionOpacity": arguments.first?.asDouble.map(fade)
        case "captionWheel":
            if let height = arguments.first?.asDouble {
                self.height = CGFloat(height)
                changed?()
            }
            if arguments.count > 1, arguments[1] != .null { screen.send("scrollTo", [arguments[1]]) }
        case "captionLink": arguments.first?.asString.map { visited?($0) }
        default: return false
        }
        return true
    }
}
