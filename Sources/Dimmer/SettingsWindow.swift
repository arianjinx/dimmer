import AppKit
import ServiceManagement
import ShadeCore

/// Built on first open only, so an app that is never configured never pays for it.
final class SettingsWindow: NSObject, NSWindowDelegate {
  private let window: NSWindow
  private unowned let controller: Controller
  private var recorders: [Action: NSButton] = [:]
  private var recording: (action: Action, monitor: Any)?

  init(controller: Controller) {
    self.controller = controller
    window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 420, height: 230), styleMask: [.titled, .closable],
      backing: .buffered, defer: true)
    super.init()
    window.title = "Dimmer Settings"
    window.isReleasedWhenClosed = false
    window.delegate = self

    let login = NSButton(checkboxWithTitle: "Start at login", target: self, action: #selector(toggleLogin(_:)))
    login.state = LoginItem.enabled ? .on : .off
    login.isEnabled = LoginItem.available

    let steps = NSPopUpButton()
    steps.addItems(withTitles: Shade.stepChoices.map { "\($0) steps" })
    steps.selectItem(at: Shade.stepChoices.firstIndex(of: Store.steps) ?? 1)
    steps.target = self
    steps.action = #selector(stepsChanged(_:))

    var rows: [[NSView]] = [[label("General:"), login], [label("Shortcut steps:"), steps]]
    for action in Action.allCases {
      let button = NSButton(title: "", target: self, action: #selector(record(_:)))
      button.tag = Action.allCases.firstIndex(of: action)!
      button.widthAnchor.constraint(equalToConstant: 150).isActive = true
      let clear = NSButton(
        image: NSImage(systemSymbolName: "xmark.circle.fill", accessibilityDescription: "Clear")!,
        target: self, action: #selector(clear(_:)))
      clear.isBordered = false
      clear.tag = button.tag
      recorders[action] = button
      rows.append([label(action.title + ":"), NSStackView(views: [button, clear])])
    }
    let grid = NSGridView(views: rows)
    grid.column(at: 0).xPlacement = .trailing
    grid.rowSpacing = 10
    grid.translatesAutoresizingMaskIntoConstraints = false
    let content = NSView()
    content.addSubview(grid)
    NSLayoutConstraint.activate([
      grid.centerXAnchor.constraint(equalTo: content.centerXAnchor),
      grid.centerYAnchor.constraint(equalTo: content.centerYAnchor),
    ])
    window.contentView = content
    refreshLabels()
  }

  func show() {
    NSApp.activate()
    window.center()
    window.makeKeyAndOrderFront(nil)
  }

  func windowWillClose(_ notification: Notification) { stopRecording() }

  @objc private func toggleLogin(_ sender: NSButton) {
    LoginItem.set(sender.state == .on)
    sender.state = LoginItem.enabled ? .on : .off
  }

  @objc private func stepsChanged(_ sender: NSPopUpButton) { Store.steps = Shade.stepChoices[sender.indexOfSelectedItem] }

  @objc private func clear(_ sender: NSButton) {
    stopRecording()
    controller.setHotkey(nil, for: Action.allCases[sender.tag])
    refreshLabels()
  }

  /// Global hotkeys would swallow the combination being typed, so they are off while recording.
  @objc private func record(_ sender: NSButton) {
    stopRecording()
    let action = Action.allCases[sender.tag]
    controller.hotkeys.unregisterAll()
    sender.title = "Type shortcut…"
    let monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [unowned self] event in
      if event.keyCode == 53 {  // Escape
        stopRecording()
      } else if let key = Hotkey(event: event) {
        controller.setHotkey(key, for: action)
        stopRecording()
      } else {
        NSSound.beep()
      }
      return nil
    }
    recording = monitor.map { (action, $0) }
  }

  private func stopRecording() {
    guard let recording else { return }
    NSEvent.removeMonitor(recording.monitor)
    self.recording = nil
    controller.hotkeys.register(Store.hotkeys())
    refreshLabels()
  }

  private func refreshLabels() {
    let keys = Store.hotkeys()
    for (action, button) in recorders { button.title = keys[action]?.label ?? "Record shortcut" }
  }

  private func label(_ text: String) -> NSTextField { NSTextField(labelWithString: text) }
}

/// Only the packaged app can be a login item; a bare `swift run` binary has no bundle id.
enum LoginItem {
  static let available = Bundle.main.bundleIdentifier != nil
  static var enabled: Bool { SMAppService.mainApp.status == .enabled }

  static func set(_ on: Bool) {
    do { try on ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister() } catch {
      FileHandle.standardError.write(Data("login item: \(error)\n".utf8))
    }
  }

  /// On the first run the app adds itself; after that the setting decides.
  static func enableOnFirstRun() {
    let key = "loginItemConfigured"
    guard available, !UserDefaults.standard.bool(forKey: key) else { return }
    set(true)
    UserDefaults.standard.set(true, forKey: key)
  }
}
