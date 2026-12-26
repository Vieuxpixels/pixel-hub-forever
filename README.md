# Pixel-Hub Forever

![Pixel-Hub Forever](.github/images/banner.jpg)

One hub instead of a pile of addons, for World of Warcraft: Forever (client 1.60.1). Auction house, gear upgrades, walking routes, fishing, mail, loot rolls and more, in English and French. Type `/ph` in game.

| Horde | Alliance |
| --- | --- |
| ![Hub, Horde side](.github/images/horde.jpg) | ![Hub, Alliance side](.github/images/alliance.jpg) |
| ![My next items](.github/images/items.jpg) | ![Dungeon podium](.github/images/podium.jpg) |
| ![Gathering album, in French](.github/images/album.jpg) | ![Bag sorting, in French](.github/images/bags.jpg) |
| ![Secrets](.github/images/secrets.jpg) | |

## Install

The easy way is CurseForge. By hand: download the latest zip from the [Releases](../../releases) page and extract every folder into `World of Warcraft/_forever_/Interface/AddOns`. Keep all of them, they work together.

## Something is broken

Open an [issue](../../issues/new/choose), in English or French. The Error log module in the hub lets you copy the error text, which helps a lot.

## What's in here

| Folder | What it does |
| --- | --- |
| `PixelHub` | The addon itself, one file per module in `Modules` |
| `PixelHub_Gear`, `PixelHub_Resources`, `PixelHub_Uses` | Where items and materials come from, and what they are for, loaded when needed |
| `PixelHub_Terrain`, `_0`, `_1` | The walking engine and its map data, one folder per continent |
| `!PixelHub_Errors` | Catches addon errors for the Error log |

Comments in the code are in French. To test and build the zip: `pip install lupa`, then `bash PixelHub/dev/build.sh`.

## Licence and credits

GPL-3.0, code and drawings alike: reuse them if you like, keep the credits and the same licence. If you publish a modified version, please give it its own name and logo. Pixel-Hub relies on work shared by other people, listed in the `CREDITS.txt` file of each folder. Unofficial fan project, not affiliated with Blizzard Entertainment.
