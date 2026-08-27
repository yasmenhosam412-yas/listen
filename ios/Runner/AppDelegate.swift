import Flutter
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
    return launched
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
