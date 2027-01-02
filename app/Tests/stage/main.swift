// WerfTest with the driver of Tests/drive inside the same process:
//   werf-stage --test-folder <folder> <texts.json> < steps
// It takes the same steps, but asks the windows themselves and hands them the events. So it needs no
// open screen and no right of macOS. It does not prove what macOS
// itself does with the elements, the keys and a drag: for that is Tests/drive.
import AppKit
import WerfCore
import WerfSystem

/// Behind a locked screen no app is in front and often no window is key; then the front window counts as key.
/// A window that says it is key goes first, for macOS does not always bring a new one of such an app to the front.
final class StageApplication: WerfApplication {
    override var keyWindow: NSWindow? {
        let open = orderedWindows.filter { $0.isVisible && $0.canBecomeKey }
        guard let front = open.first(where: \.isKeyWindow) ?? open.first else { return nil }
        return front.attachedSheet ?? front
    }
    override var isActive: Bool { true }

    /// AppKit gives keys to the window that is really key, and there is none.
    override func sendEvent(_ event: NSEvent) {
        guard event.type == .keyDown || event.type == .keyUp else { return super.sendEvent(event) }
        Presses.during(event) {
            if event.type == .keyDown, (delegate as? Director)?.take(event) == true { return }
            if event.type == .keyUp { (delegate as? Director)?.didRelease(event) }
            if event.modifierFlags.contains(.command), event.type == .keyDown {
                if keyWindow?.performKeyEquivalent(with: event) == true || mainMenu?.performKeyEquivalent(with: event) == true { return }
            }
            keyWindow?.sendEvent(event)
        }
    }
}

let arguments = CommandLine.arguments
guard arguments.count == 4, arguments[1] == "--test-folder" else {
    print("usage: werf-stage --test-folder <folder> <texts.json> < steps")
    exit(2)
}
setvbuf(stdout, nil, _IOLBF, 0)
let program = StageApplication.shared
// Somebody may be working at this Mac. An app like this never gets the keyboard, and its windows are not
// seen and let the pointer through.
program.setActivationPolicy(.prohibited)
_ = NotificationCenter.default.addObserver(forName: NSWindow.didUpdateNotification, object: nil, queue: nil) { note in
    guard let window = note.object as? NSWindow else { return }
    MainActor.assumeIsolated {
        if window.alphaValue != 0 { window.alphaValue = 0 }
        if !window.ignoresMouseEvents { window.ignoresMouseEvents = true }
    }
}
// The helper and the files of the bundle, which run.py puts together.
let parts = ProcessInfo.processInfo.environment
if let helper = parts["WERF_STAGE_HELPER"], let resources = parts["WERF_STAGE_RESOURCES"] {
    TestWorld.parts = (helper, URL(filePath: resources))
    Theme.resources = URL(filePath: resources)
}
MainWindow.fitsScreen = false
let world = try TestWorld(folder: arguments[2])
let texts = Texts(try JSONDecoder().decode([String: String].self, from: Data(contentsOf: URL(filePath: arguments[3]))))
let model = try AppModel(world: world, texts: texts)
let director = Director(model, try StateLock(world.stateFolder, isExclusive: true))
program.delegate = director
// What the user copied stays as it is.
Clipboard.board = NSPasteboard(name: .init("werf-stage-\(getpid())"))
// SwiftUI makes its elements only when a screen reader asks for them.
program.accessibilitySetValue(true, forAttribute: .init(rawValue: "AXEnhancedUserInterface"))
StageDrag.install()
// macOS has one Quick Look window for all apps: when another one opens it, this one closes. Several stages run at
// the same time, and somebody may use Quick Look at this Mac, so a stage does not listen to the others.
if let kind = NSClassFromString("QLPreviewPanelController"),
    let method = class_getInstanceMethod(kind, NSSelectorFromString("sharedPreviewPanelWillOpen:"))
{
    let ignore: @convention(block) (AnyObject, AnyObject?) -> Void = { _, _ in }
    method_setImplementation(method, imp_implementationWithBlock(ignore))
} else {
    FileHandle.standardError.write(Data("Quick Look of other apps can close the one of this stage\n".utf8))
}
let steps = Steps()
Thread.detachNewThread { steps.readAll() }
withExtendedLifetime(director) { program.run() }
