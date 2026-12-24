import Foundation

/// The Trash of all disks as one list (WRF-R28).
public struct TrashKeeper: Sendable {
    public struct Entry: Codable, Equatable, Sendable {
        public var disk: ItemPath
        public var name: String
        public var path: ItemPath
        public var kind: ItemKind
        public var size: Int64
        public var fingerprint: Fingerprint
    }

    let fs: any FileSystem
    let disks: [ItemPath]
    /// Trash folders that do not belong to a disk, such as that of iCloud Drive.
    let others: [ItemPath]

    /// `disks` are the top folders of the disks to look at.
    public init(fs: any FileSystem, disks: [ItemPath], others: [ItemPath] = []) {
        self.fs = fs
        self.disks = disks
        self.others = others
    }

    public func list() throws -> [Entry] {
        let folders = try disks.map { ($0, try fs.volume($0).trash) } + others.map { ($0, $0) }
        return try folders.flatMap { disk, trash -> [Entry] in
            guard let trash else { return [] }
            let items: [Item]
            do { items = try fs.list(trash) } catch let error as WerfError where error.code == .gone { return [] }
            return try items.filter { $0.path.name != ".DS_Store" }.map { item in
                Entry(
                    disk: disk, name: item.path.name, path: item.path, kind: item.kind,
                    size: try size(of: item), fingerprint: item.fingerprint)
            }
        }
    }

    private func size(of item: Item) throws -> Int64 {
        guard item.kind == .folder else { return item.size }
        return try fs.list(item.path).reduce(0) { try $0 + size(of: $1) }
    }

    /// Deletes for good the items that were counted for the question, checked by fingerprint.
    /// What came later stays (4.9, FLOW.08).
    public func empty(
        _ counted: [Entry], store: any StateStore, clock: any WerfClock, by gesture: UserGesture
    ) async throws -> RunResult {
        let steps = counted.enumerated().map { index, entry in
            var step = Step(n: index + 1, kind: .deleteNow, source: entry.path)
            step.fingerprint = entry.fingerprint
            return step
        }
        guard !steps.isEmpty else { return RunResult(run: nil, state: .finished, items: []) }
        let queue = OperationQueue(
            fs: fs, store: store, clock: clock, waitsWhenFull: false, keepsJournals: false)
        var result = try await queue.run(Plan(origin: .user, steps: steps, confirm: true), by: gesture).value
        let sizes = Dictionary(uniqueKeysWithValues: zip(steps.map(\.n), counted.map(\.size)))
        result.bytes = result.items.reduce(0) { $0 + ($1.state == .done ? sizes[$1.n] ?? 0 : 0) }
        return result
    }
}
