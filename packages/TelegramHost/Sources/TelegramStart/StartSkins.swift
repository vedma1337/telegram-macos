import AppWiring
import ContentDigest
import Foundation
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

enum StartSkins {
    static func install(_ environment: LoomUIEnvironment, stamp: AppStamp) {
        TelegramSkins.acceptsImports = false
        AppSkins.install(resolver: environment.resolver, stamp: stamp, makeImage: picture) { Ed25519.isValidSignature($1, for: $0, publicKey: $2) }
        TelegramSkins.shared.launch()
    }

    static func followTheme(_ accountManager: AccountManager<TelegramAccountManagerTypes>, window: PlatformWindow, appearanceChanges: Signal<Bool, NoError>, systemIsDark: @escaping () -> Bool) -> Disposable {
        let key = ApplicationSharedPreferencesKeys.themeSettings, theme = MetaDisposable()
        let stored = (accountManager.sharedData(keys: [key]) |> take(1) |> deliverOnMainQueue).start(next: {
            theme.set(AppSkins.followTheme(accountManager, launchTheme: LaunchThemeSettings($0.entries[key]), window: window, appearanceChanges: appearanceChanges, systemIsDark: systemIsDark) { $0(nil) })
        })
        return ActionDisposable {
            stored.dispose()
            theme.dispose()
        }
    }

    static func picture(width: Int, height: Int, straight: Data) -> LoomPixelImage? {
        let row = width.multipliedReportingOverflow(by: 4), count = row.partialValue.multipliedReportingOverflow(by: height)
        guard width > 0, height > 0, !row.overflow, !count.overflow, count.partialValue == straight.count else { return nil }
        var pixels = [UInt8](straight)
        for start in stride(from: 0, to: pixels.count, by: 4) {
            let alpha = Int(pixels[start + 3])
            let (red, green, blue) = (Int(pixels[start]), Int(pixels[start + 1]), Int(pixels[start + 2]))
            (pixels[start], pixels[start + 1], pixels[start + 2]) = (UInt8((blue * alpha + 127) / 255), UInt8((green * alpha + 127) / 255), UInt8((red * alpha + 127) / 255))
        }
        return LoomPixelImage(width: width, height: height, bytesPerRow: row.partialValue, pixels: pixels)
    }
}
