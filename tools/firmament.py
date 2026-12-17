"""Hand-engraved solar and lunar plates on a seeded, layered indigo sky."""
from math import sin, cos, radians, pi
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw


def generate(sprite_dir: Path) -> None:
    rng = np.random.default_rng(1301)
    s = 3
    size = 1280*s, 720*s
    # Turbulence at six scales, composed in the native 16:9 frame.
    y, x = np.ogrid[-1:1:complex(size[1]), -1:1:complex(size[0])]
    x, y = x.astype("f"), y.astype("f")
    cloud = np.zeros((size[1], size[0]), dtype="f")
    for i, amplitude in enumerate([0.47, 0.32, 0.23, 0.15, 0.095, 0.05]):
        z = rng.normal(size=(7 << i, 12 << i)).astype("f")
        cloud += amplitude * np.asarray(Image.fromarray(z).resize(size, Image.Resampling.BICUBIC))
    haze = np.exp(-3.1 * (y + 0.39 * np.sin(5 * x) + cloud * 0.24)**2)
    side = np.exp(-7 * (np.abs(x) - .72)**2 - 2*y*y)
    wisp = np.maximum(.05, 1 + cloud * .65) * (.45 * haze + .61 * side)
    grain = rng.normal(0, 3, cloud.shape).astype("f")
    im = Image.merge("RGB", tuple(
        Image.fromarray(np.clip(base + wisp * light + grain, 0, 255).astype("uint8"))
        for base, light in [(9, 10), (13, 17), (24, 28)]
    ))
    del cloud, haze, grain, side, wisp
    d = ImageDraw.Draw(im, "RGBA")

    def point(p):
        return tuple(round(k*s) for k in p)

    def line(points, col, width=.65):
        d.line([point(p) for p in points], col, round(width*s), joint="curve")

    def arc(p, r, col, a=0, b=360, width=.65):
        u, v = p
        d.arc((point((u-r, v-r)), point((u+r, v+r))), a, b, col, round(width*s))

    def dot(p, r, col):
        u, v = p
        d.ellipse((point((u-r, v-r)), point((u+r, v+r))), col)

    def radial(p, r, a):
        return p[0] + cos(a)*r, p[1] + sin(a)*r

    def star(p, r, col):
        d.polygon([point(radial(p, r if j % 2 == 0 else r*.2, j*pi/4))
                   for j in range(8)], col)
        dot(p, r*.16, (255, 241, 195, 185))

    for _ in range(1640):
        p = rng.uniform(0, 1280), rng.uniform(0, 720)
        r = rng.uniform(.22, .92)
        dot(p, r, (255, 224, 166, int(rng.uniform(20, 167))))
        if r > .86:
            dot(p, r*2.8, (255, 196, 105, 14))
    # Engraved orbits and pierced constellations.
    for flip in (False, True):
        def mirror(u, v):
            return (1280-u if flip else u, v)

        gold = (215, 173, 105)
        for u, v, r in [(-180, -24, 350), (-180, -24, 356), (46, 753, 310),
                        (71, 480, 300), (-342, 539, 552), (445, 175, 323)]:
            arc(mirror(u, v), r, gold+(51,))
        stars = [(10, 211), (79, 263), (156, 232), (184, 148), (243, 172),
                 (297, 134), (267, 79)] if flip else [
                    (22, 231), (97, 187), (140, 226), (192, 211), (214, 239), (286, 175)]
        for pattern in (stars, [(28, 463), (57, 526), (118, 497), (196, 521),
                                (220, 593), (190, 637)]):
            poly = [mirror(u, v) for u, v in pattern]
            line(poly, (209, 192, 146, 78))
            for i, p in enumerate(poly):
                if i % 3 == 1:
                    arc(p, 6, gold+(92,))
                    star(p, 5.3, gold+(213,))
                else:
                    dot(p, 1.35, (255, 230, 192, 164))
        center = mirror(126, 361)
        pigment = (108, 196, 201) if flip else (231, 172, 87)
        for j in range(17):
            dot(center, 9+j*4, pigment+(3,))
        for r, a in [(20, 125), (24, 128), (48, 94), (52, 87), (69, 68), (89, 44)]:
            arc(center, r, pigment+(a,))
        for i in range(96):
            a = i*pi/48
            end = 50 if i % 4 else (57 if i % 12 == 0 else 54)
            line([radial(center, 48, a), radial(center, end, a)], gold+(95,))
            if i % 12 == 0:
                star(radial(center, 69, a), 3.6, gold+(135,))
            if i % 24 == 0:
                line([radial(center, 59, a), radial(center, 92, a)], gold+(112,))
                star(radial(center, 92, a), 4.5, gold+(180,))
        if flip:
            for r in np.arange(1, 20, .66):
                arc(center, r, pigment+(99,), -70, 110)
            dot((center[0]-6, center[1]-3), 18, (19, 35, 52, 255))
            arc((center[0]-6, center[1]-3), 18, pigment+(135,), -70, 113)
            star((center[0]-5, center[1]-4), 8, gold+(202,))
            for j in range(12):
                star(radial(center, 35, j*pi/6), 2.5 if j % 3 else 5, pigment+(135,))
        else:
            for j in range(32):
                a = j*pi/16
                tip = radial(center, (32 if j % 2 else 39 if j % 4 else 46), a)
                line([radial(center, 24, a-.07), tip, radial(center, 24, a+.07)], pigment+(163,))
                line([radial(center, 24, a), tip], pigment+(95,))
            dot(center, 19, pigment+(68,))
            for j in range(8):
                arc(radial(center, 9, j*pi/4), 9, gold+(85,))
            star(center, 14, gold+(176,))
        for sign in [-1, 1]:
            p = mirror(126, 361 + sign * 105)
            arc(p, 4, gold+(143,))
            line([p, mirror(126, 361 + sign * 141)], gold+(81,))
    im = im.resize((1920, 1080), Image.Resampling.LANCZOS)
    im.save(sprite_dir / "firmament.png")
