import Foundation

/// The text for `key` in the person's language, from the app's Localizable.strings, or `key` itself.
public func localized(_ key: String) -> String { Bundle.main.localizedString(forKey: key, value: nil, table: nil) }

public enum Action: String, CaseIterable, Sendable {
  case toggle, brighter, dimmer

  public var title: String {
    switch self {
    case .toggle: localized("Dim screens")
    case .brighter: localized("Increase brightness")
    case .dimmer: localized("Decrease brightness")
    }
  }
}

public struct Shade: Equatable, Sendable {
  /// Below 10% the screen is unreadable, and the shade must never lock a person out.
  public static let range: ClosedRange<Double> = 0.1...1
  public static let stepChoices = [5, 10, 20]

  public private(set) var brightness: Double
  public var isEnabled: Bool

  public init(brightness: Double = 1, isEnabled: Bool = true) {
    self.brightness = Self.clamp(brightness)
    self.isEnabled = isEnabled
  }

  public mutating func setBrightness(_ value: Double) { brightness = Self.clamp(value) }

  /// An overlay at or below this opacity changes nothing a person can see, so it leaves the screen.
  public static let invisibleAlpha = 0.001

  /// Opacity of the black overlay. Zero means no overlay needs to be on screen at all.
  public var dimAlpha: Double { isEnabled ? 1 - brightness : 0 }
  public var needsOverlay: Bool { dimAlpha > Self.invisibleAlpha }

  /// Moves to the next of `steps` evenly spaced levels across `range`, snapping from any position.
  /// Stepping brighter turns the shade on, so the key always does what it says.
  public mutating func step(_ action: Action, steps: Int) {
    switch action {
    case .toggle:
      isEnabled.toggle()
      return
    case .brighter, .dimmer:
      isEnabled = true
    }
    let lo = Self.range.lowerBound, span = Self.range.upperBound - lo
    let n = Double(max(steps, 1))
    let position = (brightness - lo) / span * n
    let epsilon = 1e-9
    let next = action == .brighter ? (position + epsilon).rounded(.down) + 1 : (position - epsilon).rounded(.up) - 1
    setBrightness(lo + next / n * span)
  }

  private static func clamp(_ v: Double) -> Double {
    v.isFinite ? min(max(v, range.lowerBound), range.upperBound) : range.upperBound
  }
}

/// Dimmer works only while every active screen is external: a laptop with its lid closed, or a Mac with no
/// built-in screen. `builtIn` holds one flag per active display. With none active, as mid-reconfiguration,
/// it returns nil: keep the current state.
public func isDocked(builtIn: [Bool]) -> Bool? {
  builtIn.isEmpty ? nil : !builtIn.contains(true)
}

/// When Dimmer is on duty and what it may show. Each AppKit callback changes this value once,
/// and the controller makes the menubar, the shortcuts and the overlays match it.
public struct Duty: Equatable, Sendable {
  public let showAlways: Bool
  public private(set) var docked: Bool?
  /// The settings window is recording a shortcut, so the global shortcuts must not swallow the keys.
  public var recording = false

  public init(showAlways: Bool) { self.showAlways = showAlways }

  public mutating func screensChanged(builtIn: [Bool]) {
    if let now = isDocked(builtIn: builtIn) { docked = now }
  }

  public var onDuty: Bool { showAlways || docked == true }
  public var hotkeysLive: Bool { onDuty && !recording }
  public func overlayAlpha(_ shade: Shade) -> Double { onDuty ? shade.dimAlpha : 0 }
}

/// A global shortcut: a virtual key code and Carbon modifier flags, with the label shown when it was recorded.
public struct Hotkey: Codable, Hashable, Sendable {
  public let keyCode: UInt32
  public let modifiers: UInt32
  public let label: String

  public init(keyCode: UInt32, modifiers: UInt32, label: String) {
    self.keyCode = keyCode
    self.modifiers = modifiers
    self.label = label
  }
}

/// The shade's color. Black only darkens; a tint also filters the color, such as warm for the evening.
public enum Tint: String, CaseIterable, Sendable {
  case black, warm, amber, red

  public var title: String {
    switch self {
    case .black: localized("Black")
    case .warm: localized("Warm")
    case .amber: localized("Amber")
    case .red: localized("Red")
    }
  }

  /// Red, green and blue, each 0 to 1.
  public var rgb: (red: Double, green: Double, blue: Double) {
    switch self {
    case .black: (0, 0, 0)
    case .warm: (0.35, 0.18, 0.02)
    case .amber: (0.55, 0.3, 0)
    case .red: (0.5, 0, 0)
    }
  }

  /// A saved value from an older or newer Dimmer falls back to black.
  public init(saved: String?) { self = saved.flatMap(Tint.init(rawValue:)) ?? .black }
}
