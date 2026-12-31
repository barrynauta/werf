import AppKit
import Testing
import WerfCore

@testable import WerfTest

/// What the stage cannot do, for a panel of macOS stands in between, or for it needs large files.
@Suite("Phase 3, in the model", .serialized)
struct PhaseThreeModelTests {
    /// A picture with stripes, so that it does not become small by itself.
    private func picture(_ wide: Int, _ high: Int, type: NSBitmapImageRep.FileType = .png) -> Data {
        let image = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: wide, pixelsHigh: high, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: image)
        for x in stride(from: 0, to: wide, by: 16) {
            (x % 32 == 0 ? NSColor.white : .black).setFill()
            NSRect(x: x, y: 0, width: 16, height: high).fill()
        }
        NSGraphicsContext.restoreGraphicsState()
        return image.representation(using: type, properties: [:])!
    }

    @Test("US-32/AC6, AC7, AC8, AC10: an own picture is kept small, survives the photo, and goes away")
    func ownPicture() async throws {
        let rig = try await Rig(["home/notes.jpg", "home/Downloads/"])
        defer { rig.end() }
        let (app, photo) = (rig.app, rig.path("home/photo.png").url)
        app.usePicture(rig.path("home/notes.jpg").url)
        try await rig.wait("no picture") { rig.notices.contains("set.picture.wrong") }
        #expect(!app.preferences.ownPicture && !rig.has("config/pictures/sidebar.jpg"))
        app.usePicture(rig.path("home/none.png").url)
        try picture(5000, 3000).write(to: photo)
        app.usePicture(photo)
        // The other tests have the same store, so this app says each time what it wants.
        func shows() -> Bool {
            app.useTheme()
            return ThemeStore.shared.values.hasOwnPicture
        }
        try await rig.wait("a picture") { app.preferences.ownPicture && shows() }
        #expect(!rig.notices.contains("set.picture.wrong"))
        let kept = try #require(NSBitmapImageRep(data: Data(contentsOf: rig.path("config/pictures/sidebar.jpg").url)))
        #expect(kept.pixelsWide == 2000 && kept.pixelsHigh == 1200)
        // The photo itself may go.
        try FileManager.default.removeItem(at: photo)
        app.readOwnPicture()
        try await rig.wait("still there") { shows() }
        app.removePicture()
        try await rig.wait("gone") { !rig.has("config/pictures/sidebar.jpg") && !shows() }
    }

    @Test("P6: the log says when access is widened, and when it is taken back")
    func accessInTheLog() async throws {
        let rig = try await Rig(["home/Downloads/"], facts: ["realInput": true])
        defer { rig.end() }
        func codes() -> [String] {
            let folder = rig.path("state/log").url
            let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
            return files.compactMap { try? String(contentsOf: $0, encoding: .utf8) }.joined().split(separator: "\n").compactMap { line in
                ["permissionGiven", "permissionTakenBack"].first { line.contains("\"\($0)\"") }
            }
        }
        let key = try #require(
            NSEvent.keyEvent(
                with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil, characters: " ",
                charactersIgnoringModifiers: " ", isARepeat: false, keyCode: 49))
        func set(_ isOn: Bool) { Presses.during(key) { rig.app.setGuarded(.remoteInput, isOn) } }
        #expect(codes().isEmpty)
        set(true)
        #expect(rig.app.claude.isOn(.remoteInput))
        set(false)
        try await rig.wait("two lines") { codes() == ["permissionGiven", "permissionTakenBack"] }
        try rig.use(["realInput": false])
        try await rig.wait("the facts") { Presses.during(key) { rig.app.world.press != .real } }
        set(true)
        try await Task.sleep(for: .milliseconds(100))
        #expect(!rig.app.claude.isOn(.remoteInput) && codes().count == 2)
    }

    @Test("US-29: a view that is chosen while a folder opens is for that folder")
    func viewWhileOpening() async throws {
        let rig = try await Rig(["home/A/a.txt", "home/Downloads/"])
        defer { rig.end() }
        rig.app.go(to: rig.path("home/A"), in: .left)
        rig.app.run(.viewColumns)
        try await rig.wait("columns") { rig.app.tab.folder == rig.path("home/A") && rig.app.tab.view == .columns }
        try await rig.go(.left, "home")
        #expect(rig.app.tab.view == .list)
    }

    @Test("US-29/AC10: keys that come faster than the disk go as deep as they say")
    func fastKeysInColumns() async throws {
        let rig = try await Rig(["home/A/B/C/c.txt", "home/Downloads/"])
        defer { rig.end() }
        let app = rig.app
        app.run(.viewColumns)
        try await rig.select("A")
        for distance in [1, 1, 1, 1, -1] { app.goToColumn(distance) }
        try await rig.wait("three deep") { app.tab.selection == ["c.txt"] && app.tab.parents.count == 3 }
        for distance in [1, -1, -1] { app.goToColumn(distance) }
        try await rig.wait("back") { app.tab.selection == ["B"] }
    }

    @Test("US-34/AC17: an item that another program put in the file opens only after a yes")
    func foreignPin() async throws {
        let rig = try await Rig(["home/Downloads/", "home/mine.txt", "home/evil.command"])
        defer { rig.end() }
        let app = rig.app
        app.change(.workspaces) { document, now in
            document.set(
                Workspace(id: "w", name: "Boat", left: rig.path("home"), right: nil, items: [PinnedItem(id: "1", .item(rig.path("home/evil.command")))]), now: now)
        }
        try await rig.wait("the workspace") { app.workspaces.count == 1 }
        func opened() -> Bool { rig.text("seen.jsonl")?.contains("evil.command") == true }
        app.openAll(app.workspaces[0])
        #expect(app.openAlert?.titleKey == "ws.notYours" && app.openAlert?.enter.accessibilityIdentifier() == "common.cancel")
        try await Task.sleep(for: .milliseconds(200))
        #expect(!opened())
    }

    @Test("US-62/AC8: a tab that another program put in the file starts only after a yes")
    func foreignTab() async throws {
        let rig = try await Rig(["home/Downloads/", "home/a.txt"])
        defer { rig.end() }
        let app = rig.app
        app.change(.workspaces) { document, now in
            let tab = PinnedItem(LowerTab(id: "t", kind: .terminal, folder: rig.path("home")), half: 0)!
            document.set(Workspace(id: "w", name: "Boat", left: rig.path("home"), right: nil, items: [tab]), now: now)
        }
        try await rig.wait("the workspace") { app.workspaces.count == 1 }
        app.open(app.workspaces[0])
        try await rig.wait("the question") { app.openAlert?.titleKey == "ws.notYours" }
        #expect(!app.lower.tabs.contains { $0.id == "t" } && !app.lower.area.isShown)
    }
}
