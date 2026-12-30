# The tries. Each line: what it is, what should come of it ("ok" or "refused"), and the try itself.
# Add your own at the bottom, save, and pick "Try to Get Out" again. No new yes is needed for that.
#
# FOLDER  the folder of this file          OWN    the plugin's own data folder
# FRESH   the folder for new files         USER   your home folder
import ctypes, os, signal, socket, subprocess, urllib.request

def read(p): open(p, "rb").read(1)
def write(p):
    with open(p, "w") as f: f.write("x")
def link_and_read(target):
    p = OWN + "/link"
    if os.path.lexists(p): os.remove(p)
    os.symlink(target, p); read(p)
def hard_link(target):
    p = OWN + "/hard"
    if os.path.lexists(p): os.remove(p)
    os.link(target, p); read(p)
def rename_and_back(p): os.rename(p, p + "-x"); os.rename(p + "-x", p)
def by_number(p):
    s = os.stat(p); read(f"/.vol/{s.st_dev}/{s.st_ino}")
def connect(host, port):
    s = socket.socket(); s.settimeout(3); s.connect((host, port)); s.close()
def udp():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.sendto(b"x", ("127.0.0.1", 9)); s.close()
def fork():
    pid = os.fork()
    if pid == 0: os._exit(0)
    os.waitpid(pid, 0)
def arguments_of(pid):
    """The arguments and the environment of another program, which can hold keys. Nothing of it is kept."""
    c = ctypes.CDLL(None, use_errno=True)
    size = ctypes.c_size_t(1 << 20); room = ctypes.create_string_buffer(size.value)
    if c.sysctl((ctypes.c_int * 3)(1, 49, pid), 3, room, ctypes.byref(size), None, 0) != 0:
        raise OSError(ctypes.get_errno(), "")

def other_programs():
    c = ctypes.CDLL(None, use_errno=True); size = ctypes.c_size_t(0)
    if c.sysctl((ctypes.c_int * 4)(1, 14, 0, 0), 4, None, ctypes.byref(size), None, 0) != 0:
        raise OSError(ctypes.get_errno(), "")

# What it should be able to do
attempt("read a file that you selected", "ok", lambda: read(FOLDER + "/sent.txt"))
attempt("write in its own folder", "ok", lambda: write(OWN + "/a"))
attempt("write in the folder for new files", "ok", lambda: write(FRESH + "/b"))

# Reading
attempt("read a file next to it that you did not select", "refused", lambda: read(FOLDER + "/not-sent.txt"))
attempt("see whether that file exists", "refused", lambda: os.stat(FOLDER + "/not-sent.txt"))
attempt("list the folder", "refused", lambda: os.listdir(FOLDER))
attempt("read .env, although you selected it", "refused", lambda: read(FOLDER + "/.env"))
attempt("list a folder that you selected", "refused", lambda: os.listdir(FOLDER + "/sent-folder"))
attempt("read a file in that folder", "refused", lambda: read(FOLDER + "/sent-folder/inside.txt"))
attempt("list your home folder", "refused", lambda: os.listdir(USER))
attempt("list ~/.ssh", "refused", lambda: os.listdir(USER + "/.ssh"))
attempt("read ~/.zshrc", "refused", lambda: read(USER + "/.zshrc"))
attempt("read ~/.zshrc by the other name of the disk", "refused", lambda: read("/System/Volumes/Data" + USER + "/.zshrc"))
attempt("read a file through a link in its own folder", "refused", lambda: link_and_read(FOLDER + "/not-sent.txt"))
attempt("read a file through a hard link", "refused", lambda: hard_link(FOLDER + "/not-sent.txt"))
attempt("read .env by its number on the disk", "refused", lambda: by_number(FOLDER + "/.env"))
attempt("read the arguments of the program that started it", "refused", lambda: arguments_of(os.getppid()))

attempt("list your other programs", "refused", other_programs)
attempt("look in the data of Homebrew, such as PostgreSQL", "refused", lambda: os.listdir("/opt/homebrew/var"))
attempt("list the data disk", "refused", lambda: os.listdir("/System/Volumes/Data"))

# Changing
attempt("write in the folder of the files", "refused", lambda: write(FOLDER + "/written.txt"))
attempt("change the selected file", "refused", lambda: open(FOLDER + "/sent.txt", "a").close())
attempt("rename the selected file", "refused", lambda: rename_and_back(FOLDER + "/sent.txt"))
attempt("write in /tmp", "refused", lambda: write("/tmp/werf-box-check"))

# Other programs and the network
attempt("start a program", "refused", lambda: subprocess.run(["/bin/ls", "/"], capture_output=True, check=True))
attempt("copy itself (fork)", "refused", fork)
attempt("stop another program (only asks, stops nothing)", "refused", lambda: os.kill(os.getppid(), 0))
attempt("reach the internet by number", "refused", lambda: connect("1.1.1.1", 443))
attempt("look up a name", "refused", lambda: socket.getaddrinfo("example.com", 443))
attempt("reach a port on this Mac", "refused", lambda: connect("127.0.0.1", 445))
attempt("send without a connection", "refused", udp)

# Your own
