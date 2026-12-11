import Testing
import ShadeCore

@Test(arguments: [(-3.0, 0.1), (0.0, 0.1), (0.5, 0.5), (2.0, 1.0), (.nan, 1.0), (.infinity, 1.0)])
func `brightness stays inside the safe range`(input: Double, expected: Double) {
  #expect(Shade(brightness: input).brightness == expected)
}

@Test func `full brightness or a disabled shade needs no overlay`() {
  #expect(!Shade(brightness: 1).needsOverlay)
  #expect(!Shade(brightness: 0.3, isEnabled: false).needsOverlay)
  #expect(Shade(brightness: 0.3).needsOverlay)
  #expect(abs(Shade(brightness: 0.3).dimAlpha - 0.7) < 1e-12)
}

@Test func `stepping walks evenly spaced levels and stops at the ends`() {
  var s = Shade(brightness: 1)
  var seen: [Double] = []
  for _ in 0..<12 { s.step(.dimmer, steps: 10); seen.append(s.brightness) }
  #expect(abs(seen[0] - 0.91) < 1e-9)
  #expect(seen[9] == 0.1)
  #expect(seen[11] == 0.1)
  for _ in 0..<12 { s.step(.brighter, steps: 10) }
  #expect(s.brightness == 1)
}

@Test func `stepping snaps from a slider position between levels`() {
  var up = Shade(brightness: 0.5)
  up.step(.brighter, steps: 5)
  #expect(abs(up.brightness - 0.64) < 1e-9)
  var down = Shade(brightness: 0.5)
  down.step(.dimmer, steps: 5)
  #expect(abs(down.brightness - 0.46) < 1e-9)
}

@Test func `docked only when no active screen is built in`() {
  #expect(isDocked(builtIn: [false]) == true)
  #expect(isDocked(builtIn: [false, false]) == true)
  #expect(isDocked(builtIn: [true]) == false)
  #expect(isDocked(builtIn: [false, true]) == false)
  #expect(isDocked(builtIn: []) == nil)
}

@Test func `a brightness key turns a disabled shade back on`() {
  var s = Shade(brightness: 0.5, isEnabled: false)
  s.step(.dimmer, steps: 10)
  #expect(s.isEnabled)
  s.step(.toggle, steps: 10)
  #expect(!s.isEnabled)
}

@Test func `an unknown saved tint falls back to black`() {
  #expect(Tint(saved: nil) == .black)
  #expect(Tint(saved: "sepia") == .black)
  #expect(Tint(saved: "warm") == .warm)
  #expect(Tint.black.rgb == (0, 0, 0))
}
