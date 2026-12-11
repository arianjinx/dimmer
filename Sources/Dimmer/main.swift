import AppKit
import ShadeCore

/// Owns the one `Shade` value and renders every change to the overlays and the menubar icon.
final class Controller {
  private(set) var shade = Store.loadShade()
  private let overlays = Overlays()
  private(set) lazy var hotkeys = Hotkeys { [unowned self] in perform($0) }
  private lazy var menu = StatusMenu(controller: self)
  private lazy var settings = SettingsWindow(controller: self)

  func start() {
    render()
    hotkeys.register(Store.hotkeys())
    NotificationCenter.default.addObserver(
      forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
    ) { [unowned self] _ in MainActor.assumeIsolated { overlays.screensChanged() } }
    NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [unowned self] event in
      guard menu.isStatusButton(event.window) else { return event }
      let delta = event.hasPreciseScrollingDeltas ? event.scrollingDeltaY / 400 : event.scrollingDeltaY / 40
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

  func setHotkey(_ key: Hotkey?, for action: Action) {
    Store.setHotkey(key, for: action)
    hotkeys.register(Store.hotkeys())
  }

  func openSettings() { settings.show() }

  func persist() { Store.save(shade) }

  private func render() {
    overlays.render(alpha: shade.dimAlpha)
    menu.show(shade)
  }

  /// Scrolls and key repeats arrive many times a second; the disk needs the last value only.
  private var pendingSave: DispatchWorkItem?
  private func scheduleSave() {
    pendingSave?.cancel()
    let work = DispatchWorkItem { [unowned self] in persist() }
    pendingSave = work
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: work)
  }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let controller = Controller()
controller.start()
Signature.shared.enableLoginOnFirstRun()
NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: nil) { _ in
  MainActor.assumeIsolated { controller.persist() }
}
app.run()
