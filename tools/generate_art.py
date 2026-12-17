"""Solstice Pendulum art pipeline. Run from any directory with Python 3.11.

The cut brass and engraved stone are built as separate reliefs. All polar
measurements in this file are native texture pixels and clockwise degrees
from XII. No external image, typeface or 3D renderer is required.
"""
import argparse
from math import ceil, cos, radians, sin
from pathlib import Path
from random import Random

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

SS = 3
ASSETS = Path(__file__).resolve().parents[1] / "assets"


def polar(r, a):
    return r * sin(radians(a)), -r * cos(radians(a))


def local(r, a, x=0, y=0):
    """Point in an ornament whose y axis faces the outer bezel."""
    c, s = cos(radians(a)), sin(radians(a))
    return (r + y) * s + x * c, x * s - (r + y) * c


def arc(r, start, end):
    n = max(2, ceil(abs(end - start) * 2))
    return [polar(r, start + (end - start) * j / n) for j in range(n+1)]


def sector(inner, outer, a, b):
    return arc(inner, a, b) + arc(outer, b, a)


def curve(p, q, r, s):
    """Sample a cubic contour smoothly, including its endpoints."""
    return [
        tuple(v**3*i + 3*t*v*v*j + 3*t*t*v*k + t**3*l
              for i, j, k, l in zip(p, q, r, s))
        for u in range(41) for t, v in [(u/40, 1-u/40)]
    ]


def stone_noise(rng, n, pitch):
    size = round(n / (pitch * SS))
    tiles = rng.standard_normal((size, size), dtype=np.float32)
    return np.asarray(Image.fromarray(tiles).resize((n, n), Image.Resampling.BICUBIC))


def patina(size, seed):
    """Correlated hammered grain at several scales, down to subpixel scratches."""
    rng = np.random.default_rng(seed)
    n = size * SS
    grain = stone_noise(rng, n, 39) * 0.43
    for pitch, weight in ((13, .28), (5, .20), (1.7, .23), (.62, .42)):
        grain += weight * stone_noise(rng, n, pitch)
    return grain


def xy(size):
    values = (np.arange(size * SS, dtype=np.float32) + .5) / SS - size / 2
    return values, values[:, None]


def colorize(*channels):
    return Image.merge("RGB", [Image.fromarray(v.clip(0, 255).astype("uint8"))
                               for v in channels])


def slate(size, texture):
    """Granite slabs with cloudy blue inclusions and faint copper reflections."""
    x, y = xy(size)
    r = np.hypot(x, y)
    a = np.arctan2(x, -y)
    # Raised, subtly alternating radial blocks, cut halfway between hours.
    sector_id = np.floor(6*a/np.pi + .5)
    light = -np.sin(a - .78) * 2 + np.cos(sector_id * np.pi) * 1.55
    light *= np.clip((r - 52) / 160, 0, 1)
    cloud = stone_noise(np.random.default_rng(23), size*SS, 83)
    light += 2.3 * cloud
    light += 6.2 * texture + 3.2 * np.cos((r - 205) / 105)
    light += 1.15 * np.cos(a * 48) * (r > 100)
    light -= 8 * (r > 355) + 15 * np.exp(-((r-462) / 24)**2)
    light -= 8 * np.exp(-((r-355) / 13)**2)
    light -= 6 * np.exp(-((r-74) / 8)**2)
    sky = np.clip(cloud, -1., 1.) * 2.5
    return colorize(24 + .85*light - sky, 33 + light + sky, 54 + 1.26*light)


def bronze(size, texture, brightness):
    """Anisotropic reflections on the circular brushed alloy."""
    x, y = xy(size)
    r, a = np.hypot(x, y), np.arctan2(x, -y)
    # The cool key light and warmer secondary reflection sweep across the dial.
    light = .78 + .18 * np.cos(a + .96) + .17 * np.cos(2 * a + 1.74)
    light += .20 * np.maximum(0, np.cos(4*a + r*.004))**12
    light += .13 * np.cos(7*a - r*.002) + .08 * np.cos(14*a + .4)
    light += .17 * texture + .055 * np.sin(4*r + .3*np.sin(8*a))
    light *= brightness
    oxide = np.clip(-texture-1.0, 0, 1)
    return colorize(65 + light * 141 - 38*oxide,
                    36 + light * 127 + 15*oxide,
                    18 + light * 70 + 25*oxide)


def shift(image, dx, dy):
    return ImageChops.offset(image, round(dx * SS), round(dy * SS))


class Plate:
    """Draw on the surface directly or cut a grayscale mask for the next relief."""

    def __init__(self, size, brightness=1.0):
        self.size = size
        self.n = size*SS
        self.c = self.n//2
        self.image = Image.new("RGBA", (self.n, self.n))
        self.texture = patina(size, 1618 + size)
        self.brass = bronze(size, self.texture, brightness)
        self.draw = ImageDraw.Draw(self.image)

    def begin(self):
        self.mask = Image.new("L", self.image.size)
        self.draw = ImageDraw.Draw(self.mask)

    def shade(self, ink, amount):
        self.image.paste(ink, (0, 0, self.n, self.n), amount)

    def relief(self, edge=1.5, drop=2, shade=1., glint=1., base=None):
        """Bevel a mask. A thick underside also reads in silhouette over the void."""
        cut = self.mask
        if drop:
            underside = shift(cut, .36*drop, drop)
            shadow = underside.filter(ImageFilter.GaussianBlur(drop*SS*.7))
            self.shade((3, 6, 13, 215), shadow)
            self.shade("#120F19", underside)
        top = self.brass if base is None else base
        if shade != 1:
            top = top.point(lambda v: v * shade)
        self.shade(top, cut)
        if edge:
            bevel = cut.filter(ImageFilter.GaussianBlur(edge * SS * .45))
            bright = ImageChops.subtract(cut, shift(bevel, .65*edge, .84*edge))
            dark = ImageChops.subtract(cut, shift(bevel, -.55*edge, -.93*edge))
            self.shade("#281713", dark.point(lambda v: .8 * v))
            self.shade("#FFE6A2", bright.point(lambda v: glint * v))
        self.mask = None
        self.draw = ImageDraw.Draw(self.image)

    def wash(self, color, opacity):
        """Overlay engraved ornament with limited contrast, preserving the grain."""
        self.shade(color, self.mask.point(lambda v: opacity * v))
        self.mask = None
        self.draw = ImageDraw.Draw(self.image)

    def coords(self, points):
        return [(round(x*SS)+self.c, round(y*SS)+self.c) for x, y in points]

    def line(self, points, color=255, width=1):
        self.draw.line(self.coords(points), fill=color, width=max(1, round(width*SS)),
                       joint="curve")

    def poly(self, points, color=255):
        self.draw.polygon(self.coords(points), fill=color)

    def disc(self, center, r, color=255, width=0):
        x, y = center
        box = self.coords([(x-r, y-r), (x+r, y+r)])
        if width:
            self.draw.ellipse(box, outline=color, width=max(1, round(width*SS)))
        else:
            self.draw.ellipse(box, fill=color)

    def ring(self, r, width=1, color=255):
        self.disc((0, 0), r+width/2, color, width)

    def star(self, center, rx, ry, color, a=0, waist=.2):
        x0, y0 = center
        points = []
        for i in range(8):
            r = (ry if i % 4 == 0 else rx) * (waist if i % 2 else 1)
            x, y = polar(r, a + i * 45)
            points.append((x+x0, y+y0))
        self.poly(points, color)

    def save(self, output):
        image = self.image.resize((self.size, self.size), Image.Resampling.LANCZOS)
        # Fade out only the soft shadow's last pixels. A nonzero alpha at
        # the texture edge would smear into the sky under linear sampling.
        alpha = image.getchannel("A")
        for i, k in enumerate((0, 104, 211)):
            edge = Image.new("L", image.size, 255)
            ImageDraw.Draw(edge).rectangle((i, i, self.size-1-i, self.size-1-i), outline=k)
            alpha = ImageChops.multiply(alpha, edge)
        image.putalpha(alpha)
        image.save(output)
        print(f"  {output.name:<30} {self.size} x {self.size}")


def jewel(p, r, a, w, h, teal=True):
    """Lozenge cabochon, with four glass facets in a chased socket."""
    center = polar(r, a)
    colors = (("#7BF2E3", "#31AB99", "#175663", "#258878")
              if teal else ("#FFE6A0", "#C99A49", "#754322", "#995D23"))
    corners = [local(r, a, x*w, y*h) for x, y in ((0, 1), (1, 0), (0, -1), (-1, 0))]
    p.line(corners+[corners[0]], "#130F17", 4.3)
    p.line(corners+[corners[0]], "#D4A564", 2.7)
    for i, corner in enumerate(corners):
        p.poly([center, corner, corners[i-1]], colors[i])
    p.disc(center, min(w, h)*.19, "#FFF2BC")


def stud(p, r, a, radius, bright=True):
    x, y = polar(r, a)
    p.disc((x, y), radius + .8, "#35201A")
    p.disc((x, y), radius, "#885F2D" if bright else "#533419")
    p.disc((x-radius*.19, y-radius*.25), radius*.72,
           "#C99A49" if bright else "#A6743B")
    p.disc((x-radius*.34, y-radius*.42), radius*.32, "#FFE3A0" if bright else "#D8A456")


def draw_sky(p):
    """Faint charted star clusters in the stone, with small inked joins."""
    rng = Random(109)
    p.begin()
    for a in range(0, 360, 30):
        points = [polar(rng.uniform(163, 291), a + j*4.1 + rng.uniform(-1, 1))
                  for j in range(-2, 3)]
        p.line(points, 111, .95)
        for pos in points:
            p.disc(pos, rng.uniform(1.3, 2.2), rng.randint(155, 215))
    for _ in range(440):
        pos = polar(340*rng.random()**.5, rng.uniform(0, 360))
        p.disc(pos, rng.uniform(.33, 1.3), rng.randint(83, 215))
    for _ in range(33):
        pos = polar(rng.uniform(115, 287), rng.uniform(0, 360))
        size = rng.uniform(1.8, 4.5)
        p.star(pos, size, size*1.26, 232, waist=.27)
    p.wash("#DED1A5", .37)


def wheel(p):
    """Twelve roughly hewn slate sectors, with a subdued rose window inlay."""
    p.begin()
    p.disc((0, 0), 480)
    p.relief(0, 0, base=slate(p.size, p.texture))
    p.begin()
    for a in range(15, 360, 30):
        p.line([polar(66, a), polar(448, a)], 245, 3)
    for r in (72, 168, 263, 326, 352, 359):
        p.ring(r, 3)
    p.wash("#050B18", .72)
    p.begin()
    for a in range(15, 360, 30):
        p.line([local(67, a, 1.5), local(444, a, 1.5)], 165, 1.15)
    for r in (74, 170, 265, 328, 354):
        p.ring(r, 1.3, 138)
    p.wash("#ACBBD9", .25)
    # Two interleaved rose windows. Individual panes are cut and leaded.
    for index, (start, end, width) in enumerate(((80, 306, 64), (192, 343, 51))):
        tips = []
        for a in range(index*15, 360, 30):
            halves = []
            for side in (-1, 1):
                wing = curve(polar(start, a), local(start+20, a, side*width),
                             local(end-64, a, side*width), polar(end, a))
                halves.append(wing)
            tips.append(halves)
        p.begin()
        for left, right in tips:
            p.poly(left + right[::-1], 190)
            p.poly(left, 118)
        p.wash("#25566B" if index == 0 else "#2C557D", .29)
        p.begin()
        for left, right in tips:
            p.line(left + right[::-1], 185, 3.5)
        p.wash("#080E1A", .78)
        p.begin()
        for left, right in tips:
            p.line(left + right[::-1], 255, 1.15)
        p.wash("#AA8B53", .45)
    p.begin()
    for a in range(0, 360, 30):
        for sign in (-1, 1):
            p.line(curve(polar(308, a), polar(355, a + sign*3),
                         polar(300, a + sign*10), polar(344, a + sign*15)), 218, 1.3)
            p.line(curve(polar(308, a), local(296, a, sign*12),
                         local(278, a, sign*21), polar(245, a)), 185, 1.55)
        p.star(polar(313, a), 8, 26, 205, a, .31)
        p.disc(polar(313, a), 4, 15)
    for r, w in ((102, 1), (159, 1), (235, 1.4), (242, .8), (324, 1.3), (346, 1.6)):
        p.ring(r, w, 183)
    for a in range(0, 360, 2):
        p.line([polar(236, a), polar(246 if a%10==0 else 241, a)], 140, 1.35)
        p.line([polar(337 if a%10==0 else 342, a), polar(346, a)], 166, 1.45)
    p.wash("#BC955F", .47)
    # Broad cut-blue leaves with gold-tipped vanes bridge the outer lobes.
    p.begin()
    for a in range(15, 360, 30):
        for sign in (-1, 1):
            p.poly([polar(338, a), local(293, a, 28*sign), polar(263, a)],
                   225 if sign == 1 else 128)
            p.poly([polar(328, a), local(292, a, 13*sign), polar(268, a)], 52)
    p.wash("#248585", .26)
    p.begin()
    for a in range(15, 360, 30):
        p.star(polar(299, a), 13, 39, 203, a, .42)
        p.star(polar(299, a), 8, 25, 0, a, .55)
        p.disc(polar(299, a), 3.3)
        for sign in (-1, 1):
            p.line([polar(338, a), local(293, a, 28*sign), polar(263, a)], 174, 1)
    p.wash("#AF8951", .46)
    draw_sky(p)


def compass(p):
    """Chased sunburst and eclipsed moon in the central astrolabe."""
    p.begin()
    for a in range(0, 360, 15):
        length = 270 if a % 90 == 0 else 207 if a % 30 == 0 else 142
        w = 25 if a % 30 == 0 else 13
        tip = polar(length, a)
        p.poly([polar(55, a), local(103, a, -w), tip, local(103, a, w)], 185)
        p.poly([polar(55, a), local(103, a, -w), tip], 38)
        p.line([local(95, a, -w), tip, local(95, a, w)], 243, 1.3)
        if a%30 == 0:
            p.poly([polar(121, a), local(141, a, 6), polar(180, a), local(141, a, -6)], 0)
    p.wash("#AB8542", .33)
    p.begin()
    for a in range(0, 360, 30):
        p.line([local(73, a, -9), polar(101, a), local(73, a, 9)], 255, 1.8)
        p.line([local(85, a, -15), polar(148, a), local(85, a, 15)], 163, 1.2)
        # Tapered scrolls between the long rays, like a hand-cut solar seal.
        for sign in (-1, 1):
            p.line(curve(local(118, a, 21*sign), local(165, a, 18*sign),
                         local(153, a, 54*sign), local(200, a, 39*sign)), 124, 1.3)
            p.disc(local(200, a, 39*sign), 2.4, 157)
        if a % 90 == 0:
            p.star(polar(245, a), 9, 27, 205, a, .28)
    for i in range(72):
        a = i * 5
        p.line([polar(64, a), polar(85 if i % 3 == 0 else 74, a)], 188, 1.6)
    for r, w in ((55, 2.8), (61, 1.1), (76, 1.5), (109, 1.5)):
        p.ring(r, w)
    p.wash("#CC9D50", .37)
    p.begin()
    p.disc((0, 0), 52)
    p.wash("#111726", .82)
    p.begin()
    p.disc((0, 0), 48)
    for a in range(147, 305, 4):
        p.line([polar(31, a), polar(44, a)], 171, 1)
    p.disc((11, -11), 45, 0)
    p.disc((11, -11), 40, 150, 1.2)
    p.star((8, -8), 19, 26, 255, waist=.3)
    p.star((8, -8), 14, 17, 160, 45, .25)
    p.wash("#CE9D52", .44)


# Bespoke high-contrast, flared Roman engraving. Drawing the actual outlines
# keeps the chapter ring identical on machines with different installed fonts.
ROMAN = {
    "I": (15, [(0, 0), (15, 0), (15, 1.4), (11, 2.7), (10.5, 6), (10.5, 28),
               (11, 31.5), (15, 32.7), (15, 34), (0, 34), (0, 32.7), (4, 31.5),
               (4.5, 28), (4.5, 6), (4, 2.7), (0, 1.4)]),
    "V": (33, [(0, 0), (15, 0), (15, 1.5), (11, 3), (19.5, 26), (27, 3),
               (23, 1.5), (23, 0), (33, 0), (33, 1.5), (30, 3), (18, 35),
               (15.8, 35), (3.3, 3), (0, 1.5)]),
    "X": (32, [(0, 0), (15, 0), (15, 1.5), (11.8, 3), (18, 13), (24.5, 3),
               (21, 1.5), (21, 0), (31.8, 0), (31.8, 1.5), (28.3, 2.8),
               (19.5, 15.3), (28.8, 31), (32.5, 32.8), (32.5, 34), (17.8, 34),
               (17.8, 32.5), (21.2, 31), (14.5, 19.8), (7, 31), (10.6, 32.5),
               (10.6, 34), (0, 34), (0, 32.5), (3.6, 31), (13, 17.2), (3.8, 3),
               (0, 1.4)]),
}


def numeral(p, x, y, title, scale):
    tracking = 1.5
    dx = -(sum(ROMAN[ch][0] for ch in title) + (len(title)-1)*tracking)/2
    fit = {"III": .88, "IX": .84, "IV": .94, "VII": .91, "VIII": .69}.get(title, 1.)
    for ch in title:
        advance, path = ROMAN[ch]
        p.poly([(x+(dx+u)*scale*fit, y+(v-17)*scale) for u, v in path])
        dx += advance+tracking


def chapter_ring(p):
    p.begin()
    # Vaults frame each numeral, leaving the face clear to read at game zoom.
    p.ring(431, 2)
    p.ring(362, 1)
    for a in range(0, 360, 30):
        for sign in (-1, 1):
            p.line(curve(polar(356, a), local(368, a, sign*33),
                         polar(351, a+sign*12), polar(413, a+sign*15)), 211, 2.4)
            p.line(curve(polar(362, a), local(376, a, sign*33),
                         polar(362, a+sign*11), polar(420, a+sign*15)), 135, 1)
    p.wash("#987246", .66)
    p.begin()
    for i in range(120):
        a = i * 3
        if i % 10 == 0:
            p.poly([polar(435, a), local(443, a, 5), local(455, a, 3.5),
                    local(455, a, -3.5), local(443, a, -5)])
        elif i % 5 == 0:
            p.line([polar(433, a), polar(454, a)], 255, 3.2)
        elif i % 2 == 0:
            p.line([polar(437, a), polar(453, a)], 255, 2.7)
        else:
            p.line([polar(446, a), polar(453, a)], 255, 1.25)
    p.ring(356, 2.6)
    p.ring(350, 1.2)
    p.ring(455, 1.3)
    for a in range(15, 360, 30):
        p.star(polar(401, a), 9, 23, 255, a, .32)
        p.disc(polar(401, a), 6, 0)
        p.disc(polar(373, a), 2.1)
        p.disc(polar(429, a), 2.1)
        p.star(polar(353, a-15), 10, 9, 255, a-15, .58)
    p.relief(1.1, 1.25, .91, .74)
    p.begin()
    labels = "XII I II III IV V VI VII VIII IX X XI".split()
    for index, title in enumerate(labels):
        x, y = polar(399, 30*index)
        numeral(p, x, y, title, 1.18 if index % 3 == 0 else .93)
    # Lighter brass alloy and deep countershadows distinguish the engraving.
    gilded = Image.blend(p.brass, Image.new("RGB", p.image.size, "#F4CE7A"), .55)
    p.relief(1.3, 2.6, base=gilded)
    for a in range(0, 360, 30):
        jewel(p, 353, a, 6.1, 9, a%90 == 0)
        jewel(p, 401, a+15, 3, 6)
        stud(p, 448, a, 2.9)


def bezel(p):
    """Stepped brass moulding, chased grooves, articulated plates and rivets."""
    p.begin()
    p.ring(473, 32)
    p.relief(3, 6, .67, .85)
    p.begin()
    p.ring(460, 4.5)
    p.ring(487, 4)
    p.ring(482.3, 1.35)
    for i in range(48):
        a = i * 7.5
        p.poly(sector(465, 480, a+.09, a+7.41))
    p.relief(2, 1.7, 1.03, .92)
    for i in range(48):
        a = i*7.5 + 3.75
        p.line(arc(472, a-2.8, a+2.8), "#573A24", 6.8)
        p.line(arc(472, a-2.8, a+2.8), "#231F20", 4.7)
        p.line(arc(472, a-2.45, a+2.45), "#654629", 1.45)
        for sign in (-1, 1):
            stud(p, 472, a+sign*3, 2.5)
        if i%4 in (1, 2):
            for j in range(-3, 4):
                b = a + j*.52
                p.line([polar(470, b), polar(474, b+.2)], "#A37A3F", .95)
        else:
            p.star(polar(472, a), 10, 3, "#D1A15B", a, .55)
    for a in range(0, 360, 30):
        jewel(p, 472, a, 10, 8.1, a%90 == 0)


def dial(out):
    p = Plate(1024)
    wheel(p)
    compass(p)
    chapter_ring(p)
    bezel(p)
    p.save(out / "arena_floor_dial.png")


def gear_blank(p, hub, foot, tooth, count, reverse):
    """Trapezoid teeth with a circular root and chamfered leading corners."""
    step = 360 / count
    p.begin()
    p.ring(hub+6, 12)
    p.ring(foot-9, 18)
    for i in range(count):
        a = step*i
        p.poly([polar(rr, a+step*offset) for rr, offset in (
            (foot-3, -.37), (foot+3, -.27), (tooth-2, -.21), (tooth, -.16),
            (tooth, .16), (tooth-2, .21), (foot+3, .27), (foot-3, .37))])
    # Pierced web, with double S-curve ornamental struts. The inner dial has an
    # offset sweep so it reveals different voids as the wheels counter-rotate.
    for i in range(24):
        a = i * 15
        p.poly([local(hub+4, a, -11), local(hub+16, a, -7),
                local(foot-22, a, -7), local(foot-11, a, -16),
                local(foot-11, a, 16), local(foot-22, a, 7),
                local(hub+16, a, 7), local(hub+4, a, 11)])
        for sign in (-1, 1):
            inner = polar(hub+7, a)
            outer = polar(foot-10, a)
            middle = polar((hub+foot)/2, a+sign*7.5)
            p.line(curve(outer, polar(foot-32, a+sign*2), polar(hub+16, a+sign*5),
                         polar(hub+9, a+sign*7.5)), 255, 3.5 if reverse else 5)
            p.line(curve(inner, polar(hub+22, a+sign*2), polar(foot-20, a+sign*5),
                         polar(foot-8, a+sign*7.5)), 255, 3)
            if not reverse:
                p.line(curve(middle, polar(hub+50, a+sign*4.4),
                             polar(hub+40, a+sign*3.6), polar(hub+4, a)), 255, 3.9)
        p.disc(polar((hub+foot)/2, a+7.5), 9.8 if not reverse else 6.5)
        if reverse:
            p.line([polar(hub+9, a+7.5), polar(foot-9, a+7.5)], 255, 4)
    p.relief(3.1, 5 if not reverse else 4, .89, .65)
    p.begin()
    p.ring(foot-17, 3)
    p.ring(hub+2, 3)
    p.ring(hub+11, 2.5)
    p.ring(foot-.5, 2)
    for i in range(count):
        a = i * step
        p.poly(sector(foot-13, foot-4, a-step*.45, a+step*.45))
    p.relief(1.5, 1.6, .88, .69)
    for i in range(count):
        a = i * step
        stud(p, foot-8.5, a, 2.9, False)
        if not reverse:
            p.poly([polar(foot+2, a), local(tooth-5, a, 6), local(tooth-5, a, -6)], "#50301C")
            p.line([local(tooth-4, a, -5), local(tooth-4, a, 5)], "#BA8A4D", 1)
            p.disc(polar(tooth-7, a), 1.6, "#BC8F50")
    for a in range(0, 360, 15):
        stud(p, hub+6, a, 3.2, False)
        if reverse:
            stud(p, (hub+foot)/2, a+7.5, 3.5, False)
            p.line([polar(hub+16, a), polar(foot-21, a)], "#53311D", 3.2)
        else:
            mid = (hub+foot)/2
            stud(p, mid, a+7.5, 4.7, False)
            p.line([polar(hub+16, a), polar(foot-22, a)], "#342020", 7)
            p.line([polar(hub+18, a), polar(foot-24, a)], "#906036", 1.1)
            jewel(p, mid, a, 5, 16, a%45 == 0)


def gears(out):
    outer = Plate(1024, .7)
    gear_blank(outer, 341, 480, 502, 72, False)
    outer.save(out / "gear_ring_outer.png")
    inner = Plate(768, .84)
    gear_blank(inner, 291, 361, 376, 48, True)
    inner.save(out / "gear_ring_inner.png")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--environment-only", action="store_true",
                        help="Render only the three clockface layers")
    args = parser.parse_args()
    sprites, ui = ASSETS / "sprites", ASSETS / "ui"
    sprites.mkdir(parents=True, exist_ok=True)
    dial(sprites)
    gears(sprites)
    if not args.environment_only:
        import firmament
        import illustrations
        ui.mkdir(parents=True, exist_ok=True)
        firmament.generate(sprites)
        illustrations.generate(sprites, ui)


if __name__ == "__main__":
    main()

