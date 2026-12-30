import Foundation
import PluginKit

/// Its texts: `own.rename.*` of the texts of Werf (D33).
enum Texts {
    static let name = "Rename by Pattern"
    static let about = "Gives the selected items new names from a pattern that you type."
    static let title = "Rename by Pattern…"
    static let label = "New name: {name} is the old name, {n} a number, {date} the date"
    static let slash = "a name cannot hold / or :"
    static let long = "a name would be longer than 255 bytes"
    static let dots = "a name cannot be only dots"
    static let same = "every item has this name already"
}

public let plugin = Plugin(
    Manifest(
        id: "rename-pattern", name: Texts.name, version: "1.0.0", about: Texts.about,
        kinds: [.action(name: "rename", title: Texts.title, types: ["*"], asks: Texts.label, answers: [.plan])])
) { _, call in rename(call.items, by: call.input ?? "") }

/// `{name}` is the old name without its ending, `{n}` the place in the list from 1, `{date}` the day of the
/// last change. The ending stays.
func rename(_ items: [Item], by pattern: String, in zone: TimeZone = .current) -> Answer {
    guard !pattern.contains(where: { $0 == "/" || $0 == ":" }) else { return .cannot(Texts.slash) }
    var steps: [Answer.Step] = []
    for (index, item) in items.enumerated() {
        let (stem, ending) = item.parts
        let name = fill(pattern, ["{name}": stem, "{n}": String(index + 1), "{date}": day(item.date, zone)]) + ending
        guard name.utf8.count <= 255 else { return .cannot(Texts.long) }
        guard name.contains(where: { $0 != "." }) else { return .cannot(Texts.dots) }
        guard name != item.name else { continue }
        steps.append(.rename(item.path, to: (item.path as NSString).deletingLastPathComponent.appending(item.path.lastIndex(of: "/") == item.path.startIndex ? name : "/\(name)")))
    }
    return steps.isEmpty ? .cannot(Texts.same) : .plan(title: Texts.name, steps)
}

/// In one pass, so that a file named `{n}` keeps its own signs.
private func fill(_ pattern: String, _ values: [String: String]) -> String {
    var name = ""
    var rest = Substring(pattern)
    while let first = rest.first {
        if first == "{", let (sign, value) = values.first(where: { rest.hasPrefix($0.key) }) {
            name += value
            rest = rest.dropFirst(sign.count)
        } else {
            name.append(first)
            rest = rest.dropFirst()
        }
    }
    return name
}

private func day(_ date: Date?, _ zone: TimeZone) -> String {
    guard let date else { return "" }
    return date.formatted(Date.ISO8601FormatStyle(timeZone: zone).year().month().day())
}
