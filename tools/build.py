"""Build on Windows with Python 3.11+ and the official standard Godot editor."""
import hashlib
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile
import zipfile

ROOT = pathlib.Path(__file__).resolve().parents[1]
TOOLS = ROOT.parent / "ptp-tools"
EDITOR = TOOLS / "Godot_v4.8-stable_win64_console.exe"
EXE = ROOT / "dist" / "PastureToPatty.exe"


def unpack(name, digest, members):
    archive = TOOLS / name
    if not archive.exists():
        subprocess.run(["gh", "release", "download", "4.8-stable", "-R",
                        "godotengine/godot", "-p", name, "-D", TOOLS], check=True)
    with archive.open("rb") as source:
        if hashlib.file_digest(source, "sha256").hexdigest() != digest:
            raise SystemExit(f"Invalid checksum: {archive}")
    with zipfile.ZipFile(archive) as package:
        for member in members:
            package.extract(member, TOOLS)


def run(*args, expected=""):
    result = subprocess.run([EDITOR, "--headless", "--path", ROOT, *args], cwd=ROOT,
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                            encoding="utf-8", errors="replace", timeout=240)
    output = result.stdout
    print("\n".join(line for line in output.splitlines() if "%" not in line), flush=True)
    if result.returncode or "ERROR:" in output or expected not in output:
        raise SystemExit(f"Godot step failed: {args}")


def check_standalone():
    with tempfile.TemporaryDirectory() as temp:
        empty = pathlib.Path(temp) / "game"
        empty.mkdir()
        game = shutil.copy2(EXE, empty)
        log = pathlib.Path(temp) / "verification.log"
        subprocess.run([game, "--log-file", log, "--quit-after", "1000", "--", "--smoke"],
                       check=True, timeout=120, cwd=empty)
        output = log.read_text(encoding="utf-8")
        print(output)
        if "ERROR:" in output or "SMOKE PASS" not in output or output.count("SCENE ") != 8:
            raise SystemExit("Isolated release verification failed.")


def refresh_previews():
    folder = pathlib.Path(os.environ["APPDATA"]) / "Godot/app_userdata/Pasture to Patty"
    for src, dest in [("scene0-0.png", "restaurant.png"), ("scene1-1.png", "farm-el.png")]:
        shutil.copy2(folder / src, ROOT / "docs" / dest)


if __name__ == "__main__":
    if "--previews" in sys.argv:
        refresh_previews()
        sys.exit(0)
    TOOLS.mkdir(exist_ok=True)
    if "--setup" in sys.argv:
        unpack("Godot_v4.8-stable_win64.exe.zip",
               "a7e86c1dcbf8a1846f5f26c3d35a2bdd222459b5fc74c52f13f4422941e38001",
               ["Godot_v4.8-stable_win64.exe", EDITOR.name])
        unpack("Godot_v4.8-stable_export_templates.tpz",
               "b8469c093e25fab3b78c8e3e12474cd962550116ba363eac7bb83adc9c730c78",
               ["templates/windows_release_x86_64.exe", "templates/version.txt"])
    if not EDITOR.exists():
        sys.exit("Run python tools/build.py --setup first.")
    EXE.parent.mkdir(exist_ok=True)
    run("--import")
    run("--script", "res://tests/economy.gd", expected="0 failures")
    run("--quit-after", "1000", "--", "--smoke", expected="SMOKE PASS")
    run("--export-release", "Windows Desktop", EXE)
    if not EXE.is_file() or EXE.with_suffix(".pck").exists():
        sys.exit("Expected a single Windows executable.")
    check_standalone()
    print(EXE, EXE.stat().st_size, hashlib.sha256(EXE.read_bytes()).hexdigest())
