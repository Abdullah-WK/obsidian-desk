#!/usr/bin/env bash
# Supervisor for the onyx companion shell (`qs -c onyx`), which also owns the session lock.
#
# Why (2026-11-16): onyx has vanished while holding the lock (no coredump, no Quickshell crash
# report, no OOM entry), which leaves Hyprland on its "lockscreen died" screen until a hard
# power-off. This wrapper:
#   - records every exit (time, pid, exit status / signal, uptime) in ~/.local/state/onyx/exits.log
#     and saves that run's Quickshell log (normally lost on tmpfs) to ~/.local/state/onyx/logs/;
#   - relaunches onyx after an abnormal exit with ONYX_LOCK_ON_START=1, so a dead lock is re-taken
#     at once (misc:allow_session_lock_restore = true lets the new client take over). A death while
#     unlocked therefore comes back locked: the safe side.
# A clean exit (status 0: `qs -c onyx kill`, desk-restart) is not restarted. Gives up after
# 5 restarts in 2 minutes, and stops when the Wayland compositor is gone (logout / shutdown).
#
# Usage: onyx-run            (first launch honours ONYX_LOCK_ON_START from the environment)
set -u
state="${XDG_STATE_HOME:-$HOME/.local/state}/onyx"
mkdir -p "$state/logs"
log="$state/exits.log"
rt="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
cfgname="${ONYX_RUN_CONFIG:-onyx}"   # override only for testing the supervisor

# one supervisor per Wayland session
exec 9>"$rt/onyx-run-$cfgname-${WAYLAND_DISPLAY:-none}.lock"
flock -n 9 || { echo "onyx-run: already supervising this session" >&2; exit 0; }

child=0
trap '[ "$child" -gt 0 ] && kill -TERM "$child" 2>/dev/null; wait "$child" 2>/dev/null; exit 0' TERM INT HUP

compositor_alive() { [ -S "$rt/${WAYLAND_DISPLAY:-wayland-1}" ] && hyprctl -j version >/dev/null 2>&1; }

restarts=()
lockflag="${ONYX_LOCK_ON_START:-}"
while :; do
    started=$(date +%s)
    # stderr is kept: Qt prints its fatal Wayland error ("connection broke" / "protocol error")
    # there and _exit()s, so it never reaches the Quickshell log.
    ONYX_LOCK_ON_START="$lockflag" qs -c "$cfgname" 9>&- 2>"$state/stderr-current.log" &
    child=$!
    wait "$child"; rc=$?
    pid=$child; child=0
    now=$(date +%s)
    if [ "$rc" -gt 128 ]; then how="signal $((rc - 128)) ($(kill -l $((rc - 128)) 2>/dev/null))"; else how="exit $rc"; fi
    echo "$(date '+%F %T') pid $pid $how after $((now - started))s" >>"$log"

    # keep this run's Quickshell log (the by-pid link may already be gone; fall back to newest onyx log)
    src=$(readlink -f "$rt/quickshell/by-pid/$pid" 2>/dev/null)
    [ -n "$src" ] && [ -f "$src/log.log" ] || src=$(grep -l "quickshell/$cfgname/shell.qml" "$rt"/quickshell/by-id/*/log.log 2>/dev/null | xargs -r ls -t | head -1 | xargs -r dirname)
    out="$state/logs/$(date +%F_%H%M%S)-pid$pid.log"
    [ -n "$src" ] && [ -f "$src/log.log" ] && cp "$src/log.log" "$out"
    { echo "--- stderr (last 80 lines) ---"; tail -n 80 "$state/stderr-current.log"; } >>"$out" 2>/dev/null
    ls -t "$state"/logs/*.log 2>/dev/null | tail -n +21 | xargs -r rm -f

    [ "$rc" -eq 0 ] && exit 0
    sleep 1
    compositor_alive || { echo "$(date '+%F %T') compositor gone, not restarting" >>"$log"; exit 0; }

    restarts=("${restarts[@]}" "$now")
    recent=0; for t in "${restarts[@]}"; do [ $((now - t)) -lt 120 ] && recent=$((recent + 1)); done
    if [ "$recent" -gt 5 ]; then
        echo "$(date '+%F %T') too many restarts, giving up" >>"$log"
        notify-send -u critical "onyx keeps crashing" "Supervisor gave up; see $log" 2>/dev/null
        exit 1
    fi
    echo "$(date '+%F %T') relaunching locked" >>"$log"
    lockflag=1
done
