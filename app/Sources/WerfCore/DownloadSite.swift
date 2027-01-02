import Foundation

/// Where a download came from, in one word (US-67). macOS keeps the address of the file and that of the page
/// around it, and for an attachment the sender.
public enum DownloadSite {
    private static let mostLetters = 253

    /// The page says more than the file, which often comes from a store of many sites.
    public static func name(_ noted: [String]) -> String? {
        let noted = noted.prefix(4)
        if let site = noted.dropFirst().lazy.compactMap(host).first ?? noted.first.flatMap(host) { return site }
        return noted.first.flatMap(sender)
    }

    private static func host(_ text: String) -> String? {
        guard let address = URLComponents(string: text), ["http", "https"].contains(address.scheme?.lowercased()),
            let host = address.host?.lowercased(), !host.isEmpty, host.utf8.count <= mostLetters
        else { return nil }
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }

    /// "Ada <ada@example.org>" or the address alone.
    private static func sender(_ text: String) -> String? {
        let inside = text.split(separator: "<").last.map { $0.prefix { $0 != ">" } } ?? ""
        let address = inside.trimmingCharacters(in: .whitespaces).lowercased()
        guard address.utf8.count <= mostLetters, address.split(separator: "@", omittingEmptySubsequences: false).count == 2,
            !address.hasPrefix("@"), !address.hasSuffix("@"), !address.contains(where: \.isWhitespace)
        else { return nil }
        return address
    }
}
