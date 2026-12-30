import Foundation
import WerfCore
import WerfSystem

/// Where Werf listens.
enum Place {
    static var socket: String? {
        #if WERF_TEST
            // Without a test folder it acts as if Werf is not running, so it never finds the real one.
            return ProcessInfo.processInfo.environment["WERF_TEST_FOLDER"].map { "\($0)/state/\(Link.socketName)" }
        #else
            return FileManager.default.homeDirectoryForCurrentUser
                .appending(path: "Library/Application Support/Werf/\(Link.socketName)").path
        #endif
    }

    #if WERF_TEST
        static let werf = "be.nauta.werf.test"
    #else
        static let werf = "be.nauta.werf"
    #endif

    /// Werf, or nothing. Another program may listen at the socket while Werf is closed: it gets nothing, not even
    /// the first message, and WerfLink acts as when Werf is not running (C2).
    static func connect() -> LinkConnection? {
        guard let connection = socket.flatMap(LinkConnection.connect(to:)) else { return nil }
        guard let peer = connection.peer, peer.user == getuid(), Signatures.isWerf(peer.token, pid: peer.pid, identifier: werf)
        else { return nil }
        return connection
    }

    /// The folder of the earlier versions, next to the socket. A copy goes only into a new folder right in it.
    static func isVersionFolder(_ target: ItemPath) -> Bool { socket.map { Link.isVersionTarget(target, socket: $0) } ?? false }
}
