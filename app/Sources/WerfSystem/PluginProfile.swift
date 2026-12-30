import Foundation
import WerfCore

/// The sandbox profile of one start (6.14). The two texts are those of the trial; what is added here is
/// the rules that 6.14 names, and nothing else.
public struct PluginProfile: Equatable, Sendable {
    /// `trial/plugin-sandbox/contained-r2.sb`, without its comments, which say what each rule is for.
    static let contained = """
        (version 1)
        (deny default)
        (deny process-info*)
        (allow process-info* (target self))
        (allow process-exec (literal (param "PROGRAM")) (literal (param "RUNTIME_PROGRAM")))
        (allow signal (target self))
        (allow sysctl-read)
        (deny sysctl-read (sysctl-name-prefix "kern.proc"))
        (allow file-read*
          (literal "/")
          (literal "/etc") (literal "/var")
          (subpath "/usr/lib") (subpath "/usr/share") (subpath "/System")
          (subpath "/Library/Apple") (subpath "/private/var/db/dyld")
          (subpath "/private/var/db/timezone") (subpath "/private/etc")
          (literal "/dev/null") (literal "/dev/urandom") (literal "/dev/random")
          (subpath "/opt/homebrew/Cellar") (subpath "/opt/homebrew/opt")
          (subpath "/opt/homebrew/lib") (subpath "/opt/homebrew/Frameworks")
          (subpath (param "PLUGIN")) (subpath (param "RUNTIME")))
        (deny file-read* (subpath "/System/Volumes/Data") (subpath "/opt/homebrew/var") (subpath "/opt/homebrew/etc"))
        (allow file-read* file-write* (subpath (param "OWN")) (subpath (param "FRESH")))
        (allow file-write-data (literal "/dev/null"))
        (allow file-read-metadata (literal "/opt") (literal "/opt/homebrew"))

        """

    /// `trial/plugin-sandbox/open-r1.sb`, without its comments.
    static let open = """
        (version 1)
        (allow default)
        (deny file-write*)
        (allow file-write* (subpath (param "OWN")) (subpath (param "FRESH")))
        (allow file-write-data (literal "/dev/null"))

        """

    public var text: String
    /// The values of the parameters, in a fixed order.
    public var values: [(name: String, value: String)]

    public static func == (one: PluginProfile, other: PluginProfile) -> Bool {
        one.text == other.text && one.arguments("") == other.arguments("")
    }

    /// The arguments of `sandbox-exec` before the program.
    func arguments(_ file: String) -> [String] { ["-f", file] + values.flatMap { ["-D", "\($0.name)=\($0.value)"] } }

    /// `items` are the real places that are sent, `readable` those of them that may be read.
    init(_ level: PluginLevel, _ files: FoundPlugin.Files, own: String, fresh: String, items: [String], readable: Set<String>) {
        let runtime = files.runtimeFolder ?? files.folder
        values = [
            ("PLUGIN", files.folder), ("PROGRAM", files.program), ("RUNTIME", runtime),
            ("RUNTIME_PROGRAM", files.runtimeProgram ?? files.program), ("OWN", own), ("FRESH", fresh),
        ]
        guard level == .contained else {
            text = Self.open + files.writes.compactMap { Self.rule("file-write*", "subpath", $0) }.joined()
            return
        }
        var folders = Set<String>()
        for place in [files.folder, runtime, own, fresh] + items {
            var above = (place as NSString).deletingLastPathComponent
            // The folders above a folder that is in already are in as well.
            while above != "/", !above.isEmpty, folders.insert(above).inserted { above = (above as NSString).deletingLastPathComponent }
        }
        text = Self.contained
        text += (folders.sorted() + items).compactMap { Self.rule("file-read-metadata", "literal", $0) }.joined()
        text += items.filter(readable.contains).compactMap { Self.rule("file-read*", "literal", $0) }.joined()
    }

    /// A path with a control character gets no rule: in no text could it end the quotes, but nobody can
    /// read what the rule then says.
    private static func rule(_ action: String, _ how: String, _ path: String) -> String? {
        guard !path.unicodeScalars.contains(where: { $0.properties.generalCategory == .control }) else { return nil }
        let safe = path.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
        return "(allow \(action) (\(how) \"\(safe)\"))\n"
    }
}
