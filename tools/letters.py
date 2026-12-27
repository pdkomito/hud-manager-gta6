"""Draws the letters of the mod with free fonts, and writes how wide each one is.

  scripts/hud_manager/menu_*.png          the letters of the F3 menu that the VISE kit cannot write, one picture per script
  scripts/lib/hud_manager/letters.luau    where each letter is and how much it advances

The HUD letters go into the icon sheet: draw_icons.py calls draw_hud(). Which letters are needed comes from the
translations in scripts/lib/hud_manager/lang, so run this (and draw_icons.py) after changing one of them.

Needs Pillow and the fonts listed in tools/README.md, in tools/fonts.
Usage: python tools/letters.py
"""
import re
from functools import lru_cache
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
FONTS = ROOT / "tools" / "fonts"
PICTURES = ROOT / "scripts" / "hud_manager"
LANG = ROOT / "scripts" / "lib" / "hud_manager" / "lang"
MODULE = ROOT / "scripts" / "lib" / "hud_manager" / "letters.luau"
SS = 8  # supersampling

# HUD letters: the outline is part of the drawing. `EM` points of size in cells of W by H, with the start of the letter at
# X and the line it sits on at BASE, as in hud_manager.luau.
EM, W, H, X, BASE, PER_ROW = 32, 40, 48, 6, 36, 25
OUTLINE, OUTLINE_COLOR = 2.2, 17
HUD_Y, EXTRA_Y, EXTRA_ROWS = 592, 740, 5
HUD = "0123456789:°-DSTQomegruaixábjnfvlstdzpkh/R"
ENGLISH = "Sun Mon Tue Wed Thu Fri Sat Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec km/h mph km mi am pm"

# What the kit writes with the font of the game.
KIT = {*map(chr, range(32, 127)), *"£©°·×àäçèéñöü–—‘’“”•…€←↑→↓"}
CAP = 32  # how tall the capitals are in the menu pictures
FACES = ("plain", "bold", "condensed", "heavy")
CAPITALS = ("condensed", "heavy")  # the kit writes these two in capitals, but its upper case only knows A to Z
LATIN = {"plain": ("Outfit.ttf", 400), "bold": ("Outfit.ttf", 650), "condensed": ("BarlowCondensed-SemiBold.ttf", None),
         "heavy": ("BarlowCondensed-ExtraBold.ttf", None)}
CYRILLIC = {"plain": ("Manrope.ttf", 400), "bold": ("Manrope.ttf", 700), "condensed": ("SofiaSansCondensed.ttf", 600),
            "heavy": ("SofiaSansCondensed.ttf", 800)}
ASIAN = {"ja": "NotoSansJP.ttf", "ko": "NotoSansKR.ttf", "zh_Hans": "NotoSansSC.ttf", "zh_Hant": "NotoSansTC.ttf"}
SIZES = {"latin": (1024, 512), "cyrillic": (1024, 768), "ja": (2048, 1024), "ko": (2048, 1024),
         "zh_Hans": (2048, 1024), "zh_Hant": (2048, 1024)}


def translations():
    """Each language file: (picture, letters on the HUD, labels, descriptions)."""
    found = {}
    for path in sorted(LANG.glob("*.luau")):
        source = re.sub(r'"\s*\.\.\s*"', "", path.read_text("utf-8"))
        field = dict(re.findall(r'\b(letters|weekdays|months|date|short_date) = "([^"]*)"', source))
        units = re.search(r"units = \{(.*?)\}", source)
        hud = field["weekdays"] + field["months"] + re.sub(r"\{\w+\}", "", field["date"] + field["short_date"])
        hud += "".join(re.findall(r'= "([^"]*)"', units[1])) if units else ""
        texts = re.findall(r'\["([^"]+)"\]\s*=\s*"((?:[^"\\]|\\.)*)"', source.split("texts = {", 1)[1])
        found[path.stem] = (field["letters"], hud, "".join(t for k, t in texts if not k.endswith(".")),
                            "".join(t for k, t in texts if k.endswith(".")))
    return found


@lru_cache(None)
def font(file, weight, size):
    path = FONTS / file
    if not path.is_file():
        raise SystemExit(f"{file} is missing in {FONTS}: see tools/README.md")
    f = ImageFont.truetype(str(path), size)
    if weight is not None:
        f.set_variation_by_axes([weight if axis["name"] in (b"Weight", "Weight") else axis["default"]
                                 for axis in f.get_variation_axes()])
    return f


def script_of(letter):
    code = ord(letter)
    return "cyrillic" if 0x400 <= code < 0x530 else "asian" if code >= 0x2E80 else "latin"


def write_png(image, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path, optimize=True)
    print(f"{path.relative_to(ROOT).as_posix()}: {image.width}x{image.height}, {path.stat().st_size // 1024} KB")


# HUD ------------------------------------------------------------------------------------------

def hud_letters():
    """The letters of the icon sheet after the first 42: English first, then each language."""
    text = ENGLISH + "".join(hud for _, hud, _, _ in translations().values())
    extra = [c for c in dict.fromkeys(text) if c not in HUD and c != " "]
    if len(extra) > PER_ROW * EXTRA_ROWS:
        raise SystemExit(f"{len(extra)} HUD letters do not fit in the icon sheet")
    return extra


def hud_font(letter, scale):
    """The font of a HUD letter and its size in points. Chinese characters are wider, and go a little smaller."""
    if script_of(letter) != "asian":
        return font("Arimo.ttf", 400, EM * scale), EM
    for name in ("ja", "ko", "zh_Hant", "zh_Hans"):
        if any(letter in hud for picture, hud, _, _ in translations().values() if picture == name):
            return font(ASIAN[name], 500, 29 * scale), 29
    raise SystemExit(f"no language uses {letter}")


def advance(letter):
    f, _ = hud_font(letter, SS)
    return round(f.getlength(letter) / SS / EM, 3)


def draw_hud(sheet, letters=None):
    """Draws the HUD letters on the icon sheet, white with the dark outline."""
    places = [(c, HUD_Y + i // PER_ROW * H, i % PER_ROW * W) for i, c in enumerate(HUD)]
    places += [(c, EXTRA_Y + i // PER_ROW * H, i % PER_ROW * W) for i, c in enumerate(hud_letters())]
    for letter, y, x in places:
        if letters is not None and letter not in letters:
            continue
        f, _ = hud_font(letter, SS)
        size, at = (W * SS, H * SS), (X * SS, BASE * SS)
        fill, edge = Image.new("L", size), Image.new("L", size)
        ImageDraw.Draw(fill).text(at, letter, 255, f, anchor="ls")
        ImageDraw.Draw(edge).text(at, letter, 255, f, anchor="ls", stroke_width=round(OUTLINE * SS), stroke_fill=255)
        fill, edge = fill.resize((W, H), Image.BOX), edge.resize((W, H), Image.BOX)
        cell = Image.new("RGBA", (W, H))
        cell.putdata([(*[round((OUTLINE_COLOR * (a - w) + 255 * w) / a) if a else OUTLINE_COLOR] * 3, a)
                      for w, a in zip(fill.getdata(), edge.getdata())])
        sheet.paste(cell, (x, y))


# Menu -----------------------------------------------------------------------------------------

def menu_font(picture, face):
    if picture in ASIAN:
        file, weight = ASIAN[picture], 400 if face == "plain" else 700
    else:
        file, weight = (CYRILLIC if picture == "cyrillic" else LATIN)[face]
    box = font(file, weight, 1000).getbbox("H", anchor="ls")
    return font(file, weight, CAP * SS * 1000 / -box[1])


def menu_picture(picture, labels, texts):
    """Draws one picture. Returns, for each face, its letters: x, y, w, h, dx, dy (from the top of the capitals), advance."""
    size = SIZES[picture]
    sheet = Image.new("RGBA", size, (255, 255, 255, 0))
    x, y, row, done, faces = 0, 0, 0, {}, {}
    for face in FACES:
        wanted = {c for c in (labels + texts if face == "plain" or picture not in ASIAN else labels) if c not in KIT}
        if face in CAPITALS:
            wanted |= {c for c in labels if ord(c) > 127 and c.isalpha()}
        source = "bold" if picture in ASIAN and face in CAPITALS else face
        f, faces[face] = menu_font(picture, source), []
        for c in sorted(wanted):
            shape = c.upper() if face in CAPITALS else c
            if (source, shape) not in done:
                left, top, right, bottom = f.getbbox(shape, anchor="ls")
                x0, y0 = left // SS - 1, top // SS - 1
                w, h = -(-right // SS) + 1 - x0, -(-bottom // SS) + 1 - y0
                if x + w > size[0]:
                    x, y, row = 0, y + row, 0
                if y + h > size[1]:
                    raise SystemExit(f"menu_{picture}.png is too small")
                alpha = Image.new("L", (w * SS, h * SS))
                ImageDraw.Draw(alpha).text((-x0 * SS, -y0 * SS), shape, 255, f, anchor="ls")
                cell = Image.new("RGBA", (w, h), (255, 255, 255, 0))
                cell.putalpha(alpha.resize((w, h), Image.BOX))
                sheet.paste(cell, (x, y))
                done[source, shape] = (x, y, w, h, x0, y0 + CAP, round(f.getlength(shape) / SS, 2))
                x, row = x + w, max(row, h)
            faces[face].append((c, *done[source, shape]))
    write_png(sheet, PICTURES / f"menu_{picture}.png")
    return faces


# Module ---------------------------------------------------------------------------------------

def quoted(text, indent):
    """A long Luau string, cut at the spaces into lines of 120 columns at most."""
    lines, room = [""], 120 - indent - 6
    for word in text.split(" "):
        if len(lines[-1]) + len(word) + 1 > room:
            lines.append("")
        lines[-1] += word + " "
    lines[-1] = lines[-1].rstrip()
    return ("\n" + " " * indent + ".. ").join(f'"{line}"' for line in lines)


def number(value):
    return f"{value:g}".replace("0.", ".", 1) if 0 < value < 1 else f"{value:g}"


def main():
    languages = translations()
    out = ["-- Made by tools/letters.py: do not edit by hand.", "return {",
           "    -- Letters of the icon sheet, in order: the letter and how much it advances, in relation to its size.",
           "    hud = {",
           f"        digit = {advance('0')}, -- in the speed every digit takes this much, so the text does not shake",
           "        first = " + quoted(" ".join(f"{c} {number(advance(c))}" for c in HUD), 12) + ",",
           "        extra = " + quoted(" ".join(f"{c} {number(advance(c))}" for c in hud_letters()), 12) + ",",
           "    },",
           "    -- Letters of the menu that the kit cannot write: the letter, x, y, w, h, dx, dy and advance, in points of the",
           f"    -- picture, where the capitals are {CAP} tall. dy counts from the top of the capitals.",
           f"    cap = {CAP},", "    menu = {"]
    for picture, size in SIZES.items():
        users = [v for v in languages.values() if v[0] == picture]
        if not users:
            continue
        faces = menu_picture(picture, "".join(v[2] for v in users), "".join(v[3] for v in users))
        out += [f"        {picture} = {{", f'            file = "menu_{picture}.png", width = {size[0]}, height = {size[1]},']
        for face in FACES:
            if face != "bold" and faces[face] == faces["bold"]:
                continue  # the mod uses the bold one
            text = " ".join(" ".join([c, *(f"{v:g}" for v in place)]) for c, *place in faces[face])
            out.append(f"            {face} = " + quoted(text, 16) + ",")
        out.append("        },")
    out += ["    },", "}", ""]
    MODULE.write_text("\n".join(out), encoding="utf-8", newline="\n")
    print(f"{MODULE.relative_to(ROOT).as_posix()}: {MODULE.stat().st_size // 1024} KB, {len(hud_letters())} extra HUD letters")


if __name__ == "__main__":
    main()
