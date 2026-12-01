import AVFAudio
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Game cues follow the silent switch and mix with the player's own music.
    try? AVAudioSession.sharedInstance().setCategory(.ambient)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let icons = FlutterMethodChannel(
      name: "beam_blips/app_icon",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    icons.setMethodCallHandler { call, result in
      guard call.method == "setAlternateIcon" else {
        result(FlutterMethodNotImplemented)
        return
      }
      let application = UIApplication.shared
      let name = call.arguments as? String
      guard application.supportsAlternateIcons, application.alternateIconName != name else {
        result(nil)
        return
      }
      application.setAlternateIconName(name) { error in
        DispatchQueue.main.async {
          if let error {
            result(FlutterError(code: "icon_change_failed", message: error.localizedDescription, details: nil))
          } else {
            result(nil)
          }
        }
      }
    }
  }
}
