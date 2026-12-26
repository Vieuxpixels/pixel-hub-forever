#!/usr/bin/env python3
"""Contrôle PixelHub_Gear/Data.lua, PixelHub_Resources/Data.lua et GearWeights.lua. Lancé par build.sh : une donnée incohérente bloque le zip."""
import os, re, sys
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
bad = {}
def no(rule, *what): bad.setdefault(rule, []).append(" ".join(map(str, what)))
def tables(name, var):
    out = {}
    text = open(os.path.join(ROOT, name, "Data.lua"), encoding="utf8").read()
    for part in re.split(r"(?:^|\n)(?:local )?t = " + var + r"\.", text)[1:]:
        out[part.split("\n", 1)[0].strip()] = dict(re.findall(r'^t\["?(\w+)"?\]="(.*)"$', part, re.M))
    return out
def spots(where, key, maps):
    for m in maps:
        x = re.fullmatch(r"(\d+):((?:\d+,\d+,?)+)", m)
        if not x: no("position illisible", where, key, m[:40]); continue
        if not 1400 <= int(x[1]) <= 3000: no("carte inconnue", where, key, x[1])
        if any(int(v) > 1000 for v in re.findall(r"\d+", x[2])): no("position hors de la carte", where, key, m[:40])
def creature(where, key, raw):
    head, *maps = raw.split("|")
    h = head.split(";")
    if len(h) != 5 or not h[0] or h[0] == "?": no("personnage illisible", where, key, head); return (0, 0)
    if not all(re.fullmatch(r"\d+", v) for v in h[1:4]): no("niveau illisible", where, key, head); return (0, 0)
    if not int(h[1]) <= int(h[2]) <= 63: no("niveau impossible", where, key, head)
    spots(where, key, maps)
    return int(h[1]), int(h[2])

g = tables("PixelHub_Gear", "PixelHubGear")
people = {k: creature("objets", k, v) for k, v in g["npcs"].items()}
for q, raw in g["quests"].items():
    h = raw.split(";")
    if len(h) != 8: no("quête illisible", q, raw); continue
    if not h[1].isdigit() or not h[2].isdigit() or int(h[1]) < 1 or int(h[1]) > 63 or int(h[2]) > 60: no("niveau de quête impossible", q, raw)
    if h[3] not in ("", "A", "H"): no("camp inconnu", q, raw)
    for k in h[6].split(","):
        if k not in g["npcs"]: no("donneur de quête absent", q, k)
lost = sum(all("|" not in g["npcs"].get(k, "") for k in raw.split(";")[6].split(",")) for raw in g["quests"].values())
if lost > 30: no("trop de quêtes sans lieu", lost)
for i, raw in g["instances"].items():
    if not re.fullmatch(r"\d+;[\d.]+;[\d.]+;r?", raw): no("donjon illisible", i, raw)
SHAPES = {"Q": r"\d+", "V": r"\d+", "D": r"\d+=\d+", "B": r"\d+=\d+=[^=,|;]*=\d+", "F": r"\d+/\d+", "R": r"\d+=[5-8]"}
for i, raw in g["items"].items():
    head, *parts = raw.split("|")
    if not re.fullmatch(r"\d+;\d+;[0-5];\d+", head): no("objet illisible", i, head); continue
    need, power = map(int, head.split(";")[:2])
    if power < 1: no("objet sans niveau", i, raw[:60])
    if need > 63 or power > 100: no("niveau d'objet impossible", i, head)
    for p in parts:
        kind, body = p[0], p.split(":", 1)[1]
        if kind not in SHAPES or not all(re.fullmatch(SHAPES[kind], e) for e in body.split(",")): no("provenance illisible", i, p[:80]); continue
        for e in body.split(","):
            n = e.split("=")[0]
            if kind == "Q" and n not in g["quests"]: no("quête absente", i, n)
            if kind in "VD" and "c" + n not in people: no("personnage absent", i, n)
            elif kind in "VD" and "|" not in g["npcs"]["c" + n]: no("personnage sans lieu", i, n)
            if kind == "D" and people.get("c" + n, (1, 1))[1] < 1: no("créature sans niveau", i, n)
            if kind == "B" and n not in g["instances"]: no("donjon absent", i, n)

r = tables("PixelHub_Resources", "PixelHubResources")
for k, v in r["npcs"].items(): creature("ressources", k, v)
for k, v in r["objects"].items():
    head, *maps = v.split("|")
    if not re.fullmatch(r"[^;]+;[^;]*;\d+", head): no("gisement illisible", k, head)
    spots("ressources", k, maps)
for i, raw in r["items"].items():
    head, *parts = raw.split("|")
    if not re.fullmatch(r"[^;]+;\d+;\d+", head): no("ressource illisible", i, head)
    for p in parts:
        if p[0] in "KDOV":
            for e in p[2:].split(","):
                if not re.fullmatch(r"\d+" if p[0] == "V" else r"\d+=\d+", e): no("provenance de ressource illisible", i, e)
                elif e.split("=")[0] not in r["objects" if p[0] == "O" else "npcs"]: no("provenance de ressource absente", i, p[0], e)
for i, v in r["prices"].items():
    a, b = map(int, v.split(";"))
    if a and b > a: no("revente plus chère que l'achat", i, v)

u = tables("PixelHub_Uses", "PixelHubUses")
for i, raw in u["items"].items():
    for p in raw.split("|"):
        if not re.fullmatch(r"q:\d+(,\d+)*|s:\d+|r:\d+/\d+/\d+/\d+(,\d+/\d+/\d+/\d+)*", p): no("utilité illisible", i, p[:60]); continue
        if p[0] in "qs":
            for q in p[2:].split(","):
                if q not in u["quests"]: no("quête d'un objet absente", i, q)
for q, raw in u["quests"].items():
    if not re.fullmatch(r"[^;]+;\d+;\d+;[AH]?;\d+;p?e?;(\d+/\d+)?", raw): no("quête illisible pour le tri", q, raw)
count = 0
for line, raw in u["recipes"].items():
    for one in raw.split(";"):
        count += 1
        m = re.fullmatch(r"\d+/\d+/(\d+)/(\d+)/(\d+)/\d*/\d+\*\d+(\+\d+\*\d+)*", one)
        if not m: no("recette illisible", line, one)
        elif re.match(r"(1259342|1244432)/\d+/\d+/\d+/\d+/\d", one): no("recette de Forever sans source connue, donnée comme acquise", line, one)
        elif not int(m[2]) < int(m[3]): no("couleurs de recette impossibles", line, one)

weights = re.findall(r'\["(\w+/\w+)"\] = \{(.*?)\}', open(os.path.join(ROOT, "PixelHub", "Modules", "GearWeights.lua"), encoding="utf8").read())
for spec, body in weights:
    for stat, values in re.findall(r'(\w+) = "([^"]*)"', body):
        v = values.split()
        if len(v) != 7 or not all(re.fullmatch(r"\d+(\.\d+)?", x) and float(x) <= 20 for x in v): no("poids de statistique impossible", spec, stat, values)
if len(weights) < 27: no("trop peu de données", "poids", len(weights))

# Les seuils évitent aussi une fabrication à moitié vide.
for name, table, least in (("objets", g["items"], 12000), ("quêtes", g["quests"], 1000), ("personnages", g["npcs"], 2000), ("ressources", r["items"], 4000), ("créatures", r["npcs"], 3000), ("utilités", u["items"], 2500), ("quêtes du tri", u["quests"], 2000), ("recettes", range(count), 1800)):
    if len(table) < least: no("trop peu de données", name, len(table))
for rule, l in sorted(bad.items()): print("%s : %d, par exemple %s" % (rule, len(l), " / ".join(l[:4])))
print("DONNÉES EN DÉFAUT" if bad else "DONNÉES OK : %d objets, %d quêtes, %d personnages, %d ressources" % (len(g["items"]), len(g["quests"]), len(g["npcs"]), len(r["items"])))
sys.exit(bool(bad))
