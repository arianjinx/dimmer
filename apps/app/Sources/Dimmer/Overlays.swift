import AppKit
import ShadeCore

/// One black, click-through window per screen. Only `alphaValue` changes while dimming, which the
/// window server applies without redrawing anything. At zero the windows leave the screen entirely,
/// so an undimmed Mac composites nothing extra.
final class Overlays {
  /// Above menus, the Dock and full-screen apps.
  private static let level = NSWindow.Level(rawValue: NSWindow.Level.screenSaver.rawValue + 1)

  private var windows: [NSWindow] = []
  private var alpha = 0.0
  var tint = Store.tint {
    didSet { for w in windows { w.backgroundColor = color } }
  }
  private var color: NSColor {
    let c = tint.rgb
    return NSColor(srgbRed: c.red, green: c.green, blue: c.blue, alpha: 1)
  }

  func render(alpha: Double) {
    self.alpha = alpha
    guard alpha > Shade.invisibleAlpha else {
      for w in windows where w.isVisible { w.orderOut(nil) }
      return
    }
    if windows.isEmpty { rebuild() }
    for w in windows {
      w.alphaValue = alpha
      if !w.isVisible { w.orderFrontRegardless() }
    }
  }

  /// Screens were added, removed or resized: drop the windows and let the next render rebuild them.
  func screensChanged() {
    for w in windows { w.orderOut(nil) }
    windows = []
    render(alpha: alpha)
  }

  private func rebuild() {
    windows = NSScreen.screens.map { screen in
      let w = NSWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: true)
      w.isReleasedWhenClosed = false
      w.backgroundColor = color
      w.isOpaque = false
      w.hasShadow = false
      w.ignoresMouseEvents = true
      w.animationBehavior = .none
      w.level = Self.level
      w.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
      w.setFrame(screen.frame, display: false)
      return w
    }
  }
}
