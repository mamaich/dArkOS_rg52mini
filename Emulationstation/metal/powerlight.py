"""Two-colour RG52 Mini power light, alive only for the lifetime of a Metal session."""
import os
from pathlib import Path
import select
import signal
import subprocess
import sys

gpio = Path('/sys/class/gpio')
ps = Path('/sys/class/power_supply')
phase = Path('/run/darkos-sleep.phase')
pins = (96, 97)  # green, red. Same channels as dArkOS system-sleep/sleep.


def colors(percent, plugged):
    if plugged:
        return (1, int(percent < 80))
    return (0, int(percent <= 10))


def byte(path):
    return int(path.read_text().strip())


def put(path, value):
    subprocess.run(['/usr/bin/sudo', '-n', '/usr/bin/tee', str(path)],
                   input=(str(value)+'\n').encode(), stdout=subprocess.DEVNULL,
                   check=True, timeout=2)


def update(paths, target):
    for pin, value in zip(paths, target):
        if byte(pin/'value') != value or (pin/'direction').read_text().strip() != 'out':
            put(pin/'direction', 'high' if value else 'low')


def monitor(parent):
    if Path('/proc/device-tree/model').read_bytes().rstrip(b'\x00') != b'AISLPC RG52 Mini':
        return
    if byte(gpio/'gpiochip96'/'base') != 96:
        return
    closing = False

    def stop(*_):
        nonlocal closing
        closing = True

    signal.signal(signal.SIGTERM, stop)
    signal.signal(signal.SIGHUP, stop)
    watch = select.poll()
    watch.register(os.pidfd_open(parent), select.POLLIN)
    paths = [gpio/('gpio'+str(n)) for n in pins]
    for n, pin in zip(pins, paths):
        if not pin.exists():
            put(gpio/'export', n)
    original = tuple(byte(pin/'value') for pin in paths)
    print('Metal power LEDs ready', *original, flush=True)
    try:
        while not closing:
            if not phase.exists() and Path('/home/ark/.config/rg52-metal/running').is_file():
                try:
                    pct = byte(ps/'battery/capacity')
                    plugged = ((ps/'battery/status').read_text().strip() == 'Charging'
                               or byte(ps/'usb/online') or byte(ps/'ac/online'))
                    if 0 <= pct <= 100:
                        update(paths, colors(pct, plugged))
                except (OSError, ValueError):
                    pass
            if watch.poll(1000):
                break
    finally:
        if not phase.exists():
            update(paths, original)


if __name__ == '__main__' and os.geteuid() and os.getppid() == int(sys.argv[1]):
    monitor(os.getppid())
