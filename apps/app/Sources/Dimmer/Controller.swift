import AppKit
import ShadeCore

/// Owns the one `Shade` value and renders every change to the overlays and the menubar icon.
/// Dimmer is on duty only while docked (see `isDocked`). Otherwise it has no icon, no shortcuts and no overlay,
/// and the shade it saved waits untouched for the next time the lid closes.
final class Controller {
  private(set) var shade = Store.loadShade()
  private let overlays = Overlays()
  private lazy var hotkeys = Hotkeys { [unowned self] in perform($0) }
  private var menu: StatusMenu?
  private lazy var settings = SettingsWindow(controller: self)
  private var duty = Duty(showAlways: Store.showAlways)

  /// A sleeping display is not active, and waking it posts no screen-parameters change, so both count.
  private static let screenChanges = [
    (NotificationCenter.default, NSApplication.didChangeScreenParametersNotification),
    (NSWorkspace.shared.notificationCenter, NSWorkspace.screensDidWakeNotification),
  ]
  /// Scroll points that move the shade across its whole range: a trackpad sends fine points, a wheel whole lines.
  private static let preciseScrollSpan = 400.0
  private static let lineScrollSpan = 40.0
  /// Scrolls and key repeats arrive many times a second; the disk needs the last value only.
  private static let saveDelay = Duration.milliseconds(500)

  func start() {
    dockChanged()
    for (center, name) in Self.screenChanges {
      center.addObserver(forName: name, object: nil, queue: .main) { [unowned self] _ in
        MainActor.assumeIsolated { screensChanged() }
      }
    }
    NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [unowned self] event in
      guard menu?.isStatusButton(event.window) == true else { return event }
      let span = event.hasPreciseScrollingDeltas ? Self.preciseScrollSpan : Self.lineScrollSpan
      let delta = event.scrollingDeltaY / span
      setBrightness(shade.brightness + delta, persist: true)
      return nil
    }
  }

  func setBrightness(_ value: Double, persist: Bool) {
    shade.setBrightness(value)
    shade.isEnabled = true
    render()
    if persist { scheduleSave() }
  }

  func perform(_ action: Action) {
    shade.step(action, steps: Store.steps)
    render()
    scheduleSave()
  }

  /// Shortcuts macOS refused at the last registration because another app holds them.
  private(set) var refused: Set<Action> = []

  func setHotkey(_ key: Hotkey?, for action: Action) {
    Store.setHotkey(key, for: action)
    registerHotkeys()
  }

  /// Saves `key` unless something already holds it, and says what does.
  func record(_ key: Hotkey, for action: Action) -> Conflict? {
    let current = Store.hotkeys()
    if let held = conflict(key, for: action, current: current, system: Hotkeys.systemShortcuts()) { return held }
    Store.setHotkey(key, for: action)
    guard duty.onDuty else { return nil }
    if hotkeys.register(Store.hotkeys()).contains(action) {
      Store.setHotkey(current[action], for: action)
      registerHotkeys()
      return .otherApp
    }
    registerHotkeys()
    return nil
  }

  /// The shortcuts belong to other apps while Dimmer is off duty, and to the recorder while it listens.
  func setRecording(_ on: Bool) {
    duty.recording = on
    registerHotkeys()
  }

  private func registerHotkeys() {
    if duty.hotkeysLive {
      refused = hotkeys.register(Store.hotkeys())
    } else {
      hotkeys.unregisterAll()
    }
  }

  func setTint(_ tint: Tint) {
    Store.tint = tint
    overlays.tint = tint
  }

  func openSettings() { settings.show() }

  /// Every saved setting goes and the shade, tint and shortcuts follow at once. Duty is left alone,
  /// so Dimmer still shows only while the lid is closed.
  func resetToDefaults() {
    pendingSave?.cancel()
    ResetToDefaults.run()
    shade = Store.loadShade()
    overlays.tint = Store.tint
    registerHotkeys()
    render()
  }

  func persist() { Store.save(shade) }

  /// Undocks first, so a lid opening never shows the shade on the laptop screen for a frame.
  private func screensChanged() {
    dockChanged()
    overlays.screensChanged()
  }

  private func dockChanged() {
    duty.screensChanged(builtIn: Self.activeScreensBuiltIn())
    guard duty.onDuty != (menu != nil) else { return }
    if duty.onDuty {
      menu = StatusMenu(controller: self)
    } else {
      menu?.remove()
      menu = nil
    }
    registerHotkeys()
    render()
  }

  private func render() {
    overlays.render(alpha: duty.overlayAlpha(shade))
    menu?.show(shade)
  }

  private static func activeScreensBuiltIn() -> [Bool] {
    var count: UInt32 = 0
    CGGetActiveDisplayList(0, nil, &count)
    var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
    CGGetActiveDisplayList(count, &ids, &count)
    return ids.prefix(Int(count)).map { CGDisplayIsBuiltin($0) != 0 }
  }

  private var pendingSave: Task<Void, Never>?
  private func scheduleSave() {
    pendingSave?.cancel()
    pendingSave = Task {
      guard (try? await Task.sleep(for: Self.saveDelay)) != nil else { return }
      persist()
    }
  }
}
