import Darwin
import Foundation

/// `WerfLink shell [--access] <program> <arguments...>`: becomes that program in the terminal it was
/// started in. Without `--access` the program answers for itself to macOS, so it does not get the Full
/// Disk Access of Werf (A3).
enum Shell {
    static func start(_ given: [String]) -> Never {
        var words = given
        let hasAccess = words.first == "--access"
        if hasAccess { words.removeFirst() }
        guard let program = words.first else { exit(2) }
        // This process leads its own session, so its keyboard signals come from this terminal.
        _ = ioctl(0, TIOCSCTTY, 0)
        var attributes: posix_spawnattr_t?
        posix_spawnattr_init(&attributes)
        var signals = sigset_t()
        sigemptyset(&signals)
        sigaddset(&signals, SIGPIPE)
        posix_spawnattr_setsigdefault(&attributes, &signals)
        posix_spawnattr_setflags(&attributes, Int16(POSIX_SPAWN_SETEXEC | POSIX_SPAWN_SETSIGDEF))
        // Without this the program must not start: it would have more access than the setting says.
        if !hasAccess, !disclaim(&attributes) { fail("macOS does not let Werf start a program without its own access") }
        var list: [UnsafeMutablePointer<CChar>?] = words.map { strdup($0) } + [nil]
        let error = posix_spawnp(nil, program, nil, &attributes, &list, environ)
        fail("\(program): \(String(cString: strerror(error)))")
    }

    private static func disclaim(_ attributes: inout posix_spawnattr_t?) -> Bool {
        typealias Disclaim = @convention(c) (UnsafeMutablePointer<posix_spawnattr_t?>, Int32) -> Int32
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "responsibility_spawnattrs_setdisclaim") else { return false }
        return unsafeBitCast(symbol, to: Disclaim.self)(&attributes, 1) == 0
    }

    private static func fail(_ text: String) -> Never {
        FileHandle.standardError.write(Data((text + "\r\n").utf8))
        exit(127)
    }
}
