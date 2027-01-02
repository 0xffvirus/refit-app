import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

private func direction(_ arabic: Bool) -> LayoutDirection { arabic ? .rightToLeft : .leftToRight }

// MARK: - Rest

struct RestActivity: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: RestAttributes.self) { context in
      RestCard(state: context.state, arabic: context.attributes.arabic, over: over(context))
        .padding(16)
        .foregroundStyle(World.move.ink)
        .frame(maxHeight: .infinity).background(World.move.field)
        .activityBackgroundTint(World.move.field)
        .activitySystemActionForegroundColor(World.move.ink)
    } dynamicIsland: { context in
      let arabic = context.attributes.arabic
      return DynamicIsland {
        DynamicIslandExpandedRegion(arabic ? .trailing : .leading) {
          Text(context.state.exercise).font(.small(16)).lineLimit(1).minimumScaleFactor(0.7).padding(.leading, 8)
            .foregroundStyle(World.move.field)
        }
        DynamicIslandExpandedRegion(arabic ? .leading : .trailing) {
          Text(context.state.next).font(.small(16)).lineLimit(1).minimumScaleFactor(0.7).padding(.leading, 8)
            .foregroundStyle(World.move.field)
        }
        DynamicIslandExpandedRegion(.bottom) {
          RestCard(state: context.state, arabic: arabic, over: over(context), dark: true)
            .foregroundStyle(World.move.field)
        }
      } compactLeading: {
        Symbol().foregroundStyle(World.done.field).frame(width: 24, height: 24)
      } compactTrailing: {
        Countdown(state: context.state, over: over(context), ready: arabic ? "هيا" : "Go")
          .multilineTextAlignment(.center)
          .font(.big(17)).foregroundStyle(World.move.field).frame(maxWidth: 48)
      } minimal: {
        Countdown(state: context.state, over: over(context), ready: "")
          .multilineTextAlignment(.center)
          .font(.big(13)).foregroundStyle(World.move.field)
      }
      .keylineTint(World.move.field)
    }
  }

  /// It goes stale when the rest ends, which is when iOS draws it again.
  private func over(_ context: ActivityViewContext<RestAttributes>) -> Bool {
    context.isStale || context.state.ends <= .now
  }
}

private struct Countdown: View {
  let state: RestAttributes.ContentState
  let over: Bool
  let ready: String

  var body: some View {
    if over {
      Text(ready)
    } else {
      Text(timerInterval: state.starts...state.ends, countsDown: true)
        .monospacedDigit()
        .environment(\.locale, Locale(identifier: "en_US"))
    }
  }
}

private struct RestCard: View {
  let state: RestAttributes.ContentState
  let arabic: Bool
  let over: Bool
  var dark = false

  private var world: World { .move }

  var body: some View {
    VStack(spacing: dark ? 6 : 8) {
      if !dark {
        HStack {
          Text(state.exercise)
          Spacer()
          Text(state.next)
        }
        .font(.small(16)).lineLimit(1).frame(height: 20)
      }
      HStack(alignment: .center) {
        Countdown(state: state, over: over, ready: arabic ? "جاهز؟" : "Ready?")
          .multilineTextAlignment(.leading)
          .font(.big(dark ? 36 : 46)).lineLimit(1).minimumScaleFactor(0.6)
          .frame(maxWidth: .infinity, alignment: .leading)
          .frame(height: dark ? 32 : 40)
        Text(state.set).font(.big(24)).lineLimit(1).fixedSize()
      }
      if !over, !dark {
        ProgressView(timerInterval: state.starts...state.ends, countsDown: true) {
        } currentValueLabel: {
        }
        .progressViewStyle(.linear).tint(dark ? world.field : world.ink)
      }
      HStack(spacing: 3) {
        if over, state.done.isEmpty {
          Text(arabic ? "افتح دبس وأكمل" : "Open Dibs to carry on")
            .font(.big(19)).frame(height: dark ? 36 : 42)
        } else if over {
          key(state.done, "done")
        } else {
          key("\u{2066}−15\u{2069}", "less")
            .accessibilityLabel(arabic ? "أقل بـ 15 ثانية" : "15 seconds less")
          key("\u{2066}+15\u{2069}", "more")
            .accessibilityLabel(arabic ? "أكثر بـ 15 ثانية" : "15 seconds more")
          key(arabic ? "تخطَّ" : "Skip", "skip")
        }
      }
      .clipShape(.rect(cornerRadius: 16))
    }
    .environment(\.layoutDirection, direction(arabic))
    .dynamicTypeSize(.large)
  }

  private func key(_ words: String, _ answer: String) -> some View {
    Button(intent: RestIntent(answer)) {
      Text(words).font(.big(19)).lineLimit(1).minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity).frame(height: dark ? 36 : 42)
        .foregroundStyle(dark ? world.ink : world.field)
        .background(dark ? world.field : world.ink)
    }
    .buttonStyle(.plain)
  }
}

// MARK: - Iftar

struct FastActivity: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: FastAttributes.self) { context in
      FastCard(fast: context.attributes, over: over(context))
        .foregroundStyle(World.food.ink)
        .background(World.food.field)
        .activityBackgroundTint(World.food.field)
        .activitySystemActionForegroundColor(World.food.ink)
    } dynamicIsland: { context in
      let fast = context.attributes
      return DynamicIsland {
        DynamicIslandExpandedRegion(.bottom) {
          FastRow(fast: fast, over: over(context)).foregroundStyle(World.food.field)
        }
      } compactLeading: {
        Image(systemName: "moon.fill").foregroundStyle(World.food.field)
      } compactTrailing: {
        FastTime(fast: fast, over: over(context))
          .font(.big(17)).foregroundStyle(World.food.field).frame(maxWidth: 76)
      } minimal: {
        Image(systemName: "moon.fill").foregroundStyle(World.food.field)
      }
      .keylineTint(World.food.field)
    }
  }

  private func over(_ context: ActivityViewContext<FastAttributes>) -> Bool {
    context.isStale || context.attributes.to <= .now
  }
}

private struct FastTime: View {
  let fast: FastAttributes
  let over: Bool

  var body: some View {
    if over {
      Text(clock(fast.to))
    } else {
      Text(timerInterval: fast.from...fast.to, countsDown: true)
        .monospacedDigit().multilineTextAlignment(.center)
        .environment(\.locale, Locale(identifier: "en_US"))
    }
  }
}

private struct FastRow: View {
  let fast: FastAttributes
  let over: Bool

  var body: some View {
    let arabic = fast.arabic
    HStack {
      if over {
        Text(arabic ? "حان الإفطار" : "It’s time for iftar").font(.big(26))
        Spacer()
      } else {
        Text(arabic ? "الإفطار بعد" : "Iftar in").font(.small(17))
        FastTime(fast: fast, over: false).font(.big(38)).frame(maxWidth: .infinity)
        VStack(spacing: -2) {
          Text(arabic ? "الساعة" : "at").font(.small(15))
          Text(clock(fast.to)).font(.big(19))
        }
      }
    }
    .lineLimit(1)
    .environment(\.layoutDirection, direction(arabic))
    .dynamicTypeSize(.large)
  }
}

private struct FastCard: View {
  let fast: FastAttributes
  let over: Bool

  var body: some View {
    VStack(spacing: 0) {
      // iOS moves only timers by itself, so the sun is a bar that fills.
      if !over {
        ProgressView(timerInterval: fast.from...fast.to, countsDown: false) {
        } currentValueLabel: {
        }
        .progressViewStyle(.linear).tint(Color(hex: 0xFFD25E)).padding(.bottom, 10)
      }
      FastRow(fast: fast, over: over)
    }
    .padding(16)
    .environment(\.layoutDirection, direction(fast.arabic))
  }
}
