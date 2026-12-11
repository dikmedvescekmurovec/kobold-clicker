"""Exports the Google Play bundle (export_presets.cfg's "Android", a signed .aab) to
build/android/kobold-clicker-<version>.aab, beside the store listing's 512 px icon.

    python tools/android.py

The version is CHANGELOG.md's first heading: vX.Y.Z is the bundle's version name, and X*10000 + Y*100 + Z its
version code (Play refuses a code it has had), both written into the preset first. It is signed with the upload
key in KEYS (made 2026-12-10, outside the repo: lose it and Play must be asked for a new one); README.txt there
holds its password. Needs Godot 4.7.2 with its Android templates, the Android SDK and Android Studio's JDK,
named in Godot's editor settings. Set GODOT to use another executable, KOBOLD_KEYS another key folder.
"""
import argparse, os, re, subprocess, sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
GODOT = os.environ.get("GODOT", r"C:\Users\Dik\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe")
KEYS = Path(os.environ.get("KOBOLD_KEYS", r"C:\Users\Dik\Documents\kobold-clicker-signing"))
OUT = ROOT / "build" / "android"
PRESETS = ROOT / "export_presets.cfg"


def version() -> tuple[str, int]:
    found = re.search(r"^## v(\d+)\.(\d+)\.(\d+)", (ROOT / "CHANGELOG.md").read_text(encoding="utf-8"), re.M)
    major, minor, patch = (int(part) for part in found.groups())
    assert minor < 100 and patch < 100, "the version code would collide"
    return f"{major}.{minor}.{patch}", major * 10000 + minor * 100 + patch


def stamp(name: str, code: int) -> None:
    raw = PRESETS.read_bytes().decode("utf-8")
    head, android = raw.split('name="Android"', 1)
    android = re.sub(r'version/code=\d+', f'version/code={code}', android, count=1)
    android = re.sub(r'version/name="[^"]*"', f'version/name="{name}"', android, count=1)
    PRESETS.write_bytes((head + 'name="Android"' + android).encode("utf-8"))


def main() -> None:
    argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter).parse_args()
    password = re.search(r"^password \(store and key\): (\S+)", (KEYS / "README.txt").read_text(), re.M).group(1)
    name, code = version()
    stamp(name, code)
    # The export's own files would otherwise be imported into the next one. build/ is git-ignored.
    OUT.mkdir(parents=True, exist_ok=True)
    (ROOT / "build" / ".gdignore").touch()
    bundle = OUT / f"kobold-clicker-{name}.aab"
    bundle.unlink(missing_ok=True)
    env = dict(os.environ, GODOT_ANDROID_KEYSTORE_RELEASE_PATH=str(KEYS / "upload.keystore"),
               GODOT_ANDROID_KEYSTORE_RELEASE_USER="upload", GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=password,
               # A Gradle daemon inherits Godot's output pipe and outlives the build: Godot and this capture
               # then wait on it forever after the bundle is written (2026-12-11).
               GRADLE_OPTS=(os.environ.get("GRADLE_OPTS", "") + " -Dorg.gradle.daemon=false").strip())
    # The template goes into android/ (git-ignored) the first time; after that the flag leaves it be.
    run = subprocess.run([GODOT, "--headless", "--path", str(ROOT), "--install-android-build-template",
                          "--export-release", "Android", str(bundle)],
                         capture_output=True, text=True, encoding="utf-8", errors="replace", env=env)
    out = run.stdout + run.stderr
    if run.returncode != 0 or not bundle.exists():
        print(out[-6000:])
        sys.exit("export failed")
    # Play's listing wants a 512 px icon; the game's is pixel art at 2x, so a whole step up keeps it sharp.
    Image.open(ROOT / "icon.png").resize((512, 512), Image.NEAREST).save(OUT / "play_icon_512.png")
    print(f"{bundle}  {bundle.stat().st_size / 1e6:.1f} MB  (version {name}, code {code})")


if __name__ == "__main__":
    main()
