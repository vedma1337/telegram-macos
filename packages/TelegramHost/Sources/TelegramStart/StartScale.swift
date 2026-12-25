import Foundation
import InAppSettings
import LoomNavigation
import LoomUI
import PlatformServices
import SwiftSignalKit

final class StartScale: LoomHostView {
    private let interface = (FastSettings.interfaceScaleSignal |> deliverOnMainQueue).start(next: LoomWindowScale.shared.setPercent)

    deinit { interface.dispose() }

    override func viewDidChangeBackingProperties() {
        guard let window else { return }
        System.updateScaleFactor(window.backingScaleFactor)
        NotificationCenter.default.post(name: Platform.current.application.notification(.windowDidChangeBacking), object: window)
    }
}
