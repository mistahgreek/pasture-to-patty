"""Build a clean, pushed tag; upload it once and deliver the verified asset."""
import argparse
import hashlib
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

from build import EXE, ROOT


def output(*command):
    return subprocess.check_output(command, cwd=ROOT, encoding="utf-8").strip()


def checksum(path):
    with path.open("rb") as data:
        return hashlib.file_digest(data, "sha256").hexdigest()


def require_clean():
    if output("git", "status", "--porcelain"):
        sys.exit("Commit or set aside outstanding changes before releasing.")


def release(tag, destination):
    if not re.fullmatch(r"v\d+\.\d+\.\d+", tag):
        sys.exit("Use a version like v1.0.0.")
    require_clean()
    head = output("git", "rev-parse", "HEAD")
    if output("git", "rev-parse", f"{tag}^{{commit}}") != head:
        sys.exit("The requested tag is not the current commit.")
    repo = output("gh", "repo", "view", "--json", "nameWithOwner", "--jq", ".nameWithOwner")
    if output("gh", "api", f"repos/{repo}/commits/{tag}", "--jq", ".sha") != head:
        sys.exit("Remote tag and local commit disagree.")
    subprocess.run([sys.executable, "tools/build.py"], check=True, cwd=ROOT)
    require_clean()
    digest = checksum(EXE)
    notes = ("Windows 10/11 x64 · English / Ελληνικά\n\n"
             "Download PastureToPatty.exe and run it directly. Offline, no installer. "
             "This build is unsigned.\n\n"
             "Κατεβάστε το PastureToPatty.exe και ανοίξτε το χωρίς εγκατάσταση. "
             "Δεν απαιτείται σύνδεση στο διαδίκτυο. Χωρίς ψηφιακή υπογραφή.\n\n"
             f"SHA-256: `{digest}`")
    subprocess.run(["gh", "release", "create", tag, str(EXE), "--verify-tag",
                    "--title", f"Pasture to Patty {tag}", "--notes", notes],
                   check=True, cwd=ROOT)
    with tempfile.TemporaryDirectory() as folder:
        subprocess.run(["gh", "release", "download", tag, "--pattern", EXE.name,
                        "--dir", folder], check=True, cwd=ROOT)
        remote = pathlib.Path(folder) / EXE.name
        if checksum(remote) != digest:
            sys.exit("Release download does not match the tested build.")
        target = destination / EXE.name
        if target.exists() and not target.is_file():
            sys.exit("Destination is not a regular file.")
        with tempfile.NamedTemporaryFile(dir=destination, delete=False) as stage:
            with remote.open("rb") as source:
                shutil.copyfileobj(source, stage)
        pathlib.Path(stage.name).replace(target)
        if checksum(target) != digest:
            sys.exit("Desktop file did not verify.")
        print(f"{head}  {tag}\nSHA-256 {digest}\nVerified {target}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("tag")
    parser.add_argument("destination", type=pathlib.Path, help="Existing Desktop folder")
    args = parser.parse_args()
    if not args.destination.is_dir():
        parser.error("Destination must be an existing directory.")
    release(args.tag, args.destination)
