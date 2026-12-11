import Foundation
import Testing
import ShadeCore

let repo = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

func keysInSources() throws -> Set<String> {
  let pattern = try Regex(#"localized\("((?:[^"\\]|\\.)*)"\)"#)
  var keys = Set(standardMenuShortcuts.values)
  let sources = FileManager.default.enumerator(at: repo.appending(path: "Sources"), includingPropertiesForKeys: nil)!
  for case let file as URL in sources where file.pathExtension == "swift" {
    let text = try String(contentsOf: file, encoding: .utf8)
    for match in text.matches(of: pattern) { keys.insert(String(match.output[1].substring!)) }
  }
  return keys
}

func formatSpecifiers(_ s: String) -> [String] { s.matches(of: /%[@d]/).map { String($0.output) } }

@Test(arguments: ["id", "de", "es", "fr", "ja", "zh-Hans"])
func `every language translates every string the app shows`(language: String) throws {
  let file = repo.appending(path: "assets/Localizations/\(language).lproj/Localizable.strings")
  let table = try #require(
    try PropertyListSerialization.propertyList(from: Data(contentsOf: file), format: nil) as? [String: String])
  let expected = try keysInSources()
  #expect(expected.count > 40)
  #expect(expected.subtracting(table.keys).sorted() == [], "missing in \(language)")
  #expect(Set(table.keys).subtracting(expected).sorted() == [], "unused in \(language)")
  for (key, value) in table {
    #expect(formatSpecifiers(key) == formatSpecifiers(value), "\(language): \(key) -> \(value)")
    #expect(!value.isEmpty)
  }
}
