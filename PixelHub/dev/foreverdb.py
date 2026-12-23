"""Lecture de ForeverDB (GPL-3.0), commune à make_gear.py et make_resources.py. Prérequis : pip install lupa"""
import glob, os, re, sys
import lupa.lua51 as L

SRC = sys.argv[1]
lua = L.LuaRuntime(unpack_returned_tuples=True)
lua.execute("function GetLocale() return 'frFR' end")
run = lua.eval("function(s, n) return assert(loadstring(s, n))() end")
def number(p):
    m = re.search(r"_(\d+)\.lua$", p)
    return int(m.group(1)) if m else 1
for addon in ("ForeverDB", "ForeverDB_Full", "ForeverDB_Locales"):
    for path in sorted(glob.glob(os.path.join(SRC, addon, addon + "*.lua")), key=number):
        if not path.endswith("_API.lua"):
            run(open(path, encoding="utf8").read(), "@" + os.path.basename(path))
G = lua.globals()
D, F, FR = G.ForeverDB, G.ForeverDBFull, G.ForeverDBLocale.loc.frFR

def pairs(t): return list(t.items()) if t is not None else []
def flat(t): return [t[i] for i in range(1, len(t) + 1)] if t is not None else []
def duo(t):
    v = flat(t)
    return list(zip(v[::2], v[1::2]))
def clean(s): return re.sub(r'[;|="\\\n]', " ", s).strip()

# Gisements, et créatures absentes des cartes : la liste complète est en coordonnées du monde (yards). Le cadre de chaque carte se déduit des
# créatures et objets connus dans les deux systèmes ; la zone d'un point est celle de son plus proche voisin connu.
def world(key):
    out = []
    for _, l in pairs(D.spw[key]):
        v = flat(l)
        out += [(v[0], x, y) for x, y in zip(v[1::2], v[2::2])]
    return out

def frames():
    # Un cadre est un rectangle dans le rapport 3:2, x va vers l'est (-y du monde) et y vers le sud (-x du monde).
    known = {}
    for key, maps in pairs(D.spm):
        maps, w = pairs(maps), world(key)
        c = {p[0] for p in w}
        if len(maps) == 1 and len(w) <= 3 and len(c) == 1 and c <= {0, 1}:
            for x, y in duo(maps[0][1]):
                for _, wx, wy in w: known.setdefault((maps[0][0], w[0][0]), []).append((x, y, wx, wy))
    out = {}
    for (m, c), l in sorted(known.items(), key=lambda e: len(e[1])):
        l = l[:400]
        best = (0,)
        for a in range(len(l)):
            for b in range(a + 1, min(len(l), a + 40)):
                (x1, y1, u1, v1), (x2, y2, u2, v2) = l[a], l[b]
                if abs(x1 - x2) < 150 or abs(y1 - y2) < 100: continue
                kx, ky = (v2 - v1) / (x2 - x1), (u2 - u1) / (y2 - y1)
                if not (kx < 0 and ky < 0 and 1.4 < kx / ky < 1.6): continue
                bx, by = v1 - kx * x1, u1 - ky * y1
                n = sum(1 for x, y, u, v in l if abs(kx * x + bx - v) < -8 * kx and abs(ky * y + by - u) < -8 * ky)
                if n > best[0]: best = (n, (kx, bx), (ky, by))
        if best[0] >= 6: out[m] = (c, best[1], best[2])
    return out

FRAMES = frames()
KNOWN = {}   # (continent, case de 200 yards) -> points connus avec leur carte
for _, maps in pairs(D.spm):
    for m, l in pairs(maps):
        if m in FRAMES and m not in (1414, 1415): # jamais la carte d'un continent
            c, fx, fy = FRAMES[m]
            for x, y in duo(l):
                wx, wy = fy[0] * y + fy[1], fx[0] * x + fx[1]
                KNOWN.setdefault((c, wx // 200, wy // 200), []).append((wx, wy, m))

def from_world(key):
    out = {}
    for c, wx, wy in world(key):
        near = [((wx - a) ** 2 + (wy - b) ** 2, m) for i in range(-3, 4) for j in range(-3, 4)
                for a, b, m in KNOWN.get((c, wx // 200 + i, wy // 200 + j), [])]
        if near:
            m = min(near)[1]
            _, fx, fy = FRAMES[m]
            x, y = (wy - fx[1]) / fx[0], (wx - fy[1]) / fy[0]
            if 0 <= x <= 1000 and 0 <= y <= 1000: out.setdefault(m, []).extend((x, y))
    return out


def level(n): return 63 if n and not 0 < n < 63 else n or 0  # -1 ou 9999 : le crâne des grands boss
