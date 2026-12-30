import Foundation
import PluginKit

/// Its texts: `own.notes.*` of the texts of Werf (D33).
enum Texts {
    static let name = "Note Facts"
    static let about = "Shows the type and the date from the front matter of Markdown notes."
    static let type = "Type"
    static let date = "Date"
}

private let types = ["md", "markdown"]

public let plugin = Plugin(
    Manifest(
        id: "note-facts", name: Texts.name, version: "1.0.0", contents: true, about: Texts.about,
        kinds: [.column(name: "type", title: Texts.type, types: types, value: .text), .column(name: "date", title: Texts.date, types: types, value: .date)])
) { tool, call in
    let isDate = tool == "werf.column.date"
    return .cells(call.items.map { item in
        let facts = top(of: item.path).map(frontMatter) ?? [:]
        return .init(path: item.path, value: isDate ? facts["date"].flatMap { time($0) } : facts["type"])
    })
}

/// The first part of a file; front matter that is longer is none.
private func top(of path: String) -> String? {
    guard let file = FileHandle(forReadingAtPath: path) else { return nil }
    defer { try? file.close() }
    return (try? file.read(upToCount: 64 * 1024)).map { String(decoding: $0, as: UTF8.self) }
}

/// The simple values of the front matter: what stands between two lines `---` at the top of a note.
func frontMatter(_ text: String) -> [String: String] {
    let lines = text.trimmingPrefix("\u{FEFF}").split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
    guard let first = lines.first, isEdge(first, "---"), let end = lines.dropFirst().firstIndex(where: { isEdge($0, "---") || isEdge($0, "...") }) else { return [:] }
    var facts: [String: String] = [:]
    // A line that starts with a space belongs to the value above it.
    for line in lines[1..<end] where line.first?.isWhitespace == false {
        guard let colon = line.firstIndex(of: ":") else { continue }
        let key = line[..<colon].trimmingCharacters(in: .whitespaces).lowercased()
        if facts[key] == nil, let value = plain(line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)) { facts[key] = value }
    }
    return facts
}

private func isEdge(_ line: Substring, _ edge: String) -> Bool { line.hasPrefix(edge) && line.dropFirst(3).allSatisfy(\.isWhitespace) }

/// A value without its quotes, its comment and the brackets of a list.
private func plain(_ value: String) -> String? {
    var text = value
    if let quote = text.first, quote == "\"" || quote == "'" {
        guard let end = text.dropFirst().firstIndex(of: quote) else { return nil }
        text = String(text[text.index(after: text.startIndex)..<end])
    } else {
        if text.hasPrefix("#") { return nil }
        if let comment = text.range(of: " #") { text = String(text[..<comment.lowerBound]) }
        if text.hasPrefix("["), let end = text.firstIndex(of: "]") {
            text = text[text.index(after: text.startIndex)..<end].split(separator: ",")
                .map { $0.trimmingCharacters(in: .whitespaces.union(.init(charactersIn: "\"'"))) }.joined(separator: ", ")
        }
    }
    text = text.trimmingCharacters(in: .whitespaces)
    return text.isEmpty || text == "null" || text == "~" ? nil : String(text.prefix(200))
}

/// A day, or a day with a time, as Werf wants it. Without a zone it is the time of this Mac.
func time(_ text: String, in zone: TimeZone = .current) -> String? {
    if let date = Time.date(text) { return Time.text(date) }
    let parts = text.split(whereSeparator: { $0 == " " || $0 == "T" || $0 == "t" }).map(String.init)
    guard (1...2).contains(parts.count) else { return nil }
    let day = parts[0].split(separator: "-", omittingEmptySubsequences: false).map { Int($0) ?? -1 }
    guard day.count == 3, parts[0].count <= 10, (1...9999).contains(day[0]) else { return nil }
    var clock = [0, 0, 0]
    if parts.count == 2 {
        let given = parts[1].split(separator: ":").map { Int($0) ?? -1 }
        guard (2...3).contains(given.count) else { return nil }
        clock.replaceSubrange(0..<given.count, with: given)
    }
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = zone
    let wanted = DateComponents(calendar: calendar, year: day[0], month: day[1], day: day[2], hour: clock[0], minute: clock[1], second: clock[2])
    // 31 February is no day.
    guard wanted.isValidDate, let date = wanted.date else { return nil }
    return Time.text(date)
}
