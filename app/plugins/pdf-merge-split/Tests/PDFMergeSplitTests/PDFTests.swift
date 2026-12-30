import AppKit
import PDFKit
import Testing
import PluginTestHost

private let built = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../build/pdf-merge-split").standardized

/// A PDF whose pages have a width of their own, so that a test sees their order.
private func make(_ name: String, _ widths: [Int], in host: TestHost, options: [PDFDocumentWriteOption: Any] = [:]) throws -> URL {
    let file = host.files.appending(path: name)
    let data = NSMutableData()
    let consumer = try #require(CGDataConsumer(data: data))
    let context = try #require(CGContext(consumer: consumer, mediaBox: nil, nil))
    for width in widths {
        var box = CGRect(x: 0, y: 0, width: width, height: 100)
        context.beginPage(mediaBox: &box)
        context.fill(CGRect(x: 10, y: 10, width: 20, height: 20))
        context.endPage()
    }
    context.closePDF()
    #expect(try #require(PDFDocument(data: data as Data)).write(to: file, withOptions: options))
    return file
}

private func widths(_ file: URL) throws -> [Int] {
    let document = try #require(PDFDocument(url: file))
    return (0..<document.pageCount).compactMap { document.page(at: $0).map { Int($0.bounds(for: .mediaBox).width) } }
}

@Test func mergesInTheOrderOfTheList() throws {
    let host = try TestHost(built)
    let answer = try host.action("merge", [make("b.pdf", [201, 202], in: host), make("a.pdf", [301, 302, 303], in: host)])
    let file = try #require((answer["files"] as? [[String: Any]])?.first)
    #expect(file["name"] as? String == "Merged.pdf")
    #expect(try widths(host.fresh.appending(path: file["file"] as? String ?? "")) == [201, 202, 301, 302, 303])
}

@Test func splitsIntoPages() throws {
    let host = try TestHost(built)
    let answer = try host.action("split", [make("Report.pdf", [201, 202, 203], in: host)])
    let files = answer["files"] as? [[String: Any]] ?? []
    #expect(files.map { $0["name"] as? String } == ["Report 1.pdf", "Report 2.pdf", "Report 3.pdf"])
    #expect(try files.flatMap { try widths(host.fresh.appending(path: $0["file"] as? String ?? "")) } == [201, 202, 203])
}

@Test func refusesWhatItCannotOpen() throws {
    let host = try TestHost(built)
    let good = try make("good.pdf", [200], in: host)
    let damaged = host.files.appending(path: "damaged.pdf")
    try Data("%PDF-1.4 no".utf8).write(to: damaged)
    let locked = try make("locked.pdf", [200], in: host, options: [.userPasswordOption: "secret", .ownerPasswordOption: "other"])
    for (file, name) in [(damaged, "damaged.pdf"), (locked, "locked.pdf")] {
        for action in ["merge", "split"] {
            let answer = try host.action(action, [good, file])
            #expect(answer["reason"] as? String == "\(name) is protected or damaged")
        }
    }
    #expect(try FileManager.default.contentsOfDirectory(atPath: host.fresh.path).isEmpty)
}

@Test func theManifestSaysThatItReads() throws { #expect(try TestHost(built).manifest["contents"] as? Bool == true) }
