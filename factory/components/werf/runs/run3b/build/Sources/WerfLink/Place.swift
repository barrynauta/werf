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

    static func connect() -> LinkConnection? { socket.flatMap(LinkConnection.connect(to:)) }
}
