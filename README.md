# Pixel-Hub Forever

![Pixel-Hub Forever](.github/images/banner.jpg)

**[How to install](#install)** · **[Chat commands](#chat-commands)**

**[Comment installer](#installation-français)** · **[Commandes du chat](#commandes-du-chat-français)**

One hub instead of a pile of addons, for World of Warcraft: Forever (client 1.60.1). Auction house, gear upgrades, walking routes, fishing, mail, loot rolls and more, in English and French. Type `/ph` in game.

| Horde | Alliance |
| --- | --- |
| ![Hub, Horde side](.github/images/horde.jpg) | ![Hub, Alliance side](.github/images/alliance.jpg) |
| ![My next items](.github/images/items.jpg) | ![Dungeon podium](.github/images/podium.jpg) |
| ![Gathering album, in French](.github/images/album.jpg) | ![Bag sorting, in French](.github/images/bags.jpg) |
| ![Secrets](.github/images/secrets.jpg) | |

## Install

1. Close the game.
2. Go to the [Releases](../../releases) page and download `PixelHub-X.zip`, under "Assets". Not "Source code": GitHub adds that one by itself, and the game won't load it as is.
3. Extract the zip into `World of Warcraft/_forever_/Interface/AddOns`. Create the `Interface` and `AddOns` folders if they don't exist yet.
4. You should now see eight new folders in `AddOns`: `PixelHub`, `!PixelHub_Errors` and six others starting with `PixelHub_`. Keep all of them, they work together.
5. Start the game. On the character screen, open "AddOns" and check that Pixel-Hub Forever is ticked.
6. In game, type `/ph`.

**To update:** close the game, delete the eight old folders, then do the same with the new zip. Your settings are stored elsewhere, so you keep them.

**Nothing shows up?** The most common cause is one folder too many, like `AddOns/PixelHub-X/PixelHub`. PixelHub has to sit directly inside `AddOns`.

Want the matching interface too? [Pixel-UI Forever](https://github.com/Vieuxpixels/pixel-ui-forever) installs the same way. Each one works without the other.

CurseForge will be the easy way once the page is approved there. It isn't yet.

## Chat commands

Type these in the chat. The French names work in an English client, and the other way round.

| Command | What it does |
| --- | --- |
| `/ph` | Open the hub |
| `/ph ah linen` | Auction house, with or without a search |
| `/ph items` | Your next gear upgrades and where to get them |
| `/ph gear` | Look for something better in your bags |
| `/ph find leather` | Where to find a material |
| `/ph bags` | Bag sorting: keep, sell or auction |
| `/ph crafts` | Cheapest way to level a profession |
| `/ph album` | Gathering album |
| `/ph fishing` | Swap between fishing pole and weapons |
| `/ph books` | Library books |
| `/ph secrets` | Hidden quest chains |
| `/ph loot` | Loot roll history |
| `/ph report` | Your character's report |
| `/ph point 45.2 61.8 Forge` | Get guided to a spot (`/way` works too, if no other addon uses it) |
| `/ph point stop` | Clear those points |
| `/ph graphics` | Graphics settings |
| `/ph errors` | Error log, to copy into a bug report |
| `/ph usage` | Memory and time used by the addon |
| `/ph reset` | Put every window back in its place, then type `/reload` |
| `/ph about` | Version, licence and credits |

## Installation (français)

1. Ferme le jeu.
2. Va sur la page [Releases](../../releases) et télécharge `PixelHub-X.zip`, sous « Assets ». Pas « Source code » : GitHub l'ajoute tout seul, et le jeu ne le charge pas tel quel.
3. Décompresse le zip dans `World of Warcraft/_forever_/Interface/AddOns`. Crée les dossiers `Interface` et `AddOns` s'ils n'existent pas encore.
4. Tu dois voir huit nouveaux dossiers dans `AddOns` : `PixelHub`, `!PixelHub_Errors` et six autres qui commencent par `PixelHub_`. Garde-les tous, ils marchent ensemble.
5. Lance le jeu. Sur l'écran des personnages, ouvre « AddOns » et vérifie que Pixel-Hub Forever est coché.
6. En jeu, tape `/ph`.

**Pour mettre à jour :** ferme le jeu, supprime les huit anciens dossiers, puis fais pareil avec le nouveau zip. Tes réglages sont rangés ailleurs, tu les gardes.

**Rien ne s'affiche ?** Le plus souvent, il y a un dossier de trop, comme `AddOns/PixelHub-X/PixelHub`. PixelHub doit être directement dans `AddOns`.

Tu veux aussi l'interface assortie ? [Pixel-UI Forever](https://github.com/Vieuxpixels/pixel-ui-forever) s'installe de la même façon. Chacun marche sans l'autre.

CurseForge sera le plus simple une fois la page validée là-bas. Ce n'est pas encore le cas.

## Commandes du chat (français)

À taper dans le chat. Les noms anglais marchent aussi avec le jeu en français, et inversement.

| Commande | À quoi ça sert |
| --- | --- |
| `/ph` | Ouvrir le hub |
| `/ph hv lin` | Hôtel des ventes, avec ou sans recherche |
| `/ph objets` | Tes prochains objets et où les trouver |
| `/ph stuff` | Chercher mieux que ton équipement dans tes sacs |
| `/ph trouver cuir` | Où trouver une ressource |
| `/ph tri` | Tri des sacs : garder, vendre ou mettre aux enchères |
| `/ph metiers` | Monter un métier au moindre coût |
| `/ph album` | Album de récolte |
| `/ph peche` | Passer de la canne aux armes, et inversement |
| `/ph livres` | Livres de bibliothèque |
| `/ph secrets` | Suites de quêtes cachées |
| `/ph butin` | Historique des jets de butin |
| `/ph bilan` | Bilan de ton personnage |
| `/ph point 45.2 61.8 Forge` | Te guider vers un point (`/way` marche aussi, si aucun autre addon ne s'en sert) |
| `/ph point stop` | Effacer ces points |
| `/ph image` | Réglages graphiques |
| `/ph erreurs` | Journal d'erreurs, à copier pour signaler un bug |
| `/ph conso` | Mémoire et temps utilisés par l'addon |
| `/ph reset` | Remettre toutes les fenêtres à leur place, puis tape `/reload` |
| `/ph apropos` | Version, licence et remerciements |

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
