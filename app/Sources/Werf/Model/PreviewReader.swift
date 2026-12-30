import AppKit
import AVFoundation
import ImageIO
import JavaScriptCore
import PDFKit
import Synchronization
import UniformTypeIdentifiers
import WerfCore

// Reads what a preview draws, away from the main thread. Nothing here connects to anything: what could
// load parts from the web is drawn by Werf itself, or shown as text (6.8, WRF-R53).

/// The contents of one file, ready to draw.
nonisolated enum PreviewContent: @unchecked Sendable {
    /// Only used on the main thread once it is here.
    case picture(NSImage)
    case page(MarkdownPage)
    case code(String, language: String, isTooLarge: Bool)
    /// `isMadeSafe`: what is shown is not how another app draws it, such as a web page.
    case text(String, isCut: Bool, isMadeSafe: Bool)
    /// A plugin made it: a plain list with its headers (WRF-R111).
    case table([String], [[String]])
    case film(URL)
    /// macOS draws it.
    case quickLook(URL)
    case folder(Int)
    /// An item in a zip that is not unpacked only to look at it.
    case tooLarge
    /// Only online: its facts, and what can be done.
    case online
    case none
    case cannot
    case gone
}

nonisolated struct PreviewReader: Sendable {
    let files: any AppFiles
    let asked: AskedFolders
    /// The floating window leaves the pictures that macOS knows to the window of macOS.
    var usesMacOS = false
    /// A picture is not read larger than this.
    var mostPixels = 2400
    private static let mostAsText = 1_000_000

    func read(_ path: ItemPath, _ entry: FolderEntry, isPlain: Bool) -> PreviewContent {
        if entry.standsAbove { return folder(path) }
        guard asked.mayFollow(path) else { return .none }
        let real = files.real(path)
        if entry.isOnlineOnly || files.isOnlineOnly(real) { return .online }
        guard let item = try? files.read(real) else { return .gone }
        // An app is a folder to the disk and a file to the user.
        if item.kind == .folder { return entry.isPackage ? package(real) : folder(real) }
        // A named pipe or a device would keep the reader waiting for ever (F4).
        guard item.kind == .file else { return .cannot }
        return file(real, size: item.size, isPlain: isPlain)
    }

    private func folder(_ path: ItemPath) -> PreviewContent {
        // The user only selected it; macOS asks when they open it.
        guard asked.mayTouch(path), let entries = try? files.browse(path) else { return .none }
        return .folder(entries.count { !$0.isHidden })
    }

    /// A folder that is one document, such as a page of Pages, can have a preview; an app has none.
    private func package(_ path: ItemPath) -> PreviewContent {
        Self.isDrawnByMacOS(Self.type(of: path)) ? .quickLook(path.url) : .none
    }

    private func file(_ path: ItemPath, size: Int64, isPlain: Bool) -> PreviewContent {
        switch PreviewWay(name: path.name) {
        case .markdown:
            guard let (text, isCut) = text(path, PreviewLimits.page), let text else { return .cannot }
            if isPlain || isCut { return .text(text, isCut: isCut, isMadeSafe: false) }
            return .page(MarkdownPage(text, in: path.parent, files: files))
        case .code(let language):
            guard let (text, isCut) = text(path, PreviewLimits.text), let text else { return .cannot }
            if isCut { return .text(text, isCut: true, isMadeSafe: false) }
            return .code(text, language: language, isTooLarge: size > PreviewLimits.colour)
        case .drawing: return drawing(path)
        case .asText: return safeText(path)
        case .byKind: return byKind(path, Self.type(of: path))
        }
    }

    private func byKind(_ path: ItemPath, _ type: UTType?) -> PreviewContent {
        guard let type else { return unknown(path) }
        if type.conforms(to: .svg) { return drawing(path) }
        if Self.loadsFromTheWeb(type) { return safeText(path) }
        if type.conforms(to: .image) { return usesMacOS ? .quickLook(path.url) : picture(path) }
        if type.conforms(to: .audiovisualContent) || type.conforms(to: .audio) { return .film(path.url) }
        if type.conforms(to: .pdf) {
            guard let document = PDFDocument(url: path.url), document.isLocked || document.pageCount > 0 else { return .cannot }
            return .quickLook(path.url)
        }
        if Self.isDrawnByMacOS(type) { return .quickLook(path.url) }
        if type.conforms(to: .text) {
            guard let (text, isCut) = text(path, PreviewLimits.text), let text else { return .cannot }
            return .text(text, isCut: isCut, isMadeSafe: false)
        }
        return unknown(path)
    }

    /// A file without an extension, or with one that nobody knows, can still be text, such as README.
    private func unknown(_ path: ItemPath) -> PreviewContent {
        let type = Self.type(of: path)
        guard !usesMacOS, type.map({ $0.isDynamic || [.data, .item, .content, .unixExecutable].contains($0) }) ?? true else { return .none }
        guard let (text, isCut) = text(path, PreviewLimits.text), let text else { return .none }
        return .text(text, isCut: isCut, isMadeSafe: false)
    }

    /// Whether a plugin may draw it: Werf itself does not, and would give it to Quick Look or only guess that it
    /// is text (US-49/AC9).
    func isFree(_ content: PreviewContent, _ path: ItemPath) -> Bool {
        guard PreviewWay(name: path.name) == .byKind else { return false }
        let type = Self.type(of: path)
        switch content {
        case .quickLook, .cannot: return type.map { !$0.conforms(to: .image) } ?? true
        case .none: return true
        case .text: return type.map { !$0.conforms(to: .text) } ?? true
        default: return false
        }
    }

    /// What a plugin gave, ready to draw. Nothing for a picture that is none.
    static func content(_ preview: PluginPreview, _ path: ItemPath, files: any AppFiles) -> PreviewContent? {
        switch preview {
        case .text(let text): return .text(text, isCut: false, isMadeSafe: false)
        case .markdown(let text): return .page(MarkdownPage(text, in: path.parent, files: files, isOfPlugin: true))
        case .png(let data): return NSImage(data: data).flatMap { $0.isValid && $0.size.width > 0 ? .picture($0) : nil }
        case .table(let columns, let rows): return .table(columns, rows)
        }
    }

    private static func type(of path: ItemPath) -> UTType? {
        try? path.url.resourceValues(forKeys: [.contentTypeKey]).contentType
    }

    /// Whether a file with this name can have a preview, without a look inside. A name that says nothing may be text.
    static func mayShow(_ name: String) -> Bool {
        guard PreviewWay(name: name) == .byKind, let type = UTType(filenameExtension: PreviewWay.ending(name)), !type.isDynamic else { return true }
        let kinds: [UTType] = [.image, .audiovisualContent, .audio, .text]
        return kinds.contains(where: type.conforms(to:)) || isDrawnByMacOS(type) || loadsFromTheWeb(type)
    }

    static func loadsFromTheWeb(_ type: UTType) -> Bool {
        let kinds: [UTType] = [.html, .webArchive, .emailMessage, .internetLocation, .internetShortcut, .playlist, .m3uPlaylist]
        return kinds.contains { type.conforms(to: $0) } || type.identifier == "com.apple.mail.emlx"
    }

    /// The kinds that Quick Look draws from the file alone. Any other kind is not given to it.
    static func isDrawnByMacOS(_ type: UTType?) -> Bool {
        guard let type else { return false }
        let kinds: [UTType] = [.pdf, .rtf, .rtfd, .flatRTFD, .presentation, .spreadsheet, .font]
        if kinds.contains(where: type.conforms(to:)) { return true }
        let families = ["com.microsoft.word.", "org.openxmlformats.wordprocessingml.", "com.apple.iwork.", "org.oasis-open.opendocument."]
        let names = ["com.microsoft.word.doc", "org.openxmlformats.wordprocessingml.document"]
        return ([type] + type.supertypes).contains { one in names.contains(one.identifier) || families.contains(where: one.identifier.hasPrefix) }
    }

    // MARK: Text

    /// The text of a file, not more than `most` bytes; nothing inside means that it is no text.
    private func text(_ path: ItemPath, _ most: Int) -> (String?, Bool)? {
        guard let file = FileHandle(forReadingAtPath: path.absolute) else { return nil }
        defer { try? file.close() }
        let data = (try? file.read(upToCount: most + 1)) ?? Data()
        return (TextReader.text(data.prefix(most), isCut: data.count > most), data.count > most)
    }

    /// A web page, a mail or an address: only its text, so that nothing in it is loaded.
    private func safeText(_ path: ItemPath) -> PreviewContent {
        guard let (text, isCut) = text(path, Self.mostAsText) else { return .cannot }
        guard let text else { return .cannot }
        return .text(text, isCut: isCut, isMadeSafe: true)
    }

    // MARK: Pictures

    private func picture(_ path: ItemPath) -> PreviewContent {
        Pictures.read(path.url, most: mostPixels).map(PreviewContent.picture) ?? .cannot
    }

    private func drawing(_ path: ItemPath) -> PreviewContent { Pictures.drawing(path.url).map(PreviewContent.picture) ?? .cannot }
}

nonisolated enum Pictures {
    /// A photo, not larger than needed; its real size stays the size of the image. Nothing for one that
    /// is damaged or that is no picture.
    static func read(_ file: URL, most: Int) -> NSImage? {
        guard let source = CGImageSourceCreateWithURL(file as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary),
            CGImageSourceGetCount(source) > 0, CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete,
            let facts = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
            var width = facts[kCGImagePropertyPixelWidth] as? Double, var height = facts[kCGImagePropertyPixelHeight] as? Double,
            width > 0, height > 0
        else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: min(Double(most), max(width, height)),
            kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceShouldCacheImmediately: true,
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        // The camera was held upright.
        if (facts[kCGImagePropertyOrientation] as? Int ?? 1) > 4 { swap(&width, &height) }
        return NSImage(cgImage: image, size: NSSize(width: width, height: height))
    }

    /// An SVG picture. AppKit draws it, and loads nothing that it points to (tested, 9.2).
    static func drawing(_ file: URL) -> NSImage? {
        guard let handle = try? FileHandle(forReadingFrom: file) else { return nil }
        defer { try? handle.close() }
        guard let data = try? handle.read(upToCount: PreviewLimits.text + 1), data.count <= PreviewLimits.text, let image = NSImage(data: data), image.isValid,
            image.size.width > 0, image.size.height > 0
        else { return nil }
        return image
    }

    /// The user's own picture for behind the sidebar, made smaller (US-32). Nothing for what is no picture.
    static func small(_ file: URL, wide most: Int) -> Data? {
        guard let source = CGImageSourceCreateWithURL(file as CFURL, nil),
            let facts = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
            var width = facts[kCGImagePropertyPixelWidth] as? Double, var height = facts[kCGImagePropertyPixelHeight] as? Double,
            width > 0, height > 0
        else { return nil }
        if (facts[kCGImagePropertyOrientation] as? Int ?? 1) > 4 { swap(&width, &height) }
        let longest = min(Double(most) / width, 1) * max(width, height)
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: max(longest.rounded(.down), 1),
            kCGImageSourceCreateThumbnailWithTransform: true,
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        let data = NSMutableData()
        guard let target = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(target, image, [kCGImageDestinationLossyCompressionQuality: 0.85] as CFDictionary)
        return CGImageDestinationFinalize(target) ? data as Data : nil
    }
}

/// The colours of code, found by the program that HighlightSwift brings along. Its own way back to text
/// goes through the reader of web pages of AppKit, which is slow and can load things, so only the words
/// and their kinds are taken (AD-14).
nonisolated enum CodeColours {
    enum Kind: Sendable { case keyword, text, comment }
    struct Span: Sendable, Equatable {
        /// In the units of `NSString`.
        var range: NSRange
        var kind: Kind
    }

    private struct Engine: @unchecked Sendable { var highlight: JSValue }
    /// Made at the first use. The queue keeps it to one thread at a time.
    private static let queue = DispatchQueue(label: "be.nauta.werf.colours", qos: .userInitiated)
    private static let engine = Mutex<Engine?>(nil)
    static let bundle = "HighlightSwift_HighlightSwift.bundle"

    /// Nothing when the language is not known, or the program is not there.
    static func spans(_ code: String, language: String, from resources: [URL]) async -> [Span]? {
        await withCheckedContinuation { answer in
            queue.async { answer.resume(returning: find(code, language, resources)) }
        }
    }

    private static func find(_ code: String, _ language: String, _ resources: [URL]) -> [Span]? {
        let engine = engine.withLock { known -> Engine? in
            if known == nil { known = load(resources) }
            return known
        }
        let options: [String: Any] = ["language": language, "ignoreIllegals": true]
        guard let result = engine?.highlight.invokeMethod("highlight", withArguments: [code, options]),
            let marked = result.objectForKeyedSubscript("value")?.toString(), result.isObject
        else { return nil }
        return parse(marked)
    }

    private static func load(_ resources: [URL]) -> Engine? {
        for place in resources {
            for file in ["\(bundle)/Contents/Resources/highlight.min.js", "\(bundle)/highlight.min.js"] {
                guard let program = try? String(contentsOf: place.appending(path: file), encoding: .utf8), let context = JSContext() else { continue }
                context.evaluateScript(program)
                if let highlight = context.objectForKeyedSubscript("hljs"), highlight.isObject { return Engine(highlight: highlight) }
            }
        }
        return nil
    }

    private static let kinds: [String: Kind] = [
        "keyword": .keyword, "built_in": .keyword, "literal": .keyword, "type": .keyword, "selector-tag": .keyword, "name": .keyword,
        "meta": .keyword, "section": .keyword, "string": .text, "regexp": .text, "char": .text, "number": .text, "symbol": .text,
        "attr": .keyword, "comment": .comment, "quote": .comment, "doctag": .comment,
    ]

    /// Reads the marked text: `<span class="hljs-…">`, `</span>` and five escaped characters.
    static func parse(_ marked: String) -> [Span] {
        var spans: [Span] = []
        var open: [Kind?] = []
        var place = 0
        var start = 0
        let units = Array(marked.utf16)
        var index = 0
        func close() {
            if let kind = open.last ?? nil, place > start { spans.append(Span(range: NSRange(location: start, length: place - start), kind: kind)) }
            start = place
        }
        let less = UInt16(UInt8(ascii: "<")), more = UInt16(UInt8(ascii: ">")), and = UInt16(UInt8(ascii: "&")), semicolon = UInt16(UInt8(ascii: ";"))
        while index < units.count {
            if units[index] == less, let end = units[index...].firstIndex(of: more) {
                close()
                let tag = String(decoding: units[index...end], as: UTF16.self)
                if tag == "</span>" {
                    _ = open.popLast()
                } else {
                    let name = tag.split(separator: "\"").dropFirst().first.map(String.init) ?? ""
                    let kind = name.split(separator: " ").first.map { String($0).replacing("hljs-", with: "") }
                    // Inside a text or a comment the outer kind goes on.
                    open.append(kind.flatMap { kinds[$0] } ?? (open.last ?? nil))
                }
                index = end + 1
            } else if units[index] == and, let end = units[index...].prefix(8).firstIndex(of: semicolon) {
                place += 1
                index = end + 1
            } else {
                place += 1
                index += 1
            }
        }
        close()
        return spans
    }
}
