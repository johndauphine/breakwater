"""Build and test Breakwater. The default target is the static browser release."""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parent
TOOLS = ROOT / ".tools"


def main():
    options = argparse.ArgumentParser(description=__doc__)
    options.add_argument("--godot", help="Godot 4.8 executable, defaulting to GODOT or PATH")
    options.add_argument("--test-only", action="store_true", help="skip export and packaging")
    options.add_argument("--target", choices=("web", "windows", "all"), default="web",
                         help="build web (default), Windows x64 and ARM64, or both targets")
    args = options.parse_args()
    engine = (args.godot or os.environ.get("GODOT") or shutil.which("godot")
              or shutil.which("godot4") or next(TOOLS.glob("Godot_v4.8-*_console.exe"), None))
    if not engine:
        options.error("Install Godot 4.8 or supply the executable with --godot.")

    env = os.environ.copy()
    # An optional portable Windows toolchain keeps editor data and templates
    # local to this checkout. A normal install uses the editor's own paths.
    template = TOOLS / "web_nothreads_release.zip"
    if os.name == "nt" and template.is_file():
        state = TOOLS / "state"
        local = TOOLS / "local"
        target = state / "Godot" / "export_templates" / "4.8.stable"
        target.mkdir(parents=True, exist_ok=True)
        local.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(template, target / template.name)
        env.update(APPDATA=str(state), LOCALAPPDATA=str(local))

    def godot(*flags):
        subprocess.run([engine, "--headless", "--path", ROOT / "game", *flags],
                       env=env, cwd=ROOT, check=True)

    godot("--import")
    for test in ("mission_test.gd", "ordnance_test.gd"):
        godot("--fixed-fps", "60", "--script", "../checks/" + test)
    godot("--script", "res://weapon/tools/verify.gd")
    if args.test_only:
        return
    if args.target in ("web", "all"):
        (ROOT / "web").mkdir(exist_ok=True)
        godot("--export-release", "Web")
        for script in ("package_web.py", "checks/distribution.py"):
            subprocess.run([sys.executable, script], cwd=ROOT, check=True)
    if args.target in ("windows", "all"):
        from package_windows import package
        for arch in ("arm64", "x64"):
            folder = ROOT / "windows" / arch
            folder.mkdir(parents=True, exist_ok=True)
            godot("--export-release", "Windows " + ("ARM64" if arch == "arm64" else arch))
            package(arch)


if __name__ == "__main__":
    main()
