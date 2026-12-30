<div align="center">

![HUD Manager: more of the game, right on your HUD](docs/images/cover.jpg)

![version 1.1.1](https://img.shields.io/badge/version-1.1.1-ff78aa?style=for-the-badge)
![GTA VI 1.0.2.1](https://img.shields.io/badge/GTA_VI-1.0.2.1-5b1a73?style=for-the-badge)
![VISE 1.1.0](https://img.shields.io/badge/VISE-1.1.0-5b1a73?style=for-the-badge)
![13 languages](https://img.shields.io/badge/languages-13-5b1a73?style=for-the-badge)
![MIT license](https://img.shields.io/badge/license-MIT-32194c?style=for-the-badge)

**[Download](https://github.com/pdkomito/hud-manager-gta6/releases/latest)** · [Install](#install) · [How to use](#how-to-use) · [Troubleshooting](#not-working) · [Contribute](#contribute)

</div>

The game knows how fast you are driving, how fit you are and how long until you can switch characters. It just does not put it on screen. HUD Manager adds it to the HUD in the game's own sizes, colors and places, and it shows and hides together with the rest.

![The game with the mod on: physique, hunger and tiredness below the game's bars, and the date, weather and duo around the minimap](docs/images/in-game.jpg)

*In the game, on foot. No editing.*

## What it shows

![What each part shows. In gray, what the game already has](docs/images/hud.jpg)

*In gray, what the game already has.*

| Where | What | When, by default |
| --- | --- | --- |
| Below health, stamina and focus | **Physique:** a silhouette that follows your body, and a strength bar | with health and stamina |
| Under stamina and focus | **Cardio and focus levels**, in four marks | with each bar |
| Below the body | **Hunger and tiredness**, two bars that run down until your character eats or sleeps | with health and stamina, and for 5 seconds when one runs out or fills up |
| On the clock line of the minimap | **Date, weather and temperature** | with the down button |
| Above the minimap | **Distance left** in the tank, **engine revs**, **gear** and **speed** | while driving |
| Next to the minimap | **Relationship** of the duo, **criminal profile** of each one and the **time left until you can switch** | with the down button, and for 5 seconds when it changes |

- **It hides when the game hides:** quick navigation, cutscenes, menus and focus mode stay clean. While you aim, only the focus bar and its level stay.
- **It follows the game settings:** safe zone, minimap size, text size, units, 12 or 24-hour clock and your own keys.
- **It learns each car.** The game only knows liters, so the mod measures how much every model uses while you drive. The first miles in a new car are a guess.
- **Everything can be moved, resized or turned off.**

### In your language

The mod follows the language the game is set to: English, French, German, Italian, Spanish, Mexican Spanish, Brazilian Portuguese, Polish, Russian, Korean, Japanese, and Traditional and Simplified Chinese.

![The options in English, French, Portuguese, Russian, Japanese and Korean](docs/images/languages.jpg)

The translations have not been reviewed by native speakers yet. Found something odd? [Fixing it](tools/README.md#fix-or-improve-a-translation) takes one line.

## Requirements

1. GTA VI 1.0.2.1, from your own copy of the game, which is not included.
2. [VISE](https://github.com/letilav0/VISE/releases) installed. Tested on 1.1.0.

Offline story mode only.

## Install

1. **Close the game.**
2. Download `HUD-Manager-1.1.1.zip` from [Releases](https://github.com/pdkomito/hud-manager-gta6/releases/latest).
3. Open your VISE folder, the one with `vise_core.dll`.
4. Extract the ZIP there and let it merge the `scripts` folder. You should have `scripts/hud_manager.luau`, `scripts/hud_manager` and `scripts/lib/hud_manager`.
5. Start the game and load a save.

**Did it work?** Press **F3** in the game: the options open. `vise.log`, in the VISE folder, has the line `hud_manager: loaded, version 1.1.1`.

## How to use

There is nothing to set up. Drive to see the car part, and press down on the D-pad, or its key on the keyboard, to see the rest along with the game's clock.

### Change what shows, and when

Press **F3**. Each part has its own option: with the game's HUD, always, only while driving, or never.

![The options, on the Car tab](docs/images/options.jpg)

**On a controller:** in the game's **Settings → Display**, go to the **HUD Manager** section, at the end of the list. Turn on **All options on exit** and leave the menu: the same page opens, with the buttons of your Xbox or PlayStation controller. The section also has a switch to turn each part on or off.

### Move and resize

**F3 → General → Move on screen**. Pick a part, move it with the arrows and change its size. The keys are at the bottom of the screen, and they are the ones you set in the game.

![Moving a part on screen](docs/images/move.jpg)

**F3 → General → Restore defaults** puts everything back.

## Good to know

- The mod only reads the game. It changes nothing in your save.
- The colored edge around the physique icon means the same as around the heart: health has a temporary bonus.
- Revs, gear and their icon go from green to yellow and red. Red is the time to shift.
- The hunger bar is empty after 28 in-game hours without food: then health recovers more slowly. The tiredness bar is empty after 48 without sleep: then stamina recovers more slowly.
- Bicycles have no tank, so there is no distance left.

## Not working?

| Symptom | Check |
| --- | --- |
| F3 does nothing | Look for `hud_manager: loaded` in `vise.log`. If it is missing, `hud_manager.luau` is not in `scripts`, or VISE is not running. |
| `vise.log` has an error that mentions `ui_kit` | VISE's own files in `scripts/lib` are missing. Install VISE again. |
| `the game did not take the pictures` in `vise.log` | The folder `scripts/hud_manager`, with the `.png` files, is missing. |
| A part does not line up with the minimap | **F3 → General → Minimap size**, and pick the size you use in the game. |
| The mod is in the wrong language | Look for `hud_manager: language` in `vise.log` and send it in an issue. |

Still stuck? [Open an issue](https://github.com/pdkomito/hud-manager-gta6/issues/new/choose), say what you did and attach `vise.log`.

## Update and remove

**Update:** close the game and extract the new ZIP over the old one. Your options stay.

**Remove:** close the game, then delete `scripts/hud_manager.luau`, `scripts/hud_manager` and `scripts/lib/hud_manager`. Your options are in `scripts/.data/hud_manager.json`: delete it too if you want to start over.

## Contribute

Translations, fixes and ideas are welcome. [`tools/README.md`](tools/README.md) explains how to translate, test without the game and redraw the pictures.

| Folder | What is in it |
| --- | --- |
| [`scripts/hud_manager.luau`](scripts/hud_manager.luau) | The whole mod |
| [`scripts/lib/hud_manager/lang`](scripts/lib/hud_manager/lang) | The translations, one file per language |
| [`scripts/hud_manager`](scripts/hud_manager) | The pictures: icons, keys and letters |
| [`tools`](tools) | What draws those pictures |
| [`tests`](tests) | Tests that run the mod in a fake game, without GTA VI |

## Credits and license

- Made by [pdkomito](https://github.com/pdkomito). Code and icons under the [MIT license](LICENSE).
- LibertyCity: https://libertycity.net/user/pdk/
- [VISE](https://github.com/letilav0/VISE) by letilav0: the loader and the menu kit.
- Fonts: Arimo, Outfit, Barlow Condensed, Manrope, Sofia Sans Condensed and Noto Sans JP, KR, SC and TC (SIL Open Font License). Full texts in [`licenses/`](licenses).

A free fan project, not affiliated with Rockstar Games or Take-Two Interactive.
