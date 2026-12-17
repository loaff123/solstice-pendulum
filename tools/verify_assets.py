"""Audit the on-disk M1 assets without generating them. Write a 1:1 proof sheet."""
from hashlib import sha256
from pathlib import Path
import wave

import numpy as np
from PIL import Image

import generate_audio


ROOT = Path(__file__).resolve().parents[1]
ENVIRONMENT = {"firmament": (1920, 1080), "arena_floor_dial": 1024,
               "gear_ring_outer": 1024, "gear_ring_inner": 768}
CAST = {"player_bellbearer": 128, "sun_pendulum": 96, "echo_pendulum": 96,
        "vesper_mine": 64, "sanctuary_bell": 128, "pillar_obsidian": 128,
        "enemy_cinder_mote": 96, "enemy_prism_lancer": 128, "enemy_belfry_golem": 160,
        "enemy_eclipse_cantor": 128, "projectile_crescent": 64}
BOSS = {"boss_horologist_ring": 320, "boss_horologist_core": 256}
SHIELDS = {"boss_mirror_shield": 256, "enemy_belfry_shield": 160}
PARTICLES = {"particle_spark": 64, "particle_shard": 64, "particle_soft_glow": 128,
             "particle_ring": 128}
HUD = {"ui_heart_full": 64, "ui_heart_empty": 64, "ui_aegis_icon": 64, "ui_dash_pip": 48}
RELICS = {"relic_" + name: 128 for name in (
    "prism_splitter quicksilver_tether resonant_chime gravity_recall chrono_shard "
    "twin_pendulum vesper_mines stained_aegis overclocked_spring").split()}


def check_names(folder, extension, manifest):
    expected = {name + extension for name in manifest}
    found = {p.relative_to(folder).as_posix() for p in folder.rglob("*")
             if p.suffix.lower() == extension}
    if expected != found:
        raise ValueError(f"{folder.name}: missing {sorted(expected-found)}, "
                         f"unexpected {sorted(found-expected)}")


def unique(seen, name, data):
    other = seen.setdefault(sha256(data).digest(), name)
    if other != name:
        raise ValueError(f"{name} duplicates {other}")


def check_pngs():
    seen, proof = {}, {}
    for folder, manifest in (("sprites", ENVIRONMENT | CAST | BOSS | SHIELDS | PARTICLES),
                             ("ui", HUD | RELICS)):
        path = ROOT / "assets" / folder
        check_names(path, ".png", manifest)
        for name, size in manifest.items():
            dims = (size, size) if isinstance(size, int) else size
            mode = "RGB" if name == "firmament" else "RGBA"
            with Image.open(path / (name + ".png")) as im:
                if (im.format, im.size, im.mode) != ("PNG", dims, mode):
                    raise ValueError(f"{name}: expected a {mode} PNG of size {dims}")
                rgb = np.asarray(im)[..., :3]
                if mode == "RGBA":
                    alpha = np.asarray(im.getchannel("A"))
                    visible = alpha > 32
                    if (alpha.max() < 200 or (alpha == 0).mean() < .01 or
                            visible.mean() < .03 or not ((alpha > 0) & (alpha < 255)).any()):
                        raise ValueError(f"{name}: empty, opaque or unfiltered alpha mask")
                    rgb = rgb[visible]
                # White particles are intentionally shaded by the engine via modulation.
                if name in PARTICLES:
                    if rgb.max() < 200:
                        raise ValueError(f"{name}: missing bright particle mask")
                elif rgb.reshape(-1, 3).std(axis=0).max() < 6:
                    raise ValueError(f"{name}: insufficient visible color variation")
                unique(seen, name, im.convert("RGBa" if mode == "RGBA" else "RGB").tobytes())
                if name not in ENVIRONMENT:
                    proof[name] = im.crop(im.getbbox())
    print(f"PASS  {len(seen)} unique PNGs, dimensions, color and alpha.")
    return proof


def strip(images, vertical=False):
    """Place at natural size, with only fully transparent bounding margins removed."""
    sizes = [im.size[::-1] if vertical else im.size for im in images]
    length = sum(w for w, h in sizes) + 12 * (len(images)-1)
    height = max(h for w, h in sizes)
    extent = (length, height)
    dest = Image.new("RGBA", extent[::-1] if vertical else extent)
    offset = 0
    for im, (w, h) in zip(images, sizes):
        pos = (offset, (height-h)//2)
        dest.alpha_composite(im, pos[::-1] if vertical else pos)
        offset += w+12
    return dest


def write_proof(images):
    def group(names, vertical=False):
        return strip([images[k] for k in names], vertical)

    extras = strip([group(HUD), group(PARTICLES)], vertical=True)
    middle = strip([group(BOSS), group(SHIELDS, vertical=True), extras])
    art = strip([group(CAST), middle, group(RELICS)], vertical=True)
    sheet = Image.new("RGB", (art.width+32, art.height+32), "#12192B")
    sheet.paste(art, (16, 16), art)
    output = ROOT / "qa_screenshots" / "assets.png"
    output.parent.mkdir(exist_ok=True)
    sheet.save(output)
    print(f"PROOF {len(images)} illustrations at native scale in {output.relative_to(ROOT)}")


def check_wavs():
    names = [f"bgm_layer_{s}" for s in generate_audio.LAYERS]
    names += [f"sfx_chime_{i}" for i in range(8)]
    names += [f"sfx_{s}" for s in generate_audio.EFFECTS]
    check_names(generate_audio.OUT, ".wav", names)
    seen = {}
    for name in names:
        with wave.open(str(generate_audio.OUT / (name + ".wav")), "rb") as wav:
            unique(seen, name, wav.readframes(wav.getnframes()))
    generate_audio.verify()


if __name__ == "__main__":
    sprites = check_pngs()
    check_wavs()
    write_proof(sprites)
