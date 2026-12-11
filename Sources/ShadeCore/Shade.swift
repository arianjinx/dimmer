// Pure model of the shade. The app renders it; nothing here touches AppKit.

public enum Action: String, CaseIterable, Sendable {
  case toggle, brighter, dimmer

  public var title: String {
    switch self {
    case .toggle: "Toggle shade"
    case .brighter: "Turn up brightness"
    case .dimmer: "Turn down brightness"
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

  /// Opacity of the black overlay. Zero means no overlay needs to be on screen at all.
  public var dimAlpha: Double { isEnabled ? 1 - brightness : 0 }
  public var needsOverlay: Bool { dimAlpha > 0.001 }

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
