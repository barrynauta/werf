"""Runs WerfTest.app in a folder of its own and drives it as a person would. See docs/TESTING.md."""
import atexit, json, os, pathlib, re, shutil, subprocess, tempfile, time

WORK = pathlib.Path(__file__).resolve().parents[2]
APP = WORK / "build/WerfTest.app/Contents/MacOS/WerfTest"
STAGE = WORK / f".build/out/Products/{os.environ.get('WERF_STAGE_BUILD', 'Debug')}/werf-stage"
# With WERF_STAGE=1 the driver is inside the app, so no open screen is needed.
IS_STAGE = os.environ.get("WERF_STAGE") == "1"
# WERF_VIRTUAL=1 says that this is a virtual Mac. What only measures time then warns, and waiting may take longer.
IS_VIRTUAL = os.environ.get("WERF_VIRTUAL") == "1"
DRIVE = WORK / ".build/out/Products/Release/werf-drive"


def stage_parts():
    """What a bundle holds beside the program: the files, and the helper also in the plugin."""
    helper = STAGE.parent / "WerfLinkTest"
    place = pathlib.Path(os.environ.get("WERF_STAGE_PARTS") or WORK / f".build/stage-parts/{os.getpid()}")
    shutil.copytree(WORK / "Sources/Werf/Resources", place, dirs_exist_ok=True)
    (place / "claude/werf/bin").mkdir(parents=True, exist_ok=True)
    shutil.copy2(helper, place / "claude/werf/bin/WerfLink")
    atexit.register(shutil.rmtree, place, True)
    return {"WERF_STAGE_HELPER": str(helper), "WERF_STAGE_RESOURCES": str(place)}


PARTS = stage_parts() if IS_STAGE else {}
TEXTS = {}
for part in json.loads((WORK / "Sources/Werf/Resources/texts.json").read_text()).items():
    TEXTS[part[0]] = part[1]


class Failed(Exception):
    pass


def until(test, why, seconds=5):
    end = time.time() + seconds * (3 if IS_VIRTUAL else 1)
    while True:
        result = test()
        if result:
            return result
        if time.time() > end:
            raise Failed(f"{why}: {result!r}")
        time.sleep(0.03)


class Werf:
    def __init__(self, files=None, facts=None, config=None, start=True):
        self.folder = pathlib.Path(os.path.realpath(self.new_folder()))
        self.home = self.folder / "home"
        for name in ("Downloads", "Documents", "Desktop", "Applications"):
            (self.home / name).mkdir(parents=True)
        (self.folder / "config").mkdir()
        for name, text in (files or {}).items():
            self.write(name, text)
        for name, entries in (config or {}).items():
            data = {"format": f"werf.{name}", "version": 1, "entries": [{"changed": "2025-01-01T00:00:00Z", **entry} for entry in entries]}
            (self.folder / f"config/{name}.json").write_text(json.dumps(data))
        self.facts = facts or {}
        self._facts()
        self.app = self.drive = None
        self.number = 0
        if start:
            try:
                self.start()
            except BaseException:
                self.__exit__()
                raise

    def new_folder(self):
        return tempfile.mkdtemp(prefix="werf-app-")

    def __enter__(self):
        return self

    def __exit__(self, *_):
        self.stop()
        shutil.rmtree(self.folder, ignore_errors=True)

    # Files

    def path(self, name):
        return self.home / name

    def write(self, name, text=""):
        place = self.path(name)
        if name.endswith("/"):
            place.mkdir(parents=True, exist_ok=True)
        else:
            place.parent.mkdir(parents=True, exist_ok=True)
            place.write_text(text)
        return place

    def text(self, name):
        try:
            return self.path(name).read_text()
        except (FileNotFoundError, NotADirectoryError):
            return None

    def has(self, name, text=None, seconds=5):
        until(lambda: os.path.lexists(self.path(name)) and (text is None or self.text(name) == text), f"{name} is not there with {text!r}", seconds)

    def gone(self, name, seconds=5):
        until(lambda: not os.path.lexists(self.path(name)), f"{name} is still there", seconds)

    def trash(self):
        return sorted(p.name for p in (self.folder / ".werf-test-trash").iterdir())

    def config(self, name):
        try:
            return json.loads((self.folder / f"config/{name}.json").read_text())
        except FileNotFoundError:
            return None

    # The app

    def start(self, wait="left:list"):
        self.log = open(self.folder / "log.txt", "ab")
        pipes = {"stdin": subprocess.PIPE, "stdout": subprocess.PIPE, "text": True, "bufsize": 1}
        if IS_STAGE:
            words = [STAGE, "--test-folder", self.folder, WORK / "Sources/Werf/Resources/texts.json"]
            self.app = self.drive = subprocess.Popen(words, stderr=self.log, env={**os.environ, **PARTS}, **pipes)
        else:
            self.app = subprocess.Popen([APP, "--test-folder", self.folder], stdout=self.log, stderr=self.log)
            self.drive = subprocess.Popen([DRIVE, str(self.app.pid), "-k"], **pipes)
        self.lines_before = len(self.seen())
        if wait:
            self.do(f"front {wait}", "corner")
            until(lambda: self.seen("time", what="ready"), "not ready", 10)

    def stop(self, kill=True):
        if self.drive:
            if IS_STAGE and kill:
                self.app.kill()
            try:
                self.drive.stdin.close()
            except BrokenPipeError:
                pass
            self.drive.wait()
            self.drive.stdout.close()
            self.drive = None
        if self.app and kill:
            self.app.kill()
        if self.app:
            self.app.wait(10)
            self.log.close()
            self.app = None

    def quit(self):
        try:
            self.do("key cmd+q")
        except Failed:
            if not IS_STAGE:  # there the driver ends with the app
                raise
        until(lambda: self.app.poll() is not None, "does not quit", 8)
        assert self.app.returncode == 0, self.app.returncode
        self.stop(kill=False)

    def do(self, *steps):
        """Runs steps of werf-drive and gives what they print."""
        output = []
        for step in steps:
            self.drive.stdin.write(step + "\n")
            while (line := self.drive.stdout.readline().rstrip("\n")) != ".":
                if not line and self.drive.poll() is not None:
                    if IS_STAGE and self.app.returncode == -9:
                        return ""  # the app was asked to die here
                    raise Failed(f"the driver ended at: {step}")
                output.append(line)
            if any(line.startswith("FAIL") for line in output):
                raise Failed("\n".join(output[-2:]))
            if not IS_STAGE and step.replace('"', '').startswith(("press context:", "press arrange.", "press col.")):
                time.sleep(0.6)  # a menu that fades away still takes the clicks
        return "\n".join(output)

    def words(self, name):
        return self.do(f'is "{name}"').split(": ", 1)[1]

    def row(self, name, *words, seconds=5):
        """Waits until a row, with the parts in it, holds these words."""
        until(lambda: all(word in self.do(f'row "{name}"') for word in words), f"{name} without {words}", seconds)

    def ids(self, start=""):
        return dict(line.split("\t", 1) for line in self.do(f'ids "{start}"').splitlines() if "\t" in line)

    def expect(self, name, *texts):
        for text in texts:
            self.do(f'expect "{name}" "{text}"')

    def says(self, key, seconds=5, where=("message", "notice:"), **values):
        """Waits for a text of texts.json in the messages; a {part} without a value may be anything."""
        text = TEXTS[key]
        for name, value in values.items():
            text = text.replace("{" + name + "}", str(value))
        parts = [part for part in re.split(r"\{\w+\}", text) if part.strip()]
        last = []
        def test():
            last[:] = [words for start in where for words in self.ids(start).values()]
            return any(all(part in words for part in parts) for words in last)
        try:
            until(test, "", seconds)
        except Failed:
            raise Failed(f"nobody says {text!r}, but {last}")

    def missing(self, name, seconds=5):
        self.do(f'gone "{name}" {seconds}')

    def rows(self, side="left"):
        start = f"{side}:row:"
        return [name[len(start):] for name in self.ids(start)]

    def key(self, *keys):
        self.do(*[f"key {key}" for key in keys])
        # A panel or window that goes away still takes a click that comes at once.
        if not IS_STAGE and keys[-1] in ("space", "esc", "cmd+w"):
            time.sleep(0.3)  # macOS takes a window or a menu off the screen a moment later, and it takes clicks until then

    def select(self, *names, side="left"):
        if not IS_STAGE:
            time.sleep(0.3)
        self.do(f'click "{side}:row:{names[0]}" 0.3', *[f'cmdclick "{side}:row:{name}" 0.3' for name in names[1:]])
        until(lambda: sorted(self.pane(side)["selected"]) == sorted(names), f"{names} are not selected")

    # The seams of ARCHITECTURE 5.9

    def seen(self, kind=None, **fields):
        try:
            # Not splitlines: a block of a page has line breaks of another kind (U+2028) in it.
            lines = [line for line in (self.folder / "seen.jsonl").read_text().split("\n") if line]
        except FileNotFoundError:
            return []
        lines = [json.loads(line) for line in lines]
        if kind is None:
            return lines
        return [l for l in lines if l["seen"] == kind and all(l.get(k) == v for k, v in fields.items())]

    def _facts(self):
        new = self.folder / "test.json.new"
        # A virtual Mac may have Reduce Motion on, so a test that wants it says so.
        new.write_text(json.dumps({"reduceMotion": False, **self.facts}))
        new.rename(self.folder / "test.json")

    def world(self, **facts):
        """Changes test.json; a value of None takes a field out."""
        count = len(self.seen("test"))
        self.facts = {k: v for k, v in {**self.facts, **facts}.items() if v is not None}
        self._facts()
        until(lambda: len(self.seen("test")) > count, "test.json was not read", 2)

    def command(self, do, seconds=8, **fields):
        self.number += 1
        name = str(self.number)
        with open(self.folder / "do.jsonl", "a") as file:
            file.write(json.dumps({"id": name, "do": do, **fields}) + "\n")
        def answer():
            return [l for l in self.seen() if l.get("id") == name]
        line = until(answer, f"no answer to {do}", seconds)[0]
        if line["seen"] == "error":
            raise Failed(line["why"])
        return line

    def state(self):
        return self.command("state")["state"]

    def pane(self, side):
        return self.state()["panes"][side]


def equal(one, other):
    if one != other:
        raise Failed(f"{one!r} is not {other!r}")


class Disk:
    """A disk image that is really mounted, shared by the scenarios of one run."""
    made = {}

    @classmethod
    def get(cls, name="Stick", kind="APFS", size="60m"):
        if name not in cls.made:
            cls.made[name] = cls(name, kind, size)
        disk = cls.made[name]
        for item in disk.path.iterdir():
            if item.name.startswith(".") and not item.name.endswith(".partial"):
                continue
            shutil.rmtree(item) if item.is_dir() and not item.is_symlink() else item.unlink()
        shutil.rmtree(disk.path / ".werf-test-trash", ignore_errors=True)
        return disk

    def __init__(self, name, kind, size):
        self.name = name
        self.folder = pathlib.Path(os.path.realpath(tempfile.mkdtemp(prefix="werf-disk-")))
        self.path = self.folder / name
        self.path.mkdir()
        self.image = self.folder / f"{name}.dmg"
        layout = ["-layout", "NONE"] if kind == "ExFAT" else []
        self.run("create", "-size", size, "-fs", kind, "-volname", name, *layout, str(self.image))
        self.attach()
        atexit.register(self.remove)

    @staticmethod
    def run(*words):
        # hdiutil fails now and then while another process makes a disk too.
        for attempt in range(4):
            if subprocess.run(["/usr/bin/hdiutil", *words], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode == 0:
                return
            time.sleep(1)
        raise Failed(f"hdiutil {words[0]} does not work")

    def attach(self):
        self.run("attach", "-nobrowse", "-mountpoint", str(self.path), str(self.image))

    def detach(self):
        self.run("detach", "-force", str(self.path))

    def remove(self):
        if os.path.ismount(self.path):
            self.detach()
        if not os.path.ismount(self.path):
            shutil.rmtree(self.folder)

    def fact(self, **more):
        return {"name": self.name, "path": str(self.path), "kind": "external", **more}

    def write(self, name, text=""):
        place = self.path / name
        place.parent.mkdir(parents=True, exist_ok=True)
        place.write_text(text)
        return place
