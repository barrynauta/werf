import AppKit
import Markdown
import WerfCore

// A Markdown file as a page (US-25). swift-markdown reads it; here it becomes text with fonts. A picture
// from the web is never loaded, and HTML is text (6.8).

/// What a page consists of, without colours, so that a change of theme needs no reading.
nonisolated struct MarkdownPage: @unchecked Sendable {
    enum Block: String, CaseIterable { case heading, bold, list, table, taskList, code }
    enum Role { case text, dim, code, link }

    /// A picture in the page: the file next to the page, or else only its description.
    struct Picture {
        /// The name of the file, and what the page says about it.
        var name: String
        var about: String
        var image: NSImage?
    }

    private(set) var blocks: [Block] = []
    private(set) var pictures: [Picture] = []
    /// The page. The colours come from `role`, and follow the theme.
    private(set) var content = NSAttributedString()
    static let role = NSAttributedString.Key("werf.role")
    static let picture = NSAttributedString.Key("werf.picture")
    static let target = NSAttributedString.Key("werf.target")

    /// The page of a plugin loads no picture from the disk, and its links are only words: a plugin can read a file
    /// and put what it read in an address, and one click would send it out (WRF-R110).
    init(_ text: String, in folder: ItemPath, files: any AppFiles, isOfPlugin: Bool = false) {
        var writer = Writer(folder: folder, files: files, isOfPlugin: isOfPlugin)
        let parts = MarkdownRules.parts(text)
        if let properties = parts.properties { writer.write(properties: properties) }
        let document = Document(parsing: parts.text)
        for block in document.children { writer.write(block) }
        blocks = Block.allCases.filter(writer.blocks.contains)
        pictures = writer.pictures
        content = writer.result
    }

    /// The page in the colours of the theme that is on now.
    @MainActor
    func drawn(describe: (String) -> String) -> NSAttributedString {
        let page = NSMutableAttributedString(attributedString: content)
        let all = NSRange(location: 0, length: page.length)
        page.beginEditing()
        page.enumerateAttribute(Self.role, in: all) { value, range, _ in
            let role = value as? Role ?? .text
            page.addAttribute(.foregroundColor, value: role == .dim ? Theme.textDim : role == .link ? Theme.accent : Theme.text, range: range)
            if role == .code { page.addAttribute(.backgroundColor, value: Theme.control, range: range) }
        }
        page.enumerateAttribute(.paragraphStyle, in: all) { value, _, _ in
            for block in (value as? NSParagraphStyle)?.textBlocks ?? [] {
                block.setBorderColor(Theme.line)
                if block is NSTextTableBlock == false { block.backgroundColor = Theme.control }
            }
        }
        // From the end, for a description is longer than its place.
        var places: [(NSRange, Int)] = []
        page.enumerateAttribute(Self.picture, in: all) { value, range, _ in if let number = value as? Int { places.append((range, number)) } }
        for (range, number) in places.reversed() {
            if let image = pictures[number].image {
                (page.attribute(.attachment, at: range.location, effectiveRange: nil) as? NSTextAttachment)?.attachmentCell = PictureCell(image)
                continue
            }
            var attributes = page.attributes(at: range.location, effectiveRange: nil)
            attributes[.foregroundColor] = Theme.textDim
            attributes[.attachment] = nil
            page.replaceCharacters(in: range, with: NSAttributedString(string: describe(pictures[number].about), attributes: attributes))
        }
        page.endEditing()
        return page
    }

    // MARK: Writing the text

    private struct Writer {
        let folder: ItemPath
        let files: any AppFiles
        let isOfPlugin: Bool
        var blocks: Set<Block> = []
        var pictures: [Picture] = []
        let result = NSMutableAttributedString()
        /// The signs before the first line of a list item.
        private var depth = 0
        private var quotes = 0
        private var cell: NSTextTableBlock?
        private let body = NSFont.preferredFont(forTextStyle: .body)

        init(folder: ItemPath, files: any AppFiles, isOfPlugin: Bool) {
            self.isOfPlugin = isOfPlugin
            self.folder = folder
            self.files = files
        }

        private struct Look {
            var font: NSFont
            var role = Role.text
            var isStruck = false
            var link: Any?
        }

        private func style(before: CGFloat = 0, after: CGFloat = 8) -> NSMutableParagraphStyle {
            let style = NSMutableParagraphStyle()
            style.paragraphSpacing = cell == nil ? after : 0
            style.paragraphSpacingBefore = before
            let indent = CGFloat(depth) * 22 + CGFloat(quotes) * 16
            style.firstLineHeadIndent = indent
            style.headIndent = indent
            if let cell { style.textBlocks = [cell] }
            return style
        }

        private func add(_ text: String, _ look: Look) {
            var attributes: [NSAttributedString.Key: Any] = [.font: look.font, MarkdownPage.role: look.role]
            if look.isStruck { attributes[.strikethroughStyle] = NSUnderlineStyle.single.rawValue }
            if let link = look.link {
                attributes[MarkdownPage.target] = link
                attributes[.link] = link
                attributes[MarkdownPage.role] = Role.link
            }
            result.append(NSAttributedString(string: text, attributes: attributes))
        }

        /// Ends a paragraph that began at `start`.
        private func end(_ start: Int, _ style: NSParagraphStyle) {
            add("\n", Look(font: body))
            result.addAttribute(.paragraphStyle, value: style, range: NSRange(location: start, length: result.length - start))
        }

        /// Line by line as they are in the file, and dim, for they are about the page and not in it.
        mutating func write(properties: String) {
            let start = result.length
            verbatim(properties.replacing("\r\n", with: "\n"), isCode: false)
            result.addAttribute(MarkdownPage.role, value: Role.dim, range: NSRange(location: start, length: result.length - start))
        }

        mutating func write(_ block: any Markup) {
            let start = result.length
            switch block {
            case let heading as Heading:
                blocks.insert(.heading)
                let sizes: [CGFloat] = [1.75, 1.45, 1.2, 1.1, 1, 0.95]
                let size = body.pointSize * sizes[min(max(heading.level, 1), 6) - 1]
                inline(heading, Look(font: .systemFont(ofSize: size, weight: .bold)))
                end(start, style(before: 10, after: 6))
            case let paragraph as Paragraph:
                inline(paragraph, Look(font: body))
                end(start, style())
            case let quote as BlockQuote:
                quotes += 1
                for part in quote.children { write(part) }
                quotes -= 1
                result.addAttribute(MarkdownPage.role, value: Role.dim, range: NSRange(location: start, length: result.length - start))
            case let list as UnorderedList:
                for item in list.listItems { write(item, sign: "•") }
            case let list as OrderedList:
                for (index, item) in list.listItems.enumerated() { write(item, sign: "\(Int(list.startIndex) + index).") }
            case let code as CodeBlock: verbatim(code.code)
            case let html as HTMLBlock: verbatim(html.rawHTML, isCode: false)
            case is ThematicBreak:
                add("———", Look(font: body, role: .dim))
                end(start, style(before: 4))
            case let table as Table: write(table)
            default:
                if block.childCount > 0 { for part in block.children { write(part) } } else { verbatim(block.format(), isCode: false) }
            }
        }

        private mutating func write(_ item: ListItem, sign: String) {
            var sign = sign
            if let box = item.checkbox {
                blocks.insert(.taskList)
                sign = box == .checked ? "☑" : "☐"
            } else {
                blocks.insert(.list)
            }
            depth += 1
            let start = result.length
            add("\(sign)\t", Look(font: body))
            var isFirst = true
            for part in item.children {
                if isFirst, let paragraph = part as? Paragraph {
                    inline(paragraph, Look(font: body))
                } else {
                    if isFirst { end(start, itemStyle()) }
                    write(part)
                }
                if isFirst, part is Paragraph { end(start, itemStyle()) }
                isFirst = false
            }
            if isFirst { end(start, itemStyle()) }
            depth -= 1
        }

        private func itemStyle() -> NSParagraphStyle {
            let style = style(after: 3)
            style.firstLineHeadIndent = style.headIndent - 18
            style.tabStops = [NSTextTab(textAlignment: .left, location: style.headIndent)]
            return style
        }

        /// Code between fences, or HTML: every character as it is written.
        private mutating func verbatim(_ text: String, isCode: Bool = true) {
            if isCode { blocks.insert(.code) }
            let start = result.length
            let lines = text.hasSuffix("\n") ? String(text.dropLast()) : text
            // One paragraph with line breaks, so that its back is one block.
            add(lines.replacing("\n", with: "\u{2028}"), Look(font: .monospacedSystemFont(ofSize: body.pointSize - 1, weight: .regular)))
            let style = style(before: 2)
            if cell == nil {
                let block = NSTextBlock()
                block.setWidth(8, type: .absoluteValueType, for: .padding)
                block.setWidth(6, type: .absoluteValueType, for: .margin, edge: .maxY)
                block.setValue(100, type: .percentageValueType, for: .width)
                style.textBlocks = [block]
            }
            end(start, style)
        }

        private mutating func write(_ table: Table) {
            blocks.insert(.table)
            let grid = NSTextTable()
            grid.numberOfColumns = max(table.maxColumnCount, 1)
            grid.collapsesBorders = true
            grid.hidesEmptyCells = false
            var row = 0
            func place(_ cells: some Sequence<Table.Cell>, isHead: Bool) {
                for (column, part) in cells.enumerated() where column < grid.numberOfColumns {
                    let block = NSTextTableBlock(table: grid, startingRow: row, rowSpan: 1, startingColumn: column, columnSpan: 1)
                    block.setWidth(1, type: .absoluteValueType, for: .border)
                    block.setWidth(5, type: .absoluteValueType, for: .padding)
                    cell = block
                    let start = result.length
                    inline(part, Look(font: isHead ? .systemFont(ofSize: body.pointSize, weight: .bold) : body))
                    let style = style()
                    if column < table.columnAlignments.count {
                        switch table.columnAlignments[column] {
                        case .center: style.alignment = .center
                        case .right: style.alignment = .right
                        default: break
                        }
                    }
                    end(start, style)
                }
                row += 1
            }
            place(table.head.cells, isHead: true)
            for line in table.body.rows { place(line.cells, isHead: false) }
            cell = nil
            let start = result.length
            end(start, style(after: 4))
        }

        private mutating func inline(_ parent: any Markup, _ look: Look) {
            for part in parent.children {
                var look = look
                switch part {
                case let text as Markdown.Text: add(text.string, look)
                case let strong as Strong:
                    blocks.insert(.bold)
                    look.font = NSFontManager.shared.convert(look.font, toHaveTrait: .boldFontMask)
                    inline(strong, look)
                case let emphasis as Emphasis:
                    look.font = NSFontManager.shared.convert(look.font, toHaveTrait: .italicFontMask)
                    inline(emphasis, look)
                case let struck as Strikethrough:
                    look.isStruck = true
                    inline(struck, look)
                case let code as InlineCode:
                    look.font = .monospacedSystemFont(ofSize: look.font.pointSize - 1, weight: .regular)
                    look.role = .code
                    add(code.code, look)
                case let link as Markdown.Link:
                    switch isOfPlugin ? .none : MarkdownRules.link(link.destination, in: folder) {
                    case .web(let address): look.link = address.url
                    case .item(let path): look.link = path.url
                    case .none: break
                    }
                    inline(link, look)
                case let image as Markdown.Image: add(image)
                case let html as InlineHTML: add(html.rawHTML, look)
                case is SoftBreak: add(" ", look)
                case is LineBreak: add("\u{2028}", look)
                default: part.childCount > 0 ? inline(part, look) : add(part.format(), look)
                }
            }
        }

        private mutating func add(_ image: Markdown.Image) {
            let place = MarkdownRules.picture(image.source, in: folder)
            let found = isOfPlugin ? nil : place.flatMap(read)
            let last = place?.name ?? image.source?.split(separator: "/").last.map(String.init) ?? ""
            let about = image.plainText.isEmpty ? last : image.plainText
            pictures.append(Picture(name: last, about: about, image: found))
            let piece: NSMutableAttributedString
            if let found {
                let attachment = NSTextAttachment()
                attachment.image = found
                piece = NSMutableAttributedString(attachment: attachment)
            } else {
                piece = NSMutableAttributedString(string: "\u{25A1}")
            }
            let range = NSRange(location: 0, length: piece.length)
            piece.addAttributes([.font: body, MarkdownPage.role: Role.text, MarkdownPage.picture: pictures.count - 1], range: range)
            result.append(piece)
        }

        /// A picture next to the page, or below it, that is on this Mac (WRF-R12, WRF-R19, WRF-R52).
        private func read(_ place: ItemPath) -> NSImage? {
            let real = files.real(place)
            guard MarkdownRules.mayShow(real, in: files.real(folder)), !files.isOnlineOnly(real) else { return nil }
            return PreviewWay(name: real.name) == .drawing ? Pictures.drawing(real.url) : Pictures.read(real.url, most: 1600)
        }
    }
}

/// A picture that is never wider than the text.
private final class PictureCell: NSTextAttachmentCell {
    nonisolated private let size: NSSize

    init(_ image: NSImage) {
        size = image.size
        super.init(imageCell: image)
    }
    required init(coder: NSCoder) { fatalError("never made from a file") }

    nonisolated override func cellFrame(for container: NSTextContainer, proposedLineFragment line: NSRect, glyphPosition: NSPoint, characterIndex: Int) -> NSRect {
        let room = max(line.width - glyphPosition.x - 2 * container.lineFragmentPadding, 20)
        let scale = min(room / max(size.width, 1), 1)
        return NSRect(x: 0, y: 0, width: size.width * scale, height: size.height * scale)
    }

    override func draw(withFrame frame: NSRect, in view: NSView?) {
        image?.draw(in: frame, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
    }
}
