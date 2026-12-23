import CLoomHost
import Foundation
import LoomCore
import LoomGeometry

final class ClientGalleryMenu {
    final class Level {
        let screen: Screen
        let row: Int?
        fileprivate(set) var items: [Value]
        fileprivate(set) var entries: [LoomMenuEntry] = []
        fileprivate(set) var frame = CGRect.zero
        fileprivate var hovered: Int?
        fileprivate var selected: Int?
        fileprivate var opening: ClientTimer?

        fileprivate init(_ screen: Screen, items: [Value], row: Int?) { (self.screen, self.items, self.row) = (screen, items, row) }

        var panel: CGRect { frame.insetBy(dx: LoomMenuPlacement.inset, dy: LoomMenuPlacement.inset) }

        func window(_ height: CGFloat) -> CGRect { CGRect(x: frame.minX, y: height - frame.maxY, width: frame.width, height: frame.height) }

        func content(_ height: CGFloat) -> CGRect { window(height).insetBy(dx: LoomMenuPlacement.inset, dy: LoomMenuPlacement.inset) }

        fileprivate func rect(_ row: Int) -> CGRect? {
            screen.frame(of: "menu.\(row)").map { CGRect(x: panel.minX + $0.minX, y: panel.maxY - $0.maxY, width: $0.width, height: $0.height) }
        }

        fileprivate func row(at point: CGPoint) -> Int? {
            panel.contains(point) ? entries.indices.first { entries[$0].selectable && rect($0)?.contains(point) == true } : nil
        }

        func paint(_ canvas: Canvas, _ rect: CGRect) {
            let panel = rect.insetBy(dx: LoomMenuPlacement.inset, dy: LoomMenuPlacement.inset)
            canvas.shadow(panel, radius: 12, dx: 0, dy: 0, blur: 8, Ink(0, 0, 0, 0.2))
            canvas.fill(panel.insetBy(dx: -0.5, dy: -0.5), Radii(12.5), Ink(0, 0, 0, 0.85))
            canvas.fill(panel, Radii(12), Ink(rgb: 0x292B36, 1), border: 1, borderInk: Ink(1, 1, 1, 0.1))
        }
    }

    private static let minWidth: CGFloat = 100
    private static let maxHeight: CGFloat = 600
    private static let delay = 0.157

    var changed: (() -> Void)?
    var closed: ((Value?) -> Void)?
    var slid: ((Value, Double, Bool) -> Void)?
    private(set) var levels: [Level] = []
    private unowned let app: ClientApp
    private var items: [Value]
    private let trigger: CGPoint
    private let bounds: CGRect
    private var isClosed = false
    private var isScrubbing = false

    init(_ app: ClientApp, items: [Value], trigger: CGPoint, bounds: CGSize) {
        (self.app, self.items, self.trigger, self.bounds) = (app, items, trigger, CGRect(origin: .zero, size: bounds))
    }

    func open() -> Bool {
        guard let level = make(items, row: nil) else { return false }
        let frame = LoomMenuPlacement.rootFrame(trigger: trigger, button: nil, size: surface(level), bottomAnchor: false, rtl: false)
        level.frame = LoomMenuPlacement.adjusted(frame, visible: bounds, fullScreen: false, parent: nil, rtl: false)
        levels = [level]
        return true
    }

    func update(_ items: [Value]) {
        guard !isClosed, let level = levels.first else { return }
        self.items = items
        levels.removeLast(levels.count - 1)
        fill(level, items)
        level.screen.show(["items": rows(level), "hovered": .int(level.hovered ?? -1)])
        let size = surface(level)
        level.frame = LoomMenuPlacement.constrained(LoomMenuPlacement.resizedFrame(level.frame, content: CGSize(width: size.width - 2 * LoomMenuPlacement.inset, height: size.height - 2 * LoomMenuPlacement.inset)), to: bounds, topPanel: false)
        changed?()
    }

    func close(_ picked: Value? = nil) {
        guard !isClosed else { return }
        isClosed = true
        closed?(picked)
    }

    func level(at point: CGPoint) -> Level? { levels.last { $0.panel.contains(point) } }

    func hover(_ point: CGPoint) {
        guard !isClosed else { return }
        let found = level(at: point)
        for level in levels {
            let row = level === found ? level.row(at: point) : nil
            guard row != level.hovered else { continue }
            level.hovered = row
            level.screen.show(["hovered": .int(row ?? -1)])
            level.opening = nil
            guard level === found, let row else { continue }
            level.opening = ClientTimer(Self.delay, repeats: false) { [weak self, weak level] in
                guard let self, let level, !self.isClosed, level.hovered == row else { return }
                self.expand(level, row)
            }
        }
    }

    func key(_ name: String) {
        guard let level = levels.last else { return }
        switch name {
        case "down": select(level, LoomMenuNavigation.next(level.entries, from: level.selected ?? level.hovered))
        case "up": select(level, LoomMenuNavigation.previous(level.entries, from: level.selected ?? level.hovered))
        case "enter", "space": if let row = level.selected ?? level.hovered { activate(level, row) }
        case "right": if let row = level.selected, level.entries[row].hasSubmenu { expand(level, row) }
        case "left": if levels.count > 1 { fold(to: levels.count - 1) }
        default: break
        }
    }

    private func select(_ level: Level, _ row: Int?) {
        guard row != level.selected else { return }
        level.selected = row
        level.screen.show(["selected": .int(row ?? -1)])
        loom_host_redraw()
    }

    private func fold(to count: Int) {
        guard levels.count > count else { return }
        levels.removeLast(levels.count - count)
        levels.last.map { select($0, nil) }
        changed?()
    }

    private func expand(_ level: Level, _ row: Int) {
        guard let index = levels.firstIndex(where: { $0 === level }), level.entries.indices.contains(row) else { return }
        if levels.indices.contains(index + 1), levels[index + 1].row == row { return }
        fold(to: index + 1)
        guard level.entries[row].hasSubmenu, level.entries[row].enabled, let item = level.rect(row), let children = level.items[row].fields?["items"]?.asList, let child = make(children, row: row) else { return }
        select(level, row)
        let frame = LoomMenuPlacement.submenuFrame(item: item, itemSize: item.size, size: surface(child), rtl: false)
        child.frame = LoomMenuPlacement.adjusted(frame, visible: bounds, fullScreen: false, parent: level.frame, rtl: false)
        levels.append(child)
        changed?()
    }

    private func activate(_ level: Level, _ row: Int) {
        guard !isClosed, level.entries.indices.contains(row), level.entries[row].selectable, level.entries[row].enabled else { return }
        level.entries[row].hasSubmenu ? expand(level, row) : close(level.items[row].fields?["id"] ?? .null)
    }

    private func make(_ items: [Value], row: Int?) -> Level? {
        guard let screen = try? app.screen("ui.menu", background: "#00000000", libraries: { _ in }) else { return nil }
        screen.appearance = "Dark"
        let level = Level(screen, items: [], row: row)
        fill(level, items)
        guard !level.entries.isEmpty else { return nil }
        screen.change(0) { $0.set("items", rows(level)) }
        screen.emitted = { [weak self, weak level] name, arguments in
            guard let self, let level, !self.isClosed else { return false }
            return self.handle(level, name, arguments)
        }
        return level
    }

    private func handle(_ level: Level, _ name: String, _ arguments: [Value]) -> Bool {
        guard let row = arguments.first?.asInt, level.items.indices.contains(row) else { return false }
        switch name {
        case "menuPick": activate(level, row)
        case "menuRow":
            guard arguments.count > 1, let id = level.items[row].fields?["id"] else { return true }
            let phase = arguments[1].asString, value = arguments.count > 2 ? arguments[2].asDouble : nil
            if phase == "sliderStart" { isScrubbing = true }
            if phase == "sliderEnd" { isScrubbing = false }
            guard let value = value ?? (phase == "sliderEnd" ? level.screen.value("slide").fields?["value"]?.asDouble : nil) else { return true }
            slid?(id, value, !isScrubbing)
        default: return false
        }
        return true
    }

    private func fill(_ level: Level, _ items: [Value]) {
        var kept: [Value] = []
        for item in items {
            let isSeparator = item.fields?["separator"]?.isTruthy == true
            if isSeparator, kept.last.map({ $0.fields?["separator"]?.isTruthy == true }) ?? true { continue }
            kept.append(item)
        }
        if kept.last?.fields?["separator"]?.isTruthy == true { kept.removeLast() }
        level.items = kept
        level.entries = kept.enumerated().map { entry($1, $0) }
    }

    private func entry(_ item: Value, _ row: Int) -> LoomMenuEntry {
        let fields = item.fields ?? [:], title = fields["title"]?.asString ?? "", isSeparator = fields["separator"]?.isTruthy == true
        let children = (fields["items"]?.asList ?? []).enumerated().map { entry($1, $0) }
        let isEnabled = fields["enabled"].map { $0 == .null || $0.isTruthy } ?? true, slider = fields["slider"]?.fields
        var shown: [String: Value] = [
            "title": .string(title), "lottie": fields["icon"] ?? "", "checked": .bool(fields["checked"]?.isTruthy == true), "destructive": .bool(fields["destructive"]?.isTruthy == true),
            "separator": .bool(isSeparator), "items": .list(children.map(\.data)), "pick": .int(row),
        ]
        if !isEnabled { shown["enabled"] = false }
        if let slider {
            shown.merge(["row": "slider", "lottieOn": slider["icon"] ?? "", "lottieOff": slider["iconOff"] ?? "", "slider": fields["slider"] ?? .null, "label": .string(title)]) { $1 }
        }
        var result = LoomMenuEntry(title: title, enabled: isEnabled, separator: isSeparator, submenu: children, data: .record(LoomRecord(shown)))
        result.inert = slider != nil
        return result
    }

    private func rows(_ level: Level) -> Value { .list(level.entries.map(\.data)) }

    private func surface(_ level: Level) -> CGSize {
        level.screen.change(0) { $0.set("items", rows(level)) }
        let natural = level.screen.naturalSize, limit = min(Self.maxHeight, max(Self.minWidth, bounds.height - 200))
        level.screen.change(0) { $0.set("scrolls", .bool(natural.height > limit)) }
        return CGSize(width: max(Self.minWidth, ceil(natural.width)) + 2 * LoomMenuPlacement.inset, height: min(natural.height, limit) + 2 * LoomMenuPlacement.inset)
    }
}
