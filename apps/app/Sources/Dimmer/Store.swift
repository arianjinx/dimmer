import Foundation
import ShadeCore

/// UserDefaults boundary. Launch arguments such as `-brightness 0.5` override any key, which the bench uses.
enum Store {
  private static let defaults = UserDefaults.standard
  private static let defaultSteps = 10

  private enum Key {
    static let brightness = "brightness"
    static let enabled = "enabled"
    static let showAlways = "showAlways"
    static let tint = "tint"
    static let steps = "steps"
    static func hotkey(_ action: Action) -> String { "hotkey.\(action.rawValue)" }
  }

  /// `double(forKey:)` and `bool(forKey:)` also parse the strings that launch arguments arrive as.
  static func loadShade() -> Shade {
    Shade(
      brightness: defaults.object(forKey: Key.brightness) == nil ? 1 : defaults.double(forKey: Key.brightness),
      isEnabled: defaults.object(forKey: Key.enabled) == nil || defaults.bool(forKey: Key.enabled))
  }

  static func save(_ shade: Shade) {
    defaults.set(shade.brightness, forKey: Key.brightness)
    defaults.set(shade.isEnabled, forKey: Key.enabled)
  }

  /// Keeps Dimmer on duty with the lid open too. The bench passes it so it measures on any Mac.
  static var showAlways: Bool { defaults.bool(forKey: Key.showAlways) }

  static var tint: Tint {
    get { Tint(saved: defaults.string(forKey: Key.tint)) }
    set { defaults.set(newValue.rawValue, forKey: Key.tint) }
  }

  static var steps: Int {
    get {
      let saved = defaults.integer(forKey: Key.steps)
      return Shade.stepChoices.contains(saved) ? saved : defaultSteps
    }
    set { defaults.set(newValue, forKey: Key.steps) }
  }

  /// A missing key means the default shortcut; empty data means the person cleared it.
  static func hotkeys() -> [Action: Hotkey] {
    var keys: [Action: Hotkey] = [:]
    for action in Action.allCases {
      guard let data = defaults.data(forKey: Key.hotkey(action)) else {
        keys[action] = Hotkey.defaults[action]
        continue
      }
      keys[action] = try? JSONDecoder().decode(Hotkey.self, from: data)
    }
    return keys
  }

  static func setHotkey(_ key: Hotkey?, for action: Action) {
    let data = key.flatMap { try? JSONEncoder().encode($0) } ?? Data()
    defaults.set(data, forKey: Key.hotkey(action))
  }
}
