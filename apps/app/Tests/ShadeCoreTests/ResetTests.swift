import Foundation
import Testing
import ShadeCore

@Test func `a reset leaves only the defaults, the menu bar spot and the login record`() throws {
  let domain = "me.arianpradana.dimmer.reset-test-\(UUID().uuidString)"
  let defaults = try #require(UserDefaults(suiteName: domain))
  defer { defaults.removePersistentDomain(forName: domain) }
  defaults.setPersistentDomain([
    "brightness": 0.4, "enabled": false, "tint": "amber", "steps": 20, "showAlways": true,
    "hotkey.toggle": Data(), "NSWindow Frame Dimmer Settings": "10 10 420 270",
    "NSStatusItem Visible dimmer": false,
    "NSStatusItem Preferred Position dimmer": 330.0, "loginItemConfigured": true,
  ], forName: domain)

  ResetToDefaults.run(defaults, domain: domain)

  let left = try #require(defaults.persistentDomain(forName: domain))
  #expect(left.keys.sorted() == ["NSStatusItem Preferred Position dimmer", "loginItemConfigured"])
  #expect(defaults.double(forKey: "NSStatusItem Preferred Position dimmer") == 330)
  #expect(defaults.object(forKey: "brightness") == nil)
  #expect(defaults.object(forKey: "hotkey.toggle") == nil)
}
