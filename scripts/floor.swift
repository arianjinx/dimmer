// The floor for the Rust trial: the least an AppKit app can do and still pass scripts/bench.swift.
// One status item with a drawn icon, and one click-through window per screen at the shade's layer.
// apps/app-rs/src/bin/floor.rs does the same in Rust, call for call. Reads -brightness as the bench passes it.
import AppKit

let iconSide: CGFloat = 18
let iconInset: CGFloat = 4
let lowestBrightness = 0.1
let invisibleAlpha = 0.001

let app = NSApplication.shared
app.setActivationPolicy(.accessory)

let icon = NSImage(size: NSSize(width: iconSide, height: iconSide), flipped: false) { rect in
  NSBezierPath(ovalIn: rect.insetBy(dx: iconInset, dy: iconInset)).fill()
  return true
}
icon.isTemplate = true
let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
item.button?.image = icon

let defaults = UserDefaults.standard
let brightness = defaults.object(forKey: "brightness") == nil ? 1 : defaults.double(forKey: "brightness")
let alpha = 1 - min(max(brightness, lowestBrightness), 1)
var windows: [NSWindow] = []
if alpha > invisibleAlpha {
  let black = NSColor(srgbRed: 0, green: 0, blue: 0, alpha: 1)
  for screen in NSScreen.screens {
    let window = NSWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: true)
    window.isReleasedWhenClosed = false
    window.backgroundColor = black
    window.isOpaque = false
    window.hasShadow = false
    window.ignoresMouseEvents = true
    window.animationBehavior = .none
    window.level = NSWindow.Level(rawValue: NSWindow.Level.screenSaver.rawValue + 1)
    window.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
    window.setFrame(screen.frame, display: false)
    window.alphaValue = alpha
    window.orderFrontRegardless()
    windows.append(window)
  }
}

app.run()
