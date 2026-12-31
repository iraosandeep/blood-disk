"""Opens an app in a real terminal, waits for expected text, presses q, and checks it exits with 0.

usage: smoke_tui.py EXPECTED_TEXT PROGRAM [ARGS...]     (Windows needs: pip install pywinpty)
"""
import os
import re
import sys
import threading
import time

expected, command = sys.argv[1], sys.argv[2:]
seen = []


def reader(read):
    while True:
        try:
            data = read()
        except (EOFError, OSError):
            return
        if not data:
            return
        seen.append(data if isinstance(data, str) else data.decode("utf-8", "replace"))


if os.name == "nt":
    from winpty import PtyProcess

    child = PtyProcess.spawn(command, dimensions=(40, 140))
    read, write = (lambda: child.read(65536)), child.write

    def exit_code():
        return None if child.isalive() else child.exitstatus
else:
    import fcntl
    import pty
    import struct
    import termios

    pid, fd = pty.fork()
    if pid == 0:
        os.environ["TERM"] = "xterm-256color"
        os.execvp(command[0], command)
    fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack("HHHH", 40, 140, 0, 0))
    read, write = (lambda: os.read(fd, 65536)), (lambda s: os.write(fd, s.encode()))

    def exit_code():
        done, status = os.waitpid(pid, os.WNOHANG)
        return os.waitstatus_to_exitcode(status) if done else None

threading.Thread(target=reader, args=(read,), daemon=True).start()


def screen():
    return re.sub(r"\x1b(\[[0-?]*[ -/]*[@-~]|\][^\x07\x1b]*(\x07|\x1b\\)|[@-Z\\-_])", " ", "".join(seen))


deadline = time.time() + 45
while expected not in screen() and time.time() < deadline:
    time.sleep(0.2)
found = expected in screen()
write("q")
code, deadline = None, time.time() + 30
while code is None and time.time() < deadline:
    time.sleep(0.2)
    code = exit_code()
print(f"found {expected!r}: {found}, exit code: {code}", flush=True)
if not found or code != 0:
    print(screen()[-3000:], flush=True)
    os._exit(1)
os._exit(0)
