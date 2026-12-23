import CLoomHost
import ClientSecurity
import ClientSession
import Foundation
import LoomCore
import LoomTelegramAPI
import PlatformServices
import Postbox
import SwiftSignalKit
import TelegramCore

final class ClientApp {
    static let version = "12.0"

    let strings: Environment
    let events: ClientEvents
    private(set) var session: ClientSession!
    private(set) var lock: ClientLock!
    let presence: ClientPresence
    var sample: Bool { options.sample }
    var isWalking: Bool { options.walk > 0 }
    private let options: ClientOptions
    private let folder: URL
    private(set) var window: Screen?
    private(set) var screens: [String: Screen] = [:]
    private var auth: ClientAuth?
    private var wanted: String?
    private(set) var main: ClientMain?
    private var walk: ClientWalk?
    private(set) var proxies: ClientProxies?
    var art: ((String, Canvas, CGRect) -> Bool)?
    private let gate = ClientGate<ClientDialog>()
    private var levels: [[Value]] = []
    private var picked: ((Value) -> Void)?
    private var slid: ((Double) -> Void)?
    private var escaped = false
    private var toasting: ClientTimer?
    private let state = MetaDisposable()
    private let adopting = MetaDisposable()
    private var theme: ClientTheme?
    private var waiting: [ClientRoute] = []

    init(_ options: ClientOptions, presence: ClientPresence? = nil) throws {
        self.options = options
        self.presence = presence ?? ClientPresence(isUsed: options.rest.contains("--shot"))
        folder = try options.documents ?? Self.find()
        strings = try Environment(folder.deletingLastPathComponent().appendingPathComponent("assets/Localizable.strings"))
        events = try ClientEvents(strings, folder: folder)
        let theme = ClientTheme(explicit: options.rest.contains("--theme") ? try settings("client.window").resolvedTheme(mockTheme: nil) : nil, application: Platform.current.application) {
            Screen.theme = $0
            loom_host_redraw()
        }
        Screen.theme = theme.name
        self.theme = theme
        let window = try screen("client.window", libraries: { _ in })
        window.embedded = { [weak self] in $0 == "screen:lock" ? self?.lock.screen : $0.hasPrefix("screen:") ? self?.screens[String($0.dropFirst(7))] : nil }
        window.emitted = { [weak self] name, arguments in self?.handle(name, arguments) ?? false }
        window.draw { [weak self] in self?.art?($0, $1, $2) ?? false }
        window.settled = { [weak self] in
            self?.placeFocus()
            return self?.main?.gallery.settle() ?? false
        }
        self.window = window
        lock = try ClientLock(self, vault: ClientVault(root: options.root, secrets: options.sample ? nil : ClientServices.secrets, warn: { Logger.shared.log("Client", $0) }))
        if !lock.hasPasscode { try open() }
        Desktop.back = { [weak self] in self?.escape() ?? false }
        Desktop.taken = { [weak self] in ($0 == "command-l" ? self?.lockByShortcut() : self?.scroll($0)) ?? false }
    }

    private func placeFocus() {
        guard let window else { return }
        if let wanted, window.focus(on: wanted) {
            self.wanted = nil
        } else if !isEditing {
            let chat = window.value("chat") != .null, found = window.pressedAt.x < screens["search"]?.size.width ?? 0
            _ = window.focus(on: window.value("searching").isTruthy && (found || !chat) ? "search" : "draft")
        }
    }

    private var isEditing: Bool { window?.editing == true || screens.values.contains(where: \.editing) }

    private func lockByShortcut() -> Bool {
        guard !gate.isLocked, let main else { return true }
        lock.hasPasscode ? lock.lock() : main.showPasscode()
        return true
    }

    private func scroll(_ name: String) -> Bool {
        guard !gate.isLocked, let window else { return false }
        if window.value("gallery") != .null {
            return ["menu", "dialog"].allSatisfy { window.value($0) == .null } && main?.gallery.key(name) == true
        }
        guard ["pageup", "pagedown"].contains(name), let history = screens["history"], !screens.values.contains(where: \.editing) else { return false }
        guard !window.value("finding").isTruthy, ["page", "menu", "dialog", "modal"].allSatisfy({ window.value($0) == .null }) else { return false }
        history.key(name, modifiers: 0)
        return true
    }

    private func escape() -> Bool {
        if !gate.isLocked, let settings = screens["settings"], settings.editing, let window, ["menu", "dialog", "modal", "gallery"].allSatisfy({ window.value($0) == .null }) {
            settings.show(["query": ""])
            settings.key("escape", modifiers: 0)
            return true
        }
        escaped = true
        return window?.send("escape") == true && escaped
    }

    deinit {
        state.dispose()
        adopting.dispose()
    }

    private static func find() throws -> URL {
        var base = Bundle.main.executableURL?.resolvingSymlinksInPath().deletingLastPathComponent() ?? URL(fileURLWithPath: ".")
        while base.pathComponents.count > 1 {
            let folder = base.appendingPathComponent("app/fixtures")
            if FileManager.default.fileExists(atPath: folder.appendingPathComponent("client.window.loom").path) { return folder }
            base.deleteLastPathComponent()
        }
        throw Failure("no app folder beside the executable; pass --documents")
    }

    func settings(_ id: String) throws -> Options {
        var made = try Options([ClientScreens.file(id, in: folder).path] + options.rest)
        made.mock = nil
        if made.size == nil { made.size = CGSize(width: 900, height: 640) }
        return made
    }

    func document(_ id: String) throws -> Document {
        let options = try settings(id)
        guard let file = options.screen else { throw Failure("no document \(id)") }
        return try Screen.compiled(file, Prelude.cached(options.prelude))
    }

    func screen(_ id: String, background: String? = nil, state: [String: Value] = [:], backend: @escaping (LoomAppDataScope) -> (any LoomAppDataBackend)? = { _ in nil }, libraries: @escaping (LoomLibraries) -> Void) throws -> Screen {
        var settings = try settings(id)
        Log.verbose = settings.verbose
        settings.background = background
        let library = ClientLibraries(self, backend: backend, extend: libraries)
        let made = try Screen(settings, state: state, host: library)
        library.screen = made
        made.opened = { [weak self] in self?.visit($0) }
        return made
    }

    private func open() throws {
        session = try ClientSession(vault: lock.vault, testing: !options.production, version: Self.version, device: "Portable client", online: !options.sample,
                                    present: options.sample ? nil : presence.changes, locked: lock.locked.get())
        lock.attach(session.manager)
    }

    func start() {
        guard let session else { return lock.lock() }
        state.set((session.state.get() |> deliverOnMainQueue).start(next: { [weak self] in self?.apply($0) }))
        session.start()
        options.links.forEach(visit)
    }

    func run() throws -> Bool {
        guard let window else { return false }
        defer { main?.shutdown() }
        if !options.rest.contains("--shot") {
            ClientWindow.shown = .host
            presence.follow()
        }
        return try Desktop.run(window, settings("client.window"))
    }

    private func reset() {
        adopting.set(nil)
        proxies?.close()
        proxies = nil
        screens = [:]
        auth = nil
        walk = nil
        main = nil
        art = nil
        wanted = nil
        gate.clear()
        (picked, slid) = (nil, nil)
        levels.removeAll()
        toasting = nil
        window?.show(["stage": "loading", "notice": "", "chat": .null, "draft": "", "quote": .null, "forwarding": "", "sharing": "",
                      "attached": [], "attachedLast": "", "folders": false, "contacts": .null, "place": .null,
                      "settings": false, "page": .null, "modal": .null, "searching": false, "search": "", "menu": .null, "reactions": [], "keyboard": .null, "toast": ""])
        present()
    }

    private func apply(_ state: ClientSession.State) {
        do {
            switch state {
            case .loading:
                reset()
            case let .signIn(account) where options.sample:
                reset()
                let samples = folder.deletingLastPathComponent().appendingPathComponent("assets/sample")
                adopting.set(ClientSample.adopt(account, session, samples: samples).start())
            case let .signIn(account):
                guard auth?.account.id != account.id else { return }
                reset()
                proxies = ClientProxies(self, network: account.network)
                let made = try ClientAuth(self, account: account)
                auth = made
                screens["auth"] = made.root
                window?.show(["stage": "auth"])
            case let .ready(account):
                guard main?.account.id != account.id else { return }
                reset()
                proxies = ClientProxies(self, network: account.network)
                if options.sample { ClientSample.serve(account) }
                let made = try ClientMain(self, account: account)
                main = made
                if isWalking { walk = ClientWalk(made, count: options.walk) }
            }
        } catch {
            fail(error)
        }
        followWaiting()
        loom_host_redraw()
    }

    private func fail(_ error: Error) {
        Log.warn("\(error)")
        window?.show(["stage": "loading", "notice": .string("\(error)")])
    }

    func cover(_ locked: Bool) {
        gate.set(locked: locked)
        if locked {
            (picked, slid, levels) = (nil, nil, [])
            unfold()
            window?.exit()
            proxies?.close()
            main?.hide()
        }
        present()
        window?.show(["locked": .bool(locked)])
        guard !locked else { return }
        guard session == nil else { return followWaiting() }
        do {
            try open()
            start()
        } catch {
            fail(error)
        }
    }

    func leave() {
        guard let session else { return restart() }
        let _ = (session.logoutAll() |> timeout(5, queue: .mainQueue(), alternate: .single(())) |> take(1) |> deliverOnMainQueue).start(next: { [weak self] in self?.restart() })
    }

    private func restart() {
        if !options.rest.contains("--shot") {
            ClientInstance.release()
            let next = Process()
            next.executableURL = Bundle.main.executableURL
            next.arguments = Array(CommandLine.arguments.dropFirst())
            try? next.run()
        }
        exit(0)
    }

    func visit(_ link: String) { follow(ClientRoute(link)) }

    private func followWaiting() {
        let routes = waiting
        waiting = []
        routes.forEach(follow)
    }

    private func follow(_ route: ClientRoute) {
        switch route {
        case _ where gate.isLocked: waiting.append(route)
        case let .web(url): if !Platform.current.workspace.open(url) { loom_host_open_url(url.absoluteString) }
        case _ where proxies == nil: waiting.append(route)
        case let .proxy(server): proxies?.offer(server)
        case let .chat(target, message, action) where main != nil: main?.follow(target, message: message, action: action)
        case let .share(text) where main != nil: main?.share(text)
        case let .invite(hash) where main != nil: main?.join(hash)
        case let .folder(slug) where main != nil: main?.addFolder(slug)
        case .chat, .invite, .share, .folder: waiting.append(route)
        case .unsupported: refuse()
        case .rejected: ask(ClientDialog(text: strings.localized("InAppLinks.InvalidWalletLink"), single: true)) { _ in }
        }
    }

    func refuse() { ask(ClientDialog(title: strings.localized("Chat.Message.OpenLink"), text: strings.localized("MediaCell.Unsupported"), single: true)) { _ in } }

    func place(_ screen: Screen?, _ name: String) {
        screens[name] = screen
        loom_host_redraw()
    }

    func show(_ values: [String: Value]) { window?.show(values) }

    func focus(_ field: String) {
        wanted = field
        loom_host_redraw()
    }

    private func handle(_ name: String, _ arguments: [Value]) -> Bool {
        switch name {
        case "answered":
            guard let done = gate.next() else { return true }
            present()
            done(arguments.first?.asString ?? "")
        case "menuPick": pick(arguments.first?.asInt ?? -1)
        case "menuClosed": pick(nil)
        case "menuRow": if arguments.count > 2 { arguments[2].asDouble.map { slid?($0) } }
        case "reactionPick":
            let done = picked
            pick(nil)
            done?(["react", arguments.first ?? .null])
        case "escapeUnused": escaped = false
        default: return !gate.isLocked && (proxies?.handle(name) == true || main?.handle(name, arguments) == true)
        }
        return true
    }

    func toast(_ text: String) {
        window?.show(["toast": .string(text)])
        toasting = ClientTimer(3, repeats: false) { [weak self] in
            self?.toasting = nil
            self?.window?.show(["toast": ""])
            loom_host_redraw()
        }
        loom_host_redraw()
    }

    func ask(_ dialog: ClientDialog, by owner: ClientGate<ClientDialog>.Owner = .account, _ done: @escaping (String) -> Void) {
        gate.ask(dialog, by: owner, done)
        present()
    }

    private func present() {
        guard let dialog = gate.question else {
            window?.show(["dialog": .null])
            return
        }
        let cancel = dialog.single ? "" : dialog.cancel.isEmpty ? dialog.third.isEmpty ? strings.localized("Alert.Cancel") : "" : dialog.cancel
        window?.show(["dialog": [
            "title": .string(dialog.title), "text": .string(dialog.text), "ok": .string(dialog.ok.isEmpty ? strings.localized("Alert.OK") : dialog.ok),
            "cancel": .string(cancel), "third": .string(dialog.third), "destructive": .bool(dialog.destructive),
        ]])
    }

    func choose(_ items: [Value], reactions: [Value] = [], slid: ((Double) -> Void)? = nil, _ done: @escaping (Value) -> Void) {
        guard !items.isEmpty || !reactions.isEmpty, !gate.isLocked else { return }
        (picked, self.slid) = (done, slid)
        levels = [items]
        let point = window?.pressedAt ?? .zero
        offer(reactions)
        window?.show(["reactions": .list(reactions), "slide": .null, "menuAt": ["x": .double(Double(point.x)), "y": .double(Double(point.y))]])
        unfold()
    }

    private func offer(_ reactions: [Value]) {
        let keys = reactions.compactMap { $0.fields?["key"]?.asString }
        let bar = keys.isEmpty ? nil : try? screen("chat.reactions.bar", background: "#00000000", state: ["items": .list(reactions), "size": [260, 60], "glass": true, "lite": true, "bubble": false, "frostColor": "vibrant", "dark": .bool(Screen.theme == "Night")], libraries: { _ in })
        bar?.emitted = { [weak self] name, arguments in
            if name == "add", let key = arguments.first?.asString, keys.contains(key) { self?.handle("reactionPick", [.string(key)]) }
            return true
        }
        bar?.draw { [weak self, weak bar] name, canvas, rect in
            let key = String(name.dropFirst(15)), glyph = ClientReactions.reaction(key).map(ClientReactions.glyph) ?? ""
            return name.hasPrefix("reactions:item:") && self?.main?.media.draw("chat-reaction-emoji:" + (glyph.isEmpty ? key.replacingOccurrences(of: "custom:", with: "") : glyph), canvas, rect.insetBy(dx: 5, dy: 4), on: bar) == true
        }
        place(bar, "reactions")
    }

    private func unfold() { window?.show(["menu": levels.last.map { .list(ClientMenus.shown($0, back: levels.count > 1 ? strings.localized("Navigation.back") : nil)) } ?? .null]) }

    private func pick(_ index: Int?) {
        let lead = levels.count > 1 ? 2 : 0
        if let index, index < lead {
            levels.removeLast()
            return unfold()
        }
        let item = index.flatMap { index in levels.last.flatMap { $0.indices.contains(index - lead) ? $0[index - lead] : nil } }
        if let inner = item?.fields?["items"]?.asList {
            levels.append(inner)
            return unfold()
        }
        let done = picked
        (picked, slid, levels) = (nil, nil, [])
        place(nil, "reactions")
        window?.show(["reactions": []])
        unfold()
        if let index, let item { done?(item.fields?["id"] ?? .int(index - lead)) }
    }
}
