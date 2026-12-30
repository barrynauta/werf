"""US-61: the first start, without Full Disk Access."""
import time
from werf import Werf, equal, until


def us61_first_start():
    with Werf({"Downloads/x.txt": "", "Documents/d.txt": ""}, {"asks": True}) as w:
        w.expect("msg.notOpened", "Werf has not opened Downloads yet")  # AC1
        w.missing("msg.noAccess")
        w.do('click "right:list"', "wait right:row:x.txt")  # AC2
        w.quit()
        w.start()
        w.do("wait right:row:x.txt")  # AC3
        w.quit()
        w.facts = {**w.facts, "protected": [str(w.path("Downloads"))]}  # AC4: taken away while Werf was closed
        w._facts()
        w.start()
        w.says("msg.noAccess", folder="Downloads")
        w.do("press common.openPrivacy")
        until(lambda: w.seen("systemSetting", which="fullDiskAccess"), "no setting")
        w.quit()
        w.facts = {"asks": True}
        w._facts()
        w.start()
        w.expect("msg.notOpened", "Werf has not opened Downloads yet")  # what macOS refused is not tried by itself


def us61_guide():
    with Werf({}) as w:
        w.do("press menu:cmd.guide")  # AC6
        until(lambda: [l for l in w.seen() if "/docs/GUIDE.md" in str(l)], "no guide")
