import AppKit
import WerfCore
import WerfSystem

func stop(_ why: String, _ code: Int32) -> Never {
    FileHandle.standardError.write(Data("Werf: \(why)\n".utf8))
    exit(code)
}

func readTexts() -> Texts {
    guard let place = Bundle.main.url(forResource: "texts", withExtension: "json"), let data = try? Data(contentsOf: place),
        let table = try? JSONDecoder().decode([String: String].self, from: data)
    else { stop("texts.json is missing in the app", 1) }
    return Texts(table)
}

#if WERF_TEST
let arguments = CommandLine.arguments
guard let index = arguments.firstIndex(of: "--test-folder"), arguments.indices.contains(index + 1) else {
    stop("usage: WerfTest --test-folder <folder>, which may hold test.json, and gets do.jsonl and seen.jsonl", 2)
}
let makeWorld = { try TestWorld(folder: arguments[index + 1]) as any World }
#else
let makeWorld = { try MacWorld() as any World }
#endif

let program = WerfApplication.shared
program.setActivationPolicy(.regular)
do {
    let world = try makeWorld()
    let model = try AppModel(world: world, texts: readTexts())
    guard let lock = try? StateLock(world.stateFolder, isExclusive: true) else {
        // Werf runs already: that one comes to the front.
        for other in NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "")
        where other != .current { other.activate() }
        exit(0)
    }
    let director = Director(model, lock)
    program.delegate = director
    withExtendedLifetime(director) { program.run() }
} catch {
    let alert = NSAlert()
    alert.messageText = "Werf"
    alert.informativeText = "Werf cannot use its own folder. \((error as? WerfError)?.path?.absolute ?? "")"
    #if WERF_TEST
    stop(alert.informativeText, 1)
    #else
    alert.runModal()
    exit(1)
    #endif
}
