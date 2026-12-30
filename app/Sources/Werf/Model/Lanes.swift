import Foundation
import WerfCore

/// Does work that may wait for a disk, or for the answer to a question of macOS. It has a thread of
/// its own, so neither the window nor other work waits with it.
nonisolated func offMain<T: Sendable>(_ work: @escaping @Sendable () -> T) async -> T {
    await withCheckedContinuation { answer in
        DispatchQueue.global(qos: .userInitiated).async { answer.resume(returning: work()) }
    }
}

/// One question to the disk at a time. Asked while it is busy, it asks once more after that, so a
/// disk that hangs holds one thread and never many.
final class Lane {
    private(set) var isBusy = false
    private var next: (() -> Void)?

    /// `use` gets the answer on the main thread. `ask` starts at once or after the one that is busy.
    func run<T: Sendable>(_ ask: @escaping () async -> T, then use: @escaping (T) -> Void) {
        guard !isBusy else { return next = { [weak self] in self?.run(ask, then: use) } }
        isBusy = true
        Task {
            let answer = await ask()
            isBusy = false
            use(answer)
            let again = next
            next = nil
            again?()
        }
    }
}

/// The lanes of the model by what they ask for.
final class Lanes {
    private var all: [String: Lane] = [:]

    subscript(name: String) -> Lane {
        if let lane = all[name] { return lane }
        let new = Lane()
        all[name] = new
        return new
    }

    func areBusy(_ names: [String]) -> Bool { names.contains { all[$0]?.isBusy == true } }
}

extension AskedFolders {
    /// Whether Werf may look at what a link leads to. Only the text of the link is read for that.
    /// A link that leads to another link is judged by the first one.
    nonisolated func mayFollow(_ link: ItemPath) -> Bool {
        guard isAsking, let target = Self.target(of: link) else { return true }
        return target.path.map(mayTouch) ?? false
    }

    /// Whether a link leads straight to an asked folder, so that its icon is known without a look at the folder.
    nonisolated func leadsToAsked(_ link: ItemPath) -> Bool { Self.target(of: link)?.path.map(isAsked) ?? false }

    /// What stands in a link; nothing when it is no link. A text that is no path has none.
    nonisolated private static func target(of link: ItemPath) -> (path: ItemPath?, text: String)? {
        guard let text = try? FileManager.default.destinationOfSymbolicLink(atPath: link.absolute) else { return nil }
        let whole = text.hasPrefix("/") ? text : link.parent.absolute + "/" + text
        return (ItemPath(absolute: URL(fileURLWithPath: whole).standardized.path), text)
    }
}
