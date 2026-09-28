import Flutter
import GoogleMaps
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let apiKey = dartDefine("GOOGLE_MAPS_API_KEY"), !apiKey.isEmpty {
      GMSServices.provideAPIKey(apiKey)
    }
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  /// Lee un valor de `--dart-define-from-file=env/<flavor>.json`. Flutter los
  /// expone en `DART_DEFINES` (Info.plist > DartDefines) como `KEY=VALUE` en
  /// base64 separados por comas.
  private func dartDefine(_ key: String) -> String? {
    guard let raw = Bundle.main.object(forInfoDictionaryKey: "DartDefines") as? String else {
      return nil
    }
    for encoded in raw.split(separator: ",") {
      guard let data = Data(base64Encoded: String(encoded)),
        let entry = String(data: data, encoding: .utf8),
        let separator = entry.firstIndex(of: "=")
      else { continue }
      if entry[..<separator] == key {
        return String(entry[entry.index(after: separator)...])
      }
    }
    return nil
  }
}
