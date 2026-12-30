import Foundation
import PDFKit
import PluginKit

/// Its texts: `own.pdf.*` of the texts of Werf (D33).
enum Texts {
    static let name = "PDF Merge and Split"
    static let about = "Merges the selected PDFs into one, or splits a PDF into one file per page."
    static let merge = "Merge PDFs"
    static let split = "Split PDF into Pages"
    static let merged = "Merged"
    static func locked(_ name: String) -> String { "\(name) is protected or damaged" }
    static let many = "it would make more than 2,000 files"
    static let unwritten = "the new file could not be written"
}

public let plugin = Plugin(
    Manifest(
        id: "pdf-merge-split", name: Texts.name, version: "1.0.0", contents: true, about: Texts.about,
        kinds: [
            .action(name: "merge", title: Texts.merge, types: ["pdf"], answers: [.files]),
            .action(name: "split", title: Texts.split, types: ["pdf"], answers: [.files]),
        ])
) { tool, call in
    do {
        let fresh = URL(filePath: call.fresh ?? "/")
        return .files(tool == "werf.action.merge" ? [try merge(call.items, into: fresh)] : try split(call.items, into: fresh))
    } catch { return .cannot((error as? Refused)?.reason ?? Texts.unwritten) }
}

struct Refused: Error { var reason: String }

/// A document that may be taken apart. One that needs a password, or whose owner forbids changes, is protected.
private func open(_ item: Item) throws -> PDFDocument {
    guard let document = PDFDocument(url: URL(filePath: item.path)), !document.isLocked, document.pageCount > 0, !document.isEncrypted || document.allowsDocumentAssembly
    else { throw Refused(reason: Texts.locked(item.name)) }
    return document
}

private func write(_ document: PDFDocument, to file: URL) throws {
    guard let data = document.dataRepresentation() else { throw Refused(reason: Texts.unwritten) }
    try data.write(to: file)
}

/// All pages, in the order of the items.
func merge(_ items: [Item], into fresh: URL) throws -> Answer.NewFile {
    // Every document is looked at before one page is copied.
    let documents = try items.map(open)
    let all = PDFDocument()
    for (item, document) in zip(items, documents) {
        for number in 0..<document.pageCount {
            guard let page = document.page(at: number)?.copy() as? PDFPage else { throw Refused(reason: Texts.locked(item.name)) }
            all.insert(page, at: all.pageCount)
        }
    }
    try write(all, to: fresh.appending(path: "merged"))
    return .init(file: "merged", name: "\(Texts.merged).pdf")
}

/// One file for each page, with the name of the PDF and the number of the page.
func split(_ items: [Item], into fresh: URL) throws -> [Answer.NewFile] {
    let documents = try items.map(open)
    guard documents.reduce(0, { $0 + $1.pageCount }) <= 2_000 else { throw Refused(reason: Texts.many) }
    var files: [Answer.NewFile] = []
    for (item, document) in zip(items, documents) {
        for number in 0..<document.pageCount {
            try autoreleasepool {
                guard let page = document.page(at: number)?.copy() as? PDFPage else { throw Refused(reason: Texts.locked(item.name)) }
                let one = PDFDocument()
                one.insert(page, at: 0)
                let file = String(files.count + 1)
                try write(one, to: fresh.appending(path: file))
                files.append(.init(file: file, name: "\(item.parts.stem) \(number + 1).pdf"))
            }
        }
    }
    return files
}
