import AppKit
import Foundation
import Testing
import WerfCore
import WerfSystem

@testable import WerfTest

/// The app's model on a test folder of its own, without a window. All of it goes away at the end.
final class Rig {
    let folder: String
    let world: TestWorld
    let app: AppModel

    static let texts: Texts = {
        let place = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../Sources/Werf/Resources/texts.json")
        let table = try! JSONDecoder().decode([String: String].self, from: Data(contentsOf: place))
        return Texts(table)
    }()

    /// `files` are paths in the test folder; one that ends in `/` is a folder, others hold their own path.
    init(_ files: [String] = [], facts: [String: Any] = [:], in old: String? = nil, starts: Bool = true) async throws {
        _ = NSApplication.shared
        folder = old ?? FileManager.default.temporaryDirectory.appending(path: "werf-models/\(UUID().uuidString)").resolvingSymlinksInPath().path
        for path in files { try Self.make("\(folder)/\(path)", path) }
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        try Self.write(facts, "\(folder)/test.json")
        world = try TestWorld(folder: folder)
        app = try AppModel(world: world, texts: Self.texts)
        guard starts else { return }
        app.start()
        try await wait("ready") { app.isReady }
    }

    static func make(_ place: String, _ text: String) throws {
        let isFolder = place.hasSuffix("/")
        let parent = isFolder ? place : (place as NSString).deletingLastPathComponent
        try FileManager.default.createDirectory(atPath: parent, withIntermediateDirectories: true)
        if !isFolder { try Data(text.utf8).write(to: URL(filePath: place)) }
    }

    static func write(_ facts: [String: Any], _ place: String) throws {
        var facts = facts
        if facts["inFront"] == nil { facts["inFront"] = true }
        // `$` stands for the test folder, for the facts hold whole paths.
        let text = String(decoding: try JSONSerialization.data(withJSONObject: facts, options: .withoutEscapingSlashes), as: UTF8.self)
            .replacing("$/", with: (place as NSString).deletingLastPathComponent + "/")
        try Data(text.utf8).write(to: URL(filePath: place), options: .atomic)
    }

    func use(_ facts: [String: Any]) throws { try Self.write(facts, "\(folder)/test.json") }

    /// Nothing of this app looks at its folder any more.
    func stop() {
        world.poll?.cancel()
        app.watcher = nil
        for source in app.sources.values { source.cancel() }
        app.sources = [:]
    }

    /// The user's folders that were asked about on the main thread. A disk that hangs would hold up the window.
    var askedOnMain: [String] {
        world.testFiles.touchedOnMain.map(\.withoutPrivate.absolute).filter { path in
            !["config", "state"].contains { path.hasPrefix(plain($0)) }
        }.sorted()
    }

    /// A place of the test folder, spelled as in `withoutPrivate`.
    func plain(_ text: String) -> String { path(text).withoutPrivate.absolute }

    func end() {
        stop()
        #expect(askedOnMain.isEmpty, "asked on the main thread: \(askedOnMain)")
        try? FileManager.default.removeItem(atPath: folder)
    }

    // MARK: Looking

    struct TooLate: Error, CustomStringConvertible { var description: String }

    func wait(_ what: String, seconds: Double = 8, until isTrue: () -> Bool) async throws {
        let end = ContinuousClock.now + .seconds(seconds)
        while !isTrue() {
            guard ContinuousClock.now < end else {
                throw TooLate(description: "not in time: \(what); toast \(app.toast?.message.key ?? "-"), notices \(app.notices.map(\.message)), sizes \(app.tab.sizes), counting \(app.tab.counting), ghosts \(app.ghosts != nil)")
            }
            try await Task.sleep(for: .milliseconds(5))
        }
    }

    func path(_ text: String) -> ItemPath { ItemPath(absolute: "\(folder)/\(text)")! }
    func has(_ path: String) -> Bool { FileManager.default.fileExists(atPath: "\(folder)/\(path)") }
    func text(_ path: String) -> String? { FileManager.default.contents(atPath: "\(folder)/\(path)").map { String(decoding: $0, as: UTF8.self) } }
    func rows(_ side: Side) -> [String] { app.panes[side]!.tab.rows.map(\.name) }
    var notices: [String] { app.notices.map(\.message.key) }
    var toast: String? { app.toast?.message.key }

    // MARK: Acting

    func go(_ side: Side, _ place: String) async throws {
        app.go(to: path(place), in: side)
        try await wait("open \(place)") { app.panes[side]!.tab.folder == path(place) && app.panes[side]!.tab.state == .ready }
    }

    /// Selects by name in the active pane.
    func select(_ names: String...) async throws {
        try await wait("rows \(names)") { Set(names).isSubset(of: app.tab.rows.map(\.name)) }
        app.select(app.tab.rows.filter { names.contains($0.name) }.map(\.id), in: app.tab)
    }

    func press(_ key: String, _ flags: NSEvent.ModifierFlags = []) {
        let codes: [String: UInt16] = ["return": 36, "tab": 48, "space": 49, "delete": 51, "esc": 53, "up": 126, "down": 125]
        let event = NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: 0, context: nil,
            characters: codes[key] == nil ? key : "", charactersIgnoringModifiers: codes[key] == nil ? key : "",
            isARepeat: false, keyCode: codes[key] ?? Self.letters[key] ?? 0)!
        _ = app.take(event)
    }
    private static let letters: [String: UInt16] = ["a": 0, "s": 1, "c": 8, "r": 15, "m": 46, "k": 40, "b": 11]

    func idle() async throws { try await wait("no work") { app.runs.isEmpty } }
}

/// Makes a rig, runs the body, and cleans up whatever happens.
func withRig(_ files: [String] = [], facts: [String: Any] = [:], _ body: (Rig) async throws -> Void) async throws {
    let rig = try await Rig(files, facts: facts)
    do { try await body(rig) } catch {
        rig.end()
        throw error
    }
    rig.end()
}
