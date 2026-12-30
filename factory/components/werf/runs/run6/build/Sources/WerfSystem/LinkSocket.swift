import Darwin
import Foundation
import Synchronization
import WerfCore

/// One end of the local socket: whole lines in, whole lines out.
public final class LinkConnection: @unchecked Sendable {
    // Reads happen on one thread at a time; writes are behind the lock.
    private let file: Int32
    private var rest = Data()
    private let isOpen = Mutex(true)

    init(_ file: Int32) {
        self.file = file
        var on: Int32 = 1
        setsockopt(file, SOL_SOCKET, SO_NOSIGPIPE, &on, socklen_t(MemoryLayout<Int32>.size))
    }

    deinit { close() }

    public func close() {
        isOpen.withLock { isOpen in
            if isOpen { Darwin.close(file) }
            isOpen = false
        }
    }

    /// Ends the waiting of a reader on another thread, without giving the number of the file away.
    public func hangUp() { isOpen.withLock { if $0 { shutdown(file, SHUT_RDWR) } } }

    /// The other end does not listen any more.
    public var isHungUp: Bool {
        var wait = pollfd(fd: file, events: Int16(POLLIN), revents: 0)
        guard poll(&wait, 1, 0) > 0 else { return false }
        var byte: UInt8 = 0
        return recv(file, &byte, 1, MSG_PEEK | MSG_DONTWAIT) == 0 || wait.revents & Int16(POLLHUP) != 0
    }

    static func address(_ path: String) -> (sockaddr_un, socklen_t)? {
        var address = sockaddr_un()
        address.sun_family = sa_family_t(AF_UNIX)
        let bytes = Array(path.utf8)
        guard bytes.count < MemoryLayout.size(ofValue: address.sun_path) else { return nil }
        withUnsafeMutableBytes(of: &address.sun_path) { $0.copyBytes(from: bytes) }
        address.sun_len = UInt8(MemoryLayout<sockaddr_un>.size)
        return (address, socklen_t(MemoryLayout<sockaddr_un>.size))
    }

    /// Calls Werf. Nothing when it is not running.
    public static func connect(to path: String) -> LinkConnection? {
        guard case (var address, let size)? = address(path) else { return nil }
        let file = socket(AF_UNIX, SOCK_STREAM, 0)
        guard file >= 0 else { return nil }
        _ = fcntl(file, F_SETFD, FD_CLOEXEC)
        let isThere = withUnsafePointer(to: &address) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) { Darwin.connect(file, $0, size) == 0 }
        }
        guard isThere else {
            Darwin.close(file)
            return nil
        }
        return LinkConnection(file)
    }

    /// The program at the other end, in a form that a later process with its number does not have.
    public var peer: (pid: Int32, user: uid_t, token: Data)? {
        var pid: pid_t = 0
        var size = socklen_t(MemoryLayout<pid_t>.size)
        guard getsockopt(file, SOL_LOCAL, LOCAL_PEERPID, &pid, &size) == 0 else { return nil }
        var token = audit_token_t()
        size = socklen_t(MemoryLayout<audit_token_t>.size)
        guard getsockopt(file, SOL_LOCAL, LOCAL_PEERTOKEN, &token, &size) == 0 else { return nil }
        var user: uid_t = 0
        var group: gid_t = 0
        guard getpeereid(file, &user, &group) == 0 else { return nil }
        return (pid, user, withUnsafeBytes(of: &token) { Data($0) })
    }

    /// The next line; nothing at the end, after an error, or when it is too long. `patience` in milliseconds.
    public func readLine(patience: Int32 = -1) -> Data? {
        let end = patience < 0 ? nil : ContinuousClock.now + .milliseconds(Int(patience))
        var searched = 0
        while true {
            if let line = rest[(rest.startIndex + searched)...].firstIndex(of: UInt8(ascii: "\n")) {
                defer { rest = Data(rest[(line + 1)...]) }
                return Data(rest[..<line])
            }
            searched = rest.count
            guard rest.count <= Link.longest else { return nil }
            var left: Int32 = -1
            if let end {
                left = Int32(max((end - .now) / .milliseconds(1), 0))
                if left == 0 { return nil }
            }
            var wait = pollfd(fd: file, events: Int16(POLLIN), revents: 0)
            let ready = poll(&wait, 1, left)
            if ready < 0, errno == EINTR { continue }
            guard ready > 0 else { return nil }
            var buffer = [UInt8](repeating: 0, count: 65_536)
            let count = Darwin.read(file, &buffer, buffer.count)
            if count < 0, errno == EINTR { continue }
            guard count > 0 else { return nil }
            rest.append(contentsOf: buffer[..<count])
        }
    }

    @discardableResult
    public func send(_ value: some Encodable) -> Bool {
        guard var line = try? WerfJSON.encode(value) else { return false }
        line.append(UInt8(ascii: "\n"))
        return line.withUnsafeBytes { bytes in
            var done = 0
            while done < bytes.count {
                let count = Darwin.write(file, bytes.baseAddress! + done, bytes.count - done)
                if count < 0, errno == EINTR { continue }
                guard count > 0 else { return false }
                done += count
            }
            return true
        }
    }

    public func read<T: Decodable>(_ type: T.Type, patience: Int32 = -1) -> T? {
        readLine(patience: patience).flatMap { try? WerfJSON.decode(type, from: $0) }
    }
}

/// The socket of Werf, in its state folder.
public final class LinkServer: Sendable {
    private let file: Int32
    private let path: String
    private let isClosed = Mutex(false)
    /// The calls at one moment; more than this is no normal use.
    private static let most = 64

    /// `serve` gets each caller on a thread of its own.
    public init(at path: String, serve: @escaping @Sendable (LinkConnection) -> Void) throws {
        self.path = path
        guard case (var address, let size)? = LinkConnection.address(path) else { throw WerfError(.nameInvalid) }
        file = socket(AF_UNIX, SOCK_STREAM, 0)
        guard file >= 0 else { throw WerfError(.noAccess) }
        _ = fcntl(file, F_SETFD, FD_CLOEXEC)
        // Only one Werf uses the state folder, so an old socket is left over from a crash.
        unlink(path)
        let isBound = withUnsafePointer(to: &address) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(file, $0, size) == 0 }
        }
        // Nobody can call before `listen`, so the rights are right in time. A umask would also count for
        // files that another thread makes at this moment.
        guard isBound, chmod(path, 0o600) == 0, listen(file, 64) == 0 else {
            Darwin.close(file)
            throw WerfError(.noAccess)
        }
        let file = file
        let open = Mutex(0)
        let count = Box(open)
        Thread.detachNewThread {
            while true {
                let caller = accept(file, nil, nil)
                if caller < 0 {
                    if errno == EINTR || errno == ECONNABORTED { continue }
                    return
                }
                _ = fcntl(caller, F_SETFD, FD_CLOEXEC)
                let connection = LinkConnection(caller)
                let isFree = count.value.withLock { open in
                    if open >= Self.most { return false }
                    open += 1
                    return true
                }
                guard isFree else {
                    connection.close()
                    continue
                }
                Thread.detachNewThread {
                    serve(connection)
                    connection.close()
                    count.value.withLock { $0 -= 1 }
                }
            }
        }
    }

    private final class Box: Sendable {
        let value: Mutex<Int>
        init(_ value: consuming Mutex<Int>) { self.value = value }
    }

    public func close() {
        isClosed.withLock { isClosed in
            if isClosed { return }
            isClosed = true
            unlink(path)
            shutdown(file, SHUT_RDWR)
            Darwin.close(file)
        }
    }
}
