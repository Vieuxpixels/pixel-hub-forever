#!/usr/bin/env python3
"""Fabrique Modules/GearWeights.lua : la médiane de quatre sources publiques sur Forever, pour 27 spécialisations et l'ours et 7 paliers de niveau.
Usage : python3 make_weights.py <clone de sam-dumont/wow-mcp> <clone de wowsims/forever>
  sim   data/level-weights.json (GPL-3.0) : WoWSims Forever au niveau 60, ramené à six tranches de niveau par les tables du jeu
  fdb   data/foreverdb-weights.json : poids de ForeverDB.net (GPL-3.0, « Data from ForeverDB.net (https://foreverdb.net) »)
  wow   ui/specs/*/presets.ts de WoWSims Forever (MIT)
  ours  « DRUID/bear » (Farouche tank) : simulation de l'ours de WoWSims (feralbear/ep.ts) et ForeverDB (« feral », rôle Tank)
  book  wowhandbook.com/classes/<classe>/stat-priority, relevé à la main le 2026-12-23 (HANDBOOK plus bas)
Un score vaut 1 point ; 1 % = 14 critique, 10 toucher, 10 hâte, 10 expertise, 12 esquive, 15 parade, 5 blocage (WoWSims Forever)."""
import json, os, re, statistics, sys
WM, WF = sys.argv[1:3]
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Modules", "GearWeights.lua")
sim = json.load(open(f"{WM}/data/level-weights.json"))["specs"]
fdb = json.load(open(f"{WM}/data/foreverdb-weights.json"))["specs"]
RATING = {"crit": 14, "hit": 10, "haste": 10, "exp": 10, "dodge": 12, "parry": 15, "blockr": 5}
NAME = {"critRating": "crit", "hitRating": "hit", "expertise": "exp", "dodgeRating": "dodge", "parryRating": "parry", "blockRating": "blockr", "blockValue": "block",
        "defense": "def", "armor": "arm", "dmgheal": "sp", "sp": "sd", "ohdps": "odps", "wand": "rdps"}
KEEP = "str agi sta int spi ap rap sp sd heal mp5 arm def block crit hit haste exp dodge parry blockr dps odps rdps".split()

# hit et crit : pour 1 % ; le reste pour 1 point
HANDBOOK = {
 "WARRIOR/arms": dict(hit=45.9, crit=33.04, str=2.2, agi=1.82, ap=1, sta=.4, dps=14), "WARRIOR/fury": dict(crit=40.88, hit=22.9, agi=2.25, str=2.2, ap=1, sta=.4, dps=14),
 "WARRIOR/protection": dict(hit=9.83, crit=7.06, parry=4.67, dodge=4.35, defense=1.5, blockr=1.5, sta=1, agi=.57, str=.54, ap=.27, block=.1, dps=3.78),
 "PALADIN/holy": dict(crit=26.7, mp5=2.9, int=2.8, heal=1, spi=.62, sta=.1), "PALADIN/protection": dict(parry=4.67, dodge=4.35, blockr=2, sp=2, defense=1.5, str=1.08, sta=1, agi=.92, ap=.54, block=.15, dps=7.56),
 "PALADIN/retribution": dict(hit=58, crit=37.5, str=2.42, sp=1.97, agi=1.95, int=1.52, ap=1, sta=.4, dps=14),
 "HUNTER/beastmastery": dict(crit=38.1, hit=37, agi=3, int=1.32, ap=1, mp5=.8, sta=.4, rdps=9.5), "HUNTER/marksmanship": dict(crit=38.6, hit=36.5, agi=3, int=1.47, mp5=1, ap=1, sta=.4, rdps=10),
 "HUNTER/survival": dict(hit=35.4, crit=26.9, agi=2.46, mp5=1.76, int=1.63, ap=1, str=.61, sta=.4, dps=5.5),
 "ROGUE/assassination": dict(crit=24, hit=21.5, agi=2.01, str=1.1, ap=1, sta=.4, dps=8), "ROGUE/combat": dict(hit=21, crit=20.2, agi=1.87, str=1.1, ap=1, sta=.4, dps=14), "ROGUE/subtlety": dict(crit=19.6, hit=18.7, agi=1.85, str=1.1, ap=1, sta=.4, dps=8.5),
 "PRIEST/discipline": dict(crit=9.8, int=1.47, mp5=1.37, heal=1, spi=.95, sta=.1), "PRIEST/holy": dict(crit=6.8, int=1.47, mp5=1.37, heal=1, spi=.95, sta=.1), "PRIEST/shadow": dict(crit=13.6, hit=11.8, sp=1, int=.27, sta=.15, spi=.05),
 "SHAMAN/elemental": dict(hit=13.3, crit=8.2, sp=1, int=.16, sta=.1), "SHAMAN/enhancement": dict(hit=66, crit=43, int=2.25, str=2.2, agi=1.7, sp=1.6, ap=1, sta=.4, dps=14), "SHAMAN/restoration": dict(crit=5.8, mp5=1.79, int=1.51, heal=1, spi=.72, sta=.1),
 "MAGE/arcane": dict(hit=20.3, crit=11.8, mp5=1.15, int=1.11, sp=1, spi=.99, sta=.15), "MAGE/fire": dict(hit=14.8, crit=10.7, sp=1, int=.46, mp5=.31, spi=.24, sta=.15), "MAGE/frost": dict(hit=14.7, crit=8.9, sp=1, int=.18, sta=.15),
 "WARLOCK/affliction": dict(crit=10.9, hit=10.9, sp=1, int=.36, mp5=.35, sta=.15, spi=.13), "WARLOCK/demonology": dict(hit=11.3, crit=9.1, sp=1, int=.36, mp5=.29, sta=.15, spi=.1), "WARLOCK/destruction": dict(hit=12, crit=10, sp=1, int=.32, mp5=.3, sta=.15, spi=.12),
 "DRUID/balance": dict(hit=10.5, crit=9.1, sp=1, int=.2, sta=.15), "DRUID/feral": dict(crit=29.2, hit=13, agi=2.7, str=2.42, ap=1, sta=.4, dps=7), "DRUID/restoration": dict(crit=7.6, mp5=2.33, int=1.59, spi=1.26, heal=1, sta=.1)}
for w in HANDBOOK.values():
    for k, n in RATING.items():
        if k in w: w[k] /= n
    if "defense" in w: w["def"] = w.pop("defense")
    if "sp" in w: w["sd"] = w["sp"]
    if "heal" in w: w["sp"] = w["heal"]

def tidy(w):
    out = {}
    for k, v in w.items():
        k = NAME.get(k, k)
        if k in KEEP: out[k] = v
    return out

# WoWSims : moyenne des réglages publiés pour la spécialisation.
STAT = {"Strength": "str", "Agility": "agi", "Intellect": "int", "Spirit": "spi", "AttackPower": "ap", "RangedAttackPower": "rap", "SpellDamage": "sd", "HealingPower": "heal", "MP5": "mp5",
        "HitRating": "hit", "CritRating": "crit", "HasteRating": "haste", "ExpertiseRating": "exp", "Stamina": "sta", "DefenseRating": "def", "BlockRating": "blockr", "BlockValue": "block",
        "DodgeRating": "dodge", "ParryRating": "parry", "Armor": "arm", "MainHandDps": "dps", "OffHandDps": "odps", "RangedDps": "rdps"}
PRESETS = {"WARRIOR/arms": ("warrior/dps", ["PreBiSArms", "BiSArms"]), "WARRIOR/fury": ("warrior/dps", ["PreBiSFury", "PreBiSFury2H", "BiSFury", "BiSFury2H"]),
           "WARRIOR/protection": ("warrior/protection", ["PreBiSBalanced", "BiSBalanced"]), "PALADIN/retribution": ("paladin/retribution", ["HolyShock", "UnsealedWrath"]),
           "ROGUE/combat": ("rogue/dps", ["EP_PRESET_COMBAT_SINISTER", "EP_PRESET_COMBAT_DAGS"]), "ROGUE/subtlety": ("rogue/dps", ["EP_PRESET_SUBTLETY"]), "ROGUE/assassination": ("rogue/dps", ["EP_PRESET_ASSASSINATION"]),
           "PRIEST/shadow": ("priest/dps", ["Shadow"]), "PRIEST/discipline": ("priest/healer", ["DiscSingleTarget", "DiscRaidHealing"]), "PRIEST/holy": ("priest/healer", ["HolySingleTarget", "HolyRaidHealing"]),
           "SHAMAN/elemental": ("shaman/elemental", ["Default"]), "SHAMAN/enhancement": ("shaman/enhancement", ["PreRaid"]), "DRUID/balance": ("druid/balance", ["Default"]),
           "HUNTER/marksmanship": ("hunter/dps", ["Turret"]), "HUNTER/beastmastery": ("hunter/dps", ["Turret"]), "HUNTER/survival": ("hunter/dps", ["Melee"])}
def wowsims(spec):
    if spec not in PRESETS: return
    path, names = PRESETS[spec]
    text = open(f"{WF}/ui/specs/{path}/presets.ts").read()
    lists = []
    for n in names:
        m = re.search(r"const %s(?:EpWeights)?\s*=\s*(?:PresetUtils\.)?makePresetEpWeights\(" % n, text)
        i, depth = m.end(), 1
        while depth: depth += (text[i] == "(") - (text[i] == ")"); i += 1
        lists.append({STAT[k]: float(v) for k, v in re.findall(r"(?:Stat\.Stat|PseudoStat\.PseudoStat)(\w+)\]:\s*(-?[\d.]+)", text[m.end():i]) if k in STAT})
    out = {k: sum(l.get(k, 0) for l in lists) / len(lists) for k in set().union(*lists)}
    if "sd" in out: out["sp"] = out["sd"]
    if "heal" in out: out["sp"] = out["heal"]
    return out

HEAL = {"PALADIN/holy", "PRIEST/discipline", "PRIEST/holy", "SHAMAN/restoration", "DRUID/restoration"}
TANK = {"WARRIOR/protection", "PALADIN/protection"}
def scaled(w, spec):
    """Ramène à la même unité : 1 = puissance d'attaque, des sorts, de soins, ou Endurance pour un tank. Chasseur : calé sur l'Agilité."""
    if not w: return
    cls = spec.split("/")[0]
    if spec in TANK: ref, to = "sta", 1
    elif cls == "HUNTER": ref, to = "agi", 2.9
    elif spec in HEAL: ref, to = ("heal" if w.get("heal", 0) >= 1 else "sp"), 1
    else: ref, to = ("ap" if w.get("ap") else "sp"), 1
    k = to / w[ref]
    return {a: b * k for a, b in w.items()}

def middle(values): return statistics.median(values) if values else 0
BLIND = {"sta", "arm", "rdps"}       # ce qu'un simulateur de dégâts ne mesure pas : son absence n'est pas un zéro
DAMAGE = [.055, .13, .22, .34, .52, .78] # part des dégâts du niveau 60, par tranche, si le modèle n'a pas de critique

rows, gaps = {}, []
for spec, s in sorted(sim.items()):
    cls, tree = spec.split("/")
    hunter, tank = cls == "HUNTER", spec in TANK
    top = tidy(s["cap"]["pve"]); steps = [tidy(b["weights"]) for b in s["brackets"]]
    if s["cap"]["pve"].get("rdps") is not None: top["rdps"] = s["cap"]["pve"]["rdps"]
    f60, flv = tidy(fdb[cls][tree]["pve"]), tidy(fdb[cls][tree]["lvl"])
    if hunter:
        for w in steps: w["rdps"] = w.pop("dps", 0)
        flv["rdps"] = flv.pop("dps")
        if tree != "survival": f60["rdps"] = f60.pop("dps")
        if tree != "survival": top["dps"] = .5
    bear = spec == "DRUID/feral"      # ForeverDB note le Farouche en ours ; les autres, en chat
    sources = [scaled(x, spec) for x in (top, None if bear else f60, wowsims(spec), HANDBOOK[spec])]
    blind = [0, 2]
    end = {}
    for k in KEEP:
        got = [w[k] if k in w else 0 for i, w in enumerate(sources) if w and (k in w or not (k in BLIND and i in blind) and not (k in ("haste", "exp", "sd", "odps", "rap", "arm", "rdps") and i == 3))]
        end[k] = max(0, middle(got))
        if len([g for g in got if g > 0]) >= 3 and k in ("crit", "hit", "int", "agi", "str", "dps", "rdps", "spi"):
            gaps.append((max(got) / max(.01, middle(got)), spec, k, [round(g, 2) for g in got]))
    cols = []
    for n, w in enumerate(steps):
        grow = (w.get("crit") or 0) / top["crit"] if top.get("crit") and w.get("crit") and not tank and spec not in HEAL else DAMAGE[n]
        grow = min(1, grow)
        w, g = scaled(w, spec) if not tank else None, None if bear else scaled(flv, spec)
        col = {}
        for k in KEEP:
            if k in RATING: col[k] = end[k] * (1 if k in ("dodge", "parry", "blockr") else grow) * (.7 if k == "hit" else 1); continue
            if hunter and tree == "survival" and k in ("dps", "rdps", "str"): col[k] = .5 if k == "dps" else (w if k == "rdps" else g or w).get(k, 0); continue
            got = [x.get(k, 0) for x in (w, g) if x]
            if not (k == "rdps" and end[k] == 0): got.append(end[k])
            if k in ("heal", "sp") and spec in HEAL: got = [1]
            col[k] = max(0, middle(got))
        cols.append(col)
    cols.append(end)
    if cls in ("MAGE", "WARLOCK", "PRIEST"): end["rdps"] = max(end["rdps"], .3)  # baguette au niveau 60 : presque rien
    if hunter:
        for c in cols: c["dps"] = max(c["dps"], .5)     # arme de mêlée : ses statistiques comptent bien plus
    if cls in ("ROGUE", "WARRIOR"):
        for c in cols: c["rdps"] = max(c["rdps"], .3)   # arc, arme de jet : peu utile, mais jamais zéro
    for c in cols: c["odps"] = min(c["odps"] or c["dps"] * .3, c["dps"] * .5)
    rows[spec] = cols

# L'ours : deux sources seulement, ramenées à 1 par point d'Endurance.
def bear():
    text = open(f"{WF}/ui/specs/druid/feralbear/ep.ts").read()
    w = {STAT[k]: float(v) for k, v in re.findall(r"(?:Stat\.Stat|PseudoStat\.PseudoStat)(\w+)\]:\s*(-?[\d.]+)", text) if k in STAT}
    ws = {k: v / w["sta"] for k, v in w.items()}
    top, low = tidy(fdb["DRUID"]["feral"]["pve"]), tidy(fdb["DRUID"]["feral"]["lvl"])
    def mix(book): # absent chez ForeverDB : la simulation seule
        return {k: statistics.mean([x[k] for x in (ws, book) if k in x]) if k in ws or k in book else 0 for k in KEEP if k != "int"}
    end, cols = mix(top), []
    for n in range(6):
        c = mix(low)
        for k in ("crit", "hit", "haste", "exp"): c[k] = end[k] * DAMAGE[n] * (.7 if k == "hit" else 1)
        cols.append(c)
    for c in cols + [end]: c["int"] = 0; c["odps"] = 0
    return cols + [end]
rows["DRUID/bear"] = bear()
rows = dict(sorted(rows.items()))

def num(x): return ("%.2f" % x).rstrip("0").rstrip(".") if x < 10 else "%.1f" % x
with open(OUT, "w", encoding="utf8") as o:
    o.write("""-- Fabriqué par dev/make_weights.py : ne pas modifier à la main.
-- Poids des statistiques sur Forever, médiane de quatre sources publiques (relevées le 2026-12-23) :
-- WoWSims Forever (MIT, github.com/wowsims/forever) ; modèle par niveau de sam-dumont/wow-mcp (GPL-3.0) ;
-- Data from ForeverDB.net (https://foreverdb.net) (GPL-3.0) ; tableaux de wowhandbook.com.
-- Sept colonnes : niveaux 1-10, 11-20, 21-30, 31-40, 41-50, 51-59, puis 60. Scores en points, pas en pour cent.
local _, ns = ...
ns.GearWeights = {
""")
    for spec, cols in rows.items():
        o.write('\t["%s"] = { ' % spec)
        o.write(", ".join('%s = "%s"' % (k, " ".join(num(c[k]) for c in cols)) for k in KEEP if any(c[k] >= .005 for c in cols)))
        o.write(" },\n")
    o.write("}\n")
print("écarts les plus forts entre sources au niveau 60 :")
for g in sorted(gaps, reverse=True)[:14]: print("  x%.1f %s %s %s" % g)
