"""Records an upright marketing clip, tests/<name>_video.gd, with Movie Maker and encodes
build/<name>_video.mp4: 1080x1920 at 60 fps, the 270x480 the clip shows of the 360x640 game blown up 4x
(nearest), and from each cut it prints (`CLOSEUP`) on, that cut's 9:16 view blown up to the same size.
Captions a clip tells (`SAY`) rather than draws are drawn here, at the film's own size, in Montserrat Bold,
all caps (tools/fonts/).

    python tools/clip_video.py craft            record, then encode
    python tools/clip_video.py loot --encode    encode the last recording again

The clips: craft_short (the Short made by shorts-guidelines.md: a common sword crafted to a god roll, opening
on the end; the other *_short clips, listed in COMMANDS.md, are made by the same rules), craft (a Masterwork
Greatsword exalted until its lines come up right, then divined three times to an amazing roll), loot (a farm
run clicked through to a unique), travel (one-click kills cut between grounds and skies) and tree (a skill
node crafted and placed on a transcension's tree).

Opens a window for a minute or so and moves the mouse: leave the mouse and keyboard alone while it runs.
Plain Python and ffmpeg beside the Godot 4.7.2 console build (set GODOT to use another executable).
"""
import argparse
import pathlib
import re
import shutil
import subprocess
import sys

from recording import GODOT, ROOT, ready, viewport

WIDTH, HEIGHT, FPS = 360, 640, 60
OUTPUT = (1080, 1920)
FONT = ROOT / "tools" / "fonts" / "Montserrat-Bold.ttf"
# A told caption: its frame, its middle as a share of the view's height, its style, the big lines ("|" between
# them) and the small one.
SAY = re.compile(r"^SAY (\d+) ([\d.]+) (\w+)\t(.*)\t(.*)$", re.MULTILINE)
# Each style's lines: big and small, as (size, fill); every line ink-edged, and shrunk to fit `FIT` of the width.
STYLES = {
    "caption": ((104, "white"), (60, "0xf6ca9f")),
    "link": ((52, "0xffc825"), (52, "0xffc825")),
}
FIT = 0.86


def record(name: str, frames: pathlib.Path, cuts: pathlib.Path) -> None:
    shutil.rmtree(frames, ignore_errors=True)
    frames.mkdir(parents=True)
    # build/logo.png, which a clip may end on, drawn afresh by the cover's own code.
    subprocess.run([sys.executable, str(ROOT / "AI-sprites-generator" / "cover.py"), "logo"], check=True)
    # Movie Maker records at the project's viewport size, not the window's, so the run gets its own.
    with viewport(WIDTH, HEIGHT):
        run = subprocess.run([GODOT, "--path", str(ROOT), "--write-movie", str(frames / "frame.png"),
                              "-s", f"res://tests/{name}_video.gd"], capture_output=True, text=True)
    print(run.stdout[-1500:])
    # A clip that falls back on a seed it could not find still runs to its end: say so.
    for line in run.stderr.splitlines():
        if "ERROR" in line and "UID duplicate" not in line:
            print(line)
    start = re.search(r"CLIP_START (\d+)", run.stdout)
    frame = re.search(r"FRAME (\d+) (\d+) (\d+) (\d+)", run.stdout)
    closeups = re.findall(r"CLOSEUP (\d+) (\d+) (\d+) (\d+) (\d+)", run.stdout)
    end = re.search(r"CLIP_END (\d+)", run.stdout)
    if run.returncode or not (start and frame and end) or "SCRIPT ERROR" in run.stderr:
        sys.exit(run.stderr[-3000:] or "The recording never reached its end")
    # start end, the frame, then five numbers a cut: its first frame and its view. No cut: one that starts
    # at the end, and is never shown (landing_media.py reads the first six).
    cut = [n for closeup in closeups for n in closeup] or [end[1], *frame.groups()]
    cuts.write_text(" ".join([start[1], end[1], *frame.groups(), *cut]))
    told = cuts.parent / "captions.txt"
    told.unlink(missing_ok=True)
    if SAY.search(run.stdout):
        told.write_text("\n".join(m[0] for m in SAY.finditer(run.stdout)), encoding="utf-8")


def captions(told: pathlib.Path, start: int, end: int) -> list[str]:
    """The drawtext filters for every caption `told` holds, each shown until the next is told; their text in
    files beside it, read relative to its folder (where ffmpeg runs: a Windows drive's colon would need
    escaping in a filter graph)."""
    from PIL import ImageFont
    if not told.exists():
        return []
    said = [m.groups() for m in SAY.finditer(told.read_text(encoding="utf-8"))]
    texts = told.parent / "captions"
    shutil.rmtree(texts, ignore_errors=True)
    texts.mkdir()
    font = "../../" + FONT.relative_to(ROOT).as_posix()
    filters = []
    for i, (frame, middle, style, big, small) in enumerate(said):
        since = (int(frame) - start) / FPS
        until = (int(said[i + 1][0]) - start) / FPS if i + 1 < len(said) else (end - start) / FPS
        lines = [(line.upper(), STYLES[style][0]) for line in big.split("|") if line]
        lines += [(small.upper(), STYLES[style][1])] if small else []
        sized = []
        for text, (size, fill) in lines:
            wide = ImageFont.truetype(str(FONT), size).getlength(text)
            sized.append((text, min(size, int(size * FIT * OUTPUT[0] / wide)), fill))
        tall = sum(size * 1.2 for _text, size, _fill in sized)
        top = float(middle) * OUTPUT[1] - tall / 2
        for j, (text, size, fill) in enumerate(sized):
            (texts / f"{i}_{j}.txt").write_text(text, encoding="utf-8")
            edge = max(4, size // 10)
            filters.append(f"drawtext=fontfile={font}:textfile=captions/{i}_{j}.txt:expansion=none:"
                           f"fontsize={size}:fontcolor={fill}:borderw={edge}:bordercolor=0x131313:"
                           f"shadowx=0:shadowy={edge}:shadowcolor=0x131313@0.6:y_align=font:"
                           f"x=(w-text_w)/2:y={top:.0f}:enable='gte(t,{since:.4f})*lt(t,{until:.4f})'")
            top += size * 1.2
    return filters


def encode(name: str, frames: pathlib.Path, cuts: pathlib.Path) -> None:
    numbers = [int(n) for n in cuts.read_text().split()]
    start, end = numbers[:2]
    views = [(start, *numbers[2:6])] + [tuple(numbers[i:i + 5]) for i in range(6, len(numbers), 5)]
    # Each view runs to the next one's first frame; one that starts where the next does is never shown.
    spans = [(max(view[0], start), min(after[0] if after else end, end), view[1:])
             for view, after in zip(views, views[1:] + [None])]
    spans = [span for span in spans if span[0] < span[1]]
    size = f"{OUTPUT[0]}:{OUTPUT[1]}"
    parts = [f"[s{i}]trim=start_frame={a - start}:end_frame={b - start},setpts=PTS-STARTPTS,"
             f"crop={w}:{h}:{x}:{y},scale={size}:flags=neighbor[v{i}]" for i, (a, b, (x, y, w, h)) in enumerate(spans)]
    joined = "".join(f"[v{i}]" for i in range(len(spans)))
    drawn = "".join(f"{text}," for text in captions(cuts.parent / "captions.txt", start, end))
    graph = (f"[0:v]split={len(spans)}" + "".join(f"[s{i}]" for i in range(len(spans))) + ";"
             + ";".join(parts) + f";{joined}concat=n={len(spans)}:v=1:a=0,{drawn}format=yuv420p[v]")
    # In a file ("-/filter_complex" reads one): a Short that tells a caption a press passes Windows' limit on a
    # command line's length.
    (cuts.parent / "graph.txt").write_text(graph, encoding="utf-8")
    length = (end - start) / FPS
    target = ROOT / "build" / f"{name}_video.mp4"
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y",
                    "-framerate", str(FPS), "-start_number", str(start), "-i", str(frames / "frame%08d.png"),
                    "-ss", f"{start / FPS:.4f}", "-t", f"{length:.4f}", "-i", str(frames / "frame.wav"),
                    "-/filter_complex", "graph.txt", "-map", "[v]", "-map", "1:a", "-frames:v", str(end - start),
                    "-c:v", "libx264", "-crf", "16", "-preset", "slow", "-c:a", "aac", "-b:a", "192k",
                    "-af", f"afade=t=out:st={length - 0.5:.3f}:d=0.5",
                    "-movflags", "+faststart", str(target)], check=True, cwd=cuts.parent)
    print("Wrote", target)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("name", help="the clip: tests/<name>_video.gd")
    parser.add_argument("--encode", action="store_true", help="encode the last recording again, without recording")
    args = parser.parse_args()
    out = ROOT / "build" / f"{args.name}_video"
    # Everything the clip needs, asked for before the minute it takes to record.
    script = ROOT / "tests" / f"{args.name}_video.gd"
    if args.encode:
        ready(script, out / "cuts.txt", record=False)
    else:
        ready(script)
        record(args.name, out / "frames", out / "cuts.txt")
    encode(args.name, out / "frames", out / "cuts.txt")
