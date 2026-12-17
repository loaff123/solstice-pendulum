"""Solstice Pendulum miniature workshop.

All dimensions below use a 128-unit drafting grid centred on the pivot.
Each plate is painted in layers at 4x native size. Bezier contours, metallic
ramps, gemstone cuts, rose windows and glows are drawn without source images.
"""
from contextlib import contextmanager
from functools import lru_cache
from math import ceil, cos, radians, sin

import numpy as np
from PIL import Image, ImageDraw

INK = "0b0f1a"
SHADOW = "211524"
BRIGHT = "fff7d6"
GOLD = "e8c67b"
BRASS = "c99a49"
UMBER = "8b6224"
MINT = "7bf2e3"
RED = "f25c66"
AMBER = "ffb830"
PAPER = "f4ede0"

# Enamel ramps have a narrow reflected light on the far edge. The dark
# oxidation tones keep nested metal plates legible in the reduced atlas.
BRONZE = ("633515", "c88735", "ffe39a", "d49a42", "a25a21", "532e21", "c99a49")
GILT = ("8b6224", "f0bf60", "fff7d6", "f4bb52", "88461e", "f2cb7c")
PORCELAIN = ("fffdf3", "fffdf3", PAPER, "d9ceba", "8e7790", PAPER)
IRON = ("455479", "252e47", "131a2d", INK, "364066")
GLASS = ("defbf6", MINT, "2ebfa8", "146973", "172f4b")
SCARLET = ("ffb95c", RED, "c93847", "761936", "381529")
LIGHT = (BRIGHT, "ffe07d", "ffb830", "ea5b0d", "821b26")


@lru_cache(None)
def rgb(hex_color):
    return tuple(bytes.fromhex(hex_color))


@lru_cache(None)
def lut(colors):
    levels = np.linspace(0, 1, len(colors))
    samples = np.linspace(0, 1, 256)
    return np.stack([np.interp(samples, levels, row) for row in
                     zip(*map(rgb, colors))], -1).round().astype(np.uint8)


def polar(a, r, x=0, y=0):
    """Degrees clockwise from twelve o'clock."""
    a = radians(a)
    return x + sin(a) * r, y - cos(a) * r


def arc(x, y, rx, ry, start=0, end=360):
    return [(x + rx * sin(a), y - ry * cos(a)) for a in
            np.linspace(radians(start), radians(end), ceil(abs(end-start)/3)+1)]


def ngon(x, y, r, sides, tilt=0):
    return [polar(tilt + 360 * i / sides, r, x, y) for i in range(sides)]


def diamond(x, y, w, h):
    return [(x, y-h), (x+w, y), (x, y+h), (x-w, y)]


def contour(points):
    """Line / quadratic / cubic segments have 2 / 4 / 6 coordinates."""
    if all(len(q) == 2 for q in points):
        return points
    result = [points[0]]
    for q in points[1:]:
        if len(q) == 2:
            result.append(q)
            continue
        x, y = result[-1]
        for step in range(1, 25):
            t = step/24
            s = 1-t
            if len(q) == 4:
                result.append((s*s*x+2*s*t*q[0]+t*t*q[2],
                               s*s*y+2*s*t*q[1]+t*t*q[3]))
            else:
                result.append((s**3*x+3*s*s*t*q[0]+3*s*t*t*q[2]+t**3*q[4],
                               s**3*y+3*s*s*t*q[1]+3*s*t*t*q[3]+t**3*q[5]))
    return result


class Plate:
    def __init__(self, size):
        self.size = size
        self.n = size * 4
        self.image = Image.new("RGBA", (self.n, self.n))
        self.s = self.n/128
        self.m = self.s*np.eye(2)
        self.d = np.full(2, self.n/2)

    @contextmanager
    def at(self, x=0, y=0, angle=0, k=1, flip=1):
        m, d, scale = self.m, self.d, self.s
        c, s = cos(radians(angle)), sin(radians(angle))
        self.m = k * m @ np.array([[c*flip, -s], [s*flip, c]])
        self.d = d + m @ (x, y)
        self.s *= k
        try:
            yield
        finally:
            self.m, self.d, self.s = m, d, scale

    def project(self, points):
        dst = np.asarray(contour(points)) @ self.m.T + self.d
        return [tuple(p) for p in (dst-.5).round().astype(int).tolist()]

    def stroke(self, path, color, w):
        if color and w > 0:
            ImageDraw.Draw(self.image).line(path, rgb(color), max(1, round(w*self.s)), joint="curve")

    def line(self, points, color, w=1):
        self.stroke(self.project(points), color, w)

    def shape(self, points, fill, edge=INK, w=1.65, angle=33):
        path = self.project(points)
        if isinstance(fill, tuple):
            # A per-piece ramp follows the local curve's bounding interval.
            xs, ys = zip(*path)
            x0, y0 = min(xs), min(ys)
            width, height = max(xs)-x0+1, max(ys)-y0+1
            mask = Image.new("L", (width, height))
            ImageDraw.Draw(mask).polygon([(x-x0, y-y0) for x, y in path], 255)
            ax, ay = self.m @ (cos(radians(angle)), sin(radians(angle)))
            dx = ax * np.arange(width, dtype=np.float32)
            dy = ay * np.arange(height, dtype=np.float32)
            values = dx[None, :] + dy[:, None]
            interval = max(1e-6, np.ptp(values))
            indices = ((values-values.min())*(255 / interval)).round().astype(np.uint8)
            self.image.paste(Image.fromarray(lut(fill)[indices]), (x0, y0), mask)
        elif fill:
            ImageDraw.Draw(self.image).polygon(path, rgb(fill))
        self.stroke(path+[path[0]], edge, w)

    def disk(self, x, y, r, fill, edge=INK, w=1.65, angle=33):
        self.shape(arc(x, y, r, r), fill, edge, w, angle)

    def glow(self, x, y, r, color=AMBER, strength=.8):
        cx, cy = self.d + self.m @ (x, y)
        radius = r*self.s
        x0, y0 = int(cx-radius), int(cy-radius)
        xx = (np.arange(ceil(2*radius)+1) + x0 + .5 - cx) / radius
        yy = (np.arange(ceil(2*radius)+1) + y0 + .5 - cy) / radius
        d2 = xx[None, :]**2 + yy[:, None]**2
        intensity = np.clip(1-d2, 0, 1)**2 * np.exp(-4*d2)
        alpha = np.uint8((intensity*strength*255).clip(0, 255).round())
        layer = Image.new("RGBA", alpha.shape[::-1], rgb(color))
        layer.putalpha(Image.fromarray(alpha))
        self.image.alpha_composite(layer, (x0, y0))

    def jewel(self, x, y, w, h, palette=GLASS, edge=INK, thickness=1.2):
        corners = diamond(x, y, w, h)
        for i, color in enumerate(palette[:4]):
            self.shape([corners[i-1], corners[i], (x-.09*w, y-.11*h)], color, None)
        self.shape(corners, None, edge, thickness)

    def glint(self, x, y, w, h, color=BRIGHT):
        self.shape([(x, y-h), (x+.15*w, y-.13*h), (x+w, y), (x+.15*w, y+.13*h),
                    (x, y+h), (x-.15*w, y+.13*h), (x-w, y), (x-.15*w, y-.13*h)],
                   color, None)

    def save(self, folder, name):
        # Resize premultiplied to preserve the saturated feathered edges.
        tex = self.image.convert("RGBa").resize((self.size, self.size),
                                                Image.Resampling.LANCZOS).convert("RGBA")
        tex.save(folder / f"{name}.png")


def bellbearer(p):
    # Split, tapering tails of the mantle and gilt sabatons.
    for side in (-1, 1):
        with p.at(flip=side):
            p.shape([(1, 5), (31, 4), (39, 23, 52, 40), (41, 39), (40, 49),
                     (22, 45), (12, 56), (2, 42)], SCARLET, INK, 3)
            p.shape([(4, 23), (19, 26), (21, 51), (24, 56, 15, 58), (10, 58), (6, 52)],
                    IRON, INK, 3)
            p.shape([(6, 40), (21, 38), (20, 47), (10, 51)], BRONZE)
            p.shape([(0, 5), (33, 0), (31, 27, 39, 44), (27, 42), (24, 49),
                     (12, 44), (0, 51)], PORCELAIN, INK, 2.8, -20)
            p.line([(4, 43), (11, 38), (22, 43), (28, 36), (35, 38)], UMBER, 1.7)
            p.shape([(9, 21), (22, 14), (24, 39)], "907681", None)
            p.shape([(21, 1), (42, -4), (45, 20), (40, 28, 30, 29), (25, 21)],
                    IRON, INK, 3)
            p.shape([(29, 12), (43, 9), (46, 17), (32, 23)], GILT)
            # Curved brass pauldrons.
            p.shape([(16, -10), (43, -23, 47, -1), (50, 10), (36, 7, 28, 15), (18, 10)],
                    BRONZE, INK, 3)
            p.line([(23, -9), (37, -17, 43, -6)], BRIGHT, 2)
            p.line([(27, 9), (37, 1, 47, 5)], UMBER, 2)
            p.disk(39, 0, 3.3, GILT, SHADOW, 1)
    p.shape([(-18, 9), (0, 1), (18, 9), (9, 37), (0, 46), (-9, 37)], IRON, INK, 2)
    p.line([(-14, 12), (0, 41), (14, 12)], BRASS, 2.2)
    # Deep hood around the midnight porcelain face, trimmed like sun rays.
    p.shape([(0, -60), (13, -55, 37, -47, 36, -21), (37, -10, 43, -4),
             (36, 1), (32, 10), (9, 12), (-15, 12), (-33, 8), (-38, 0),
             (-43, -4), (-34, -16, -35, -26), (-35, -42, -21, -52, 0, -60)],
            PORCELAIN, INK, 3.5, 62)
    for side in (-1, 1):
        with p.at(flip=side):
            p.shape([(23, -38), (36, -22), (33, -19), (38, -5), (30, -8)],
                    "bcb0a6", None)
            p.line([(38, -4), (29, -8), (25, -18)], GOLD, 1.7)
    p.shape([(0, -40), (20, -31, 29, -21, 28, -4), (22, 10, 0, 10),
             (-22, 10, -28, -4), (-28, -21, -20, -31, 0, -40)],
            (INK, "181426", "3a2336"), UMBER, 2.8, 90)
    for side in (-1, 1):
        with p.at(flip=side):
            p.line([(0, -44), (24, -33, 30, -19, 31, -7)], BRIGHT, 2)
            p.shape([(0, -30), (11, -24), (23, -23), (21, -6), (13, 5), (0, 9)],
                    PORCELAIN, None, angle=72)
            p.shape([(5, -12), (11, -18, 20, -18), (18, -7, 8, -5), (6, -7)], INK, None)
            p.glow(12, -12, 6, AMBER, .5)
            p.line([(12, -14), (10.8, -9)], "ffe07d", 2)
            p.line([(17, -6), (15, 0)], UMBER, 1.5)
    p.shape([(0, -32), (4, -22), (0, -4), (-4, -22)], GILT, UMBER, 1)
    p.jewel(0, -42, 7, 12, GILT, UMBER)
    p.jewel(0, -42, 4, 7, LIGHT, "8b4324", 1)
    # Crimson collar and amber heart lantern.
    p.shape([(-29, -2), (-2, 8, 27, -2), (33, 7), (18, 17, -4, 20),
             (-25, 16), (-32, 6)], SCARLET, INK, 2.5, 84)
    p.line([(-27, 5), (-7, 13, 18, 10)], RED, 2.5)
    p.shape([(18, 4), (30, 1), (35, 10), (25, 17), (16, 14)], SCARLET, SHADOW, 2)
    p.jewel(25, 9, 6, 7, GILT, UMBER)
    p.disk(0, 20, 11, BRONZE, SHADOW, 2.5)
    p.disk(0, 20, 7.8, "c35e14", INK, 1.7)
    p.glow(0, 20, 21, AMBER, .93)
    p.jewel(0, 20, 5, 9, (BRIGHT, "fffddd", "ffe07d", "ffb830"), GOLD, .9)
    p.glint(0, 20, 10, 10)


def sanctuary(p):
    # Heavy plinth engraved with gilt teeth and lit glass inlays.
    p.shape(arc(0, 14, 56, 45), BRONZE, INK, 3)
    p.shape(arc(0, 8, 56, 44), IRON, GOLD, 2)
    for j in range(24):
        x, y = polar(j*15, 50)
        with p.at(x, y*.77+8, angle=j*15):
            p.jewel(0, 0, 3.4, 5.3, GLASS if j % 3 == 0 else GILT, thickness=.9)
    p.shape(arc(0, 8, 44, 34), "142c37", BRASS, 1.5)
    # Crown loop and cast shoulder.
    p.disk(0, -46, 13, BRONZE, INK, 2.5)
    p.disk(0, -46, 6.4, INK, GOLD, 1.5)
    p.shape([(-13, -33), (-10, -43), (10, -43), (13, -33)], GILT, SHADOW, 2)
    p.shape([(-44, 24), (-25, 9, -38, -32, -14, -37),
             (-6, -39, 6, -39, 14, -37), (38, -32, 25, 9, 44, 24),
             (42, 36), (-42, 36)], BRONZE, INK, 3.3, 1)
    for s in (-1, 1):
        with p.at(flip=s):
            p.shape([(15, -33), (24, -32, 25, -27, 29, -21),
                     (29, -6, 31, 9, 41, 22), (31, 18), (17, 5, 24, -18, 15, -33)],
                    ("8b491e", "dc9440", "562920", "e8c67b"), "683412", 1.3)
            p.line([(30, -20), (29, 4, 39, 16)], GOLD, 1.8)
    # Small hammered facets catch the light in the bell's waist.
    rng = np.random.default_rng(1642)
    for _ in range(96):
        x, y = rng.uniform(-23, 23), rng.uniform(-16, 12)
        p.line([(x-.42, y), (x+.42, y-.4)], GOLD if x < 0 else UMBER, .9)
    for y, r in ((-23, 30), (11, 37)):
        band = [(-r, y-2), (-r, y+4), (0, y+10, r, y+4),
                (r, y-2), (0, y+3, -r, y-2)]
        p.shape(band, ("133443", "2ebfa8", "175a60", "133443"), SHADOW, 1.8, 3)
        p.line([(-r, y-2), (0, y+3, r, y-2)], GOLD, 1.6)
        p.line([(-r, y+5), (0, y+11, r, y+5)], BRASS, 1.5)
        for x in range(-24, 25, 12):
            p.jewel(x, y+3.5-x*x*.002, 2.4, 2.2, GILT, thickness=.5)
    for s in (-1, 1):
        with p.at(flip=s):
            p.line([(10, -2), (25, -14, 22, -2), (18, 10, 14, 0)], "763d1b", 2)
            p.line([(12, -5), (24, -16, 22, -4)], GOLD, 1.5)
    p.jewel(0, -3, 13, 20, GILT, SHADOW, 1.7)
    p.jewel(0, -3, 8.6, 14, GLASS, "153844", 1.9)
    p.glow(0, -4, 14, MINT, .45)
    p.glint(-2, -7, 4, 8)
    p.shape([(-45, 20), (0, 26, 45, 20), (48, 29), (46, 36),
             (0, 46, -46, 36), (-48, 29)], GILT, INK, 2.7, 0)
    p.shape(arc(0, 33, 46, 8), (SHADOW, INK, "8b4324"), SHADOW, 1.8, 90)
    p.line([(-45, 30), (0, 19, 45, 30)], BRIGHT, 2)
    p.disk(0, 36, 10, BRONZE, INK, 2)
    p.glow(0, 38, 17, MINT, .38)
    p.jewel(0, 38, 4.8, 7, GLASS, INK, .9)
    p.glint(-21, -22, 7, 7)


def solar(p, echo=False):
    ray = MINT if echo else AMBER
    cage = ("17465a", "2ebfa8", "ecfffb", MINT, "156774", "2ebfa8") if echo else GILT
    haze = "2ebfa8" if echo else "ff7f00"
    deep = "146973" if echo else "bf4c07"
    p.glow(0, 0, 62, haze)
    for i in range(12):
        with p.at(angle=30*i):
            p.jewel(0, -42, 7 if i%3 == 0 else 4.8,
                    18 if i%3 == 0 else 11, cage, SHADOW, 1.8)
    p.disk(0, 0, 43, cage, SHADOW, 2.5)
    p.disk(0, 0, 37, IRON, INK, 2)
    for j in range(24):
        a = j*15
        p.line([polar(a, 29), polar(a, 36)], ray, 1.6)
        if j % 3 == 0:
            p.disk(*polar(a, 40), 3.8, cage, SHADOW, 1.5)
    p.disk(0, 0, 31, deep, ray, 2.4)
    for s in (-1, 1):
        with p.at(angle=34*s):
            p.line(arc(0, 0, 18, 47), SHADOW, 6.8)
            p.line(arc(0, 0, 18, 47), ray, 4.5)
            p.line(arc(0, 0, 18, 47, -94, 95), BRIGHT, 2.5)
    p.glow(0, 0, 60, haze, 1.35)
    p.disk(0, 0, 19, "ddfff8" if echo else "fff7ba", ray, 3.2)
    p.glow(0, 0, 37, ray, .81)
    p.disk(0, 0, 11.5, BRIGHT, None)
    p.glint(0, 0, 36, 37, "ffffff")
    p.glint(-27, -25, 9, 10)


def vesper(p):
    p.shape(ngon(0, 0, 56, 8, 22.5), BRONZE, INK, 3)
    p.shape(ngon(0, 0, 47, 8, 22.5), IRON, SHADOW, 2)
    for i in range(8):
        with p.at(angle=i*45):
            p.jewel(0, -45, 6, 12, LIGHT, SHADOW, 2)
            p.line([(-11, -36), (0, -26), (11, -36)], GOLD, 2)
    p.disk(0, 0, 26, "692117", AMBER, 2.5)
    p.glow(0, 0, 52, "ff8711", 1)
    p.glint(0, 0, 30, 36)
    with p.at(angle=45):
        p.glint(0, 0, 18, 18)
    p.disk(0, 0, 6, BRIGHT, None)


def pillar(p):
    p.shape(ngon(0, 7, 55, 8, 22.5), IRON, INK, 3)
    p.shape(ngon(0, 0, 58, 8, 22.5), BRONZE, INK, 3)
    p.shape(ngon(0, 0, 52, 8, 22.5), IRON, SHADOW, 2)
    for i in range(8):
        with p.at(angle=i*45):
            p.shape([(-19, -47), (-13, -31), (13, -31), (19, -47)],
                    ("394260", "111726", "455479") if i in (0, 6, 7) else IRON)
            p.line([(19, -45), (8, -19)], BRASS, 2)
            p.line([(-12, -43), (0, -36), (12, -43)], GOLD, 1.3)
            p.jewel(0, -40, 3, 5, GILT)
    p.shape(ngon(0, 0, 31, 8, 22.5), IRON, GOLD, 1.8)
    for j in range(4):
        with p.at(angle=j*90):
            p.line([(0, -26), (6, -18), (14, -24), (9, -11), (17, -8)], BRASS, 1.4)
            p.shape([(0, -26), (3, -13), (-3, -13)], GILT, None)
    p.jewel(0, 0, 13, 16, GILT, SHADOW)
    p.jewel(0, 0, 9, 12, GLASS, INK)
    p.glow(0, 0, 24, MINT, .5)


def cinder(p):
    for side in (-1, 1):
        with p.at(flip=side):
            # Articulated, scythe-like limbs and tarsal claws.
            for j in range(3):
                with p.at(x=19, y=j*14-10, angle=(j-1)*30):
                    p.shape([(0, -4), (22, -10), (36, 1), (23, -1), (6, 9)], IRON, INK, 3)
                    p.line([(12, -6), (22, -9), (31, -1)], RED, 2.3)
                    p.disk(16, -4, 4, BRONZE)
            p.shape([(7, -19), (26, -14), (39, -46, 6, -59),
                     (14, -48), (9, -46), (15, -41), (15, -34)], BRONZE, INK, 3)
            p.line([(22, -31), (31, -45, 13, -54)], GOLD, 1.8)
    p.shape([(0, -40), (24, -37, 27, -22), (31, 11), (24, 35), (0, 57),
             (-24, 35), (-31, 11), (-27, -22), (-24, -37, 0, -40)],
            SCARLET, INK, 3)
    for side in (-1, 1):
        with p.at(flip=side):
            p.shape([(0, -13), (29, -22), (37, -13, 36, 14, 25, 37),
                     (20, 33), (4, 51), (6, 15)], ("515577", "25324d", INK, "692136"), INK, 2.8)
            p.line([(25, -15), (35, 1, 31, 18)], RED, 2.3)
            p.line([(5, 31), (19, 11), (13, 6), (31, -6)], "ff4c1d", 3.2)
            p.line([(17, 10), (28, 13)], "ff753d", 2)
            p.line([(18, 10), (14, 6), (25, -2)], "ffdd7a", 1.5)
            p.shape([(0, -32), (20, -39), (30, -22), (13, -10), (0, -17)], IRON, INK, 2.5)
            p.shape([(5, -25), (19, -33), (16, -24), (8, -21)], AMBER, RED, 1)
            p.glow(12, -27, 14, "ff4425", .65)
    p.glow(0, 7, 39, "ff4717", .92)
    p.jewel(0, 1, 10, 22, LIGHT, SHADOW, 2.4)
    p.jewel(0, 0, 5, 11, (BRIGHT, "fffdda", "ffdc66", AMBER), None)


def lancer(p):
    for side in (-1, 1):
        with p.at(flip=side):
            p.shape([(2, 7), (18, 7), (28, 22, 22, 45), (13, 32), (8, 54)],
                    SCARLET, INK, 2.6)
            p.shape([(6, 4), (28, 0), (39, 31), (28, 27), (35, 42), (11, 27)],
                    BRONZE, INK, 2.5)
            p.shape([(14, 18), (22, 1), (31, 27)], SCARLET, SHADOW)
            p.shape([(4, -10), (39, -32), (56, 10), (34, 1), (43, 20), (18, 9)],
                    GILT, INK, 3)
            p.shape([(12, -9), (36, -25), (48, 2), (33, -7), (26, 5)], SCARLET)
            p.line([(15, -8), (34, -17), (41, -4)], "ffe07d", 1.5)
            p.jewel(28, -7, 6, 10, GLASS, SHADOW, 2)
    p.jewel(0, 11, 22, 49, BRONZE, INK, 2.8)
    p.jewel(0, 13, 17, 37, SCARLET, SHADOW, 2.3)
    p.line([(-15, 13), (0, 27), (15, 13)], GOLD, 2)
    p.shape([(-16, -3), (-12, -28), (12, -28), (16, -3), (0, 15)], IRON, INK, 2.4)
    p.line([(-12, -6), (0, 3), (12, -6)], RED, 4)
    p.line([(-9, -5), (0, 2), (9, -5)], "ffe07d", 1.8)
    p.shape([(0, -62), (15, -16), (0, -21), (-15, -16)], GILT, INK, 2)
    p.jewel(0, -33, 9, 27, SCARLET, SHADOW)
    p.glow(0, -40, 28, "fa3325", .65)
    p.line([(0, -60), (-2, -31)], BRIGHT, 2.6)
    p.glint(0, -39, 8, 10)


def golem(p):
    # Forward is -Y. The fluted rear armour exposes the large return target.
    p.shape(ngon(0, 0, 51, 8, 22.5), IRON, INK, 3)
    for side in (-1, 1):
        with p.at(flip=side):
            p.shape([(10, 24), (32, 20), (35, 44), (26, 51), (16, 47)], BRONZE, INK, 2.5)
            p.line([(17, 38), (33, 33)], GOLD, 2)
            p.shape([(22, -29), (51, -33), (59, -22), (53, 23), (35, 38), (20, 17)],
                    BRONZE, INK, 3)
            p.shape([(33, -29), (50, -33), (59, -19), (53, -11), (32, -9)],
                    IRON, SHADOW)
            for j in range(3):
                p.line([(33+7*j, -28), (36+7*j, -13)], BRASS, 2.6)
            p.shape([(20, -22), (39, -17), (60, -3), (57, 22), (42, 31), (23, 20)],
                    BRONZE, INK, 3)
            p.line([(22, -19), (40, -13), (57, -2)], "ffdf91", 2)
            p.line([(29, 15), (41, 23), (57, 15)], SHADOW, 4)
            p.line([(29, 14), (41, 21), (56, 14)], GOLD, 1.8)
            p.shape(ngon(43, 4, 12, 8, 22.5), IRON, UMBER)
            p.jewel(43, 4, 6, 9, SCARLET, GOLD, 1.7)
            for x, y in ((52, -1), (34, 5), (52, 11)):
                p.disk(x, y, 1.9, BRONZE, INK, .8)
    p.shape([(-29, -14), (-21, -41), (0, -53), (21, -41), (29, -14),
             (23, 17), (0, 26), (-23, 17)], BRONZE, INK, 3)
    p.shape([(-21, -18), (-14, -39), (0, -45), (14, -39), (21, -18),
             (0, -9)], IRON, SHADOW, 2)
    p.line([(-16, -33), (0, -39), (16, -33)], RED, 4)
    p.line([(-13, -34), (0, -38), (13, -34)], "ffe07d", 1.4)
    p.jewel(0, -21, 6, 13, GILT, SHADOW)
    for y in (-7, 1, 9):
        p.line([(-20, y-3), (0, y+3), (20, y-3)], INK, 3.8)
        p.line([(-19, y-5), (0, y+1), (19, y-5)], GOLD, 1.5)
    with p.at(y=29):
        p.shape(ngon(0, 0, 28, 10), BRONZE, INK, 3)
        for j in range(10):
            with p.at(angle=j*36):
                p.line([(0, -26), (0, -21)], INK, 1.7)
        p.disk(0, 0, 20, SHADOW, GOLD, 1.5)
        p.disk(0, 0, 16, LIGHT[::-1], "ff6828", 2)
        p.glow(0, 0, 42, "ff7617", 1)
        p.glow(0, 0, 24, "ffce4f", 1)
        p.jewel(0, 0, 7, 15, ("ffffff", BRIGHT, "ffe07d", AMBER), None)
        p.glint(0, 0, 15, 14)


def mirror(p, boss=False):
    # Open-backed reflective arc with separate fluted mirror panels.
    a = 37.5 if boss else 67.5
    outer, inner = 59, 43
    p.shape(arc(0, 1, outer, outer, -a, a)+arc(0, 1, inner-2, inner-2, a, -a),
            IRON, INK, 2)
    p.shape(arc(0, 0, outer, outer, -a, a)+arc(0, 0, inner, inner, a, -a),
            BRONZE, SHADOW, 1.6)
    mirror_glass = ("263c61", "80c5c2", "f5ffec", "d9ebcd", "68a5aa", "394661")
    count = 8 if boss else 12
    for j in range(count):
        b = a/count
        with p.at(angle=-a+b*(2*j+1)):
            p.shape(arc(0, 0, 56, 56, -b, b)+arc(0, 0, 46, 46, b, -b),
                    SCARLET if boss and j%3 == 2 else mirror_glass, SHADOW, .9, 24)
            p.line([(-2, -52), (0, -49), (2, -52)], "665341", .85)
            p.line([(-2, -53), (0, -50), (2, -53)], BRIGHT, .72)
    for tilt in (-a, 0, a):
        with p.at(angle=tilt):
            p.jewel(0, -50, 7, 12, GILT, INK, 1.3)
            p.jewel(0, -50, 4, 7, SCARLET if boss else GLASS, SHADOW, 1)
    p.glint(*polar(-a*.5, 56), 5, 6)


def cantor(p):
    # Gaps in the halo frame the floating, teardrop-shaped choir mask.
    for start in (-168, -74, 20, 114):
        for r, w, col in ((51, 7, INK), (51, 4, BRASS), (52, 1.7, BRIGHT), (44, 2, UMBER)):
            p.line(arc(0, -4, r, r, start, start+53), col, w)
    for s in (-1, 1):
        with p.at(flip=s):
            p.shape([(9, 17), (39, 3), (32, 36), (22, 26), (14, 43)],
                    SCARLET, INK, 2.8)
            p.shape([(22, -22), (42, -10), (58, -23), (48, 3), (33, 17), (19, 25)],
                    GILT, INK, 2.6)
            p.jewel(38, -2, 5, 12, SCARLET, SHADOW)
            p.jewel(28, -40, 6, 10, GILT, INK, 2)
    p.shape([(0, -36), (25, -33, 32, -17, 28, 1), (25, 28, 0, 43),
             (-25, 28, -28, 1), (-32, -17, -25, -33, 0, -36)],
            PORCELAIN, INK, 3.1, 67)
    for s in (-1, 1):
        with p.at(flip=s):
            p.shape([(4, -4), (11, -12, 25, -10), (18, -6), (13, 2, 4, 0)], INK, None)
            p.line([(14, -6), (9, -3)], RED, 2)
            p.line([(16, -1), (11, 17)], UMBER, 1.5)
            p.shape([(1, -15), (16, -24), (27, -35), (22, -18), (2, -7)], GILT, SHADOW)
            p.jewel(14, 10, 3.7, 7, SCARLET, UMBER, .9)
    p.shape(arc(0, 18, 5.8, 11), INK, UMBER, 1.5)
    p.jewel(0, -30, 12, 28, GILT, INK, 2)
    p.jewel(0, -30, 7, 17, SCARLET, SHADOW, 1.7)
    p.jewel(0, 48, 7, 13, SCARLET, GOLD, 1.8)
    p.glow(0, -30, 20, RED, .42)
    p.glint(-2, -36, 6, 8)


def crescent(p):
    p.glow(0, 0, 60, "ff4e28", .7)
    p.shape([(-54, 32), (-60, -61, 60, -61, 54, 32), (32, -8, -32, -8, -54, 32)],
            SCARLET, "ff9630", 3, 95)
    p.line([(-52, 24), (-53, -58, 53, -58, 52, 24)], BRIGHT, 3)
    p.line([(-41, 8), (-14, -19, 14, -19, 41, 8)], RED, 3)
    p.jewel(0, -19, 9, 22, GILT, SHADOW, 2)
    p.glint(0, -21, 11, 20)
    p.glow(0, -19, 31, AMBER, .5)


def horologist(p):
    # Clockwork behind the rose. Inset glass comes in three alternating hues.
    p.disk(0, 0, 54, BRONZE, INK, 1.8)
    p.disk(0, 0, 51, IRON, INK, 1)
    for j in range(12):
        with p.at(angle=j*30):
            p.shape([(-8, -37), (-7, -50), (-3, -58), (3, -58), (7, -50), (8, -37)],
                    GILT, SHADOW, 1.45)
            p.shape([(-5, -45), (-4, -48), (0, -55), (4, -48), (5, -45)],
                    IRON, SHADOW, .8)
            p.line([(0, -54), (0, -48)], GOLD, 1.5)
            p.jewel(0, -40, 5.3, 8, SCARLET, SHADOW)
            p.line([(-4, -54), (0, -58), (4, -54)], BRIGHT, .9)
        with p.at(angle=j*30+15):
            p.jewel(0, -46, 6, 15, GILT, INK, 1.2)
            p.jewel(0, -46, 3.8, 9, GLASS, SHADOW, .9)
            p.glint(0, -50, 3, 4)
    p.disk(0, 0, 38, INK, BRASS, 2)
    for j in range(12):
        with p.at(angle=30*j):
            p.shape([(0, -10), (-10.4, -23, -7, -32, 0, -39),
                     (7, -32, 10.4, -23, 0, -10)], IRON, GOLD, 1)
            pal = (SCARLET, GLASS, LIGHT)[j % 3]
            p.jewel(0, -25, 6, 12.4, pal, SHADOW, .8)
            p.line([(-5.3, -26), (0, -22), (5.3, -26)], SHADOW, 1)
            p.line([(-3, -31), (0, -29), (3, -31)], BRIGHT, .65)
            p.glow(0, -25, 9, pal[1], .45)
        with p.at(angle=30*j+15):
            p.jewel(0, -33, 2.8, 5, GILT, SHADOW, 1)
            p.disk(0, -40, 2, BRONZE, INK, .8)
    p.disk(0, 0, 20, BRONZE, INK, 1.5)
    p.disk(0, 0, 17, IRON, GOLD, .9)
    for j in range(24):
        with p.at(angle=j*15):
            p.line([(0, -16), (0, -12)], BRASS, .9)
    # The dial's hands double as spiked eyelids at the two extremities.
    for s in (-1, 1):
        with p.at(flip=s):
            p.shape([(8, 0), (19, -5), (35, 0), (19, 5)], GILT, INK)
            p.jewel(21, 0, 7, 2.5, SCARLET, SHADOW, .8)
    p.shape([(-20, 0), (-6, -17, 6, -17, 20, 0), (6, 17, -6, 17, -20, 0)],
            ("771632", "f26e26", "ffcf5c", "f27320", "9d1f35"), INK, 1.3, 80)
    p.glow(0, 0, 23, "ff8327", .91)
    p.disk(0, 0, 10.3, LIGHT, "892126", 1.2)
    p.disk(0, 0, 7.8, AMBER, BRIGHT, .9)
    p.shape([(0, -10), (7, 0, 0, 10), (-7, 0, 0, -10)], INK, None)
    p.glint(-3, -4, 3, 5)
    for j in (1, 4, 8, 10):
        p.glint(*polar(j*30, 53), 3.5, 5.5)


def horologist_ring(p):
    for j in range(48):
        with p.at(angle=7.5*j):
            p.shape([(-2.4, -52), (-1.9, -59), (1.9, -59), (2.4, -52)],
                    BRONZE, INK, 1)
            p.line([(-1.6, -58.7), (1.6, -58.7)], GOLD, .6)
    for r, w, col in ((51, 9, INK), (51, 7.7, BRASS), (51, 6.3, SHADOW),
                      (43, 1.6, INK), (43, .85, GOLD)):
        p.line(arc(0, 0, r, r), col, w)
    for j in range(12):
        with p.at(angle=j*30):
            p.shape(arc(0, 0, 53, 53, -14, 14)+arc(0, 0, 49, 49, 14, -14),
                    BRONZE, INK, .9)
            for k in range(-3, 4):
                p.line([polar(k*4, 50), polar(k*4, 52)], SHADOW, .7)
            p.jewel(0, -51, 5, 11, GILT, INK, 1.1)
            p.jewel(0, -51, 3.2, 6.8, SCARLET if j % 3 == 0 else GLASS, SHADOW, .9)
            p.glint(0, -53, 2.4, 3)
            for s in (-1, 1):
                with p.at(flip=s):
                    p.line([(2, -45), (10, -47, 12, -40, 7, -42), (4, -44, 7, -44)], BRASS, .8)
            p.disk(*polar(15, 51), 2.1, GILT, INK, .85)
            p.disk(*polar(15, 51), 1.1, SHADOW, None)


def heart(p, empty=False):
    cut = [(0, -31), (23, -67, 65, -43, 53, -8),
           (47, 11, 20, 31, 0, 53), (-20, 31, -47, 11, -53, -8),
           (-65, -43, -23, -67, 0, -31)]
    p.shape(cut, ("523d36", "927045", "594032") if empty else GILT, INK, 4)
    with p.at(k=.82):
        p.shape(cut, IRON if empty else PORCELAIN, SHADOW if empty else UMBER, 3)
        if not empty:
            p.line([(-41, -15), (-39, -40, -19, -40)], "ffffff", 6)
            p.line([(-36, 8), (0, 35), (36, 8)], "c0a693", 2.5)
    if not empty:
        p.jewel(0, 0, 21, 29, GILT, UMBER, 1.8)
        p.jewel(0, 0, 15, 22, SCARLET, "7a352a", 2)
        p.glint(-5, -9, 5, 8)


def aegis(p):
    cut = [(0, -56), (23, -40, 48, -39), (47, 12, 33, 34, 0, 57),
           (-33, 34, -47, 12, -48, -39), (-23, -40, 0, -56)]
    p.shape(cut, GILT, INK, 4)
    with p.at(k=.83):
        p.shape(cut, GLASS, SHADOW, 3.5)
        for s in (-1, 1):
            with p.at(flip=s):
                p.shape([(0, 7), (40, -31), (36, 3), (0, 50)], GLASS[::-1], "173c4a", 2.5)
                p.line([(0, 6), (40, -32)], GOLD, 3)
                p.line([(15, 1), (27, 20)], SHADOW, 2)
    p.jewel(0, -4, 23, 40, GILT, SHADOW, 2)
    p.jewel(0, -4, 15, 30, GLASS, SHADOW, 2)
    p.glint(0, -7, 11, 22)


def dash(p):
    for s in (-1, 1):
        with p.at(flip=s):
            p.shape([(10, -8), (57, -29), (44, -3), (50, -4), (30, 22), (9, 23)],
                    GILT, INK, 4)
            p.line([(15, 8), (42, -1)], UMBER, 3)
    p.jewel(0, 0, 32, 48, GILT, INK, 4)
    p.jewel(0, 0, 22, 35, LIGHT, "88461e", 3)
    p.glint(0, -3, 12, 25)


def shard(p):
    p.shape([(-26, -14), (25, -58), (11, 30), (-8, 56)], "ffffff", None)
    p.shape([(-26, -14), (-1, 3), (-8, 56)], "c0c0c0", None)
    p.shape([(-8, 56), (25, -58), (11, 30)], "e6e6e6", None)


def spark(p):
    p.shape([(-61, 0), (10, -11), (61, 0), (10, 11)], "ffffff", None)
    p.glow(8, 0, 35, "ffffff", .52)


def ring(p):
    for w, a in ((13, "ffffff14"), (8, "ffffff36"), (4, "ffffffff")):
        p.line(arc(0, 0, 55, 55), a, w)


SPRITES = {
    "player_bellbearer": (128, bellbearer),
    "sanctuary_bell": (128, sanctuary),
    "sun_pendulum": (96, solar),
    "echo_pendulum": (96, lambda p: solar(p, True)),
    "vesper_mine": (64, vesper),
    "pillar_obsidian": (128, pillar),
    "enemy_cinder_mote": (96, cinder),
    "enemy_prism_lancer": (128, lancer),
    "enemy_belfry_golem": (160, golem),
    "enemy_belfry_shield": (160, mirror),
    "enemy_eclipse_cantor": (128, cantor),
    "projectile_crescent": (64, crescent),
    "boss_horologist_core": (256, horologist),
    "boss_horologist_ring": (320, horologist_ring),
    "boss_mirror_shield": (256, lambda p: mirror(p, True)),
    "particle_spark": (64, spark),
    "particle_shard": (64, shard),
    "particle_soft_glow": (128, lambda p: p.glow(0, 0, 64, "ffffff", 1)),
    "particle_ring": (128, ring),
}
HUD = {
    "ui_heart_full": (64, heart),
    "ui_heart_empty": (64, lambda p: heart(p, True)),
    "ui_aegis_icon": (64, aegis),
    "ui_dash_pip": (48, dash),
}


def medallion(p, artisan, tint, divisions):
    """Lead came and tinted radial panes behind each individually cut emblem."""
    p.disk(0, 0, 60, BRONZE, INK, 2.4, 54)
    p.disk(0, 0, 55, IRON, SHADOW, 2)
    p.disk(0, 0, 52, INK, GOLD, 1.8)
    for j in range(divisions):
        theta = 180/divisions
        with p.at(angle=2*theta*j):
            l, r = polar(-theta, 50), polar(theta, 50)
            tip = (0, -42)
            p.shape([(0, 0), l, tip], ("172037", tint, INK), INK, 1.2, -85)
            p.shape([(0, 0), r, tip], (INK, "25324d", tint), INK, 1.2, -96)
            p.shape(arc(0, 0, 50, 50, -theta, theta)+[tip], (tint, INK, tint), INK, 1.1)
            p.line([l, tip, r], UMBER, .9)
    p.disk(0, 0, 36, None, UMBER, 1.1)
    for j in range(4):
        with p.at(angle=90*j):
            for s in (-1, 1):
                with p.at(flip=s):
                    p.line(arc(0, 0, 57, 57, 10, 30), GOLD, 1.3)
                    p.line(arc(0, 0, 57, 57, 31, 36), BRIGHT, 1.3)
            p.jewel(0, -55, 6, 6.5, GILT, SHADOW)
            p.jewel(0, -55, 3.5, 4, GLASS, SHADOW, .9)
            p.disk(*polar(45, 57), 2.6, GILT, INK, .9)
    artisan(p)
    p.glint(-37, -42, 6, 6)


def prism(p):
    p.shape([(0, -37), (32, 22), (-32, 22)], GILT, INK, 2.8)
    p.shape([(0, -27), (-24, 17), (0, 4)], GLASS)
    p.shape([(0, -27), (24, 17), (0, 4)], PORCELAIN)
    p.shape([(-24, 17), (0, 4), (24, 17)], GLASS[::-1])
    for angle, color in ((-24, MINT), (3, AMBER), (25, RED)):
        with p.at(angle=angle):
            p.line([(0, 1), (41, -3)], INK, 6)
            p.line([(0, 1), (41, -3)], color, 3)
            p.glint(38, -3, 4, 8)
    p.line([(-42, 2), (0, 1)], AMBER, 6)
    p.line([(-43, 2), (0, 1)], BRIGHT, 2)
    p.glow(0, 0, 28, MINT, .65)
    p.glint(0, 0, 12, 16)


def quicksilver(p):
    # Interleaved polished chain with a trace of white-hot metal.
    with p.at(angle=43):
        loop = arc(0, -8, 12, 12, -90, 90)+arc(0, 8, 12, 12, 90, 270)
        for height in (-18, 18):
            with p.at(y=height):
                p.shape(loop, None, INK, 12)
                p.shape(loop, None, "6394a8", 8)
                p.shape(loop, None, PAPER, 4)
                p.line(arc(0, -8, 14, 14, -86, 50), BRIGHT, 2)
                p.line([(-10, -7), (-10, 8)], MINT, 2)
        p.line([(0, -17), (0, 17)], SHADOW, 12)
        p.line([(0, -17), (0, 17)], BRASS, 8)
        p.line([(-1, -17), (-1, 17)], BRIGHT, 3)
    p.line([(-30, -19), (-8, -16), (-16, -6), (16, 6), (8, 16), (30, 19)], "2ebfa8", 5)
    p.line([(-30, -19), (-8, -16), (-16, -6), (16, 6), (8, 16), (30, 19)], BRIGHT, 2)
    p.glint(-24, -17, 5, 9)
    p.glint(20, -29, 7, 9)


def resonant(p):
    with p.at(angle=18):
        p.disk(0, -29, 8, GILT, INK, 2.5)
        p.disk(0, -29, 4, INK, None)
        p.disk(0, 24, 11, GILT, INK, 2.5)
        p.shape([(-29, 16), (-13, 1, -28, -24, 0, -24), (28, -24, 13, 1, 29, 16),
                 (29, 23), (0, 27, -29, 23)], GILT, INK, 2.5, 0)
        p.line([(-24, 12), (0, 17, 24, 12)], SHADOW, 3)
        p.jewel(0, -4, 8, 13, SCARLET, SHADOW)
        p.glint(-4, -8, 5, 6)
        for side in (-1, 1):
            with p.at(flip=side):
                for r in (31, 41):
                    p.line(arc(0, 0, r, r, 56, 95), INK, 7)
                    p.line(arc(0, 0, r, r, 56, 95), AMBER, 4)
                    p.line(arc(0, 0, r, r, 56, 95), BRIGHT, 1.8)


def gravity(p):
    for j in range(3):
        with p.at(angle=j*120):
            p.shape([(-13, 6), (-31, -12, -12, -38, 21, -23),
                     (18, -35), (41, -8), (8, -12), (16, -17),
                     (-3, -23, -13, -10, -8, -1)], GLASS, INK, 2)
            p.line([(-16, -4), (-15, -28, 10, -23)], MINT, 2)
    p.disk(0, 0, 14, GILT, SHADOW, 2)
    p.disk(0, 0, 10, INK, "e87a25", 2)
    p.glow(0, 0, 21, "ff8131", .56)
    p.glint(0, 0, 8, 12)


def chrono(p):
    with p.at(angle=21):
        for j in range(12):
            p.line([polar(j*30, 30), polar(j*30, 37)], GOLD, 2)
        p.jewel(0, -2, 21, 42, GILT, SHADOW, 2)
        p.jewel(0, -2, 16, 34, GLASS, INK, 2)
        p.shape([(-16, -2), (-7, -5), (0, -35)], PAPER, INK, 1)
        p.shape([(16, -2), (7, -2), (0, 32)], "207e88", INK, 1)
        p.jewel(0, -2, 8, 20, GLASS, INK)
        p.jewel(-25, -8, 4, 12, GLASS)
        p.jewel(24, 10, 5, 9, GLASS)
    p.line([(0, -22), (0, 0), (25, 6)], INK, 6)
    p.line([(0, -22), (0, 0), (25, 6)], GOLD, 3.5)
    p.disk(0, 0, 4, GILT, SHADOW, 1)
    p.glint(9, -25, 8, 10)


def twin(p):
    for s in (-1, 1):
        with p.at(flip=s):
            p.line([(0, -28), (22, 10)], SHADOW, 7)
            p.line([(0, -28), (22, 10)], GOLD, 3)
            p.disk(21, 12, 18, GILT, INK, 2.2)
            p.disk(21, 12, 13.5, LIGHT if s == 1 else GLASS, INK, 2)
            p.glint(21, 12, 11, 14)
            p.line(arc(0, -28, 62, 62, 157, 202), GOLD, 1.7)
    p.disk(0, -28, 10, BRONZE, INK, 2.5)
    p.jewel(0, -28, 4.5, 6.5, SCARLET)


def mines(p):
    p.shape(ngon(0, -2, 29, 3), None, GOLD, 1.5)
    for j in range(3):
        x, y = polar(j*120, 23)
        with p.at(x, y, k=.37):
            vesper(p)
    p.glint(0, 1, 9, 10, AMBER)


def mainspring(p):
    for j in range(12):
        with p.at(angle=j*30):
            p.shape([(-5, -31), (-4, -40), (4, -40), (5, -31)], GILT, INK, 2)
    p.disk(0, 0, 34, GILT, INK, 2)
    p.disk(0, 0, 29, SHADOW, INK, 2)
    spiral = [polar(t*920, 3+23*t) for t in np.linspace(0, 1, 180)]
    p.line(spiral, "c93847", 6)
    p.line(spiral, AMBER, 3)
    p.line(spiral, BRIGHT, 1.5)
    p.shape([(30, -31), (6, -3), (21, -5), (-12, 35), (-3, 8), (-18, 11)],
            GILT, INK, 2.5)
    p.line([(23, -23), (-6, 4), (11, 0), (-7, 24)], BRIGHT, 2.5)
    p.glint(24, -25, 7, 10)


def miniature_shield(p):
    with p.at(k=.76):
        aegis(p)
    p.glint(-18, -23, 6, 10)


RELICS = {
    "prism_splitter": (prism, "17616b", 12),
    "quicksilver_tether": (quicksilver, "476782", 16),
    "resonant_chime": (resonant, "852c40", 12),
    "gravity_recall": (gravity, "533862", 15),
    "chrono_shard": (chrono, "256b80", 12),
    "twin_pendulum": (twin, "5d3352", 14),
    "vesper_mines": (mines, "8e4324", 15),
    "stained_aegis": (miniature_shield, "175a64", 16),
    "overclocked_spring": (mainspring, "8e2438", 12),
}


def generate(sprite_dir, ui_dir):
    """Render the complete sprite and icon inventory."""
    for target, manifest in ((sprite_dir, SPRITES), (ui_dir, HUD)):
        target.mkdir(parents=True, exist_ok=True)
        for name, (size, draw) in manifest.items():
            plate = Plate(size)
            draw(plate)
            plate.save(target, name)
    for name, recipe in RELICS.items():
        plate = Plate(128)
        medallion(plate, *recipe)
        plate.save(ui_dir, "relic_"+name)
