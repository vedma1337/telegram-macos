import ClientSecurity
import Foundation
import LoomCore
import PlatformServices
import Postbox
import SwiftSignalKit
import TelegramCore

final class ClientLock {
    static let field = "coldStartLock.passcode"
    private static let hold: TimeInterval = 1

    let vault: ClientVault
    let screen: Screen
    let locked: ValuePromise<Bool>
    let enabled: ValuePromise<Bool>
    private(set) var isLocked = false
    private unowned let app: ClientApp
    private let queue = DispatchQueue(label: "client.passcode", qos: .userInitiated)
    private var touched = PlatformClock.now
    private let idle = ClientPresence.system()
    private let settings = MetaDisposable()
    private var autolock = ClientAutolock()
    private var timeout: TimeInterval?
    private var watching: ClientTimer?
    private var holding: ClientTimer?
    private var manager: AccountManager<TelegramAccountManagerTypes>?
    private var isVerifying = false
    private var isDrawn = true

    init(_ app: ClientApp, vault: ClientVault) throws {
        (self.app, self.vault) = (app, vault)
        locked = ValuePromise(vault.passcode != nil, ignoreRepeated: true)
        enabled = ValuePromise(vault.passcode != nil, ignoreRepeated: true)
        Wallpaper.usual = ColorRef(string: "#cfdfe9|#0e1621")
        screen = try app.screen("passcode.coldstart", state: ["look": ["bubbled": true, "sameColors": false]], libraries: { _ in })
        Desktop.admits = { [weak self] in self?.admits() ?? true }
        connect()
    }

    deinit { settings.dispose() }

    private func connect() {
        screen.submitted = { [weak self] _, _ in self?.submit() }
        screen.emitted = { [weak self] name, arguments in
            guard name == "command" else { return name == "start" }
            arguments.first?.asString == "reset" ? self?.forget() : self?.submit()
            return true
        }
        screen.settled = { [weak self] in
            self?.isDrawn = true
            if self?.screen.editing == false { self?.screen.focus(on: Self.field) }
            return false
        }
    }

    var hasPasscode: Bool { vault.passcode != nil }

    func attach(_ manager: AccountManager<TelegramAccountManagerTypes>) {
        self.manager = manager
        settings.set((passcodeSettingsView(manager) |> deliverOnMainQueue).start(next: { [weak self] in
            self?.timeout = $0.timeout.map(TimeInterval.init)
            self?.watch()
        }))
        refresh()
    }

    func refresh() {
        enabled.set(hasPasscode)
        watch()
        guard let manager else { return }
        let challenge = vault.challenge
        let _ = manager.transaction { $0.setAccessChallengeData(challenge) }.start()
    }

    func lock() {
        guard hasPasscode, !isLocked else { return }
        (isLocked, isDrawn) = (true, false)
        locked.set(true)
        watch()
        app.cover(true)
        screen.setText(Self.field, "")
        hold()
    }

    func run<T>(_ work: @escaping (ClientVault) -> T, _ done: @escaping (T) -> Void) {
        queue.async { [vault] in
            let result = work(vault)
            DispatchQueue.main.async { done(result) }
        }
    }

    private func submit() {
        let passcode = screen.text(Self.field)
        guard isLocked, !isVerifying, !passcode.isEmpty else { return }
        let asked = PlatformClock.now
        isVerifying = true
        publish()
        run({ $0.unlock(passcode) }) { [weak self] in self?.finish($0, since: asked) }
    }

    private func finish(_ answer: ClientVault.Answer, since asked: TimeInterval) {
        guard answer == .accepted else { return hold(Self.hold - (PlatformClock.now - asked), then: "lockRejected") }
        screen.setText(Self.field, "")
        isLocked = false
        locked.set(false)
        watch()
        hold()
        app.cover(false)
    }

    private func hold(_ seconds: TimeInterval = 0, then event: String? = nil) {
        let left = isLocked ? max(seconds, TimeInterval(vault.wait)) : 0
        isVerifying = left > 0
        holding = isVerifying ? ClientTimer(left, repeats: false) { [weak self] in self?.hold(then: event) } : nil
        publish()
        if !isVerifying, let event { _ = screen.send(event) }
    }

    private func publish() {
        screen.show(["lock": ["coldStart": .bool(manager == nil), "touchId": false, "verifying": .bool(isVerifying), "recovery": .null, "canRetry": false]])
    }

    private func forget() {
        app.ask(ClientDialog(title: "Telegram", text: text("EraseConfirmation"), ok: text("LogOutAndErase"), destructive: true), by: .lock) { [weak self] in
            guard let self, $0 == "ok" else { return }
            (self.isVerifying, self.holding) = (true, nil)
            self.publish()
            self.run({ vault in (try? ClientEraser.begin(vault)) != nil }) { [weak self] in self?.erased($0) }
        }
    }

    private func erased(_ done: Bool) {
        guard !done else { return app.leave() }
        hold()
        app.ask(ClientDialog(title: "Telegram", text: text("EraseFailed"), ok: app.strings.localized("Modal.OK"), single: true), by: .lock) { _ in }
    }

    private func text(_ name: String) -> String { app.strings.localized((manager == nil ? "ColdStart.PasslockController." : "Passcode.LockController.") + name) }

    private func admits() -> Bool {
        touched = PlatformClock.now
        check(idle: 0)
        return isDrawn
    }

    private func watch() {
        guard hasPasscode, !isLocked, timeout != nil else {
            watching = nil
            return autolock.restart()
        }
        watching = watching ?? ClientTimer(ClientAutolock.interval, repeats: true) { [weak self] in self?.ask { [weak self] in self?.check(idle: $0) } }
    }

    private func ask(_ reply: @escaping (TimeInterval) -> Void) {
        #if os(Linux) || os(Windows)
        idle(reply)
        #else
        reply(PlatformClock.now - touched)
        #endif
    }

    func check(idle: TimeInterval) {
        if watching != nil, autolock.expired(after: timeout, idle: idle) { lock() }
    }
}
