import AppWiring
import Foundation
import PlatformServices
import Postbox
import SettingsUI
import SwiftSignalKit
import TelegramCore

/// An address that the settings open (the FAQ, a link in a search result): with its instant view when the page has one, else as a plain address.
struct StartSettingsLink: SettingsSearchInAppLinkValue {
    let address: String
    var page: (webpage: TelegramMediaWebpage, anchor: String?)?

    var settingsSearchInAppLink: SettingsSearchInAppLink {
        page.map { .instantView(link: address, webpage: $0.webpage, anchor: $0.anchor) } ?? .other
    }
}

/// The hooks of `SettingsUI`, as the Mac app sets them (`SettingsWiring`). There is no updater in this program. The colour pages keep
/// their placeholder until their own hooks arrive.
enum StartSettings {
    static func install() {
        SettingsWiring.install(SettingsWiring.hooks(executeInAppLink: { link in
            if let link = link as? StartSettingsLink, link.page == nil, let url = URL(string: link.address) { Platform.current.workspace.open(url) }
        }, resolveInstantViewUrl: { account, url in
            webpagePreview(account: account, urls: [url]) |> filter { $0 != .progress } |> mapToSignal { result -> Signal<SettingsSearchInAppLinkValue, NoError> in
                guard let webpage = result.result else { return .single(StartSettingsLink(address: url)) }
                guard case let .Loaded(content) = webpage.content else { return .complete() }
                guard content.instantPage != nil else { return .single(StartSettingsLink(address: url)) }
                let anchor = url.range(of: "#").flatMap { $0.upperBound == url.endIndex ? nil : String(url[$0.upperBound...]) }
                return .single(StartSettingsLink(address: url, page: (webpage, anchor)))
            }
        }, instantViewInAppLink: { link, webpage, anchor in
            StartSettingsLink(address: link, page: (webpage, anchor))
        }, appUpdateState: { nil }))
        SelectColorHooks.install(.placeholder)
    }
}
