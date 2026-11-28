import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var alertChannel: FlutterMethodChannel?

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "PupilCallAlerts") else { return }
    let channel = FlutterMethodChannel(name: "madrasa/pupil_call_alerts", binaryMessenger: registrar.messenger())
    alertChannel = channel
    channel.setMethodCallHandler { call, result in
      guard call.method == "register" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let env = Bundle.main.infoDictionary?["MadrasaPushEnvironment"] as? String,
            ["production", "development"].contains(env) else {
        result(nil)
        return
      }
      UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { allowed, _ in
        DispatchQueue.main.async {
          if allowed { UIApplication.shared.registerForRemoteNotifications() }
          result(nil)
        }
      }
    }
  }

  override func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken token: Data) {
    super.application(application, didRegisterForRemoteNotificationsWithDeviceToken: token)
    guard let env = Bundle.main.infoDictionary?["MadrasaPushEnvironment"] as? String else { return }
    alertChannel?.invokeMethod("registered", arguments: [
      "token": token.map { String(format: "%02x", $0) }.joined(),
      "environment": env,
    ])
  }
}
