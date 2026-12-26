import AppKit
import Foundation
import Testing
import WerfCore

@testable import WerfTest

/// O7: "Empty Trash" is work like any other, so quit and eject wait for it.
@Suite(.serialized)
final class EmptyTrashTests {
    /// Empties a Trash with a folder and a file, and holds the deleting inside the folder.
    private func emptying(_ body: (Rig, _ box: ItemPath) async throws -> Void) async throws {
        try await withRig(["home/box/x.txt", "home/later.txt"]) { rig in
            try await rig.select("box", "later.txt")
            rig.app.run(.trash)
            try await rig.wait("the Trash") {
                rig.app.trash.entries.map(\.name) == ["box", "later.txt"] && rig.app.trash.canEmpty && rig.app.runs.isEmpty
            }
            let box = rig.app.trash.entries[0].path
            let inside = box.appending("x.txt")
            try rig.use(["hangs": [inside.absolute]])
            try await rig.wait("the facts") { rig.world.facts.hangs?.isEmpty == false }
            #expect(!rig.world.testFiles.touched.contains(inside))
            // The rig has no window for the question, so this is what its button does.
            rig.app.emptyTrash(rig.app.trash.entries)
            try await rig.wait("the deleting") { rig.world.testFiles.touched.contains(inside) }
            try await body(rig, box)
        }
    }

    private func isEmptied(_ rig: Rig) -> Bool { rig.app.trash.isEmpty && rig.app.trash.reading == .known && !rig.app.trash.isBusy }

    @Test("Quit asks while the Trash is being emptied, and eject sees it")
    func quitAsks() async throws {
        try await emptying { rig, box in
            #expect(rig.app.quit() == .later)
            #expect(rig.app.openAlert?.isAboutQuitting == true && rig.app.openAlert?.titleKey == "quit.titleEmptying")
            // Other work does not wait for the Trash.
            rig.app.run(.newFolder)
            try await rig.wait("a new folder", seconds: 3) { rig.app.runs.count == 1 && rig.app.runs[0].isEmptying && rig.rows(.left).count > 4 }
            // Eject asks the queue whether something works on the disk.
            #expect(await rig.app.queue.uses(box.parent))
            try rig.use([:])
            try await rig.wait("an empty Trash") { isEmptied(rig) }
            try await rig.idle()
            #expect(rig.app.quit() == .now)
            #expect(rig.toast == "empty.done")
        }
    }

    @Test("Quit Now stops the emptying: what is not deleted stays, and then Werf ends")
    func quitNow() async throws {
        try await emptying { rig, box in
            var hasEnded = false
            rig.app.onQuit = { hasEnded = true }
            rig.app.isFinishing = true
            await rig.app.queue.cancelAll()
            try rig.use([:])
            try await rig.wait("the end") { hasEnded }
            #expect(!rig.has(".werf-test-trash/box") && rig.has(".werf-test-trash/later.txt"))
        }
    }

    @Test("Undo after the Trash was emptied takes back the action before it, not the emptying")
    func undoSkipsTheEmptying() async throws {
        try await withRig(["home/a.txt", "home/b.txt"]) { rig in
            try await rig.select("a.txt")
            rig.app.run(.trash)
            try await rig.wait("the Trash") { rig.app.trash.canEmpty && rig.app.runs.isEmpty }
            let counted = rig.app.trash.entries
            try await rig.select("b.txt")
            rig.app.run(.moveAcross)
            try await rig.wait("the move") { rig.has("home/Downloads/b.txt") && rig.app.runs.isEmpty }
            rig.app.emptyTrash(counted)
            try await rig.wait("empty") { rig.toast == "empty.done" }
            rig.app.run(.undo)
            try await rig.wait("undo") { rig.has("home/b.txt") }
        }
    }
}
