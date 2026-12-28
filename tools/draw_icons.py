"""Draws the HUD Manager icon sheet (scripts/hud_manager/icons.png).

A single sheet takes a single texture slot. One sheet pixel is half a pixel on a 1920x1080 screen. Everything here is
drawn from code: no image, font or other file is read. The white shapes are tinted by the mod; weather icons, moods and
portraits come out in full color, already with their dark outline.
The text cells (y 592 to 688 and y 740 to 1024) belong to letters.py; without that file they stay transparent.
Usage: python tools/draw_icons.py
"""
import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

try:
    import letters
except ModuleNotFoundError as missing:
    if missing.name != "letters":
        raise
    letters = None

ROOT = Path(__file__).resolve().parent.parent
OUTPUT = ROOT / "scripts" / "hud_manager" / "icons.png"
SHEET = (1024, 1024)
SS = 16  # supersampling

# Where everything sits on the sheet (the mod uses the same numbers).
BODY = 52  # him at y 0, her at y 52; x = 52 * (muscle * 4 + fat)
PARTS_Y = 104  # ring background, dark disc, light disc, rev gauge, fuel pump and battery
BACK_X, DISC_X, CORE_X, REVS_X, FUEL_X, BATTERY_X = 0, 72, 124, 176, 224, 272
SMALL = 48  # rev gauge, fuel pump, battery and weather
WEATHER_Y = 176
RING, RING_Y, RING_COLUMNS, RING_STEPS = 72, 224, 14, 60  # step n covers n/60 of the turn
DUO, DUO_Y = 52, 688


def smooth(points, steps=14):
    """Catmull-Rom curve through every point."""
    p = [points[0]] + list(points) + [points[-1]]
    out = []
    for i in range(1, len(p) - 2):
        p0, p1, p2, p3 = p[i - 1], p[i], p[i + 1], p[i + 2]
        for k in range(steps):
            t = k / steps
            out.append(tuple(
                0.5 * (2 * p1[j] + (p2[j] - p0[j]) * t + (2 * p0[j] - 5 * p1[j] + 4 * p2[j] - p3[j]) * t * t
                       + (3 * p1[j] - p0[j] - 3 * p2[j] + p3[j]) * t ** 3) for j in (0, 1)))
    out.append(points[-1])
    return out


class Shape:
    """Single-color drawing on a square cell; coordinates are sheet pixels. Every method returns the shape itself."""

    def __init__(self, side):
        self.side = side
        self.im = Image.new("L", (side * SS, side * SS), 0)
        self.d = ImageDraw.Draw(self.im)

    def circle(self, x, y, r, v=255):
        self.d.ellipse([(x - r) * SS, (y - r) * SS, (x + r) * SS, (y + r) * SS], fill=v)
        return self

    def ellipse(self, x, y, rx, ry, v=255):
        self.d.ellipse([(x - rx) * SS, (y - ry) * SS, (x + rx) * SS, (y + ry) * SS], fill=v)
        return self

    def polygon(self, pts, v=255):
        self.d.polygon([(x * SS, y * SS) for x, y in pts], fill=v)
        return self

    def box(self, x0, y0, x1, y1, v=255, r=0):
        self.d.rounded_rectangle([x0 * SS, y0 * SS, x1 * SS - 1, y1 * SS - 1], r * SS, fill=v)
        return self

    def stroke(self, pts, widths, v=255):
        """Round-ended line whose width may change along the way."""
        if not isinstance(widths, (list, tuple)):
            widths = [widths] * len(pts)
        n = 40
        for i in range(len(pts) - 1):
            for s in range(n + 1):
                t = s / n
                self.circle(pts[i][0] + (pts[i + 1][0] - pts[i][0]) * t,
                            pts[i][1] + (pts[i + 1][1] - pts[i][1]) * t,
                            (widths[i] + (widths[i + 1] - widths[i]) * t) / 2, v)
        return self

    def done(self):
        return self.im.resize((self.side, self.side), Image.BOX)

    # The methods below return a new shape.

    def _new(self, im):
        out = Shape(self.side)
        out.im, out.d = im, ImageDraw.Draw(im)
        return out

    def moved(self, dx, dy):
        im = Image.new("L", self.im.size, 0)
        im.paste(self.im, (round(dx * SS), round(dy * SS)))
        return self._new(im)

    def turned(self, degrees, x, y):
        """Clockwise turn around a point."""
        return self._new(self.im.rotate(-degrees, Image.BICUBIC, center=(x * SS, y * SS)))

    def __and__(self, other):
        return self._new(ImageChops.darker(self.im, other.im))

    def __or__(self, other):
        return self._new(ImageChops.lighter(self.im, other.im))

    def __sub__(self, other):
        return self._new(ImageChops.darker(self.im, ImageChops.invert(other.im)))

    def grown(self, r):
        """The shape with `r` more pixels on every side, with round corners."""
        im = self.im.copy()
        for radius, turns in ((r / 2, 16), (r, 48)):
            for i in range(turns):
                a = 2 * math.pi * i / turns
                im = ImageChops.lighter(im, self.moved(radius * math.cos(a), radius * math.sin(a)).im)
        return self._new(im)


# --- Bodies: 4 muscle levels x 4 fat levels; she has a 5th muscle level --------------------------
# The figure fits 30x30 in the middle of the cell. Fat: the trunk grows 2 pixels (1 on screen) per side and level.
# Muscle: shoulders, arms and neck. There is always a 1 pixel gap on screen between arm and trunk.
# Measures are half widths from the axis.

TOP, BOTTOM, MIDDLE, LIMIT, GAP = 12, 40, 26, 15, 2
MEASURES = {
    "him": dict(shoulder=[7.6, 9.8, 12.0, 14.2], arm=[2.2, 3.4, 4.8, 6.2], waist=[4, 6, 8, 10],
                hip=[4, 6, 8.4, 10.8], neck=[1.6, 2.2, 3.0, 4.0], head=4.2),
    "her": dict(shoulder=[7.0, 8.7, 10.4, 12.1, 14.0], arm=[2.0, 2.9, 3.9, 5.0, 6.2], waist=[3.2, 5.4, 7.6, 9.8],
                hip=[5.6, 7.2, 9.2, 11.4], neck=[1.4, 1.8, 2.3, 2.9, 3.6], head=3.8),
}


def body(who, muscle, fat):
    m, g = MEASURES[who], fat
    shoulder, arm = m["shoulder"][muscle], m["arm"][muscle]
    waist, hip = m["waist"][g], m["hip"][g]
    neck = m["neck"][muscle] + g * 0.4
    y_head = TOP + m["head"] + (2 if who == "her" else 0)
    y_shoulder = y_head + m["head"] + 1.6 - muscle * 0.35  # muscle raises the shoulder line
    y_waist = y_shoulder + 9.5

    chest = max(3.6, min(shoulder - arm - 0.2, waist + 1.6))
    side = smooth([(chest, y_shoulder + 4), ((chest + waist) / 2 + g * 0.25, y_shoulder + 6.5), (waist, y_waist),
                   (hip, BOTTOM - 2.5), (hip - g * 0.3, BOTTOM)])
    inner = 6 + 2 * g  # where the arm starts, on a screen pixel boundary
    outer = min(LIMIT, max(shoulder, inner + arm))
    thick = min(arm, outer - inner)

    t = Shape(BODY)
    for s in (1, -1):
        t.stroke([(MIDDLE + s * (shoulder - arm / 2), y_shoulder + arm / 2),
                  (MIDDLE + s * (outer - thick / 2), y_waist - 1),
                  (MIDDLE + s * (outer - thick / 2), 36.2 - thick * 0.4)], [arm, thick, thick * 0.85])
    # the gap: clear around the trunk, from the armpit down, then draw the trunk on top
    t.polygon([(MIDDLE + x + GAP, y) for x, y in side if y > y_shoulder + 5]
              + [(MIDDLE - x - GAP, y) for x, y in reversed(side) if y > y_shoulder + 5], 0)
    right = [(neck, y_head), (neck, y_shoulder - 0.8), (shoulder - arm * 0.5, y_shoulder),
             (shoulder - arm * 0.5, y_shoulder + 3)] + side
    t.polygon([(MIDDLE + x, y) for x, y in right] + [(MIDDLE - x, y) for x, y in reversed(right)])
    t.circle(MIDDLE, y_head, m["head"])
    if who == "her":
        t.circle(MIDDLE, TOP + 2, 2)  # hair bun
    return t


# --- Ring, discs and the white vehicle icons -----------------------------------------------------


def ring(part):
    """Visible stretch of the arc: starts at the top and runs clockwise; `part` goes from 0 to 1."""
    t = Shape(RING)
    c, r = 36 * SS, 32.5 * SS
    t.d.pieslice([c - r, c - r, c + r, c + r], -90, -90 + 360 * part, fill=255)
    return t.circle(36, 36, 27.5, 0)


def ring_back():
    """20% background, icon disc and outer rim in one picture."""
    return Shape(RING).circle(36, 36, 35.5).circle(36, 36, 32.5, round(255 * 0.2)).circle(36, 36, 27.5)


def disc(radius):
    return Shape(BODY).circle(26, 26, radius)


def revs():
    """Rev gauge."""
    t = Shape(SMALL)
    cx, cy, r = 24, 26.6, 14.5
    t.circle(cx, cy, r)
    t.box(0, 35.1, 48, 48, 0)
    for degrees in (-90, -45, 0, 90):  # tick marks cut out of the dial
        a = math.radians(degrees)
        s, c = math.sin(a), math.cos(a)
        t.polygon([(cx + s * d + c * w, cy - c * d + s * w)
                   for d, w in ((10.2, -1.1), (16, -1.1), (16, 1.1), (10.2, 1.1))], 0)
    a = math.radians(45)
    s, c = math.sin(a), math.cos(a)
    t.polygon([(cx + s * d + c * w, cy - c * d + s * w)
               for d, w in ((0, -2), (11.8, -1.1), (11.8, 1.1), (0, 2))], 0)
    return t.circle(cx, cy, 3, 0)


def drop(cell, x, y, r, v=255):
    """Drop with its round part centered on x, y."""
    side, top = r * 0.92, y - r * 0.4
    return cell.circle(x, y, r, v).polygon([(x - side, top), (x, y - r * 2.3), (x + side, top)], v)


def fuel():
    """Pump with a drop cut out of it, standing on a base, with the hose on the right."""
    t = Shape(SMALL)
    t.box(12, 12, 28, 34, r=3.5).box(10, 32, 30, 36, r=1)
    drop(t, 20, 24.8, 3.8, 0)
    t.stroke(smooth([(28, 26), (31, 26.6), (32.2, 30), (34.4, 32), (36.6, 30), (36.6, 21), (32.4, 14.4)]), 2.6)
    return t.polygon([(33.6, 17), (37.9, 20), (37.9, 25), (33.6, 25)])


def battery():
    """Battery lying down, with a bolt cut out of it."""
    t = Shape(SMALL).box(10, 16, 34, 32, r=3).box(36, 20, 39, 28, r=1)
    return t.polygon([(24, 17.4), (15.6, 25.2), (21, 25.2), (20, 30.6), (28.4, 22.8), (23, 22.8)], 0)


# --- Color art: flat, two tones per material, light from the top left, one dark outline ----------

OUTLINE, INK = 2.2, (17, 17, 17)
WHITE = (255, 255, 255)
CLOUD, CLOUD_SHADE = (246, 249, 252), (190, 206, 224)
STORM, STORM_SHADE = (150, 161, 180), (108, 119, 141)
SUN, SUN_SHADE = (255, 205, 56), (250, 156, 34)
MOON, MOON_SHADE = (255, 236, 170), (232, 196, 108)
RAIN, SWIRL, SWIRL_SHADE = (70, 178, 255), (112, 214, 232), (54, 160, 200)


class Art:
    """Stack of flat shapes on one cell; the outline goes around everything at the end."""

    def __init__(self, side):
        self.side = side
        self.color = Image.new("RGB", (side * SS, side * SS), INK)
        self.solid = Shape(side)

    def paint(self, shape, color, shade=None, light=(2.6, 3.2), edge=0):
        """Adds a shape. `shade` is the tone away from the light; `edge` is a dark rim over what is already there."""
        if edge:
            self.color.paste(INK, (0, 0), (shape.grown(edge) & self.solid).im)
        self.color.paste(color, (0, 0), shape.im)
        if shade:
            self.color.paste(shade, (0, 0), (shape - shape.moved(-light[0], -light[1])).im)
        self.solid = self.solid | shape
        return self

    def ink(self, shape, color=INK):
        """Draws over what is already there, never outside it."""
        self.color.paste(color, (0, 0), (shape & self.solid).im)
        return self

    def cut(self, shape):
        self.solid = self.solid - shape
        return self

    def done(self):
        im = Image.new("RGB", self.color.size, INK)
        im.paste(self.color, (0, 0), self.solid.im)
        im.putalpha(self.solid.grown(OUTLINE).im)
        return im.resize((self.side, self.side), Image.BOX)  # Pillow weighs the colors by alpha here


def arc(x, y, r, start, end, steps=24):
    """Points along a circle; 0 is the top, clockwise, in degrees."""
    out = []
    for i in range(steps + 1):
        a = math.radians(start + (end - start) * i / steps)
        out.append((x + r * math.sin(a), y - r * math.cos(a)))
    return out


# --- Weather, in the order of the sheet ----------------------------------------------------------


def cloud(x, base, w):
    """Flat-bottomed cloud: small bump on the left, big one on the right."""
    t = Shape(SMALL).box(x - w / 2, base - w * 0.36, x + w / 2, base, r=w * 0.18)
    return t.circle(x - w * 0.17, base - w * 0.33, w * 0.19).circle(x + w * 0.13, base - w * 0.38, w * 0.26)


def sunshine(x, y, r, reach, half, turn=0):
    t = Shape(SMALL).circle(x, y, r)
    for i in range(8):
        a = math.radians(turn + 45 * i)
        s, c = math.sin(a), math.cos(a)
        start = r + (reach - r) * 0.3
        t.polygon([(x + s * d + c * k, y - c * d + s * k) for d, k in ((start, -half), (reach, 0), (start, half))])
    return t


def crescent(x, y, r):
    """Moon lit from the right."""
    return Shape(SMALL).circle(x, y, r) - Shape(SMALL).circle(x - r * 0.52, y - r * 0.3, r * 0.82)


def star(x, y, r):
    return Shape(SMALL).polygon([p for i in range(4) for p in (arc(x, y, r, 90 * i, 90 * i, 1)[0],
                                                              arc(x, y, r * 0.36, 90 * i + 45, 90 * i + 45, 1)[0])])


def slanted(drops, length, width):
    t = Shape(SMALL)
    for x, y in drops:
        t.stroke([(x, y), (x - length * 0.42, y + length * 0.9)], width)
    return t


def sun():
    return Art(SMALL).paint(sunshine(24, 24, 9.4, 16.4, 3.6), SUN, SUN_SHADE)


def sun_cloud():
    return Art(SMALL).paint(sunshine(30, 18, 7, 11.8, 2.7, 22.5), SUN, SUN_SHADE).paint(
        cloud(21, 40, 28), CLOUD, CLOUD_SHADE, edge=1.6)


def moon():
    return Art(SMALL).paint(crescent(25, 24, 13.5), MOON, MOON_SHADE).paint(star(15, 18, 5), MOON)


def moon_cloud():
    return Art(SMALL).paint(crescent(18, 18, 10.5), MOON, MOON_SHADE).paint(
        cloud(27, 40, 28), STORM, STORM_SHADE, edge=1.6)


def clouds():
    return Art(SMALL).paint(cloud(30, 27, 22), STORM, STORM_SHADE).paint(
        cloud(22, 39, 30), CLOUD, CLOUD_SHADE, edge=1.6)


def fog():
    """A cloud that comes apart into drifting bands."""
    top = cloud(24, 32, 32) & Shape(SMALL).box(0, 0, 48, 23.4)
    bands = Shape(SMALL).box(12, 26, 41, 30.2, r=2.1).box(7, 32, 34, 36.2, r=2.1).box(15, 38, 38, 42.2, r=2.1)
    return Art(SMALL).paint(top.moved(0, -1), CLOUD).paint(bands.moved(0, -1.4), CLOUD_SHADE)


def light_rain():
    return Art(SMALL).paint(cloud(24, 29, 33), CLOUD, CLOUD_SHADE).paint(
        slanted([(20, 34.5), (31, 34.5)], 6, 3.4), RAIN)


def heavy_rain():
    return Art(SMALL).paint(cloud(24, 27, 32), STORM, STORM_SHADE).paint(
        slanted([(15.6, 31.6), (24.4, 31.6), (33.2, 31.6)], 8, 3.8), RAIN)


def storm():
    bolt = Shape(SMALL).polygon([(27, 20), (16.5, 32.4), (22.6, 32.4), (19.6, 41), (32.4, 28.4), (25.6, 28.4),
                                 (30, 20)])
    return Art(SMALL).paint(cloud(24, 30, 33), STORM, STORM_SHADE).paint(bolt, SUN, edge=1.8)


def hurricane():
    """Three arms turning around an open eye."""
    t = Shape(SMALL).circle(24, 24, 10)
    for k in range(3):
        out, back = [], []
        for i in range(25):
            u = i / 24
            a, r, w = 120 * k + 118 * u, 9 + 9 * u ** 0.8, 8.5 * (1 - u) ** 0.8
            out += arc(24, 24, r, a, a, 1)[:1]
            back += arc(24, 24, r - w, a, a, 1)[:1]
        t.polygon(out + back[::-1])
    return Art(SMALL).paint(t, SWIRL, SWIRL_SHADE).cut(Shape(SMALL).circle(24, 24, 3.8))


WEATHER = [sun, sun_cloud, moon, moon_cloud, clouds, fog, light_rain, heavy_rain, storm, hurricane]


# --- The duo: relationship, criminal profile, waiting clock and portraits ------------------------


def heart(x=26, y=26, w=36):
    """Heart centered on x, y with width w."""
    k, pts = w / 32, []
    for i in range(160):
        t = 2 * math.pi * i / 160
        pts.append((x + k * 16 * math.sin(t) ** 3,
                    y - k * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t) + 2.5)))
    return Shape(DUO).polygon(pts)


def gleam(x, y, size=1.0):
    return Shape(DUO).ellipse(x, y, 3.6 * size, 2.3 * size).turned(-38, x, y)


def heart_split():
    """Two cold halves falling apart."""
    crack = [(26, 0), (26, 14), (21.5, 20.5), (29.5, 27), (23.5, 33), (26, 52)]
    whole = heart(y=25.4, w=31.5)
    left = (whole & Shape(DUO).polygon(crack + [(0, 52), (0, 0)])).turned(-6, 26, 42).moved(-1.3, 0)
    right = (whole & Shape(DUO).polygon(crack + [(52, 52), (52, 0)])).turned(6, 26, 42).moved(1.3, 1.6)
    art = Art(DUO)
    for half in (left, right):
        art.paint(half, (148, 160, 182), (104, 116, 142))
    return art.ink(gleam(14, 19), (196, 206, 222))


def heart_cracked():
    """Still in one piece, with a crack coming in from the side."""
    crack = Shape(DUO).stroke([(46, 15), (36, 18.5), (34.5, 25), (26.5, 24.5), (22, 31)], [5, 3.6, 3.4, 2.8, 1])
    return Art(DUO).paint(heart(), (222, 128, 142), (176, 86, 108)).ink(gleam(15.4, 18), (246, 188, 194)).ink(crack)


def heart_good():
    return Art(DUO).paint(heart(), (240, 62, 84), (190, 30, 62)).ink(gleam(15.4, 18), (255, 170, 178))


def heart_great():
    """The heart inside a flame."""
    flame = smooth([(26, 45.6), (15, 42), (8.2, 31.5), (9.6, 20.5), (14.8, 12.6), (18, 18.4), (21.6, 13.4), (26.6, 6.8),
                    (31, 13), (33.6, 17.8), (36.8, 13.8), (42, 21), (43.8, 31.5), (37, 42), (26, 45.6)])
    return Art(DUO).paint(Shape(DUO).polygon(flame), (255, 190, 48), (255, 122, 32)).paint(
        heart(26, 31.4, 22.5), (240, 62, 84), (190, 30, 62), (1.8, 2.2), edge=1.5)


def head(w=37, power=2.6):
    """Rounded head, between a circle and a square."""
    pts = []
    for i in range(200):
        a = 2 * math.pi * i / 200
        c, s = math.cos(a), math.sin(a)
        pts.append((26 + w / 2 * math.copysign(abs(c) ** (2 / power), c),
                    26 + w / 2 * math.copysign(abs(s) ** (2 / power), s)))
    return Shape(DUO).polygon(pts)


def professional():
    """Cool behind the sunglasses."""
    lenses = Shape(DUO).box(9.5, 19, 24.6, 28.6, r=4).box(27.4, 19, 42.5, 28.6, r=4).box(7, 19, 45, 22.2)
    glint = Shape(DUO).polygon([(14.5, 21), (17.5, 21), (14.5, 26.6), (11.5, 26.6)]).polygon(
        [(32.5, 21), (35.5, 21), (32.5, 26.6), (29.5, 26.6)])
    mouth = Shape(DUO).stroke([(20.5, 36.6), (29, 36.6), (32.5, 35.2)], 2.8)
    return Art(DUO).paint(head(), (255, 212, 92), (236, 164, 52)).ink(lenses).ink(glint, (132, 146, 170)).ink(mouth)


def angry_eyes(art, tilt=5.0, y=24.5):
    """White eyes cut by slanted brows."""
    for s in (-1, 1):
        lid = Shape(DUO).polygon([(26 + s * 2, y + 0.4), (26 + s * 16, y - tilt), (26 + s * 16, 52), (26 + s * 2, 52)])
        art.ink(Shape(DUO).circle(26 + s * 8.4, y + 1, 5) & lid, WHITE)
        art.ink(Shape(DUO).circle(26 + s * 7.2, y + 1.8, 2.3) & lid)
        art.ink(Shape(DUO).stroke([(26 + s * 3, y), (26 + s * 14.4, y - tilt)], 3.4))
    return art


def hostile():
    art = Art(DUO).paint(head(), (255, 146, 58), (218, 98, 34))
    return angry_eyes(art).ink(Shape(DUO).stroke(arc(26, 44, 8.4, -52, 52), 3))


def brutal():
    """Roaring."""
    art = angry_eyes(Art(DUO).paint(head(), (232, 58, 58), (172, 28, 44)), 6.4, 21.6)
    mouth = Shape(DUO).box(14.6, 30, 37.4, 41.6, r=4.6)
    teeth = Shape(DUO)
    for i in range(4):
        x = 16.8 + i * 4.6
        teeth.polygon([(x, 30), (x + 4.6, 30), (x + 2.3, 35.8)]).polygon([(x, 41.6), (x + 4.6, 41.6), (x + 2.3, 37.4)])
    return art.ink(mouth).ink(teeth & Shape(DUO).box(16.4, 31.6, 35.6, 40, r=3), WHITE)


def manic(color, shade):
    """Uneven stare and a grin from ear to ear."""
    art = Art(DUO).paint(head(), color, shade)
    grin = Shape(DUO).polygon(smooth([(12, 29.6), (18, 32.6), (26, 33.6), (34, 32.6), (40, 29.6), (37, 37.2), (26, 42),
                                      (15, 37.2), (12, 29.6)]))
    seams = Shape(DUO)
    for x in (19.2, 26, 32.8):
        seams.box(x - 0.8, 28, x + 0.8, 44)
    return art.ink(grin.grown(1.5)).ink(grin - seams, WHITE)


def stare(art, x, y, r, pupil):
    return art.ink(Shape(DUO).circle(x, y, r + 1.7)).ink(Shape(DUO).circle(x, y, r), WHITE).ink(
        Shape(DUO).circle(x, y, pupil))


def psychopath():
    art = manic((168, 92, 236), (114, 54, 180))
    return stare(stare(art, 17.4, 20.6, 5.6, 2), 35, 21.6, 3.8, 1.5)


def psychopath_cracked():
    """The color fades and a crack opens between the eyes."""
    art = manic((158, 144, 192), (112, 98, 146))
    art.ink(Shape(DUO).stroke([(29.4, 5), (24.6, 12.4), (29.4, 17.4), (25.6, 24), (27.4, 29)], [5.4, 4, 3.6, 3, 1.4]))
    return stare(stare(art, 16.4, 21, 5.2, 2), 36.6, 21.6, 3.6, 1.5)


def psychopath_broken():
    """A piece is missing, one eye is gone and the crack runs from top to chin."""
    art = manic((136, 142, 160), (94, 100, 120))
    art.ink(Shape(DUO).stroke([(32, 12), (26, 20), (30.4, 27), (24.4, 35), (28, 46)], [5, 4.2, 4, 3.6, 4.4]))
    art.ink(Shape(DUO).stroke([(34.4, 20), (40.6, 26.2)], 3).stroke([(40.6, 20), (34.4, 26.2)], 3))
    piece = Shape(DUO).polygon([(24, 0), (28.4, 11), (33, 16), (38.4, 12.6), (48, 15), (52, 0)])
    return stare(art, 16.4, 21, 5.2, 2).cut(piece)


def stone():
    """Turned to rock: flat facets and empty eyes."""
    rim = [(17, 7.4), (32, 6.8), (42.6, 13.4), (45.4, 27), (40.6, 39.6), (28.6, 45.4), (14.4, 42.4), (7, 31), (8, 16)]
    art = Art(DUO).paint(Shape(DUO).polygon(rim), (142, 150, 160))
    for facet, tone in (([rim[0], rim[1], (27, 16), rim[8]], (184, 191, 199)),
                        ([rim[1], rim[2], rim[3], (37, 21), (27, 16)], (160, 168, 178)),
                        ([rim[3], rim[4], rim[5], (32, 34), (37, 21)], (100, 108, 120)),
                        ([rim[5], rim[6], rim[7], (19, 35), (32, 34)], (118, 126, 138))):
        art.ink(Shape(DUO).polygon(facet), tone)
    eyes = Shape(DUO).polygon([(12.4, 19.6), (23, 23.4), (21.4, 28.4), (14.6, 27.4)]).polygon(
        [(39.6, 19.6), (29, 23.4), (30.6, 28.4), (37.4, 27.4)])
    return art.ink(eyes).ink(Shape(DUO).stroke([(18.6, 37), (25, 35.6), (33.6, 37)], 2.8))


def clock():
    """Clock with the time left to wait in amber."""
    art = Art(DUO).paint(Shape(DUO).circle(26, 26, 22.4), (96, 112, 140), (66, 80, 106))
    art.ink(Shape(DUO).circle(26, 26, 18), WHITE)
    art.ink(Shape(DUO).polygon([(26, 26)] + arc(26, 26, 14.6, 0, 120)), (255, 186, 48))
    return art.ink(Shape(DUO).stroke([(26, 13.6), (26, 26), (34.6, 31)], 4.4))


SKIN, SKIN_SHADE = (232, 180, 140), (200, 142, 104)


def bust(badge, badge_shade, shirt, hair_behind=None, hair=None):
    """Head and shoulders on a round badge, without a face."""
    round_badge = Shape(DUO).circle(26, 26, 19)
    art = Art(DUO).paint(round_badge, badge, badge_shade)
    if hair_behind:
        art.ink(hair_behind, hair)
    art.ink(Shape(DUO).ellipse(26, 47, 14.6, 10.4) & round_badge, shirt)
    art.ink(Shape(DUO).box(22, 29, 30, 39.6, r=4), SKIN_SHADE)
    return art.ink(Shape(DUO).ellipse(26, 23.4, 7.8, 9.4), SKIN)


def man():
    art = bust((74, 142, 214), (46, 104, 172), (240, 244, 248))
    face = Shape(DUO).ellipse(26, 23.4, 8.4, 9.8)
    quiff = Shape(DUO).stroke([(19.4, 16.6), (27, 13.4), (33, 15.4)], [5, 6.4, 5])
    hair = (face & Shape(DUO).box(0, 0, 52, 18.6)) | quiff
    return art.ink(hair | Shape(DUO).box(17.6, 16, 19.8, 23.4, r=1).box(32.2, 16, 34.4, 23.4, r=1), (62, 44, 38))


def woman():
    color = (150, 60, 44)
    behind = Shape(DUO).box(14.6, 11.4, 37.4, 37, r=10.5)
    art = bust((242, 120, 128), (204, 80, 98), (64, 74, 110), behind, color)
    part = Shape(DUO).polygon([(0, 0), (52, 0), (52, 25), (35, 24), (22, 14.6), (18.6, 24), (0, 25)])
    return art.ink(Shape(DUO).ellipse(26, 23.4, 8.4, 10) & part, color)


# --- Hunger and tiredness: white, tinted by the mod --------------------------------------------


def meal():
    """Fork and knife, upright, side by side."""
    fork = Shape(DUO).box(15.8, 24, 19.4, 40, r=1.8)
    for x in (12.4, 17.6, 22.8):
        fork.box(x - 1.3, 11.6, x + 1.3, 22, r=1.3)
    bowl = Shape(DUO).ellipse(17.6, 21, 6.5, 6.6) & Shape(DUO).box(11.1, 20, 24.1, 28)
    blade = Shape(DUO).polygon(smooth([(37.4, 11.6), (32.6, 15.4), (30.4, 21.6), (30.4, 28.2)]) + [(37.4, 28.2)])
    return fork | bowl | blade | Shape(DUO).box(33.8, 26, 37.4, 40, r=1.8)


def bed():
    """A bed seen from the side: headboard, pillow, blanket and legs."""
    frame = Shape(DUO).box(10.6, 15, 14, 38, r=1.6).box(10.6, 29.6, 41.4, 34.4, r=1.4).box(38, 27, 41.4, 38, r=1.6)
    pillow = Shape(DUO).box(15.6, 21.6, 22.6, 28, r=2.6)
    blanket = Shape(DUO).box(24.2, 20.4, 41.4, 28, r=3.4) | Shape(DUO).box(24.2, 24, 41.4, 28)
    return frame | pillow | blanket


NEEDS = [meal, bed]  # right after the duo, in the same row

DUO_ART = [heart_split, heart_cracked, heart_good, heart_great, psychopath, brutal, hostile, professional,
           psychopath_cracked, psychopath_broken, stone, clock, man, woman]


def main():
    sheet = Image.new("RGBA", SHEET, (255, 255, 255, 0))

    def white(shape, x, y):
        im = Image.new("RGBA", (shape.side, shape.side), (255, 255, 255, 0))
        im.putalpha(shape.done())
        sheet.paste(im, (x, y))

    for row, who in enumerate(("him", "her")):
        for muscle in range(4):
            for fat in range(4):
                white(body(who, muscle, fat), (muscle * 4 + fat) * BODY, row * BODY)
    white(body("her", 4, 0), 16 * BODY, BODY)
    white(body("him", 3, 3), 16 * BODY, 0)  # spare: he has no 17th body
    white(ring_back(), BACK_X, PARTS_Y)
    white(disc(26), DISC_X, PARTS_Y)
    white(disc(23), CORE_X, PARTS_Y)
    white(revs(), REVS_X, PARTS_Y)
    white(fuel(), FUEL_X, PARTS_Y)
    white(battery(), BATTERY_X, PARTS_Y)
    for i, draw in enumerate(WEATHER):
        sheet.paste(draw().done(), (i * SMALL, WEATHER_Y))
    for i in range(RING_STEPS):
        white(ring((i + 1) / RING_STEPS), i % RING_COLUMNS * RING, RING_Y + i // RING_COLUMNS * RING)
    for i, draw in enumerate(DUO_ART):
        sheet.paste(draw().done(), (i * DUO, DUO_Y))
    for i, draw in enumerate(NEEDS, len(DUO_ART)):
        white(draw(), i * DUO, DUO_Y)
    if letters:
        letters.draw_hud(sheet)
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(OUTPUT, optimize=True)
    print(f"icon sheet: {OUTPUT.relative_to(ROOT).as_posix()}, {sheet.width}x{sheet.height},",
          f"{OUTPUT.stat().st_size} bytes" + ("" if letters else ", without text (letters.py not found)"))


if __name__ == "__main__":
    main()
