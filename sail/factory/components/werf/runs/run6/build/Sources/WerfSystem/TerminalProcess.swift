import Darwin
import Foundation
import Synchronization
import WerfCore

/// A program in a tab, with its own terminal (6.7).
public final class TerminalProcess: Sendable {
    public let pid: Int32
    private let terminal: Int32
    private let state = State()
    private let writing = DispatchQueue(label: "be.nauta.werf.terminal.write")

    /// Starts `program`. `output` is called on a thread of its own and may wait, so that a program that
    /// writes much waits as well. Its second value says whether the program reads the keys itself, so that it can
    /// take an answer of the terminal. `isShell` says that people give commands to the program. `ended` comes once, with its exit code.
    public init(
        _ program: String, _ arguments: [String], environment: [String: String], folder: String, columns: Int, rows: Int, isShell: Bool,
        output: @escaping @Sendable (Data, _ readsKeys: Bool) -> Void, ended: @escaping @Sendable (Int32) -> Void
    ) throws {
        let terminal = posix_openpt(O_RDWR | O_NOCTTY | O_CLOEXEC)
        guard terminal >= 0 else { throw WerfError(.noAccess) }
        var name = [CChar](repeating: 0, count: 128)
        guard grantpt(terminal) == 0, unlockpt(terminal) == 0, ptsname_r(terminal, &name, name.count) == 0 else {
            close(terminal)
            throw WerfError(.noAccess)
        }
        // The terminal keeps a size only while somebody has its other end open.
        let other = open(name, O_RDWR | O_NOCTTY | O_CLOEXEC)
        defer { if other >= 0 { close(other) } }
        var size = winsize(ws_row: UInt16(clamping: rows), ws_col: UInt16(clamping: columns), ws_xpixel: 0, ws_ypixel: 0)
        _ = ioctl(terminal, TIOCSWINSZ, &size)
        var actions: posix_spawn_file_actions_t?
        posix_spawn_file_actions_init(&actions)
        defer { posix_spawn_file_actions_destroy(&actions) }
        posix_spawn_file_actions_addopen(&actions, 0, name, O_RDWR, 0)
        posix_spawn_file_actions_adddup2(&actions, 0, 1)
        posix_spawn_file_actions_adddup2(&actions, 0, 2)
        posix_spawn_file_actions_addchdir(&actions, folder)
        var attributes: posix_spawnattr_t?
        posix_spawnattr_init(&attributes)
        defer { posix_spawnattr_destroy(&attributes) }
        var all = sigset_t()
        var none = sigset_t()
        sigfillset(&all)
        sigemptyset(&none)
        posix_spawnattr_setsigdefault(&attributes, &all)
        posix_spawnattr_setsigmask(&attributes, &none)
        let flags = POSIX_SPAWN_SETSID | POSIX_SPAWN_CLOEXEC_DEFAULT | POSIX_SPAWN_SETSIGDEF | POSIX_SPAWN_SETSIGMASK
        posix_spawnattr_setflags(&attributes, Int16(flags))
        var words: [UnsafeMutablePointer<CChar>?] = ([program] + arguments).map { strdup($0) } + [nil]
        // A program that may not read its folder, such as Downloads, cannot find out where it is by itself.
        let environment = environment.merging(["PWD": folder]) { $1 }
        var values: [UnsafeMutablePointer<CChar>?] = environment.map { strdup("\($0.key)=\($0.value)") } + [nil]
        defer { (words + values).forEach { free($0) } }
        var pid: pid_t = 0
        guard posix_spawn(&pid, program, &actions, &attributes, &words, &values) == 0 else {
            close(terminal)
            throw WerfError(.noAccess)
        }
        self.pid = pid
        self.terminal = terminal
        // A write to a program that does not read must not hold up Werf.
        _ = fcntl(terminal, F_SETFL, fcntl(terminal, F_GETFL) | O_NONBLOCK)
        let reading = DispatchGroup()
        reading.enter()
        Thread.detachNewThread { [state] in
            var buffer = [UInt8](repeating: 0, count: 65_536)
            let asking = isShell ? Asking(shell: pid, on: terminal) : nil
            while state.isOpen {
                var wait = pollfd(fd: terminal, events: Int16(POLLIN), revents: 0)
                guard poll(&wait, 1, 200) != 0 else { continue }
                let readsKeys = Self.readsKeys(terminal)
                let count = read(terminal, &buffer, buffer.count)
                if count < 0, errno == EINTR || errno == EAGAIN { continue }
                guard count > 0 else { break }
                output(Data(buffer[..<count]), readsKeys && !(state.hadCommand && asking?.isOfACommand() == true))
            }
            state.close(terminal)
            reading.leave()
        }
        Thread.detachNewThread { [state, pid] in
            var status: Int32 = 0
            while waitpid(pid, &status, 0) < 0, errno == EINTR {}
            state.end()
            // What it wrote last still comes, unless a program of its own keeps the terminal open.
            _ = reading.wait(timeout: .now() + .milliseconds(300))
            ended(status & 0x7F == 0 ? (status >> 8) & 0xFF : 128 + (status & 0x7F))
        }
    }

    /// A program that asks the terminal something takes the keys as they come. While `cat` shows a file, the terminal
    /// still collects whole lines, and an answer would stand at the next prompt as if it was typed (US-44/AC13).
    /// Asked before a read: what is written later may need the keys, what was written before did not have them.
    private static func readsKeys(_ terminal: Int32) -> Bool {
        var mode = termios()
        return tcgetattr(terminal, &mode) == 0 && mode.c_lflag & UInt(ICANON) == 0
    }

    /// Whether the output at a prompt can still be of a command. bash takes the keys again while what a command wrote
    /// waits to be read. macOS remembers that the shell started a program, so after that nothing at the prompt counts
    /// as a question, until all that waited is read.
    private final class Asking {
        private let terminal: Int32
        private let shell: Int32
        private let starts = kqueue()
        private var hasOldOutput = false

        init(shell: Int32, on terminal: Int32) {
            self.terminal = terminal
            self.shell = shell
            var watch = kevent(
                ident: UInt(shell), filter: Int16(EVFILT_PROC), flags: UInt16(EV_ADD | EV_CLEAR), fflags: UInt32(NOTE_FORK), data: 0, udata: nil)
            _ = kevent(starts, &watch, 1, nil, 0, nil)
        }

        deinit { close(starts) }

        /// Asked after a read, about what was read.
        func isOfACommand() -> Bool {
            if hasStarted { hasOldOutput = true }
            guard hasOldOutput else { return false }
            // An editor in front of the shell asks for itself.
            guard let facts = Processes.facts(shell), facts.front == facts.group else { return false }
            // The shell waits for keys, and nothing is left: what comes now is its own, unless it starts a program again.
            var waiting = pollfd(fd: terminal, events: Int16(POLLIN), revents: 0)
            if readsKeys(terminal), poll(&waiting, 1, 0) == 0 { hasOldOutput = hasStarted }
            return true
        }

        private var hasStarted: Bool {
            var event = kevent()
            var now = timespec()
            return kevent(starts, nil, 0, &event, 1, &now) == 1 && event.fflags & UInt32(NOTE_FORK) != 0
        }
    }

    /// Shared with the threads, so that none of them uses the number of a closed file.
    private final class State: Sendable {
        private let facts = Mutex((isOpen: true, isClosed: false, hasEnded: false, hadCommand: false))
        var isOpen: Bool { facts.withLock { $0.isOpen } }
        var hasEnded: Bool { facts.withLock { $0.hasEnded } }
        func end() { facts.withLock { $0.hasEnded = true } }
        /// Enter was typed. Before that a shell can only ask for itself, as fish does when it starts.
        var hadCommand: Bool { facts.withLock { $0.hadCommand } }
        func command() { facts.withLock { $0.hadCommand = true } }
        /// Answers whether it was open.
        func stop() -> Bool {
            facts.withLock { facts in
                defer { facts.isOpen = false }
                return facts.isOpen
            }
        }
        func close(_ file: Int32) {
            facts.withLock { facts in
                facts.isOpen = false
                facts.isClosed = true
                Darwin.close(file)
            }
        }
        func use<T>(_ body: () -> T) -> T? { facts.withLock { $0.isClosed || !$0.isOpen ? nil : body() } }
    }

    deinit { hangUp() }

    public var isRunning: Bool { !state.hasEnded }

    public func write(_ data: Data) {
        if data.contains(13) || data.contains(10) { state.command() }
        writing.async { [weak self] in
            guard let self else { return }
            var rest = data[...]
            while !rest.isEmpty {
                let count = rest.withUnsafeBytes { bytes in
                    state.use { () -> Int in
                        let count = Darwin.write(terminal, bytes.baseAddress, bytes.count)
                        return count < 0 && (errno == EAGAIN || errno == EINTR) ? 0 : count
                    }
                }
                guard let count, count >= 0 else { return }
                if count == 0 { usleep(5000) }
                rest = rest.dropFirst(count)
            }
        }
    }

    public func resize(columns: Int, rows: Int) {
        var size = winsize(ws_row: UInt16(clamping: rows), ws_col: UInt16(clamping: columns), ws_xpixel: 0, ws_ypixel: 0)
        _ = state.use { ioctl(terminal, TIOCSWINSZ, &size) }
    }

    /// The program in front of the shell, or nothing while the shell itself waits. The terminal says it.
    public var front: Int32? {
        guard isRunning, let shell = Processes.facts(pid), shell.front > 0, shell.front != shell.group else { return nil }
        return Processes.facts(shell.front) != nil ? shell.front : nil
    }

    /// As when a window of a terminal closes: the programs get a hang-up.
    public func hangUp() {
        guard state.stop(), isRunning else { return }
        if let front { kill(-front, SIGHUP) }
        kill(-pid, SIGHUP)
    }

    public func end() { if isRunning { kill(-pid, SIGKILL) } }
}

/// The private channel to the shell of a tab: the folder it should go to, as data (T1).
public final class FollowChannel: Sendable {
    public let path: String
    private let file: Int32

    public init(_ path: String) throws {
        self.path = path
        unlink(path)
        guard mkfifo(path, 0o600) == 0 else { throw WerfError(.noAccess) }
        file = open(path, O_RDWR | O_NONBLOCK | O_CLOEXEC)
        guard file >= 0 else { throw WerfError(.noAccess) }
    }

    deinit {
        close(file)
        unlink(path)
    }

    /// Only the latest folder counts, so what still waits in the channel may go when it is full.
    public func send(_ folder: ItemPath) {
        let line = Array(folder.absolute.utf8) + [0]
        if write(file, line, line.count) == line.count { return }
        forget()
        _ = write(file, line, line.count)
    }

    public func forget() {
        var buffer = [UInt8](repeating: 0, count: 65_536)
        while read(file, &buffer, buffer.count) > 0 {}
    }
}
