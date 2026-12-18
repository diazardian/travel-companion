import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: "nitikara/platform_config",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      if call.method == "hasIosGoogleSignInConfig" {
        result(Self.isGoogleSignInConfigured())
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private static func isGoogleSignInConfigured() -> Bool {
    let info = Bundle.main.infoDictionary ?? [:]
    var clientId = (info["GIDClientID"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)

    if clientId == nil || clientId?.isEmpty == true,
       let plistPath = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
       let plist = NSDictionary(contentsOfFile: plistPath) as? [String: Any],
       let plistClientId = plist["CLIENT_ID"] as? String {
      clientId = plistClientId.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    guard let resolvedId = clientId, !resolvedId.isEmpty else {
      return false
    }

    let suffix = ".apps.googleusercontent.com"
    let prefix = resolvedId.hasSuffix(suffix)
      ? String(resolvedId.dropLast(suffix.count))
      : resolvedId
    let expectedScheme = "com.googleusercontent.apps.\(prefix)".lowercased()

    guard let urlTypes = info["CFBundleURLTypes"] as? [[String: Any]] else {
      return false
    }
    for entry in urlTypes {
      if let schemes = entry["CFBundleURLSchemes"] as? [String],
         schemes.contains(where: { $0.lowercased() == expectedScheme }) {
        return true
      }
    }
    return false
  }
}
