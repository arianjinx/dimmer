import Testing
import ShadeCore

enum DutyEvent {
  case screens([Bool])
  case recording(Bool)
}

extension SplitMix64 {
  mutating func dutyEvent() -> DutyEvent {
    if Int.random(in: 0..<4, using: &self) == 0 { return .recording(Bool.random(using: &self)) }
    let count = Int.random(in: 0...3, using: &self)
    return .screens((0..<count).map { _ in Int.random(in: 0..<3, using: &self) == 0 })
  }
}

@Suite struct DutyProperties {
  static let walks = 5_000

  func walk(_ seed: UInt64, _ check: (Duty, _ lastNonEmpty: [Bool]?, _ before: Duty, DutyEvent) -> Bool) {
    var rng = SplitMix64(state: seed)
    for _ in 0..<Self.walks {
      var duty = Duty(showAlways: Int.random(in: 0..<5, using: &rng) == 0)
      var lastNonEmpty: [Bool]?
      for _ in 0..<30 {
        let event = rng.dutyEvent()
        let before = duty
        switch event {
        case .screens(let builtIn):
          duty.screensChanged(builtIn: builtIn)
          if !builtIn.isEmpty { lastNonEmpty = builtIn }
        case .recording(let on): duty.recording = on
        }
        guard check(duty, lastNonEmpty, before, event) else {
          Issue.record("after \(event) from \(before): \(duty)")
          return
        }
      }
    }
  }

  @Test func `on duty only while docked`() {
    walk(SplitMix64.seed &+ 10) { duty, last, _, _ in
      let lidClosed = last.map { !$0.contains(true) } ?? false
      let shade = Shade(brightness: 0.4)
      return duty.onDuty == (duty.showAlways || lidClosed)
        && duty.overlayAlpha(shade) == (duty.onDuty ? shade.dimAlpha : 0)
    }
  }

  @Test func `recording silences shortcuts`() {
    walk(SplitMix64.seed &+ 11) { duty, _, _, _ in
      duty.hotkeysLive == (duty.onDuty && !duty.recording)
    }
  }

  @Test func `lid state survives an empty screen list`() {
    walk(SplitMix64.seed &+ 12) { duty, _, before, event in
      guard case .screens(let builtIn) = event, builtIn.isEmpty else { return true }
      return duty.onDuty == before.onDuty && duty.hotkeysLive == before.hotkeysLive
    }
  }
}
