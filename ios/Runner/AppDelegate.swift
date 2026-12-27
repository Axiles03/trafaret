import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private var savedBrightness: CGFloat?

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    // Full-screen number display: keep the screen awake at full brightness.
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "TrafaretDisplay")
    else { return }
    let channel = FlutterMethodChannel(
      name: "tj.trafaret/display", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "setPresentationMode" else {
        result(FlutterMethodNotImplemented)
        return
      }
      let on = (call.arguments as? [String: Any])?["on"] as? Bool ?? false
      self?.setPresentationMode(on)
      result(nil)
    }
  }

  private func setPresentationMode(_ on: Bool) {
    UIApplication.shared.isIdleTimerDisabled = on
    let screen = UIScreen.main
    if on {
      if savedBrightness == nil { savedBrightness = screen.brightness }
      screen.brightness = 1.0
    } else if let saved = savedBrightness {
      screen.brightness = saved
      savedBrightness = nil
    }
  }
}
