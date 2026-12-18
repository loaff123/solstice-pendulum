"""Bake the game's two static, portable Noto SC faces. Requires fontTools.

Run after adding UI text: python tools/subset_fonts.py [--font-dir PATH]
Source files: NotoSerifSC-VF.ttf and NotoSansSC-VF.ttf. See assets/fonts/OFL.txt.
"""

import argparse
import os
from io import BytesIO
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "assets" / "fonts"
EXTRA = (
    "ⅠⅡⅢⅣⅤⅥⅦⅧⅨⅩⅪⅫⅰⅱⅲⅳⅴⅵⅶⅷⅸⅹⅺⅻ〇零一二三四五六七八九十百千万亿"
    "×·—–−÷±…‘’“”←↑→↓★☆◇◆○●◎∞　《》〈〉「」【】、。！？：；，％（）［］＋＝～"
)


def repertoire() -> set[int]:
    chars = set(range(32, 127)) | set(map(ord, EXTRA))
    # Also cover text drawn outside the localization table, including the title.
    for source in (ROOT / "scripts").rglob("*.gd"):
        chars.update(ord(c) for c in source.read_text(encoding="utf-8") if c.isprintable())
    return chars


def build(source: Path, family: str, weight: int, style: str, chars: set[int]) -> bytes:
    options = subset.Options()
    options.name_IDs = list(range(15))  # Keep authorship, trademarks and OFL metadata.
    options.ignore_missing_unicodes = False
    options.drop_tables += ["vhea", "vmtx"]  # The game uses horizontal text only.
    selector = subset.Subsetter(options=options)
    selector.populate(unicodes=chars)

    with TTFont(source, recalcTimestamp=False) as font:
        # Trim the variation data to the game repertoire before pinning the axis.
        selector.subset(font)
        instantiateVariableFont(font, {"wght": weight}, inplace=True)
        if weight >= 700:
            font["OS/2"].fsSelection |= 1 << 5  # BOLD
            font["head"].macStyle |= 1
        # Replace the original Thin/ExtraLight defaults with distinct static names.
        postscript = family.replace(" ", "") + "-" + style
        names = {1: family, 2: style, 3: postscript + "-Subset", 4: family + " " + style, 6: postscript}
        for key, value in names.items():
            font["name"].setName(value, key, 3, 1, 0x409)
        stream = BytesIO()
        font.save(stream)

    data = stream.getvalue()
    with TTFont(BytesIO(data)) as result:
        if "fvar" in result or result["OS/2"].usWeightClass != weight:
            raise ValueError(f"{source.name}: failed to instantiate weight {weight}")
        if not chars.issubset(result.getBestCmap()):
            raise ValueError(f"{source.name}: incomplete Unicode coverage")
        if len(data) >= 600_000:
            raise ValueError(f"{source.name}: over the 600 kB font budget")
    return data


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--font-dir", type=Path, default=Path(os.getenv("WINDIR", "C:/Windows")) / "Fonts")
    args = parser.parse_args()
    chars = repertoire()
    OUTPUT.mkdir(exist_ok=True, parents=True)
    for face, weight, style in [("Serif", 700, "Bold"), ("Sans", 550, "Medium")]:
        source = args.font_dir / f"Noto{face}SC-VF.ttf"
        data = build(source, f"Solstice {face} SC", weight, style, chars)
        path = OUTPUT / f"noto_{face.lower()}_sc.ttf"
        path.write_bytes(data)
        print(f"{path.name}: {len(data):,} bytes, weight {weight}, {len(chars)} code points covered")


if __name__ == "__main__":
    main()
