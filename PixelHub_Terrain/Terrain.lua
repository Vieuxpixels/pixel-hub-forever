-- Passerelle entre Pixel-Hub et le moteur de marche.
local _, ns = ...
local Path = ns.Path

-- Profil neutre : aucun danger à contourner, mais les routes sont préférées aux champs.
local ROADS = {
	key = "roads", roads = true,
	Point = function() return 1 end,
	Chord = function() return 1 end,
	Near = function() return false end,
	Charged = function() return false end,
}

PixelHubTerrain = {}

-- Réglages plus légers que ceux d'origine : 1,5 ms par image au lieu de 2,5, et 16 Mo de cache au plus au lieu de 40.
-- Mesuré avec dev/test_terrain.py : mêmes trajets, même durée de calcul.
local CALM = 1.5
Path.budget, Path.cacheKB, Path.graphKB = CALM, 8192, 8192

-- Millisecondes de calcul par image tant que le joueur attend son trajet ; sans valeur, retour au calme.
function PixelHubTerrain.Hurry(ms) Path.budget = ms or CALM end

-- Chaque continent est un dossier à part, chargé au premier trajet qu'on y demande.
local PARTS, tried = { [0] = "PixelHub_Terrain_0", [1] = "PixelHub_Terrain_1" }, {}
function PixelHubTerrain.Load(continent)
	if PARTS[continent] and not tried[continent] then
		tried[continent] = true
		C_AddOns.LoadAddOn(PARTS[continent])
	end
end

function PixelHubTerrain.Has(continent)
	PixelHubTerrain.Load(continent)
	return Path.HasData(continent)
end

-- Esquisse du trajet en moins d'une demi-seconde, d'une grande zone à l'autre : bonne pour la carte, pas pour marcher.
function PixelHubTerrain.Sketch(continent, ax, ay, bx, by, followRoads, callback)
	PixelHubTerrain.Load(continent)
	local job = Path.FindCoarse(continent, { map = continent, x = ax, y = ay }, { map = continent, x = bx, y = by },
		callback, nil, followRoads and ROADS or nil)
	return function() Path.Cancel(job) end
end

-- Cherche un trajet à pied, étalé sur plusieurs images. callback(points, yards) ou callback(nil, raison).
-- Les positions sont en yards, x vers le nord et y vers l'ouest ; az : hauteur de départ, pour le bon étage. Renvoie une fonction d'annulation.
function PixelHubTerrain.Walk(continent, ax, ay, bx, by, followRoads, callback, az)
	PixelHubTerrain.Load(continent)
	local job = Path.Find(continent, { map = continent, x = ax, y = ay, z = az }, { map = continent, x = bx, y = by },
		callback, nil, followRoads and ROADS or nil, true)
	return function() Path.Cancel(job) end
end
