"""The two screen times of phase 4 (US-35/AC19, US-37/AC15): their set-up, and opening a zip 20 times."""
import os
import zipfile

from behave import given, when

from ui import eventually


def _many(folder, first, count):
    folder.mkdir(parents=True, exist_ok=True)
    for i in range(first, first + count):
        path = folder / f"f{i:05}.txt"
        os.close(os.open(path, os.O_CREAT | os.O_WRONLY, 0o644))
        os.utime(path, (1766664000, 1766664000))


@given("a test folder with two folders of 10,000 items each, with half of the names the same")
def two_folders(context):
    x = context.ui
    _many(x.path("home/cmpl"), 0, 10000)
    _many(x.path("home/cmpr"), 5000, 10000)
    x.show(left=x.path("home/cmpl"), right=x.path("home/cmpr"))


@given("a test folder with a zip of 20,000 items")
def big_zip(context):
    x = context.ui
    x.mkdir("home/zips")
    with zipfile.ZipFile(x.path("home/zips/many.zip"), "w") as z:
        for i in range(20000):
            z.writestr(f"f{i:05}.txt", b"x")


@when("the zip is opened in a pane 20 times")
def open_zip(context):
    x = context.ui
    x.show(left=x.path("home/zips"))

    def times():
        return [t["ms"] for t in x.seen("time") if t.get("what") == "zipShown"]

    out = []
    for _ in range(20):
        before = len(times())
        x.click_row("left", "many.zip")
        x.key("cmd+down")
        out.append(eventually(lambda: times()[before:], "a time line zipShown", 30, 0.05)[-1])
        x.key("cmd+up")
        x.wait_state(lambda s: not s["panes"]["left"].get("zip"), "the zip is left", 30)
    context.ms = {"zipShown": out}
