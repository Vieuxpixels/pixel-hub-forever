#!/usr/bin/env python3
"""Range les données de PixelHub_Terrain par continent, pour ne charger que celui où l'on est.
À relancer après une mise à jour du terrain d'origine (Nav/ et Roads/ complets dans PixelHub_Terrain).
PixelHub_Terrain garde le moteur et les petites cartes ; PixelHub_Terrain_0 : Royaumes de l'est ; PixelHub_Terrain_1 : Kalimdor."""
import base64, glob, os, re, shutil, zlib
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
BASE = os.path.join(ROOT, "PixelHub_Terrain")
NAMES = {"0": ("Eastern Kingdoms", "Royaumes de l'est"), "1": ("Kalimdor", "Kalimdor")}
number = lambda p: [int(n) for n in re.findall(r"\d+", os.path.basename(p))]

def pack(line):
    """Tracé d'un carré de terrain : compressé, il prend trois fois moins de mémoire."""
    m = re.fullmatch(r'(\t+\[\d+\] = )"([^"]*)",', line)
    return m and '%s"%s",' % (m[1], base64.b64encode(zlib.compress(m[2].encode(), 9)).decode()) or line

roads = {}      # carte -> nom de table -> lignes
for name in ("RoadCells", "RoadEdges"):
    head, table, zone = [], None, None
    for line in open(os.path.join(BASE, "Roads", name + ".lua"), encoding="utf8"):
        line = line.rstrip("\n")
        if m := re.fullmatch(r"ns\.(\w+) = \{", line): table = m[1]
        elif m := re.fullmatch(r"\t\[(\d+)\] = \{(\},?)?", line):
            zone = m[1]; roads.setdefault(zone, {})[table] = []
            if m[2]: zone = None
        elif line in ("\t},", "\t}"): zone = None
        elif line == "}": table = None
        elif zone: roads[zone][table].append(pack(line) if table == "RoadEdges" else line)
        elif table: raise SystemExit("ligne inattendue : " + line[:80])

files = {}
for path in sorted(glob.glob(os.path.join(BASE, "Nav", "Nav*.lua")), key=number): files.setdefault(str(number(path)[0]), []).append(path)
version = re.search(r"^## Version: (.*)$", open(os.path.join(BASE, "PixelHub_Terrain.toc"), encoding="utf8").read(), re.M)[1].strip()
for zone, tables in roads.items():
    out = os.path.join(ROOT, "PixelHub_Terrain_" + zone) if zone in NAMES else BASE
    os.makedirs(out, exist_ok=True)
    with open(os.path.join(out, "Roads%s.lua" % zone), "w", encoding="utf8", newline="\n") as f:
        f.write("-- Routes de la carte %s, rangées par PixelHub/dev/split_terrain.py. Origine et licence : PixelHub_Terrain/CREDITS.txt.\n" % zone)
        for table, lines in tables.items(): f.write("PixelHubTerrainRoads.%s[%s] = {\n%s\n}\n" % (table, zone, "\n".join(lines)))
for zone, name in NAMES.items():
    out = os.path.join(ROOT, "PixelHub_Terrain_" + zone)
    for path in files[zone]: shutil.move(path, os.path.join(out, os.path.basename(path)))
    for doc in ("LICENSE.txt", "CREDITS.txt"): shutil.copy(os.path.join(BASE, doc), out)
    with open(os.path.join(out, "PixelHub_Terrain_%s.toc" % zone), "w", encoding="utf8", newline="\n") as f:
        f.write("""## Interface: 16001
## Title: |cffffd100Pixel-Hub|r: terrain, %s
## Title-frFR: |cffffd100Pixel-Hub|r : terrain, %s
## Notes: Walking route data. Loaded only when a route is requested there.
## Notes-frFR: Données des trajets à pied. Chargé seulement quand un trajet y est demandé.
## Author: Cillian Berragan (cjber), integrated into Pixel-Hub
## Version: %s
## X-License: GPL-3.0-or-later
## IconTexture: Interface\\Icons\\INV_Misc_Map_01
## LoadOnDemand: 1
## Dependencies: PixelHub_Terrain

%s
""" % (name[0], name[1], version, "\n".join([os.path.basename(p) for p in files[zone]] + ["Roads%s.lua" % zone])))
shutil.rmtree(os.path.join(BASE, "Roads")); os.remove(os.path.join(BASE, "Nav", "Nav.xml"))
rest = [z for z in files if z not in NAMES]
toc = os.path.join(BASE, "PixelHub_Terrain.toc")
text = open(toc, encoding="utf8").read().replace("\r", "")
text = re.sub(r"Roads\\RoadCells\.lua\nRoads\\RoadEdges\.lua\nNav\\Nav\.xml\n", lambda _: "Data.lua\n" + "".join("Nav\\%s\n" % os.path.basename(p) for z in rest for p in files[z]) + "".join("Roads%s.lua\n" % z for z in roads if z not in NAMES), text)
open(toc, "w", encoding="utf8", newline="\n").write(text)
open(os.path.join(BASE, "Data.lua"), "w", encoding="utf8", newline="\n").write("""-- Les tables que les dossiers de chaque continent viennent remplir.
local _, ns = ...
PixelHubTerrainData = PixelHubTerrainData or {}
PixelHubTerrainRoads = { RoadCells = {}, RoadEdges = {}, RoadNodeCoverage = {} }
ns.RoadCells, ns.RoadNodeCoverage = PixelHubTerrainRoads.RoadCells, PixelHubTerrainRoads.RoadNodeCoverage

-- Les tracés de routes sont compressés : chaque carré est décompressé au moment où le moteur le lit, sans être gardé.
ns.RoadEdges = setmetatable({}, { __index = function(maps, map)
	local packed = PixelHubTerrainRoads.RoadEdges[map]
	if not packed then return end
	local open = setmetatable({}, { __index = function(_, k)
		local raw = packed[k] and C_EncodingUtil.DecodeBase64(packed[k])
		return raw and C_EncodingUtil.DecompressString(raw, Enum.CompressionMethod.Zlib)
	end })
	rawset(maps, map, open)
	return open
end })
""")
print({z: sorted(t) for z, t in roads.items()}, {z: len(f) for z, f in files.items()})
