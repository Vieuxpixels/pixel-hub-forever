# Pixel-Hub Forever

![Pixel-Hub Forever](.github/images/banner.jpg)

**English**: [What's inside](#whats-inside) · [Install](#install) · [Chat commands](#chat-commands) · [Report a bug](#something-is-broken)

**[Lire en français](#pixel-hub-forever-en-français)** : [Ce qu'il y a dedans](#ce-quil-y-a-dedans) · [Installation](#installation) · [Commandes du chat](#commandes-du-chat) · [Signaler un bug](#quelque-chose-ne-marche-pas)

One hub instead of a pile of addons, for World of Warcraft: Forever (client 1.60.1). Auction house, gear upgrades, walking routes, fishing, mail, loot rolls and more, in English and French. Type `/ph` in game.

**[Get it on CurseForge](https://www.curseforge.com/wow/addons/pixel-hub-forever)** · **[Watch the video (1:38)](https://youtu.be/Q9QXSVST6sw)**

| Horde | Alliance |
| --- | --- |
| ![Hub, Horde side](.github/images/horde.jpg) | ![Hub, Alliance side](.github/images/alliance.jpg) |
| ![My next items](.github/images/items.jpg) | ![Dungeon podium](.github/images/podium.jpg) |
| ![Gathering album](.github/images/album.jpg) | ![Bag sorting](.github/images/bags.jpg) |
| ![Secrets](.github/images/secrets.jpg) | ![Auction house](.github/images/auction.jpg) |

My game runs in French, so item, quest and place names show in French. On an English client they are in English.

## What's inside

28 modules, each with its own switch. Turn off the ones you don't want, the rest keeps working. Colors follow your faction.

- **Quests and map**: walking routes with beads on the map and the minimap, medallions on the enemies your quests need, library books, hidden quest chains
- **Gathering**: beacons over herbs, veins and chests, spots on the map, a 76-slot album, fishing with one key
- **Gear**: is this item better than mine, and where to find the next upgrade (quest, vendor, dungeon or auction)
- **Gold**: auction house with price history, bag sorting, the cheapest way to level a profession
- **New in 0.36.2**: skill-up chances in the game's profession window, gear you can craft for yourself, gold per hour, best hours to sell, prices shared with your guild (off by default), and "Equip:" effects and set bonuses counted in every comparison
- **Group**: loot roll history and an end-of-dungeon podium
- **Comfort**: info bar, minimap button drawer, windows you can move, mail, spell ranks, graphics presets, error log

## New in 0.36.10

- **Fishing progress** — Only collected loot counts. Your tracked catch stays first. After three successful casts for that species in the current zone, the counter estimates how much time you still need with your line in the water.
- **Fishing goal** — Right-click a catch, enter a quantity and press Enter. The counter includes earlier catches from this session. Click the counter to stop tracking.
- **Lure alert** — A ping and a chat message warn you when 30 seconds remain. You can turn the alert off in Fishing.
- **Album** — Hover over a fishing entry to see your catches by zone, highest count first. Right-click for more zones or the next species.

- In `/ph` → Beacons, you can now mute the fishing bobber beacon while keeping other beacon sounds. The new option is off by default.
- The bobber beacon disappears as soon as you stop fishing, even if the game still targets the float.

## New in 0.36.9

- **Loot and skinning** — Fixed an empty health bar and duplicate name behind the loot beacon. Enemy nameplates must be enabled for corpse beacons.
- **Artwork** — New illustrations with a gold wreath and seasonal decorations. In `/ph` → Beacons, choose one of four glow levels. The preview now shows changes in both brightness and halo size.
- **Fishing** — Toggle fishing pools and floating debris separately from your bobber. Recognized pools show the fish species. The bobber appears when WoW provides an interaction target and a nameplate.
- **Containers** — The chest setting now includes barrels.

Restart the game after updating to load the new artwork.

## New in 0.36.8

- **Talents** — Type `/ph talents` to try 28 PvE builds across all nine classes. Adjust the points and save one plan per class without spending any of your character’s talent points.
- **Professions** — Open **Recipes to learn** and check **In this zone**. See which recipes you still need from each local trainer or vendor, then select a recipe for directions.
- **Secrets** — Right-click to cycle through locations in Duskwood, Feralas and Hyjal. In Blackrock Depths, the guide walks you through the jumps from the bridge.

## New in 0.36.7

- **Professions** — Recipes to learn shows missing recipes in green at your skill level and in grey for later. Select a recipe to see known trainers, vendors, quest givers and creatures, then request directions.

## New in 0.36.6

- **Gear**: item tooltips show the gain or loss in percent for every role of your class, yours first, in red when the item isn't made for that role. It also works on a recipe that makes a piece of gear
- **Gear**: druids now choose between Feral damage (cat) and Feral tank (bear)
- **Report**: new PvP tab (`/ph pvp`) with your win rate for each battleground since your character was created, and from now on the list of your matches
- **Report**: a cross removes a character you no longer play from "My heroes"

## New in 0.36.5

- **Professions**: reagents you ask for from "Gear to craft" are now also bought from the vendor who sells them, once and only what you asked for. Hold Shift when opening the vendor to skip it
- **Professions**: a "Create" button makes the item straight from "Gear to craft" or from its Crafting tab
- **Gear**: when a quest offers a choice of items, a green arrow marks the biggest upgrade for you and a coin marks the one that sells for the most
- **Info bar**: experience per hour, time to the next level and rested bonus left

## New in 0.36.4

- **Gear**: when a better item is equipped, a short announcement at the top left of the screen shows which one, what it replaces, the gain in percent and the stats that change. You can move it in Edit Mode, preview it or turn it off on the Gear page
- **Level up**: if the game doesn't show your 3D character right away, it is asked for again

## New in 0.36.3

- **Auction house**: six fixes. An error when you switched tabs with a purchase waiting, a window stuck on "Searching...", filters ignored after "My next items", an extra click that could ask for a purchase again, prices from a neutral auction house mixed with your faction's, and a subtitle over the emblem
- **Auction house**: a selling price you typed is no longer replaced when the listings refresh
- **Professions**: "Gear to craft" opens on the profession you have open
- **My next items**: the list no longer jumps back to the top
- The selected tab is easier to spot, and the "About" page links to my other addons

## New in 0.36.2

Illustrations drawn from the addon's code with sample data, not screenshots.

| | |
|---|---|
| ![Leatherworking window with a skill-up percentage on each recipe](.github/images/new-skill-up-chances.jpg) | ![Gear to craft page with upgrades, reagent costs and gains](.github/images/new-gear-to-craft.jpg) |
| ![Gold per hour page with loot, total earned and best zones](.github/images/new-gold-per-hour.jpg) | ![Silk Cloth prices by time of day, and a tooltip with a price from the guild](.github/images/new-best-hours-guild-prices.jpg) |
| ![Two item tooltips, one gaining a set bonus and one losing it](.github/images/new-equip-effects-set-bonuses.jpg) |  |

## Install

**The easy way:** get it from [CurseForge](https://www.curseforge.com/wow/addons/pixel-hub-forever). With the CurseForge app, installing takes one click and updates follow.

**By hand:**

1. Close the game.
2. Go to the [Releases](../../releases) page and download `PixelHub-X.zip`, under "Assets". Not "Source code": GitHub adds that one by itself, and the game won't load it as is.
3. Extract the zip into `World of Warcraft/_forever_/Interface/AddOns`. Create the `Interface` and `AddOns` folders if they don't exist yet.
4. You should now see eight new folders in `AddOns`: `PixelHub`, `!PixelHub_Errors` and six others starting with `PixelHub_`. Keep all of them, they work together.
5. Start the game. On the character screen, open "AddOns" and check that Pixel-Hub Forever is ticked.
6. In game, type `/ph`.

**To update:** close the game, delete the eight old folders, then do the same with the new zip. Your settings are stored elsewhere, so you keep them.

**Nothing shows up?** The most common cause is one folder too many, like `AddOns/PixelHub-X/PixelHub`. PixelHub has to sit directly inside `AddOns`.

Want the matching interface too? [Pixel-UI Forever](https://github.com/Vieuxpixels/pixel-ui-forever) installs the same way. Each one works without the other.

I also make [Pixel-Cards Forever](https://github.com/Vieuxpixels/pixel-cards-forever), an album of 425 Warcraft cards to collect while you play.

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
| `/ph talents` | Simulate talents for all nine classes and save a plan per class |
| `/ph crafts` | Cheapest way to level a profession |
| `/ph album` | Gathering album |
| `/ph fishing` | Swap between fishing pole and weapons |
| `/ph books` | Library books |
| `/ph secrets` | Hidden quest chains |
| `/ph loot` | Loot roll history |
| `/ph report` | Your character's report |
| `/ph pvp` | Win rate for each battleground |
| `/ph point 45.2 61.8 Forge` | Get guided to a spot (`/way` works too, if no other addon uses it) |
| `/ph point stop` | Clear those points |
| `/ph graphics` | Graphics settings |
| `/ph errors` | Error log, to copy into a bug report |
| `/ph usage` | Memory and time used by the addon |
| `/ph reset` | Put every window back in its place, then type `/reload` |
| `/ph about` | Version, licence and credits |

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

---

# Pixel-Hub Forever en français

Un seul hub à la place d'une pile d'addons, pour World of Warcraft: Forever (client 1.60.1). Hôtel des ventes, prochains objets, trajets à pied, pêche, courrier, jets de butin et d'autres, en français et en anglais. En jeu, tape `/ph`.

Les images plus haut montrent l'addon en anglais ; sur un client français, tout est en français.

**[Télécharger sur CurseForge](https://www.curseforge.com/wow/addons/pixel-hub-forever)** · **[Voir la vidéo (1 min 38)](https://youtu.be/KBXqB-bRySM)**

## Ce qu'il y a dedans

28 modules, chacun avec son interrupteur. Coupe ceux dont tu ne veux pas, les autres continuent de marcher. Les couleurs suivent ta faction.

- **Quêtes et carte** : trajets à pied avec des billes sur la carte et la minicarte, médaillons sur les ennemis utiles à tes quêtes, livres de bibliothèque, suites de quêtes cachées
- **Récolte** : balises au-dessus des plantes, des filons et des coffres, emplacements sur la carte, album de 76 cases, pêche avec une seule touche
- **Équipement** : cet objet est-il mieux que le mien, et où trouver la prochaine amélioration (quête, marchand, donjon ou enchères)
- **Or** : hôtel des ventes avec l'historique des prix, tri des sacs, chemin le moins cher pour monter un métier
- **Nouveau dans la 0.36.2** : chances de progresser dans la fenêtre des métiers du jeu, équipement à te fabriquer, or par heure, meilleures heures de vente, prix partagés avec ta guilde (éteint par défaut), effets « Équipé : » et bonus d'ensemble comptés dans chaque comparaison
- **Groupe** : historique des jets de butin et podium de fin de donjon
- **Confort** : barre d'infos, tiroir pour les boutons de la minicarte, fenêtres déplaçables, courrier, rangs de sorts, réglages graphiques, journal d'erreurs

## Nouveautés de la 0.36.10

- **Suivi de pêche** — Seul le butin ramassé compte. La prise suivie reste en tête. Après trois lancers ayant rapporté cette espèce dans la zone, le compteur estime le temps qu’il reste à passer la ligne dans l’eau.
- **Objectif de pêche** — Fais un clic droit sur une prise, saisis la quantité et valide avec Entrée. Les prises déjà faites pendant la session comptent. Clique sur le compteur pour arrêter le suivi.
- **Fin de l’appât** — Un son et un message te préviennent 30 secondes avant la fin. Tu peux couper cette alerte dans Pêche.
- **Album** — Survole une vignette de pêche pour voir tes prises par zone, classées par quantité décroissante. Un clic droit affiche la suite ou l’espèce suivante.

- Dans `/ph` → Balises, coche « Couper le son de la balise du bouchon » pour garder les autres alertes sonores pendant la pêche. Cette case est décochée par défaut.
- La balise du bouchon disparaît dès la fin de la pêche, même si le jeu cible encore le flotteur.

## Nouveautés de la 0.36.9

- **Butin et dépeçage** — Correction de la barre de vie vide et du nom en double derrière la balise de butin. Active les barres ennemies pour voir les balises sur les cadavres.
- **Illustrations** — Nouveaux dessins avec couronne dorée et décors de fête. Dans `/ph` → Balises, choisis parmi quatre niveaux d’éclat. L’aperçu montre désormais les variations de luminosité et de largeur du halo.
- **Pêche** — Une case pour les bancs de poissons et les débris flottants, une autre pour ton bouchon. Le dessin indique le type de poisson reconnu. La balise du bouchon apparaît quand WoW fournit une cible d’interaction et une barre d’infos.
- **Contenants** — Le réglage des coffres inclut désormais les tonneaux.

Relance le jeu après la mise à jour pour charger les nouveaux dessins.

## Nouveautés de la 0.36.8

- **Talents** — Tape `/ph talents` pour essayer 28 modèles JcE répartis sur les neuf classes. Ajuste tes points et enregistre un essai par classe sans dépenser les points de ton personnage.
- **Métiers** — Dans **Recettes à apprendre**, coche **Dans cette zone**. Tu vois les recettes qui te manquent chez chaque maître ou marchand du coin. Sélectionne une recette pour lancer le guidage.
- **Secrets** — Un clic droit fait défiler les lieux au bois de la Pénombre, à Féralas et à Hyjal. Dans les Profondeurs de Rochenoire, le guide détaille les sauts depuis le pont.

## Nouveautés de la 0.36.7

- **Métiers** — « Recettes à apprendre » affiche en vert les recettes de ton niveau et en gris celles à venir. Choisis une recette pour voir les maîtres, marchands, quêtes ou créatures connus et tracer le chemin.

## Nouveautés de la 0.36.6

- **Équipement** : l'infobulle d'un objet montre le gain ou la perte en % pour chaque rôle de ta classe, le tien en premier, en rouge quand l'objet n'est pas fait pour ce rôle. Cela marche aussi sur une recette qui fabrique un équipement
- **Équipement** : le druide choisit maintenant entre Farouche (dégâts) et Farouche (tank)
- **Bilan** : nouvel onglet JcJ (`/ph jcj`) avec ton taux de victoire par champ de bataille depuis la création du personnage et, à partir de maintenant, la liste de tes parties
- **Bilan** : une croix retire de « Mes héros » un personnage que tu ne joues plus

## Nouveautés de la 0.36.5

- **Métiers** : les composants demandés depuis « Équipement à fabriquer » sont maintenant achetés aussi chez le marchand qui les vend, une seule fois et seulement ce que tu as demandé. Garde Maj enfoncée en ouvrant le marchand pour ne rien acheter
- **Métiers** : un bouton « Créer » fabrique l'objet directement depuis « Équipement à fabriquer » ou depuis son onglet Fabrication
- **Équipement** : quand une quête propose plusieurs objets au choix, une flèche verte marque celui qui t'améliore le plus et une pièce celui qui se revend le plus cher
- **Barre d'infos** : expérience par heure, temps avant le prochain niveau et bonus de repos restant

## Nouveautés de la 0.36.4

- **Équipement** : quand un meilleur objet est équipé, une courte annonce en haut à gauche de l'écran montre lequel, ce qu'il remplace, le gain en % et les statistiques qui changent. Tu peux la déplacer en mode Édition, la tester ou la couper dans la page Équipement
- **Passage de niveau** : si le jeu n'affiche pas tout de suite ton personnage 3D, il est redemandé

## Nouveautés de la 0.36.3

- **Hôtel des ventes** : six corrections. Une erreur en changeant d'onglet avec un achat en attente, une fenêtre bloquée sur « Recherche... », des filtres ignorés après « Mes prochains objets », un clic de trop qui pouvait redemander un achat, les prix d'un hôtel des ventes neutre mélangés à ceux de ta faction, et un sous-titre par-dessus l'emblème
- **Hôtel des ventes** : le prix de vente que tu as tapé n'est plus remplacé quand les annonces se mettent à jour
- **Métiers** : « Équipement à fabriquer » s'ouvre sur le métier affiché
- **Mes prochains objets** : la liste ne remonte plus toute seule en haut
- L'onglet choisi se voit mieux, et la page « À propos » donne les adresses de mes autres addons

## Nouveautés de la 0.36.2

Illustrations faites à partir du code de l'addon avec des données d'exemple, pas des captures d'écran.

| | |
|---|---|
| ![Fenêtre du travail du cuir avec un pourcentage sur chaque recette](.github/images/new-skill-up-chances-fr.jpg) | ![Page Équipement à fabriquer avec les améliorations, leur coût et leur gain](.github/images/new-gear-to-craft-fr.jpg) |
| ![Page Par heure avec le butin, l'or gagné et les meilleures zones](.github/images/new-gold-per-hour-fr.jpg) | ![Prix de l'étoffe de soie selon l'heure, et infobulle avec un prix venu de la guilde](.github/images/new-best-hours-guild-prices-fr.jpg) |
| ![Deux infobulles d'objets, l'une gagne un bonus d'ensemble, l'autre en perd un](.github/images/new-equip-effects-set-bonuses-fr.jpg) |  |

## Installation

**Le plus simple :** passe par [CurseForge](https://www.curseforge.com/wow/addons/pixel-hub-forever). Avec l'application CurseForge, l'installation se fait en un clic et les mises à jour suivent.

**À la main :**

1. Ferme le jeu.
2. Va sur la page [Releases](../../releases) et télécharge `PixelHub-X.zip`, sous « Assets ». Pas « Source code » : GitHub l'ajoute tout seul, et le jeu ne le charge pas tel quel.
3. Décompresse le zip dans `World of Warcraft/_forever_/Interface/AddOns`. Crée les dossiers `Interface` et `AddOns` s'ils n'existent pas encore.
4. Tu dois voir huit nouveaux dossiers dans `AddOns` : `PixelHub`, `!PixelHub_Errors` et six autres qui commencent par `PixelHub_`. Garde-les tous, ils marchent ensemble.
5. Lance le jeu. Sur l'écran des personnages, ouvre « AddOns » et vérifie que Pixel-Hub Forever est coché.
6. En jeu, tape `/ph`.

**Pour mettre à jour :** ferme le jeu, supprime les huit anciens dossiers, puis fais pareil avec le nouveau zip. Tes réglages sont rangés ailleurs, tu les gardes.

**Rien ne s'affiche ?** Le plus souvent, il y a un dossier de trop, comme `AddOns/PixelHub-X/PixelHub`. PixelHub doit être directement dans `AddOns`.

Tu veux aussi l'interface assortie ? [Pixel-UI Forever](https://github.com/Vieuxpixels/pixel-ui-forever) s'installe de la même façon. Chacun marche sans l'autre.

Je fais aussi [Pixel-Cards Forever](https://github.com/Vieuxpixels/pixel-cards-forever), un album de 425 cartes de Warcraft à collectionner en jouant.

## Commandes du chat

À taper dans le chat. Les noms anglais marchent aussi avec le jeu en français, et inversement.

| Commande | À quoi ça sert |
| --- | --- |
| `/ph` | Ouvrir le hub |
| `/ph hv lin` | Hôtel des ventes, avec ou sans recherche |
| `/ph objets` | Tes prochains objets et où les trouver |
| `/ph stuff` | Chercher mieux que ton équipement dans tes sacs |
| `/ph trouver cuir` | Où trouver une ressource |
| `/ph tri` | Tri des sacs : garder, vendre ou mettre aux enchères |
| `/ph talents` | Simuler les talents des neuf classes et enregistrer un essai par classe |
| `/ph metiers` | Monter un métier au moindre coût |
| `/ph album` | Album de récolte |
| `/ph peche` | Passer de la canne aux armes, et inversement |
| `/ph livres` | Livres de bibliothèque |
| `/ph secrets` | Suites de quêtes cachées |
| `/ph butin` | Historique des jets de butin |
| `/ph bilan` | Bilan de ton personnage |
| `/ph jcj` | Taux de victoire par champ de bataille |
| `/ph point 45.2 61.8 Forge` | Te guider vers un point (`/way` marche aussi, si aucun autre addon ne s'en sert) |
| `/ph point stop` | Effacer ces points |
| `/ph image` | Réglages graphiques |
| `/ph erreurs` | Journal d'erreurs, à copier pour signaler un bug |
| `/ph conso` | Mémoire et temps utilisés par l'addon |
| `/ph reset` | Remettre toutes les fenêtres à leur place, puis tape `/reload` |
| `/ph apropos` | Version, licence et remerciements |

## Quelque chose ne marche pas

Ouvre un [signalement](../../issues/new/choose), en français ou en anglais. Le module Journal d'erreurs du hub permet de copier le texte de l'erreur, ça aide beaucoup.

## Ce que contient le dépôt

| Dossier | À quoi il sert |
| --- | --- |
| `PixelHub` | L'addon lui-même, un fichier par module dans `Modules` |
| `PixelHub_Gear`, `PixelHub_Resources`, `PixelHub_Uses` | D'où viennent les objets et les ressources, et à quoi ils servent, chargés au besoin |
| `PixelHub_Terrain`, `_0`, `_1` | Le moteur de marche et ses cartes, un dossier par continent |
| `!PixelHub_Errors` | Relève les erreurs des addons pour le Journal d'erreurs |

Les commentaires du code sont en français. Pour tester et fabriquer le zip : `pip install lupa`, puis `bash PixelHub/dev/build.sh`.

## Licence et remerciements

GPL-3.0, code et dessins : réutilise-les si tu veux, en gardant les remerciements et la même licence. Si tu publies une version modifiée, donne-lui son propre nom et son propre logo. Pixel-Hub s'appuie sur le travail partagé par d'autres personnes, citées dans le fichier `CREDITS.txt` de chaque dossier. Projet de fan, non officiel, sans lien avec Blizzard Entertainment.
