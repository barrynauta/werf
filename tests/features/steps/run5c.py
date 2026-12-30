"""Run 5c: a program that is not Werf at the socket (US-44 AC5, AC6). Uses the helpers of run3.py."""
import socket
import threading

import os
import shutil
import tempfile
from pathlib import Path

from behave import given, then


def test_folder(context):
    """The same short folder as run3.py makes: whichever step comes first makes it."""
    if getattr(context, "tf", None) is None:
        context.tf = Path(os.path.realpath(tempfile.mkdtemp(prefix="wl-", dir="/tmp")))
        for name in ("home/Documents", "config", "state"):
            (context.tf / name).mkdir(parents=True)
        context.add_cleanup(shutil.rmtree, context.tf, True)
    return context.tf


@given("a program that is not Werf listens at Werf's socket")
def g_impostor(context):
    """Accepts every call, sends nothing and keeps every byte that arrives."""
    path = test_folder(context) / "state/link.sock"
    server = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    server.bind(str(path))
    server.listen(8)
    context.heard = bytearray()
    lock = threading.Lock()

    def read(connection):
        while True:
            try:
                data = connection.recv(65536)
            except OSError:
                return
            if not data:
                return
            with lock:
                context.heard.extend(data)

    def accept():
        while True:
            try:
                connection = server.accept()[0]
            except OSError:
                return
            context.add_cleanup(connection.close)
            threading.Thread(target=read, args=(connection,), daemon=True).start()

    threading.Thread(target=accept, daemon=True).start()
    context.add_cleanup(server.close)


@then("the listener received nothing")
def t_heard_nothing(context):
    import time
    time.sleep(0.5)
    assert len(context.heard) == 0, f"the listener received {len(context.heard)} bytes: {bytes(context.heard[:200])!r}"
