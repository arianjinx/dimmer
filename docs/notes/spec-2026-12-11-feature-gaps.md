# Feature gaps

Features Dimmer could add later, most useful first. Each one is a candidate, not a plan; a plan becomes a GitHub issue. Each closed one says where it landed.

- **Shortcut conflict warning.** When a recorded shortcut is already taken by macOS or by another app's menu, Dimmer fails silently and the key does nothing. The recorder should say what holds the shortcut and refuse it. **Closed:** the recorder refuses a shortcut macOS, a standard menu command, another Dimmer action or another app holds, and names it.
- **Overlay color.** The shade is always black. A color setting, such as a warm tint for the evening, would let the shade work as a color filter as well. **Closed:** Settings › Shade color offers Black, Warm, Amber and Red.
- **Other languages.** The menu, the settings window and the shortcut recorder are English only. Localizing them would make Dimmer usable for people who read another language. **Closed:** Indonesian, German, Spanish, French, Japanese and Simplified Chinese. Start at Login, About and Quit stay English until the shared Signature.swift is localized.
- **Intel Macs.** Dimmer ships an Apple silicon binary only. A universal binary would also run on Intel Macs. **Closed:** `dist/Dimmer.app` is universal.
- **Older macOS.** Dimmer needs macOS 14. Supporting macOS 11 to 13 would reach Macs that cannot update. **Partly closed:** Dimmer runs on macOS 13. macOS 11 and 12 need Start at Login in the shared Signature.swift to stop depending on SMAppService.
