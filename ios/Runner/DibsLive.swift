import ActivityKit
import AppIntents
import Foundation

// In the app and in its widgets: the app starts these, and the widgets draw
// them.

/// The rest between two sets.
struct RestAttributes: ActivityAttributes {
  struct ContentState: Codable, Hashable {
    var starts: Date
    /// In the past when it is over.
    var ends: Date
    var exercise: String
    var next: String
    var set: String
    /// Empty when the app has to be opened first.
    var done: String
  }

  var arabic: Bool
}

/// The hours until iftar.
struct FastAttributes: ActivityAttributes {
  struct ContentState: Codable, Hashable {}

  var arabic: Bool
  var from: Date
  var to: Date
}

/// A button under the rest. iOS runs it in the app, which may sleep behind the
/// lock screen.
@available(iOS 17.0, *)
struct RestIntent: LiveActivityIntent {
  static var title: LocalizedStringResource = "Answer the rest timer"
  static var isDiscoverable = false

  /// Set by the app. False when nobody there knew what to do with it.
  @MainActor static var answer: ((String) async -> Bool)?

  @Parameter(title: "Answer") var what: String

  init() {}
  init(_ what: String) { self.what = what }

  func perform() async throws -> some IntentResult {
    let heard = await RestIntent.answer?(what) ?? false
    if !heard {
      // The system closed the app, so nothing was logged: the card says that
      // the workout is carried on there.
      for activity in Activity<RestAttributes>.activities {
        var state = activity.content.state
        state.ends = min(state.ends, .now)
        state.starts = min(state.starts, state.ends)
        state.done = ""
        await activity.update(ActivityContent(state: state, staleDate: nil))
      }
    }
    return .result()
  }
}
