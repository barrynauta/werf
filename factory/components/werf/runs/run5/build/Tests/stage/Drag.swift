import AppKit
import ObjectiveC

/// A drag without the window server. The view that starts one gives its items here, and the views
/// that take drops get the same calls as from macOS.
final class StageDrag: NSObject, NSDraggingInfo {
    static var current: StageDrag?
    /// The keys that are held down during a drag.
    static var flags: NSEvent.ModifierFlags = []

    let draggingPasteboard = NSPasteboard.withUniqueName()
    let source: any NSDraggingSource
    let window: NSWindow
    private(set) var place: NSPoint
    private var view: NSView?
    private var answer: NSDragOperation = []

    private init(_ items: [NSDraggingItem], _ source: any NSDraggingSource, _ window: NSWindow, _ place: NSPoint) {
        self.source = source
        self.window = window
        self.place = place
        super.init()
        draggingPasteboard.writeObjects(items.compactMap { $0.item as? any NSPasteboardWriting })
    }

    /// Takes the place of macOS for the start of a drag and for the keys that are down.
    static func install() {
        let begin: @convention(block) (NSView, [NSDraggingItem], NSEvent, any NSDraggingSource) -> NSDraggingSession = { view, items, event, source in
            if let window = view.window { current = StageDrag(items, source, window, event.locationInWindow) }
            return NSDraggingSession()
        }
        let start = #selector(NSView.beginDraggingSession(with:event:source:))
        method_setImplementation(class_getInstanceMethod(NSView.self, start)!, imp_implementationWithBlock(begin))
        let keys: @convention(block) (AnyObject) -> UInt = { _ in flags.rawValue }
        method_setImplementation(class_getClassMethod(NSEvent.self, #selector(getter: NSEvent.modifierFlags))!, imp_implementationWithBlock(keys))
    }

    /// Takes the place of macOS for a menu at the pointer: it is open until a line or Esc. A real one would
    /// close when somebody uses the Mac.
    static func installMenus(_ open: @escaping (NSMenu) -> Void) {
        let popUp: @convention(block) (NSMenu, NSMenuItem?, NSPoint, NSView?) -> Bool = { menu, _, _, _ in
            menu.delegate?.menuNeedsUpdate?(menu)
            menu.update()
            open(menu)
            return true
        }
        method_setImplementation(
            class_getInstanceMethod(NSMenu.self, #selector(NSMenu.popUp(positioning:at:in:)))!, imp_implementationWithBlock(popUp))
    }

    func move(to point: NSPoint) {
        place = point
        let types = Set(draggingPasteboard.types ?? [])
        var hit = window.contentView?.superview?.hitTest(point)
        while let one = hit, types.isDisjoint(with: one.registeredDraggedTypes) { hit = one.superview }
        if hit !== view {
            view?.draggingExited(self)
            view = hit
            answer = hit?.draggingEntered(self) ?? []
        } else {
            answer = hit?.draggingUpdated(self) ?? []
        }
    }

    func cancel() {
        answer = []
        drop()
    }

    func drop() {
        StageDrag.current = nil
        var isTaken = false
        if let view, !answer.isEmpty { isTaken = view.prepareForDragOperation(self) && view.performDragOperation(self) }
        view?.draggingEnded(self)
        source.draggingSession?(NSDraggingSession(), endedAt: window.convertPoint(toScreen: place), operation: isTaken ? answer : [])
        draggingPasteboard.releaseGlobally()
    }

    // MARK: NSDraggingInfo

    var draggingDestinationWindow: NSWindow? { window }
    var draggingSourceOperationMask: NSDragOperation {
        let all = source.draggingSession(NSDraggingSession(), sourceOperationMaskFor: .withinApplication)
        // macOS narrows the mask by the keys.
        if Self.flags.contains(.option) { return all.intersection(.copy) }
        if Self.flags.contains(.command) { return all.intersection([.generic, .move]) }
        return all
    }
    var draggingLocation: NSPoint { place }
    var draggedImageLocation: NSPoint { place }
    var draggedImage: NSImage? { nil }
    var draggingSource: Any? { source }
    var draggingSequenceNumber: Int { 1 }
    var draggingFormation = NSDraggingFormation.default
    var animatesToDestination = false
    var numberOfValidItemsForDrop = 1
    let springLoadingHighlight = NSSpringLoadingHighlight.none
    func slideDraggedImage(to screenPoint: NSPoint) {}
    func resetSpringLoading() {}
    func enumerateDraggingItems(
        options: NSDraggingItemEnumerationOptions, for view: NSView?, classes: [AnyClass],
        searchOptions: [NSPasteboard.ReadingOptionKey: Any], using block: (NSDraggingItem, Int, UnsafeMutablePointer<ObjCBool>) -> Void
    ) {}
}
