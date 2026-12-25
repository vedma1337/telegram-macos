import ColorPalette
import Foundation
import FoundationUtils
import InAppSettings
import InputDataUI
import LoomCore
import LoomUI
import PlatformServices
import Postbox
import SettingsUI
import SwiftSignalKit
import TelegramCore
import TelegramTheme
import ThemeSettings

public enum AppSkins {
    public typealias Apply = ((any PlatformAppearanceWindow)?) -> Void

    public static let catalog: ((@escaping (Value) -> Void) -> () -> Void, (String) -> Void, (LoomCall, String, String, String) -> Void) = (
        TelegramSkins.shared.observeCatalog, TelegramSkins.shared.choose,
        { TelegramSkins.shared.manage($1, id: $2, name: $3, context: AppCall.account($0), window: AppCall.window($0)) })

    public static func install(_ skins: TelegramSkins = .shared, resolver: LoomScreenResolver, stamp: AppStamp, makeImage: @escaping (Int, Int, Data) -> LoomPixelImage?,
                               verify: @escaping (_ content: Data, _ signature: Data, _ key: Data) -> Bool) {
        TelegramSkins.verify = { bytes, signature in
            guard let key = stamp.publicKey.flatMap({ Data(base64Encoded: $0) }), key.count == 32, signature.count == 64 else { return false }
            return verify(Data("Telegram macOS Official Skin v1\0".utf8) + bytes, signature, key)
        }
        if stamp.abi != nil { TelegramSkins.requireSignatures() }
        TelegramSkins.launchStamp = { stamp.launch }
        skins.install(resolver, makeImage: makeImage)
    }

    public static func followTheme(_ accountManager: AccountManager<TelegramAccountManagerTypes>, skins: TelegramSkins = .shared, launchTheme: LaunchThemeSettings, window: PlatformWindow,
                                   appearanceChanges: Signal<Bool, NoError>, systemIsDark: @escaping () -> Bool, update: @escaping (@escaping Apply) -> Void) -> Disposable {
        let subscriptions = DisposableSet()
        func observe(_ name: Notification.Name, object: AnyObject? = nil, action: @escaping () -> Void) {
            let token = NotificationCenter.default.addObserver(forName: name, object: object, queue: nil) { _ in action() }
            subscriptions.add(ActionDisposable { NotificationCenter.default.removeObserver(token) })
        }
        subscriptions.add(ActionDisposable { (skins.persistTheme, skins.prepareAppearance) = (nil, nil) })
        let themeSettings = launchTheme.settings, launch = skins.resolve(launchTheme.settings)
        telegramUpdateTheme(updateTheme(with: launch.settings, resolvedSystemPalette: launch.skinned ? launch.settings.palette : nil), window: window as? any PlatformAppearanceWindow, animated: false)
        LoomSkinHost.unskinned = launch.skinned ? baseColors(themeSettings.palette) : nil
        let backingProperties = ValuePromise<CGFloat>(System.backingScale, ignoreRepeated: true)
        var previous = launch.settings.withUpdatedPalette(theme.colors), inputs = (themeSettings, System.backingScale), revision = 0
        var applied = (System.backingScale, ThemeIconRoles.generation, MessageBubbleStyle.generation)
        var initialTheme: LaunchThemeSettings? = launchTheme
        let themeKey = ApplicationSharedPreferencesKeys.themeSettings
        let liveTheme = accountManager.sharedData(keys: [themeKey]) |> map { view in
            LaunchThemeSettings.resolve(view.entries[themeKey], initial: &initialTheme)
        }
        skins.persistTheme = { id, dark in
            _ = updateThemeInteractivetly(accountManager: accountManager) {
                $0.skin?.id == id ? $0 : $0.applyingSkin(id, dark: dark)
            }.start()
        }
        if themeSettings.skin != nil || launch.skinned { skins.syncTheme() }
        let themeInputs = resolvedThemeInputs(settings: liveTheme, backingScale: backingProperties.get(), systemColors: systemThemeColorsSignal())
        func display(_ next: TelegramPresentationTheme, settings: ThemePaletteSettings, scale: CGFloat, base: ColorPalette?, switching: Bool) {
            let chat = previous.bubbled != settings.bubbled
            let animated = !switching && (chat || previous.fontSize == settings.fontSize && previous.palette != settings.palette
                || previous.cloudTheme?.id != settings.cloudTheme?.id || previous.palette.isDark != settings.palette.isDark
                || previous.contentFilter != settings.contentFilter || previous.fontFamily != settings.fontFamily)
            previous = settings
            LoomSkinHost.unskinned = base.map(baseColors)
            let assets = (scale, ThemeIconRoles.generation, MessageBubbleStyle.generation)
            if switching, applied == assets, theme.isEqual(next) { return }
            applied = assets
            let commit = { update { telegramUpdateTheme(next, window: $0, animated: animated, chatStyleChanged: !switching && chat) } }
            if animated { LoomAppearance.change(commit) } else { commit() }
        }
        func refresh() {
            let (stored, scale) = inputs
            let (settings, skinned) = skins.resolve(stored)
            revision &+= 1
            guard previous.palette != settings.palette || previous.bubbled != settings.bubbled || previous.wallpaper != settings.wallpaper ||
                  previous.fontSize != settings.fontSize || previous.cloudTheme != settings.cloudTheme || previous.contentFilter != settings.contentFilter ||
                  previous.fontFamily != settings.fontFamily || applied != (scale, ThemeIconRoles.generation, MessageBubbleStyle.generation) else { return }
            resourcesQueue.async { [version = revision] in
                let next = updateTheme(with: settings, resolvedSystemPalette: settings.palette, scaleFactor: scale)
                DispatchQueue.main.async {
                    if revision == version { display(next, settings: settings, scale: scale, base: skinned ? stored.palette : nil, switching: false) }
                }
            }
        }
        subscriptions.add(themeInputs.start(next: { inputs = $0; refresh() }))
        observe(LoomSkinHost.changed) { if !LoomAppearance.isChanging { refresh() } }
        skins.prepareAppearance = { runtime, ready in
            let (stored, scale) = inputs
            resourcesQueue.async { [version = revision] in
                let (settings, skinned) = TelegramSkins.resolve(stored, for: runtime)
                let next = updateTheme(with: settings, resolvedSystemPalette: settings.palette, scaleFactor: scale)
                DispatchQueue.main.async {
                    ready(skinned, { version == revision }) {
                        revision &+= 1
                        let prepared = next.withIcons(generateIcons(from: next.colors, bubbled: next.bubbled))
                        display(prepared, settings: settings, scale: scale, base: skinned ? stored.palette : nil, switching: true)
                    }
                }
            }
        }
        observe(Platform.current.application.notification(.windowDidChangeBacking), object: window) {
            System.updateScaleFactor(window.backingScaleFactor)
            backingProperties.set(System.backingScale)
        }
        subscriptions.add(followNightTheme(accountManager: accountManager, appearanceChanges: appearanceChanges, systemIsDark: systemIsDark))
        return subscriptions
    }

    private static func baseColors(_ palette: ColorPalette) -> (LoomUIContext) -> LoomUIContext {
        let style = LoomThemeStyle(colors: LoomTheme.telegram(palette, nextIcon: nil).colors)
        return { context in
            var context = context
            style.apply(to: &context.theme)
            return context
        }
    }
}
