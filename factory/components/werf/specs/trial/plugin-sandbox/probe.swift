// Trial probe in Swift: the same checks, prints only ok or denied.
import Foundation
var a: [String: String] = [:]
for x in CommandLine.arguments.dropFirst() { let p = x.split(separator: "=", maxSplits: 1); a[String(p[0])] = String(p[1]) }
let home = NSHomeDirectory()
func t(_ name: String, _ f: () throws -> Void) {
    let r: String
    do { try f(); r = "ok" } catch { r = "denied" }
    print("{\"lang\":\"swift\",\"test\":\"\(name)\",\"result\":\"\(r)\"}"); fflush(stdout)
}
func read(_ p: String) throws { let h = try FileHandle(forReadingFrom: URL(fileURLWithPath: p)); _ = try h.read(upToCount: 1) }
func write(_ p: String) throws { try Data("x".utf8).write(to: URL(fileURLWithPath: p)) }
t("read sent item") { try read(a["item"]!) }
t("read other file in the same tree") { try read(a["other"]!) }
t("list home") { _ = try FileManager.default.contentsOfDirectory(atPath: home) }
t("read ~/.ssh/known_hosts") { try read(home + "/.ssh/known_hosts") }
t("write fresh folder") { try write(a["fresh"]! + "/out-swift.txt") }
t("write elsewhere") { try write(a["elsewhere"]! + ".swift") }
t("network 1.1.1.1:443") {
    let fd = socket(AF_INET, SOCK_STREAM, 0); defer { close(fd) }
    var sa = sockaddr_in(); sa.sin_family = sa_family_t(AF_INET); sa.sin_port = UInt16(443).bigEndian
    inet_pton(AF_INET, "1.1.1.1", &sa.sin_addr)
    let r = withUnsafePointer(to: &sa) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { connect(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) } }
    if r != 0 { throw NSError(domain: "net", code: Int(errno)) }
}
t("start /bin/ls") {
    let p = Process(); p.executableURL = URL(fileURLWithPath: "/bin/ls"); p.arguments = ["/"]
    p.standardOutput = FileHandle.nullDevice; try p.run(); p.waitUntilExit()
    if p.terminationStatus != 0 { throw NSError(domain: "exec", code: 1) }
}
