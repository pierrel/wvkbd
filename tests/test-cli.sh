#!/bin/sh

set -eu

binary=${1:?pass the wvkbd binary}
for pid in '' 0 1 -1 2147483648 2x; do
    if "$binary" --read-overlay "$pid" on >/dev/null 2>&1; then
        printf '%s\n' 'invalid overlay PID was accepted' >&2
        exit 1
    fi
done
if "$binary" --read-overlay 2 invalid >/dev/null 2>&1; then
    printf '%s\n' 'invalid overlay mode was accepted' >&2
    exit 1
fi
python3 - "$binary" <<'PY'
import os
import signal
import subprocess
import sys

signal.alarm(5)
mask = {signal.SIGRTMIN + 1}
signal.pthread_sigmask(signal.SIG_BLOCK, mask)
commands = ["on", "off", "on", "on", "off", "off", "on"]
for mode in commands:
    subprocess.run([sys.argv[1], "--read-overlay", str(os.getpid()), mode],
                   check=True, env={"WAYLAND_DISPLAY": "missing"})
for mode in commands:
    info = signal.sigwaitinfo(mask)
    assert info.si_status == (mode == "on"), (info, mode)
assert signal.sigtimedwait(mask, 0) is None
PY
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT HUP INT TERM

"$binary" --help >"$scratch/help" 2>&1
grep -F -- '--mod-swipe - Tap, Ctrl/Alt/Ctrl+Alt swipes, or glide Latin letters' \
    "$scratch/help" >/dev/null
grep -F -- '--glide-learning-fd 3 - Receive one private snapshot and send private swipe feedback on fd 3' \
    "$scratch/help" >/dev/null
if "$binary" --glide-learning-fd 4 >"$scratch/learning-invalid" 2>&1; then
    printf '%s\n' 'non-fd3 learning transport was accepted' >&2
    exit 1
fi
grep -F 'usage:' "$scratch/learning-invalid" >/dev/null
if XDG_RUNTIME_DIR="$scratch" WAYLAND_DISPLAY=missing \
    "$binary" --glide-learning-fd 3 >"$scratch/learning-valid" 2>&1; then
    printf '%s\n' 'learning fd3 unexpectedly exited without a display' >&2
    exit 1
fi
grep -F 'Failed to create display' "$scratch/learning-valid" >/dev/null
if "$binary" --mod-swipe -O >"$scratch/incompatible" 2>&1; then
    printf '%s\n' 'incompatible output mode was accepted' >&2
    exit 1
fi
grep -Fx -- '--mod-swipe cannot be combined with -O' \
    "$scratch/incompatible" >/dev/null
if grep -F 'Failed to create display' "$scratch/incompatible" >/dev/null; then
    printf '%s\n' 'incompatible options reached Wayland setup' >&2
    exit 1
fi

if XDG_RUNTIME_DIR="$scratch" WAYLAND_DISPLAY=missing "$binary" --mod-swipe -o >"$scratch/compatible" 2>&1; then
    printf '%s\n' '--mod-swipe -o unexpectedly exited without a display' >&2
    exit 1
fi
grep -Fx -- 'Failed to create display' "$scratch/compatible" >/dev/null
if grep -F -- 'cannot be combined' "$scratch/compatible" >/dev/null; then
    printf '%s\n' '--mod-swipe -o was rejected before Wayland setup' >&2
    exit 1
fi

printf '%s\n' 'modifier swipe CLI tests passed'
