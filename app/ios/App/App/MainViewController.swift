import UIKit
import Capacitor

/// Crossyear's main screen. Registers the app's own native plugins with Capacitor.
class MainViewController: CAPBridgeViewController {
    override open func capacitorDidLoad() {
        bridge?.registerPluginInstance(CrossdayWidgetPlugin())
    }

    override var preferredStatusBarStyle: UIStatusBarStyle { .default }
}
