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
