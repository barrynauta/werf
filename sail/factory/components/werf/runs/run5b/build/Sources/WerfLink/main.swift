import Foundation

// The helper of Werf (5.5). It starts in one of four ways and holds no rights of its own: it can only
// ask the app, and the app checks who asks.

signal(SIGPIPE, SIG_IGN)
let arguments = CommandLine.arguments.dropFirst()
switch arguments.first {
case "mcp": await Tools.serve()
case "hook": Hook.run()
case "shell": Shell.start(Array(arguments.dropFirst()))
case "git": Git.start(Array(arguments.dropFirst()))
default:
    FileHandle.standardError.write(Data("WerfLink is a part of Werf. It is started by Werf and by Claude Code.\n".utf8))
    exit(2)
}
