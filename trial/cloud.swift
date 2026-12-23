// Tests one cloud drive with made-up files: rename without replacing, the Trash, and git status with online only files.
// Usage: cloud <root folder of the drive>. It removes everything it made, also from the Trash.
import Foundation

let fm = FileManager.default
let root = URL(fileURLWithPath: CommandLine.arguments[1])
let dir = root.appendingPathComponent("werf-trial-\(ProcessInfo.processInfo.processIdentifier)")
guard fm.fileExists(atPath: root.path), !fm.fileExists(atPath: dir.path) else { print("no such drive"); exit(1) }

func dataless(_ u: URL) -> Bool { var s = stat(); return lstat(u.path, &s) == 0 && s.st_flags & 0x40000000 != 0 }
func uploaded(_ u: URL) -> Bool {
    var v = u
    v.removeAllCachedResourceValues()
    return (try? v.resourceValues(forKeys: [.ubiquitousItemIsUploadedKey]))?.ubiquitousItemIsUploaded == true
}
func git(_ a: [String]) -> String {
    let p = Process(), o = Pipe()
    p.executableURL = URL(fileURLWithPath: "/usr/bin/git")
    p.arguments = ["-C", dir.appendingPathComponent("repo").path, "-c", "user.name=t", "-c", "user.email=t@example.com", "-c", "commit.gpgsign=false", "-c", "core.hooksPath=/dev/null"] + a
    p.standardOutput = o
    p.standardError = o
    try? p.run()
    let d = o.fileHandleForReading.readDataToEndOfFile()
    p.waitUntilExit()
    return String(decoding: d, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
}

try fm.createDirectory(at: dir.appendingPathComponent("repo"), withIntermediateDirectories: true)
let a = dir.appendingPathComponent("a.txt"), b = dir.appendingPathComponent("b.txt"), c = dir.appendingPathComponent("c.txt")
for u in [a, b] { try Data("made up \(u.lastPathComponent)".utf8).write(to: u) }
let taken = renamex_np(a.path, b.path, UInt32(RENAME_EXCL)) == 0 ? "REPLACED" : "refused, errno \(errno)"
let free = renamex_np(a.path, c.path, UInt32(RENAME_EXCL)) == 0 ? "works" : "errno \(errno)"
print("rename to a taken name: \(taken); to a free name: \(free)")

var t: NSURL?
do {
    try fm.trashItem(at: b, resultingItemURL: &t)
    let place = (t as URL?)?.path ?? "unknown"
    print("trash: works, in", place.contains("/.Trash/") ? (place.hasPrefix(NSHomeDirectory() + "/.Trash") ? "the user's Trash" : "a Trash of the drive") : "another place")
    if let u = t as URL? { try fm.moveItem(at: u, to: b); print("back from the trash:", fm.fileExists(atPath: b.path)) }
} catch { print("trash:", (error as NSError).code) }

let files = (1...3).map { dir.appendingPathComponent("repo/f\($0).txt") }
for u in files { try Data(String(repeating: "made up \(u.lastPathComponent)\n", count: 200).utf8).write(to: u) }
_ = git(["init", "-q"])
_ = git(["add", "."])
_ = git(["commit", "-qm", "made up"])
let start = Date()
while !files.allSatisfy(uploaded), Date().timeIntervalSince(start) < 25 { usleep(500_000) }
print("uploaded:", files.filter(uploaded).count, "of 3 after", Int(Date().timeIntervalSince(start)), "s")
for u in files { do { try fm.evictUbiquitousItem(at: u) } catch { print("remove download:", (error as NSError).code) } }
sleep(1)
print("online only before git status:", files.filter(dataless).count)
let t0 = Date()
let s = git(["status", "--porcelain"])
print("git status:", s.isEmpty ? "clean" : s, String(format: "%.1f s", Date().timeIntervalSince(t0)))
print("online only after git status:", files.filter(dataless).count)
try? fm.removeItem(at: dir)
print("removed:", !fm.fileExists(atPath: dir.path))
