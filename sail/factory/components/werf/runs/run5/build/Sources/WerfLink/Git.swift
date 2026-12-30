import Darwin
import Foundation

/// `WerfLink git <program> <arguments...>`: becomes that program, which can then read no file that is
/// only in the cloud. So asking git never downloads (US-39/AC8).
enum Git {
    static func start(_ words: [String]) -> Never {
        guard let program = words.first else { exit(2) }
        // Without this git must not start: a look into a folder would bring its files in.
        guard setiopolicy_np(IOPOL_TYPE_VFS_MATERIALIZE_DATALESS_FILES, IOPOL_SCOPE_PROCESS, IOPOL_MATERIALIZE_DATALESS_FILES_OFF) == 0
        else { exit(126) }
        signal(SIGPIPE, SIG_DFL)
        var list: [UnsafeMutablePointer<CChar>?] = words.map { strdup($0) } + [nil]
        execv(program, &list)
        exit(127)
    }
}
