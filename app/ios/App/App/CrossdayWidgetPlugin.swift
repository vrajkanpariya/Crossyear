import Foundation
import Capacitor
import WidgetKit

/// Hands Crossyear's summary (today, streaks, this month) to the home-screen widget.
/// The app and the widget share it through the App Group below.
@objc(CrossdayWidgetPlugin)
public class CrossdayWidgetPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "CrossdayWidgetPlugin"
    public let jsName = "CrossdayWidget"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "update", returnType: CAPPluginReturnPromise)
    ]

    static let appGroup = "group.com.kanpariya.crossyear"
    static let key = "widget"

    @objc func update(_ call: CAPPluginCall) {
        let data = call.getString("data") ?? "{}"
        UserDefaults(suiteName: CrossdayWidgetPlugin.appGroup)?.set(data, forKey: CrossdayWidgetPlugin.key)
        if #available(iOS 14.0, *) {
            WidgetCenter.shared.reloadAllTimelines()
        }
        call.resolve()
    }
}
