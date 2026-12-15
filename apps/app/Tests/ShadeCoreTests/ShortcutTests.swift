import Testing
import ShadeCore

let ctrlOptCmd = Modifier.control | Modifier.option | Modifier.command
let dimmerDefaults: [Action: Hotkey] = [
  .toggle: Hotkey(keyCode: 2, modifiers: ctrlOptCmd, label: "⌃⌥⌘D"),
  .brighter: Hotkey(keyCode: 126, modifiers: ctrlOptCmd, label: "⌃⌥⌘↑"),
  .dimmer: Hotkey(keyCode: 125, modifiers: ctrlOptCmd, label: "⌃⌥⌘↓"),
]

@Test func `a shortcut macOS uses is refused`() {
  let spotlight = Hotkey(keyCode: 49, modifiers: Modifier.command, label: "⌘Space")
  let system: Set = [KeyCombo(keyCode: 49, modifiers: Modifier.command)]
  #expect(conflict(spotlight, for: .toggle, current: dimmerDefaults, system: system) == .system)
}

@Test func `system shortcuts compare without non-modifier bits`() {
  let system: Set = [KeyCombo(keyCode: 49, modifiers: Modifier.command | 0x8000_0000)]
  let key = Hotkey(keyCode: 49, modifiers: Modifier.command, label: "⌘Space")
  #expect(conflict(key, for: .toggle, current: [:], system: system) == .system)
}

@Test func `a standard menu shortcut is refused by its name`() {
  let copy = Hotkey(keyCode: 8, modifiers: Modifier.command, label: "⌘C")
  #expect(conflict(copy, for: .dimmer, current: dimmerDefaults, system: []) == .appMenus("Copy"))
  #expect(conflict(copy, for: .dimmer, current: [:], system: [])?.message == "Apps use this shortcut for Copy. Pick another.")
}

@Test func `another Dimmer action's shortcut is refused, the same action's is not`() throws {
  let up = try #require(dimmerDefaults[.brighter])
  #expect(conflict(up, for: .dimmer, current: dimmerDefaults, system: []) == .action(.brighter))
  #expect(conflict(up, for: .brighter, current: dimmerDefaults, system: []) == nil)
}

@Test func `a free shortcut, or one differing only by shift, passes`() {
  let free = Hotkey(keyCode: 2, modifiers: ctrlOptCmd | Modifier.shift, label: "⌃⌥⇧⌘D")
  #expect(conflict(free, for: .dimmer, current: dimmerDefaults, system: []) == nil)
  let shiftCopy = Hotkey(keyCode: 8, modifiers: Modifier.command | Modifier.shift, label: "⇧⌘C")
  #expect(conflict(shiftCopy, for: .dimmer, current: [:], system: []) == nil)
}
