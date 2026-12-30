import AppKit
import WerfCore
import WerfSystem

/// Sees every key and click first, for one area has the keyboard (P7).
class WerfApplication: NSApplication {
    override func sendEvent(_ event: NSEvent) {
        Presses.during(event) {
            let director = delegate as? Director
            if event.type == .keyDown, director?.take(event) == true { return }
            if event.type == .leftMouseDown || event.type == .rightMouseDown { director?.willClick(event) }
            if event.type == .keyUp || event.type == .flagsChanged { director?.didRelease(event) }
            super.sendEvent(event)
        }
    }
}

/// Starts and ends Werf.
final class Director: NSObject, NSApplicationDelegate {
    private let app: AppModel
    private var window: MainWindow?
    private var menu: MainMenu?
    private var mayEnd = false
    private var isLoggingOut = false
    private let lock: StateLock
    #if WERF_TEST
    private var driver: TestDriver?
    #endif

    init(_ app: AppModel, _ lock: StateLock) {
        self.app = app
        self.lock = lock
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // How long the pointer rests before a tooltip shows, in milliseconds. A value of the user's own goes first.
        UserDefaults.standard.register(defaults: ["NSInitialToolTipDelay": 400])
        app.start()
        let window = MainWindow(app)
        self.window = window
        app.mainWindow = window
        menu = MainMenu(app)
        app.onQuit = { [weak self] in self?.end() }
        app.onQuitCancelled = { [weak self] in
            guard let self, isLoggingOut else { return }
            isLoggingOut = false
            NSApp.reply(toApplicationShouldTerminate: false)
        }
        #if WERF_TEST
        driver = TestDriver(app)
        #endif
        window.show()
    }

    /// Who goes to another app lets go of the key without Werf hearing it (US-40/AC8).
    func applicationWillResignActive(_ notification: Notification) { app.letGo() }

    func didRelease(_ event: NSEvent) { app.releaseLens(event) }

    /// A click in the Dock brings the window back.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        window?.show()
        return false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool { true }

    func applicationDidBecomeActive(_ notification: Notification) { app.lower.isAppInFront = true }
    func applicationDidResignActive(_ notification: Notification) { app.lower.isAppInFront = false }

    // MARK: Keys

    func take(_ event: NSEvent) -> Bool {
        if app.recording != nil {
            app.takeRecorded(event)
            return true
        }
        if app.openAlert != nil { return app.takeInAlert(event) }
        guard let key = NSApp.keyWindow, let window, key.attachedSheet == nil else { return false }
        if key.accessibilityIdentifier() == "quicklook" {
            if let text = key.firstResponder as? ReadText, text.selectedRange().length > 0, Shortcut(event) == Shortcut("c", .command) {
                text.copyText()
                return true
            }
            return app.take(event)
        }
        if key === window.settings, app.settingsTab == .plugins, !app.isEditingText { return app.takeInPlugins(event) }
        guard key === window else { return false }
        window.settle()
        defer { window.settle() }
        if window.root.bar.take(event) { return true }
        if app.isEditingText { return takeInText(event) }
        if let isUsed = app.takeInTerminal(event) { return isUsed }
        // A key that means nothing here makes no sound; those with Cmd may belong to macOS.
        return app.take(event) || !event.modifierFlags.contains(.command)
    }

    private static let textKeys: [Shortcut: Command] = [
        Shortcut("z", .command): .undo, Shortcut("x", .command): .cut, Shortcut("c", .command): .copy,
        Shortcut("v", .command): .paste, Shortcut("a", .command): .selectAll,
    ]
    private static let ofMacOS: Set<Shortcut> = [
        Shortcut("q", .command), Shortcut("h", .command), Shortcut("m", .command), Shortcut("h", [.command, .option]),
        Shortcut("f", [.command, .control]),
    ]

    /// While a text is typed all keys belong to it, except those of macOS.
    private func takeInText(_ event: NSEvent) -> Bool {
        guard let key = Shortcut(event) else { return false }
        if app.panel != nil, app.bar == nil, app.tab.renaming == nil {
            // The field for a new tag takes its own Return; the panel stays open for the next one.
            if app.panel == .tags, key == Shortcut("return") { return false }
            // The filter of a panel is one line, so these are for the panel.
            if [Shortcut("esc"), Shortcut("up"), Shortcut("down"), Shortcut("return"), Shortcut("tab"), Shortcut("tab", .shift)]
                .contains(key)
            {
                NSApp.keyWindow?.makeFirstResponder(nil)
                return app.take(event)
            }
        }
        guard event.modifierFlags.contains(.command) else { return false }
        if Self.ofMacOS.contains(key) { return false }
        if let action = Self.textKeys[key]?.textAction {
            NSApp.sendAction(action, to: nil, from: nil)
        } else if key == Shortcut("z", [.command, .shift]) {
            NSApp.sendAction(Selector(("redo:")), to: nil, from: nil)
        } else {
            NSApp.keyWindow?.firstResponder?.keyDown(with: event)
        }
        return true
    }

    func willClick(_ event: NSEvent) {
        guard let window, event.window === window, window.attachedSheet == nil else { return }
        window.willClick(event)
    }

    // MARK: The end (6.11)

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if mayEnd { return .terminateNow }
        let reason = NSAppleEventManager.shared().currentAppleEvent?.attributeDescriptor(forKeyword: AEKeyword(kAEQuitReason))
        return askToEnd(isLogOut: reason != nil)
    }

    func askToEnd(isLogOut: Bool) -> NSApplication.TerminateReply {
        if app.quit() == .now { Task { end() } }
        isLoggingOut = isLogOut
        return isLogOut ? .terminateLater : .terminateCancel
    }

    private func end() {
        guard !mayEnd else { return }
        mayEnd = true
        Task {
            await app.prepareEnd()
            #if WERF_TEST
            (app.world as? TestWorld)?.witness.note("ended")
            #endif
            // All that Werf remembers is in its own files.
            if let id = Bundle.main.bundleIdentifier { UserDefaults.standard.removePersistentDomain(forName: id) }
            if isLoggingOut {
                NSApp.reply(toApplicationShouldTerminate: true)
            } else {
                RunLoop.main.perform(inModes: [.common]) { MainActor.assumeIsolated { NSApp.terminate(nil) } }
            }
        }
    }
}
