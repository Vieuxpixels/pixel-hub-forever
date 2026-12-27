#!/usr/bin/env python3
"""Fabrique PixelHub_Gear/Data.lua : où trouver chaque arme et armure. Les statistiques viennent du jeu lui-même, à l'affichage.
Usage : python3 make_gear.py <dossier AddOns contenant ForeverDB et ForeverDB_Locales> <data/foreverdb/item-sources.json de sam-dumont/wow-mcp> <assets/database/db.json de wowsims/forever>
Sources : ForeverDB (addon CurseForge, GPL-3.0) pour objets, quêtes, marchands, créatures et positions ;
ForeverDB.net (GPL-3.0, « Data from ForeverDB.net (https://foreverdb.net) ») pour les boss et les réputations ;
WoWSims Forever (MIT) pour le niveau des objets dont la fiche est incomplète."""
import json, os, re, sys
from foreverdb import *
SITE, WOWSIMS = sys.argv[2:4]
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "PixelHub_Gear", "Data.lua")
F = F or lua.eval("{drop={}}")
site = json.load(open(SITE, encoding="utf8"))
sims = {x["id"]: x for x in json.load(open(WOWSIMS, encoding="utf8"))["items"]}
SKIP_MAPS = {1459, 1460, 1461}

french = {"npc": {}, "boss": {}}
def both(kind, key, english, local):
    """Le nom anglais va dans Data.lua, le nom français (s'il est différent) dans Names_frFR.lua."""
    english = clean(english or local or "?")
    if local and clean(local) != english: french[kind][key] = clean(local)
    return english

npcs = {}
def place(key, limit=14):
    """Points d'apparition, un par case de 3 %, échantillonnés."""
    out = {}
    maps = {m: duo(l) for m, l in pairs(D.spm[key])} or {m: list(zip(l[::2], l[1::2])) for m, l in from_world(key).items()}
    for m, l in maps.items():
        if m in SKIP_MAPS: continue
        seen, keep = set(), []
        for x, y in l:
            cell = (round(x / 30), round(y / 30))
            if cell not in seen: seen.add(cell); keep.append((int(round(x)), int(round(y))))
        step = max(1, len(keep) / limit)
        if keep: out[m] = [keep[int(i * step)] for i in range(min(len(keep), limit))]
    return out
def door(key):
    """Personnage qui se tient dans un donjon : l'entrée de ce donjon."""
    for c, *_ in world(key):
        i = site["instances"].get(str(c))
        if i and i.get("map"): return {i["map"]: [(int(round(i["x"] * 10)), int(round(i["y"] * 10)))]}
    return {}
def add(key):
    if key not in npcs:
        i = int(key[1:])
        if key[0] == "c":
            r = D.npc[i]
            npcs[key] = r and (both("npc", key, r[1], FR.npc[i]), level(r[3]), level(r[4] or r[3]), r[5] or 0, D.nfac[i] or "", place(key))
        else:
            r = D.obj[i]
            npcs[key] = r and (both("npc", key, r[1], FR.obj[i]), 0, 0, 0, "", place(key))
    return npcs[key]

quests = {}
def gone(q): # x, n, u : retirée, inconnue du jeu ou réservée (d'après ForeverDB)
    return not D.quest[q] or D.qgone[q] or D.qnoclient[q] or re.search(r"[xnu]", D.qflag[q] or "")
def quest(q):
    if q in quests: return quests[q]
    r, flags = D.quest[q], D.qflag[q] or ""
    quests[q] = None
    if gone(q): return
    start = [k for k in flat(D.qg[q]) if k[0] in "co" and add(k)]
    if not start: return
    x = D.qx[q]
    classes = int(x[2] or 0) if x and not hasattr(x[2] or 0, "items") else 0
    before = [p for p in flat(x[3]) if isinstance(p, int) and not gone(p)] if x and hasattr(x[3], "items") else []
    side = "A" if "A" in flags else "H" if "H" in flags else ""
    camps = {npcs[k][4] for k in start}
    if not side and len(camps) == 1 and camps <= {"A", "H"}: side = camps.pop()
    quests[q] = (clean(re.sub(r" \(\d+\).*$", "", r[1])), r[2] if (r[2] or 0) > 0 else r[3] or 0, r[3] or 0, side, classes, before[:4], start[:3], "e" in flags)
    return quests[q]

made = {}
for spell, rec in D.recipe.items():
    if rec.m and rec.s: made.setdefault(rec.m, (rec.s, rec.l or 0))
FACTION = {"Friendly": 5, "Honored": 6, "Revered": 7, "Exalted": 8}

items, instances, dropped, blank = {}, {}, 0, 0
for i, r in D.item.items():
    if r[5] not in (2, 4) or not r[7] or r[7] in (4, 19) or not r[1] or (r[2] or 0) > 5: continue   # ni chemise, ni tabard
    if re.search(r"\b(test|deprecated|unused|monster|old|npc|qa)\b", r[1], re.I): continue
    parts = []
    q = [k for k in flat(D.rew[i]) if quest(k)]
    if q: parts.append("Q:" + ",".join(map(str, sorted(q, key=lambda k: quests[k][2])[:6])))
    price = D.iprice[i][1] if D.iprice[i] is not None else 0
    v = [n for n in flat(D.vend[i]) if add("c%d" % n) and npcs["c%d" % n][5]]
    if v and price: parts.append("V%d:" % price + ",".join(map(str, v[:40])))
    d = []
    for n, c in duo(F.drop[i] or D.drop[i]):
        seen = D.seen["c%d" % n]; seen = seen and seen[i]; k = seen[2] if seen else None
        if k: c = c * k / (k + 8)            # peu de dépouilles relevées : chance peu sûre
        elif c >= 9000: c = c * .3
        if c >= 200 and add("c%d" % n) and npcs["c%d" % n][5]: d.append((n, c))
    if d: parts.append("D:" + ",".join("%d=%d" % (n, round(c / 10)) for n, c in sorted(d, key=lambda e: -e[1])[:12]))
    s = site["items"].get(str(i))
    boss, rep = [], None
    for e in (s["sources"] if s else []):
        if e["kind"] == "drop" and str(e["instance"]) in site["instances"]:
            pct = e.get("pct") or 0
            if e.get("kills"): pct = pct * e["kills"] / (e["kills"] + 8)
            n = e.get("npc")
            name = clean((D.npc[n][1] if n and D.npc[n] else None) or e["boss"]).replace(",", "")
            if n and FR.npc[n] and clean(FR.npc[n]) != name: french["boss"][name] = clean(FR.npc[n])
            boss.append((pct, e["instance"], name, D.npc[n][4] or 0 if n and D.npc[n] else 0, e["raid"]))
        elif e["kind"] == "reputation" and e["standing"] in FACTION and not rep:
            rep = "R:%d=%d" % (e["faction"], FACTION[e["standing"]])
    if boss:
        boss.sort(reverse=True)
        for _, inst, *_ in boss: instances[inst] = site["instances"][str(inst)]
        parts.append("B:" + ",".join("%d=%d=%s=%d" % (a, round(p * 10), n, l) for p, a, n, l, _ in boss[:5]))
    if i in made: parts.append("F:%d/%d" % made[i])
    if rep: parts.append(rep)
    # Vert ou mieux sans provenance connue : gardé pour l'hôtel des ventes.
    if not parts and (r[2] or 0) < 2: dropped += 1; continue
    mask = r[9] if r[9] and r[9] > 0 and r[9] < 32767 else 0
    # Fiche incomplète : WoWSims, sinon l'écart habituel de 5 entre niveau requis et niveau d'objet.
    need, power, sim = r[3] or 0, r[4] or 0, sims.get(i) or {}
    if not power:
        need = need or sim.get("reqLvl") or 0
        power = (sim.get("scalingOptions") or {}).get("0", {}).get("ilvl") or (need and need + 5)
        if not power: blank += 1; continue
    items[i] = ";".join(str(x) for x in (need, power, r[2] or sim.get("quality") or 0, mask)) + "".join("|" + p for p in parts)

used = set()
for s in items.values():
    for p in s.split("|")[1:]:
        if p[0] in "VD": used.update("c" + x.split("=")[0] for x in p.split(":", 1)[1].split(","))
        if p[0] == "Q":
            for q in p[2:].split(","): used.update(quests[int(q)][6])
os.makedirs(os.path.dirname(OUT), exist_ok=True)
def spots(maps): return "".join("|%d:%s" % (m, ",".join("%d,%d" % p for p in l)) for m, l in sorted(maps.items()))
with open(OUT, "w", encoding="utf8") as f:
    w = f.write
    w("""-- Fabriqué par PixelHub/dev/make_gear.py : ne pas modifier à la main.
-- Données : ForeverDB du %s (GPL-3.0) ; Data from ForeverDB.net (https://foreverdb.net), build %s (GPL-3.0). Voir CREDITS.txt.
-- items : niveau requis;niveau d'objet;qualité;classes|Q:quêtes|V<prix>:marchands|D:créature=chance en pour mille
--         |B:donjon=chance=boss=niveau|F:métier/compétence|R:faction=rang
-- npcs (c : créature, o : objet) : nom;niveau min;max;rang;camp ami|carte:x,y,... (en millièmes)
-- quests : titre;niveau;niveau requis;camp;classes;quêtes d'avant;qui la donne;événement   instances : carte;x;y;r (raid)
PixelHubGear = { build = "%s", items = {}, npcs = {}, quests = {}, instances = {} }
local t = PixelHubGear.items
""" % (D.meta.build, site["source"]["build"], D.meta.build))
    for i in sorted(items): w('t[%d]="%s"\n' % (i, items[i]))
    w("t = PixelHubGear.npcs\n")
    for k in sorted(used):
        n = npcs[k]; n = n[:5] + (n[5] or door(k),); w('t["%s"]="%s;%d;%d;%d;%s%s"\n' % (k, n[0], n[1], n[2], n[3], n[4], spots(n[5])))
    w("t = PixelHubGear.quests\n")
    for q, r in sorted((q, r) for q, r in quests.items() if r):
        w('t[%d]="%s;%d;%d;%s;%d;%s;%s;%s"\n' % (q, r[0], r[1], r[2], r[3], r[4], ",".join(map(str, r[5])), ",".join(r[6]), "e" if r[7] else ""))
    w("t = PixelHubGear.instances\n")
    for a, r in sorted(instances.items()):
        w('t[%d]="%d;%.4f;%.4f;%s"\n' % (a, r.get("map") or 0, (r.get("x") or 0) / 100, (r.get("y") or 0) / 100, "r" if r["kind"] == "raid" else ""))
with open(os.path.join(os.path.dirname(OUT), "Names_frFR.lua"), "w", encoding="utf8") as f:
    f.write("-- Noms français (ForeverDB, GPL-3.0). Fabriqué par PixelHub/dev/make_gear.py : ne pas modifier à la main.\n")
    f.write('if GetLocale() ~= "frFR" then return end\nlocal t = {}\n')
    for k in sorted(k for k in french["npc"] if k in used): f.write('t["%s"]="%s"\n' % (k, french["npc"][k]))
    f.write('for key, name in pairs(t) do PixelHubGear.npcs[key] = name .. PixelHubGear.npcs[key]:match("^[^;]*(.*)$") end\n')
    f.write("t = {}\nPixelHubGear.bosses = t\n")
    for k in sorted(french["boss"]): f.write('t["%s"]="%s"\n' % (k, french["boss"][k]))
import collections
print(len(items), "objets,", len(used), "créatures et marchands,", sum(1 for r in quests.values() if r), "quêtes,", len(instances), "donjons,", os.path.getsize(OUT) // 1024, "Ko ;", dropped, "sans provenance et", blank, "sans niveau écartés")
print(collections.Counter(p[0] for s in items.values() for p in s.split("|")[1:]), sum("|" not in s for s in items.values()), "seulement à l'hôtel des ventes")
low = [s for s in items.values() if 5 <= int(s.split(";")[0]) <= 11]; print(len(low), "entre 5 et 11 dont avec provenance", sum("|" in s for s in low))
