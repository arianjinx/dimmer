import AppKit
import Carbon.HIToolbox
import ShadeCore

/// An accessory app has no main menu, so nothing maps Escape or ⌘W to Close unless the window does.
final class ClosableWindow: NSWindow {
  override func performKeyEquivalent(with event: NSEvent) -> Bool {
    let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
    let commandW = flags == .command && event.charactersIgnoringModifiers == "w"
    let escape = flags.isEmpty && Int(event.keyCode) == kVK_Escape
    guard commandW || escape else { return super.performKeyEquivalent(with: event) }
    performClose(nil)
    return true
  }
}

/// Built on first open only, so an app that is never configured never pays for it.
final class SettingsWindow: NSObject, NSWindowDelegate {
  private static let controlWidth: CGFloat = 160
  private static let columnWidth: CGFloat = controlWidth + 24

  private let window: NSWindow
  private unowned let controller: Controller
  private var recorders: [Action: NSButton] = [:]
  private var clears: [Action: NSButton] = [:]
  private var warnings: [Action: (row: NSGridRow, text: NSTextField)] = [:]
  private var recording: (action: Action, monitor: Any)?
  private let steps = NSPopUpButton()
  private let tint = NSPopUpButton()

  init(controller: Controller) {
    self.controller = controller
    window = ClosableWindow(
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
    for popup in [tint, steps] { popup.widthAnchor.constraint(equalToConstant: Self.controlWidth).isActive = true }

    let grid = NSGridView(views: [labelled(localized("Color:"), tint)])
    addHint(localized("Other colors also tint the screen."), to: grid)
    for (tag, action) in Action.allCases.enumerated() {
      let recorder = grid.addRow(with: recorderRow(for: action, tag: tag))
      if tag == 0 { recorder.topPadding = 12 }
      let text = NSTextField(wrappingLabelWithString: "")
      let font = NSFont.systemFont(ofSize: NSFont.smallSystemFontSize)
      text.font = font
      text.preferredMaxLayoutWidth = Self.columnWidth - 24
      let triangle = Glyph.warning.image(13, filled: true)
      let baseline = (triangle.size.height - font.capHeight) / 2
      triangle.alignmentRect = NSRect(x: 0, y: baseline, width: triangle.size.width, height: triangle.size.height - baseline)
      let icon = NSImageView(image: triangle)
      icon.contentTintColor = .systemOrange
      let warning = NSStackView(views: [icon, text])
      warning.alignment = .firstBaseline
      warning.spacing = 4
      let row = grid.addRow(with: [NSGridCell.emptyContentView, warning])
      row.topPadding = -4
      row.isHidden = true
      warnings[action] = (row, text)
    }
    grid.addRow(with: labelled(localized("Brightness steps:"), steps))
    addHint(localized("How far each brightness shortcut moves."), to: grid)
    grid.column(at: 0).xPlacement = .trailing
    grid.column(at: 1).width = Self.columnWidth
    grid.rowAlignment = .firstBaseline
    grid.rowSpacing = 8
    grid.columnSpacing = 8

    let separator = NSBox()
    separator.boxType = .separator
    let reset = NSButton(title: localized("Reset to Defaults…"), target: self, action: #selector(confirmReset))
    let content = NSStackView(views: [grid, separator, reset, Signature.shared.creditButton()])
    content.orientation = .vertical
    content.alignment = .leading
    content.spacing = 12
    content.setCustomSpacing(20, after: grid)
    content.setCustomSpacing(8, after: reset)
    content.edgeInsets = NSEdgeInsets(top: 24, left: 24, bottom: 20, right: 24)
    separator.widthAnchor.constraint(equalTo: grid.widthAnchor).isActive = true
    window.contentView = content
    window.autorecalculatesKeyViewLoop = true
    window.initialFirstResponder = tint
    refreshControls()
    window.setContentSize(content.fittingSize)
    window.center()
    window.setFrameAutosaveName("Settings")
    fitToContent(animate: false)
  }

  func show() {
    NSApp.activate()
    window.makeKeyAndOrderFront(nil)
    window.orderFrontRegardless()
  }

  func windowWillClose(_ notification: Notification) { stopRecording() }

  /// Global hotkeys are off while recording, so leaving the window must give them back.
  func windowDidResignKey(_ notification: Notification) { stopRecording() }

  @objc private func stepsChanged(_ sender: NSPopUpButton) { Store.steps = Shade.stepChoices[sender.indexOfSelectedItem] }

  @objc private func tintChanged(_ sender: NSPopUpButton) { controller.setTint(Tint.allCases[sender.indexOfSelectedItem]) }

  @objc private func clear(_ sender: NSButton) {
    stopRecording()
    showWarning(nil)
    controller.setHotkey(nil, for: Action.allCases[sender.tag])
    refreshLabels()
  }

  /// A click on the recorder that is listening cancels it. Global hotkeys would swallow the combination
  /// being typed, so they are off while recording.
  @objc private func record(_ sender: NSButton) {
    let action = Action.allCases[sender.tag]
    let wasRecording = recording?.action == action
    stopRecording()
    showWarning(nil)
    guard !wasRecording else { return }
    controller.setRecording(true)
    sender.state = .on
    sender.title = localized("Type Shortcut…")
    let monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [unowned self] event in
      guard !event.isARepeat else { return nil }
      let flags = event.modifierFlags.intersection([.command, .option, .control, .shift])
      switch (Int(event.keyCode), flags.isEmpty) {
      case (kVK_Escape, true):
        stopRecording()
      case (kVK_Tab, _):
        stopRecording()
        return event
      case (kVK_Delete, true), (kVK_ForwardDelete, true):
        controller.setHotkey(nil, for: action)
        stopRecording()
      default:
        guard let key = Hotkey(event: event) else {
          showWarning(localized("Use ⌘, ⌥ or ⌃ in the shortcut."), for: action)
          NSSound.beep()
          return nil
        }
        if let held = controller.record(key, for: action) {
          showWarning(held.message, for: action)
          NSSound.beep()
        } else {
          showWarning(nil)
          stopRecording()
        }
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
    Self.resetAlert().beginSheetModal(for: window) { [unowned self] response in
      guard response == .alertFirstButtonReturn else { return }
      controller.resetToDefaults()
      showWarning(nil)
      refreshControls()
    }
  }

  static func resetAlert() -> NSAlert {
    let alert = NSAlert()
    alert.messageText = localized("Reset Dimmer to its defaults?")
    alert.informativeText = localized("Brightness, color, steps and shortcuts return to their defaults. Start at Login and the icon's place in the menu bar don't change.")
    alert.addButton(withTitle: localized("Reset")).hasDestructiveAction = true
    alert.addButton(withTitle: localized("Cancel"))
    return alert
  }

  private func refreshControls() {
    steps.selectItem(at: Shade.stepChoices.firstIndex(of: Store.steps) ?? 1)
    tint.selectItem(at: Tint.allCases.firstIndex(of: Store.tint) ?? 0)
    refreshLabels()
  }

  private func refreshLabels() {
    let keys = Store.hotkeys()
    for (action, button) in recorders {
      button.state = .off
      clears[action]?.isHidden = keys[action] == nil
      if let key = keys[action] {
        button.title = key.label
      } else {
        let center = NSMutableParagraphStyle()
        center.alignment = .center
        button.attributedTitle = NSAttributedString(
          string: localized("Record Shortcut"),
          attributes: [.foregroundColor: NSColor.secondaryLabelColor, .font: NSFont.systemFont(ofSize: NSFont.systemFontSize), .paragraphStyle: center])
      }
    }
  }

  /// Shows `text` under the recorder of `action`, or hides every warning, and tells VoiceOver.
  private func showWarning(_ text: String?, for action: Action? = nil) {
    let wanted = text == nil ? nil : action
    let shown = { Action.allCases.filter { self.warnings[$0]?.row.isHidden == false } }
    let before = shown()
    for (each, warning) in warnings {
      warning.row.isHidden = each != wanted
      warning.text.stringValue = each == wanted ? text ?? "" : ""
    }
    if let text, let wanted, let field = warnings[wanted]?.text {
      NSAccessibility.post(
        element: field, notification: .announcementRequested,
        userInfo: [.announcement: text, .priority: NSAccessibilityPriorityLevel.high.rawValue])
    }
    if shown() != before || wanted != nil { fitToContent(animate: window.isVisible) }
  }

  /// Resizes to the content with the title bar held still, so controls never jump under the pointer.
  private func fitToContent(animate: Bool) {
    guard let size = window.contentView?.fittingSize else { return }
    var frame = window.frameRect(forContentRect: NSRect(origin: .zero, size: size))
    frame.origin = NSPoint(x: window.frame.minX, y: window.frame.maxY - frame.height)
    window.setFrame(frame, display: true, animate: animate)
  }

  private func recorderRow(for action: Action, tag: Int) -> [NSView] {
    let button = NSButton(title: "", target: self, action: #selector(record(_:)))
    button.setButtonType(.pushOnPushOff)
    button.tag = tag
    button.widthAnchor.constraint(equalToConstant: Self.controlWidth).isActive = true
    let clear = NSButton(
      image: Glyph.close.image(16, filled: true), target: self, action: #selector(clear(_:)))
    clear.isBordered = false
    clear.contentTintColor = .tertiaryLabelColor
    clear.tag = tag
    clear.setAccessibilityLabel(String(format: localized("Clear the %@ shortcut"), action.title))
    for size in [clear.widthAnchor, clear.heightAnchor] { size.constraint(equalToConstant: 20).isActive = true }
    recorders[action] = button
    clears[action] = clear
    let label = NSTextField(labelWithString: String(format: localized("%@:"), action.title))
    button.setAccessibilityTitleUIElement(label)
    let controls = NSStackView(views: [button, clear])
    controls.spacing = 4
    return [label, controls]
  }

  /// One short secondary line under the control above it, for an option whose title does not say its effect.
  private func addHint(_ text: String, to grid: NSGridView) {
    let hint = NSTextField(wrappingLabelWithString: text)
    hint.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
    hint.textColor = .secondaryLabelColor
    hint.preferredMaxLayoutWidth = Self.columnWidth
    grid.addRow(with: [NSGridCell.emptyContentView, hint]).topPadding = -4
  }

  private func labelled(_ text: String, _ control: NSControl) -> [NSView] {
    let label = NSTextField(labelWithString: text)
    control.setAccessibilityTitleUIElement(label)
    return [label, control]
  }
}
