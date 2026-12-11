import AppKit
import ShadeCore

/// Built on first open only, so an app that is never configured never pays for it.
final class SettingsWindow: NSObject, NSWindowDelegate {
  private let window: NSWindow
  private unowned let controller: Controller
  private var recorders: [Action: NSButton] = [:]
  private var recording: (action: Action, monitor: Any)?
  private let warning = NSTextField(wrappingLabelWithString: "")
  private let steps = NSPopUpButton()
  private let tint = NSPopUpButton()

  init(controller: Controller) {
    self.controller = controller
    window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 420, height: 270), styleMask: [.titled, .closable],
      backing: .buffered, defer: true)
    super.init()
    window.title = localized("Dimmer Settings")
    window.isReleasedWhenClosed = false
    window.delegate = self

    steps.addItems(withTitles: Shade.stepChoices.map { String(format: localized("%d steps"), $0) })
    steps.target = self
    steps.action = #selector(stepsChanged(_:))

    tint.addItems(withTitles: Tint.allCases.map(\.title))
    tint.target = self
    tint.action = #selector(tintChanged(_:))

    var rows: [[NSView]] = [[label(localized("Shade color:")), tint], [label(localized("Shortcut steps:")), steps]]
    for action in Action.allCases {
      let button = NSButton(title: "", target: self, action: #selector(record(_:)))
      button.tag = Action.allCases.firstIndex(of: action)!
      button.widthAnchor.constraint(equalToConstant: 150).isActive = true
      let clear = NSButton(
        image: NSImage(systemSymbolName: "xmark.circle.fill", accessibilityDescription: localized("Clear"))!,
        target: self, action: #selector(clear(_:)))
      clear.isBordered = false
      clear.tag = button.tag
      recorders[action] = button
      rows.append([label(String(format: localized("%@:"), action.title)), NSStackView(views: [button, clear])])
    }
    let grid = NSGridView(views: rows)
    grid.column(at: 0).xPlacement = .trailing
    grid.rowSpacing = 12
    grid.columnSpacing = 12
    warning.textColor = .systemRed
    warning.preferredMaxLayoutWidth = 360
    warning.isHidden = true
    let reset = NSButton(title: localized("Reset to Defaults…"), target: self, action: #selector(confirmReset))
    let content = NSStackView(views: [grid, warning, reset, Signature.shared.creditButton()])
    content.orientation = .vertical
    content.alignment = .leading
    content.spacing = 16
    content.setCustomSpacing(8, after: reset)
    content.edgeInsets = NSEdgeInsets(top: 24, left: 24, bottom: 24, right: 24)
    window.contentView = content
    refreshControls()
    window.setContentSize(content.fittingSize)
  }

  func show() {
    NSApp.activate()
    window.center()
    window.makeKeyAndOrderFront(nil)
  }

  func windowWillClose(_ notification: Notification) { stopRecording() }

  @objc private func stepsChanged(_ sender: NSPopUpButton) { Store.steps = Shade.stepChoices[sender.indexOfSelectedItem] }

  @objc private func tintChanged(_ sender: NSPopUpButton) { controller.setTint(Tint.allCases[sender.indexOfSelectedItem]) }

  @objc private func clear(_ sender: NSButton) {
    stopRecording()
    controller.setHotkey(nil, for: Action.allCases[sender.tag])
    refreshLabels()
  }

  /// Global hotkeys would swallow the combination being typed, so they are off while recording.
  @objc private func record(_ sender: NSButton) {
    stopRecording()
    let action = Action.allCases[sender.tag]
    controller.setRecording(true)
    showWarning(nil)
    sender.title = localized("Type shortcut…")
    let monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [unowned self] event in
      if event.keyCode == 53 {  // Escape
        stopRecording()
      } else if let key = Hotkey(event: event) {
        if let held = controller.record(key, for: action) {
          showWarning(held.message)
          NSSound.beep()
        } else {
          stopRecording()
        }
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
    controller.setRecording(false)
    refreshLabels()
  }

  @objc private func confirmReset() {
    stopRecording()
    let alert = NSAlert()
    alert.messageText = localized("Reset Dimmer to its defaults?")
    alert.informativeText = localized("Brightness, shade color, steps and shortcuts go back to their defaults. Start at Login and the menu bar spot stay as they are.")
    alert.addButton(withTitle: localized("Reset")).hasDestructiveAction = true
    alert.addButton(withTitle: localized("Cancel"))
    alert.beginSheetModal(for: window) { [unowned self] response in
      guard response == .alertFirstButtonReturn else { return }
      controller.resetToDefaults()
      showWarning(nil)
      refreshControls()
    }
  }

  private func refreshControls() {
    steps.selectItem(at: Shade.stepChoices.firstIndex(of: Store.steps) ?? 1)
    tint.selectItem(at: Tint.allCases.firstIndex(of: Store.tint) ?? 0)
    refreshLabels()
  }

  private func refreshLabels() {
    let keys = Store.hotkeys()
    for (action, button) in recorders { button.title = keys[action]?.label ?? localized("Record shortcut") }
  }

  private func showWarning(_ text: String?) {
    warning.stringValue = text ?? ""
    warning.isHidden = text == nil
    window.setContentSize(window.contentView?.fittingSize ?? window.frame.size)
  }

  private func label(_ text: String) -> NSTextField { NSTextField(labelWithString: text) }
}
