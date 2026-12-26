#!/usr/bin/env python3
"""Fabrique PixelHub_Uses/Data.lua : à quoi sert chaque objet (quêtes et métiers), pour le module Tri des sacs.
Usage : python3 make_uses.py <dossier AddOns contenant ForeverDB, ForeverDB_Full et ForeverDB_Locales>
Source : ForeverDB (addon CurseForge, GPL-3.0). Prérequis : pip install lupa"""
import os, re
from foreverdb import *

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "PixelHub_Uses", "Data.lua")

CRAFTS = {129, 164, 165, 171, 185, 186, 197, 202, 333}
def gone(q): # x, n, u : retirée, inconnue du jeu ou réservée (d'après ForeverDB)
    return not D.quest[q] or D.qgone[q] or D.qnoclient[q] or bool(re.search(r"[xnu]", D.qflag[q] or ""))
def title(s): return clean(re.sub(r" \(\d+\).*$", "", s))

quests, french = {}, {}
def quest(q):
    if q in quests: return
    r, x, flags = D.quest[q], D.qx[q], D.qflag[q] or ""
    skill = flat(x[14]) if x is not None and hasattr(x[14], "items") else []
    classes = int(x[2] or 0) if x is not None and not hasattr(x[2] or 0, "items") else 0
    side = "A" if "A" in flags and "H" not in flags else "H" if "H" in flags and "A" not in flags else ""
    quests[q] = "%s;%d;%d;%s;%d;%s%s;%s" % (title(r[1]), max(r[2] or 0, 0) or r[3] or 0, r[3] or 0, side, classes, "p" if "p" in flags else "", "e" if "e" in flags else "",
        "%d/%d" % tuple(skill[:2]) if len(skill) >= 2 else "")
    if FR.quest[q] and title(FR.quest[q]) != title(r[1]): french[q] = title(FR.quest[q])

needed, dead, starts, crafts = {}, set(), {}, {}
for q, x in pairs(D.qx):
    for i in set(flat(x[10])):
        if gone(q): dead.add(i)
        else: needed.setdefault(i, []).append(q)
for i, q in pairs(D.start):
    if gone(q): dead.add(i)
    else: starts[i] = q
for spell, r in pairs(D.recipe):
    if not r.s: continue
    learn = r.l or 0
    for i, _ in pairs(r.re):
        c = crafts.setdefault(i, {}).setdefault(r.s, [learn, 0, 0])
        c[0], c[1], c[2] = min(c[0], learn), max(c[1], r.r or learn + 100), c[2] + 1

# Recettes pour monter un métier : celles d'un maître (avec le prix de la leçon) et celles d'un plan.
fees = {}
for npc, t in pairs(D.trainer):
    for spell, v in pairs(t.s):
        if v[1] and (spell not in fees or v[1] < fees[spell]): fees[spell] = v[1]
recipes = {}
for spell, r in sorted(pairs(D.recipe)):
    need = [(i, n) for i, n in sorted(pairs(r.re)) if D.item[i]]
    if not (r.s in CRAFTS and need and r.y and r.r and r.r > r.y) or len(need) < len(pairs(r.re)): continue
    taught = spell in fees or bool(flat(r.t)) or (r.l or 0) <= 1 and r.y <= 90 and not flat(r.i) and spell < 1000000 # les premières recettes de Classic viennent avec le métier ; celles de Forever sans source connue : non
    learn = r.l if (r.l or 0) > 1 or r.y <= 90 else r.y       # une compétence inconnue vaut 1 dans les données du jeu
    recipes.setdefault(r.s, []).append("%d/%d/%d/%d/%d/%s/%s" % (spell, r.m if r.m and D.item[r.m] else 0, learn or 1, r.y, r.r, fees.get(spell, 0) if taught else "", "+".join("%d*%d" % x for x in need)))

items = {}
for i in sorted(set(needed) | set(starts) | set(crafts)):
    if not D.item[i]: continue
    parts = []
    if i in needed: parts.append("q:" + ",".join(map(str, sorted(needed[i]))))
    if i in starts: parts.append("s:%d" % starts[i])
    if i in crafts: parts.append("r:" + ",".join("%d/%d/%d/%d" % (s, *c) for s, c in sorted(crafts[i].items())))
    for q in needed.get(i, []) + ([starts[i]] if i in starts else []): quest(q)
    items[i] = "|".join(parts)
# Objets de quête dont toutes les quêtes ont disparu du jeu : ils ne servent plus à rien.
lost = sorted(i for i in dead if i not in items and D.item[i] and D.item[i][5] == 12)

os.makedirs(os.path.dirname(OUT), exist_ok=True)
with open(OUT, "w", encoding="utf8") as f:
    f.write("""-- Fabriqué par PixelHub/dev/make_uses.py : ne pas modifier à la main.
-- Données : ForeverDB du %s (GPL-3.0), voir PixelHub/CREDITS.txt.
-- items : q quêtes qui le demandent | s quête qu'il commence | r métier/compétence la plus basse/dernière compétence utile/nombre de recettes
-- quests : titre;niveau;niveau requis;camp;classes;p répétable, e événement;métier/compétence   lost : leur quête n'existe plus
-- recipes : par métier, sort/objet fabriqué/compétence pour l'apprendre/jaune/gris/prix de la leçon (vide : plan)/composants
PixelHubUses = { build = "%s", items = {}, quests = {}, lost = {}, recipes = {} }
local t = PixelHubUses.items
""" % (D.meta.build, D.meta.build))
    for i, s in items.items(): f.write('t[%d]="%s"\n' % (i, s))
    f.write("t = PixelHubUses.quests\n")
    for q in sorted(quests): f.write('t[%d]="%s"\n' % (q, quests[q]))
    f.write("t = PixelHubUses.lost\nfor id in ([[%s]]):gmatch(\"%%d+\") do t[tonumber(id)] = true end\n" % " ".join(map(str, lost)))
    f.write("t = PixelHubUses.recipes\n")
    for line in sorted(recipes): f.write('t[%d]="%s"\n' % (line, ";".join(recipes[line])))
with open(os.path.join(os.path.dirname(OUT), "Names_frFR.lua"), "w", encoding="utf8") as f:
    f.write("-- Titres français (ForeverDB, GPL-3.0). Fabriqué par PixelHub/dev/make_uses.py : ne pas modifier à la main.\n")
    f.write('if GetLocale() ~= "frFR" then return end\nlocal t = {}\n')
    for q in sorted(french): f.write('t[%d]="%s"\n' % (q, french[q]))
    f.write('for id, name in pairs(t) do PixelHubUses.quests[id] = name .. PixelHubUses.quests[id]:match("^[^;]*(.*)$") end\n')
print(len(items), "objets,", len(quests), "quêtes,", len(lost), "sans quête,", sum(map(len, recipes.values())), "recettes")
