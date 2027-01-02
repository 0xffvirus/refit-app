import ActivityKit
import AudioToolbox
import Flutter
import UIKit
import flutter_local_notifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // An answer on a notification runs Dart without the app, and needs its
    // plugins.
    FlutterLocalNotificationsPlugin.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
    }
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    Sounds.listen(engineBridge.applicationRegistrar.messenger())
    Icons.listen(engineBridge.applicationRegistrar.messenger())
    if #available(iOS 17.0, *) {
      LiveActivities.listen(engineBridge.applicationRegistrar.messenger())
    }
  }
}

/// The short sounds of the app, as system sounds: they follow the silent switch
/// and leave music playing. The other side is `lib/services/sounds.dart`.
@MainActor
enum Sounds {
  private static var loaded: [String: SystemSoundID] = [:]

  static func listen(_ messenger: FlutterBinaryMessenger) {
    FlutterMethodChannel(name: "dibs/sounds", binaryMessenger: messenger)
      .setMethodCallHandler { call, result in
        switch call.method {
        case "load": load(call.arguments as? [String: String] ?? [:])
        case "play":
          if let id = loaded[call.arguments as? String ?? ""] { AudioServicesPlaySystemSound(id) }
        default: return result(FlutterMethodNotImplemented)
        }
        result(nil)
      }
  }

  private static func load(_ files: [String: String]) {
    for (name, file) in files where loaded[name] == nil {
      let key = FlutterDartProject.lookupKey(forAsset: file)
      guard let url = Bundle.main.url(forResource: key, withExtension: nil) else { continue }
      var id: SystemSoundID = 0
      if AudioServicesCreateSystemSoundID(url as CFURL, &id) == kAudioServicesNoError {
        loaded[name] = id
      }
    }
  }
}

/// The icon on the home screen. The other side is `lib/services/home_icon.dart`.
@MainActor
enum Icons {
  static func listen(_ messenger: FlutterBinaryMessenger) {
    FlutterMethodChannel(name: "dibs/icon", binaryMessenger: messenger)
      .setMethodCallHandler { call, result in
        switch call.method {
        case "now": result(UIApplication.shared.alternateIconName)
        case "set":
          // iOS says itself that it has changed.
          UIApplication.shared.setAlternateIconName(call.arguments as? String) { error in
            let failed = error != nil
            Task { @MainActor in
              result(failed ? FlutterError(code: "icon", message: nil, details: nil) : nil)
            }
          }
        default: result(FlutterMethodNotImplemented)
        }
      }
  }
}

/// What the lock screen shows while the app is away. The other side is
/// `lib/services/live_activity.dart`.
@available(iOS 17.0, *)
@MainActor
enum LiveActivities {
  static func listen(_ messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "dibs/live", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      let data = call.arguments as? [String: Any] ?? [:]
      Task { @MainActor in
        switch call.method {
        case "rest": await rest(data)
        case "endRest": await end(RestAttributes.self)
        case "fast": await fast(data)
        case "endFast": await end(FastAttributes.self)
        default: return result(FlutterMethodNotImplemented)
        }
        result(nil)
      }
    }
    RestIntent.answer = { what in
      await withCheckedContinuation { continuation in
        channel.invokeMethod(what, arguments: nil) { reply in
          continuation.resume(returning: reply as? Bool ?? false)
        }
      }
    }
    // One that was left when the system closed the app: its workout has no
    // rest any more. Not while a button on it has the app running unseen.
    Task {
      for await _ in NotificationCenter.default
        .notifications(named: UIApplication.didBecomeActiveNotification).map({ _ in () })
      {
        return await end(RestAttributes.self)
      }
    }
  }

  private static func date(_ value: Any?) -> Date? {
    (value as? NSNumber).map { Date(timeIntervalSince1970: $0.doubleValue / 1000) }
  }

  private static func rest(_ data: [String: Any]) async {
    let now = Date.now
    let ends = date(data["ends"]).map { max($0, now) } ?? now
    let total = (data["total"] as? NSNumber)?.doubleValue ?? 0
    func words(_ key: String) -> String { data[key] as? String ?? "" }
    let state = RestAttributes.ContentState(
      starts: min(ends.addingTimeInterval(-total), now), ends: ends,
      exercise: words("exercise"), next: words("next"), set: words("set"), done: words("done"))
    // While fasting, this comes before the hours until iftar.
    let content = ActivityContent(state: state, staleDate: ends, relevanceScore: 100)
    if let going = Activity<RestAttributes>.activities.first {
      await going.update(content)
    } else if ActivityAuthorizationInfo().areActivitiesEnabled {
      _ = try? Activity.request(
        attributes: RestAttributes(arabic: data["arabic"] as? Bool ?? true), content: content)
    }
  }

  private static func fast(_ data: [String: Any]) async {
    guard let from = date(data["from"]), let to = date(data["to"]), from < to,
      ActivityAuthorizationInfo().areActivitiesEnabled
    else { return }
    await end(FastAttributes.self)
    _ = try? Activity.request(
      attributes: FastAttributes(arabic: data["arabic"] as? Bool ?? true, from: from, to: to),
      content: ActivityContent(state: .init(), staleDate: to))
  }

  private static func end<A: ActivityAttributes>(_ kind: A.Type) async {
    for activity in Activity<A>.activities {
      await activity.end(nil, dismissalPolicy: .immediate)
    }
  }
}
