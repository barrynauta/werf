import Foundation
import Testing

@testable import WerfCore

private let now = Date(timeIntervalSince1970: 1_766_500_000)

/// The texts of the app, for the parts that are given them.
let appTexts: Texts = {
    let place = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../Sources/Werf/Resources/texts.json")
    return Texts(try! JSONDecoder().decode([String: String].self, from: Data(contentsOf: place)))
}()

func document(_ kind: DataFiles.Kind, _ entries: DataEntry...) -> DataDocument {
    var document = DataDocument(kind)
    for entry in entries { document.set(entry, now: now) }
    return document
}

@Suite("Only the user gives access (6.5)")
struct AccessTests {
    @Test("US-19/AC13, US-20/AC14: only a real press counts, or any while the setting is on")
    func presses() {
        #expect(RealInput.accepts(.real, remoteIsAllowed: false))
        for source in [PressSource.program, .accessTool] {
            #expect(!RealInput.accepts(source, remoteIsAllowed: false))
            #expect(RealInput.accepts(source, remoteIsAllowed: true))
        }
    }

    @Test("A settings file that gives more keeps the safe value; one that gives less counts", arguments: [GuardedSetting.terminalAccess, .remoteInput])
    func settings(_ setting: GuardedSetting) {
        var memory = AccessMemory()
        let on = document(.settings, DataEntry(id: setting.rawValue, ["value": .bool(true)]))
        let first = memory.judge(settings: on, permissions: document(.permissions))
        #expect(first.widened == [setting] && first.settings[setting] == false && memory[setting] == false)
        memory[setting] = true
        #expect(memory.judge(settings: on, permissions: document(.permissions)).settings[setting] == true)
        let off = document(.settings, DataEntry(id: setting.rawValue, ["value": .bool(false)]))
        #expect(memory.judge(settings: off, permissions: document(.permissions)).settings[setting] == false)
        // What was given up comes back only by the user's own hand.
        #expect(memory.judge(settings: on, permissions: document(.permissions)).widened == [setting])
    }

    @Test("The connection is on at the start, and once off no file switches it on")
    func connection() {
        var memory = AccessMemory()
        #expect(memory.judge(settings: document(.settings), permissions: document(.permissions)).settings[.claudeOn] == true)
        _ = memory.judge(settings: document(.settings, DataEntry(id: "claudeOn", ["value": .bool(false)])), permissions: document(.permissions))
        #expect(memory.judge(settings: document(.settings), permissions: document(.permissions)).widened == [.claudeOn])
    }

    @Test("US-19/AC14: a folder that another program adds does not count")
    func folders() {
        var memory = AccessMemory()
        var file = document(.permissions)
        file.allowAlways(path("a"), now: now)
        let judged = memory.judge(settings: document(.settings), permissions: file)
        #expect(judged.always.isEmpty && judged.added == [path("a")])
        memory.always.insert("/a")
        #expect(memory.judge(settings: document(.settings), permissions: file).always == [path("a")])
        file.removeAlways(path("a"))
        #expect(file.alwaysFolders.isEmpty)
        // Gone from the file is gone from the memory too.
        #expect(memory.judge(settings: document(.settings), permissions: file).always.isEmpty && memory.always.isEmpty)
    }

    @Test("A broken memory gives nothing away")
    func broken() throws {
        let memory = try JSONDecoder().decode(AccessMemory.self, from: Data(#"{"settings":3,"always":{"a":1}}"#.utf8))
        #expect(memory == AccessMemory() && !memory[.remoteInput] && !memory[.terminalAccess])
        var file = document(.permissions)
        #expect(!file.isConnected && !file.wasOffered)
        file.setConnected(true, now: now)
        file.setOffered(now: now)
        #expect(file.isConnected && file.wasOffered)
    }
}

@Suite("Which program may ask (6.4)")
struct GateTests {
    let key = ProcessKey(pid: 7, start: 1)
    private func ask(_ gate: inout Gate, _ kind: Caller.Kind = .claude, tab: Bool = false, in folder: String? = nil, isOn: Bool = true, always: Set<ItemPath> = [])
        -> Gate.Answer
    {
        gate.answer(Caller(key: key, kind: kind, isInTab: tab), startFolder: folder.map(path), isOn: isOn, always: always)
    }

    @Test("US-19/AC1, AC3: a session in a tab may, another one is asked about once")
    func tabs() {
        var gate = Gate()
        #expect(ask(&gate, tab: true) == .allowed)
        gate = Gate()
        #expect(ask(&gate) == .ask(isNew: true))
        #expect(ask(&gate) == .ask(isNew: false))
        gate.allow(key)
        #expect(ask(&gate) == .allowed && gate.allowed == [key])
    }

    @Test("US-19/AC5, AC19: a no stands until the process ends")
    func refused() {
        var gate = Gate()
        gate.refuse(key)
        #expect(ask(&gate, tab: true, in: "a", always: [path("a")]) == .refused)
        gate.forget(key)
        #expect(ask(&gate) == .ask(isNew: true))
    }

    @Test("US-19/AC7, AC11: only the folder itself is always allowed, and only for Claude Code")
    func always() {
        var gate = Gate()
        #expect(ask(&gate, in: "a/sub", always: [path("a")]) == .ask(isNew: true))
        gate = Gate()
        #expect(ask(&gate, .unknown("sh"), tab: true, in: "a", always: [path("a")]) == .ask(isNew: true))
        #expect(ask(&gate, .unknown("sh"), tab: true, in: "a", always: [path("a")]) == .ask(isNew: false))
        gate = Gate()
        #expect(ask(&gate, always: [path("a")]) == .ask(isNew: true))
        #expect(ask(&gate, in: "a", always: [path("a")]) == .allowed)
    }

    @Test("US-19/AC10: off is off, also for a session that is allowed")
    func off() {
        var gate = Gate()
        gate.allow(key)
        #expect(ask(&gate, isOn: false) == .off)
        #expect(ask(&gate) == .allowed)
        // Another process with the same number is another session (AC6).
        #expect(gate.answer(Caller(key: ProcessKey(pid: 7, start: 2), kind: .claude), startFolder: nil, isOn: true, always: []) == .ask(isNew: true))
    }
}

@Suite("The list of sessions (5.7)")
struct SessionBookTests {
    let one = ProcessKey(pid: 1, start: 1)
    let two = ProcessKey(pid: 2, start: 1)

    private func file(_ pid: Int32, _ more: String = "") -> SessionFile {
        SessionFile(name: "\(pid).json", Data(#"{"pid":\#(pid),"sessionId":"s\#(pid)","cwd":"/a/b","kind":"interactive"\#(more)}"#.utf8))!
    }

    @Test("US-18/AC11: each word of Claude Code, and any other word", arguments: [
        ("busy", SessionState.working), ("shell", .working), ("idle", .turn), ("waiting", .asks), ("dreaming", .unknown),
    ])
    func words(_ word: String, _ state: SessionState) { #expect(file(1, #","status":"\#(word)""#).state == state) }

    @Test("Files that are no session, and files that are odd")
    func files() {
        #expect(SessionFile(name: "12.key", Data()) == nil && SessionFile(name: "x.json", Data()) == nil && SessionFile(name: "0.json", Data()) == nil)
        #expect(SessionFile(name: "3.json", Data(#"{"kind":"sdk"}"#.utf8)) == nil)
        let odd = SessionFile(name: "3.json", Data("{".utf8))
        #expect(odd?.pid == 3 && odd?.state == .unknown && odd?.id == nil)
        #expect(file(1, #","updatedAt":2000,"name":"boat""#).updated == Date(timeIntervalSince1970: 2) && file(1, #","name":"""#).name == nil)
    }

    @Test("US-18/AC1, AC2, AC6, AC10: who needs the user is first; an ended one goes after a day")
    func list() {
        var book = SessionBook()
        book.read([(file(1, #","status":"busy""#), one, "Warp"), (file(2, #","status":"idle","name":"b""#), two, nil)], isAlive: { _ in true }, now: now)
        #expect(book.list.map(\.key) == [two, one] && book.list.map(\.title) == ["b", "b"] && book.sessions[one]?.app == "Warp")
        book.read([(file(2, #","status":"waiting""#), two, nil)], isAlive: { $0 == two }, now: now)
        #expect(book.list.map(\.state) == [.asks, .finished] && book.finished.map(\.key) == [one])
        // Alive without a file: nobody knows what it does.
        book.read([], isAlive: { $0 == two }, now: now)
        #expect(book.sessions[two]?.state == .unknown)
        var later = SessionBook(kept: book.finished)
        #expect(later.list.count == 1)
        later.forget(now: now + 86_401)
        #expect(later.list.isEmpty)
    }

    @Test("US-56: a question glows unless the user stands before it; being ready shows only until it was seen")
    func calls() {
        #expect(TabCall(.asks, isHere: false, isUnseen: false) == .asks && TabCall(.asks, isHere: true, isUnseen: true) == .asksHere)
        #expect(TabCall(.turn, isHere: false, isUnseen: true) == .ready && TabCall(.turn, isHere: false, isUnseen: false) == nil)
        for state in [SessionState.working, .finished, .unknown, nil] { #expect(TabCall(state, isHere: false, isUnseen: true) == nil) }
    }

    @Test("US-18/AC13: a session that a program started is not in the list, not counted and not kept", arguments: ["sdk-cli", "sdk-ts", "sdk-py"])
    func startedByAProgram(_ entry: String) {
        var book = SessionBook()
        let quiet = file(1, #","status":"idle","entrypoint":"\#(entry)""#)
        // Its hook can report before its file is read.
        book.take(HookReport(.stop, session: "s1", folder: path("x")), from: one, app: nil, now: now)
        book.read([(quiet, one, "Tokenotch"), (file(2, #","status":"idle","entrypoint":"cli""#), two, "Warp")], isAlive: { _ in true }, now: now)
        #expect(book.list.map(\.key) == [two] && book.waiting == 1)
        // A file that is half written does not bring it back.
        book.read([(SessionFile(name: "1.json", Data("{".utf8))!, one, nil), (file(2, #","status":"idle""#), two, nil)], isAlive: { _ in true }, now: now)
        #expect(book.list.map(\.key) == [two])
        // Its permission and its changes still need it while it lives.
        #expect(book.sessions[one]?.app == "Tokenotch")
        book.read([], isAlive: { _ in false }, now: now + 1)
        #expect(book.list.map(\.key) == [two] && book.finished.map(\.key) == [two])
        #expect(book.sessions[one]?.ended != nil)
        book.read([], isAlive: { _ in false }, now: now + 2)
        #expect(book.sessions[one] == nil && book.sessions[two] != nil)
    }

    /// A session in process `pid` that has the conversation `id` now.
    private func file(_ pid: Int32, conversation id: String, _ more: String = "") -> SessionFile {
        var file = file(pid, #","status":"idle""# + more)
        file.id = id
        return file
    }

    @Test("US-59/AC1: a session that goes on takes the place of its finished row, also of one that was kept")
    func goesOn() {
        var book = SessionBook()
        book.read([(file(1, conversation: "a"), one, nil)], isAlive: { _ in true }, now: now)
        book.read([], isAlive: { _ in false }, now: now + 1)
        var next = SessionBook(kept: book.finished)
        next.read([(file(2, conversation: "a"), two, nil)], isAlive: { $0 == two }, now: now + 2)
        #expect(next.list.map(\.key) == [two] && next.finished.isEmpty)
        // It ends and another process takes it over in one look.
        let three = ProcessKey(pid: 3, start: 1)
        next.read([(file(3, conversation: "a"), three, nil)], isAlive: { $0 == three }, now: now + 3)
        #expect(next.list.map(\.key) == [three])
        // After `/clear` it still is the one that went on with "a".
        next.read([(file(3, conversation: "b"), three, nil)], isAlive: { $0 == three }, now: now + 4)
        #expect(next.list.map(\.key) == [three] && next.sessions[three]?.conversations == ["a", "b"])
    }

    @Test("US-59/AC1: of two finished rows with one conversation, as an older version kept them, the last one stays")
    func keptTwice() {
        var old = Session(key: one), new = Session(key: two)
        (old.conversation, old.conversations, old.ended) = ("a", ["a"], now)
        (new.conversation, new.conversations, new.ended) = ("a", ["a"], now + 5)
        var book = SessionBook(kept: [old, new])
        book.read([], isAlive: { _ in false }, now: now + 6)
        #expect(book.list.map(\.key) == [two])
        // The same second leaves one of them, not none.
        new.ended = now
        book = SessionBook(kept: [old, new])
        book.read([], isAlive: { _ in false }, now: now + 6)
        #expect(book.list.count == 1)
    }

    @Test("US-59/AC2: other conversations stay, two that run stay, and a program takes no place")
    func staysApart() {
        var book = SessionBook()
        book.read([(file(1, conversation: "a"), one, nil)], isAlive: { _ in true }, now: now)
        book.read([(file(1, conversation: "a"), one, nil), (file(2, conversation: "a"), two, nil)], isAlive: { _ in true }, now: now)
        #expect(book.list.count == 2)
        // Its last conversation is "b", and the other one runs with "a".
        book.read([(file(1, conversation: "b"), one, nil), (file(2, conversation: "a"), two, nil)], isAlive: { _ in true }, now: now)
        book.read([(file(2, conversation: "a"), two, nil)], isAlive: { $0 == two }, now: now + 1)
        #expect(book.finished.map(\.key) == [one])
        let three = ProcessKey(pid: 3, start: 1)
        book.read([(file(3, conversation: "b", #","entrypoint":"sdk-cli""#), three, nil)], isAlive: { $0 == three }, now: now + 2)
        #expect(Set(book.finished.map(\.key)) == [one, two])
        // A session that nobody knows the conversation of is not the same as another one.
        var odd = SessionBook(kept: [Int32(1), 2].map { number in
            var session = Session(key: ProcessKey(pid: number, start: 1))
            session.ended = now
            return session
        })
        odd.read([], isAlive: { _ in false }, now: now + 1)
        #expect(odd.finished.count == 2)
    }

    @Test("US-59/AC5, AC6: finished rows can be taken out, one that runs cannot")
    func takeOut() {
        var book = SessionBook()
        let all = (Int32(1)...4).map { ProcessKey(pid: $0, start: 1) }
        let files = all.map { (file: file($0.pid, conversation: "c\($0.pid)"), key: $0, app: String?.none) }
        book.read(files, isAlive: { _ in true }, now: now)
        book.read([files[3]], isAlive: { $0 == all[3] }, now: now + 1)
        #expect(!book.remove(all[3]) && book.remove(all[0]) && !book.remove(all[0]))
        #expect(book.finished.map(\.key) == [all[1], all[2]])
        #expect(book.clearFinished() == 2 && book.clearFinished() == 0)
        #expect(book.list.map(\.key) == [all[3]])
        book.read([files[3]], isAlive: { $0 == all[3] }, now: now + 2)
        #expect(book.list.map(\.key) == [all[3]])
    }

    @Test("US-18/AC13: any other start, or none in the file, is in the list", arguments: ["", #","entrypoint":"cli""#, #","entrypoint":"claude-vscode""#, #","entrypoint":7"#])
    func startedByAPerson(_ more: String) {
        var book = SessionBook()
        book.read([(file(1, #","status":"idle""# + more), one, nil)], isAlive: { _ in true }, now: now)
        #expect(book.list.count == 1)
    }

    @Test("US-18/AC3: a hook says that a question is open, and when it is not")
    func questions() {
        var book = SessionBook()
        book.read([(file(1, #","status":"busy""#), one, nil)], isAlive: { _ in true }, now: now)
        func take(_ event: HookReport.Event, tool: String? = nil, notification: String? = nil) -> SessionState? {
            var report = HookReport(event, session: "s1", folder: path("x"))
            report.tool = tool
            report.notification = notification
            book.take(report, from: one, app: "Warp", now: now)
            return book.sessions[one]?.state
        }
        #expect(take(.permissionRequest) == .asks && take(.postToolUse) == .working)
        #expect(take(.preToolUse, tool: "AskUserQuestion") == .asks && take(.stop) == .working)
        #expect(take(.preToolUse, tool: "Bash") == .working && take(.notification, notification: "idle_prompt") == .working)
        #expect(take(.notification, notification: "permission_prompt") == .asks && take(.interrupt) == .working)
    }

    @Test("US-17/AC11, US-19/AC15: `/clear` gives a new conversation, and the start folder stays")
    func clear() {
        var book = SessionBook()
        var start = HookReport(.sessionStart, session: "first", folder: path("a"))
        start.source = "startup"
        book.take(start, from: one, app: "Warp", now: now)
        var clear = HookReport(.sessionStart, session: "second", folder: path("b"))
        clear.source = "clear"
        book.take(clear, from: one, app: nil, now: now + 10)
        let session = book.sessions[one]
        #expect(session?.conversation == "second" && session?.conversations == ["first", "second"] && session?.startFolder == path("a") && session?.app == "Warp")
        // A file from before the report still has the old one.
        var old = file(1, #","updatedAt":1766500005000"#)
        old.id = "first"
        book.read([(old, one, nil)], isAlive: { _ in true }, now: now + 11)
        #expect(book.sessions[one]?.conversation == "second")
        old.updated = now + 12
        old.id = "third"
        book.read([(old, one, nil)], isAlive: { _ in true }, now: now + 13)
        #expect(book.sessions[one]?.conversation == "third")
    }

    @Test("What a hook gives, and what Werf reads of it")
    func reports() throws {
        func read(_ text: String) -> HookReport? { HookReport(hook: Data(text.utf8)) }
        #expect(read(#"{"hook_event_name":"New","session_id":"s"}"#) == nil && read("x") == nil && read(#"{"hook_event_name":"Stop"}"#) == nil)
        let edit = try #require(read(#"{"hook_event_name":"PreToolUse","session_id":"s","cwd":"/a","tool_name":"Edit","tool_use_id":"t","tool_input":{"file_path":"b.txt"}}"#))
        #expect(edit.file == path("a/b.txt") && edit.editsFile && !edit.runsCommand && edit.use == "t")
        let shell = try #require(read(#"{"hook_event_name":"PreToolUse","session_id":"s","tool_name":"Bash","tool_input":{"command":"rm x"}}"#))
        #expect(shell.runsCommand && shell.command == "rm x" && !shell.editsFile)
        #expect(read(#"{"hook_event_name":"PostToolUse","session_id":"s","tool_name":"NotebookEdit","tool_input":{"notebook_path":"/n.ipynb"}}"#)?.file == path("n.ipynb"))
        #expect(HookReport.Event.stop.endsTurn && !HookReport.Event.preToolUse.endsTurn)
    }

    @Test("P10: the name of a session is plain and short")
    func titles() {
        var session = Session(key: one)
        #expect(session.title == "")
        session.name = String(repeating: "x", count: 200)
        #expect(session.title.count == 80)
    }
}

@Suite("The lines between WerfLink and Werf (5.5)")
struct LinkMessageTests {
    @Test("A message and an answer come back as they went")
    func roundTrip() throws {
        var message = LinkMessage(.before)
        message.session = "s"
        message.report = HookReport(.preToolUse, session: "s", folder: path("a"))
        message.input = .object(["a": .array([.int(1), .null])])
        #expect(try WerfJSON.decode(LinkMessage.self, from: WerfJSON.encode(message)) == message && message.version == Link.version)
        let order = CopyOrder(id: "v", source: path("a"), isFolder: true, target: path("v"), most: 5)
        let reply = LinkReply(text: "t", isError: true, copy: order)
        #expect(try WerfJSON.decode(LinkReply.self, from: WerfJSON.encode(reply)) == reply)
        let outcome = CopyOutcome(id: "v", end: .tooLarge, size: 9)
        #expect(try WerfJSON.decode(CopyOutcome.self, from: WerfJSON.encode(outcome)) == outcome)
    }

    @Test("US-20/AC13: the helper says the same as texts.json when Werf does not run")
    func notRunning() { #expect(LinkTexts.notRunning == appTexts["ans.notRunning"]) }

    @Test("US-21/AC18: a hook stays within its time")
    func patience() { #expect(Link.patienceBefore + Link.patienceAfter < .seconds(1.9) && Link.patienceAtEnd < .seconds(1)) }
}
