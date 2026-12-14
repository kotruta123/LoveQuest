import Flutter
import UIKit
import UserNotifications
import WidgetKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self
    GeneratedPluginRegistrant.register(with: self)
    if let controller = window?.rootViewController as? FlutterViewController {
      let channel = FlutterMethodChannel(
        name: "app.hugshuffle.couples/widget", binaryMessenger: controller.binaryMessenger)
      channel.setMethodCallHandler { call, result in
        guard call.method == "update", let text = call.arguments as? String else {
          result(FlutterMethodNotImplemented)
          return
        }
        let group = "group.app.hugshuffle.couples"
        guard FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) != nil,
              let shared = UserDefaults(suiteName: group) else {
          result(FlutterError(code: "app_group", message: "Widget sharing unavailable", details: nil))
          return
        }
        shared.set(text, forKey: "widgetDetail")
        WidgetCenter.shared.reloadTimelines(ofKind: "CoupleWidget")
        result(nil)
      }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
