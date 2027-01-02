import SwiftUI
import UIKit
import WidgetKit

extension Color {
  init(hex: UInt32) {
    self.init(
      red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255,
      blue: Double(hex & 0xFF) / 255)
  }
}

/// The colours of `lib/utils/world.dart`.
struct World {
  let field, deep, light, ink: Color

  static let water = World(0x4FBBFF, 0x3299E0, 0x8FD5FF, 0x04273F)
  static let food = World(0xFF8A4C, 0xE66C2D, 0xFFB488, 0x431500)
  static let move = World(0xFF9DBE, 0xEA7CA3, 0xFFC4D8, 0x4C0D2A)
  static let calm = World(0xFBE6B0, 0xEBCB82, 0xFFF4D3, 0x33260A)
  static let done = World(0xCDFF00, 0xA8D900, 0xE6FF80, 0x1B2A05)
  static let wine = World(0x4C0D2A, 0x380720, 0x7B2A4C, 0xFF9DBE)

  private init(_ field: UInt32, _ deep: UInt32, _ light: UInt32, _ ink: UInt32) {
    self.field = Color(hex: field)
    self.deep = Color(hex: deep)
    self.light = Color(hex: light)
    self.ink = Color(hex: ink)
  }

  static func named(_ name: String) -> World {
    switch name {
    case "water": water
    case "food": food
    case "move": move
    case "done": done
    case "wine": wine
    default: calm
    }
  }
}

extension Font {
  static func big(_ size: CGFloat) -> Font { .custom("Zain-ExtraBold", fixedSize: size) }
  static func small(_ size: CGFloat) -> Font { .custom("Zain-Regular", fixedSize: size) }
}

/// Western digits in both languages, as in the app.
func number(_ value: Int) -> String {
  value.formatted(.number.locale(Locale(identifier: "en_US")))
}

func clock(_ date: Date) -> String {
  let format = DateFormatter()
  format.locale = Locale(identifier: "en_US_POSIX")
  format.dateFormat = "HH:mm"
  return format.string(from: date)
}

/// A picture the app has drawn. `WidgetService` raises the edition when one
/// changes.
struct Picture: View {
  let name: String

  private var image: UIImage? {
    // By name rather than by the stored path, which changes when the app is
    // installed again.
    guard
      let path = shared?.string(forKey: "\(name)_2"),
      let folder = FileManager.default.containerURL(
        forSecurityApplicationGroupIdentifier: "group.com.habitgame.widget")
    else { return nil }
    let file = folder.appendingPathComponent("home_widget")
      .appendingPathComponent((path as NSString).lastPathComponent)
    return UIImage(contentsOfFile: file.path)
  }

  var body: some View {
    if let image {
      if #available(iOS 18.0, *) {
        Image(uiImage: image).resizable()
          .widgetAccentedRenderingMode(.fullColor).scaledToFit()
      } else {
        Image(uiImage: image).resizable().scaledToFit()
      }
    } else {
      Color.clear.aspectRatio(1, contentMode: .fit)
    }
  }
}

/// His symbol in the colour around it.
struct Symbol: View {
  var body: some View {
    if let path = shared?.string(forKey: "symbol_2"),
      let folder = FileManager.default.containerURL(
        forSecurityApplicationGroupIdentifier: "group.com.habitgame.widget"),
      let image = UIImage(
        contentsOfFile: folder.appendingPathComponent("home_widget")
          .appendingPathComponent((path as NSString).lastPathComponent).path)
    {
      Image(uiImage: image).renderingMode(.template).resizable().scaledToFit()
    }
  }
}
