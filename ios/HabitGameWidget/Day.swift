import AppIntents
import SwiftUI
import WidgetKit

/// Shared with the app. Only it writes `day`, and only the widgets write
/// `told_widget`.
let shared = UserDefaults(suiteName: "group.com.habitgame.widget")

/// The language the app was last in, else the phone's, with Arabic for
/// anything other than English. The same rule as in the app.
func isArabic(_ day: Day?) -> Bool {
  let language = day?.lang ?? Locale.preferredLanguages.first ?? "ar"
  return !language.hasPrefix("en")
}

/// What was answered on a widget, as `Told` in `lib/services/told.dart` reads
/// it. The app puts it in the database when it opens.
struct Told: Codable {
  struct Food: Codable {
    var name: String
    var kcal, protein, carbs, fat: Double
  }

  var n: Int
  var id = UUID().uuidString.lowercased()
  var at = Int(Date().timeIntervalSince1970 * 1000)
  var kind: String
  var ml: Int?
  var habit: String?
  var done: Bool?
  var food: Food?
  var of: String?

  var date: Date { Date(ms: at) }

  static func read(_ teller: String) -> [Told] {
    guard let stored = shared?.string(forKey: "told_\(teller)") else { return [] }
    return (try? JSONDecoder().decode([Told].self, from: Data(stored.utf8))) ?? []
  }

  /// Writes down one more, without those the app has taken.
  static func tell(_ make: (Int) -> Told) {
    let taken = Day.stored?.taken?["widget"] ?? 0
    var queue = read("widget").filter { $0.n > taken }
    queue.append(make((queue.last?.n ?? taken) + 1))
    guard let data = try? JSONEncoder().encode(queue) else { return }
    shared?.set(String(decoding: data, as: UTF8.self), forKey: "told_widget")
    WidgetCenter.shared.reloadAllTimelines()
  }
}

extension Date {
  init(ms: Int) { self.init(timeIntervalSince1970: Double(ms) / 1000) }
}

/// The day as the app last saw it, as `dayForWidgets` in
/// `lib/services/widget_service.dart` writes it.
struct Day: Codable {
  struct Water: Codable {
    var ml, goal, add: Int
  }

  struct Habit: Codable, Identifiable {
    var id, name, ask, art, world: String
    /// One bit per weekday, Sunday first.
    var days: Int
    var today, done, prayer: Bool
  }

  struct Food: Codable, Identifiable {
    var name, art: String
    var kcal, protein, carbs, fat: Double
    var id: String { name }
  }

  struct Fast: Codable {
    var from, to: Int
  }

  var lang: String?
  var from, until: Int
  var water: Water
  var habits: [Habit]
  var foods: [Food]
  var fasts: [Fast]
  var taken: [String: Int]?
  var pet: Bool

  /// What was just logged here, which Undo takes back.
  var undo: Told?

  private enum CodingKeys: String, CodingKey {
    case lang, from, until, water, habits, foods, fasts, taken, pet
  }

  static var stored: Day? {
    guard let text = shared?.string(forKey: "day") else { return nil }
    return try? JSONDecoder().decode(Day.self, from: Data(text.utf8))
  }

  /// How long Undo stands where the button was.
  static let undoTime: TimeInterval = 8

  /// The day at `date`: a new one starts empty, and what was told since the
  /// app was open is added.
  static func at(_ date: Date) -> Day? {
    guard var day = stored else { return nil }
    var start = Date(ms: day.from), end = Date(ms: day.until)
    while date >= end {
      start = end
      end = Calendar.current.date(byAdding: .day, value: 1, to: end) ?? .distantFuture
      let weekday = Calendar.current.component(.weekday, from: start) - 1
      day.water.ml = 0
      for i in day.habits.indices {
        day.habits[i].done = false
        day.habits[i].today = day.habits[i].days & (1 << weekday) != 0
      }
    }
    day.until = Int(end.timeIntervalSince1970 * 1000)

    let told = ["widget", "notice"].flatMap { teller in
      Told.read(teller).filter { $0.n > day.taken?[teller] ?? 0 }
    }.filter { $0.date >= start && $0.date < end }.sorted { $0.at < $1.at }
    let undone = Set(told.compactMap(\.of))
    for item in told where !undone.contains(item.id) {
      switch item.kind {
      case "water":
        day.water.ml += item.ml ?? 0
      case "habit":
        for i in day.habits.indices where day.habits[i].id == item.habit {
          day.habits[i].done = item.done ?? true
        }
      default:
        break
      }
      if item.kind != "undo", (0..<undoTime).contains(date.timeIntervalSince(item.date)) {
        day.undo = item
      }
    }
    return day
  }

  var dueHabits: [Habit] { habits.filter(\.today) }
  var nextHabit: Habit? { dueHabits.first { !$0.done } }
  var doneCount: Int { dueHabits.filter(\.done).count }
  var waterShare: Double {
    water.goal > 0 ? min(1, Double(water.ml) / Double(water.goal)) : 0
  }

  /// The fast that is kept at `date`.
  func fast(at date: Date) -> Fast? {
    fasts.first { Date(ms: $0.from) <= date && date < Date(ms: $0.to) }
  }

  /// For the gallery, and until the app was opened once.
  static func sample(arabic: Bool) -> Day {
    func habit(_ ar: String, _ en: String, _ askAr: String, _ askEn: String, _ art: String, _ world: String, _ done: Bool) -> Habit {
      Habit(
        id: en, name: arabic ? ar : en, ask: arabic ? askAr : askEn, art: art, world: world,
        days: 127, today: true, done: done, prayer: false)
    }
    return Day(
      lang: arabic ? "ar" : "en", from: 0, until: Int.max,
      water: Water(ml: 1400, goal: 2500, add: 330),
      habits: [
        habit("القراءة", "Reading", "قرأت اليوم؟", "Read today?", "bookOpen", "calm", false),
        habit("النادي", "Gym", "ذهبت إلى النادي؟", "Gym today?", "dumbbell", "move", true),
        habit("المشي", "Walk", "مشيت اليوم؟", "Walked today?", "shoes", "food", false),
      ],
      foods: [], fasts: [], taken: nil, pet: true)
  }
}

// MARK: - Answers

struct DrinkIntent: AppIntent {
  static var title: LocalizedStringResource = "Log water"
  static var isDiscoverable = false
  @Parameter(title: "Millilitres") var ml: Int

  init() {}
  init(ml: Int) { self.ml = ml }

  func perform() async throws -> some IntentResult {
    Told.tell { Told(n: $0, kind: "water", ml: ml) }
    return .result()
  }
}

struct TickIntent: AppIntent {
  static var title: LocalizedStringResource = "Tick a habit"
  static var isDiscoverable = false
  @Parameter(title: "Habit") var habit: String
  @Parameter(title: "Done") var done: Bool

  init() {}
  init(habit: String, done: Bool) {
    self.habit = habit
    self.done = done
  }

  func perform() async throws -> some IntentResult {
    Told.tell { Told(n: $0, kind: "habit", habit: habit, done: done) }
    return .result()
  }
}

struct EatIntent: AppIntent {
  static var title: LocalizedStringResource = "Log food"
  static var isDiscoverable = false
  @Parameter(title: "Food") var name: String

  init() {}
  init(name: String) { self.name = name }

  func perform() async throws -> some IntentResult {
    if let f = Day.stored?.foods.first(where: { $0.name == name }) {
      Told.tell {
        Told(
          n: $0, kind: "food",
          food: .init(name: f.name, kcal: f.kcal, protein: f.protein, carbs: f.carbs, fat: f.fat))
      }
    }
    return .result()
  }
}

struct UndoIntent: AppIntent {
  static var title: LocalizedStringResource = "Undo"
  static var isDiscoverable = false
  @Parameter(title: "Entry") var id: String

  init() {}
  init(id: String) { self.id = id }

  func perform() async throws -> some IntentResult {
    Told.tell { Told(n: $0, kind: "undo", of: id) }
    return .result()
  }
}
