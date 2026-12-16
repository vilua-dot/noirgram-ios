"""Runs a command, interrupting it when the time is up: timebox.py SECONDS LOG COMMAND...

Output goes to the console and to LOG. Exits with 124 after an interruption, otherwise with the command's code.
The interrupt is the same as Ctrl-C, so Bazel stops cleanly and keeps everything it has compiled in its cache.
"""
import os
import signal
import subprocess
import sys
import threading

limit, log_path, command = float(sys.argv[1]), sys.argv[2], sys.argv[3:]
process = subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, start_new_session=True)
expired = threading.Event()


def send(sig):
    try:
        os.killpg(process.pid, sig)
    except ProcessLookupError:
        pass


def interrupt():
    expired.set()
    send(signal.SIGINT)
    killer = threading.Timer(120, send, [signal.SIGKILL])
    killer.daemon = True
    killer.start()


timer = threading.Timer(max(limit, 1), interrupt)
timer.daemon = True
timer.start()
with open(log_path, "wb") as log:
    for line in process.stdout:
        log.write(line)
        sys.stdout.buffer.write(line)
        sys.stdout.buffer.flush()
code = process.wait()
timer.cancel()
sys.exit(124 if expired.is_set() else (code if code >= 0 else 128 - code))
