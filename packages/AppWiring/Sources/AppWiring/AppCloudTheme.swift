import ColorPalette
import Foundation
import Postbox
import SwiftSignalKit
import TelegramCore
import TelegramLinks
import TelegramMedia
import TelegramTheme
import ThemeSettings

public enum AppCloudTheme {
    public static func apply(_ cloudTheme: TelegramTheme, palette: ColorPalette? = nil, install: Bool = false, account: Account, accountManager: AccountManager<TelegramAccountManagerTypes>) -> Signal<Never, Void> {
        let cloudSettings = cloudTheme.effectiveSettings(for: palette ?? theme.colors)
        guard cloudSettings != nil || cloudTheme.file != nil else { return .complete() }
        return Signal { subscriber in
            let disposables = DisposableSet()
            func apply(_ palette: ColorPalette, associated: AssociatedWallpaper? = nil, cached: Wallpaper? = nil) {
                storeCloudTheme(cloudTheme, palette: palette, accountManager: accountManager, accent: cloudSettings?.accent, associated: associated, cached: cached)
                subscriber.putCompletion()
            }

            func cache(_ cloud: TelegramWallpaper, palette: ColorPalette, settings: WallpaperSettings? = nil) {
                let wallpaper = settings.map { Wallpaper(cloud).withUpdatedSettings($0) } ?? Wallpaper(cloud)
                disposables.add(moveWallpaperToCache(postbox: account.postbox, wallpaper: wallpaper).start(next: { cached in
                    let associated = AssociatedWallpaper(cloud: cloud, wallpaper: cloudSettings == nil ? wallpaper : cached)
                    apply(palette, associated: associated, cached: cached)
                }))
            }

            func shouldReplaceWallpaper() -> Bool {
                install || theme.wallpaper.wallpaper == theme.wallpaper.associated?.wallpaper
            }

            if let cloudSettings {
                let palette = cloudSettings.palette
                if let wallpaper = cloudSettings.wallpaper, shouldReplaceWallpaper() {
                    cache(wallpaper, palette: palette)
                } else if install, let wallpaper = palette.wallpaper.wallpaper.cloudWallpaper {
                    cache(wallpaper, palette: palette)
                } else {
                    apply(palette)
                }
            } else if let file = cloudTheme.file {
                disposables.add(cloudThemePalette(file, mediaBox: account.postbox.mediaBox).start(next: { palette in
                    guard shouldReplaceWallpaper() else { return apply(palette) }
                    switch palette.wallpaper {
                    case .none:
                        apply(palette, associated: AssociatedWallpaper(cloud: nil, wallpaper: .none))
                    case .builtin:
                        cache(.builtin(WallpaperSettings()), palette: palette, settings: WallpaperSettings())
                    case let .color(color):
                        cache(.color(color.argb), palette: palette, settings: WallpaperSettings())
                    case let .url(string):
                        guard case let .wallpaper(_, preview) = parseInAppLink(string as NSString, options: InAppLinkParsingOptions(hasContext: true)) else { return apply(palette) }
                        switch preview {
                        case let .slug(slug, settings):
                            if let cloud = theme.wallpaper.associated?.cloud, case let .file(values) = cloud, values.settings == settings {
                                cache(cloud, palette: palette, settings: settings)
                            } else {
                                disposables.add(getWallpaper(network: account.network, slug: slug).start(next: {
                                    cache($0, palette: palette, settings: settings)
                                }, error: { _ in subscriber.putCompletion() }))
                            }
                        case let .gradient(_, colors, settings):
                            let values = colors.map { $0 & 0xffffff }
                            let gradient = WallpaperSettings(colors: values, rotation: settings.rotation)
                            cache(.gradient(.init(id: nil, colors: values, settings: gradient)), palette: palette, settings: gradient)
                        }
                    }
                }))
            }
            return disposables
        }
        |> runOn(.mainQueue())
        |> deliverOnMainQueue
    }
}
