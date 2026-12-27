#!/usr/bin/env python3
"""Fabrique PixelHub_Resources/Data.lua à partir de ForeverDB (GPL-3.0).
Usage : python3 make_resources.py <dossier AddOns contenant ForeverDB, ForeverDB_Full et ForeverDB_Locales>
Prérequis : pip install lupa"""
import glob, os, re, sys, statistics

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "PixelHub_Resources", "Data.lua")
KEEP_CLASSES = {3, 5, 7}      # gemmes, composants, artisanat ; plus tout ce qui sert ou sort d'une recette
SKIP_MAPS = {1459, 1460, 1461}  # champs de bataille
MIN_DROP, MIN_SKIN, MIN_OBJECT = 50, 300, 100  # en centièmes de pour cent
MOBS, VENDORS, SPOTS = 80, 40, 40

from foreverdb import *

def spots(key, node=False):
    """Points d'apparition par carte, allégés (un seul par case de 1 %)."""
    maps = {m: duo(l) for m, l in pairs(D.spm[key])}
    if node or not maps:
        for m, l in from_world(key).items(): maps[m] = list(zip(l[::2], l[1::2]))
    out = {}
    for m, l in maps.items():
        if m in SKIP_MAPS: continue
        seen, keep = set(), []
        for x, y in l:
            cell = (round(x / 10), round(y / 10))
            if cell not in seen:
                seen.add(cell); keep.append((int(round(x)), int(round(y))))
        if keep:
            # trop de points : on en garde un échantillon régulier
            limit = 100 if node else SPOTS
            step = max(1, len(keep) / limit)
            out[m] = [keep[int(i * step)] for i in range(min(len(keep), limit))]
    return out

def seen(key, item):
    s = D.seen[key]
    s = s and s[item]
    return s[2] if s else None

french = {"items": {}, "npcs": {}, "objects": {}}
def both(kind, key, english, local):
    """Le nom anglais va dans Data.lua, le nom français (s'il est différent) dans Names_frFR.lua."""
    english = clean(english or local)
    if local and clean(local) != english: french[kind][key] = clean(local)
    return english
npcs, objects, items = {}, {}, {}
def add(table, prefix, i):
    if i not in table:
        g = D.gnode[i] if prefix == "o" else None
        table[i] = spots(prefix + str(i), g is not None)
    return bool(table[i])

# Recettes : ce que chacune fabrique, ses composants, et le plan qui l'apprend.
made, taught, reagents = {}, {}, set()
for spell, rec in sorted(pairs(D.recipe)):
    need = [(i, n) for i, n in pairs(rec.re) if D.item[i]]
    if not need: continue
    text = "+".join("%d*%d" % x for x in need)
    product = rec.m if rec.m and D.item[rec.m] else 0
    plans = [i for i in flat(rec.i) if D.item[i]]
    reagents.update(i for i, _ in need)
    if product: made.setdefault(product, []).append("%d/%d/%s/%s/%d" % (rec.s, rec.l or 0, text, "+".join(map(str, plans)), spell))
    for plan in plans: taught.setdefault(plan, []).append("%d/%d/%s/%d" % (rec.s, rec.l or 0, text, product))

# Le premier objet d'un gisement est celui qu'il donne presque toujours, même quand la table des butins l'oublie.
main = {}
for o, g in pairs(D.gnode):
    if g.i and D.obj[o]: main.setdefault(flat(g.i)[0], []).append(o)

for item, r in pairs(D.item):
    # Certains poissons crus se mangent tels quels et sont rangés avec la nourriture (classe 0).
    fish = any(D.gnode[o].k == "f" for o in main.get(item, [])) or any(D.gnode[o] and D.gnode[o].k == "f" for o, _ in duo(F.odrop[item] or D.odrop[item]))
    linked = item in made or item in taught or item in reagents
    if not (r[5] in KEEP_CLASSES or fish and r[5] == 0 or linked) or not r[1] or re.search(r"\b(test|deprecated|old|unused|monster)\b", r[1], re.I): continue
    parts = []
    drops = []
    for npc, c in duo(F.drop[item] or D.drop[item]):
        n = seen("c%d" % npc, item)
        # Une chance relevée sur très peu de dépouilles ne vaut pas grand-chose.
        if n: c = c * n / (n + 8)
        elif c >= 9000: c = c * 0.3
        if c >= (10 if r[5] == 9 else MIN_DROP) and D.npc[npc] and add(npcs, "c", npc): drops.append((npc, c))
    skins = duo(D.skin[item])
    if skins:
        middle = statistics.median([c for _, c in skins])
        kept = []
        for npc, c in skins:
            n = seen("c%d" % npc, item) or 6
            c = (c * n + middle * 8) / (n + 8)
            if c >= MIN_SKIN and D.npc[npc] and add(npcs, "c", npc): kept.append((npc, c))
        skins = kept
    nodes = [(o, c) for o, c in duo(F.odrop[item] or D.odrop[item]) if c >= MIN_OBJECT and D.obj[o] and add(objects, "o", o)]
    nodes += [(o, 8500) for o in main.get(item, []) if o not in dict(nodes) and add(objects, "o", o)]
    vendors = [(v, 0) for v in flat(D.vend[item]) if D.npc[v] and add(npcs, "c", v)]
    for letter, rows, limit in (("K", skins, MOBS * 2), ("D", drops, MOBS), ("O", nodes, 40), ("V", vendors, VENDORS)):
        rows = sorted(rows, key=lambda x: -x[1])[:limit]
        if rows: parts.append(letter + ":" + ",".join("%d=%d" % (i, round(c / 10)) if letter != "V" else str(i) for i, c in rows))
    if item in made: parts.append("F:" + ",".join(made[item]))
    if item in taught: parts.append("A:" + ",".join(taught[item]))
    if parts or item in reagents:
        items[item] = "|".join(["%s;%d;%d" % (both("items", item, r[1], FR.item[item]), r[5], r[6] or 0)] + parts)

used_n, used_o = set(), set()
for s in items.values():
    for part in s.split("|")[1:]:
        if part[0] in "FA": continue
        (used_o if part[0] == "O" else used_n).update(int(x.split("=")[0]) for x in part[2:].split(","))

def places(maps):
    return "".join("|%d:%s" % (m, ",".join("%d,%d" % p for p in l)) for m, l in sorted(maps.items()))

with open(OUT, "w", encoding="utf8") as f:
    w = f.write
    w("-- Fabriqué par PixelHub/dev/make_resources.py : ne pas modifier à la main.\n")
    w("-- Données : ForeverDB du %s (GPL-3.0), voir CREDITS.txt.\n" % D.meta.build)
    w("-- items : nom;classe;sous-classe|K dépeçage, D butin, O gisement (id=chance en pour mille)|V marchands\n")
    w("--         |F fabriqué, A plan qui apprend : métier/compétence/id*nombre+.../plans/sort (F) ou objet fabriqué (A)\n")
    w("-- npcs : nom;niveau min;max;rang;camp ami|carte:x,y,... (en millièmes)   objects : nom;genre;compétence|carte:...\n")
    w("PixelHubResources = { build = \"%s\", items = {}, npcs = {}, objects = {}, prices = {} }\nlocal t = PixelHubResources.items\n" % D.meta.build)
    for i in sorted(items): w('t[%d]="%s"\n' % (i, items[i]))
    # Une fonction Lua ne peut pas contenir plus de 262143 constantes, on reste très en dessous.
    w("t = PixelHubResources.npcs\n")
    for i in sorted(used_n):
        r = D.npc[i]
        w('t[%d]="%s;%d;%d;%d;%s%s"\n' % (i, both("npcs", i, r[1], FR.npc[i]), level(r[3]), level(r[4] or r[3]), r[5] or 0, D.nfac[i] or "", places(npcs[i])))
    w("t = PixelHubResources.objects\n")
    for i in sorted(used_o):
        g = D.gnode[i]
        w('t[%d]="%s;%s;%d%s"\n' % (i, both("objects", i, D.obj[i][1], FR.obj[i]), g.k if g else "c", (g.sk or 0) if g else 0, places(objects[i])))
with open(OUT, "a", encoding="utf8") as f:
    # Prix chez les marchands, à l'unité : achat (0 si aucun marchand ne le vend sans limite) et revente.
    f.write("t = PixelHubResources.prices\n")
    for i, p in sorted(pairs(D.iprice)):
        if not D.item[i]: continue
        free = any(not (D.vlim[i] and D.vlim[i][v]) for v in flat(D.vend[i]))
        f.write('t[%d]="%d;%d"\n' % (i, p[1] or 0 if free else 0, p[2] or 0))
with open(os.path.join(os.path.dirname(OUT), "Names_frFR.lua"), "w", encoding="utf8") as f:
    f.write("-- Noms français (ForeverDB, GPL-3.0). Fabriqué par PixelHub/dev/make_resources.py : ne pas modifier à la main.\n")
    f.write('if GetLocale() ~= "frFR" then return end\nlocal t = {}\nPixelHubResources.names = { items = t }\n')
    for kind in ("items", "npcs", "objects"):
        if kind != "items": f.write("t = {}\nPixelHubResources.names.%s = t\n" % kind)
        for k in sorted(french[kind]): f.write('t[%d]="%s"\n' % (k, french[kind][k]))
    f.write("""for kind, names in pairs(PixelHubResources.names) do
	local data = PixelHubResources[kind]
	for id, name in pairs(names) do data[id] = name .. data[id]:match("^[^;]*(.*)$") end
end
PixelHubResources.names = nil
""")
print("%d ressources, %d créatures et marchands, %d gisements et coffres, %d Ko" % (len(items), len(used_n), len(used_o), os.path.getsize(OUT) // 1024))
