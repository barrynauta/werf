import AppKit
import QuickLookThumbnailing
import UniformTypeIdentifiers
import WerfCore

/// Small pictures of files, for the icons and the filmstrip (US-24, US-29). They are made a few at a time
/// and away from the main thread; the ones asked for last come first, for those are in view.
final class Thumbnails {
    static let shared = Thumbnails()

    private struct Key: Hashable {
        var path: ItemPath
        var changed: Date?
        var pixels: Int
    }

    private final class Box: NSObject {
        let image: NSImage
        init(_ image: NSImage) { self.image = image }
    }

    /// An image that was made on another thread and is only used here.
    nonisolated private struct Made: @unchecked Sendable { var image: NSImage? }

    private let known = NSCache<NSString, Box>()
    private var wanted: [Key] = []
    private var isWanted: Set<Key> = []
    private var none: Set<Key> = []
    private var running = 0
    /// Told when a picture came: the views draw only that item again.
    private var listeners: [ObjectIdentifier: (ItemPath) -> Void] = [:]
    /// The folders that macOS asks about.
    var rule: () -> AskedFolders? = { nil }
    private static let most = 400
    private static let atOnce = 4
    private static let sizes = [128, 256, 512]

    init() { known.totalCostLimit = 120_000_000 }

    func listen(_ owner: AnyObject, _ body: ((ItemPath) -> Void)?) { listeners[ObjectIdentifier(owner)] = body }

    func stop(_ owner: ObjectIdentifier) { listeners[owner] = nil }

    private func name(_ key: Key) -> NSString { "\(key.pixels)|\(key.changed?.timeIntervalSinceReferenceDate ?? 0)|\(key.path.text)" as NSString }

    /// The picture of a file, or nothing while it is made and for a file without one. Asking for it reads
    /// nothing that is only online, and it gives no kind to Quick Look that could load things (6.8).
    func image(for entry: FolderEntry, at path: ItemPath, side: CGFloat) -> NSImage? {
        guard !entry.standsAbove, !entry.isOnlineOnly, entry.kind == .file, Self.hasPicture(entry) else { return nil }
        let pixels = Self.sizes.first { CGFloat($0) >= side * Self.scale } ?? Self.sizes.last!
        let key = Key(path: path, changed: entry.changed, pixels: pixels)
        if let box = known.object(forKey: name(key)) { return box.image }
        if none.contains(key) { return nil }
        ask(key)
        // One of another size is better than none while the slider moves.
        for other in Self.sizes where other != pixels {
            if let box = known.object(forKey: name(Key(path: path, changed: entry.changed, pixels: other))) { return box.image }
        }
        return nil
    }

    /// Whether a picture of the file is there, without asking for one.
    func isKnown(_ entry: FolderEntry, at path: ItemPath) -> Bool {
        Self.sizes.contains { known.object(forKey: name(Key(path: path, changed: entry.changed, pixels: $0))) != nil }
    }

    private static var scale: CGFloat { NSScreen.main?.backingScaleFactor ?? 2 }

    private func ask(_ key: Key) {
        guard isWanted.insert(key).inserted else { return }
        wanted.append(key)
        // What was scrolled past is asked for again when it comes back in view.
        if wanted.count > Self.most { for old in wanted.prefix(Self.most / 2) { isWanted.remove(old) }; wanted.removeFirst(Self.most / 2) }
        next()
    }

    private func next() {
        guard running < Self.atOnce, let key = wanted.popLast() else { return }
        running += 1
        let mayFollow = rule()?.mayFollow(key.path) ?? true
        Task {
            let made = mayFollow ? await Self.make(key.path.url, key.pixels) : Made(image: nil)
            running -= 1
            isWanted.remove(key)
            if let image = made.image {
                known.setObject(Box(image), forKey: name(key), cost: Int(image.size.width * image.size.height) * 4)
                for tell in listeners.values { tell(key.path) }
            } else {
                if none.count > 5000 { none = [] }
                none.insert(key)
            }
            next()
        }
        next()
    }

    /// Whether a file of this name can have a picture of its own.
    private static func hasPicture(_ entry: FolderEntry) -> Bool {
        if entry.isPicture { return true }
        switch PreviewWay(name: entry.name) {
        case .drawing: return true
        case .markdown, .code, .asText: return false
        case .byKind: break
        }
        guard let type = UTType(filenameExtension: (entry.name as NSString).pathExtension) else { return false }
        return type.conforms(to: .image) || type.conforms(to: .movie) || PreviewReader.isDrawnByMacOS(type)
    }

    /// A photo is read by ImageIO, a drawing by AppKit, and the rest by Quick Look, in this order.
    nonisolated private static func make(_ file: URL, _ pixels: Int) async -> Made {
        let way = PreviewWay(name: file.lastPathComponent)
        if way == .drawing { return await offMain { Made(image: Pictures.drawing(file).map { flat($0, pixels) }) } }
        guard way == .byKind else { return Made(image: nil) }
        let type = await offMain { try? file.resourceValues(forKeys: [.contentTypeKey]).contentType }
        guard let type, !PreviewReader.loadsFromTheWeb(type) else { return Made(image: nil) }
        if type.conforms(to: .svg) { return await offMain { Made(image: Pictures.drawing(file).map { flat($0, pixels) }) } }
        if type.conforms(to: .image) {
            return await offMain {
                let image = Pictures.read(file, most: pixels)
                // From here on its size is what it costs.
                if let image, let one = image.representations.first { image.size = NSSize(width: one.pixelsWide, height: one.pixelsHigh) }
                return Made(image: image)
            }
        }
        guard type.conforms(to: .movie) || PreviewReader.isDrawnByMacOS(type) else { return Made(image: nil) }
        let request = QLThumbnailGenerator.Request(
            fileAt: file, size: CGSize(width: pixels, height: pixels), scale: 1, representationTypes: .thumbnail)
        guard let answer = try? await QLThumbnailGenerator.shared.generateBestRepresentation(for: request) else { return Made(image: nil) }
        return Made(image: answer.nsImage)
    }

    /// A drawing as dots, so that scrolling does not draw all its lines again.
    nonisolated private static func flat(_ image: NSImage, _ pixels: Int) -> NSImage {
        let scale = CGFloat(pixels) / max(image.size.width, image.size.height)
        let (wide, high) = (max(Int(image.size.width * scale), 1), max(Int(image.size.height * scale), 1))
        guard
            let dots = NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: wide, pixelsHigh: high, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0), let context = NSGraphicsContext(bitmapImageRep: dots)
        else { return image }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        image.draw(in: NSRect(x: 0, y: 0, width: wide, height: high))
        NSGraphicsContext.restoreGraphicsState()
        let flat = NSImage(size: NSSize(width: wide, height: high))
        flat.addRepresentation(dots)
        return flat
    }

    /// Nobody looks at pictures any more, so their memory goes back.
    func forget(isShown: Bool) {
        guard !isShown else { return }
        wanted = []
        isWanted = []
        none = []
        known.removeAllObjects()
        malloc_zone_pressure_relief(nil, 0)
    }
}
