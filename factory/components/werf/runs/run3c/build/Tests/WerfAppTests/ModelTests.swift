import AppKit
import Foundation
import Testing
import WerfCore

@testable import WerfTest

/// Copy, move, ghost files, clashes, undo and Trash, as the keys ask for them.
@Suite(.serialized)
final class ChangeTests {
    @Test func copiesAcrossAndUndoes() async throws {
        try await withRig(["home/a.txt", "home/b.txt"]) { rig in
            try await rig.select("a.txt")
            rig.app.run(.copyAcross)
            try await rig.wait("the copy") { rig.toast == "msg.copied" }
            #expect(rig.text("home/Downloads/a.txt") == "home/a.txt")
            #expect(rig.has("home/a.txt"))
            #expect(rig.app.ghosts == nil)
            try await rig.wait("the new row") { rig.rows(.right).contains("a.txt") }
            rig.app.run(.undo)
            // A copy on the same disk goes with a question or without; the plan of undo says which.
            try await rig.wait("undo") { rig.toast == "msg.undone" || rig.app.openAlert != nil }
            if rig.app.openAlert == nil { #expect(!rig.has("home/Downloads/a.txt")) }
        }
    }

    @Test func moveShowsNoGhostsOnlyWhenBothPanesShow() async throws {
        try await withRig(["home/a.txt"]) { rig in
            try await rig.select("a.txt")
            rig.app.run(.moveAcross)
            try await rig.wait("the move") { rig.toast == "msg.moved" }
            #expect(rig.has("home/Downloads/a.txt") && !rig.has("home/a.txt"))
            rig.app.run(.undo)
            try await rig.wait("undo") { rig.toast == "msg.undone" }
            #expect(rig.has("home/a.txt") && !rig.has("home/Downloads/a.txt"))
        }
    }

    @Test func aHiddenTargetShowsGhostsAndEscLeavesAllAlone() async throws {
        try await withRig(["home/a.txt"]) { rig in
            rig.app.toggleSecondPane()
            try await rig.select("a.txt")
            rig.app.run(.moveAcross)
            try await rig.wait("ghost files") { rig.app.ghosts != nil }
            #expect(rig.has("home/a.txt") && !rig.has("home/Downloads/a.txt"))
            // The pane comes a moment after the ghost files.
            try await rig.wait("the second pane") { rig.app.window.showsSecondPane }
            rig.press("esc")
            #expect(rig.app.ghosts == nil)
            try await rig.idle()
            #expect(rig.has("home/a.txt") && !rig.has("home/Downloads/a.txt"))
        }
    }

    /// Opens a plan with one name that is there already.
    private func clash(_ rig: Rig) async throws {
        try await rig.go(.left, "home/from")
        try await rig.go(.right, "home/to")
        try await rig.select("a.txt")
        rig.app.run(.moveAcross)
        try await rig.wait("ghost files") { rig.app.ghosts != nil }
        #expect(rig.app.ghosts?.ghost.isComplete == false)
        rig.press("return")
        #expect(rig.app.ghosts != nil, "Return does nothing before a choice")
    }

    @Test(arguments: ["r", "s", "k"]) func clashes(_ key: String) async throws {
        try await withRig(["home/from/a.txt", "home/to/a.txt"]) { rig in
            try await clash(rig)
            rig.press(key, .option)
            #expect(rig.app.ghosts?.ghost.isComplete == true)
            rig.press("return")
            try await rig.wait("the run") { rig.app.ghosts == nil && rig.app.runs.isEmpty && (rig.toast != nil || rig.app.panel != nil) }
            switch key {
            case "r":
                #expect(rig.text("home/to/a.txt") == "home/from/a.txt")
                #expect(!rig.has("home/from/a.txt"))
                rig.app.run(.undo)
                try await rig.wait("undo") { rig.toast == "msg.undone" }
                #expect(rig.text("home/to/a.txt") == "home/to/a.txt")
                #expect(rig.text("home/from/a.txt") == "home/from/a.txt")
            case "s":
                #expect(rig.text("home/to/a.txt") == "home/to/a.txt")
                #expect(rig.has("home/from/a.txt"))
            default:
                #expect(rig.text("home/to/a.txt") == "home/to/a.txt")
                #expect(try FileManager.default.contentsOfDirectory(atPath: "\(rig.folder)/home/to").count == 2)
            }
        }
    }

    @Test func comparesAClash() async throws {
        try await withRig(["home/from/a.txt", "home/to/a.txt"]) { rig in
            try await clash(rig)
            rig.press("c", .option)
            guard case .compare = rig.app.panel else { return #expect(Bool(false), "no panel") }
            rig.press("esc")
            #expect(rig.app.panel == nil && rig.app.ghosts != nil)
        }
    }

    @Test func aPlanThatChangedSaysSo() async throws {
        try await withRig(["home/from/a.txt", "home/to/a.txt"]) { rig in
            try await clash(rig)
            rig.press("r", .option)
            try Data("other, and longer".utf8).write(to: URL(filePath: "\(rig.folder)/home/from/a.txt"))
            rig.press("return")
            try await rig.wait("the notice") { rig.notices.contains("ghost.allChanged") }
            #expect(rig.text("home/to/a.txt") == "home/to/a.txt")
        }
    }

    @Test func trashAndUndo() async throws {
        try await withRig(["home/a.txt"]) { rig in
            try await rig.select("a.txt")
            rig.app.run(.trash)
            try await rig.wait("the Trash") { rig.toast == "msg.trashed" }
            #expect(!rig.has("home/a.txt"))
            rig.app.go(to: .trashList)
            try await rig.wait("the list") { rig.app.tab.isTrash && rig.rows(.left) == ["a.txt"] }
            #expect(rig.app.trash.entries.count == 1)
            rig.app.run(.undo)
            try await rig.wait("undo \(rig.app.notices.map(\.message))", seconds: 2) { rig.toast == "msg.undone" }
            #expect(rig.text("home/a.txt") == "home/a.txt")
            try await rig.wait("an empty Trash") { rig.app.trash.isEmpty }
        }
    }

    @Test func deletingAsksFirst() async throws {
        try await withRig(["home/a.txt"]) { rig in
            try await rig.select("a.txt")
            rig.app.run(.deleteNow)
            #expect(rig.app.openAlert?.titleKey.hasPrefix("delete.title") == true)
            #expect(rig.app.openAlert?.enter.accessibilityIdentifier() == "common.cancel")
            #expect(rig.has("home/a.txt"))
        }
    }

    @Test func renames() async throws {
        try await withRig(["home/a.txt", "home/b.txt"]) { rig in
            try await rig.select("a.txt")
            for (name, why) in [(" ", "name.empty"), ("x/y", "name.slash"), ("..", "name.dots"), (String(repeating: "x", count: 256), "name.long")] {
                rig.app.run(.rename)
                rig.app.rename(try #require(rig.app.tab.renaming?.id), to: name, in: rig.app.tab)
                #expect(rig.app.tab.renaming?.refused?.key == why)
            }
            let id = try #require(rig.app.tab.renaming?.id)
            rig.app.rename(id, to: "b.txt", in: rig.app.tab)
            try await rig.wait("refusal") { rig.app.tab.renaming?.refused?.key == "name.taken" }
            rig.app.rename(id, to: "c.txt", in: rig.app.tab)
            try await rig.wait("the name") { rig.toast == "msg.renamed" }
            #expect(rig.has("home/c.txt") && !rig.has("home/a.txt"))
            #expect(rig.text("home/b.txt") == "home/b.txt")
        }
    }

    @Test func makesAndDuplicates() async throws {
        try await withRig(["home/a.txt"]) { rig in
            rig.app.run(.newFolder)
            try await rig.wait("a folder that waits for its name") { rig.app.tab.renaming != nil }
            let made = try #require(rig.app.tab.rows.first { $0.id == rig.app.tab.renaming?.id })
            #expect(made.kind == .folder)
            rig.app.tab.renaming = nil
            try await rig.select("a.txt")
            rig.app.run(.duplicate)
            try await rig.wait("the double") { rig.app.tab.selection.count == 1 && !rig.app.tab.selected.contains { $0.name == "a.txt" } }
            #expect(rig.text("home/\(rig.app.tab.selected[0].name)") == "home/a.txt")
        }
    }

    @Test func oneChangeAtATimeWhileAPlanIsOpen() async throws {
        try await withRig(["home/from/a.txt", "home/from/b.txt", "home/to/a.txt"]) { rig in
            try await clash(rig)
            rig.app.moveToTrash([rig.path("home/from/b.txt")])
            #expect(rig.toast == "msg.planOpen")
            #expect(rig.has("home/from/b.txt"))
        }
    }

    @Test func recentMovesPutBack() async throws {
        try await withRig(["home/a.txt"]) { rig in
            try await rig.select("a.txt")
            rig.app.run(.moveAcross)
            try await rig.wait("the move") { rig.toast == "msg.moved" }
            rig.app.run(.recentMoves)
            try await rig.wait("the list") { rig.app.moves.rows.count == 1 }
            rig.app.putBack(rig.app.moves.rows[0])
            try await rig.wait("ghost files") { rig.app.ghosts != nil }
            #expect(rig.app.ghosts?.ghost.folder == rig.world.testFiles.top(of: rig.path("home")))
            #expect(rig.has("home/Downloads/a.txt"))
            rig.press("return")
            try await rig.wait("the way back") { rig.has("home/a.txt") && rig.app.runs.isEmpty }
        }
    }

    @Test func quittingWaitsForWork() async throws {
        try await withRig(["home/big.bin"], facts: ["speed": 20]) { rig in
            #expect(rig.app.quit() == .now)
            try Data(count: 400).write(to: URL(filePath: "\(rig.folder)/home/big.bin"))
            // Another disk, for a copy on the same disk takes no time.
            try await rig.select("big.bin")
            rig.app.run(.copyAcross)
            try? await rig.wait("work", seconds: 1) { !rig.app.runs.isEmpty }
            if !rig.app.runs.isEmpty {
                #expect(rig.app.quit() == .later)
                #expect(rig.app.openAlert?.isAboutQuitting == true)
            }
            await rig.app.queue.cancelAll()
            try await rig.idle()
        }
    }
}

/// Panes, tabs, the bar, places and favorites, drops, facts from outside and the data files.
@Suite(.serialized)
final class WindowTests {
    @Test func startsOnHomeAndDownloads() async throws {
        try await withRig(["home/.hidden", "home/a.txt"]) { rig in
            #expect(rig.app.panes[.left]!.tab.folder == rig.path("home"))
            #expect(rig.app.panes[.right]!.tab.folder == rig.path("home/Downloads"))
            #expect(rig.rows(.left) == ["Applications", "Desktop", "Documents", "Downloads", "a.txt"])
            rig.app.run(.hiddenFiles)
            #expect(rig.rows(.left).contains(".hidden"))
            #expect(rig.app.places.count > 0)
            #expect(rig.has("config/places.json"))
        }
    }

    @Test func historyAndTabs() async throws {
        try await withRig(["home/one/two/a.txt"]) { rig in
            try await rig.go(.left, "home/one")
            try await rig.go(.left, "home/one/two")
            @MainActor func at(_ place: String) async throws {
                try await rig.wait("at \(place)") { rig.app.tab.folder == rig.path(place) && rig.app.tab.state == .ready }
            }
            rig.app.run(.back)
            try await at("home/one")
            rig.app.run(.forward)
            try await at("home/one/two")
            rig.app.run(.up)
            try await at("home/one")
            #expect(rig.app.tab.selected.map(\.name) == ["two"], "the folder it came from is selected")
            rig.app.run(.openNewTab)
            try await rig.wait("a tab") { rig.app.pane.tabs.count == 2 }
            rig.app.run(.previousTab)
            rig.app.run(.closeTab)
            #expect(rig.app.pane.tabs.count == 1)
            rig.app.run(.closeTab)
            #expect(rig.app.pane.tabs.count == 1, "the last tab stays")
            rig.app.run(.switchPane)
            #expect(rig.app.active == .right && rig.app.area == .right)
        }
    }

    /// US-3/AC16: a protected folder is not "no such folder", also when its path is typed.
    @Test(arguments: ["home/secret", "home/secret/", "home/secret/in", "home/link"])
    func protectedFolderInTheBar(_ place: String) async throws {
        try await withRig(["home/secret/in/x.txt"], facts: ["protected": ["$/home/secret"]]) { rig in
            try FileManager.default.createSymbolicLink(atPath: "\(rig.folder)/home/link", withDestinationPath: "\(rig.folder)/home/secret")
            let before = rig.app.tab.folder
            rig.app.openBar("\(rig.folder)/\(place)")
            rig.app.bar?.enter()
            try await rig.wait("the reason") { rig.app.notices.contains { $0.message.key == "msg.noAccess" } }
            #expect(rig.app.notices.first { $0.message.key == "msg.noAccess" }?.action == .openPrivacy)
            #expect(rig.app.tab.folder == before && rig.app.tab.state == .ready)
            #expect(rig.app.bar == nil)
        }
    }

    @Test func missingFolderInTheBar() async throws {
        try await withRig(["home/a.txt"]) { rig in
            rig.app.openBar("\(rig.folder)/home/none")
            rig.app.bar?.enter()
            try await rig.wait("the note") { rig.app.bar?.notes.first?.key == "one.noFolder" }
        }
    }

    @Test func filterAndCommandsInTheBar() async throws {
        try await withRig(["home/apple.txt", "home/pear.txt"]) { rig in
            rig.app.openBar("app")
            #expect(rig.rows(.left) == ["Applications", "apple.txt"])
            rig.app.bar?.enter()
            #expect(rig.app.bar == nil && rig.rows(.left).count == 2)
            rig.press("esc")
            #expect(rig.rows(.left).contains("pear.txt"))
            rig.app.openBar(">sidebar")
            #expect(rig.app.bar?.lines.isEmpty == false)
            rig.app.bar?.text = ">nothing is called so"
            #expect(rig.app.bar?.notes.map(\.key) == ["one.noCommand"])
            rig.app.bar?.text = rig.path("home/Doc").absolute
            try await rig.wait("the folder") { rig.app.bar?.lines.isEmpty == false }
            rig.app.bar?.enter()
            try await rig.wait("Documents") { rig.app.tab.folder == rig.path("home/Documents") }
        }
    }

    @Test func findsInFiles() async throws {
        let files = ["files": [["path": "$/home/Documents/x.txt", "text": "green ducks"], ["path": "$/home/a.txt", "text": "red"]]]
        try await withRig(["home/Documents/x.txt", "home/a.txt"], facts: ["search": files]) { rig in
            rig.app.openBar("ducks")
            rig.app.bar?.find("ducks", in: nil)
            try await rig.wait("an answer") { if case .answer = rig.app.bar?.results { true } else { false } }
            let hit = try #require(rig.app.bar?.lines.first { if case .hit = $0 { true } else { false } })
            rig.app.bar?.run(hit)
            try await rig.wait("the file") { rig.app.tab.selected.map(\.name) == ["x.txt"] }
            #expect(rig.app.bar == nil)
        }
    }

    @Test func placesAndFavoritesStay() async throws {
        let rig = try await Rig(["home/work/a.txt"])
        defer { rig.end() }
        let count = rig.app.places.count
        await rig.app.addPlace(rig.path("home/work"), at: 0)
        #expect(rig.app.places.count == count + 1 && rig.app.places[0].folder == rig.path("home/work"))
        await rig.app.addPlace(rig.path("home/work"))
        #expect(rig.app.places.count == count + 1, "a place is there once")
        rig.app.movePlace(rig.app.places[0].id, before: 2)
        #expect(rig.app.places[1].folder == rig.path("home/work"))
        await rig.app.addFavorite(rig.path("home/work"))
        let own = try #require(rig.app.favorites.first { $0.isOwn })
        #expect(own.folder == rig.path("home/work"))
        rig.app.set("folderSizes", .bool(false))
        rig.app.saveWindow()

        let again = try await Rig(in: rig.folder)
        #expect(again.app.places[1].folder == rig.path("home/work"))
        #expect(again.app.favorites.contains { $0.isOwn })
        #expect(!again.app.preferences.folderSizes)
        again.app.removeFavorite(own)
        again.app.removePlace(again.app.places[1])
        #expect(!again.app.favorites.contains { $0.isOwn } && again.app.places.count == count)
        again.stop()
    }

    @Test func dropsFollowTheKeys() async throws {
        try await withRig(["home/a.txt", "home/b.txt", "home/c.txt"]) { rig in
            let target = DropTarget.folder(rig.path("home/Downloads"))
            await rig.app.receive(DropPayload(files: [rig.path("home/a.txt")]), onto: target)
            try await rig.wait("a move") { rig.toast == "msg.moved" }
            #expect(!rig.has("home/a.txt"))
            await rig.app.receive(DropPayload(files: [rig.path("home/b.txt")]), onto: target, key: .option)
            try await rig.wait("a copy") { rig.toast == "msg.copied" }
            #expect(rig.has("home/b.txt") && rig.has("home/Downloads/b.txt"))
            await rig.app.receive(DropPayload(files: [rig.path("home/c.txt")], from: .other, app: "Mail"), onto: .folder(.trashList))
            #expect(rig.toast == "trash.noNew" && rig.has("home/c.txt"))
            await rig.app.receive(DropPayload(hasAddress: true), onto: target)
            #expect(rig.toast == "msg.notAFile")
            await rig.app.receive(DropPayload(files: [rig.path("home/c.txt")]), onto: .line(.places(0)))
            #expect(rig.has("home/c.txt"))
        }
    }

    private struct Attachment: Promise {
        var names: [String]
        var comes = true
        func deliver(into folder: URL) async throws {
            if !comes { throw CocoaError(.fileNoSuchFile) }
            try Data("mail".utf8).write(to: folder.appending(path: names[0]))
        }
    }

    @Test func takesWhatAnotherAppMakes() async throws {
        try await withRig { rig in
            let target = DropTarget.folder(rig.path("home/Documents"))
            await rig.app.receive(DropPayload(promises: [Attachment(names: ["m.txt"])], from: .other, app: "Mail"), onto: target)
            try await rig.wait("the file") { rig.has("home/Documents/m.txt") || rig.app.ghosts != nil }
            if rig.app.ghosts != nil { rig.press("return") }
            try await rig.wait("the file") { rig.text("home/Documents/m.txt") == "mail" }
            try await rig.idle()
            await rig.app.receive(
                DropPayload(promises: [Attachment(names: ["n.txt"], comes: false)], from: .other, app: "Mail"), onto: target)
            #expect(rig.notices.contains("msg.nothingArrived"))
        }
    }

    @Test func followsOtherPrograms() async throws {
        try await withRig(["home/a.txt"]) { rig in
            try Data().write(to: URL(filePath: "\(rig.folder)/home/new.txt"))
            try await rig.wait("the new row") { rig.rows(.left).contains("new.txt") }
            try FileManager.default.removeItem(atPath: "\(rig.folder)/home/a.txt")
            try await rig.wait("the row away") { !rig.rows(.left).contains("a.txt") }
        }
    }

    /// A folder that changes all the time must not keep the user in it.
    @Test func opensWhileTheOldFolderChanges() async throws {
        try await withRig(["home/one/a.txt"]) { rig in
            for number in 0..<20 {
                rig.app.reload(rig.app.tab)
                rig.app.go(to: rig.path(number % 2 == 0 ? "home/one" : "home"), in: .left)
                rig.app.reload(rig.app.tab)
                Task { await rig.app.reload(where: [rig.world.testFiles.top(of: rig.path("home")), rig.world.testFiles.top(of: rig.path("home/one"))]) }
                let wanted = number % 2 == 0 ? "a.txt" : "one"
                try await rig.wait("folder \(number)", seconds: 2) { rig.rows(.left).contains(wanted) }
            }
        }
    }

    @Test func followsTheFacts() async throws {
        let cloud: [String: Any] = ["name": "Proton Drive", "folder": "$/home/proton", "available": true]
        try await withRig(["home/proton/x.txt"], facts: ["cloud": [cloud]]) { rig in
            #expect(rig.app.clouds.map(\.name) == ["Proton Drive"])
            try rig.use(["cloud": [], "timeZone": "Asia/Tokyo"])
            try await rig.wait("the new facts") { rig.app.clouds.isEmpty && rig.app.texts.timeZone.identifier == "Asia/Tokyo" }
        }
    }

    @Test func aBrokenFileIsKeptAndNamed() async throws {
        let rig = try await Rig()
        defer { rig.end() }
        rig.stop()
        try Data("{ no".utf8).write(to: URL(filePath: "\(rig.folder)/config/places.json"))
        let again = try await Rig(in: rig.folder)
        defer { again.stop() }
        #expect(!again.notices.isEmpty)
        let names = try FileManager.default.subpathsOfDirectory(atPath: "\(rig.folder)/config")
        #expect(names.contains { $0.contains("places") && $0 != "places.json" }, "the broken file is still there: \(names)")
    }

    @Test func areasAndEsc() async throws {
        try await withRig(["home/a.txt"]) { rig in
            rig.app.run(.nextArea)
            #expect(rig.app.area == .right)
            rig.app.run(.previousArea)
            // Between the sidebar and the panes stand the boat and the Trash (NAVIGATION 5).
            for area in [Area.trash, .boat, .sidebar] {
                rig.app.run(.previousArea)
                #expect(rig.app.area == area)
            }
            rig.press("down")
            // The only line here is the start disk; the next thing below it is the Trash.
            #expect(rig.app.area == .trash && rig.app.showsHand)
            rig.press("esc")
            #expect(rig.app.area == .left)
            rig.app.run(.selectAll)
            #expect(rig.app.tab.selection.count == rig.app.tab.rows.count)
            rig.press("esc")
            #expect(rig.app.tab.selection.isEmpty)
            rig.app.run(.sidebar)
            rig.app.run(.placesRow)
            #expect(!rig.app.window.showsSidebar && !rig.app.window.showsPlaces)
            rig.app.run(.queue)
            #expect(rig.app.panel == .queue)
        }
    }

    @Test func sortsAndCountsFolders() async throws {
        try await withRig(["home/big/x.bin", "home/a.txt"]) { rig in
            try Data(count: 5_000).write(to: URL(filePath: "\(rig.folder)/home/big/x.bin"))
            #expect(rig.app.preferences.folderSizes)
            try await rig.wait("the size", seconds: 3) { rig.app.tab.sizes.values.contains { $0 >= 5_000 } }
            rig.app.sort(by: .size)
            let first = rig.rows(.left)
            rig.app.run(.reverseSort)
            #expect(rig.rows(.left) != first)
            rig.app.run(.folderSizes)
            #expect(rig.app.tab.sizes.isEmpty)
        }
    }
}
