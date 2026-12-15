import AppKit
import ShadeCore

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let directory = CommandLine.arguments[1]
let looks: [(String, NSAppearance.Name)] = [("light", .aqua), ("dark", .darkAqua)]

func write(_ rep: NSBitmapImageRep, _ name: String) {
  try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(directory)/\(name)"))
  print("wrote \(directory)/\(name)")
}

func snapshot(_ view: NSView, _ look: NSAppearance.Name, _ name: String) {
  view.appearance = NSAppearance(named: look)
  view.layoutSubtreeIfNeeded()
  view.wantsLayer = true
  NSAppearance(named: look)!.performAsCurrentDrawingAppearance {
    view.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
  }
  let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
  NSAppearance(named: look)!.performAsCurrentDrawingAppearance { view.cacheDisplay(in: view.bounds, to: rep) }
  write(rep, name)
}

func icons() {
  let scenes: [(String, NSImage)] = [
    ("off, or at 100%", Glyph.sun.image(18)),
    ("dimming", Glyph.sunDimmed.image(18)),
  ]
  let scale: CGFloat = 4, rowHeight: CGFloat = 24, width: CGFloat = 220
  let height = rowHeight * CGFloat(scenes.count)
  let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: Int(width * scale), pixelsHigh: Int(height * scale), bitsPerSample: 8,
    samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  rep.size = NSSize(width: width, height: height)
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  for (row, (name, image)) in scenes.enumerated() {
    let y = height - rowHeight * CGFloat(row + 1)
    NSColor(white: 0.93, alpha: 1).setFill()
    NSRect(x: 0, y: y, width: 160, height: rowHeight).fill()
    NSColor(white: 0.16, alpha: 1).setFill()
    NSRect(x: 160, y: y, width: 60, height: rowHeight).fill()
    (name as NSString).draw(at: NSPoint(x: 6, y: y + 6), withAttributes: [.font: NSFont.systemFont(ofSize: 10)])
    for (x, color) in [(CGFloat(128), NSColor.black), (CGFloat(181), NSColor.white)] {
      let tinted = NSImage(size: image.size, flipped: false) { rect in
        image.draw(in: rect)
        color.set()
        rect.fill(using: .sourceAtop)
        return true
      }
      tinted.draw(at: NSPoint(x: x, y: y + (rowHeight - image.size.height) / 2), from: .zero, operation: .sourceOver, fraction: 1)
    }
  }
  NSGraphicsContext.restoreGraphicsState()
  write(rep, "icons.png")
}

func menus(_ controller: Controller) {
  let scenes: [(String, Double, Bool)] = [("off", 0.6, false), ("on at 100%", 1, true), ("dimming to 60%", 0.6, true)]
  for (name, brightness, enabled) in scenes {
    controller.setBrightness(brightness, persist: false)
    if !enabled { controller.perform(.toggle) }
    let status = StatusMenu(controller: controller)
    let menu = NSMenu()
    status.menuNeedsUpdate(menu)
    status.menuWillOpen(menu)
    print("menu \(name):")
    for item in menu.items where !item.isHidden {
      if item.isSeparatorItem { print("  ----"); continue }
      if let view = item.view {
        print("  [\(view.subviews.compactMap { ($0 as? NSSlider)?.toolTip }.first.map { "slider \($0)" } ?? "view")]")
        if name == "dimming to 60%" { for (look, appearance) in looks { snapshot(view, appearance, "menu-slider-\(look).png") } }
        continue
      }
      let check = item.state == .on ? "✓ " : ""
      let key = item.keyEquivalent.isEmpty ? "" : "  ⌘\(item.keyEquivalent.uppercased())"
      print("  \(check)\(item.title)\(key)\(item.isEnabled && item.action != nil ? "" : "  (dim)")")
    }
    status.menuDidClose(menu)
    status.remove()
  }
}

func settings(_ controller: Controller) {
  for (look, appearance) in looks {
    if look == "dark" {
      controller.setTint(.warm)
      UserDefaults.standard.set(5, forKey: "steps")
      controller.setHotkey(nil, for: .toggle)
    }
    let settings = SettingsWindow(controller: controller)
    guard let window = NSApp.windows.last(where: { $0.title == localized("Dimmer Settings") }), let view = window.contentView else {
      fatalError("the Settings window was not created")
    }
    window.appearance = NSAppearance(named: appearance)
    snapshot(view, appearance, "settings-\(look).png")
    showConflict(in: view)
    snapshot(view, appearance, "settings-conflict-\(look).png")
    window.close()
    _ = settings
  }
}

func showConflict(in view: NSView) {
  func grids(_ view: NSView) -> [NSGridView] { (view as? NSGridView).map { [$0] } ?? view.subviews.flatMap(grids) }
  guard let grid = grids(view).first,
    let row = (0..<grid.numberOfRows).map(grid.row(at:)).first(where: { $0.isHidden }),
    let warning = (0..<row.numberOfCells).compactMap({ row.cell(at: $0).contentView as? NSStackView }).first,
    let text = warning.views.compactMap({ $0 as? NSTextField }).first
  else { fatalError("the Settings window has no shortcut warning row") }
  text.stringValue = localized("Use ⌘, ⌥ or ⌃ in the shortcut.")
  row.isHidden = false
  view.setFrameSize(view.fittingSize)
}

func reset() {
  let alert = SettingsWindow.resetAlert()
  alert.layout()
  print("reset alert: \(alert.messageText) | \(alert.informativeText) | \(alert.buttons.map(\.title).joined(separator: " / "))")
  for (look, appearance) in looks { snapshot(alert.window.contentView!, appearance, "reset-\(look).png") }
}

let domain = Bundle.main.bundleIdentifier!
UserDefaults.standard.removePersistentDomain(forName: domain)
let controller = Controller()
icons()
menus(controller)
UserDefaults.standard.removePersistentDomain(forName: domain)
settings(controller)
reset()
UserDefaults.standard.removePersistentDomain(forName: domain)
