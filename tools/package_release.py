"""Import and export only Solstice's resources, even inside a shared workspace."""
from argparse import ArgumentParser
from hashlib import sha256
from pathlib import Path
from shutil import copy2, copytree
from subprocess import run
from tempfile import TemporaryDirectory
from zipfile import ZipFile, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build"
CACHE = ROOT / ".godot"
GODOT = Path(r"D:\DevTools\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe")
GAME = "SolsticePendulum"
PREFIX = GAME + "-v1.0.0-"
NOTICE = ROOT / "assets/fonts/OFL.txt"


def godot(stage, label, *args):
    log = ROOT / "qa_screenshots" / f"m4_{label}.log"
    log.parent.mkdir(exist_ok=True)
    result = run([GODOT, "--headless", "--path", ".", *args], cwd=stage, capture_output=True)
    log.write_bytes(result.stdout + result.stderr)
    errors = [line for line in log.read_text(encoding="utf-8", errors="replace").splitlines()
              if "ERROR:" in line or "WARNING:" in line]
    if result.returncode or errors:
        raise RuntimeError(f"{label} returned {result.returncode}, see {log}\n" + "\n".join(errors[:8]))
    print(f"PASS {label}", flush=True)


def prepare(stage):
    for name in ("project.godot", "default_bus_layout.tres", "export_presets.cfg"):
        copy2(ROOT / name, stage / name)
    for folder in ("assets", "scenes", "scripts", "shaders", "tests"):
        copytree(ROOT / folder, stage / folder)
    godot(stage, "import", "--import")
    # Headless tests in the source project use the same res:// paths.
    copytree(stage / ".godot/imported", CACHE / "imported", dirs_exist_ok=True)
    for pattern in ("assets/**/*.import", "tests/**/*.uid", "scripts/**/*.uid", "shaders/**/*.uid"):
        for source in stage.glob(pattern):
            target = ROOT / source.relative_to(stage)
            if not target.exists():
                copy2(source, target)
    (stage / "build/web").mkdir(parents=True)
    (stage / "build/.gdignore").touch()


def archive(stage, suffix, files):
    out = stage / (PREFIX + suffix + ".zip")
    with ZipFile(out, "w", compression=ZIP_DEFLATED, compresslevel=9) as z:
        for name, source in sorted(files.items()):
            if isinstance(source, bytes):
                z.writestr(name, source)
            else:
                z.write(source, name)
    with ZipFile(out) as z:
        if z.testzip() or set(z.namelist()) != set(files):
            raise ValueError("ZIP verification failed")
    print(out.name, out.stat().st_size, "bytes", sha256(out.read_bytes()).hexdigest(), flush=True)
    return out


def web(stage):
    godot(stage, "web", "--export-release", "Web", "build/web/index.html")
    folder = stage / "build/web"
    files = {f.name: f for f in folder.iterdir() if f.is_file()}
    html = files["index.html"].read_text(encoding="utf-8")
    for fragment in ("GODOT_THREADS_ENABLED = false", '"canvasResizePolicy":2', "#0b0f1a", "contextmenu"):
        if fragment not in html:
            raise ValueError("Web template missing " + fragment)
    if not {"index.js", "index.wasm", "index.pck", "index.audio.worklet.js"} <= files.keys():
        raise ValueError("Web runtime incomplete")
    files["OFL.txt"] = NOTICE
    out = archive(stage, "web", files)
    if out.stat().st_size > 30_000_000:
        raise ValueError("Web ZIP exceeds 30 MB")
    (BUILD / "web").mkdir(exist_ok=True)
    for name, source in files.items():
        copy2(source, BUILD / "web" / name)
    out.replace(BUILD / out.name)


def windows(stage):
    exe = GAME + ".exe"
    godot(stage, "windows", "--export-release", "Windows Desktop", "build/" + exe)
    old = BUILD / (PREFIX + "win64.zip")
    readme = GAME + "/README.txt"
    # Preserve the bilingual distribution's existing control guide on a refresh.
    docs = {GAME + "/README.md": ROOT / "README.md"}
    if old.exists():
        with ZipFile(old) as z:
            if readme in z.namelist():
                docs = {readme: z.read(readme)}
    artifact = stage / "build" / exe
    out = archive(stage, "win64", {GAME + "/" + exe: artifact, GAME + "/OFL.txt": NOTICE, **docs})
    artifact.replace(BUILD / exe)
    out.replace(old)


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("target", choices=["import", "web", "windows", "all"], default="all", nargs="?")
    target = parser.parse_args().target
    CACHE.mkdir(exist_ok=True)
    BUILD.mkdir(exist_ok=True)
    with TemporaryDirectory(dir=CACHE, prefix="solstice-") as work:
        stage = Path(work)
        prepare(stage)
        if target in ("web", "all"):
            web(stage)
        if target in ("windows", "all"):
            windows(stage)
