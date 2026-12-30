import Foundation

/// The files that a program never gets to read by accident (6.10, S30).
public struct SecretFiles: Equatable, Sendable {
    public static let atStart = [
        ".env*", "*.pem", "*.key", "*.p12", "id_*", "*.kdbx", ".netrc", ".ssh", ".aws", ".gnupg", ".claude", "credentials*",
    ]

    /// The setting can only make the list longer, so no other program can open it up.
    public var more: [String]

    public init(more: [String] = []) { self.more = more }

    public func holds(_ name: String) -> Bool {
        (Self.atStart + more).contains { fnmatch($0, name, FNM_CASEFOLD) == 0 }
    }

    /// Whether a file is hidden, or is on the list itself or by a folder around it, such as `.ssh`.
    public func guards(_ path: ItemPath, isHidden: Bool) -> Bool {
        isHidden || path.name.hasPrefix(".") || path.parts.contains(where: holds)
    }
}
