"""US-52 and US-53 in the app: the four plugins of the repository, put in place by their own install steps."""
import json, os, pathlib, stat, subprocess, sys, time
from plugins import Werf, approve, close_tab, info, is_now, open_tab, pick
from things import pdf
from werf import TEXTS, WORK, equal, until


def install(w, *ids):
    """The install step of each plugin, as a user runs it. The clean Mac of the tests has only what was built."""
    for id in ids:
        step = subprocess.run([WORK / f"plugins/{id}/install.sh", w.folder / "state/plugins"], capture_output=True, text=True, env={**os.environ, "WERF_TEST_FOLDER": str(w.folder)})
        assert step.returncode == 0, step.stderr


def pages(file):
    """The widths of the pages, which the made-up PDFs use as their numbers."""
    import re
    found = re.findall(rb"/MediaBox\s*\[\s*0\s+0\s+([\d.]+)", file.read_bytes())
    return [int(float(width)) for width in found if width != b"612"]  # the size that macOS gives to a page without one


def column(w, id):
    w.do('menu "left:column:name"', f'press "col.plugin:{id}"', f'wait "left:column:plugin:{id}"')


def mark(w, name):
    return next(m["plugin"] for m in w.pane("left")["marks"] if m["name"] == name)


def us52_approval_and_rename():
    with Werf({f"{n}.jpg": n for n in "abc"} | {"d.txt": "d"}) as w:
        os.utime(w.path("d.txt"), (1798545600, 1798545600))  # 29 Dec 2026, 12:00 UTC
        install(w, "rename-pattern", "pdf-merge-split", "note-facts")
        open_tab(w)
        for id, reads in {"rename-pattern": False, "pdf-merge-split": True, "note-facts": True}.items():
            is_now(w, "waiting", id)
            w.do(f"click settings:plugin:{id}:approve", "wait plug.ok.go", "wait plug.ok.contained")
            w.do("wait plug.ok.contents") if reads else w.missing("plug.ok.contents", 0)
            w.key("esc")
            w.missing("plug.ok.go")
        close_tab(w)
        approve(w, "rename-pattern")
        def go(pattern, *names):
            pick(w, *names, id="rename-pattern", name="rename")
            w.do("wait bar.input", f'type "{pattern}"')
            w.key("return")
        go("Trip {n}", "a.jpg", "b.jpg", "c.jpg")
        w.do(*[f'wait "left:ghost:Trip {n}.jpg"' for n in (1, 2, 3)])
        w.key("return")
        for n, text in enumerate("abc", 1):
            w.has(f"Trip {n}.jpg", text)
        w.key("cmd+z")
        for text in "abc":
            w.has(f"{text}.jpg", text)
        go("{date} {name}", "d.txt")
        w.do('wait "left:ghost:2026-12-29 d.txt"')
        w.key("esc")
        go("a/b", "d.txt")
        w.says("plug.cannot", name="Rename by Pattern", reason="a name cannot hold / or :")
        w.has("d.txt", "d")
        go("Trip", "a.jpg", "b.jpg")  # AC4
        w.do("wait ghost.choose.one", 'wait "left:ghost:Trip.jpg"')
        w.key("esc")
        w.has("a.jpg", "a")


def us52_pdfs():
    with Werf() as w:
        pdf(w.path("one.pdf"), [201, 202])
        pdf(w.path("two.pdf"), [301, 302, 303])
        w.write("bad.pdf", "%PDF-1.4 broken")
        install(w, "pdf-merge-split")
        approve(w, "pdf-merge-split")
        go = lambda name, *files: pick(w, *files, id="pdf-merge-split", name=name)
        go("merge", "one.pdf", "two.pdf")
        w.do("wait left:ghost:Merged.pdf")
        w.gone("Merged.pdf")
        w.key("return")
        w.has("Merged.pdf")
        equal(pages(w.path("Merged.pdf")), [201, 202, 301, 302, 303])
        go("split", "two.pdf")
        w.do('wait "left:ghost:two 1.pdf"')
        w.key("return")
        for n in (1, 2, 3):
            w.has(f"two {n}.pdf")
        w.key("cmd+z")
        for n in (1, 2, 3):
            w.gone(f"two {n}.pdf")
        equal([n for n in w.trash() if n.startswith("two ")], ["two 1.pdf", "two 2.pdf", "two 3.pdf"])
        go("merge", "bad.pdf", "one.pdf")
        w.says("plug.cannot", name="PDF Merge and Split", reason="bad.pdf is protected or damaged")
        equal(info(w, "pdf-merge-split")["faults"], 0)


def us52_notes():
    files = {f"{i}.md": f"---\ntype: kind {i}\ndate: 2026-0{9 - i}-01T12:00:00Z\n---\nText\n" for i in range(1, 5)}
    with Werf(files | {"none.md": "Text", "t.txt": "---\ntype: x\n---\n"}) as w:
        install(w, "note-facts")
        approve(w, "note-facts")
        w.key("cmd+\\")
        w.missing("right:list")
        time.sleep(0.3)  # A menu that opens while the pane still grows closes at once. No hand is that fast.
        column(w, "note-facts.type")
        column(w, "note-facts.date")
        until(lambda: mark(w, "1.md") == {"note-facts.type": "kind 1", "note-facts.date": "2026-08-01T12:00:00Z"}, lambda: mark(w, "1.md"))
        for name in ("none.md", "t.txt"):
            equal(set(mark(w, name).values()), {None})
        w.do('press "left:column:plugin:note-facts.date"')
        until(lambda: [n for n in w.rows() if n.endswith(".md")] == ["4.md", "3.md", "2.md", "1.md", "none.md"], w.rows())


def us53_search():
    with Werf({"Notes/tide.md": "x", "Notes/b.md": "y"}, start=False) as w:
        qmd = w.folder / "qmd"
        hits = [{"file": str(w.path("Notes/tide.md")), "title": "Mind the Tide"}, {"file": str(w.path("Notes/gone.md")), "title": "Gone"}, {"file": str(w.path("Notes/b.md"))}]
        qmd.write_text(f"#!/bin/sh\necho \"$2\" >> \"$WERF_PLUGIN_DATA/asked\"\n[ \"$2\" = slow ] && sleep 12\ncat <<'END'\n{json.dumps(hits)}\nEND\n")
        qmd.chmod(0o755)
        w.start()
        install(w, "qmd-search")
        open_tab(w)
        w.do("click settings:plugin:qmd-search:approve", "wait plug.ok.open")
        w.expect("plug.ok.writes", str(w.home / ".cache/qmd"))
        w.do("click plug.ok.go")
        is_now(w, "on", "qmd-search")
        close_tab(w)
        section = "sidebar:plugin:qmd-search.search"
        equal(w.seen("pluginStarted"), [])  # AC6
        w.do(f'press "{section}:title"', f'wait "{section}:field"')
        def ask(words):
            w.do(f'click "{section}:field"')
            w.key("cmd+a")
            w.do(f'type "{words}"')
            w.key("return")
        ask("mind the tide")
        until(lambda: any("qmd is not installed" in words for words in w.ids("").values()), "nobody says that qmd is missing")
        equal(info(w, "qmd-search")["faults"], 0)
        w.world(programs={"qmd": str(qmd)})
        ask("mind the tide")
        w.do(f'wait "{section}:1"')
        w.expect(f"{section}:1", "Mind the Tide")
        w.expect(f"{section}:2", "b.md")
        w.missing(f"{section}:3", 0)
        equal((w.folder / "state/plugin-data/qmd-search/asked").read_text(), "mind the tide\n")
        w.do(f'press "{section}:1"')
        until(lambda: w.pane("left")["selected"] == ["tide.md"] and w.pane("left")["folder"] == str(w.path("Notes")), "not opened")
        w.world(pluginTimes={"source": 1})
        ask("slow")
        w.says("plug.fault.msg", name="qmd Search", fault="it gave no answer in 1 seconds")
        equal(info(w, "qmd-search")["faults"], 1)
        w.missing(f"{section}:1")
