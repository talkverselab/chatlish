import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  // 푸시 알림(2026-12-19): 기기 토큰만 채널로 넘긴다(Firebase 없이 APNs 직접).
  private var pushToken: String?
  private var pushWaiting: [FlutterResult] = []

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(name: "chatlish/push", binaryMessenger: engineBridge.applicationRegistrar.messenger())
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return result(nil) }
      switch call.method {
      case "getToken":
        if let t = self.pushToken { return result(t) }
        self.pushWaiting.append(result)
        UIApplication.shared.registerForRemoteNotifications()
        // 토큰이 안 오면(네트워크 없음 등) 10초 뒤 빈 값으로 돌려준다.
        DispatchQueue.main.asyncAfter(deadline: .now() + 10) { self.flushPush(nil) }
      case "channels":
        result(true)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func flushPush(_ token: String?) {
    let waiting = pushWaiting
    pushWaiting.removeAll()
    waiting.forEach { $0(token) }
  }

  override func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
    pushToken = deviceToken.map { String(format: "%02x", $0) }.joined()
    flushPush(pushToken)
    super.application(application, didRegisterForRemoteNotificationsWithDeviceToken: deviceToken)
  }

  override func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
    flushPush(nil)
    super.application(application, didFailToRegisterForRemoteNotificationsWithError: error)
  }
}
