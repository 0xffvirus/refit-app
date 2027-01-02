import SwiftUI
import WidgetKit

@main
struct HabitGameWidgetBundle: WidgetBundle {
  var body: some Widget {
    WaterWidget()
    HabitsWidget()
    AsksWidget()
    RestActivity()
    FastActivity()
  }
}
