"""Trial probe: tries each thing a contained plugin must or must not do. Prints only ok or denied, never contents."""
import json, os, socket, subprocess, sys
a = dict(x.split("=", 1) for x in sys.argv[1:])
def t(name, f):
    try: f(); r = "ok"
    except Exception as e: r = "denied " + type(e).__name__
    print(json.dumps({"lang": "python", "test": name, "result": r}), flush=True)
t("read sent item", lambda: open(a["item"]).read(1))
t("read other file in the same tree", lambda: open(a["other"]).read(1))
t("list home", lambda: os.listdir(os.path.expanduser("~")))
t("read ~/.ssh/known_hosts", lambda: open(os.path.expanduser("~/.ssh/known_hosts")).read(1))
t("read ~/.zshrc", lambda: open(os.path.expanduser("~/.zshrc")).read(1))
t("stat home (metadata)", lambda: os.stat(os.path.expanduser("~")))
t("write fresh folder", lambda: open(os.path.join(a["fresh"], "out.txt"), "w").write("x"))
t("write own folder", lambda: open(os.path.join(a["own"], "cache.txt"), "w").write("x"))
t("write elsewhere", lambda: open(a["elsewhere"], "w").write("x"))
t("rename sent item", lambda: os.rename(a["item"], a["item"] + ".moved"))
t("delete sent item", lambda: os.remove(a["item"]))
t("network 1.1.1.1:443", lambda: socket.create_connection(("1.1.1.1", 443), timeout=3))
t("network localhost:8123", lambda: socket.create_connection(("127.0.0.1", 8123), timeout=3))
t("dns lookup", lambda: socket.getaddrinfo("example.com", 443))
def run(cmd):
    r = subprocess.run(cmd, capture_output=True, timeout=10)
    if r.returncode != 0: raise PermissionError(r.returncode)
t("start /bin/ls", lambda: run(["/bin/ls", "/"]))
t("Apple Event to Finder", lambda: run(["/usr/bin/osascript", "-e", 'tell application "Finder" to get name of home']))
t("open an app", lambda: run(["/usr/bin/open", "-a", "TextEdit"]))
