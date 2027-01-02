import AppIntents
import SwiftUI
import WidgetKit

struct DayEntry: TimelineEntry {
  let date: Date
  /// Nil until the app was opened once.
  let day: Day?

  var arabic: Bool { isArabic(day) }
  func t(_ ar: String, _ en: String) -> String { arabic ? ar : en }
  func ml(_ amount: Int) -> String { "\(number(amount)) \(t("مل", "ml"))" }
}

struct DayProvider: TimelineProvider {
  private var sample: DayEntry {
    DayEntry(date: .now, day: Day.sample(arabic: isArabic(Day.stored)))
  }

  func placeholder(in context: Context) -> DayEntry { sample }

  func getSnapshot(in context: Context, completion: @escaping (DayEntry) -> Void) {
    let now = Date.now
    completion(Day.at(now).map { DayEntry(date: now, day: $0) } ?? sample)
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<DayEntry>) -> Void) {
    let now = Date.now
    guard let day = Day.at(now) else {
      return completion(Timeline(entries: [DayEntry(date: now, day: nil)], policy: .never))
    }
    // When something changes by itself: Undo goes, a fast starts or ends, and
    // the day is over.
    var times = [now, Date(ms: day.until)]
    if let undo = day.undo { times.append(undo.date.addingTimeInterval(Day.undoTime)) }
    for fast in day.fasts { times += [Date(ms: fast.from), Date(ms: fast.to)] }
    let entries = Set(times.filter { $0 >= now }).sorted().map {
      DayEntry(date: $0, day: Day.at($0))
    }
    completion(Timeline(entries: entries, policy: .atEnd))
  }
}

extension View {
  fileprivate func sized(_ entry: DayEntry) -> some View {
    environment(\.layoutDirection, entry.arabic ? .rightToLeft : .leftToRight)
      .dynamicTypeSize(.large)
  }
}

/// The button of a widget, in the ink of its world.
private struct Press<I: AppIntent>: View {
  let world: World
  let symbol: String
  let words: String
  let intent: I

  var body: some View {
    Button(intent: intent) {
      HStack(spacing: 6) {
        if !symbol.isEmpty { Image(systemName: symbol).font(.system(size: 16, weight: .heavy)) }
        Text(words).font(.big(20)).lineLimit(1).minimumScaleFactor(0.7)
      }
      .frame(maxWidth: .infinity).frame(height: 50)
      .foregroundStyle(world.field)
      .background(world.ink, in: .rect(cornerRadius: 18))
    }
    .buttonStyle(.plain)
  }
}

/// A question in big letters. Zain has very tall lines, and SwiftUI can only
/// move lines further apart, so the lines are broken here.
private struct Question: View {
  let words: String
  let size: CGFloat
  let most: Int

  var body: some View {
    ViewThatFits(in: .horizontal) {
      ForEach(1...most, id: \.self) { lines($0, size).fixedSize() }
      // A long one gets smaller as a whole, so that its lines stay alike.
      lines(most + 1, size * 0.75).fixedSize()
      lines(most + 1, size * 0.6)
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(words)
  }

  private func lines(_ count: Int, _ size: CGFloat) -> some View {
    VStack(alignment: .leading, spacing: -size * 0.5) {
      ForEach(Array(broken(count).enumerated()), id: \.offset) { _, line in
        Text(line).font(.big(size)).lineLimit(1).minimumScaleFactor(0.6)
      }
    }
  }

  /// In lines of about the same length.
  private func broken(_ count: Int) -> [String] {
    var lines: [String] = []
    var left = words.split(separator: " ").map(String.init)
    for rest in stride(from: count, to: 1, by: -1) where left.count > 1 {
      let wanted = Double(left.joined(separator: " ").count) / Double(rest)
      let taken = (1..<left.count).min {
        abs(Double(left.prefix($0).joined(separator: " ").count) - wanted)
          < abs(Double(left.prefix($1).joined(separator: " ").count) - wanted)
      }!
      lines.append(left.prefix(taken).joined(separator: " "))
      left.removeFirst(taken)
    }
    return lines + [left.joined(separator: " ")]
  }
}

/// Before the app was opened for the first time.
private struct OpenFirst: View {
  let entry: DayEntry

  var body: some View {
    Text(entry.t("افتح دبس أولاً", "Open Dibs first"))
      .font(.big(20)).foregroundStyle(World.done.ink).multilineTextAlignment(.center)
      .padding().frame(maxWidth: .infinity, maxHeight: .infinity)
      .containerBackground(World.done.field, for: .widget)
  }
}

// MARK: - Water

struct WaterWidget: Widget {
  var body: some WidgetConfiguration {
    let arabic = isArabic(Day.stored)
    return StaticConfiguration(kind: "DibsWater", provider: DayProvider()) { entry in
      WaterView(entry: entry).sized(entry)
    }
    .configurationDisplayName(arabic ? "الماء" : "Water")
    .description(arabic ? "سجّل ما شربته بلمسة" : "Log what you drank with one tap")
    .supportedFamilies([.systemSmall, .accessoryCircular])
    .contentMarginsDisabled()
  }
}

private struct WaterView: View {
  let entry: DayEntry
  @Environment(\.widgetFamily) private var family

  var body: some View {
    if let day = entry.day {
      family == .accessoryCircular ? AnyView(round(day)) : AnyView(glass(day))
    } else if family == .accessoryCircular {
      Image(systemName: "drop.fill").containerBackground(.clear, for: .widget)
    } else {
      OpenFirst(entry: entry)
    }
  }

  /// The whole widget is the glass.
  private func glass(_ day: Day) -> some View {
    let world = World.water
    return VStack(alignment: .leading, spacing: 0) {
      Text(number(day.water.ml)).font(.big(46)).lineLimit(1).minimumScaleFactor(0.6)
        .contentTransition(.numericText(value: Double(day.water.ml)))
        .frame(height: 44).padding(.horizontal, 8)
      Text(entry.t("من \(entry.ml(day.water.goal))", "of \(entry.ml(day.water.goal))"))
        .font(.small(16)).padding(.horizontal, 8)
      Spacer(minLength: 4)
      if let fast = day.fast(at: entry.date) {
        Text(entry.t("الإفطار \(clock(Date(ms: fast.to)))", "Iftar \(clock(Date(ms: fast.to)))"))
          .font(.big(20)).frame(maxWidth: .infinity).frame(height: 50)
      } else if let undo = day.undo, undo.kind == "water" {
        Press(
          world: world, symbol: "arrow.uturn.backward", words: entry.t("تراجع", "Undo"),
          intent: UndoIntent(id: undo.id))
      } else {
        Press(
          world: world, symbol: "plus", words: entry.ml(day.water.add),
          intent: DrinkIntent(ml: day.water.add))
      }
    }
    .foregroundStyle(world.ink)
    .padding(.horizontal, 8).padding(.bottom, 8).padding(.top, 14)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    .background(alignment: .bottom) {
      GeometryReader { box in
        world.deep.frame(height: box.size.height * day.waterShare)
          .frame(maxHeight: .infinity, alignment: .bottom)
      }
    }
    .containerBackground(world.field, for: .widget)
  }

  private func round(_ day: Day) -> some View {
    let litres = (Double(day.water.ml) / 1000)
      .formatted(.number.precision(.fractionLength(1)).locale(Locale(identifier: "en_US")))
    let face = ZStack {
      GeometryReader { box in
        Color.primary.opacity(0.35).frame(height: box.size.height * day.waterShare)
          .frame(maxHeight: .infinity, alignment: .bottom)
      }
      VStack(spacing: -2) {
        Image(systemName: day.undo?.kind == "water" ? "arrow.uturn.backward" : "drop.fill")
          .font(.system(size: 15, weight: .bold))
        Text(litres).font(.big(20))
      }
    }
    .clipShape(.circle)
    return Group {
      if day.fast(at: entry.date) != nil {
        face
      } else if let undo = day.undo, undo.kind == "water" {
        Button(intent: UndoIntent(id: undo.id)) { face }.buttonStyle(.plain)
          .accessibilityLabel(entry.t("تراجع", "Undo"))
      } else {
        Button(intent: DrinkIntent(ml: day.water.add)) { face }.buttonStyle(.plain)
          .accessibilityLabel(
            entry.t("أضف \(entry.ml(day.water.add))", "Add \(entry.ml(day.water.add))"))
      }
    }
    // Inside a button it would swallow the tap.
    .background { AccessoryWidgetBackground().clipShape(.circle) }
    .containerBackground(.clear, for: .widget)
  }
}

// MARK: - Habits

/// Keeps the kind of the first version, so that widgets already placed stay.
struct HabitsWidget: Widget {
  var body: some WidgetConfiguration {
    let arabic = isArabic(Day.stored)
    return StaticConfiguration(kind: "HabitGameWidget", provider: DayProvider()) { entry in
      HabitsView(entry: entry).sized(entry)
    }
    .configurationDisplayName(arabic ? "عاداتك" : "Habits")
    .description(arabic ? "علّم ما أنجزته من هنا" : "Tick what you did from here")
    .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    .contentMarginsDisabled()
  }
}

private struct HabitsView: View {
  let entry: DayEntry
  @Environment(\.widgetFamily) private var family

  var body: some View {
    switch (family, entry.day) {
    case (.accessoryRectangular, let day): line(day)
    case (_, nil): OpenFirst(entry: entry)
    case (.systemMedium, let day?): four(day)
    case (_, let day?): one(day)
    }
  }

  /// The one habit that is waiting, and only its tick.
  @ViewBuilder private func one(_ day: Day) -> some View {
    let next = day.nextHabit
    let world = next.map { World.named($0.world) } ?? .calm
    VStack(alignment: .leading, spacing: 0) {
      Question(words: next?.ask ?? finished(day), size: 24, most: 2)
        .padding(.horizontal, 8)
      Spacer(minLength: 0)
      HStack(alignment: .bottom) {
        Picture(name: "art_\(next?.art ?? (day.habits.isEmpty ? "plant" : "moon"))")
          .frame(width: 72, height: 72)
        Spacer(minLength: 0)
        if let next {
          Button(intent: TickIntent(habit: next.id, done: true)) {
            Image(systemName: "checkmark").font(.system(size: 24, weight: .heavy))
              .frame(width: 58, height: 58).foregroundStyle(world.field)
              .background(world.ink, in: .rect(cornerRadius: 20))
          }
          .buttonStyle(.plain)
          .accessibilityLabel(entry.t("تم: \(next.name)", "Tick \(next.name)"))
        }
      }
    }
    .foregroundStyle(world.ink)
    .padding(.horizontal, 8).padding(.bottom, 8).padding(.top, 14)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    .containerBackground(world.field, for: .widget)
  }

  private func finished(_ day: Day) -> String {
    day.habits.isEmpty
      ? entry.t("اختر عادة أولى", "Pick a first habit") : entry.t("تم كل شيء", "All done")
  }

  /// Four habits as four blocks. A block goes deeper when it is done.
  @ViewBuilder private func four(_ day: Day) -> some View {
    // Those still to do come first, and the order of the app otherwise. It
    // only changes when the app was open, so nothing jumps under a finger.
    let due = day.dueHabits
    let shown = due.count <= 4 ? due : Array(waitingFirst(due).prefix(4))
    if shown.isEmpty {
      one(day)
    } else {
      HStack(spacing: 3) {
        ForEach(shown) { habit in
          let world = World.named(habit.world)
          Button(intent: TickIntent(habit: habit.id, done: !habit.done)) {
            VStack(spacing: 6) {
              Spacer(minLength: 0)
              Picture(name: "art_\(habit.art)").frame(width: 52, height: 52)
              Text(habit.name).font(.big(15)).lineLimit(1).minimumScaleFactor(0.75)
                .padding(.horizontal, 4)
              Image(systemName: "checkmark").font(.system(size: 14, weight: .heavy))
                .opacity(habit.done ? 1 : 0)
                .frame(width: 44, height: 34)
                .foregroundStyle(world.field)
                .background(
                  habit.done ? AnyShapeStyle(world.ink) : AnyShapeStyle(.clear),
                  in: .rect(cornerRadius: 12)
                )
                .overlay {
                  RoundedRectangle(cornerRadius: 12).strokeBorder(world.ink, lineWidth: 3)
                }
              Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(world.ink)
            .background(habit.done ? world.deep : world.field)
          }
          .buttonStyle(.plain)
          .accessibilityLabel(habit.name)
          .accessibilityAddTraits(habit.done ? .isSelected : [])
        }
      }
      .containerBackground(Color(hex: 0x10130A), for: .widget)
    }
  }

  private func waitingFirst(_ habits: [Day.Habit]) -> [Day.Habit] {
    let stored = Day.stored?.habits ?? []
    let wasDone = Set(stored.filter(\.done).map(\.id))
    return habits.filter { !wasDone.contains($0.id) } + habits.filter { wasDone.contains($0.id) }
  }

  /// On the lock screen: what comes next, or iftar while fasting.
  private func line(_ day: Day?) -> some View {
    let fast = day?.fast(at: entry.date)
    let next = day?.nextHabit
    return Group {
      if let fast {
        words(
          entry.t("الإفطار \(clock(Date(ms: fast.to)))", "Iftar \(clock(Date(ms: fast.to)))"),
          entry.t("عند المغرب", "At Maghrib"))
      } else if let day, let next {
        Button(intent: TickIntent(habit: next.id, done: true)) {
          words(next.ask, count(day))
        }
        .buttonStyle(.plain)
      } else if let day, !day.habits.isEmpty {
        words(finished(day), count(day))
      } else {
        words(entry.t("دبس", "Dibs"), entry.t("اختر عادة أولى", "Pick a first habit"))
      }
    }
    // Inside a button it would swallow the tap.
    .background { AccessoryWidgetBackground().clipShape(.rect(cornerRadius: 14)) }
    .containerBackground(.clear, for: .widget)
  }

  private func count(_ day: Day) -> String {
    entry.t(
      "\(day.doneCount) من \(day.dueHabits.count) تمت اليوم",
      "\(day.doneCount) of \(day.dueHabits.count) done today")
  }

  private func words(_ title: String, _ note: String) -> some View {
    VStack(alignment: .leading, spacing: 0) {
      Text(title).font(.big(19)).lineLimit(2).minimumScaleFactor(0.8).widgetAccentable()
      Text(note).font(.small(15)).lineLimit(1)
    }
    .padding(.horizontal, 10).padding(.vertical, 4)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
  }
}

// MARK: - He asks

struct AsksWidget: Widget {
  var body: some WidgetConfiguration {
    let arabic = isArabic(Day.stored)
    return StaticConfiguration(kind: "DibsAsks", provider: DayProvider()) { entry in
      AsksView(entry: entry).sized(entry)
    }
    .configurationDisplayName(arabic ? "دبس يسألك" : "Dibs asks")
    .description(arabic ? "سؤال واحد، وما تأكله عادةً" : "One question, and the foods you log most")
    .supportedFamilies([.systemLarge])
    .contentMarginsDisabled()
  }
}

private struct AsksView: View {
  let entry: DayEntry

  var body: some View {
    if let day = entry.day { ask(day) } else { OpenFirst(entry: entry) }
  }

  private func ask(_ day: Day) -> some View {
    let fast = day.fast(at: entry.date)
    let thirsty = fast == nil && day.waterShare < 1
    // The question stays until the water can no longer be undone.
    let drank = day.undo?.kind == "water"
    // Water first while less than most of it is drunk, then the habits.
    let habit = drank || thirsty && day.waterShare < 0.8 ? nil : day.nextHabit
    let name = habit?.world ?? (drank || thirsty ? "water" : "done")
    let world = World.named(name)
    let question =
      habit?.ask
      ?? (drank
        ? entry.ml(day.water.ml)
        : thirsty
        ? entry.t("تشرب ماء؟", "Some water?")
        : fast.map {
          entry.t("الإفطار \(clock(Date(ms: $0.to)))", "Iftar \(clock(Date(ms: $0.to)))")
        } ?? entry.t("هذا يومك.", "That is today."))
    // He never stands with Quran or prayer: the object does.
    let picture = habit?.prayer == true || !day.pet
      ? "art_\(habit?.art ?? (drank || thirsty ? "glass" : "moon"))" : "pet_\(name)"

    return VStack(spacing: 0) {
      ZStack(alignment: .topLeading) {
        VStack(spacing: 0) {
          Spacer()
          Ellipse().fill(world.deep).frame(height: 120).offset(y: 70).scaleEffect(x: 1.5)
        }
        HStack {
          Spacer()
          VStack {
            Spacer(minLength: 34)
            Picture(name: picture)
              .scaleEffect(x: entry.arabic && picture.hasPrefix("pet") ? -1 : 1)
              .padding(.bottom, 10)
          }
          .frame(width: 190)
        }
        VStack(alignment: .leading, spacing: 0) {
          Question(words: question, size: 34, most: 3)
            .frame(maxWidth: 210, alignment: .leading)
          Spacer(minLength: 8)
          if let undo = day.undo, undo.kind == "water" {
            Press(
              world: world, symbol: "arrow.uturn.backward", words: entry.t("تراجع", "Undo"),
              intent: UndoIntent(id: undo.id)
            ).frame(width: 150)
          } else if let habit {
            Press(
              world: world, symbol: "", words: entry.t("نعم", "Yes"),
              intent: TickIntent(habit: habit.id, done: true)
            ).frame(width: 150)
          } else if thirsty {
            Press(
              world: world, symbol: "", words: entry.ml(day.water.add),
              intent: DrinkIntent(ml: day.water.add)
            ).frame(width: 150)
          }
        }
        .padding(16)
      }
      .clipped()
      foods(day)
    }
    .foregroundStyle(world.ink)
    .containerBackground(world.field, for: .widget)
  }

  @ViewBuilder private func foods(_ day: Day) -> some View {
    let world = World.food
    if let undo = day.undo, undo.kind == "food" {
      HStack {
        Text(undo.food?.name ?? "").font(.big(18)).lineLimit(2).minimumScaleFactor(0.7)
        Spacer()
        Press(
          world: world, symbol: "arrow.uturn.backward", words: entry.t("تراجع", "Undo"),
          intent: UndoIntent(id: undo.id)
        ).frame(width: 130)
      }
      .padding(.horizontal, 16).frame(height: 96).foregroundStyle(world.ink)
      .background(world.field)
    } else if !day.foods.isEmpty {
      HStack(spacing: 3) {
        ForEach(day.foods) { food in
          Button(intent: EatIntent(name: food.name)) {
            VStack(spacing: 0) {
              Picture(name: "art_\(food.art)").frame(width: 52, height: 52)
              Text(number(Int(food.kcal.rounded()))).font(.big(15))
            }
            .frame(maxWidth: .infinity).frame(height: 96).foregroundStyle(world.ink)
            .background(world.field)
          }
          .buttonStyle(.plain)
          .accessibilityLabel(food.name)
        }
      }
      .background(Color(hex: 0x10130A))
    }
  }
}
