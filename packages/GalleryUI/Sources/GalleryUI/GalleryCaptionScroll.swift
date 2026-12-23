import Foundation

enum GalleryCaptionScroll {
    static let inset: CGFloat = 5

    static func panelSize(content: CGSize) -> CGSize {
        CGSize(width: content.width + inset * 2, height: min(120, content.height) + inset * 2)
    }

    static func documentHeight(content: CGSize) -> CGFloat {
        content.height + inset * 2
    }

    static func contentRect(content: CGSize, offset: CGFloat, top: CGFloat = 0) -> CGRect {
        CGRect(x: inset, y: top + inset - offset, width: content.width, height: content.height)
    }
}
