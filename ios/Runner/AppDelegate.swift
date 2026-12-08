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

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "AppIcon") {
      AppIcon.register(messenger: registrar.messenger())
    }
  }
}

/// Ícone do app: o anel do mês em 25, 50, 75 ou 100%, conforme o que resta do salário
/// (lib/data/app_icon.dart). O de 75% é o principal (AppIcon); os outros são ícones
/// alternativos (AppIcon-25, AppIcon-50 e AppIcon-100, em Assets.xcassets).
enum AppIcon {
  static let levels = [100, 75, 50, 25]
  static let mainLevel = 75

  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "financasync/app_icon", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      guard call.method == "setLevel" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let level = call.arguments as? Int, levels.contains(level) else {
        result(FlutterError(code: "nivel_invalido", message: "nível de ícone inválido", details: nil))
        return
      }
      setLevel(level, result: result)
    }
  }

  private static func setLevel(_ level: Int, result: @escaping FlutterResult) {
    let app = UIApplication.shared
    let name: String? = level == mainLevel ? nil : "AppIcon-\(level)"
    guard app.supportsAlternateIcons, app.alternateIconName != name else {
      result(nil)
      return
    }
    app.setAlternateIconName(name) { error in
      DispatchQueue.main.async {
        if let error = error {
          result(FlutterError(code: "falha", message: error.localizedDescription, details: nil))
        } else {
          result(nil)
        }
      }
    }
  }
}
