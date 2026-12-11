import Foundation
import ShadeCore

/// UserDefaults boundary. Launch arguments such as `-brightness 0.5` override any key, which the bench uses.
enum Store {
  private static let defaults = UserDefaults.standard

  static func loadShade() -> Shade {
    // double(forKey:) and bool(forKey:) also parse the strings that launch arguments arrive as.
    Shade(
      brightness: defaults.object(forKey: "brightness") == nil ? 1 : defaults.double(forKey: "brightness"),
      isEnabled: defaults.object(forKey: "enabled") == nil || defaults.bool(forKey: "enabled"))
  }

  static func save(_ shade: Shade) {
    defaults.set(shade.brightness, forKey: "brightness")
    defaults.set(shade.isEnabled, forKey: "enabled")
  }

  /// Keeps Dimmer on duty with the lid open too. The bench passes it so it measures on any Mac.
  static var showAlways: Bool { defaults.bool(forKey: "showAlways") }

  static var tint: Tint {
    get { Tint(saved: defaults.string(forKey: "tint")) }
    set { defaults.set(newValue.rawValue, forKey: "tint") }
  }

  static var steps: Int {
    get { Shade.stepChoices.contains(defaults.integer(forKey: "steps")) ? defaults.integer(forKey: "steps") : 10 }
    set { defaults.set(newValue, forKey: "steps") }
  }

  /// A missing key means the default shortcut; empty data means the person cleared it.
  static func hotkeys() -> [Action: Hotkey] {
    var keys: [Action: Hotkey] = [:]
    for action in Action.allCases {
      guard let data = defaults.data(forKey: "hotkey.\(action.rawValue)") else {
        keys[action] = Hotkey.defaults[action]
        continue
      }
      keys[action] = try? JSONDecoder().decode(Hotkey.self, from: data)
    }
    return keys
  }

  static func setHotkey(_ key: Hotkey?, for action: Action) {
    let data = key.flatMap { try? JSONEncoder().encode($0) } ?? Data()
    defaults.set(data, forKey: "hotkey.\(action.rawValue)")
  }
}
