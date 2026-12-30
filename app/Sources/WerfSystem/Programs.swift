import Foundation
import Synchronization
import WerfCore

/// Runs a program to its end, always with a list of arguments and never through a shell text (5.7).
public enum Programs {
    public enum End: Equatable, Sendable {
        case code(Int32), noAnswer, notStarted
    }

    /// Blocks until the program ends or `patience` is over; then it is stopped. `folder` is where it runs.
    /// `withErrors` also gives what it writes to standard error.
    public static func run(
        _ program: String, _ arguments: [String], environment: [String: String], folder: String, patience: Duration, withErrors: Bool = false
    ) -> (end: End, output: String) {
        let process = Process()
        process.executableURL = URL(filePath: program)
        process.arguments = arguments
        process.environment = environment.merging(["PWD": folder]) { $1 }
        process.currentDirectoryURL = URL(filePath: folder)
        process.standardInput = FileHandle.nullDevice
        let pipe = Pipe()
        process.standardError = withErrors ? pipe : FileHandle.nullDevice
        process.standardOutput = pipe
        let ended = DispatchSemaphore(value: 0)
        process.terminationHandler = { _ in ended.signal() }
        let output = Collected()
        pipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            if data.isEmpty { handle.readabilityHandler = nil } else { output.add(data) }
        }
        do { try process.run() } catch { return (.notStarted, "") }
        guard ended.wait(timeout: .now() + (patience / .seconds(1))) == .success else {
            process.terminate()
            if ended.wait(timeout: .now() + 1) != .success { kill(process.processIdentifier, SIGKILL) }
            return (.noAnswer, "")
        }
        pipe.fileHandleForReading.readabilityHandler = nil
        let file = pipe.fileHandleForReading.fileDescriptor
        _ = fcntl(file, F_SETFL, fcntl(file, F_GETFL) | O_NONBLOCK)
        if let rest = try? pipe.fileHandleForReading.read(upToCount: 65_536) { output.add(rest) }
        let code = process.terminationReason == .exit ? process.terminationStatus : 128 + process.terminationStatus
        return (.code(code), output.text)
    }

    private final class Collected: Sendable {
        private let data = Mutex(Data())
        func add(_ new: Data) { data.withLock { if $0.count < 1_000_000 { $0 += new } } }
        var text: String { data.withLock { String(decoding: $0, as: UTF8.self) } }
    }
}
