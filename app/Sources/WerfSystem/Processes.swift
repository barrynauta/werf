import Darwin
import Foundation
import Security
import WerfCore

/// A running program, as macOS tells it.
public struct ProcessFacts: Sendable {
    public var key: ProcessKey
    public var parent: Int32
    public var user: uid_t
    /// The process group in front of its terminal, and its own.
    public var front: Int32
    public var group: Int32
    public var pid: Int32 { key.pid }
}

public enum Processes {
    public static func facts(_ pid: Int32) -> ProcessFacts? {
        guard pid > 0 else { return nil }
        var info = kinfo_proc()
        var size = MemoryLayout<kinfo_proc>.stride
        var name = [CTL_KERN, KERN_PROC, KERN_PROC_PID, pid]
        guard sysctl(&name, 4, &info, &size, nil, 0) == 0, size > 0, info.kp_proc.p_pid == pid,
            Int32(info.kp_proc.p_stat) != SZOMB
        else { return nil }
        let start = info.kp_proc.p_starttime
        return ProcessFacts(
            key: ProcessKey(pid: pid, start: Int64(start.tv_sec) * 1_000_000 + Int64(start.tv_usec)),
            parent: info.kp_eproc.e_ppid, user: info.kp_eproc.e_ucred.cr_uid, front: info.kp_eproc.e_tpgid,
            group: info.kp_eproc.e_pgid)
    }

    public static func isAlive(_ key: ProcessKey) -> Bool { facts(key.pid)?.key == key }

    /// The program file of a process.
    public static func path(_ pid: Int32) -> String? {
        var buffer = [CChar](repeating: 0, count: Int(MAXPATHLEN) * 4)
        guard proc_pidpath(pid, &buffer, UInt32(buffer.count)) > 0 else { return nil }
        return String(decoding: buffer.prefix { $0 != 0 }.map(UInt8.init(bitPattern:)), as: UTF8.self)
    }

    /// One value from the surroundings that a process of this user started with. Nothing else of them is kept.
    public static func value(_ wanted: String, of pid: Int32) -> String? {
        let start = Array((wanted + "=").utf8)
        return raw(pid)?.parts.last { $0.starts(with: start) }.map { String(decoding: $0.dropFirst(start.count), as: UTF8.self) }
    }

    /// The arguments of a process of this user, with the program first.
    public static func arguments(_ pid: Int32) -> [String] {
        guard let (count, all) = raw(pid) else { return [] }
        // First comes the path of the program, then its arguments.
        return all.dropFirst().prefix(count).map { String(decoding: $0, as: UTF8.self) }
    }

    /// The path of the program, its arguments and its surroundings, and how many arguments there are.
    private static func raw(_ pid: Int32) -> (count: Int, parts: [ArraySlice<UInt8>])? {
        var name = [CTL_KERN, KERN_PROCARGS2, pid]
        var size = 0
        guard sysctl(&name, 3, nil, &size, nil, 0) == 0, size > 4 else { return nil }
        var buffer = [UInt8](repeating: 0, count: size)
        guard sysctl(&name, 3, &buffer, &size, nil, 0) == 0, size > 4 else { return nil }
        let count = buffer.withUnsafeBytes { Int($0.loadUnaligned(as: Int32.self)) }
        return (max(count, 0), buffer[4..<size].split(separator: 0, omittingEmptySubsequences: true))
    }

    /// The folder that a process is in now.
    public static func folder(_ pid: Int32) -> ItemPath? {
        var info = proc_vnodepathinfo()
        let size = Int32(MemoryLayout<proc_vnodepathinfo>.size)
        guard proc_pidinfo(pid, PROC_PIDVNODEPATHINFO, 0, &info, size) == size else { return nil }
        let text = withUnsafeBytes(of: &info.pvi_cdir.vip_path) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
        return ItemPath(absolute: text)
    }

    /// The name that a person knows a program by: that of the script, when an interpreter runs one.
    public static func name(_ pid: Int32) -> String? {
        guard let path = path(pid) else { return nil }
        let program = (path as NSString).lastPathComponent
        return script(pid, program).map { ($0 as NSString).lastPathComponent } ?? program
    }

    private static let interpreters = ["python", "bash", "sh", "zsh", "node", "ruby", "perl", "env", "dash", "ksh"]

    /// The script that an interpreter runs.
    static func script(_ pid: Int32, _ program: String) -> String? {
        let plain = program.lowercased()
        guard interpreters.contains(where: { plain == $0 || $0 != "sh" && plain.hasPrefix($0) }) else { return nil }
        guard let first = arguments(pid).dropFirst().first(where: { !$0.hasPrefix("-") }) else { return nil }
        return first.contains("/") || first.contains(".") ? first : nil
    }

    /// The whole path of a program, and of the script when an interpreter runs one: what the program cannot
    /// choose as freely as a name (C4).
    public static func whole(_ pid: Int32) -> String? {
        guard let path = path(pid) else { return nil }
        guard let script = script(pid, (path as NSString).lastPathComponent) else { return path }
        let full = script.hasPrefix("/") ? script : (folder(pid).map { $0.absolute + "/" + script } ?? script)
        return path + " " + full
    }

    /// The processes above one, the nearest first.
    public static func above(_ pid: Int32) -> [ProcessFacts] {
        var found: [ProcessFacts] = []
        var next = facts(pid)?.parent ?? 0
        while next > 1, found.count < 64, let facts = facts(next) {
            found.append(facts)
            next = facts.parent
        }
        return found
    }

    /// The nearest app around a process, else the program above it (5.7).
    public static func appName(_ pid: Int32) -> String? {
        if let app = app(pid) { return ((app as NSString).lastPathComponent as NSString).deletingPathExtension }
        return above(pid).first.flatMap { name($0.pid) }
    }

    /// Where the nearest app around a process is.
    public static func app(_ pid: Int32) -> String? {
        for facts in above(pid) {
            guard let path = path(facts.pid), let end = path.range(of: ".app/Contents/") else { continue }
            return String(path[..<end.lowerBound]) + ".app"
        }
        return nil
    }
}

/// Whose program it is, by its signature (6.4).
public enum Signatures {
    private static func code(_ token: Data) -> SecCode? {
        var code: SecCode?
        let attributes = [kSecGuestAttributeAudit: token] as CFDictionary
        return SecCodeCopyGuestWithAttributes(nil, attributes, [], &code) == errSecSuccess ? code : nil
    }

    private static func code(_ pid: Int32) -> SecCode? {
        var code: SecCode?
        let attributes = [kSecGuestAttributePid: pid] as CFDictionary
        return SecCodeCopyGuestWithAttributes(nil, attributes, [], &code) == errSecSuccess ? code : nil
    }

    private static func holds(_ code: SecCode?, _ text: String) -> Bool {
        var requirement: SecRequirement?
        guard let code, SecRequirementCreateWithString(text as CFString, [], &requirement) == errSecSuccess, let requirement
        else { return false }
        return SecCodeCheckValidity(code, [], requirement) == errSecSuccess
    }

    /// The certificate that this program itself is signed with, as a requirement for others.
    private static let ownCertificate: String? = {
        var own: SecCode?
        var still: SecStaticCode?
        var facts: CFDictionary?
        guard SecCodeCopySelf([], &own) == errSecSuccess, let own, SecCodeCopyStaticCode(own, [], &still) == errSecSuccess, let still,
            SecCodeCopySigningInformation(still, SecCSFlags(rawValue: kSecCSSigningInformation), &facts) == errSecSuccess,
            let chain = (facts as? [CFString: Any])?[kSecCodeInfoCertificates] as? [SecCertificate], let leaf = chain.first
        else { return nil }
        let data = SecCertificateCopyData(leaf) as Data
        return "certificate leaf = H\"\(SHA1.hex(data))\""
    }()

    public static let helper = "be.nauta.werf.link"

    /// Whether the program at the other end of a socket is Werf's own helper.
    public static func isHelper(_ token: Data) -> Bool {
        guard let ownCertificate else { return false }
        return holds(code(token), "identifier \"\(helper)\" and \(ownCertificate)")
    }

    /// Whether the program at the other end of a socket is Werf itself, signed like this program (C2). A build
    /// without a signature only knows the app around it: then the program must be in that app. A program
    /// without a signature and outside an app is one of the unit tests, which play Werf themselves.
    public static func isWerf(_ token: Data, pid: Int32, identifier: String) -> Bool {
        if let ownCertificate { return holds(code(token), "identifier \"\(identifier)\" and \(ownCertificate)") }
        guard let own = Bundle.main.executableURL?.resolvingSymlinksInPath().path else { return false }
        guard let end = own.range(of: ".app/Contents/") else { return true }
        guard let other = Processes.path(pid) else { return false }
        return other.hasPrefix(String(own[..<end.lowerBound]) + ".app/Contents/MacOS/")
    }

    /// Whether this process is Claude Code as Anthropic signed it (T4).
    public static func isClaudeCode(_ pid: Int32) -> Bool {
        holds(
            code(pid),
            "identifier \"com.anthropic.claude-code\" and anchor apple generic and certificate leaf[subject.OU] = \"Q6L2SF6YDW\"")
    }

    /// Whether this program itself has a certificate. A build that is not signed has none.
    public static var isSigned: Bool { ownCertificate != nil }
}

import CommonCrypto

/// The form in which macOS names a certificate in a requirement. It protects nothing by itself.
private enum SHA1 {
    static func hex(_ data: Data) -> String {
        var sum = [UInt8](repeating: 0, count: Int(CC_SHA1_DIGEST_LENGTH))
        data.withUnsafeBytes { _ = CC_SHA1($0.baseAddress, CC_LONG(data.count), &sum) }
        return sum.map { String(format: "%02x", $0) }.joined()
    }
}
