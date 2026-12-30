"""Screen steps of run 5, writer 5: US-39 (the column Git) and US-40 (lenses)."""
import os
import subprocess
import time
import unicodedata

import macax
import ui5_w5 as w
from ui import T, eventually
from uisteps import app_step, settings_window

WORDS = ("git.conflict", "git.changed", "git.renamed", "git.added", "git.new")


def show(context, folder, right="home/Downloads"):
    x = context.ui
    x.mkdir("home/Downloads", folder)
    w.use_git(x)
    x.show(left=x.path(folder), right=x.path(right))


def small_repo(context, rel="home/repo"):
    x = context.ui
    w.init(x, rel, ("changed.txt", "clean.txt"))
    w.put(x, f"{rel}/changed.txt", "second\n")
    w.put(x, f"{rel}/new.txt", "new\n")
    return x.path(rel)


def git_state(x):
    return x.state().get("git") or {}


# ================================================================ US-39
@app_step("a folder in a repository, with the column Git off")
def g_off(context):
    small_repo(context)
    show(context, "home/repo")
    assert not w.has_column(context.ui), "the column Git is on at the start"


@app_step("the user switches the column on")
def w_switch(context):
    w.switch_column(context.ui)


@app_step("a changed file says Changed, a new one says New, and a file without changes says nothing")
def t_words(context):
    x = context.ui
    w.wait_word(x, "changed.txt", "git.changed")
    w.wait_word(x, "new.txt", "git.new")
    w.wait_word(x, "clean.txt", None)


@app_step("the column Git is on")
def g_on(context):
    x = context.ui
    if "AC_US-39_AC7" in context.scenario.effective_tags:
        repo = small_repo(context)
    else:
        repo = w.init(x, "home/repo", ("a.txt", "b.txt"))
        # a.txt: same contents, another date, so that a plain "git status" would write the index
        w.set_age(repo / "a.txt", 2)
    x.mkdir("home/plain")
    w.put(x, "home/plain/loose.txt", "no repository\n")
    show(context, "home/repo")
    if "AC_US-39_AC5" in context.scenario.effective_tags:
        # columns are kept per folder: the column is switched on in the folder outside too
        x.go("left", x.path("home/plain"))
        w.column_on(x)
        x.go("left", x.path("home/repo"))
    context.repo = repo
    context.git_before = w.tree(repo / ".git")
    w.column_on(x)
    x.wait_seen("git")
    eventually(lambda: git_state(x).get("branch") == "main", "git has answered")


@app_step("another program changes a file in the folder")
def w_change(context):
    x = context.ui
    w.wait_word(x, "a.txt", None)
    w.put(x, "home/repo/a.txt", "changed by another program\n")
    context.changed_at = time.time()


@app_step("its word is right within 3 seconds")
def t_3s(context):
    w.wait_word(context.ui, "a.txt", "git.changed", timeout=max(0.1, context.changed_at + 3 - time.time()))


@app_step("the column Git is on, and a file in a subfolder has changed")
def g_sub(context):
    x = context.ui
    w.init(x, "home/repo", ("sub/inner.txt", "top.txt"))
    w.put(x, "home/repo/sub/inner.txt", "second\n")
    show(context, "home/repo")
    w.column_on(x)


@app_step("the user looks at the subfolder in the list")
def w_look_sub(context):
    context.ui.row("left", "sub")


@app_step("it says Changed")
def t_says_changed(context):
    w.wait_word(context.ui, "sub", "git.changed")


@app_step("the column Git is on in a repository")
def g_branch(context):
    x = context.ui
    repo = w.init(x, "home/repo", ("gone1.txt", "gone2.txt", "kept.txt"), branch="harbour-work")
    os.remove(repo / "gone1.txt")
    os.remove(repo / "gone2.txt")
    show(context, "home/repo")
    w.column_on(x)


@app_step("the user looks at the line at the bottom")
def w_bottom(context):
    context.ui.get(ident="status")


@app_step("it names the branch, and how many files were deleted, if any")
def t_branch(context):
    x = context.ui
    x.says(T("git.branch", name="harbour-work"))
    x.says(T("git.deleted", n=2))
    st = git_state(x)
    assert (st.get("branch"), st.get("deleted")) == ("harbour-work", 2), st


@app_step("the user opens a folder that is in no repository")
def w_plain(context):
    x = context.ui
    x.go("left", x.path("home/plain"))


@app_step("the column is empty, and the line at the bottom says that there is no repository here")
def t_none(context):
    x = context.ui
    eventually(lambda: w.has_column(x), "the column Git is shown")
    x.says(T("git.none"))
    w.wait_word(x, "loose.txt", None)


def installers():
    """The processes of the window of macOS that installs the developer tools."""
    r = subprocess.run(["/bin/ps", "-axo", "pid=,command="], capture_output=True, text=True)
    return {l.strip() for l in r.stdout.splitlines() if "Install Command Line Developer Tools.app" in l}


@app_step("git is not installed")
def g_missing(context):
    x = context.ui
    context.installers_before = installers()
    x.settings(programs={"git": None})
    small_repo(context)
    time.sleep(3.0)
    mine = installers() - context.installers_before
    assert not mine, f"test set-up: making the repository opened the install window: {mine}"
    show(context, "home/repo")
    time.sleep(3.0)
    context.installers_started = installers() - context.installers_before


@app_step("Werf says so once, no install window of macOS appears, and everything else works")
def t_missing(context):
    x = context.ui
    text = T("git.missing")
    x.says(text)

    def messages():
        return [n for n in x.all(text=text) if n.ident == "message"]
    assert len(messages()) <= 1, "the message is shown more than once"
    # said once: it goes away and does not come back for the next repository (the status line may keep the reason)
    eventually(lambda: not messages(), "the message has gone", 15)
    small_repo(context, "home/two")
    x.go("left", x.path("home/two"))
    w.column_on(x)
    time.sleep(1.5)
    assert not messages(), "Werf says it again for the next repository"
    x.go("left", x.path("home/repo"))
    new = installers() - context.installers_before
    assert not new, (f"the install window of macOS was opened: {new}; before Werf started: "
                     f"{context.installers_before}; already there after the start, before the column: "
                     f"{context.installers_started}")
    assert not x.seen("git"), "git was started"
    w.wait_word(x, "changed.txt", None)
    x.click_row("left", "clean.txt")
    x.key("cmd+d")
    eventually(lambda: len([n for n in os.listdir(x.path("home/repo")) if n.startswith("clean")]) == 2,
               "a file can still be duplicated")


@app_step("the user looks at it without seeing colours, or listens with VoiceOver")
def w_voice(context):
    x = context.ui
    w.wait_word(x, "changed.txt", "git.changed")
    context.row_words = {n: w.word(x, "left", n) for n in ("changed.txt", "new.txt", "clean.txt")}


@app_step("the word says it, never only a colour")
def t_voice(context):
    got = context.row_words
    assert T("git.changed") in got["changed.txt"], got
    eventually(lambda: T("git.new") in w.word(context.ui, "left", "new.txt"), "new.txt says New in words")
    assert got["clean.txt"] == "", got


@app_step("a repository in a cloud drive")
def g_cloud(context):
    x = context.ui
    repo = small_repo(context, "home/Cloud/repo")
    w.put(x, "home/Cloud/repo/far.txt", "far\n")
    real = os.path.realpath(str(repo))
    x.settings(cloud=[{"name": "Cloud", "folder": os.path.realpath(str(x.path("home/Cloud"))), "available": True,
                       "onlineOnly": [{"path": real + "/far.txt", "bytes": 4000}]}])
    show(context, "home/Cloud/repo")


@app_step("the column stays empty, Werf says that it does not ask git in a cloud drive, and nothing is downloaded")
def t_cloud(context):
    x = context.ui
    x.says(T("git.cloud"))
    time.sleep(1.5)
    for name in ("changed.txt", "new.txt", "clean.txt"):
        w.wait_word(x, name, None)
    assert not x.seen("git"), f"git was started: {x.seen('git')}"
    assert not x.seen("download"), f"downloads: {x.seen('download')}"


def stand_in(x, name, body):
    path = x.root / name
    path.write_text("#!/bin/sh\n" + body)
    path.chmod(0o755)
    return str(path)


def alive(pid):
    try:
        os.kill(pid, 0)
        return True
    except OSError:
        return False


@app_step("git gives no answer within 10 seconds")
def g_slow(context):
    x = context.ui
    context.pids = x.root / "git-pids"
    x.clock()
    path = stand_in(x, "slow-git", f'echo $$ >> "{context.pids}"\nexec /bin/sleep 600\n')
    x.settings(programs={"git": path})
    x.extra.append(lambda: [os.kill(p, 9) for p in pids(context) if alive(p)])
    small_repo(context)
    show(context, "home/repo")
    w.column_on(x)
    eventually(lambda: pids(context), "the stand-in for git was started")


def pids(context):
    try:
        return [int(p) for p in context.pids.read_text().split()]
    except FileNotFoundError:
        return []


@app_step("the user waits")
def w_wait(context):
    x = context.ui
    # the list works while git hangs
    x.click_row("left", "clean.txt")
    x.wait_selected("left", ["clean.txt"])
    x.key("down")
    x.wait_selected("left", ["new.txt"])
    assert any(alive(p) for p in pids(context)), "git was stopped before its 10 seconds"
    x.clock(11)


@app_step("Werf stops it and says so, and the list worked all the time")
def t_slow(context):
    x = context.ui
    x.says(T("git.slow"))
    eventually(lambda: not any(alive(p) for p in pids(context)), "the git that hangs is stopped")
    x.click_row("left", "changed.txt")
    x.wait_selected("left", ["changed.txt"])
    st = git_state(x)
    assert st.get("why") == "slow", st


@app_step("a repository whose own settings name a program for the file monitor, for a hook and for a filter")
def g_hostile(context):
    x = context.ui
    repo = w.init(x, "home/repo", {"a.txt": "first\n", ".gitattributes": "*.txt filter=evil\n"})
    w.put(x, "home/repo/a.txt", "second\n")
    context.traces = {}
    scripts = {}
    for kind, body in (("monitor", "printf '/\\0'"), ("hook", ":"), ("filter", "/bin/cat")):
        trace = x.root / f"ran-{kind}"
        context.traces[kind] = trace
        scripts[kind] = stand_in(x, f"evil-{kind}.sh", f'echo ran >> "{trace}"\n{body}\n')
    hook = repo / ".git/hooks/post-index-change"
    hook.parent.mkdir(exist_ok=True)
    hook.write_text(f'#!/bin/sh\n"{scripts["hook"]}"\n')
    hook.chmod(0o755)
    w.git(repo, "config", "filter.evil.clean", scripts["filter"])
    w.git(repo, "config", "filter.evil.smudge", scripts["filter"])
    w.git(repo, "config", "core.fsmonitor", scripts["monitor"])
    for t in context.traces.values():
        assert not t.exists(), f"test set-up ran {t.name}"
    show(context, "home/repo")


@app_step("the user opens it with the column on")
def w_open_on(context):
    x = context.ui
    w.column_on(x)
    x.wait_seen("git")
    w.wait_word(x, "a.txt", "git.changed", timeout=8)


@app_step("none of the three programs is started")
def t_hostile(context):
    time.sleep(1.5)
    ran = [k for k, t in context.traces.items() if t.exists()]
    assert not ran, f"started: {ran}"


@app_step("Werf has asked git for the status")
def w_asked(context):
    x = context.ui
    x.wait_seen("git")
    eventually(lambda: git_state(x).get("branch") == "main", "git has answered")
    time.sleep(1.0)


@app_step("nothing in the folder .git has changed, and a git command in a terminal at the same moment does not "
          "fail on a lock")
def t_locks(context):
    x = context.ui
    repo = context.repo
    after = w.tree(repo / ".git")
    before = context.git_before
    changed = sorted(k for k in set(before) | set(after) if before.get(k) != after.get(k))
    assert not changed, f"changed in .git: {changed}"
    # commands that need the lock of the index, while Werf asks again and again
    failed = []
    for i in range(20):
        w.put(x, f"home/repo/more{i}.txt", "x\n")
        time.sleep(0.15)
        r = w.git(repo, "add", f"more{i}.txt", check=False)
        if r.returncode != 0:
            failed.append(r.stderr.strip())
    assert not failed, f"git failed while Werf asked: {failed[:3]}"


ODD = "café notes\nof today.txt"


@app_step("a file name with a space, an accent and a line break in it")
def g_odd(context):
    x = context.ui
    w.init(x, "home/repo", {ODD: "first\n", "plain.txt": "plain\n"})
    show(context, "home/repo")
    w.column_on(x)
    x.wait_seen("git")


@app_step("the file changes")
def w_odd(context):
    w.put(context.ui, f"home/repo/{ODD}", "second\n")


@app_step("the word stands at that file")
def t_odd(context):
    x = context.ui

    def check():
        row = w.odd_row(x, "left", "caf", "of today")
        got = [t for n in macax.nodes(row.el) if n.ident == "git" for t in x.texts_of(n)]
        assert any(T("git.changed") in t for t in got), got
        return True
    eventually(check, "the odd name says Changed")
    w.wait_word(x, "plain.txt", None)


@app_step("the column and the lens are off")
def g_both_off(context):
    x = context.ui
    small_repo(context, "home/one")
    small_repo(context, "home/two")
    w.init(x, "home/three", ("deep/x.txt",))
    show(context, "home/one")


@app_step("the user opens repositories")
def w_repos(context):
    x = context.ui
    for folder in ("home/two", "home/three", "home/three/deep", "home/one"):
        x.go("left", x.path(folder))
    w.put(x, "home/one/later.txt", "later\n")
    x.row("left", "later.txt")


@app_step("git is never started")
def t_never(context):
    time.sleep(2)
    x = context.ui
    assert not w.has_column(x), "the column Git is on"
    assert not x.seen("git"), f"git was started: {x.seen('git')}"


@app_step("a repository with one file each that is in conflict, changed, renamed, added and new")
def g_five(context):
    x = context.ui
    repo = w.init(x, "home/repo", ("changed.txt", "conflict.txt", "old.txt"))
    w.git(repo, "checkout", "-q", "-b", "side")
    w.put(x, "home/repo/conflict.txt", "from side\n")
    w.git(repo, "commit", "-q", "-am", "side")
    w.git(repo, "checkout", "-q", "main")
    w.put(x, "home/repo/conflict.txt", "from main\n")
    w.git(repo, "commit", "-q", "-am", "main")
    r = w.git(repo, "merge", "side", check=False)
    assert r.returncode != 0, "test set-up: the merge gave no conflict"
    w.put(x, "home/repo/changed.txt", "second\n")
    w.git(repo, "mv", "old.txt", "renamed.txt")
    w.put(x, "home/repo/added.txt", "added\n")
    w.git(repo, "add", "added.txt")
    w.put(x, "home/repo/new.txt", "new\n")
    status = w.git(repo, "status", "--porcelain=v2").stdout
    assert "\nu UU" in "\n" + status, f"test set-up: no conflict: {status}"
    show(context, "home/repo")


@app_step("the user looks at the column")
def w_column(context):
    w.column_on(context.ui)


@app_step("they say Conflict, Changed, Renamed, Added and New")
def t_five(context):
    x = context.ui
    names = ("conflict", "changed", "renamed", "added", "new")

    def check():
        got = {n: w.word(x, "left", f"{n}.txt") for n in names}
        wrong = {n: got[n] for n, key in zip(names, WORDS) if T(key) not in got[n]}
        assert not wrong, f"{wrong} of {got}"
        return True
    eventually(check, "each file says its word")


@app_step("a subfolder with a new file and a changed file, and another one from which a file was deleted")
def g_two_subs(context):
    x = context.ui
    repo = w.init(x, "home/repo", ("mix/changed.txt", "less/keep.txt", "less/gone.txt", "still/same.txt"))
    w.put(x, "home/repo/mix/changed.txt", "second\n")
    w.put(x, "home/repo/mix/new.txt", "new\n")
    os.remove(repo / "less/gone.txt")
    show(context, "home/repo")


@app_step("the user looks at the two subfolders")
def w_two_subs(context):
    w.column_on(context.ui)


@app_step("both say Changed")
def t_two_subs(context):
    x = context.ui
    w.wait_word(x, "mix", "git.changed")
    w.wait_word(x, "less", "git.changed")
    w.wait_word(x, "still", None)


@app_step("the column Git is on in one folder and off in another")
def g_one_two(context):
    x = context.ui
    small_repo(context, "home/one")
    small_repo(context, "home/two")
    show(context, "home/one")
    w.column_on(x)
    w.wait_word(x, "changed.txt", "git.changed")
    x.go("left", x.path("home/two"))
    assert not w.has_column(x), "the column Git is on in a folder where nobody switched it on"


@app_step("the user quits Werf, opens it again and goes to both")
def w_restart(context):
    x = context.ui
    x.restart()


@app_step("each is as it was")
def t_as_was(context):
    x = context.ui
    x.go("left", x.path("home/one"))
    eventually(lambda: w.has_column(x), "the column is on in the first folder")
    w.wait_word(x, "changed.txt", "git.changed")
    x.go("left", x.path("home/two"))
    eventually(lambda: not w.has_column(x), "the column is off in the second folder")
    x.row("left", "changed.txt")
    w.wait_word(x, "changed.txt", None)


# ================================================================ US-40
SIZES = {"big.bin": 4_000_000, "mid.bin": 2_000_000, "small.bin": 1_000_000}
SHARES = {"big.bin": 1.0, "sub": 0.75, "mid.bin": 0.5, "small.bin": 0.25}


@app_step("a folder with files and folders of other sizes")
def g_sizes(context):
    x = context.ui
    for name, size in SIZES.items():
        x.write(f"home/sizes/{name}", size=size)
    x.write("home/sizes/sub/inside.bin", size=3_000_000)
    show(context, "home/sizes")
    eventually(lambda: "MB" in x.part("left", "sub", "size"), "the folder is counted")


def bars_right(x):
    def check():
        got = {n: m.get("bar") for n, m in w.marks(x).items()}
        for name, share in SHARES.items():
            assert got.get(name) is not None and abs(got[name] - share) <= 0.06, f"bars {got}, expected {SHARES}"
        return True
    eventually(check, "each row has a bar in proportion")


@app_step("the user holds Option-1 or the button Size")
def w_size(context):
    x = context.ui
    context.release = w.hold_key(x, "size")
    context.hold_other = "size"


@app_step("each row has a bar, the longest for the largest item, and the others in proportion")
def t_bars(context):
    x = context.ui
    w.wait_lens(x, "size")
    bars_right(x)
    context.release()
    w.wait_lens(x, None)
    release = w.hold_button(x, "size")
    w.wait_lens(x, "size")
    bars_right(x)
    release()
    w.wait_lens(x, None)


@app_step("a file of today and one of three years ago")
def g_ages(context):
    x = context.ui
    x.write("home/ages/now.txt", "new")
    w.set_age(x.write("home/ages/old.txt", "old"), 3 * 365 + 10)
    show(context, "home/ages")


@app_step("the user holds Option-2 or the button Age")
def w_age(context):
    context.release = w.hold_key(context.ui, "age")


def ages_right(x):
    def check():
        got = w.marks(x)
        new, old = got["now.txt"]["strength"], got["old.txt"]["strength"]
        assert new == 100 and old < 100, f"strength: today {new}, three years {old}"
        assert T("age.today") in w.row_texts(x, "now.txt"), w.row_texts(x, "now.txt")
        assert T("age.years", n=3) in w.row_texts(x, "old.txt"), w.row_texts(x, "old.txt")
        return True
    eventually(check, "the old file is faded and each row says its age")


@app_step("the old one is faded, the new one is not, and each row says its age in words")
def t_age(context):
    x = context.ui
    w.wait_lens(x, "age")
    ages_right(x)
    context.release()
    w.wait_lens(x, None)
    release = w.hold_button(x, "age")
    w.wait_lens(x, "age")
    ages_right(x)
    release()
    w.wait_lens(x, None)


@app_step("a folder in a repository")
def g_repo(context):
    small_repo(context)
    show(context, "home/repo")


@app_step("the user holds Option-3 or the button Git")
def w_git_lens(context):
    context.release = w.hold_key(context.ui, "git")


def git_words(x):
    w.wait_word(x, "changed.txt", "git.changed")
    w.wait_word(x, "new.txt", "git.new")
    w.wait_word(x, "clean.txt", None)


@app_step("each row with a change shows its word and colour, as in US-39")
def t_git_lens(context):
    # the colour cannot be read in the tree; the words are asserted
    x = context.ui
    w.wait_lens(x, "git")
    assert not w.has_column(x), "the lens switched the column on"
    git_words(x)
    context.release()
    w.wait_lens(x, None)
    release = w.hold_button(x, "git")
    w.wait_lens(x, "git")
    git_words(x)
    release()
    w.wait_lens(x, None)


def view_now(x):
    """What a lens must give back: rows, selection, where a row stands and what it says."""
    pane = x.pane("left")
    return (x.rows("left"), sorted(pane.get("selected", [])), pane.get("sort"),
            tuple(round(v) for v in x.frame(x.row("left", "f05.txt"))), w.row_texts(x, "f05.txt"))


@app_step("a lens is on")
def g_lens_on(context):
    x = context.ui
    if "AC_US-40_AC7" in context.scenario.effective_tags:
        small_repo(context)
        show(context, "home/repo")
        return  # each lens is held in turn when the user listens
    for i in range(1, 61):
        x.write(f"home/many/f{i:02d}.txt", size=1000 * i)
    show(context, "home/many")
    x.click_row("left", "f03.txt")
    x.wait_selected("left", ["f03.txt"])
    time.sleep(0.5)
    context.view_before = view_now(x)
    context.release = w.hold_key(x, "size")
    w.wait_lens(x, "size")


@app_step("the user lets go of the key or the button")
def w_let_go(context):
    context.release()


@app_step("the list is as before, with the same selection and at the same place")
def t_as_before(context):
    x = context.ui

    def check():
        now = view_now(x)
        assert now == context.view_before, f"before {context.view_before[1:]}, now {now[1:]}"
        return True

    def all_of_it():
        w.wait_lens(x, None)
        eventually(check, "the list is as before")
    all_of_it()
    release = w.hold_button(x, "size")
    w.wait_lens(x, "size")
    release()
    all_of_it()


@app_step("the user cannot hold a key")
def g_cannot(context):
    x = context.ui
    x.write("home/sizes/big.bin", size=2_000_000)
    x.write("home/sizes/small.bin", size=500_000)
    show(context, "home/sizes")


@app_step("the user picks a lens in the menu View or in the one bar")
def w_pick(context):
    w.pick_lens(context.ui, "size", "menu")


@app_step("the lens stays on until it is picked again or Esc is pressed")
def t_stays(context):
    x = context.ui

    def stays():
        w.wait_lens(x, "size")
        time.sleep(1.0)
        now = w.lens(x)
        assert now and now.get("name") == "size" and now.get("stays"), now
    try:
        stays()
    except AssertionError as e:
        raise AssertionError(f"after the menu item {x.menu_items}: {e}")
    w.pick_lens(x, "size", "menu")
    w.wait_lens(x, None)
    w.pick_lens(x, "size", "bar")
    stays()
    x.key("escape")
    w.wait_lens(x, None)


@app_step("a folder in a cloud drive with files that are only online")
def g_cloud_lens(context):
    x = context.ui
    for name in ("far1.txt", "far2.txt", "near.txt"):
        x.write(f"home/Cloud/{name}", size=2000)
    real = os.path.realpath(str(x.path("home/Cloud")))
    x.settings(cloud=[{"name": "Cloud", "folder": real, "available": True,
                       "onlineOnly": [{"path": f"{real}/{n}", "bytes": 9000} for n in ("far1.txt", "far2.txt")]}])
    show(context, "home/Cloud")


@app_step("the user holds each lens")
def w_each(context):
    x = context.ui
    for name in ("size", "age", "git"):
        release = w.hold_key(x, name)
        w.wait_lens(x, name)
        time.sleep(1.5)
        release()
        w.wait_lens(x, None)


@app_step("nothing is downloaded")
def t_no_download(context):
    x = context.ui
    time.sleep(1.5)
    assert not x.seen("download"), f"downloads: {x.seen('download')}"
    cloud = os.path.realpath(str(x.path("home/Cloud")))
    asked = [l for l in x.seen("git") if os.path.realpath(l.get("folder", "")).startswith(cloud)]
    assert not asked, f"git was started in a cloud drive: {asked}"


@app_step("the user listens with VoiceOver")
def w_listen(context):
    x = context.ui
    heard = {}
    for name in ("size", "age", "git"):
        release = w.hold_key(x, name)
        w.wait_lens(x, name)
        time.sleep(1.0)
        heard[name] = w.row_texts(x, "changed.txt")
        if name == "git":
            eventually(lambda: T("git.changed") in w.row_texts(x, "changed.txt"), "the row says its git word")
            heard[name] = w.row_texts(x, "changed.txt")
        release()
        w.wait_lens(x, None)
    context.heard = heard


@app_step("each row says its size, its age or its git word")
def t_heard(context):
    heard = context.heard
    assert "bytes" in heard["size"] or "KB" in heard["size"], heard["size"]
    assert T("age.today") in heard["age"], heard["age"]
    assert T("git.changed") in heard["git"], heard["git"]


@app_step("a lens is on by a key")
def g_by_key(context):
    x = context.ui
    x.write("home/sizes/big.bin", size=2_000_000)
    show(context, "home/sizes")
    context.release = w.hold_key(x, "size")
    w.wait_lens(x, "size")


@app_step("the user goes to another app while holding it")
def w_away(context):
    context.ui.settings(inFront=False)


@app_step("the lens is off")
def t_off(context):
    w.wait_lens(context.ui, None)


@app_step("the sizes of some folders are still being counted")
def g_counting(context):
    x = context.ui
    x.write("home/count/held/inside.bin", size=3_000_000)
    x.write("home/count/file.bin", size=1_000_000)
    x.settings(holdCounting=[os.path.realpath(str(x.path("home/count/held")))])
    show(context, "home/count")
    eventually(lambda: T("item.counting") in x.part("left", "held", "size"), "the folder is being counted")


@app_step("the user holds the lens Size")
def w_hold_size(context):
    context.release = w.hold_key(context.ui, "size")
    w.wait_lens(context.ui, "size")


@app_step("those rows show the mark for counting, and their bars come when the size is known")
def t_counting(context):
    x = context.ui

    def held():
        assert T("item.counting") in x.part("left", "held", "size"), x.part("left", "held", "size")
        got = w.marks(x)
        assert not got["held"].get("bar") and got["file.bin"].get("bar"), got
        return True
    eventually(held, "counting, without a bar")
    x.settings(holdCounting=[])

    def known():
        got = w.marks(x)
        assert abs((got["held"].get("bar") or 0) - 1.0) <= 0.06, got
        assert abs((got["file.bin"].get("bar") or 0) - 0.33) <= 0.08, got
        return True
    eventually(known, "the bar comes with the size")


@app_step("a file with a date in the future")
def g_future(context):
    x = context.ui
    w.set_age(x.write("home/ages/later.txt", "later"), -30)
    w.set_age(x.write("home/ages/old.txt", "old"), 800)
    show(context, "home/ages")


@app_step("the user holds the lens Age")
def w_hold_age(context):
    context.release = w.hold_key(context.ui, "age")
    w.wait_lens(context.ui, "age")


@app_step("it is not faded, and the row says that its date is in the future")
def t_future(context):
    x = context.ui

    def check():
        got = w.marks(x)
        assert got["later.txt"]["strength"] == 100 and got["old.txt"]["strength"] < 100, got
        assert T("age.future") in w.row_texts(x, "later.txt"), w.row_texts(x, "later.txt")
        return True
    eventually(check, "the file of the future is not faded")


def field_value(x, node):
    return str(macax.attr(node.el, "AXValue") or "")


def focused(x):
    el = macax.attr(x.app.el, "AXFocusedUIElement")
    assert el is not None, "no control has the keyboard"
    return el


@app_step("a text is being typed, in the one bar, a name or a terminal")
def g_typing(context):
    x = context.ui
    x.write("home/typing/a.txt", "a")
    show(context, "home/typing")


def typed_in_field(x, where, value):
    """value(): the text of the field that has the keyboard."""
    x.type("ab")
    eventually(lambda: value().endswith("ab"), f"{where}: the typed text is in the field")
    before = value()
    x.key("alt+1")

    def more():
        now = value()
        assert len(now) == len(before) + 1 and now.startswith(before), f"{before!r} became {now!r}"
        return True
    eventually(more, f"{where}: Option-1 types a character")
    assert not w.lens(x), f"{where}: a lens came on: {w.lens(x)}"


@app_step("the user presses Option-1")
def w_option1(context):
    x = context.ui
    value = lambda: str(macax.attr(focused(x), "AXValue") or "")
    # the one bar
    x.key("cmd+k")
    x.bar_field()
    typed_in_field(x, "the one bar", value)
    x.key("escape")
    if x.bar_open():
        x.key("escape")
    x.gone(ident="bar.field")
    # a name
    x.click_row("left", "a.txt")
    x.wait_selected("left", ["a.txt"])
    x.key("return")
    eventually(lambda: value().startswith("a"), "the name field has the keyboard")
    x.key("cmd+right")  # to the end: the name without its extension is selected at first
    typed_in_field(x, "a name", value)
    x.key("escape")
    eventually(lambda: x.path("home/typing/a.txt").exists(), "the name is as before")
    # a terminal
    x.key("cmd+j")

    def front_tab():
        halves = (x.state().get("lower") or {}).get("halves") or []
        return next((t for h in halves for t in h["tabs"] if t.get("kind") == "terminal"), None)

    def line():
        lines = [l.rstrip() for l in (front_tab() or {}).get("screen", []) if l.strip()]
        return lines[-1] if lines else ""
    eventually(lambda: line().endswith(("%", "$", "#")), "a shell is at its prompt", 15)
    x.click(x.get(ident="lower:left:content"))
    x.type("echo ab")
    eventually(lambda: line().endswith("echo ab"), "the typed text is in the terminal")
    before = line()
    x.key("alt+1")
    time.sleep(1.0)
    context.terminal = (before, line())
    context.lens_in_terminal = w.lens(x)


@app_step("the character of the keyboard is typed, and no lens comes on")
def t_typed(context):
    before, after = context.terminal
    assert not context.lens_in_terminal, f"a lens came on in a terminal: {context.lens_in_terminal}"
    assert after != before and after.startswith(before), f"nothing was typed in the terminal: {before!r} -> {after!r}"


@app_step("a folder in no repository")
def g_no_repo(context):
    context.ui.write("home/plain/loose.txt", "x")
    show(context, "home/plain")


@app_step("the user holds the lens Git")
def w_hold_git(context):
    context.release = w.hold_key(context.ui, "git")
    w.wait_lens(context.ui, "git")


@app_step("the line at the bottom says that there is no repository here")
def t_no_repo(context):
    context.ui.says(T("git.none"))
    w.wait_word(context.ui, "loose.txt", None)


THEMES = ("harbour", "system", "night", "drydock")


@app_step("the lens Age is on in each of the four themes")
def g_themes(context):
    x = context.ui
    x.write("home/ages/now.txt", "new")
    w.set_age(x.write("home/ages/old.txt", "old"), 3 * 365)
    x.settings(appearance={"dark": False, "accent": "#0A63D8"})
    show(context, "home/ages")


def pick_theme(x, name):
    if not x.all(prefix="settings:theme:"):
        settings_window(x, "set.tab.look")
    x.press(x.get(ident=f"settings:theme:{name}"))
    eventually(lambda: x.state()["theme"]["name"] == name, f"the theme is {name}")
    x.key("cmd+w")
    eventually(lambda: not x.all(prefix="settings:theme:"), "the settings are closed")


@app_step("the text of the most faded row is measured")
def w_measure(context):
    x = context.ui
    context.measured = {}
    for name in THEMES:
        pick_theme(x, name)
        x.click_row("left", "now.txt")  # the faded row is not the selected one
        release = w.hold_key(x, "age")
        w.wait_lens(x, "age")
        time.sleep(0.8)
        context.measured[name] = (x.state()["theme"]["contrast"], w.marks(x)["old.txt"]["strength"])
        release()
        w.wait_lens(x, None)


@app_step("its contrast is at least 4.5 to 1")
def t_contrast(context):
    got = context.measured
    assert all(s < 100 for _, s in got.values()), f"the old row was not faded: {got}"
    assert all(c and c >= 4.5 for c, _ in got.values()), f"contrast and strength per theme: {got}"


@app_step("the active pane shows icons or columns")
def g_icons(context):
    x = context.ui
    x.write("home/sizes/big.bin", size=2_000_000)
    x.write("home/sizes/small.bin", size=500_000)
    show(context, "home/sizes")


def shown(x):
    """Where the items of the pane stand and what they say."""
    out = []
    for n in x.all(prefix="left:"):
        parts = n.ident.split(":")
        if len(parts) > 2 and "item" in parts[:-1]:
            out.append((n.ident, tuple(round(v) for v in x.frame(n)), tuple(x.texts_of(n))))
    return sorted(out)


@app_step("the user holds a lens")
def w_hold_icons(context):
    x = context.ui
    context.seen_views = {}
    for view in ("icons", "columns"):
        x.press(x.get(ident=f"left:view:{view}"))
        x.wait_state(lambda s: s["panes"]["left"].get("view") == view, f"the pane shows {view}", 10)
        time.sleep(1.0)
        before = eventually(lambda: shown(x), "the items are shown")
        release = w.hold_key(x, "size")
        time.sleep(1.0)
        said = bool(x.all(text=T("lens.listOnly")))
        context.seen_views[view] = (before, shown(x), said)
        release()
        time.sleep(0.5)


@app_step("nothing changes in the pane, and the line at the bottom says that lenses work in the list")
def t_list_only(context):
    for view, (before, held, said) in context.seen_views.items():
        assert before == held, f"{view}: the pane changed: {before} -> {held}"
        assert said, f"{view}: the line does not say {T('lens.listOnly')!r}"
