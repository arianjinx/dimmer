import AppKit
import ShadeCore

/// The status item and its menu. It reads the shade on open and reports edits to `controller`.
/// The menu fills on its first open, so launch pays for the icon only.
final class StatusMenu: NSObject, NSMenuDelegate {
  private let item = Signature.shared.statusItem(length: NSStatusItem.squareLength)
  private let menu = NSMenu()
  private lazy var slider = NSSlider(value: 1, minValue: Shade.range.lowerBound, maxValue: 1, target: nil, action: nil)
  private lazy var enableItem = NSMenuItem(title: localized("Dim Screens"), action: #selector(toggle), keyEquivalent: "")
  private lazy var stateItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
  private unowned let controller: Controller
  private static let bright = sun(long: true, description: "Dimmer")
  private static let dim = sun(long: false, description: localized("Dimmer, dimming"))

  /// A sun drawn in code: long rays when bright; dots and a half-filled disc when dimming, so the two read
  /// apart at a glance. Drawing it costs about 0.7 MB less
  /// than an SF Symbol, which loads the whole symbol catalog.
  static func sun(long: Bool, description: String) -> NSImage {
    let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
      let center = NSPoint(x: 9, y: 9)
      let disc = NSBezierPath(ovalIn: NSRect(x: 9 - 3.3, y: 9 - 3.3, width: 6.6, height: 6.6))
      disc.lineWidth = 1.3
      disc.stroke()
      if !long {
        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(rect: NSRect(x: 0, y: 0, width: 18, height: 9)).addClip()
        disc.fill()
        NSGraphicsContext.restoreGraphicsState()
      }
      let rays = NSBezierPath()
      rays.lineWidth = long ? 1.3 : 1.9
      rays.lineCapStyle = .round
      for i in 0..<8 {
        let angle = Double(i) * .pi / 4
        let (inner, outer) = long ? (5.7, 7.5) : (6.4, 6.45)
        rays.move(to: NSPoint(x: center.x + inner * cos(angle), y: center.y + inner * sin(angle)))
        rays.line(to: NSPoint(x: center.x + outer * cos(angle), y: center.y + outer * sin(angle)))
      }
      rays.stroke()
      return true
    }
    image.isTemplate = true
    image.accessibilityDescription = description
    return image
  }

  init(controller: Controller) {
    self.controller = controller
    super.init()
    menu.delegate = self
    item.menu = menu
  }

  func menuNeedsUpdate(_ menu: NSMenu) {
    guard menu.items.isEmpty else { return }
    slider.target = self
    slider.action = #selector(sliderMoved)
    slider.isContinuous = true
    slider.setAccessibilityLabel(localized("Brightness"))
    enableItem.target = self
    stateItem.isEnabled = false
    menu.addItem(stateItem)
    let sliderItem = NSMenuItem()
    sliderItem.view = sliderRow()
    menu.addItem(sliderItem)
    menu.addItem(.separator())
    menu.addItem(enableItem)
    Signature.shared.menuFooter(settings: action(localized("Settings…"), #selector(openSettings), key: ",")).forEach(menu.addItem)
  }

  /// Keeps the icon in step with the shade; the menu itself refreshes only when it opens.
  func show(_ shade: Shade) {
    item.button?.image = shade.needsOverlay ? Self.dim : Self.bright
    item.button?.setAccessibilityValue(Self.percent(shade.brightness))
  }

  private static func percent(_ value: Double) -> String {
    NumberFormatter.localizedString(from: value as NSNumber, number: .percent)
  }

  /// Takes the icon off the menubar. macOS forgets a removed item's spot, so this writes it back, and the
  /// next `Signature.statusItem` puts the icon where it was, a Command-drag included.
  func remove() {
    let key = "NSStatusItem Preferred Position \(Signature.appID)"
    let spot = UserDefaults.standard.object(forKey: key)
    NSStatusBar.system.removeStatusItem(item)
    UserDefaults.standard.set(spot, forKey: key)
  }

  /// Scrolling over the icon changes brightness without opening the menu.
  func isStatusButton(_ window: NSWindow?) -> Bool { window != nil && window === item.button?.window }

  func menuWillOpen(_ menu: NSMenu) {
    Signature.shared.refresh()
    slider.doubleValue = controller.shade.brightness
    describeSlider()
    describeState()
  }

  func menuDidClose(_ menu: NSMenu) { controller.persist() }

  @objc private func sliderMoved() {
    controller.setBrightness(slider.doubleValue, persist: false)
    describeSlider()
    describeState()
  }

  /// The dimmed line at the top says what Dimmer is doing now; the slider alone does not say off from 100%.
  private func describeState() {
    let shade = controller.shade
    stateItem.title = shade.needsOverlay ? String(format: localized("Dimmed to %@"), Self.percent(shade.brightness)) : localized("Not Dimming")
    enableItem.state = shade.isEnabled ? .on : .off
  }

  private func describeSlider() {
    let text = Self.percent(slider.doubleValue)
    slider.setAccessibilityValueDescription(text)
    slider.toolTip = text
  }
  @objc private func toggle() { controller.perform(.toggle) }
  @objc private func openSettings() { controller.openSettings() }

  private func action(_ title: String, _ selector: Selector, key: String = "") -> NSMenuItem {
    let item = NSMenuItem(title: title, action: selector, keyEquivalent: key)
    item.target = self
    return item
  }

  private func sliderRow() -> NSView {
    let row = NSView(frame: NSRect(x: 0, y: 0, width: 260, height: 32))
    let low = NSImageView(image: Self.sun(long: false, description: localized("Darker")))
    let high = NSImageView(image: Self.sun(long: true, description: localized("Brighter")))
    for icon in [low, high] {
      icon.contentTintColor = .secondaryLabelColor
      icon.setAccessibilityElement(false)
    }
    low.frame = NSRect(x: 14, y: 7, width: 18, height: 18)
    let sliderHeight = slider.fittingSize.height
    let shadow = slider.alignmentRectInsets
    slider.frame = NSRect(
      x: 38, y: (row.frame.height - sliderHeight + shadow.top - shadow.bottom) / 2, width: 184, height: sliderHeight)
    high.frame = NSRect(x: 228, y: 7, width: 18, height: 18)
    row.autoresizingMask = .width
    slider.autoresizingMask = .width
    high.autoresizingMask = .minXMargin
    for view in [low, slider, high] { row.addSubview(view) }
    return row
  }
}
