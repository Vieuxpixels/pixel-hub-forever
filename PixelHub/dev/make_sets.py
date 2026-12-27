#!/usr/bin/env python3
"""Fabrique Modules/GearSets.lua : ce que rapporte chaque palier de chaque ensemble, en statistiques.
Usage : python3 make_sets.py <clone de sam-dumont/wow-mcp> <clone de wowsims/forever>
  data/item-sets.json (wow-mcp, GPL-3.0) : ensembles, paliers et sorts, lus dans les tables du jeu Forever
  assets/database/tooltips*.json (WoWSims Forever, MIT) : la phrase de chaque sort, relue par Modules/GearText.lua
Un bonus dont la phrase n'est pas un effet permanent chiffré (déclenchement, sort précis, résistance...) est laissé de côté."""
import collections, json, os, sys
import lupa.lua51 as lupa
WM, WF = sys.argv[1:3]
HERE = os.path.dirname(os.path.abspath(__file__))
MODULES = os.path.join(HERE, "..", "Modules")
source = json.load(open(f"{WM}/data/item-sets.json", encoding="utf8"))
spells = {}
for name in ("tooltips_extra.json", "tooltips.json"): spells.update(json.load(open(f"{WF}/assets/database/{name}", encoding="utf8"))["spells"])

def value(n):
    if isinstance(n, (int, float)): return n
    if not isinstance(n, dict): return 0
    if "fx" in n: return n["fx"].get("b", 0)
    if "n" in n: return value(n["n"])
    if n.get("o") == "*":
        out = 1
        for x in n["a"]: out *= value(x)
        return out
    return value(n["a"][0]) if n.get("a") else 0
def phrase(spell):
    return "".join(p if isinstance(p, str) else "%g" % abs(value(p)) for p in (spells.get(str(spell)) or {}).get("d", []))

lua = lupa.LuaRuntime(unpack_returned_tuples=True)
ns = lua.table_from({"client": "en"})
lua.eval("function(code, ns) assert(loadstring(code))('PixelHub', ns) end")(open(os.path.join(MODULES, "GearText.lua"), encoding="utf8").read(), ns)

NAME = {"critRating": "crit", "hitRating": "hit", "dodgeRating": "dodge", "parryRating": "parry", "blockRating": "blockr", "expertise": "exp", "defense": "def", "armor": "arm", "blockValue": "block"}
BASE = {"critm": "crit", "crits": "crit", "critr": "crit", "hitm": "hit", "hits": "hit", "hitr": "hit", "fap": "ap"}
sets, left, gaps = {}, collections.Counter(), []
for number, s in source["sets"].items():
    steps = collections.defaultdict(lambda: collections.defaultdict(float))
    for b in s["bonuses"]:
        text = phrase(b["spell"])
        found = ns.GearPhrase(text) if text else None
        if not found:
            left[text or "(sans texte) %d" % b["spell"]] += 1
            if "stats" in b: gaps.append((s["name"], b["pieces"], b["stats"], text))
            continue
        mine = collections.Counter()
        for f in found.values():
            steps[b["pieces"]][f[1]] += f[2]
            mine[BASE.get(f[1], f[1])] += f[2]
        # Contrôle : les tables du jeu et la phrase doivent dire la même chose.
        other = {}
        for k, v in b.get("stats", {}).items():
            k = "sp" if k == "dmgheal" else NAME.get(k, k[2:].lower() if k.startswith("sp") and k[2:3].isupper() else k)
            other["sd" if k == "sp" and "dmgheal" not in b["stats"] else k] = v
        if {k: round(v, 1) for k, v in mine.items()} != {k: round(v, 1) for k, v in other.items()}: gaps.append((s["name"], b["pieces"], b.get("stats"), text))
    if steps: sets[int(number)] = ";".join("%d %s" % (n, " ".join("%s=%g" % kv for kv in sorted(steps[n].items()))) for n in sorted(steps))

with open(os.path.join(MODULES, "GearSets.lua"), "w", encoding="utf8", newline="\n") as f:
    f.write("-- Fabriqué par dev/make_sets.py : ne pas modifier à la main.\n"
            "-- Bonus d'ensemble permanents et chiffrés, par palier : « 3 ap=20;5 crit=14 » = 20 de puissance d'attaque à 3 pièces, 1 % de critique à 5.\n"
            f"-- Jeu {source['source']['build']}, par sam-dumont/wow-mcp (GPL-3.0) et WoWSims Forever (MIT, github.com/wowsims/forever). Données du jeu : Blizzard Entertainment.\n"
            "local _, ns = ...\nns.GearSets = {\n")
    for n in sorted(sets): f.write(f'\t[{n}] = "{sets[n]}",\n')
    f.write("}\n")
print(len(sets), "ensembles sur", len(source["sets"]), "avec un bonus chiffré ;", sum(left.values()), "bonus laissés de côté")
for g in gaps: print("ÉCART :", *g, sep=" | ")
if "-v" in sys.argv:
    for t, c in left.most_common(): print(c, t[:200])
