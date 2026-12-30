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

    /// The plan that deletes for good the items that were counted for the question, checked by
    /// fingerprint. What came later stays (4.9, FLOW.08).
    public static func plan(_ counted: [Entry]) -> Plan {
        let steps = counted.enumerated().map { index, entry in
            var step = Step(n: index + 1, kind: .deleteNow, source: entry.path)
            step.fingerprint = entry.fingerprint
            return step
        }
        return Plan(origin: .user, steps: steps, confirm: true)
    }

    /// Runs that plan in the queue of the app, so that quit and eject know of it (O7). Other work
    /// does not wait for it.
    public static func empty(
        _ counted: [Entry], _ plan: Plan, in queue: OperationQueue, by gesture: UserGesture
    ) async throws -> RunResult {
        guard !counted.isEmpty else { return RunResult(run: nil, state: .finished, items: []) }
        let task = try await queue.run(plan, by: gesture, isAside: true)
        let ended = await task.result
        await queue.forgetUndo(plan.id)
        var result = try ended.get()
        let sizes = Dictionary(uniqueKeysWithValues: zip(plan.steps.map(\.n), counted.map(\.size)))
        result.bytes = result.items.reduce(0) { $0 + ($1.state == .done ? sizes[$1.n] ?? 0 : 0) }
        return result
    }

    /// The same without an app around it.
    public func empty(
        _ counted: [Entry], store: any StateStore, clock: any WerfClock, by gesture: UserGesture
    ) async throws -> RunResult {
        let queue = OperationQueue(
            fs: fs, store: store, clock: clock, waitsWhenFull: false, keepsJournals: false)
        return try await Self.empty(counted, Self.plan(counted), in: queue, by: gesture)
    }
}
