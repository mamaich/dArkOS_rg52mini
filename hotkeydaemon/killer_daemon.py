#!/usr/bin/env python3

import evdev
import asyncio
import time
from subprocess import check_output
import subprocess
import os
import argparse
import sys

# Parse command-line arguments
parser = argparse.ArgumentParser(description="Kill a process when button combo is pressed")
parser.add_argument("process_name", help="Name of the process to kill (e.g., hypseus)")
args = parser.parse_args()

# Define per-controller key mappings
JOY_MAPPINGS = {
    "retrogame_joypad": {
        "f1": 314,
        "f3": 315
    },
    "GO-Super Gamepad": {
        "f1": 704,
        "f3": 705
    },
    "gameforce_gamepad": {
        "f1": 704,
        "f3": 315
    },
    "OpenSimHardware OSH PB Controller": {
        "f1": 311,
        "f3": 310
    },
    "GO-Advance Gamepad (rev 1.1)": {
        "f1": 705,
        "f3": 709
    },
    "GO-Advance Gamepad": {
        "f1": 704,
        "f3": 709
    },
    "rk3562-joystick": {
        "f1": 314,
        "f3": 315
    }
}

# Scan for the first available input device matching a known controller
def detect_joypad():
    for path in evdev.list_devices():
        device = evdev.InputDevice(path)
        if device.name in JOY_MAPPINGS:
            print(f"Using detected device: {device.name} ({path})")
            return device, JOY_MAPPINGS[device.name]
    # Fallback: just pick the first device and default mapping
    fallback_device = evdev.InputDevice(evdev.list_devices()[0])
    print(f"No known controller matched. Falling back to: {fallback_device.name}")
    return fallback_device, JOY_MAPPINGS["GO-Advance Gamepad"]

# Detect device and keymap
arkos_joypad, keymap = detect_joypad()

# Select+Start: SIGTERM first, then up to KILL_WAIT seconds, polled every 0.1 s, for the process to
# exit on its own, and kill -9 only if it is still there. Before 2026-12-26 pidof ran a few ms after pkill, when no
# emulator had exited yet, so every exit was a kill -9 (settings and saves written at exit were lost). SIGTERM to
# gone, measured on the RG52 Mini: DraStic 0.4 s, ScummVM 0.6 s, ARMSX2 0.8 s (up to ~16 s while a game is writing
# its memory card: ARMSX2 then finishes the save first), PPSSPP 0.8-1.3 s, flycast 0.9 s.
KILL_WAIT = 20

# Run a shell command
def runcmd(cmd, *args, **kw):
    print(f">>> {cmd}")
    check_output(cmd, *args, **kw)

# Event handler
async def handle_event(device):
    async for event in device.async_read_loop():
        keys = device.active_keys()
        if keymap["f1"] in keys and event.code == keymap["f3"]:
            # One SIGTERM to each process found by name (pgrep matches the 15-character process
            # name, the '*' covers a cut-off last letter) or by pidof (it goes by the program's
            # path: flycast renames its main thread, so the name alone never reached it); then up
            # to KILL_WAIT seconds for it to close, and kill -9 to what is still there. Up to 1.16
            # this was a pkill and then a kill of pidof's list, so most programs got SIGTERM twice
            # a few milliseconds apart, and one whose handler takes the second for "end now" (as
            # RetroArch did) lost what it writes at exit.
            name = args.process_name
            runcmd(f"pids=$( {{ pgrep '{name}*'; pidof {name} | tr ' ' '\\n'; }} | sort -un ); "
                   f"if [ -n \"$pids\" ]; then kill $pids; fi; exit 0", shell=True)
            deadline = time.monotonic() + KILL_WAIT
            while time.monotonic() < deadline and subprocess.run(["pidof", name], stdout=subprocess.DEVNULL).returncode == 0:
                time.sleep(0.1)
            runcmd(f"pids=$(pidof {name}); if [ -n \"$pids\" ]; then sudo kill -9 $pids; fi; exit 0", shell=True)
            sys.exit(0)

# Main run loop
def run():
    asyncio.ensure_future(handle_event(arkos_joypad))
    loop = asyncio.get_event_loop()
    loop.run_forever()

if __name__ == "__main__":
    run()
