import Foundation
import LoomCore
import LoomUI
import LoomCompilerXPC
#if os(macOS)
import Loom2D
import Loom3D
#endif

public enum LoomWidgetRequestFailure: String, Error {
    case notAllowed
    case busy
    case tooLarge
    case timeout
    case failed
}

public final class LoomWidgetSession {
    public typealias Request = (String, @escaping (Result<String?, LoomWidgetRequestFailure>) -> Void) -> Void

    public static let askInterval: TimeInterval = 3
    public static let maximumAskBytes = 60
    public static let maximumRequestBytes = 64
    public static let maximumResponseBytes = 1024
    public static let maximumHeight: CGFloat = 16_384
    public static let minimumHeight: CGFloat = 32
    public static let responseSlot = "response"
    public static let responseErrorSlot = "responseError"

    public static var allowedViews: [String] { LoomSandboxViews.allowedViews(.widget) }

    public let document: Document
    private var pendingState: [String: Value]
    private let theme: LoomTheme
    private let locale: String
    private let canRequest: Bool
    private let ask: (String) -> Void
    private let request: Request
    private let now: () -> TimeInterval

    private var lastAsk: TimeInterval = -.infinity
    private var requesting = false
    private var currentRuntime: () -> LoomRuntime? = { nil }
    private var refresh: () -> Void = {}
    #if os(macOS)
    public private(set) var view: LoomView?
    #endif

    public init(document: Document, state: [String: Value], theme: LoomTheme, locale: String, canRequest: Bool,
                ask: @escaping (String) -> Void, request: @escaping Request,
                now: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }) {
        self.document = document
        self.pendingState = state
        self.theme = theme
        self.locale = locale
        self.canRequest = canRequest
        self.ask = ask
        self.request = request
        self.now = now
    }

    private var initialState: [String: Value] {
        let slots = Set(document.state.map(\.name))
        return pendingState.filter { slots.contains($0.key) }
    }

    public func makeRuntime(environment: LoomEnvironment? = nil, refresh: @escaping () -> Void) -> LoomRuntime {
        if let runtime = currentRuntime() { return runtime }
        let runtime = LoomRuntime(document: document, environment: environment, initialState: initialState, libraries: LoomWidgetProfile.libraries,
                                  trust: .untrusted, maximumElements: LoomWidgetProfile.maximumElements)
        attach({ runtime }, refresh: refresh)
        return runtime
    }

    private func attach(_ runtime: @escaping () -> LoomRuntime?, refresh: @escaping () -> Void) {
        currentRuntime = runtime
        self.refresh = refresh
        pendingState = [:]
    }

    #if os(macOS)
    public func makeView(width: CGFloat) -> LoomView {
        if let view { return view }
        let view = Self.makeView(document: document, state: initialState, theme: theme, locale: locale,
                                 frame: NSRect(x: 0, y: 0, width: width, height: Self.minimumHeight))
        view.onEmit = { [weak self] name, args in
            self?.handle(name, args)
        }
        self.view = view
        attach({ [weak view] in view?.runtime }, refresh: { [weak view] in view?.updateNow() })
        view.updateNow()
        return view
    }

    public static func makeView(document: Document, state: [String: Value], theme: LoomTheme, locale: String, frame: NSRect) -> LoomView {
        Loom2D.install()
        Loom3D.install()
        var colors = theme
        colors.images = nil
        colors.symbolsOnly = true
        var ui = LoomUIContext(theme: colors, localize: { $0 })
        ui.locale = Locale(identifier: locale)
        ui.libraries = LoomWidgetProfile.libraries
        ui.usesFrameTimers = true
        ui.maximumElements = LoomWidgetProfile.maximumElements
        ui.virtualizesLists = false
        LoomSandboxNatives.installed.apply(to: &ui)
        let view = LoomView(document: document, context: ui, initialState: state, frame: frame, trust: .untrusted, startsSources: false)
        view.routesKeys = true
        view.setPlaybackActive(false)
        return view
    }
    #endif

    public func handle(_ name: String, _ args: [Value]) {
        guard args.count == 1, let text = args[0].asString else { return }
        switch name {
        case "ask":
            performAsk(text)
        case "request":
            performRequest(text)
        default:
            break
        }
    }

    private func performAsk(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.utf8.count <= LoomWidgetSession.maximumAskBytes, !trimmed.hasPrefix("/") else { return }
        guard currentRuntime()?.isHandlingDirectInput == true else { return }
        let time = now()
        guard time - lastAsk >= LoomWidgetSession.askInterval else { return }
        lastAsk = time
        ask(trimmed)
    }

    private func performRequest(_ data: String) {
        guard canRequest else {
            deliver(.failure(.notAllowed))
            return
        }
        guard !data.isEmpty, data.utf8.count <= LoomWidgetSession.maximumRequestBytes else {
            deliver(.failure(.tooLarge))
            return
        }
        guard !requesting else {
            deliver(.failure(.busy))
            return
        }
        requesting = true
        request(data) { [weak self] result in
            let finish = {
                guard let self else { return }
                self.requesting = false
                self.deliver(result)
            }
            if Thread.isMainThread { finish() } else { DispatchQueue.main.async(execute: finish) }
        }
    }

    private func deliver(_ result: Result<String?, LoomWidgetRequestFailure>) {
        guard let runtime = currentRuntime() else { return }
        switch result {
        case let .success(answer):
            let text = answer.map { String(decoding: Array($0.utf8.prefix(LoomWidgetSession.maximumResponseBytes)), as: UTF8.self) } ?? ""
            runtime.set(LoomWidgetSession.responseErrorSlot, .null)
            runtime.set(LoomWidgetSession.responseSlot, .string(text))
        case let .failure(failure):
            runtime.set(LoomWidgetSession.responseErrorSlot, .string(failure.rawValue))
        }
        refresh()
    }

    #if os(macOS)
    public func height(for width: CGFloat, fixed: CGFloat) -> CGFloat {
        if fixed > 0 { return min(max(fixed, LoomWidgetSession.minimumHeight), LoomWidgetSession.maximumHeight) }
        let view = makeView(width: width)
        let size = view.layoutEngine.size(view.runtime.root, CGSize(width: width, height: .infinity))
        guard size.height.isFinite else { return LoomWidgetSession.maximumHeight }
        return min(max(ceil(size.height), LoomWidgetSession.minimumHeight), LoomWidgetSession.maximumHeight)
    }
    #endif
}
