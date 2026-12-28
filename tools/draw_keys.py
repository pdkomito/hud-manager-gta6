"""Draws the keyboard and mouse keys the menu shows: scripts/hud_manager/keys.png.

Squares of 64, one every 68, 15 per row, in the order hud_manager.luau expects (by the key's number on Windows).
Row 7 has the buttons of a PlayStation controller.
Needs Pillow and the fonts listed in tools/README.md, in tools/fonts.
Usage: python tools/draw_keys.py
"""
from PIL import Image, ImageDraw

from letters import PICTURES, font, write_png

SHEET = (1024, 1024)
SIDE, STEP, PER_ROW = 64, 68, 15
SS = 8  # supersampling
WHITE, SHADE, INK, ACCENT = (255, 255, 255, 255), (196, 198, 206, 255), (30, 30, 38, 255), (240, 98, 146, 255)

KEYS = [*"ABCDEFGHIJKLMNOPQRSTUVWXYZ", *"0123456789", *(f"F{n}" for n in range(1, 13)),
        *"""Esc Tab CAPS+LOCK Shift Shift Ctrl Ctrl Alt Alt Space Enter BACK+SPACE Ins Del Home End PAGE+UP PAGE+DOWN
        Pause :up :down :left :right , . / ; ' - = [ ] \\ `""".split(), *(f"NUM+{n}" for n in range(10)),
        *"NUM++ NUM+- NUM+* NUM+/ NUM+. :mouse1 :mouse2 :mouse3 :mouse4 :mouse5".split()]
PLAYSTATION, PLAYSTATION_ROW = ("cross", "circle", "square", "triangle", "L1", "R1"), 7
ARROWS = {":up": ((0, -1), (1, 0)), ":down": ((0, 1), (1, 0)), ":left": ((-1, 0), (0, 1)), ":right": ((1, 0), (0, 1))}


def u(*values):
    return [v * SS for v in values]


def cap(draw, wide=False):
    """An empty key: a white cap with a slightly darker front edge."""
    top, bottom = (12, 52) if wide else (4, 60)
    draw.rounded_rectangle(u(3, top, 61, bottom), 9 * SS, SHADE)
    draw.rounded_rectangle(u(3, top, 61, bottom - 4), 8 * SS, WHITE)
    return (top + bottom - 4) / 2


def lines(draw, words, middle):
    """One or two centered lines, as large as they fit."""
    size, pitch = (34, 0) if len(words) == 1 else (19, 18)
    while max(font("BarlowCondensed-SemiBold.ttf", None, size * SS).getlength(w) for w in words) > 48 * SS:
        size -= 1
    f = font("BarlowCondensed-SemiBold.ttf", None, size * SS)
    height = -f.getbbox("H", anchor="ls")[1]
    for i, word in enumerate(words):
        y = middle + (i - (len(words) - 1) / 2) * pitch
        if len(word) == 1 and not word.isalnum():  # a sign goes in the middle by its own shape
            left, top, right, bottom = f.getbbox(word, anchor="ls")
            at = (32 * SS - (left + right) / 2, y * SS - (top + bottom) / 2 if len(words) > 1 or word not in ",.'`"
                  else y * SS + height / 2)
            draw.text(at, word, INK, f, anchor="ls")
        else:
            draw.text((32 * SS, y * SS + height / 2), word, INK, f, anchor="ms")


def arrow(draw, along, across, middle):
    def at(a, b):
        return (32 + along[0] * a + across[0] * b) * SS, (middle + along[1] * a + across[1] * b) * SS
    draw.polygon([at(14, 0), at(1, 13), at(1, 4.5), at(-13, 4.5), at(-13, -4.5), at(1, -4.5), at(1, -13)], INK)


def mouse(draw, button):
    """A mouse with the button that matters in color: left, right, wheel and the two on the side."""
    body, gap = u(14, 4, 50, 60), (0, 0, 0, 0)
    draw.rounded_rectangle(body, 18 * SS, WHITE)
    if button < 3:
        half = Image.new("L", draw.im.size)
        ImageDraw.Draw(half).rounded_rectangle(body, 18 * SS, 255)
        mask = ImageDraw.Draw(half)
        mask.rectangle(u(0, 28, 64, 64), 0)
        mask.rectangle(u(32, 0, 64, 64) if button == 1 else u(0, 0, 32, 64), 0)
        draw.bitmap((0, 0), half, ACCENT)
    draw.rectangle(u(14, 26.5, 50, 29.5), gap)
    draw.rectangle(u(30.5, 4, 33.5, 28), gap)
    draw.rounded_rectangle(u(26, 9, 38, 25), 6 * SS, gap)
    draw.rounded_rectangle(u(28, 11, 36, 23), 4 * SS, ACCENT if button == 3 else WHITE)
    if button > 3:
        for n, y in ((5, 24), (4, 38)):
            draw.rounded_rectangle(u(5, y, 11.5, y + 11), 3 * SS, ACCENT if button == n else WHITE)


def controller_button(draw, name):
    """A disc with the shape, or a pill with the name, like the buttons the kit draws for Xbox."""
    if name in ("L1", "R1"):
        draw.rounded_rectangle(u(0, 12.8, 64, 51.2), 11.5 * SS, INK)
        draw.rounded_rectangle(u(2.6, 15.4, 61.4, 48.6), 9.6 * SS, WHITE)
        f = font("BarlowCondensed-SemiBold.ttf", None, 34 * SS)
        draw.text((32 * SS, 32 * SS - f.getbbox("H", anchor="ls")[1] / 2), name, INK, f, anchor="ms")
        return
    draw.ellipse(u(0, 0, 64, 64), INK)
    draw.ellipse(u(4.3, 4.3, 59.7, 59.7), WHITE)
    thick = round(5.5 * SS)
    if name == "circle":
        draw.ellipse(u(17, 17, 47, 47), outline=INK, width=thick)
    elif name == "square":
        draw.rectangle(u(18.5, 18.5, 45.5, 45.5), outline=INK, width=thick)
    else:
        lines_of = {"cross": [(19, 19, 45, 45), (45, 19, 19, 45)],
                    "triangle": [(32, 17, 47.5, 43.5), (47.5, 43.5, 16.5, 43.5), (16.5, 43.5, 32, 17)]}
        for x1, y1, x2, y2 in lines_of[name]:
            draw.line(u(x1, y1, x2, y2), INK, thick)
            for x, y in ((x1, y1), (x2, y2)):
                draw.ellipse(u(x - 2.75, y - 2.75, x + 2.75, y + 2.75), INK)


def key(name):
    im = Image.new("RGBA", (SIDE * SS, SIDE * SS))
    draw = ImageDraw.Draw(im)
    if name in PLAYSTATION:
        controller_button(draw, name)
    elif name.startswith(":mouse"):
        mouse(draw, int(name[-1]))
    elif name in ARROWS:
        arrow(draw, *ARROWS[name], cap(draw))
    else:
        words = name.upper().split("+", 1) if "+" in name[1:] else [name.upper()]
        lines(draw, words, cap(draw, wide=len(words) == 1 and len(name) > 3 and name.isalpha()))
    # the color stays next to the edge, so nothing gets a dark halo when it is scaled
    small = im.convert("RGBa").resize((SIDE, SIDE), Image.BOX).convert("RGBA")
    small.putdata([p if p[3] else (255, 255, 255, 0) for p in small.getdata()])
    return small


def main():
    sheet = Image.new("RGBA", SHEET, (255, 255, 255, 0))
    for i, name in enumerate(KEYS):
        sheet.paste(key(name), (i % PER_ROW * STEP, i // PER_ROW * STEP))
    for i, name in enumerate(PLAYSTATION):
        sheet.paste(key(name), (i * STEP, PLAYSTATION_ROW * STEP))
    write_png(sheet, PICTURES / "keys.png")


if __name__ == "__main__":
    main()
