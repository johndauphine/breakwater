"""Validate Godot's native exports and make portable Windows archives."""
import hashlib
from pathlib import Path
import shutil
import struct
import zipfile

ROOT = Path(__file__).resolve().parent
MACHINES = {"arm64": 0xAA64, "x64": 0x8664}
GUIDE = """BREAKWATER    /    WINDOWS {arch}

Extract the entire ZIP, then open Breakwater.exe. Keep Breakwater.pck beside it.
This is a portable, unsigned build. No installer, Godot editor or account is required.
If Direct3D 12 is unavailable, try OpenGL Compatibility.cmd.

Choose Graphics on the title or pause screen. Ultra enables the highest
quality on Forward+. Switch to High or Balanced for more frames per second.
F11 or Alt+Enter toggles fullscreen. F3 displays the frame rate.

WASD to move, mouse to look, left button to fire, right button to aim.
R reloads. G throws a grenade. Shift sprints, Space jumps and C crouches.
Press C during a sprint to slide. Escape pauses or resumes.

Clear the pier, hold E at the relay at building 07, then reach the green
smoke by the waterfront. You can evade the returning squad.

Browser edition   https://johndauphine.github.io/breakwater/
Project           https://github.com/johndauphine/breakwater
"""
COMPAT = """@echo off
cd /d "%~dp0"
start "" "%~dp0Breakwater.exe" --rendering-method gl_compatibility --rendering-driver opengl3
"""


def validate(folder, arch):
    with (folder / "Breakwater.exe").open("rb") as exe:
        if exe.read(2) != b"MZ":
            raise ValueError("Missing Windows executable")
        exe.seek(0x3C)
        exe.seek(struct.unpack("<I", exe.read(4))[0])
        if exe.read(6) != struct.pack("<4sH", b"PE\0\0", MACHINES[arch]):
            raise ValueError(f"Unexpected CPU architecture for {arch}")
    with (folder / "Breakwater.pck").open("rb") as pack:
        if pack.read(8) != b"GDPC\x04\0\0\0":
            raise ValueError("Expected a Godot 4.8 pack")
        # Godot pack format 4 puts the file directory offset at byte 32.
        pack.seek(32)
        pack.seek(struct.unpack("<Q", pack.read(8))[0])
        index = pack.read()
        for name in ["main.tscn", "desktop/graphics.gdc", "desktop/bounce.res", "desktop/benchmark.gdc"] + [
                "desktop/textures/" + t.name + ".import"
                for t in (ROOT / "game/desktop/textures").glob("*.jpg")]:
            if name.encode() not in index:
                raise ValueError(f"Missing Windows resource {name}")


def package(arch):
    folder = ROOT / "windows" / arch
    validate(folder, arch)
    names = ["Breakwater.exe", "Breakwater.pck", "Play.txt", "OpenGL Compatibility.cmd"]
    for name in ("Credits.txt", "Engine-licenses.txt"):
        shutil.copyfile(ROOT / "web" / name, folder / name)
        names.append(name)
    for name, text in (("Play.txt", GUIDE.format(arch=arch)), ("OpenGL Compatibility.cmd", COMPAT)):
        (folder / name).write_bytes(text.replace("\n", "\r\n").encode("ascii"))
    archive = ROOT / f"Breakwater-Windows-{arch}.zip"
    digest = hashlib.sha256()
    with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
        for name in names:
            z.write(folder / name, name)
    with zipfile.ZipFile(archive) as z:
        for name in names:
            with z.open(name) as entry, (folder / name).open("rb") as source:
                while True:
                    chunk = entry.read(1024 * 1024)
                    if chunk != source.read(1024 * 1024):
                        raise ValueError(f"ZIP mismatch for {name}")
                    if not chunk:
                        break
    with archive.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            digest.update(chunk)
    print(f"PASS {archive.name}  {archive.stat().st_size} bytes  SHA256 {digest.hexdigest()}")


if __name__ == "__main__":
    for cpu in MACHINES:
        package(cpu)
