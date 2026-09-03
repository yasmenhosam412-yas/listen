import Flutter
import StoreKit
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    let launched = super.application(application, didFinishLaunchingWithOptions: launchOptions)
    registerLocaleChannel()
    registerPlayStoreChannel()
    return launched
  }

  private func registerPlayStoreChannel() {
    guard let registrar = self.registrar(forPlugin: "AppPlayStoreChannel") else { return }
    let channel = FlutterMethodChannel(
      name: "com.yasmen.liste/play_store",
      binaryMessenger: registrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "requestReview":
        Self.requestStoreReview()
        result(true)
      case "openAppListing":
        result(false)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private static func requestStoreReview() {
    if #available(iOS 14.0, *) {
      let scene = UIApplication.shared.connectedScenes
        .compactMap { $0 as? UIWindowScene }
        .first { $0.activationState == .foregroundActive }
      if let scene {
        SKStoreReviewController.requestReview(in: scene)
        return
      }
    }
    SKStoreReviewController.requestReview()
  }


  private func registerLocaleChannel() {
    guard let registrar = self.registrar(forPlugin: "AppLocaleChannel") else { return }
    let channel = FlutterMethodChannel(
      name: "com.yasmen.liste/locale",
      binaryMessenger: registrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      guard call.method == "setLocale" else {
        result(FlutterMethodNotImplemented)
        return
      }
      let tag = (call.arguments as? String)?.lowercased() ?? "en"
      let lang = tag.hasPrefix("ar") ? "ar" : "en"
      let current = UserDefaults.standard.stringArray(forKey: "AppleLanguages")?.first
      if current != lang {
        UserDefaults.standard.set([lang], forKey: "AppleLanguages")
      }
      result(nil)
    }
  }
}
