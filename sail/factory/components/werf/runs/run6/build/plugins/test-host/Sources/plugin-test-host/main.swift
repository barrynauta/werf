import Foundation
import PluginTestHost

// plugin-test-host <folder of a built plugin> <kind> <name> <file with the arguments as JSON>
// Starts the plugin as Werf does, makes the call, checks the answer and prints it.
let words = Array(CommandLine.arguments.dropFirst())
guard words.count == 4 else {
    FileHandle.standardError.write(Data("usage: plugin-test-host <plugin folder> <kind> <name> <arguments.json>\n".utf8))
    exit(2)
}
do {
    let host = try TestHost(URL(filePath: words[0]))
    let given = try JSONSerialization.jsonObject(with: Data(contentsOf: URL(filePath: words[3]))) as? [String: Any] ?? [:]
    let answer = try host.call(words[1], words[2], given)
    FileHandle.standardOutput.write(try JSONSerialization.data(withJSONObject: answer, options: [.sortedKeys, .prettyPrinted, .withoutEscapingSlashes]) + Data("\n".utf8))
} catch {
    FileHandle.standardError.write(Data("\(error)\n".utf8))
    exit(1)
}
