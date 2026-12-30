import AppKit
import Foundation
import Testing
import WerfCore

@testable import WerfTest

/// Run 5h: what a dot means (US-41), and the icon of a link into a folder that macOS asks about (D39).
@Suite(.serialized)
final class TipAndIconTests {
    private func move(_ list: ListView, to row: Int) {
        let rect = list.convert(list.rect(row), to: nil)
        let event = NSEvent.mouseEvent(
            with: .mouseMoved, location: NSPoint(x: rect.midX, y: rect.midY), modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil,
            eventNumber: 0, clickCount: 0, pressure: 0)!
        list.mouseMoved(with: event)
    }

    @Test("US-41/AC16: the tooltip of a row says what its dot means, and only while it is there")
    func dot() async throws {
        try await withRig(["home/a.txt", "home/b.txt"]) { rig in
            let list = ListView(rig.app, .left)
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 600, height: 300), styleMask: [.borderless], backing: .buffered, defer: true)
            window.isReleasedWhenClosed = false
            let scroll = NSScrollView(frame: NSRect(x: 0, y: 0, width: 600, height: 300))
            scroll.documentView = list
            window.contentView?.addSubview(scroll)
            list.update()
            let tab = rig.app.panes[.left]!.tab
            let row = try #require(tab.rows.firstIndex { $0.name == "a.txt" })
            try await rig.wait("the rows") { list.inView.count == tab.rows.count }
            move(list, to: row)
            #expect(list.toolTip?.hasPrefix("a.txt\n") == true)
            var marks = TabMarks()
            marks.visit.names = ["a.txt"]
            marks.since = rig.app.now
            tab.marks = marks
            #expect(list.tip?.hasPrefix("Changed since your last visit\na.txt\n") == true)
            marks.now["a.txt"] = TabMarks.clock + 60
            tab.marks = marks
            #expect(list.tip?.hasPrefix("Changing now\na.txt\n") == true)
            marks.byClaude = true
            tab.marks = marks
            #expect(list.tip?.hasPrefix("Changing now, Claude is writing\n") == true)
            tab.marks = TabMarks()
            #expect(list.tip?.hasPrefix("a.txt\n") == true)
        }
    }

    @Test("A new size of a view keeps the tracking of macOS for its tooltip")
    func tracking() {
        let button = TextPress(frame: NSRect(x: 0, y: 0, width: 40, height: 20))
        button.toolTip = "x"
        let ofMacOS = button.trackingAreas.count
        #expect(ofMacOS > 0)
        button.updateTrackingAreas()
        button.updateTrackingAreas()
        #expect(button.trackingAreas.count == ofMacOS + 1)
    }

    @Test("A link straight to an asked folder is known by name; one to something in it is not")
    func link() async throws {
        try await withRig(["home/Documents/in/", "home/mine/"]) { rig in
            let home = rig.path("home")
            for (name, target) in [("whole", home.absolute + "/Documents"), ("short", "Documents"), ("deep", "Documents/in"), ("free", "mine")] {
                try FileManager.default.createSymbolicLink(atPath: home.appending(name).absolute, withDestinationPath: target)
            }
            let asked = AskedFolders(isAsking: true, home: home, mounts: [], clouds: [])
            #expect(["whole", "short", "deep", "free", "mine"].map { asked.leadsToAsked(home.appending($0)) } == [true, true, false, false, false])
            #expect(["whole", "short", "deep", "free", "mine"].map { asked.mayFollow(home.appending($0)) } == [false, false, false, true, true])
        }
    }
}
