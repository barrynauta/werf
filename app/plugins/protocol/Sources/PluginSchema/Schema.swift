import Foundation

/// Checks JSON against the part of JSON Schema that `plugins/protocol/schemas` uses. A word that it does
/// not know is an error, so that no rule of a schema is skipped without a sign.
public struct Schema {
    private let root: [String: Any]
    private static let known: Set<String> = [
        "$schema", "title", "type", "properties", "required", "additionalProperties", "items", "minItems", "maxItems", "minLength", "maxLength",
        "pattern", "enum", "const", "oneOf", "minimum",
    ]

    public init(_ file: URL) throws {
        guard let root = try JSONSerialization.jsonObject(with: Data(contentsOf: file)) as? [String: Any] else { throw CocoaError(.fileReadCorruptFile) }
        self.root = root
    }

    /// What is wrong, one line for each; an empty list means that it fits.
    public func faults(_ json: Data) -> [String] {
        guard let value = try? JSONSerialization.jsonObject(with: json, options: .fragmentsAllowed) else { return ["it is not JSON"] }
        return Self.faults(value, root, "$")
    }

    private static func faults(_ value: Any, _ rule: [String: Any], _ place: String) -> [String] {
        var faults = Set(rule.keys).subtracting(known).map { "\(place): the schema holds \($0), which nobody checks" }
        if let one = rule["const"], !same(one, value) { faults.append("\(place): it is not \(one)") }
        if let list = rule["enum"] as? [Any], !list.contains(where: { same($0, value) }) { faults.append("\(place): it is none of \(list)") }
        if let list = rule["oneOf"] as? [[String: Any]] {
            let all = list.map { Self.faults(value, $0, place) }
            if all.count(where: \.isEmpty) != 1 { faults.append("\(place): it fits \(all.count(where: \.isEmpty)) of \(list.count) forms: \(all.min { $0.count < $1.count } ?? [])") }
        }
        if let type = rule["type"] as? String, !fits(value, type) { return faults + ["\(place): it is no \(type)"] }
        if let text = value as? String {
            // Lengths count characters, as JSON Schema says.
            let count = text.unicodeScalars.count
            if let most = rule["maxLength"] as? Int, count > most { faults.append("\(place): longer than \(most)") }
            if let least = rule["minLength"] as? Int, count < least { faults.append("\(place): shorter than \(least)") }
            if let pattern = rule["pattern"] as? String, text.range(of: pattern, options: .regularExpression) == nil { faults.append("\(place): not like \(pattern)") }
        }
        if let number = value as? NSNumber, !isBool(value), let least = rule["minimum"] as? Double, number.doubleValue < least { faults.append("\(place): below \(least)") }
        if let list = value as? [Any] {
            if let most = rule["maxItems"] as? Int, list.count > most { faults.append("\(place): more than \(most)") }
            if let least = rule["minItems"] as? Int, list.count < least { faults.append("\(place): fewer than \(least)") }
            if let one = rule["items"] as? [String: Any] { faults += list.enumerated().flatMap { Self.faults($1, one, "\(place)[\($0)]") } }
        }
        if let fields = value as? [String: Any] {
            let properties = rule["properties"] as? [String: [String: Any]] ?? [:]
            for name in rule["required"] as? [String] ?? [] where fields[name] == nil { faults.append("\(place): \(name) is missing") }
            for (name, field) in fields.sorted(by: { $0.key < $1.key }) {
                if let one = properties[name] { faults += Self.faults(field, one, "\(place).\(name)") }
                else if rule["additionalProperties"] as? Bool == false { faults.append("\(place): \(name) does not belong here") }
            }
        }
        return faults
    }

    private static func isBool(_ value: Any) -> Bool { CFGetTypeID(value as CFTypeRef) == CFBooleanGetTypeID() }

    private static func same(_ one: Any, _ other: Any) -> Bool { isBool(one) == isBool(other) && (one as? NSObject) == (other as? NSObject) }

    private static func fits(_ value: Any, _ type: String) -> Bool {
        switch type {
        case "null": value is NSNull
        case "string": value is String
        case "boolean": isBool(value)
        case "number": value is NSNumber && !isBool(value)
        case "integer": !isBool(value) && (value as? NSNumber).map { $0.doubleValue.rounded() == $0.doubleValue } ?? false
        case "array": value is [Any]
        case "object": value is [String: Any]
        default: false
        }
    }
}
