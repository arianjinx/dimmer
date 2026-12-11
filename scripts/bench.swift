// Launches a dimmer fresh and measures it: launch to overlay on screen, memory, idle CPU, and
// overlay windows left on screen when nothing is dimmed. Runs alternate between the apps so that
// background load on the Mac hits each one alike. Usage: bench <runs> <idle seconds> <executable>...
import CoreGraphics
import Darwin
import Foundation

let overlayLayer = 1001
let runs = Int(CommandLine.arguments[1])!
let idle = Double(CommandLine.arguments[2])!
let apps = Array(CommandLine.arguments.dropFirst(3))
// Keeps a bench run from adding the app to Login Items, and dimming with the lid open too.
let quiet = ["-loginItemConfigured", "YES", "-showAlways", "YES"]

func now() -> Double { Double(clock_gettime_nsec_np(CLOCK_UPTIME_RAW)) / 1e6 }

func overlays(_ pid: pid_t) -> Int {
  let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
  return list.filter { ($0[kCGWindowOwnerPID as String] as? pid_t) == pid && ($0[kCGWindowLayer as String] as? Int) == overlayLayer }.count
}

func usage(_ pid: pid_t) -> rusage_info_v4 {
  var info = rusage_info_v4()
  withUnsafeMutablePointer(to: &info) {
    $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { _ = proc_pid_rusage(pid, RUSAGE_INFO_V4, $0) }
  }
  return info
}

func cpuMs(_ u: rusage_info_v4) -> Double {
  var tb = mach_timebase_info()
  mach_timebase_info(&tb)
  return Double(u.ri_user_time + u.ri_system_time) * Double(tb.numer) / Double(tb.denom) / 1e6
}

func launch(_ exe: String, _ args: [String]) -> Process {
  let p = Process()
  p.executableURL = URL(fileURLWithPath: exe)
  p.arguments = args + quiet
  p.standardError = FileHandle.nullDevice
  try! p.run()
  return p
}

func stop(_ p: Process) { p.terminate(); p.waitUntilExit() }

struct Samples { var launchMs: [Double] = [], footprint: [Double] = [], resident: [Double] = [], idleCpu: [Double] = [] }
var samples = Array(repeating: Samples(), count: apps.count)

for _ in 0..<runs {
  for (i, exe) in apps.enumerated() {
    let t0 = now()
    let p = launch(exe, ["-brightness", "0.5", "-enabled", "YES"])
    while overlays(p.processIdentifier) == 0 && now() - t0 < 5000 { usleep(1000) }
    samples[i].launchMs.append(now() - t0)
    sleep(3)
    let a = usage(p.processIdentifier)
    usleep(useconds_t(idle * 1e6))
    let b = usage(p.processIdentifier)
    samples[i].footprint.append(Double(b.ri_phys_footprint) / 1_048_576)
    samples[i].resident.append(Double(b.ri_resident_size) / 1_048_576)
    samples[i].idleCpu.append(cpuMs(b) - cpuMs(a))
    stop(p)
    usleep(300_000)
  }
}

func median(_ xs: [Double]) -> Double { let s = xs.sorted(); return s[s.count / 2] }
func all(_ xs: [Double]) -> String { xs.map { String(format: "%.0f", $0) }.joined(separator: " ") }

for (i, exe) in apps.enumerated() {
  let undimmed = launch(exe, ["-brightness", "1", "-enabled", "YES"])
  sleep(2)
  let leftOn = overlays(undimmed.processIdentifier)
  stop(undimmed)
  let s = samples[i]
  let size = ((try? FileManager.default.attributesOfItem(atPath: exe)[.size]) as? Int ?? 0) / 1024
  print(URL(fileURLWithPath: exe).lastPathComponent)
  print(String(format: "  launch_to_overlay_ms=%.1f footprint_mb=%.1f resident_mb=%.1f idle_cpu_ms_per_%.0fs=%.1f overlays_on_at_full_brightness=%d binary_kb=%d runs=%d",
    median(s.launchMs), median(s.footprint), median(s.resident), idle, median(s.idleCpu), leftOn, size, runs))
  print("  all runs: launch_ms [\(all(s.launchMs))] idle_cpu_ms [\(all(s.idleCpu))]")
}
