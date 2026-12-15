import Testing
import ShadeCore

struct SplitMix64: RandomNumberGenerator {
  var state: UInt64
  mutating func next() -> UInt64 {
    state &+= 0x9E37_79B9_7F4A_7C15
    var z = state
    z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
    z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
    return z ^ (z >> 31)
  }
}

enum Op {
  case set(Double)
  case step(Action, Int)
}

extension SplitMix64 {
  static let seed: UInt64 = 0xD1_44E2

  mutating func brightness() -> Double {
    switch Int.random(in: 0..<10, using: &self) {
    case 0: pick([.nan, .infinity, -.infinity, -1, 0, 0.1, 1, 2, .ulpOfOne, 0.1 - 1e-12])
    default: Double.random(in: -0.5...1.5, using: &self)
    }
  }

  mutating func pick<T>(_ choices: [T]) -> T { choices[Int.random(in: choices.indices, using: &self)] }

  mutating func steps() -> Int { pick(Shade.stepChoices) }

  mutating func op() -> Op {
    Int.random(in: 0..<4, using: &self) == 0
      ? .set(brightness()) : .step(pick(Action.allCases), steps())
  }

  mutating func shade() -> Shade {
    var shade = Shade(brightness: brightness(), isEnabled: Bool.random(using: &self))
    for _ in 0..<Int.random(in: 0..<30, using: &self) { shade.apply(op()) }
    return shade
  }
}

extension Shade {
  mutating func apply(_ op: Op) {
    switch op {
    case .set(let value): setBrightness(value)
    case .step(let action, let steps): step(action, steps: steps)
    }
  }
}

@Suite struct Properties {
  static let cases = 20_000

  @Test func `brightness stays in range`() {
    var rng = SplitMix64(state: SplitMix64.seed)
    for _ in 0..<Self.cases {
      var shade = Shade(brightness: rng.brightness(), isEnabled: Bool.random(using: &rng))
      for _ in 0..<40 {
        shade.apply(rng.op())
        guard (0.1...1).contains(shade.brightness) else {
          Issue.record("brightness \(shade.brightness)")
          return
        }
      }
    }
  }

  @Test func `alpha follows brightness`() {
    var rng = SplitMix64(state: SplitMix64.seed &+ 1)
    for _ in 0..<Self.cases {
      let shade = rng.shade()
      let expected = shade.isEnabled ? 1 - shade.brightness : 0
      guard shade.dimAlpha == expected, shade.dimAlpha <= 0.9, shade.needsOverlay == (expected > 0.001) else {
        Issue.record("alpha \(shade.dimAlpha) for \(shade)")
        return
      }
    }
  }

  @Test func `steps move one way`() {
    var rng = SplitMix64(state: SplitMix64.seed &+ 2)
    for _ in 0..<Self.cases {
      let before = rng.shade()
      let steps = rng.steps()
      var up = before, down = before
      up.step(.brighter, steps: steps)
      down.step(.dimmer, steps: steps)
      guard up.brightness >= before.brightness, down.brightness <= before.brightness else {
        Issue.record("from \(before.brightness) at \(steps) steps: brighter \(up.brightness), dimmer \(down.brightness)")
        return
      }
    }
  }

  @Test func `steps reach the ends`() {
    var rng = SplitMix64(state: SplitMix64.seed &+ 3)
    for _ in 0..<Self.cases {
      let start = rng.shade()
      for steps in Shade.stepChoices {
        var up = start, down = start
        for _ in 0..<steps {
          up.step(.brighter, steps: steps)
          down.step(.dimmer, steps: steps)
        }
        guard up.brightness == 1, down.brightness == 0.1 else {
          Issue.record("from \(start.brightness) after \(steps) presses: \(up.brightness) and \(down.brightness)")
          return
        }
      }
    }
  }

  @Test func `keys turn the shade on`() {
    var rng = SplitMix64(state: SplitMix64.seed &+ 4)
    for _ in 0..<Self.cases {
      let before = rng.shade()
      let steps = rng.steps()
      var up = before, down = before, flipped = before
      up.step(.brighter, steps: steps)
      down.step(.dimmer, steps: steps)
      flipped.step(.toggle, steps: steps)
      guard up.isEnabled, down.isEnabled, flipped.isEnabled != before.isEnabled,
        flipped.brightness == before.brightness
      else {
        Issue.record("keys from \(before)")
        return
      }
    }
  }
}
