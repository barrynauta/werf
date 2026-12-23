// Werf trial app (phase 0). Throwaway: it answers the open tests of ARCHITECTURE.md 9.2, it is not the start of Werf.
// It uses made-up files in ~/Werf-trial only. The log holds kinds of data, never the names or contents of files dropped on it.
import AppKit
import Quartz
import UniformTypeIdentifiers

let fm = FileManager.default
let base = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Werf-trial")
let source = base.appendingPathComponent("source"), received = base.appendingPathComponent("received")
let logFile = base.appendingPathComponent("log.jsonl")

func log(_ test: String, _ values: [String: Any]) {
    var v = values
    v["test"] = test
    v["time"] = ISO8601DateFormatter().string(from: Date())
    guard let d = try? JSONSerialization.data(withJSONObject: v, options: [.sortedKeys]) else { return }
    if !fm.fileExists(atPath: logFile.path) { fm.createFile(atPath: logFile.path, contents: nil, attributes: [.posixPermissions: 0o600]) }
    if let h = try? FileHandle(forWritingTo: logFile) {
        h.seekToEndOfFile()
        h.write(d + Data("\n".utf8))
        try? h.close()
    }
    let line = values.keys.sorted().map { "\($0): \(values[$0]!)" }.joined(separator: ", ")
    DispatchQueue.main.async { ui?.say("\(test)  \(line)") }
}

func makeFiles() {
    for d in [base, source, received] { try? fm.createDirectory(at: d, withIntermediateDirectories: true) }
    for n in ["one.txt", "two.txt", "three.txt"] {
        let u = source.appendingPathComponent(n)
        if !fm.fileExists(atPath: u.path) { try? Data("Made-up text for the Werf trial.\n".utf8).write(to: u) }
    }
}

// MARK: an online only file, made in Dropbox by this app

let cloudFile = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/CloudStorage/Dropbox/werf-trial/online-only.txt")
func dataless(_ u: URL) -> Bool { var s = stat(); return lstat(u.path, &s) == 0 && s.st_flags & 0x40000000 != 0 }

/// Makes a made-up file of 3 MB, waits for the upload and removes the download.
func makeOnlineOnly() {
    DispatchQueue.global().async {
        let root = cloudFile.deletingLastPathComponent()
        guard fm.fileExists(atPath: root.deletingLastPathComponent().path) else { return log("online only file", ["ready": "no Dropbox"]) }
        try? fm.createDirectory(at: root, withIntermediateDirectories: true)
        if !fm.fileExists(atPath: cloudFile.path) { try? Data((0..<3_000_000).map { _ in UInt8.random(in: 97...122) }).write(to: cloudFile) }
        for _ in 0..<60 {
            var u = cloudFile
            u.removeAllCachedResourceValues()
            if (try? u.resourceValues(forKeys: [.ubiquitousItemIsUploadedKey]))?.ubiquitousItemIsUploaded == true { break }
            usleep(500_000)
        }
        if !dataless(cloudFile) { try? fm.evictUbiquitousItem(at: cloudFile) }
        sleep(1)
        log("online only file", ["ready": dataless(cloudFile) ? "yes" : "no"])
    }
}

func quarantined(_ u: URL) -> Bool { getxattr(u.path, "com.apple.quarantine", nil, 0, 0, 0) >= 0 }

// MARK: protected places

// Finder's list of favorites: refused without Full Disk Access, readable with it.
let guarded = NSHomeDirectory() + "/Library/Application Support/com.apple.sharedfilelist/com.apple.LSSharedFileList.FavoriteItems.sfl4"

/// Only opens the file; nothing in it is read here.
func canOpenProtected() -> Bool {
    let fd = open(guarded, O_RDONLY)
    if fd >= 0 { close(fd) }
    return fd >= 0
}

/// Starts this program again as a child, and asks the child the same question.
func childCanOpen(disclaim: Bool) -> String {
    var attr: posix_spawnattr_t?
    posix_spawnattr_init(&attr)
    defer { posix_spawnattr_destroy(&attr) }
    if disclaim {
        typealias F = @convention(c) (UnsafeMutablePointer<posix_spawnattr_t?>, Int32) -> Int32
        guard let s = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "responsibility_spawnattrs_setdisclaim") else { return "call not found" }
        if unsafeBitCast(s, to: F.self)(&attr, 1) != 0 { return "call refused" }
    }
    let args = ["/bin/sh", "-c", "/bin/cat \"$0\" >/dev/null 2>&1", guarded]
    var argv: [UnsafeMutablePointer<CChar>?] = args.map { strdup($0) } + [nil]
    defer { argv.forEach { free($0) } }
    var pid: pid_t = 0
    guard posix_spawn(&pid, "/bin/sh", nil, &attr, &argv, environ) == 0 else { return "start failed" }
    var st: Int32 = 0
    waitpid(pid, &st, 0)
    return st == 0 ? "yes" : "no"
}

func protectedTest() {
    log("full disk access", ["app": canOpenProtected() ? "yes" : "no", "program in a terminal": childCanOpen(disclaim: false), "program with own rights (A3)": childCanOpen(disclaim: true)])
}

// MARK: Finder's favorites

func favoritesTest() {
    let u = URL(fileURLWithPath: NSHomeDirectory() + "/Library/Application Support/com.apple.sharedfilelist/com.apple.LSSharedFileList.FavoriteItems.sfl4")
    do {
        let d = try Data(contentsOf: u)
        let o = try NSKeyedUnarchiver.unarchivedObject(ofClasses: [NSDictionary.self, NSArray.self, NSString.self, NSNumber.self, NSData.self, NSUUID.self, NSURL.self, NSDate.self, NSNull.self], from: d) as? [String: Any]
        let items = o?["items"] as? [[String: Any]] ?? []
        let ok = items.filter {
            var stale = false
            guard let b = $0["Bookmark"] as? Data else { return false }
            return (try? URL(resolvingBookmarkData: b, options: [.withoutUI, .withoutMounting], relativeTo: nil, bookmarkDataIsStale: &stale)) != nil
        }
        log("favorites", ["read": "yes", "items": items.count, "resolved": ok.count])
    } catch {
        log("favorites", ["read": "no", "reason": (error as NSError).code])
    }
}

// MARK: views

/// A row that can be dragged out: files as they are, or a promise that is kept after two seconds.
final class DragRow: NSView, NSDraggingSource, NSFilePromiseProviderDelegate {
    let title: String, files: [URL], promise: Bool, copyOnly: Bool
    init(_ t: String, _ f: [URL], promise: Bool = false, copyOnly: Bool = false) {
        title = t; files = f; self.promise = promise; self.copyOnly = copyOnly
        super.init(frame: NSRect(x: 0, y: 0, width: 330, height: 38))
        setAccessibilityLabel(t)
    }
    required init?(coder: NSCoder) { nil }
    override var intrinsicContentSize: NSSize { NSSize(width: 330, height: 38) }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func draw(_ r: NSRect) {
        NSColor.controlAccentColor.withAlphaComponent(0.18).setFill()
        NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 2), xRadius: 8, yRadius: 8).fill()
        title.draw(at: NSPoint(x: 12, y: 11), withAttributes: [.font: NSFont.systemFont(ofSize: 13), .foregroundColor: NSColor.labelColor])
    }
    override func mouseDragged(with e: NSEvent) {
        makeFiles()
        startedOnline = files == [cloudFile] && dataless(cloudFile)
        let items = files.enumerated().map { i, u -> NSDraggingItem in
            let w: NSPasteboardWriting = promise ? NSFilePromiseProvider(fileType: UTType.plainText.identifier, delegate: self) : u as NSURL
            let d = NSDraggingItem(pasteboardWriter: w)
            d.setDraggingFrame(NSRect(x: 10 + i * 6, y: 4 - i * 4, width: 32, height: 32), contents: NSWorkspace.shared.icon(for: .plainText))
            return d
        }
        beginDraggingSession(with: items, event: e, source: self)
    }
    func draggingSession(_ s: NSDraggingSession, sourceOperationMaskFor c: NSDraggingContext) -> NSDragOperation { copyOnly || promise ? .copy : [.copy, .move] }
    func draggingSession(_ s: NSDraggingSession, endedAt p: NSPoint, operation op: NSDragOperation) {
        let front = NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? "?"
        let was = files.map { $0 == cloudFile && startedOnline }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [self] in
            let still = files.filter { fm.fileExists(atPath: $0.path) }.count
            log("drag out", ["row": title, "reported": name(op), "original still there": "\(still) of \(files.count)", "front app after": front])
            if was == [true] {
                log("online only file dragged", ["reported": name(op), "still online only after 3 s": dataless(cloudFile)])
                makeOnlineOnly()
            }
            makeFiles()
        }
    }
    private var startedOnline = false
    func filePromiseProvider(_ p: NSFilePromiseProvider, fileNameForType t: String) -> String { "promised.txt" }
    func filePromiseProvider(_ p: NSFilePromiseProvider, writePromiseTo u: URL, completionHandler done: @escaping (Error?) -> Void) {
        log("promise asked", ["row": title])
        Thread.sleep(forTimeInterval: 2)
        do { try Data("Made-up text that came late.\n".utf8).write(to: u); done(nil) } catch { done(error) }
    }
    static let queue: OperationQueue = { let q = OperationQueue(); q.maxConcurrentOperationCount = 1; return q }()
    func operationQueue(for p: NSFilePromiseProvider) -> OperationQueue { DragRow.queue }
}

func name(_ o: NSDragOperation) -> String {
    if o.isEmpty { return "nothing" }
    return [(NSDragOperation.copy, "copy"), (.move, "move"), (.link, "link"), (.generic, "generic"), (.delete, "delete")].filter { o.contains($0.0) }.map { $0.1 }.joined(separator: "+")
}

/// Shows what another application offers. A real file is only looked at, never copied or moved.
final class DropZone: NSView {
    override init(frame: NSRect) {
        super.init(frame: frame)
        registerForDraggedTypes(NSFilePromiseReceiver.readableDraggedTypes.map { NSPasteboard.PasteboardType($0) } + [.fileURL, .URL, .tiff, .png, .string])
    }
    required init?(coder: NSCoder) { nil }
    override func draw(_ r: NSRect) {
        let p = NSBezierPath(roundedRect: bounds.insetBy(dx: 2, dy: 2), xRadius: 10, yRadius: 10)
        p.setLineDash([6, 4], count: 2, phase: 0)
        NSColor.controlAccentColor.setStroke()
        p.stroke()
        "Drop here: from Finder, a mail, a browser".draw(at: NSPoint(x: 16, y: bounds.midY - 8), withAttributes: [.font: NSFont.systemFont(ofSize: 13), .foregroundColor: NSColor.labelColor])
    }
    override func draggingEntered(_ s: NSDraggingInfo) -> NSDragOperation { .copy }
    override func performDragOperation(_ s: NSDraggingInfo) -> Bool {
        let pb = s.draggingPasteboard
        let types = (pb.types ?? []).map(\.rawValue)
        let urls = pb.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true])?.count ?? 0
        let promises = pb.readObjects(forClasses: [NSFilePromiseReceiver.self]) as? [NSFilePromiseReceiver] ?? []
        log("drag in", ["files": urls, "promises": promises.count, "offered": name(s.draggingSourceOperationMask),
                        "Finder types": types.filter { $0.contains("finder") }.joined(separator: " "), "types": types.joined(separator: " "),
                        "front app": NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? "?", "from this app": s.draggingSource != nil])
        if urls == 0 {
            makeFiles()
            for p in promises {
                p.receivePromisedFiles(atDestination: received, options: [:], operationQueue: DragRow.queue) { u, e in
                    log("promise received", ["arrived": e == nil && fm.fileExists(atPath: u.path), "extension": u.pathExtension, "download mark": quarantined(u), "error": e.map { ($0 as NSError).code } ?? 0])
                }
            }
        }
        return true
    }
}

final class UI: NSObject, NSApplicationDelegate, NSWindowDelegate {
    var window: NSWindow!
    let text = NSTextView()
    let quiet: Bool
    var ql: QLPreviewView?
    init(quiet: Bool) { self.quiet = quiet }

    func say(_ s: String) {
        text.textStorage?.append(NSAttributedString(string: s + "\n\n", attributes: [.font: NSFont.monospacedSystemFont(ofSize: 11, weight: .regular), .foregroundColor: NSColor.labelColor]))
        text.scrollToEndOfDocument(nil)
    }
    func label(_ s: String, bold: Bool = false) -> NSTextField {
        let l = NSTextField(wrappingLabelWithString: s)
        l.font = bold ? .boldSystemFont(ofSize: 13) : .systemFont(ofSize: 12)
        l.preferredMaxLayoutWidth = 330
        return l
    }
    func applicationDidFinishLaunching(_ n: Notification) {
        makeFiles()
        let f = ["one.txt", "two.txt", "three.txt"].map { source.appendingPathComponent($0) }
        let drop = DropZone(frame: .zero)
        let run = NSButton(title: "Run", target: self, action: #selector(runPressed))
        let access = NSButton(title: "Check the access of this app", target: self, action: #selector(accessPressed))
        let left = NSStackView(views: [
            label("1. Drag each row to a folder in Finder, a new mail and a browser upload", bold: true),
            DragRow("One file", [f[0]]), DragRow("Three files", f), DragRow("One file, copy only", [f[1]], copyOnly: true), DragRow("Arrives after 2 seconds", [f[2]], promise: true), DragRow("Online only file", [cloudFile], copyOnly: true),
            label("2. Drag into this box", bold: true), drop,
            label("3. Press Enter once, and click Run once", bold: true), run,
            label("4. Full Disk Access", bold: true), access,
            label("Only made-up files in ~/Werf-trial are used. What you drop is looked at, never moved."),
        ])
        left.orientation = .vertical
        left.alignment = .leading
        left.spacing = 8
        left.edgeInsets = NSEdgeInsets(top: 14, left: 14, bottom: 14, right: 14)
        drop.widthAnchor.constraint(equalToConstant: 330).isActive = true
        drop.heightAnchor.constraint(equalToConstant: 90).isActive = true
        let scroll = NSScrollView()
        scroll.documentView = text
        scroll.hasVerticalScroller = true
        text.isEditable = false
        text.frame = NSRect(x: 0, y: 0, width: 520, height: 600)
        text.isVerticallyResizable = true
        text.maxSize = NSSize(width: 10_000, height: 1_000_000)
        text.textContainer?.widthTracksTextView = true
        text.autoresizingMask = [.width]
        scroll.widthAnchor.constraint(greaterThanOrEqualToConstant: 480).isActive = true
        say("What the tests show appears here.")
        let all = NSStackView(views: [left, scroll])
        all.alignment = .top
        window = NSWindow(contentRect: NSRect(x: 80, y: 120, width: 900, height: 660), styleMask: [.titled, .closable, .resizable, .miniaturizable], backing: .buffered, defer: false)
        window.title = "Werf trial"
        window.contentView = all
        scroll.heightAnchor.constraint(equalTo: all.heightAnchor).isActive = true
        window.isReleasedWhenClosed = false
        window.delegate = self
        NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown]) { e in
            if e.type == .keyDown && e.keyCode != 36 { return e }
            log(e.type == .keyDown ? "enter" : "click", UI.mark(e))
            return e.type == .keyDown ? nil : e
        }
        if quiet { window.orderBack(nil); auto() } else { makeOnlineOnly(); accessPressed();  window.makeKeyAndOrderFront(nil); NSApp.activate() }
    }
    /// What macOS says about where a key press or click comes from. A real one has process 0.
    static func mark(_ e: NSEvent?) -> [String: Any] {
        guard let c = e?.cgEvent else { return ["event": "none"] }
        return ["sent by process": c.getIntegerValueField(.eventSourceUnixProcessID) == 0 ? "none (real)" : "another program", "state": c.getIntegerValueField(.eventSourceStateID)]
    }
    @objc func runPressed() {
        let t = NSApp.currentEvent?.type
        let real = t == .leftMouseDown || t == .leftMouseUp || t == .keyDown
        log("run pressed", ["with a click or key behind it": real].merging(real ? UI.mark(NSApp.currentEvent) : [:]) { a, _ in a })
    }
    @objc func accessPressed() { protectedTest(); favoritesTest() }

    /// Tests without a person: access, favorites, and previews that point to a local test server.
    func auto() {
        log("ready", ["pid": ProcessInfo.processInfo.processIdentifier])
        protectedTest()
        favoritesTest()
        let q = QLPreviewView(frame: NSRect(x: 0, y: 0, width: 300, height: 300), style: .normal)!
        window.contentView?.addSubview(q)
        ql = q
        let files = ["page.html", "mail.eml"].map { base.appendingPathComponent("preview/" + $0) }.filter { fm.fileExists(atPath: $0.path) }
        for (i, u) in files.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 5) {
                q.previewItem = u as NSURL
                log("preview shown", ["file": u.lastPathComponent])
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 20) { NSApp.terminate(nil) }
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ a: NSApplication) -> Bool { true }
}

var ui: UI?
let app = NSApplication.shared
app.setActivationPolicy(.regular)
ui = UI(quiet: CommandLine.arguments.contains("--auto"))
app.delegate = ui
app.run()
