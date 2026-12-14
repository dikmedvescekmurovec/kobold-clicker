"""Releases the game: the web build live at https://play.koboldclicker.online, the backend with any database
migration it is waiting for, and the Google Play bundle in build/android/ to upload by hand.

    python tools/release.py

Everything that can fail runs first: the game's tests, both exports, the backend's own tests. Then the live part,
the backend before the web build, since a new game may need the new backend. It asks once before it starts, under
the migrations the live database is waiting for. The version is CHANGELOG.md's first heading. Safe to run again
after a failure; needs what tools/web.py and tools/android.py need.
"""
import argparse, shutil, subprocess, sys

import web
from android import version


def run(what: str, *command: str, cwd=web.ROOT) -> None:
    print(f"\n== {what}", flush=True)
    if subprocess.run(command, cwd=cwd).returncode != 0:
        sys.exit(f"Stopped at: {what}")


def main() -> None:
    argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter).parse_args()
    dirty = subprocess.run(["git", "status", "--short"], cwd=web.ROOT, capture_output=True, text=True, check=True).stdout
    if dirty:
        print(f"Not committed, and would be released too:\n{dirty}")
    # One cannot be rolled back, and one that waited while the game moved on can spoil data: 0008 rescaled scores
    # that were already in the new scale (2026-12-14).
    web.wrangler("d1", "migrations", "list", "DB", "--remote")
    print("Read any migration listed above before going on: does it still fit the data there is now?")
    if input(f"Release v{version()[0]} to the live site and backend? [y/N] ").strip().lower() != "y":
        sys.exit("Nothing released.")

    run("Game tests", sys.executable, "tests/run_all.py")
    run("Android bundle", sys.executable, "tools/android.py")
    print("\n== Web export", flush=True)
    web.export()
    # Its predeploy runs the backend's tests; then the pending migrations, then the Worker.
    run("Backend", shutil.which("npm"), "run", "deploy", cwd=web.WRANGLER_DIR)
    print("\n== Web upload", flush=True)
    try:
        web.upload()
    except subprocess.CalledProcessError:
        sys.exit("Stopped at: Web upload. The site may be half updated: run python tools/web.py --deploy")
    print(f"\nv{version()[0]} is live. Upload the bundle in build/android/ to Google Play, "
          "and commit export_presets.cfg if its version changed.")


if __name__ == "__main__":
    main()
