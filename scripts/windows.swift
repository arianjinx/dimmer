// Prints the on-screen windows of a process, one per line: layer, alpha, x, y, width, height.
// Then one line per active display: "screen x y width height builtin". Usage: windows <pid>
import CoreGraphics
import Foundation

let pid = Int32(CommandLine.arguments[1])!
let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
for window in list where (window[kCGWindowOwnerPID as String] as? Int32) == pid {
  let layer = window[kCGWindowLayer as String] as? Int ?? 0
  let alpha = window[kCGWindowAlpha as String] as? Double ?? 0
  let bounds = CGRect(dictionaryRepresentation: window[kCGWindowBounds as String] as! CFDictionary) ?? .zero
  print(String(format: "%d %.3f %.0f %.0f %.0f %.0f", layer, alpha, bounds.minX, bounds.minY, bounds.width, bounds.height))
}
var count: UInt32 = 0
CGGetActiveDisplayList(0, nil, &count)
var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
CGGetActiveDisplayList(count, &ids, &count)
for id in ids {
  let b = CGDisplayBounds(id)
  print(String(format: "screen %.0f %.0f %.0f %.0f %d", b.minX, b.minY, b.width, b.height, CGDisplayIsBuiltin(id)))
}
