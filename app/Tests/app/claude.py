"""Sessions of the stand-in for Claude Code, in a tab of Werf or outside it."""
import itertools, json, os, pathlib, subprocess, time
from werf import PARTS, WORK, Failed, Werf, until

STANDIN = pathlib.Path(__file__).parent / "standin/claude"
LINK = PARTS.get("WERF_STAGE_HELPER") or str(WORK / "build/WerfTest.app/Contents/Helpers/WerfLink")
numbers = itertools.count(1)


class Session:
    """One running stand-in, by its process id."""

    def __init__(self, w, pid, child=None):
        self.w, self.pid, self.child = w, pid, child
        self.place = w.folder / f"claude/{pid}"
        until(lambda: any(line.get("ready") for line in self.said()), f"session {pid} does not start", 10)

    def said(self):
        try:
            return [json.loads(line) for line in (self.place / "said").read_text().splitlines()]
        except FileNotFoundError:
            return []

    def send(self, do, **fields):
        number = next(numbers)
        with open(self.place / "do", "a") as file:
            file.write(json.dumps({"id": number, "do": do, **fields}) + "\n")
        return number

    def wait(self, number, seconds=10):
        return until(lambda: [l for l in self.said() if l.get("id") == number], f"no answer to {number}", seconds)[0]

    def do(self, do, seconds=10, **fields):
        return self.wait(self.send(do, **fields), seconds)

    def status(self, status, **more):
        self.do("status", status=status, **more)

    def ask(self, name, **given):
        return self.send("tool", name=name, input=given)

    def answer(self, number, seconds=10):
        """What a tool said: the JSON, or the text of a refusal."""
        line = self.wait(number, seconds)
        if line["isError"]:
            return line["text"]
        return json.loads(line["text"])

    def tool(self, name, **given):
        return self.answer(self.ask(name, **given))

    @property
    def start(self):
        return json.loads((self.place / "start.json").read_text())

    @property
    def typed(self):
        try:
            return (self.place / "typed").read_bytes().decode()
        except FileNotFoundError:
            return ""

    def end(self):
        self.do("exit")
        if self.child:
            self.child.wait(5)


class Claude(Werf):
    """Werf with the stand-in installed."""

    def __init__(self, files=None, facts=None, config=None, env=None, **more):
        self.children, self.env = [], env or {}
        super().__init__(files, facts, config, start=False)
        base = {"programs": {"terminals": ["Terminal"], "claude": str(self.launcher())}, "signedAs": ["claude"], "realInput": True}
        self.facts = {**base, **self.facts}
        self._facts()
        try:
            self.start()
        except BaseException:
            self.__exit__()
            raise

    def launcher(self):
        """The variables that a stand-in needs come from a file, for Werf starts it with its own."""
        place = self.folder / "bin/claude"
        place.parent.mkdir(exist_ok=True)
        text = STANDIN.read_text().replace('import json, os,', 'import os; os.environ.update(' + repr(self.variables()) + ')\nimport json, os,', 1)
        place.write_text(text)
        place.chmod(0o755)
        return place

    def variables(self):
        return {"CLAUDE_TEST_LINK": LINK, "CLAUDE_TEST_SESSIONS": str(self.folder / "sessions"), **self.env}

    def stop(self, kill=True):
        super().stop(kill)
        for child in self.children if kill else []:
            if child.poll() is None:
                child.kill()
            child.wait()

    def lower_tabs(self, half=0):
        return self.state()["lower"]["halves"][half]["tabs"]

    def claude(self, folder=None):
        """A new Claude tab, and the session in it."""
        old = {tab["pid"] for half in self.state()["lower"]["halves"] for tab in half["tabs"]}
        self.key("cmd+opt+j")
        def new():
            return [t for half in self.state()["lower"]["halves"] for t in half["tabs"] if t["kind"] == "claude" and t["pid"] and t["pid"] not in old]
        return Session(self, until(new, "no Claude tab", 10)[0]["pid"])

    def outside(self, folder="Documents", app="Warp", name=None, tab=None):
        env = {**{k: v for k, v in os.environ.items() if k != "WARP_FOCUS_URL"}, **({"WARP_FOCUS_URL": tab} if tab else {}), "HOME": str(self.home), "WERF_TEST_FOLDER": str(self.folder)}
        if name:
            env["CLAUDE_TEST_NAME"] = name
        child = subprocess.Popen([self.folder / "bin/claude"], cwd=self.path(folder), env=env, stdin=subprocess.DEVNULL,
            stdout=subprocess.DEVNULL, stderr=self.log)
        self.children.append(child)
        self.world(sessionApps={**self.facts.get("sessionApps", {}), str(child.pid): app})
        return Session(self, child.pid, child)

    def sessions(self):
        return self.state()["sessions"]

    def notice(self, key):
        """The id of a button in the notices."""
        def found():
            return [name for name in self.ids("notice:") if name.endswith(":" + key)]
        return until(found, f"no button {key}")[0]
