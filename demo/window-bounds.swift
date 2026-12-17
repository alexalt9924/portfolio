// Prints "x,y,w,h" (points, top-left origin) of the largest on-screen window owned by a process id.
// With --front, only if that process owns the frontmost normal window (so nothing covers it); exits 1 otherwise.
// Usage: window-bounds <pid> [--front]
import CoreGraphics
import Foundation

guard CommandLine.arguments.count > 1, let pid = Int32(CommandLine.arguments[1]) else {
    FileHandle.standardError.write("usage: window-bounds <pid>\n".data(using: .utf8)!); exit(2)
}
let front = CommandLine.arguments.contains("--front")
let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
// The list is ordered front to back.
if front, let top = windows.first(where: { ($0[kCGWindowLayer as String] as? Int) == 0 }),
   (top[kCGWindowOwnerPID as String] as? Int32) != pid { exit(1) }
let best = windows
    .filter { ($0[kCGWindowOwnerPID as String] as? Int32) == pid && ($0[kCGWindowLayer as String] as? Int) == 0 }
    .compactMap { info -> CGRect? in
        guard let dict = info[kCGWindowBounds as String] else { return nil }
        return CGRect(dictionaryRepresentation: dict as! CFDictionary)
    }
    .max { $0.width * $0.height < $1.width * $1.height }
guard let r = best else { exit(1) }
print("\(Int(r.minX)),\(Int(r.minY)),\(Int(r.width)),\(Int(r.height))")
