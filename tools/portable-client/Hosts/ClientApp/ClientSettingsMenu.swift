import CLoomHost
import ClientSession
import Foundation
import LoomCore
import Postbox
import SwiftSignalKit
import TelegramCore

final class ClientSettingsMenu {
    private unowned let app: ClientApp
    private let account: Account
    private let avatars: ClientAvatars
    private let labels: ClientLabels
    private let opening = MetaDisposable()
    private var document: Screen?

    init(_ app: ClientApp, account: Account, avatars: ClientAvatars, labels: ClientLabels) { (self.app, self.account, self.avatars, self.labels) = (app, account, avatars, labels) }

    deinit { opening.dispose() }

    func show(setPasscode: @escaping () -> Void) {
        let settings = appNotificationSettings(accountManager: app.session.manager) |> take(1)
        opening.set((combineLatest(app.session.accounts |> take(1), settings) |> deliverOnMainQueue).start(next: { [weak self] accounts, settings in
            self?.show(accounts, isMuted: settings.muteUntil >= Int32(Date().timeIntervalSince1970), setPasscode)
        }))
    }

    private func show(_ accounts: [ClientSession.AccountInfo], isMuted: Bool, _ setPasscode: @escaping () -> Void) {
        do {
            let screen = try document ?? app.screen("main.tabbar", libraries: { _ in })
            document = screen
            avatars.setAccounts(accounts)
            screen.emitted = { [weak self] name, arguments in
                if name == "menuPick" { self?.pick(arguments.first ?? .null, isMuted, setPasscode) }
                return true
            }
            let facts: [String: Value] = [
                "support": false, "privateSpace": false, "current": .string(String(account.id.int64)), "passcode": .bool(app.lock.hasPasscode), "dark": .bool(Screen.theme == "Night"), "muted": .bool(isMuted),
                "accounts": .list(accounts.map { ["id": .string(String($0.account.id.int64)), "title": .string(labels.person($0.user)), "unread": .int($0.unread)] }),
            ]
            screen.send("tabMenu", ["settings", .record(LoomRecord(facts)), .string(Locale.current.decimalSeparator ?? ".")])
        } catch {
            Log.warn("\(error)")
        }
    }

    private func pick(_ item: Value, _ isMuted: Bool, _ setPasscode: () -> Void) {
        switch ClientMenus.name(item) {
        case "lock": app.lock.lock()
        case "setPasscode": setPasscode()
        case "toggleDark":
            Screen.theme = Screen.theme == "Night" ? "Day" : "Night"
            loom_host_redraw()
        case "toggleMute":
            let until = isMuted ? 0 : Int32(Date().timeIntervalSince1970) + 2 * 60 * 60
            let _ = updateInAppNotificationSettingsInteractively(accountManager: app.session.manager) { $0.withUpdatedMuteUntil(until) }.start()
        case "account": if let id = item.asList?.last?.asString.flatMap(Int64.init) { app.session.switchToAccount(AccountRecordId(rawValue: id)) }
        default: break
        }
    }
}
