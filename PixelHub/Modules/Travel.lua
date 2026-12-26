-- Voyage : quel bateau, zeppelin ou tram prendre, et où aller quand le jeu ne donne pas l'endroit d'une quête. Sert au module Chemin.
-- Les données sont dans TravelData.lua (dev/make_travel.py).
local _, ns = ...
local L = ns.L
local WORTH = 0.9    -- une traversée doit faire gagner au moins un dixième du trajet
local TERRAIN = 1.35 -- à vol d'oiseau -> à pied, en moyenne

---------------------------------------------------------------- endroit d'une quête
-- Le plus proche parmi les endroits connus : le rendu si tout est fait, sinon un objectif.
-- Le choix est gardé : sinon le but changerait en chemin, dès qu'un autre endroit devient un peu plus près.
local kept = {}
function ns.QuestSpotKnown(quest)
	local rows = ns.QUEST_SPOTS and ns.QUEST_SPOTS[math.floor(quest / 100)]
	local goals, ends = nil, nil
	if rows then goals, ends = rows:match("|" .. quest .. "=([^/|]*)/([^|]*)|") end
	if not goals then return end
	local done = C_QuestLog.IsComplete(quest) or C_QuestLog.ReadyForTurnIn and C_QuestLog.ReadyForTurnIn(quest)
	if goals == "-" and not done then return end -- un objectif existe, mais on ne sait pas où : surtout ne pas envoyer au rendu
	local list = (done or goals == "") and ends or goals
	local continent, px, py = ns.PlayerWorld()
	if continent and kept.quest == quest and kept.list == list and kept.continent == continent then return kept.map, kept.x, kept.y end
	local best, map, x, y = math.huge, nil, nil, nil
	for m, a, b in list:gmatch("(%d+),(%d+),(%d+)") do
		m, a, b = tonumber(m), a / 1000, b / 1000
		local c, wx, wy = ns.ToWorld(m, a, b)
		local far = c and (c == continent and (wx - px) ^ 2 + (wy - py) ^ 2 or 1e12)
		if far and far < best then best, map, x, y = far, m, a, b end
	end
	if continent then kept.quest, kept.list, kept.continent, kept.map, kept.x, kept.y = quest, list, continent, map, x, y end
	return map, x, y
end

---------------------------------------------------------------- traversées
local function Far(ax, ay, bx, by) return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end

-- Nom du lieu dans la langue du jeu.
local function Place(area) return C_Map.GetAreaInfo(area) or "?" end
local WORDS = {
	boat = L["prends le bateau pour %s (départ : %s)."], zeppelin = L["prends le zeppelin pour %s (départ : %s)."], airship = L["prends le dirigeable pour %s (départ : %s)."],
	lift = L["prends l'ascenseur pour %s (départ : %s)."], tram = L["prends le tram pour %s (départ : %s)."], portal = L["prends le portail pour %s (départ : %s)."],
}
local SHORT = { boat = L["Bateau : %s"], zeppelin = L["Zeppelin : %s"], airship = L["Dirigeable : %s"], lift = L["Ascenseur : %s"], tram = L["Tram : %s"], portal = L["Portail : %s"] }

-- Cherche la meilleure traversée de a vers b, { continent, wx, wy } tous les deux. direct : longueur à pied si elle est connue.
-- ban : traversées déjà essayées sans succès. callback(étape) ou callback(nil) : mieux vaut marcher, ou rien ne va là-bas.
-- Les meilleurs départs sont vérifiés par une vraie esquisse. Renvoie une fonction d'annulation.
function ns.PlanTrip(a, b, direct, ban, callback)
	local links = ns.TRAVEL and ns.TRAVEL[UnitFactionGroup("player") == "Alliance" and "A" or "H"]
	local list = {}
	-- Longueur inconnue sur un même continent : au-delà de quelques fois la ligne droite, une traversée vaut le coup (une île), sinon c'est un toit ou une corniche.
	if not direct and a.continent == b.continent then direct = Far(a.wx, a.wy, b.wx, b.wy) * 4 + 1500 end
	for i, l in ipairs(links or {}) do
		-- Un ascenseur ne sert que si l'on part de là-haut ou qu'on y va.
		local idle = l[1] == "lift" and Far(a.wx, a.wy, l[4], l[5]) > 500 and (b.continent ~= l[3] or Far(b.wx, b.wy, l[4], l[5]) > 500)
		if l[3] == a.continent and not idle and not (ban and ban[i]) then
			local walk, best = Far(a.wx, a.wy, l[4], l[5]), nil
			for j, m in ipairs(links) do
				local ride = l.cost[j]
				if ride and m[7] == b.continent then
					local after = Far(m[8], m[9], b.wx, b.wy)
					if not best or ride + after * TERRAIN < best.rest then best = { link = i, walk = walk, rest = ride + after * TERRAIN, least = walk + ride + after } end
				end
			end
			-- Même à vol d'oiseau, elle ne ferait rien gagner : inutile de calculer.
			if best and (not direct or best.least < direct * WORTH) then table.insert(list, best) end
		end
	end
	table.sort(list, function(p, q) return p.walk * TERRAIN + p.rest < q.walk * TERRAIN + q.rest end)
	local dead, stop, best = false, nil, nil
	local function Judge(k)
		local c = list[k]
		if not c or k > 3 or best and best.total <= c.walk + c.rest then
			if not best or direct and best.total >= direct * WORTH then return callback(nil) end
			local l = links[best.link]
			return callback({ index = best.link, kind = l[1], continent = l[3], wx = l[4], wy = l[5], out = { continent = l[7], wx = l[8], wy = l[9] },
				title = SHORT[l[1]]:format(Place(l[6])), say = WORDS[l[1]]:format(Place(l[6]), Place(l[2])) })
		end
		local l = links[c.link]
		local function Found(yards)
			c.total = yards and yards + c.rest
			if c.total and (not best or c.total < best.total) then best = c end
			Judge(k + 1)
		end
		if c.walk < 300 or not PixelHubTerrain or not PixelHubTerrain.Sketch then return Found(c.walk * TERRAIN) end
		stop = PixelHubTerrain.Sketch(a.continent, a.wx, a.wy, l[4], l[5], true, function(points, reason)
			if dead then return end
			if not points then return Found(reason ~= "unreachable" and c.walk * TERRAIN or nil) end
			local yards = 0
			for i = 2, #points do yards = yards + Far(points[i].x, points[i].y, points[i - 1].x, points[i - 1].y) end
			Found(yards)
		end)
	end
	Judge(1)
	return function()
		dead = true
		if stop then stop() end
	end
end
