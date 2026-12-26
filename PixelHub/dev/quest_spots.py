# Suite de make_travel.py : où aller pour une quête quand le jeu ne le dit pas. Une chaîne par centaine de quêtes, lue seulement en cas de besoin :
# « id=objectifs/rendu », chaque endroit = carte,x,y en millièmes.
from foreverdb import *

def spots(key, limit=2):
    """Au plus « limit » endroits : sur chaque carte, le point qui a le plus de voisins."""
    maps = {m: duo(l) for m, l in pairs(D.spm[key])} or {m: list(zip(l[::2], l[1::2])) for m, l in from_world(key).items()}
    out = []
    for m, l in maps.items():
        if m in (1414, 1415, 1459, 1460, 1461) or m not in FRAMES: continue
        l = l[:150]
        best = max(l, key=lambda p: sum(abs(p[0] - q[0]) + abs(p[1] - q[1]) < 60 for q in l))
        out.append((len(l), m, round(best[0]), round(best[1])))
    return [s[1:] for s in sorted(out, reverse=True)[:limit]]

def sources(item):
    found = [("c%d" % n, r) for n, r in duo(D.drop[item])] + [("o%d" % n, r) for n, r in duo(D.odrop[item])]
    return [k for k, _ in sorted(found, key=lambda e: -(e[1] or 0))[:4]]

def merge(keys, limit):
    out = []
    for k in keys:
        for s in spots(k):
            if all(s[0] != t[0] or abs(s[1] - t[1]) + abs(s[2] - t[2]) > 80 for t in out): out.append(s)
    return out[:limit]

rows, known = {}, 0
for q, r in pairs(D.quest):
    if D.qgone[q] or D.qnoclient[q] or re.search(r"[xnu]", D.qflag[q] or ""): continue
    x, goals, asks = D.qx[q], [], False
    if x:
        for part in (16, 22):
            for m, l in pairs(x[part]): goals += [(m, round(a), round(b)) for a, b in duo(l)[:3] if m in FRAMES]
        keys = ["c%d" % n for n in flat(x[8])] + [k for k in flat(x[23]) if isinstance(k, str)]
        for item in flat(x[10]) + flat(x[3]): keys += sources(item)
        goals += merge(keys, 4)
        asks = bool(keys or any(flat(x[p]) for p in (3, 4, 5, 8, 9, 10)))
    ends = merge([k for k in flat(D.qe[q]) if k[0] in "co"], 2)
    if goals or ends:
        known += 1
        text = lambda l: ";".join("%d,%d,%d" % s for s in l)
        rows.setdefault(q // 100, []).append("%d=%s/%s" % (q, text(goals[:4]) or ("-" if asks else ""), text(ends)))
out.append("-- Endroits des quêtes, d'après ForeverDB (GPL-3.0) : « id=objectifs/rendu », carte,x,y en millièmes.")
out.append("ns.QUEST_SPOTS = {")
for k in sorted(rows): out.append('\t[%d] = "|%s|",' % (k, "|".join(rows[k])))
out.append("}")
print(known, "quêtes localisées")
