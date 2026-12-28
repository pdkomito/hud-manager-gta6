# Working on HUD Manager

## Fix or improve a translation

The mod shows its texts in the language the game is set to. English is written in `scripts/hud_manager.luau`; every other language is one file in [`scripts/lib/hud_manager/lang`](../scripts/lib/hud_manager/lang).

1. Open the file of the language and change what is after ` = `. The English on the left is the key: leave it as it is.
2. If your text has a letter that was not in the file before, draw the letters again (see [Letters and pictures](#letters-and-pictures)). If you cannot run it, open the pull request anyway and say so.
3. Run the [tests](#tests).

The rules:

- Keep the marks in braces, like `{weekday}`. They become a word or a number, and can change places.
- Names in `weekdays` and `months` have no spaces inside, and go in order: from Sunday, and from January.
- Keep labels short. Descriptions that end with a period take 255 bytes at most, which is what the game shows. In Korean, Japanese and Chinese each character takes 3 bytes.

## Tests

They run the mod with a fake game, without GTA VI. You need `vise-mod-test.exe` and the `scripts/lib` folder of [VISE](https://github.com/letilav0/VISE).

```powershell
vise-mod-test.exe scripts --tests tests --seconds 200
```

VISE also has a checker for scripts, `validate-luau-scripts.py --strict --check`. The mod passes it with no warnings.

## Trying a change in the game

Copy the contents of `scripts` over the `scripts` folder of your VISE. VISE reloads a script when its file changes, so most changes to `hud_manager.luau` show up with the game open. Changes to pictures need a restart.

## Letters and pictures

Everything the mod draws comes from code: nothing in this repository was taken from the game.

| Command | What it makes |
| --- | --- |
| `python tools/letters.py` | `letters.luau` and the `menu_*.png` pictures: the letters the VISE kit cannot write |
| `python tools/draw_icons.py` | `icons.png`: the HUD icons and letters |
| `python tools/draw_keys.py` | `keys.png`: the keyboard and mouse keys, and the PlayStation buttons |

After changing a translation run the first two, in that order.

They need Python 3 with Pillow (`pip install pillow`) and these free fonts from Google Fonts, saved in `tools/fonts` with these names:

| File | Font |
| --- | --- |
| `Arimo.ttf` | [Arimo](https://fonts.google.com/specimen/Arimo) |
| `Outfit.ttf` | [Outfit](https://fonts.google.com/specimen/Outfit) |
| `BarlowCondensed-SemiBold.ttf`, `BarlowCondensed-ExtraBold.ttf` | [Barlow Condensed](https://fonts.google.com/specimen/Barlow+Condensed) |
| `Manrope.ttf` | [Manrope](https://fonts.google.com/specimen/Manrope) |
| `SofiaSansCondensed.ttf` | [Sofia Sans Condensed](https://fonts.google.com/specimen/Sofia+Sans+Condensed) |
| `NotoSansJP.ttf`, `NotoSansKR.ttf`, `NotoSansSC.ttf`, `NotoSansTC.ttf` | [Noto Sans JP](https://fonts.google.com/noto/specimen/Noto+Sans+JP), [KR](https://fonts.google.com/noto/specimen/Noto+Sans+KR), [SC](https://fonts.google.com/noto/specimen/Noto+Sans+SC) and [TC](https://fonts.google.com/noto/specimen/Noto+Sans+TC) |

Except for the two Barlow Condensed files, use the variable version of each font.

## Limits to keep in mind

- The game draws up to 360 pieces per frame for a mod, and every letter is a piece. The fullest page of the options comes close to that.
- The code avoids what only exists in Luau (types, `+=`, `continue`), so it also runs on a plain Lua 5.3.
