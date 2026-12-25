import ColorPalette
import Foundation
import Postbox
import SwiftSignalKit
import TelegramCore
import ThemeSettings

public func followCloudTheme(account: Account, accountManager: AccountManager<TelegramAccountManagerTypes>, apply: @escaping (_ cloudTheme: TelegramTheme, _ install: Bool) -> Disposable) -> Disposable {
    let passthrough = Atomic<Bool>(value: false), actualized = MetaDisposable(), applied = MetaDisposable()
    let chosen = appearanceSignal |> distinctUntilChanged(isEqual: { $0.presentation.cloudTheme == $1.presentation.cloudTheme })
        |> take(until: { _ in .init(passthrough: passthrough.swap(true), complete: false) })
        |> deliverOnMainQueue
    let following = chosen.start(next: { value in
        guard let cloudTheme = value.presentation.cloudTheme else {
            let palette = value.presentation.colors
            actualized.set(applyTheme(accountManager: accountManager, account: account, theme: nil).start())
            applied.set(updateThemeInteractivetly(accountManager: accountManager, f: { $0.withUpdatedPalette(palette).withUpdatedCloudTheme(nil) }).start())
            return
        }
        _ = applyTheme(accountManager: accountManager, account: account, theme: cloudTheme).start()
        actualized.set((actualizedTheme(account: account, accountManager: accountManager, theme: cloudTheme) |> deliverOnMainQueue).start(next: {
            applied.set(apply($0, theme.cloudTheme?.id != $0.id))
        }))
    })
    return ActionDisposable {
        following.dispose()
        actualized.dispose()
        applied.dispose()
    }
}

public func cloudThemePalette(_ file: TelegramMediaFile, mediaBox: MediaBox) -> Signal<ColorPalette, NoError> {
    Signal { subscriber in
        let disposables = DisposableSet()
        disposables.add(fetchedMediaResource(mediaBox: mediaBox, userLocation: .other, userContentType: .file, reference: .standalone(resource: file.resource)).start())
        disposables.add((mediaBox.resourceData(file.resource) |> filter { $0.complete } |> take(1)).start(next: { data in
            if let palette = data.read().flatMap({ String(data: $0, encoding: .utf8) }).flatMap({ importPalette(contents: $0) }) { subscriber.putNext(palette) }
        }))
        return disposables
    }
}

public func storeCloudTheme(_ cloudTheme: TelegramTheme, palette: ColorPalette, accountManager: AccountManager<TelegramAccountManagerTypes>, accent: PaletteAccentColor? = nil,
                            associated: AssociatedWallpaper? = nil, cached: Wallpaper? = nil) {
    _ = updateThemeInteractivetly(accountManager: accountManager, f: { settings in
        var settings = settings.withUpdatedPalette(palette).withUpdatedCloudTheme(cloudTheme)
        let updated = (palette.isDark ? settings.defaultDark : settings.defaultDay).updateCloud { current in
            let wallpaper = associated ?? current?.wallpaper ?? AssociatedWallpaper(cloud: nil, wallpaper: palette.wallpaper.wallpaper)
            return DefaultCloudTheme(cloud: cloudTheme, palette: palette, wallpaper: wallpaper)
        }
        settings = palette.isDark ? settings.withUpdatedDefaultDark(updated) : settings.withUpdatedDefaultDay(updated)
        if let associated {
            let active = cached.map { AssociatedWallpaper(cloud: associated.cloud, wallpaper: $0) } ?? associated
            settings = settings.withUpdatedDefaultIsDark(palette.isDark).updateWallpaper {
                $0.withUpdatedWallpaper(active.wallpaper).withUpdatedAssociated(active)
            }.saveDefaultWallpaper()
        }
        return accent.map { settings.withSavedAssociatedTheme().saveDefaultAccent(color: $0) } ?? settings
    }).start()
}
