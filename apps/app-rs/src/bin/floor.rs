//! The floor for the Rust trial: the least an AppKit app can do and still pass `scripts/bench.swift`.
//! One status item with a drawn icon, and one click-through window per screen at the shade's layer.
//! `scripts/floor.swift` does the same in Swift, call for call. Reads `-brightness` as the bench passes it.

#[cfg(target_os = "macos")]
mod mac {
    use block2::RcBlock;
    use objc2::MainThreadMarker;
    use objc2::rc::Retained;
    use objc2::runtime::Bool;
    use objc2_app_kit::{
        NSApplication, NSApplicationActivationPolicy, NSBackingStoreType, NSBezierPath, NSColor, NSImage, NSScreen,
        NSScreenSaverWindowLevel, NSSquareStatusItemLength, NSStatusBar, NSWindow, NSWindowAnimationBehavior,
        NSWindowCollectionBehavior, NSWindowStyleMask,
    };
    use objc2_foundation::{NSPoint, NSRect, NSSize, NSUserDefaults, ns_string};

    const ICON_SIDE: f64 = 18.0;
    const ICON_INSET: f64 = 4.0;
    const LOWEST_BRIGHTNESS: f64 = 0.1;
    const INVISIBLE_ALPHA: f64 = 0.001;

    pub fn run() {
        let Some(mtm) = MainThreadMarker::new() else { return };
        let app = NSApplication::sharedApplication(mtm);
        app.setActivationPolicy(NSApplicationActivationPolicy::Accessory);

        let draw = RcBlock::new(|rect: NSRect| -> Bool {
            let disc = NSRect::new(
                NSPoint::new(rect.origin.x + ICON_INSET, rect.origin.y + ICON_INSET),
                NSSize::new(rect.size.width - 2.0 * ICON_INSET, rect.size.height - 2.0 * ICON_INSET),
            );
            NSBezierPath::bezierPathWithOvalInRect(disc).fill();
            Bool::YES
        });
        let icon = NSImage::imageWithSize_flipped_drawingHandler(NSSize::new(ICON_SIDE, ICON_SIDE), false, &draw);
        icon.setTemplate(true);
        let item = NSStatusBar::systemStatusBar().statusItemWithLength(NSSquareStatusItemLength);
        if let Some(button) = item.button(mtm) {
            button.setImage(Some(&icon));
        }

        let defaults = NSUserDefaults::standardUserDefaults();
        let key = ns_string!("brightness");
        let brightness = if defaults.objectForKey(key).is_some() {
            defaults.doubleForKey(key)
        } else {
            1.0
        };
        let alpha = 1.0 - brightness.clamp(LOWEST_BRIGHTNESS, 1.0);
        let _windows = if alpha > INVISIBLE_ALPHA {
            overlays(mtm, alpha)
        } else {
            Vec::new()
        };

        app.run();
    }

    fn overlays(mtm: MainThreadMarker, alpha: f64) -> Vec<Retained<NSWindow>> {
        let black = NSColor::colorWithSRGBRed_green_blue_alpha(0.0, 0.0, 0.0, 1.0);
        let mut windows = Vec::new();
        for screen in NSScreen::screens(mtm).iter() {
            let frame = screen.frame();
            // SAFETY: a freshly allocated NSWindow, initialized once, on the main thread.
            let window = unsafe {
                NSWindow::initWithContentRect_styleMask_backing_defer(
                    mtm.alloc(),
                    frame,
                    NSWindowStyleMask::Borderless,
                    NSBackingStoreType::Buffered,
                    true,
                )
            };
            // SAFETY: `windows` holds a strong reference for the life of the process, so the window must not
            // also release itself when it closes.
            unsafe { window.setReleasedWhenClosed(false) };
            window.setBackgroundColor(Some(&black));
            window.setOpaque(false);
            window.setHasShadow(false);
            window.setIgnoresMouseEvents(true);
            window.setAnimationBehavior(NSWindowAnimationBehavior::None);
            window.setLevel(NSScreenSaverWindowLevel + 1);
            window.setCollectionBehavior(
                NSWindowCollectionBehavior::CanJoinAllSpaces
                    | NSWindowCollectionBehavior::Stationary
                    | NSWindowCollectionBehavior::FullScreenAuxiliary
                    | NSWindowCollectionBehavior::IgnoresCycle,
            );
            window.setFrame_display(frame, false);
            window.setAlphaValue(alpha);
            window.orderFrontRegardless();
            windows.push(window);
        }
        windows
    }
}

fn main() {
    #[cfg(target_os = "macos")]
    mac::run();
}
