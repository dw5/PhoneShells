#!/usr/bin/python3
"""Drive a wlroots compositor with a virtual pointer: input.py WIDTH HEIGHT "drag X Y DX DY; tap X Y; key Return; wait S; shot FILE; rotate" """
import os, pathlib, subprocess, sys, tempfile, time, urllib.request

XML = pathlib.Path("/tmp/lab/wlr-virtual-pointer-unstable-v1.xml")
if not XML.exists():
    urllib.request.urlretrieve("https://gitlab.freedesktop.org/wlroots/wlr-protocols/-/raw/2b8d43325b7012cc3f9b55c08d26e50e42beac7d/unstable/wlr-virtual-pointer-unstable-v1.xml", XML)
gen = tempfile.mkdtemp()
subprocess.run([sys.executable, "-m", "pywayland.scanner", "-i", "/usr/share/wayland/wayland.xml", str(XML), "-o", gen + "/proto"], check=True)
sys.path.insert(0, gen)
from pywayland.client import Display
from proto.wlr_virtual_pointer_unstable_v1 import ZwlrVirtualPointerManagerV1

W, H = int(sys.argv[1]), int(sys.argv[2])
display = Display(); display.connect()
found = {}
def on_global(registry, name, interface, version):
    if interface == ZwlrVirtualPointerManagerV1.name:
        found["m"] = registry.bind(name, ZwlrVirtualPointerManagerV1, 1)
display.get_registry().dispatcher["global"] = on_global
display.roundtrip()
pointer = found["m"].create_virtual_pointer(None)
now = lambda: int(time.monotonic() * 1000) & 0xFFFFFFFF
def move(x, y): pointer.motion_absolute(now(), int(x), int(y), W, H); pointer.frame(); display.roundtrip()
def button(state): pointer.button(now(), 0x110, state); pointer.frame(); display.roundtrip()
move(W // 2, H // 2); time.sleep(1.5)  # Let the nested compositor notice the new device.
for step in filter(None, (s.split() for s in sys.argv[3].split(";"))):
    name, args = step[0], step[1:]
    if name == "wait": time.sleep(float(args[0]))
    elif name == "key": subprocess.run(["wtype", "-k", args[0]])
    elif name == "rotate":  # Resize the parent's screen, as turning the phone does.
        W, H = H, W
        sock = next(pathlib.Path(os.environ["XDG_RUNTIME_DIR"]).glob("sway-ipc.*.sock"))
        subprocess.run(["swaymsg", "-s", str(sock), f"output HEADLESS-1 resolution {W}x{H}"], check=True)
    elif name == "shot": subprocess.run(["grim", args[0]], timeout=10)
    elif name == "tap":
        move(*args); button(1); time.sleep(0.08); button(0)
    elif name == "drag":
        x, y, dx, dy = map(float, args); move(x, y); button(1)
        for i in range(1, 16): move(x + dx * i / 15, y + dy * i / 15); time.sleep(0.02)
        button(0)
