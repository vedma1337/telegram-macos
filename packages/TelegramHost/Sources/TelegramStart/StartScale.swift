import Foundation
import LoomNavigation
import LoomUI
import PlatformServices

final class StartScale: LoomHostView {
    override func viewDidChangeBackingProperties() {
        guard let window else { return }
        System.updateScaleFactor(window.backingScaleFactor)
        NotificationCenter.default.post(name: Platform.current.application.notification(.windowDidChangeBacking), object: window)
    }
}
