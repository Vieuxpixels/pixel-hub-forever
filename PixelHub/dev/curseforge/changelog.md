## 0.36.6

A /reload is enough if you are updating from 0.36.5.

New:

- Gear: item tooltips now show the gain or loss in percent for every role of your class, yours first: damage, tank and healing. The other roles can be turned off on the Gear page
- Gear: druids now have two Feral roles, damage (cat) and tank (bear), each with its own stat values. Pick yours on the Gear page
- Gear: an item whose stats are not for a role now shows a red negative percent for that role, however weak the item you wear is. The number is how much less it is worth than the same item with the right stats. Such items are no longer suggested or equipped automatically
- Gear: with an empty slot, the tooltip gives the gain over all your gear
- Report: new PvP tab (/ph pvp). Win rate, matches, killing blows, honorable kills, deaths and objectives for Warsong Gulch, Arathi Basin, Alterac Valley and the Darkspear Islands, since your character was created. From now on every match is also listed with its result, honor, duration and, when the game lets addons read them, its scores, with filters by battleground and period, your current streak and your records. For one character or all of them
- Report: a cross at the end of each line of "My heroes" removes a character you no longer play. Click it twice to confirm. A character that still exists comes back the next time you log in with it

Fixed:

- Gear: nothing was shown when hovering a recipe that makes a piece of gear, for example at a profession trainer

## 0.36.5

A /reload is enough if you are updating from 0.36.4.

New:

- Professions: reagents you ask for from "Gear to craft" or from an item's Crafting tab are now also bought from vendors. Talk to a vendor who sells them, or click while the vendor window is open. Only what you asked for is bought, once, and only with gold. Hold Shift when opening the vendor to skip it, or turn it off on the Auction house page
- Professions: a "Create" button on "Gear to craft" and on the Crafting tab makes the item from there when you know the recipe and have the reagents. If the profession window is closed, the first click opens it
- Gear: when a quest lets you choose between several items, a green arrow marks the biggest upgrade for your specialization and a coin marks the one vendors pay the most for. Shown in the quest giver's window and in the quest log. The choice stays yours, and it can be turned off on the Gear page
- Info bar: experience per hour over the last half hour, time to the next level and rested bonus left. Each one can be turned off on the Info bar page, and they hide at the maximum level

Fixed:

- Auction house: the quantity suggested for an item on your shopping list no longer counts what you already have
- Resources: long item names no longer run under the faction emblem

## 0.36.4

A /reload is enough if you are updating from 0.36.3.

New:

- Gear: when a better item is equipped, a short on-screen announcement now shows which one, what it replaces, the gain in percent and the stats that change. It can be moved in Edit Mode, previewed or turned off on the Gear page

Fixed:

- Level up: if the game does not show your 3D character right away, it is now asked for again

## 0.36.3

A /reload is enough if you are updating from 0.36.2.

Fixed:

- Auction house: switching between the "Make gold" buttons while a purchase was waiting for confirmation caused an error on every click
- Auction house: closing the window during a search left it stuck on "Searching..."
- Auction house: your level and "usable" filters could be ignored after a search opened from "My next items"
- Auction house: an extra click while a purchase was being sent could ask for it again
- Auction house: closing a neutral auction house during a scan could mix its prices with your faction's
- Auction house: the subtitle no longer runs over the faction emblem
- My next items: the list no longer jumps back to the top when prices or your gear change

Changed:

- Auction house: a selling price you typed is no longer replaced when the listings refresh
- Professions: "Gear to craft" now always opens on the profession you have open
- The selected tab is easier to spot
- About page: links to my other addons

## 0.36.2

Close the game completely before updating: this version adds new files, a /reload is not enough.

New:

- Professions: every recipe in the game's own window now shows its skill-up chance. Hover one for its reagent cost and the price of a point
- Professions: new "Gear to craft" page. What your professions can make for you to wear, slot by slot, compared with what you have on, with the missing reagents one click away from your shopping list
- Auction house: gold per hour. Start a session before you go out, it counts the gold and loot you pick up and remembers your best zones
- Auction house: best hours to sell. After a few days of scans, each item shows when its price is usually higher
- Auction house: share prices with your guild. Off by default. It only sends item numbers, prices, quantities and the time of the scan, and only members who turned it on use them
- Gear: "Equip:" effects written in points (attack power, spell power, mana regeneration...) and set bonuses now count in every comparison, including the set bonus you would gain or lose

Data:

- Fresh data from ForeverDB (2026.12.27.348) for Resources, Items, Bag sorting and Professions: drop chances, spawn points, vendors and recipes
- Items: boss loot updated from ForeverDB.net, with five more dungeons and raids, including Krol'dok Stronghold and Alcaz Prison. Some items that were listed under a boss from Classic data no longer are

Fixed:

- Gear: about fifty items were getting a bonus they don't have, like "reduces the hit chance of Fear effects against you" counted as hit
- Professions: your race's skill bonus now counts in recipe difficulty

This is a beta: all of it passes my tests outside the game, but I haven't played with it yet. If a percentage or a comparison looks wrong, tell me the item or the recipe, your class and your level.

## 0.36.1

- The faction emblem in the hub and the windows was blurry, it is sharp now

## 0.36.0

- New module, Bag sorting: every item gets an answer (keep, sell to a merchant, sell at the auction house, throw away) and the reason, in the tooltip and in a window. It looks at your quests, professions, gear and auction prices. Selling takes one click at a merchant, 12 items at a time so you can buy everything back. Nothing is ever destroyed for you, and when it isn't sure it says so
- New module, Secrets: the sleeping bag, Mason's treasure, the Traveler's Symbols and Eluvi'tor, step by step, with guidance. Steps you have already done check themselves
- New module, Professions: the cheapest way to level a crafting profession, with how many of each recipe, the cost, and the missing reagents sent to your shopping list. Click a recipe to see what it needs. Open the profession once so it knows your recipes
- If you use Keep or Toss, Forever Secrets or SkillUp Forever, the matching module stays paused until you turn them off

Fixed:

- Fishing did nothing but throw an error when your pole was in your bags, on French clients
- Gear: crit, hit, haste and similar bonuses written on items were not counted on French clients
- Loot: short winner messages ("Name (Need - 54) won") now give the right name and roll

Still needs more real use: bag sorting on high-level characters (tell me if an answer looks wrong), a few Secrets steps I could not check, and dungeon loot rolls.

## 0.35.0

- New module, Quest targets: a medallion next to the health bar of every enemy your quests need. A sword means kill it, a pouch means loot it, and the number is how many you have left. Three styles, three sizes
- New module, Beacons: a glowing drawing above the nearest herb, vein, chest, skinnable beast, mailbox or quest object, colored by how likely the skill-up is. 82 drawings, one for each herb and each kind of vein
- The frame around it follows your character's race (8 races), or the holiday of the moment (8 holidays), or the one you pick. Pointer, drawing style, size and height can be changed too
- Herb, ore and fishing spots on the map and the minimap
- New module, Gathering album: a collection of herbs, ore, leather, fish and treasures to complete, with totals, zones, and what your session is worth per hour. If you use FallenGlow, keep it on for one login and your counts come along
- Walking routes show up much faster: a rough line on the map right away, the first real stretch right after, and the rest gets worked out while you run
- Routes can now include a boat, a zeppelin, the Deeprun Tram or a Thunder Bluff lift, when your target is on another continent or when it beats walking
- Dungeon quests lead you to the dungeon entrance, and quests the game gives no location for are looked up in ForeverDB
- Large windows now have an outline in your faction's color (or in the theme you picked)

Still needs more real use: boat and zeppelin trips, dungeon loot rolls and the podium. If a route sends you to the wrong place, tell me the quest and where you were standing.

## 0.34.2

- Walking routes: clicking a quest now switches the route to it right away. Before, a route started from the Items, Books or Resources window stayed in front of every quest
- No more straight line of beads through a mountain when no walking route exists: only the arrow stays, and it says "as the crow flies"
- You are told when a route stops before the target, or when the target is on another continent
- Minimap beads now start at your arrow instead of running beside it
- Items: a quest giver who can stand in two places is now looked for where your current quests send you

## 0.34.0 (first public beta)

First version outside my own PC, so expect a few rough edges.

- 21 modules, each with its own switch
- English and French, picked from your client. You can force either one in Appearance
- Anything that acts on its own (repairs, selling grays, action bar ranks, automatic scans) starts switched off
- About page with credits
- Walking route data now loads per continent, and only when you ask for a route

Known limits: tested on a level 9 Horde paladin and a level 22 Alliance shaman, not on other classes or at high level. Dungeon loot rolls and the podium need more real runs.
