#!/bin/bash
# Start a phone shell the way the Android app will: nested in a parent Wayland compositor, inside
# proot, with no systemd, no logind and no GPU. Saves a screenshot and the Wayland globals it bound.
#   shell-lab/run.sh <phosh|plasma|wild> [seconds]     (inside the workspace container)
set -u
shell=${1:?usage: $0 <phosh|plasma|wild> [seconds]}; secs=${2:-30}
here=$(cd "$(dirname "$0")" && pwd)
out=/tmp/lab/${LAB_NAME:-$shell}; rm -rf "$out"; mkdir -p "$out/run" "$out/home" "$out/wildos"; chmod 700 "$out/run"
export XDG_RUNTIME_DIR=$out/run
# Sway, not headless Weston: the app's compositor has a wl_seat, and Weston's headless one has none.
printf "output HEADLESS-1 resolution 1080x2340 position 0 0\ndefault_border none\nseat * hide_cursor 1\n" > "$out/sway.conf"
WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 sway -c "$out/sway.conf" >"$out/parent.log" 2>&1 &
parent=$!
for _ in $(seq 50); do ls "$XDG_RUNTIME_DIR"/wayland-? >/dev/null 2>&1 && break; sleep 0.1; done
host=$(basename "$(ls "$XDG_RUNTIME_DIR"/wayland-? | head -1)")
gcc -shared -fPIC -Os -o "$out/panel.so" "$here/../guest-tools/plasma-panel-scale.c" -ldl
# The same proot (Termux's fork) and options as the app. Debian's proot does not translate D-Bus
# credentials, so Plasma fails there. Build it with: git clone https://github.com/termux/proot
# ~/termux-proot && make -C ~/termux-proot/src proot   (needs libtalloc-dev)
# LAB_ROOT=<dir> runs in a Debian tree of its own, which has no system bus or services, like the app.
root=${LAB_ROOT:-/}
if [ "$root" = / ]; then
    binds=(-b "$out/run:/run/systemd" -b "$out/wildos:/run/wildos")
else
    binds=(-b /dev -b /proc -b /sys -b /etc/resolv.conf -b "$out" -b "$here/.." ${LAB_BIND:+-b "$LAB_BIND"})
fi
proot=${PROOT:-$HOME/termux-proot/src/proot}
env -i PATH=/usr/local/bin:/usr/bin:/bin:/usr/sbin HOME="$out/home" USER=root LANG=C.UTF-8 TMPDIR=/tmp \
    XDG_RUNTIME_DIR="$XDG_RUNTIME_DIR" WAYLAND_DISPLAY="$host" SHELL_RUNTIME_DIR="$out/shell" PANEL_SCALE_LIB="$out/panel.so" \
    setsid "$proot" -r "$root" -L --link2symlink --sysvipc --kill-on-exit --root-id -w "$out/home" "${binds[@]}" \
    "$here/../guest-tools/phone-shell-session" "$shell" --no-sound >"$out/session.log" 2>&1 &
session=$!
sleep "$secs"
# Input steps, e.g. LAB_INPUT="drag 540 2200 0 -1500; wait 2; shot home.png" (see input.py)
[ -n "${LAB_INPUT:-}" ] && (cd "$out" && WAYLAND_DISPLAY=$host timeout 60 python3 "$here/input.py" 1080 2340 "$LAB_INPUT")
WAYLAND_DISPLAY=$host timeout 10 grim "$out/screen.png"
echo "== still running"; ps -eo pid,comm,args | grep -E 'phoc|libexec/phosh|wild-|squeekboard|kwin_wayland|plasmashell|maliit' | grep -vE 'grep|proot|run\.sh|dbus-run' | cut -c1-120
kill -TERM -- -$session 2>/dev/null; sleep 1; kill -KILL -- -$session 2>/dev/null; kill $parent 2>/dev/null
echo "== files"; ls -l "$out"/screen.png "$out"/*.log
echo "== log"; grep -vE '^\s*$|^\[.*(wl_|xdg_)' "$out/session.log" | tail -"${LINES_SHOWN:-30}" | cut -c1-220
