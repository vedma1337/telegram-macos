import TelegramMedia
import InputDataUI
import InstantPageRendering
import ChatModeTypes; import CurrencyFormat
import Foundation

func installMessageTextUtilsHooks() {
    presentSlowModeTooltip = { region, text, updateText in LoomTooltip.show(at: region, text: text, updateText: updateText) }
    installMessageTextHooks(.init(currentContext: { appDelegate?.currentContext }, formatAmount: { $1 == "XTR" ? "XTR\($0)" : formatCurrencyAmount($0, currency: $1) }))
}

func installInstantPageUIHooks() {
    installInstantPageHooks(.init(highlightCode: { code, language, isDark, textColor, textFont, italicFont, mediumFont, themeKeys in
        CodeSyntax.cachedSyntax(code: code, language: language, theme: SyntaxterTheme(dark: isDark, textColor: textColor, textFont: textFont, italicFont: italicFont, mediumFont: mediumFont, themeKeys: themeKeys))
    }, audioPlayer: { appDelegate?.sharedApplicationContextValue?.sharedContext.getAudioPlayer() }))
}
