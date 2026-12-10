import Flutter
import UIKit
import Vision

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterPluginRegistrant {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    pluginRegistrant = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func register(with registry: FlutterPluginRegistry) {
    GeneratedPluginRegistrant.register(with: registry)
    if let registrar = registry.registrar(forPlugin: "1212Notifications") {
      let channel = FlutterMethodChannel(
        name: "app_1212/notifications", binaryMessenger: registrar.messenger())
      channel.setMethodCallHandler { call, result in
        guard call.method == "openSettings" else {
          result(FlutterMethodNotImplemented)
          return
        }
        let settings: String
        if #available(iOS 16.0, *) {
          settings = UIApplication.openNotificationSettingsURLString
        } else {
          settings = UIApplication.openSettingsURLString
        }
        guard let url = URL(string: settings) else { result(false); return }
        DispatchQueue.main.async {
          UIApplication.shared.open(url, options: [:]) { result($0) }
        }
      }
    }
    if let registrar = registry.registrar(forPlugin: "1212Support") {
      let support = FlutterMethodChannel(name: "app_1212/support", binaryMessenger: registrar.messenger())
      support.setMethodCallHandler { call, result in
        guard call.method == "composeEmail",
              let args = call.arguments as? [String: String],
              let email = args["email"], email == "1212app.support@gmail.com" else {
          result(FlutterMethodNotImplemented); return
        }
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = email
        components.queryItems = [URLQueryItem(name: "subject", value: args["subject"] ?? "1212 Support"),
                                 URLQueryItem(name: "body", value: args["body"] ?? "")]
        guard let url = components.url else { result(false); return }
        DispatchQueue.main.async { UIApplication.shared.open(url, options: [:]) { result($0) } }
      }
    }
    if let registrar = registry.registrar(forPlugin: "1212PhotoRecognition") {
      let channel = FlutterMethodChannel(
        name: "app_1212/photo_recognition",
        binaryMessenger: registrar.messenger()
      )
      channel.setMethodCallHandler { call, result in
        guard call.method == "classifyPhoto",
              let arguments = call.arguments as? [String: Any],
              let path = arguments["path"] as? String else {
          result(FlutterMethodNotImplemented)
          return
        }
        DispatchQueue.global(qos: .userInitiated).async {
          do {
            let request = VNClassifyImageRequest()
            let textRequest = VNRecognizeTextRequest()
            textRequest.recognitionLevel = .accurate
            textRequest.recognitionLanguages = ["en-US", "zh-Hant"]
            let handler = VNImageRequestHandler(url: URL(fileURLWithPath: path), options: [:])
            try handler.perform([request])
            var labels = (request.results ?? [])
              .filter { $0.confidence >= 0.65 }
              .sorted { $0.confidence > $1.confidence }
              .map { $0.identifier }
            // Packaging text can identify products the broad image labels miss.
            if (try? handler.perform([textRequest])) != nil {
              labels += (textRequest.results ?? []).compactMap {
                $0.topCandidates(1).first.map { "text:" + $0.string }
              }
            }
            DispatchQueue.main.async { result(labels) }
          } catch {
            DispatchQueue.main.async {
              result(FlutterError(
                code: "photo_recognition_failed",
                message: error.localizedDescription,
                details: nil
              ))
            }
          }
        }
      }
    }
  }
}
