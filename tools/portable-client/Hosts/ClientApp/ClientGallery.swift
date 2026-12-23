import CLoomHost
import ClientMediaCore
import Foundation
import LoomCore
import PlatformServices
import Postbox
import TelegramCore

final class ClientGallery {
    private final class Slide {
        let item: ClientItem
        private let media: ClientMedia

        init(_ item: ClientItem, media: ClientMedia) { (self.item, self.media) = (item, media) }

        deinit { media.release(item) }
    }

    struct Entry: Hashable {
        let message: Message
        let item: ClientItem

        var id: String { String(message.stableId) }

        static func == (left: Entry, right: Entry) -> Bool { left.message.stableId == right.message.stableId }

        func hash(into hasher: inout Hasher) { hasher.combine(message.stableId) }
    }

    private struct Surfaces {
        let controls: Screen
        let navigation: Screen
        let caption: ClientGalleryCaption
        let strip: ClientGalleryStrip
        let chrome = GalleryChrome()
        let policy = GalleryInteractionPolicy()
    }

    private struct Press {
        enum Target { case menu, video, controls, caption, page, none }

        let target: Target
        let start: CGPoint
        let origin: CGPoint
        var isDragged = false
    }

    private struct Layer {
        let name: String
        let source: String
        let frame: CGRect
        var opacity = 1.0
        var fade = 0.0

        var value: Value {
            ["name": .string(name), "source": .string(source), "x": .double(Double(frame.minX)), "y": .double(Double(frame.minY)), "w": .double(Double(frame.width)), "h": .double(Double(frame.height)),
             "opacity": .double(opacity), "fade": .double(fade)]
        }
    }

    private static let surface = "gallery:surface"
    private static let away = CGPoint(x: -10_000, y: -10_000)
    private static let glide = 0.25

    var picked: ((String, [Message]) -> Void)?
    var visited: ((String) -> Void)?
    var deletable: ((Message) -> Bool)?
    private unowned let app: ClientApp
    private let account: Account
    private let media: ClientMedia
    private let avatars: ClientAvatars
    private let labels: ClientLabels
    private var surfaces: Surfaces?
    private var video: ClientGalleryVideo?
    private var menu: ClientGalleryMenu?
    private var shelf: ClientShelf?
    private var deck: GalleryDeck<Entry, Slide>?
    private(set) var player: ClientPlayer?
    private var sound = ClientGalleryVideo.Sound()
    private var size = CGSize.zero
    private var turn = 0
    private var magnify: CGFloat = 1
    private var picture = CGRect.zero
    private var moving: (from: CGRect, start: Double)?
    private var pointer: CGPoint?
    private var press: Press?
    private var hovered: Screen?
    private var reporting: ClientTimer?
    private var isFullscreen = false
    private var author = Value.null
    private var trigger = CGPoint.zero

    init(_ app: ClientApp, account: Account, media: ClientMedia, avatars: ClientAvatars, labels: ClientLabels) {
        (self.app, self.account, self.media, self.avatars, self.labels) = (app, account, media, avatars, labels)
        LoomScreenSource.read = { [weak app] id in
            guard let app else { throw Failure("no app for \(id)") }
            return try app.document(id)
        }
    }

    var isOpen: Bool { surfaces != nil }
    var message: Message? { deck?.id?.message }
    var frame: CGRect { shown }

    func open(_ message: Message) {
        guard let item = media.item(message), let window = app.window else { return }
        close()
        do {
            surfaces = try make()
        } catch {
            return Log.warn("\(error)")
        }
        window.exit()
        size = window.size
        let entry = Entry(message: message, item: item)
        deck = GalleryDeck([entry], current: entry) { [media] in Slide($0.item, media: media) }
        window.tracked = { [weak self] in self?.track($0, $1) ?? false }
        if !message.containsSecretMedia { shelf = ClientShelf(account, tag: .photoOrVideo, around: message) { [weak self] in self?.spread($0) } }
        turnPage()
        surfaces?.controls.send("show")
    }

    private func make() throws -> Surfaces {
        let controls = try app.screen("gallery.controls", background: "#00000000", libraries: { [weak self] libraries in
            libraries.implementAction("ui.publish") { arguments, _ in self?.perform(arguments.first ?? .null) }
            libraries.implementAction("ui.menu") { arguments, _ in self?.present(arguments, for: self?.surfaces?.controls) }
            libraries.implementSource("peers.peer") { _, _, emit in
                emit(self?.author ?? .null)
                return {}
            }
        })
        let strip = ClientGalleryStrip(controls, media: media)
        controls.draw { [weak self, weak controls] name, canvas, rect in strip.draw(name, canvas, rect) || self?.avatars.draw(name, canvas, rect, on: controls) == true }
        let navigation = try app.screen("gallery.navigation", background: "#00000000", libraries: { _ in })
        navigation.emitted = { [weak self] name, _ in
            self?.step(name == "prev" ? -1 : 1)
            return true
        }
        let icons = ["prev", "next"].map { navigation.images.size("galleryNavigation:" + $0) ?? .zero }
        navigation.send("imageSizes", icons.flatMap { [.double(Double($0.width)), .double(Double($0.height))] })
        let caption = try ClientGalleryCaption(app, media: media)
        caption.visited = { [weak self] in self?.visit($0) }
        caption.changed = { [weak self] in self?.show() }
        caption.isHovered = { [weak self] in self?.pointer.map { self?.captionFrame.contains($0) == true } ?? false }
        return Surfaces(controls: controls, navigation: navigation, caption: caption, strip: strip)
    }

    func close() {
        guard isOpen else { return }
        leaveFullscreen()
        app.window?.tracked = nil
        (surfaces, video, menu, shelf, deck, player, reporting, moving, press, pointer, hovered) = (nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil)
        for name in ["controls", "video", "caption", "navigation"] { app.place(nil, "gallery." + name) }
        placeMenu()
        app.show(["gallery": .null])
    }

    func escape() {
        if menu != nil { return closeMenu() }
        isFullscreen ? leaveFullscreen() : close()
    }

    func step(_ step: Int) { if !isFullscreen, deck?.move(step) == true { turnPage() } }

    private func spread(_ messages: [Message]) {
        guard let deck else { return }
        let old = deck.id
        deck.replace(messages.compactMap { message in media.item(message).flatMap { $0.isViewable ? Entry(message: message, item: $0) : nil } })
        guard deck.id != nil else { return close() }
        guard deck.id == old else { return turnPage() }
        tell()
        surfaces?.navigation.send("availability", [.bool(deck.hasPrevious), .bool(deck.hasNext)])
        show()
    }

    private func turnPage() {
        guard let surfaces, let deck, let entry = deck.id else { return }
        closeMenu()
        (player, turn, magnify, moving, reporting) = (nil, 0, 1, nil, nil)
        shelf?.reach(entry.message)
        surfaces.caption.show(entry.message)
        fit()
        surfaces.navigation.send("reset")
        surfaces.navigation.send("availability", [.bool(deck.hasPrevious), .bool(deck.hasNext)])
        tell()
        zoomed()
        openVideo(entry)
        hoverPage(animated: false)
        surfaces.caption.screen.send("waitForIdle", [.bool(isOverPicture)])
        show()
    }

    private func openVideo(_ entry: Entry) {
        guard entry.item.kind == .video else {
            video = nil
            return
        }
        do {
            let made = try ClientGalleryVideo(app, sound: sound)
            made.perform = { [weak self] in self?.perform(video: $0) }
            made.menu = { [weak self, weak made] in self?.present($0, for: made?.screen) }
            made.menuUpdate = { [weak self] in self?.menu?.update($0) }
            made.facts = { [weak self] in self?.facts() ?? .null }
            video = made
            made.attach(isOverPicture)
            play(entry.item)
        } catch {
            Log.warn("\(error)")
        }
    }

    private func play(_ item: ClientItem) {
        player = media.play(item, edge: ClientMedia.largest, changed: { [weak self] in self?.report() }, ended: { [weak self] in self?.ended() })
        player?.adjust(rate: sound.rate, volume: Float(sound.volume))
        player?.film.turn = turn
        report()
    }

    private func report() {
        guard let item = deck?.id?.item else { return }
        video?.report(player, length: item.duration, sound: sound)
    }

    private func ended() {
        guard let player, player.state != .fetching else {
            self.player = nil
            return report()
        }
        if player.duration < 30 { player.seek(0) } else { player.pause(true) }
        report()
        video?.screen.send("controlsReveal")
    }

    private func toggle() {
        guard let player else {
            if let item = deck?.id?.item, item.kind == .video { play(item) }
            return
        }
        if player.isPaused, player.isFinished { player.seek(0) }
        player.pause(!player.isPaused)
        report()
    }

    private func perform(video command: ClientGalleryVideo.Command) {
        switch command {
        case .toggle: toggle()
        case let .pause(paused):
            player?.pause(paused)
            report()
        case let .seek(seconds):
            guard let player, player.duration > 0 else { return }
            player.seek(seconds / player.duration)
            report()
        case let .volume(value):
            sound.volume = value
            player?.adjust(rate: sound.rate, volume: Float(value))
            report()
        case let .rate(value):
            sound.rate = value
            player?.adjust(rate: value, volume: Float(sound.volume))
            report()
        case let .menu(handler, anchor, arguments):
            guard let video, let frame = video.screen.frame(of: anchor) else { return }
            trigger = CGPoint(x: videoFrame.minX + frame.midX, y: videoFrame.minY + frame.midY)
            video.screen.send(handler, arguments)
        case .fullscreen: isFullscreen ? leaveFullscreen() : enterFullscreen()
        case .unavailable: picked?("unavailable", [])
        }
    }

    private func enterFullscreen() {
        guard video != nil else { return }
        closeMenu()
        isFullscreen = true
        loom_host_fullscreen(true)
        video?.set(["isFullscreen": true])
        show()
    }

    private func leaveFullscreen() {
        guard isFullscreen else { return }
        isFullscreen = false
        loom_host_fullscreen(false)
        video?.set(["isFullscreen": false])
        show()
    }
}

extension ClientGallery {
    private var page: CGRect {
        guard let surfaces else { return .zero }
        let found = surfaces.policy.pagerLayout(frame: size.bounds, viewport: size, insets: PlatformEdgeInsets(bottom: surfaces.chrome.bottom), item: nil).presentation
        return CGRect(x: found.minX, y: size.height - found.maxY, width: found.width, height: found.height)
    }

    private var pagerSize: CGSize {
        var result = page.size
        if let height = surfaces?.caption.height(for: result.width - 300) { result.height -= min(200, height + 120) }
        return result
    }

    private var mediaSize: CGSize {
        guard let item = deck?.id?.item else { return .zero }
        let pager = pagerSize, size = CGSize(width: Int(item.pixels.width), height: Int(item.pixels.height))
        guard item.kind == .video else {
            let fitted = size.fitted(pager)
            guard turn % 2 == 1 else { return fitted }
            let swapped = CGSize(width: fitted.height, height: fitted.width), fills = fitted.width >= pager.width - 1 || fitted.height >= pager.height - 1
            return fills ? swapped.aspectFitted(pager) : swapped.fitted(pager)
        }
        var frame = size.width == 0 || size.height == 0 ? CGSize(width: 300, height: 300) : size
        let addition = max(300 - frame.width, 300 - frame.height)
        if addition > 0 { frame = CGSize(width: frame.width + addition * (frame.width / frame.height), height: frame.height + addition) }
        return frame.fitted(pager)
    }

    private var range: ClosedRange<CGFloat> {
        guard deck?.id?.item.kind == .video else { return 0.25 ... 8 }
        let pager = pagerSize, media = mediaSize
        return 0.25 ... max(0.25, min(pager.width / max(1, media.width), pager.height / max(1, media.height)))
    }

    private var shown: CGRect {
        guard let moving else { return picture }
        let passed = min(1, (ClientPictures.now - moving.start) / Self.glide), share = CGFloat(passed * passed * (3 - 2 * passed))
        func mix(_ from: CGFloat, _ to: CGFloat) -> CGFloat { from + (to - from) * share }
        return CGRect(x: mix(moving.from.minX, picture.minX), y: mix(moving.from.minY, picture.minY), width: mix(moving.from.width, picture.width), height: mix(moving.from.height, picture.height))
    }

    private var videoFrame: CGRect { isFullscreen ? size.bounds : picture }

    private var controlsFrame: CGRect {
        let height = surfaces?.chrome.height ?? 0
        return CGRect(x: 0, y: size.height - height, width: size.width, height: height)
    }

    private var captionFrame: CGRect {
        guard let surfaces, surfaces.caption.hasText else { return .zero }
        let panel = surfaces.caption.size
        guard case let .record(plan) = surfaces.policy.decide("pagerOverlays", .double(Double(size.width)), .null, .null, GalleryInteractionPolicy.sizeValue(panel), false, .null),
              let found = plan["caption"]?.asList?.compactMap({ $0.asDouble.map { CGFloat($0) } }), found.count == 4 else { return .zero }
        return CGRect(x: found[0], y: size.height - found[1] - found[3], width: found[2], height: found[3])
    }

    private var isOverPicture: Bool { pointer.map(picture.contains) == true }

    private func fit() {
        guard let surfaces else { return }
        let content = mediaSize
        picture = LoomMagnifyViewPlan.focusedRect(container: page.size, content: LoomMagnifyViewPlan.magnifiedSize(contentSize: content, magnify: magnify, scale: CGFloat(Screen.scale))).offsetBy(dx: page.minX, dy: page.minY)
        let width = surfaces.policy.decide("pagerCaptionWidth", .double(Double(mediaSize.width)), .double(Double(pagerSize.width))).asDouble ?? 0
        surfaces.caption.lay(width: CGFloat(width))
    }

    private var layers: [Layer] {
        guard let surfaces else { return [] }
        var result: [Layer] = []
        if video != nil { result.append(Layer(name: "gallery.video", source: "screen:gallery.video", frame: videoFrame)) }
        if !isFullscreen {
            if surfaces.caption.hasText, magnify <= 1 { result.append(Layer(name: "gallery.caption", source: "screen:gallery.caption", frame: captionFrame, opacity: surfaces.caption.opacity, fade: 0.2)) }
            result.append(Layer(name: "gallery.navigation", source: "screen:gallery.navigation", frame: size.bounds))
            result.append(Layer(name: "gallery.controls", source: "screen:gallery.controls", frame: controlsFrame))
        }
        for (index, level) in (menu?.levels ?? []).enumerated() {
            result.append(Layer(name: "gallery.panel.\(index)", source: "gallery:panel.\(index)", frame: level.window(size.height)))
            result.append(Layer(name: "gallery.menu.\(index)", source: "screen:gallery.menu.\(index)", frame: level.content(size.height)))
        }
        return result
    }

    private var value: Value { ["layers": .list(layers.map(\.value))] }

    private func show() {
        guard let surfaces else { return }
        app.place(surfaces.controls, "gallery.controls")
        app.place(surfaces.navigation, "gallery.navigation")
        app.place(surfaces.caption.screen, "gallery.caption")
        app.place(video?.screen, "gallery.video")
        app.show(["gallery": value])
    }

    private func placeMenu() {
        for index in 0 ..< 4 { app.place(menu.flatMap { $0.levels.indices.contains(index) ? $0.levels[index].screen : nil }, "gallery.menu.\(index)") }
        if isOpen { show() }
    }

    func settle() -> Bool {
        guard isOpen, let window = app.window, window.size != size else { return false }
        size = window.size
        (menu, moving) = (nil, nil)
        fit()
        let value = value
        window.change(0) { $0.set("gallery", value) }
        return true
    }

    func draw(_ name: String, _ canvas: Canvas, _ rect: CGRect) -> Bool {
        guard let surfaces, let deck, name.hasPrefix("gallery:") else { return false }
        guard name == Self.surface else {
            if let index = name.split(separator: ".").last.flatMap({ Int($0) }), let menu, menu.levels.indices.contains(index) { menu.levels[index].paint(canvas, rect) }
            return true
        }
        let white = Double(surfaces.chrome.white)
        canvas.fill(rect, Ink(white, white, white, isFullscreen ? 1 : Double(surfaces.chrome.alpha)))
        for page in deck.pages.values { _ = media.large(page.item) }
        guard let item = deck.id?.item else { return true }
        if let start = moving?.start {
            if ClientPictures.now - start < Self.glide { loom_host_wake(0) } else { moving = nil }
        }
        let area = isFullscreen ? size.bounds : shown
        guard item.kind == .video else {
            (media.large(item, turn: turn) ?? (turn % 2 == 0 ? media.large(item) : nil))?.draw(canvas, area)
            return true
        }
        canvas.fill(area, Ink(0, 0, 0))
        let place = visual(item, in: area)
        if player?.film.draw(canvas, place, Radii(), at: Int64((player?.position ?? 0) * 1_000_000)) != true, turn == 0 { media.large(item)?.draw(canvas, place) }
        return true
    }

    private func visual(_ item: ClientItem, in area: CGRect) -> CGRect {
        let video = CGSize(width: Int(item.pixels.width), height: Int(item.pixels.height))
        guard isFullscreen || turn % 2 == 1 else { return area }
        let fitted = (turn % 2 == 1 ? CGSize(width: video.height, height: video.width) : video).aspectFitted(area.size)
        return CGRect(x: area.minX + floor((area.width - fitted.width) / 2), y: area.minY + floor((area.height - fitted.height) / 2), width: fitted.width, height: fitted.height)
    }
}

extension ClientGallery {
    private func tell() {
        guard let surfaces, let deck, let entry = deck.id else { return }
        let message = entry.message, item = entry.item, peer = message.author ?? message.peers[message.id.peerId]
        let id = peer.map { String($0.id.toInt64()) } ?? ""
        author = peer.map { ["id": .string(id), "title": .string(labels.person($0)), "avatar": .string(avatars.name($0))] } ?? .null
        let file = message.media.lazy.compactMap { $0 as? TelegramMediaFile }.first
        let media: Value = file == nil ? ["kind": "image"]
            : ["kind": "file", "fileName": file?.fileName.map(Value.string) ?? .null, "video": .bool(item.kind == .video), "graphic": false, "hls": false]
        surfaces.controls.send("controlsChanged", [[
            "chrome": .record(surfaces.chrome.fields),
            "entry": ["kind": "message", "ad": false, "protected": .bool(item.isGuarded), "media": media],
            "author": ["id": .string(id), "timestamp": .int(Int(message.timestamp)), "timeDifference": 0],
            "entryCanShare": false, "galleryCanShare": false,
        ]])
        surfaces.strip.show(deck.ids, index: deck.index)
    }

    private func zoomed() {
        surfaces?.controls.send("controlsChanged", [["zoom": ["value": .double(Double(magnify)), "min": .double(Double(range.lowerBound)), "max": .double(Double(range.upperBound))]]])
    }

    private func reportZoom() {
        reporting = ClientTimer(0.2, repeats: false) { [weak self] in self?.zoomed() }
        show()
    }

    private func zoom(by delta: CGFloat, at point: CGPoint, animated: Bool) {
        guard !isFullscreen else { return }
        let next = LoomMagnifyViewPlan.clampedMagnify(current: magnify, delta: delta, minMagnify: range.lowerBound, maxMagnify: range.upperBound)
        guard next != magnify else { return }
        let page = page, scale = CGFloat(Screen.scale), past = picture.offsetBy(dx: -page.minX, dy: -page.minY)
        let size = LoomMagnifyViewPlan.magnifiedSize(contentSize: mediaSize, magnify: next, scale: scale)
        let origin = LoomMagnifyViewPlan.zoomedOrigin(location: CGPoint(x: point.x - page.minX, y: point.y - page.minY), past: past, container: page.size, nextSize: size, scale: scale)
        moving = animated ? (shown, ClientPictures.now) : nil
        (magnify, picture) = (next, CGRect(origin: origin, size: size).offsetBy(dx: page.minX, dy: page.minY))
        reportZoom()
    }

    private func pan(from origin: CGPoint, by delta: CGSize) {
        let page = page, isWide = picture.width > page.width, isTall = picture.height > page.height
        guard !isFullscreen, isWide || isTall else { return }
        let wanted = CGPoint(x: isWide ? origin.x + delta.width - page.minX : picture.minX - page.minX, y: isTall ? origin.y + delta.height - page.minY : picture.minY - page.minY)
        let place = LoomMagnifyViewPlan.clampedOrigin(wanted, container: page.size, content: picture.size, scale: CGFloat(Screen.scale), clampX: isWide, clampY: isTall)
        picture.origin = CGPoint(x: place.x + page.minX, y: place.y + page.minY)
        moving = nil
        show()
    }

    private func rotate() {
        turn = (turn + 1) % 4
        player?.film.turn = turn
        (magnify, moving) = (1, nil)
        fit()
        zoomed()
        show()
    }

    private func perform(_ value: Value) {
        guard let deck, let entry = deck.id else { return }
        if case let .record(fields) = value {
            if let id = fields["select"]?.asString, let index = deck.ids.firstIndex(where: { $0.id == id }) { step(index - deck.index) }
            if let action = fields["perform"]?.asString { act(action, entry) }
            return
        }
        switch value.asString {
        case "dismiss", "close": close()
        case "openInfo": picked?("profile", [entry.message])
        case "openMessage": picked?("message", [entry.message])
        case "zoomIn": zoom(by: 0.5, at: CGPoint(x: page.midX, y: page.midY), animated: true)
        case "zoomOut": zoom(by: -0.5, at: CGPoint(x: page.midX, y: page.midY), animated: true)
        case "rotate": rotate()
        case "fastSave": if !entry.item.isGuarded { picked?("fastSave", [entry.message]) }
        case "more":
            guard let surfaces, let frame = surfaces.controls.frame(of: "more") else { return }
            trigger = CGPoint(x: controlsFrame.minX + frame.midX, y: controlsFrame.minY + frame.midY)
            surfaces.controls.send("prepareMoreMenu", [moreFacts(entry)])
        default: break
        }
    }

    private func act(_ action: String, _ entry: Entry) {
        switch action {
        case "save": picked?("saveFile", [entry.message])
        case "copy": picked?("copy", [entry.message])
        case "message": picked?("message", [entry.message])
        case "deleteMessage": picked?("delete", [entry.message])
        case "deleteAlbum": picked?("delete", album(entry).map(\.message))
        default: break
        }
    }

    private func album(_ entry: Entry) -> [Entry] {
        guard let group = entry.message.groupInfo?.stableId else { return [entry] }
        return deck?.ids.filter { $0.message.groupInfo?.stableId == group } ?? [entry]
    }

    private func moreFacts(_ entry: Entry) -> Value {
        let album = album(entry), photos = album.allSatisfy { $0.item.kind == .photo }, videos = album.allSatisfy { $0.item.kind == .video }
        let delete: Value = deletable?(entry.message) == true ? ["count": .int(album.count), "thisIsPhoto": .bool(entry.item.kind == .photo), "allPhotos": .bool(photos), "allFiles": .bool(videos)] : .null
        return ["protected": .bool(entry.item.isGuarded), "downloads": .null, "savedGif": .null, "showMessage": true, "showGallery": false, "sendHere": false, "delete": delete, "ownProfile": false, "setMain": false]
    }

    private func visit(_ link: String) { visited?(link) }

    private func present(_ arguments: [Value], for screen: Screen?) {
        guard let screen, let window = app.window, arguments.count > 1, let handler = arguments[0].asString, let items = arguments[1].asList else { return }
        let events = arguments.count > 3 ? arguments[3].fields ?? [:] : [:]
        closeMenu()
        let made = ClientGalleryMenu(app, items: items, trigger: CGPoint(x: trigger.x, y: window.size.height - trigger.y), bounds: window.size)
        made.changed = { [weak self] in self?.placeMenu() }
        made.closed = { [weak self, weak screen] picked in
            self?.menu = nil
            self?.placeMenu()
            if let name = events["close"]?.asString { screen?.send(name) }
            if let picked { screen?.send(handler, [picked]) }
        }
        made.slid = { [weak screen] id, value, final in if let name = events["slide"]?.asString { screen?.send(name, [id, .double(value), .bool(final)]) } }
        guard made.open() else { return }
        menu = made
        if let name = events["open"]?.asString { screen.send(name) }
        placeMenu()
    }

    private func closeMenu() { menu?.close() }
}

extension ClientGallery {
    private func facts(click: Bool = false) -> Value {
        ["rootHidden": false, "insideVideo": .bool(pointer.map(videoFrame.contains) == true), "insideControls": .bool(isOverPanel), "leftDown": .bool(press != nil), "click": .bool(click), "menu": .bool(menu != nil)]
    }

    private var isOverPanel: Bool {
        guard let video, let pointer else { return false }
        return video.isInside(CGPoint(x: pointer.x - videoFrame.minX, y: pointer.y - videoFrame.minY), size: videoFrame.size)
    }

    private func target(_ p: CGPoint) -> Press.Target {
        if let menu { return menu.level(at: CGPoint(x: p.x, y: size.height - p.y)) == nil ? .none : .menu }
        if isOverPanel { return .video }
        guard !isFullscreen else { return .page }
        if controlsFrame.contains(p) { return .controls }
        if let surfaces, magnify <= 1, surfaces.caption.hasText, surfaces.caption.takes(CGPoint(x: p.x - captionFrame.minX, y: p.y - captionFrame.minY), in: captionFrame.size) { return .caption }
        return .page
    }

    private func place(_ target: Press.Target) -> (screen: Screen, origin: CGPoint)? {
        switch target {
        case .menu:
            guard let menu, let level = pointer.flatMap({ menu.level(at: CGPoint(x: $0.x, y: size.height - $0.y)) }) ?? menu.levels.last else { return nil }
            return (level.screen, level.content(size.height).origin)
        case .video: return video.map { ($0.screen, videoFrame.origin) }
        case .controls: return surfaces.map { ($0.controls, controlsFrame.origin) }
        case .caption: return surfaces.map { ($0.caption.screen, captionFrame.origin) }
        case .page, .none: return nil
        }
    }

    private func track(_ input: Screen.Input, _ p: CGPoint) -> Bool {
        guard isOpen, let window = app.window, ["menu", "dialog", "locked"].allSatisfy({ !window.value($0).isTruthy }) else { return false }
        switch input {
        case let .move(held): move(p, held: held)
        case let .down(button, clicks, modifiers): down(p, button, clicks, modifiers)
        case let .up(button, clicks, modifiers): up(p, button, clicks, modifiers)
        case let .scroll(dx, dy, precise): scroll(p, dx, dy, precise)
        case let .pinch(value, phase): if phase == .began || phase == .changed, target(p) != .menu { zoom(by: CGFloat(value), at: p, animated: false) }
        case .exit:
            hover(nil, at: .zero)
            pointer = nil
            video?.screen.send("controlsPointer", [facts()])
        }
        loom_host_redraw()
        return true
    }

    private func hover(_ found: (screen: Screen, origin: CGPoint)?, at p: CGPoint) {
        if hovered !== found?.screen { hovered?.exit() }
        hovered = found?.screen
        found?.screen.move(CGPoint(x: p.x - (found?.origin.x ?? 0), y: p.y - (found?.origin.y ?? 0)), held: false)
    }

    private func hoverPage(animated: Bool) {
        guard let surfaces, let deck else { return }
        surfaces.navigation.send("pointer", [.double(Double(pointer?.x ?? size.width / 2)), .double(Double(size.width)), .bool(deck.hasPrevious), .bool(deck.hasNext), .bool(animated)])
    }

    private func move(_ p: CGPoint, held: Bool) {
        pointer = p
        if held, var press {
            if hypot(p.x - press.start.x, p.y - press.start.y) > 0 { press.isDragged = true }
            self.press = press
            if press.target == .page { pan(from: press.origin, by: CGSize(width: p.x - press.start.x, height: p.y - press.start.y)) }
            if let found = place(press.target) { found.screen.move(CGPoint(x: p.x - found.origin.x, y: p.y - found.origin.y), held: true) }
            video?.screen.send("controlsPointer", [.null])
            return
        }
        let target = target(p)
        hover(place(target), at: p)
        menu?.hover(CGPoint(x: p.x, y: size.height - p.y))
        guard let surfaces else { return }
        surfaces.controls.send("pointerMoved", [.bool(controlsFrame.contains(p))])
        let page = page, caption = captionFrame
        let near = surfaces.policy.decide("pagerCaptionHover", .double(Double(p.x - page.minX)), .double(Double(page.maxY - p.y)), .double(Double(caption.minX)), .double(Double(size.height - caption.maxY)),
                                          .double(Double(caption.width)), .double(Double(caption.height)), false)
        if surfaces.caption.hasText, let opacity = near.asDouble { surfaces.caption.fade(opacity) }
        surfaces.caption.screen.send("waitForIdle", [.bool(isOverPicture)])
        hoverPage(animated: true)
        video?.screen.send("controlsPointer", [facts()])
    }

    private func down(_ p: CGPoint, _ button: UInt32, _ clicks: Int, _ modifiers: UInt32) {
        pointer = p
        let target = target(p)
        if menu != nil, target == .none {
            press = button == 0 ? Press(target: .none, start: p, origin: .zero) : nil
            return closeMenu()
        }
        if button == 1 {
            guard target == .page, videoFrame.contains(p), !isFullscreen, let entry = deck?.id else { return }
            trigger = p
            let actions = entry.item.isGuarded ? ["message"] : ["save", "copy", "message"]
            surfaces?.controls.send("prepareContextMenu", [.list(actions.map(Value.string))])
            return
        }
        guard button == 0 else { return }
        press = Press(target: target, start: p, origin: picture.origin)
        if let found = place(target) { found.screen.down(CGPoint(x: p.x - found.origin.x, y: p.y - found.origin.y), button: button, clicks: clicks, modifiers: modifiers) }
        video?.screen.send("controlsPointer", [videoFrame.contains(p) ? facts(click: true) : .null])
    }

    private func up(_ p: CGPoint, _ button: UInt32, _ clicks: Int, _ modifiers: UInt32) {
        guard button == 0, let press else { return }
        pointer = p
        let found = place(press.target)
        self.press = nil
        func release(_ point: CGPoint) { found?.screen.up(CGPoint(x: point.x - (found?.origin.x ?? 0), y: point.y - (found?.origin.y ?? 0)), button: button, clicks: clicks, modifiers: modifiers) }
        switch press.target {
        case .none: return
        case .menu, .video:
            release(p)
            video?.screen.send("controlsPointer", [facts(click: true)])
            return
        case .controls, .caption, .page: break
        }
        guard let surfaces, let deck else { return }
        if press.isDragged, surfaces.policy.decide("pagerDragRelease", .double(Double(press.start.x - p.x)), .double(Double(p.y - press.start.y)), false).asString == "consume" { return release(Self.away) }
        guard press.target == .page else { return release(p) }
        guard !isFullscreen else {
            video?.screen.send("controlsPointer", [facts(click: true)])
            return
        }
        let x = Value.double(Double(p.x)), width = Value.double(Double(size.width))
        var action = surfaces.policy.decide("pagerClick", x, width, false, false, false, false).asString
        if action == "edge" { action = surfaces.policy.decide("pagerContentClick", x, width, .bool(deck.hasPrevious), .bool(deck.hasNext), false).asString }
        switch action {
        case "next": step(1)
        case "prev": step(-1)
        case "dismiss": close()
        default: break
        }
    }

    private func scroll(_ p: CGPoint, _ dx: Double, _ dy: Double, _ precise: Bool) {
        pointer = p
        switch target(p) {
        case .caption: surfaces?.caption.wheel(CGFloat(-dy))
        case .page: pan(from: picture.origin, by: CGSize(width: -dx, height: -dy))
        case .menu: if let found = place(.menu) { found.screen.scroll(CGPoint(x: p.x - found.origin.x, y: p.y - found.origin.y), dx: dx, dy: dy, precise: precise) }
        case .controls: if let found = place(.controls) { found.screen.scroll(CGPoint(x: p.x - found.origin.x, y: p.y - found.origin.y), dx: dx, dy: dy, precise: precise) }
        case .video, .none: break
        }
    }

    func key(_ name: String) -> Bool {
        guard isOpen else { return false }
        if let menu {
            menu.key(name)
            return true
        }
        guard let entry = deck?.id else { return true }
        let isVideo = entry.item.kind == .video
        switch name {
        case "left": step(-1)
        case "right": step(1)
        case "space": isVideo ? toggle() : close()
        case "f": if isVideo { perform(video: .fullscreen) }
        case "-": perform("zoomOut")
        case "=": perform("zoomIn")
        case "command-r": perform("rotate")
        case "command-s": if !entry.item.isGuarded { act("save", entry) }
        case "command-c": if !entry.item.isGuarded { act("copy", entry) }
        case ",", ".":
            guard let player, player.isPaused, player.duration > 0 else { break }
            perform(video: .seek(max(0, min(player.duration, player.position + (name == "." ? 1 : -1) / 30))))
        default: break
        }
        return true
    }
}
