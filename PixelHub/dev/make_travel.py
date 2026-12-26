#!/usr/bin/env python3
"""Fabrique Modules/TravelData.lua : bateaux, zeppelins, dirigeables, tram et portail, avec le trajet à pied entre tous les quais (vrai moteur de marche),
et l'endroit des quêtes quand le jeu ne le donne pas.
Usage : python3 make_travel.py <dossier contenant ForeverDB, ForeverDB_Full et ForeverDB_Locales>
Quais : relevés dans le jeu (positions des transports à l'arrêt). Quêtes : ForeverDB (GPL-3.0)."""
import base64, math, os, re, sys, time, zlib
import lupa.lua51 as L
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")

# nom de zone (identifiant du jeu, donc toujours dans la langue du client) et position
DOCK = {
    "bb": (35, 0, -14277.7, 582.9), "ratchet": (392, 1, -1005.6, -3841.6), "gromgol": (117, 0, -12464.0, 231.6), "gromgol2": (117, 0, -12406.9, 211.8),
    "org": (1637, 1, 1360.9, -4631.3), "org2": (1637, 1, 1318.1, -4658.0), "uc": (1497, 0, 2062.6, 235.3), "uc2": (1497, 0, 2062.4, 293.0),
    "men": (150, 0, -3905.2, -585.8), "men2": (150, 0, -3709.5, -575.1), "thera": (513, 1, -4016.4, -4740.6), "ruth": (702, 1, 8532.0, 1023.7),
    "auber": (442, 1, 6594.4, 759.8), "auber2": (442, 1, 6406.2, 823.1), "auber3": (442, 1, 6548.3, 942.2), "south": (271, 0, -1102.6, -554.7),
    "feather": (1116, 1, -4197.3, 3286.6), "feralas": (1108, 1, -4347.8, 2444.4), "steam": (977, 1, -6932.6, -4950.8), "powder": (16727, 0, -8232.3, -5800.8),
    "alterac": (36, 0, 544.8, 424.2), "zephA": (16593, 2991, 1848.3, 569.1), "mulgore": (215, 1, -802.0, 366.5), "zephM": (16593, 2991, 1952.5, 1019.1),
    "sw": (1519, 0, -8654.5, 1344.4), "tramSW": (1519, 0, -8349.2, 517.3), "tramIF": (1537, 0, -4838.9, -1318.5, 501),
    "liftN0": (215, 1, -1308.0, 185.0), "liftN1": (1638, 1, -1286.0, 178.0, 130), "liftS0": (215, 1, -1028.0, -28.0), "liftS1": (1638, 1, -1049.0, -49.0, 130),
    "darn": (1657, 1, 9945.1, 2616.9), "ruthP": (702, 1, 8790.0, 970.0),
}
BOAT, ZEP, AIR, TRAM, PORT, LIFT = "boat", "zeppelin", "airship", "tram", "portal", "lift"
WAIT = {BOAT: 1900, ZEP: 1900, AIR: 1900, TRAM: 900, PORT: 40, LIFT: 150}  # attente et voyage, en yards de course (7 yards par seconde)
LINKS = [  # deux sens ; camp : A, H ou les deux
    ("AH", BOAT, "bb", "ratchet"), ("AH", BOAT, "steam", "powder"), ("H", ZEP, "gromgol", "org"), ("H", ZEP, "gromgol2", "uc"), ("H", ZEP, "org2", "uc2"),
    ("A", BOAT, "men", "thera"), ("A", BOAT, "ruth", "auber"), ("A", BOAT, "feather", "feralas"), ("A", BOAT, "sw", "auber3"),
    ("A", TRAM, "tramSW", "tramIF"), ("A", PORT, "darn", "ruthP"), ("A", AIR, "alterac", "zephA"), ("H", AIR, "mulgore", "zephM"),
    ("AH", LIFT, "liftN0", "liftN1"), ("AH", LIFT, "liftS0", "liftS1"),
]
ONEWAY = [("A", BOAT, "men2", "south"), ("A", BOAT, "south", "auber2"), ("A", BOAT, "auber2", "men2")]

lua = L.LuaRuntime(unpack_returned_tuples=True, encoding=None)
g = lua.globals()
g[b"pyb64"] = lambda s: base64.b64decode(s)
g[b"pyclock"] = lambda: time.perf_counter() * 1000
g[b"pyz"] = lambda s: zlib.decompress(s)
lua.execute(b"""NS={} Enum={CompressionMethod={Zlib=0}} C_EncodingUtil={DecodeBase64=function(s) return pyb64(s) end,DecompressString=function(s) return pyz(s) end}
debugprofilestop=pyclock T={} C_Timer={After=function(d,f) if d==0 then T[#T+1]=f end end} function geterrorhandler() return function(e) error(e) end end
function InCombatLockdown() return false end wipe=function(t) for k in pairs(t) do t[k]=nil end return t end PixelHub=true C_AddOns={LoadAddOn=function(n) return pyload(n) end}""")
load, ns = lua.eval(b"function(s,n) return assert(loadstring(s,n)) end"), g[b"NS"]
def addon(name):
    folder = os.path.join(ROOT, name.decode())
    for line in open(os.path.join(folder, name.decode() + ".toc")):
        line = line.strip().replace("\\", "/")
        if line.endswith(".lua"): load(open(os.path.join(folder, line), "rb").read(), b"@" + line.encode())(name, ns)
g[b"pyload"] = addon
addon(b"PixelHub_Terrain")
walk = lua.eval(b"""function(c,ax,ay,az,bx,by) local r,done,t0=nil,false,pyclock() NS.Path.budget=8 local stop=PixelHubTerrain.Walk(c,ax,ay,bx,by,true,function(p) done=true if p then
 r=0 for i=2,#p do r=r+math.sqrt((p[i].x-p[i-1].x)^2+(p[i].y-p[i-1].y)^2) end r=r+math.sqrt((p[#p].x-bx)^2+(p[#p].y-by)^2)*3 end end,az)
 while not done do if pyclock()-t0>12000 then stop() return end local q=T T={} for _,f in ipairs(q) do f() end end return r end""")
cache = {}  # DISTANCES=<journal d'un passage précédent> : ne recalcule que ce qui manque
for l in open(os.environ["DISTANCES"]) if "DISTANCES" in os.environ else ():
    m = re.match(r"(\w+) > (\w+) : (\w+)", l)
    if m: cache[m[1], m[2]] = None if m[3] == "None" else float(m[3])
def on_foot(a, b):
    if a == b: return 0
    if (a, b) not in cache:
        p, q = DOCK[a], DOCK[b]
        t = time.time()
        cache[a, b] = walk(p[1], p[2], p[3], p[4] if len(p) > 4 else None, q[2], q[3]) if p[1] == q[1] else None
        if p[1] == q[1]: print("%s > %s : %s (%.1f s)" % (a, b, cache[a, b] and round(cache[a, b]), time.time() - t), flush=True)
    return cache[a, b]

out = ["-- Fabriqué par PixelHub/dev/make_travel.py : ne pas modifier à la main. Origine : voir CREDITS.txt.",
       "local _, ns = ...", "-- Pour chaque camp : traversées { genre, zone de départ, carte, x, y, zone d'arrivée, carte, x, y },",
       "-- puis cost[i][j] : yards de course depuis le quai de la traversée i jusqu'à la sortie de la traversée j, attente comprise.", "ns.TRAVEL = {"]
for side in "AH":
    links = [(k, a, b) for s, k, x, y in LINKS if side in s for a, b in ((x, y), (y, x))] + [(k, a, b) for s, k, a, b in ONEWAY if side in s]
    n = len(links)
    cost = [[WAIT[l[0]] if i == j else math.inf for j in range(n)] for i, l in enumerate(links)]
    for i, (k, a, b) in enumerate(links):
        for j, (k2, a2, b2) in enumerate(links):
            if i != j and b2 != a:
                w = on_foot(b, a2)
                if w is not None: cost[i][j] = WAIT[k] + w + WAIT[k2]
    for m in range(n):  # enchaînements : la traversée m est comptée une seule fois
        for i in range(n):
            for j in range(n): cost[i][j] = min(cost[i][j], cost[i][m] + cost[m][j] - WAIT[links[m][0]])
    out.append("\t%s = {" % side)
    for i, (k, a, b) in enumerate(links):
        p, q = DOCK[a], DOCK[b]
        out.append('\t\t{ "%s", %d, %d, %.0f, %.0f, %d, %d, %.0f, %.0f, cost = { %s } }, -- %s > %s' % (k, *p[:4], *q[:4],
            ", ".join("%.0f" % c if c < math.inf else "false" for c in cost[i]), a, b))
    out.append("\t},")
out.append("}")
if len(sys.argv) > 1:
    exec(open(os.path.join(HERE, "quest_spots.py"), encoding="utf8").read())
open(os.path.join(HERE, "..", "Modules", "TravelData.lua"), "w", encoding="utf8").write("\n".join(out) + "\n")
