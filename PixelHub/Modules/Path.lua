-- Chemin : des billes jaunes qui guident jusqu'à la quête suivie ou à tes points, sur la carte et la minicarte.
-- Le trajet à pied est calculé par PixelHub_Terrain, livré avec Pixel-Hub ; en l'attendant, c'est une ligne droite.
local _, ns = ...
local L = ns.L
local KEY = "path"
local BEAD = "Interface\\AddOns\\PixelHub\\bead"
local GREY_BEAD = "Interface\\AddOns\\PixelHub\\bead_grey"
local ARROW = "Interface\\AddOns\\PixelHub\\arrow"
local COLORS = { -- le jaune a sa propre image, les autres teintent la bille grise
	{ key = "yellow", rgb = { 1, 0.80, 0.20 } }, { key = "orange", rgb = { 1, 0.52, 0.12 } },
	{ key = "green", rgb = { 0.35, 1, 0.40 } },
	{ key = "blue", rgb = { 0.35, 0.75, 1 } }, { key = "pink", rgb = { 1, 0.50, 0.85 } },
	{ key = "red", rgb = { 1, 0.32, 0.25 } }, { key = "purple", rgb = { 0.72, 0.45, 1 } },
	{ key = "white", rgb = { 1, 1, 1 } },
}
local ARRIVED, STRAY, GAP = 12, 25, 15 -- en yards ; GAP : au-delà, le trajet s'arrête avant le but

local goal                  -- { quest, title, map, x, y, continent, wx, wy, point }
local route                 -- points { x, y } en yards ; nil = ligne droite
local sketch                -- esquisse du trajet, montrée sur la carte en attendant le vrai
local waiting, retryAt = false, 0
local world, mini           -- calques de dessin
local OpenWorld             -- plus bas
local marks = {}            -- tes points sur la carte
local chosen                -- quête choisie d'un clic : elle passe devant les points, jusqu'à ce qu'on en suive une autre
local status
local hud                   -- petit cadre : flèche, distance, temps

local function Color()
	for _, c in ipairs(COLORS) do
		if c.key == ns.db.modules[KEY].color then return c end
	end
	return COLORS[1]
end

local function Paint(texture, color)
	texture:SetTexture(color.key == "yellow" and BEAD or GREY_BEAD)
	if color.key == "yellow" then texture:SetVertexColor(1, 1, 1) else texture:SetVertexColor(unpack(color.rgb)) end
end

---------------------------------------------------------------- positions
-- Coordonnées de carte (0-1) vers yards : x croît vers le nord, y vers l'ouest.
local function ToWorld(map, x, y)
	local continent, pos = C_Map.GetWorldPosFromMapPos(map, CreateVector2D(x, y))
	continent, pos = ns.Readable(continent), ns.Readable(pos)
	if not continent or not pos then return end
	local wx, wy = pos:GetXY()
	wx, wy = ns.Readable(wx), ns.Readable(wy)
	if wx and wy then return continent, wx, wy end
end

local function Player()
	local map = ns.Readable(C_Map.GetBestMapForUnit("player"))
	local pos = map and C_Map.GetPlayerMapPosition(map, "player") -- nil en donjon
	if not pos then return end
	local x, y = pos:GetXY()
	x, y = ns.Readable(x), ns.Readable(y)
	if x and y then return ToWorld(map, x, y) end
end

ns.ToWorld, ns.PlayerWorld, ns.OpenWorld = ToWorld, Player, function(layer) return OpenWorld(layer) end

local function Distance(ax, ay, bx, by)
	return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2)
end

---------------------------------------------------------------- points posés par le joueur
-- Un point = { title, continent, wx, wy }. Ils se suivent dans l'ordre et passent avant la quête.
local me -- ton nom, lu une fois : cette fonction sert à chaque dessin
local function Points()
	if not me then
		local first, surname = UnitNameUnmodified("player")
		first = ns.Readable(first)
		local name = (first or "?") .. " " .. (ns.Readable(surname) or "")
		if first and first ~= UNKNOWNOBJECT then me = name end
		ns.db.points = ns.db.points or {}
		ns.db.points[name] = ns.db.points[name] or {}
		return ns.db.points[name]
	end
	ns.db.points = ns.db.points or {}
	ns.db.points[me] = ns.db.points[me] or {}
	return ns.db.points[me]
end

local Check, Tell -- plus bas

local function PointsChanged()
	if ns.Active(KEY) then Check() end
end

local function AddPoint(map, x, y, title)
	local continent, wx, wy = ToWorld(map, x, y)
	if not continent then return ns.Print(L["impossible de poser un point ici."]) end
	local list = Points()
	if not title or title == "" then
		local info = C_Map.GetMapInfo(map)
		title = ("%s %.1f, %.1f"):format(info and info.name or "Point", x * 100, y * 100)
	end
	table.insert(list, { title = title, continent = continent, wx = wx, wy = wy })
	chosen = nil
	ns.Play("go")
	ns.Print(#list == 1 and (L["cap sur « %s »."]):format(title) or (L["point %d ajouté : « %s »."]):format(#list, title))
	PointsChanged()
end

-- Guide tout de suite vers un endroit du monde (Ressources, Livres).
function ns.GuideTo(title, continent, wx, wy)
	if not ns.Active(KEY) then return ns.Print(L["active le module Chemin pour être guidé."]) end
	-- Une seule destination de ce genre à la fois : la nouvelle remplace l'ancienne. Tes propres points restent.
	local list = Points()
	for i = #list, 1, -1 do
		local p = list[i]
		if p.guide or p.continent == continent and Distance(p.wx, p.wy, wx, wy) < 5 then table.remove(list, i) end
	end
	table.insert(list, 1, { title = title, continent = continent, wx = wx, wy = wy, guide = true })
	chosen = nil
	ns.Play("go")
	ns.Print((L["cap sur « %s »."]):format(title))
	PointsChanged()
	Tell()
end

local function RemovePoint(i)
	local point = table.remove(Points(), i)
	if point then ns.Sound("UI_MAP_WAYPOINT_REMOVE") end
	PointsChanged()
end

local function ClearPoints()
	wipe(Points())
	PointsChanged()
end

local function Arrived()
	local point = table.remove(Points(), 1)
	ns.Play("arrive")
	ns.Print((L["arrivé à « %s »."]):format(point.title))
	PointsChanged()
end

-- /ph point 45.2 61.8 Nom   |   /ph point stop
function ns.PointCommand(text)
	if not ns.Active(KEY) then return ns.Print(L["active d'abord le module Chemin."]) end
	text = strtrim(text or "")
	if text:lower() == "stop" then
		ClearPoints()
		return ns.Print(L["points effacés."])
	end
	local map = tonumber(text:match("^#(%d+)")) or ns.Readable(C_Map.GetBestMapForUnit("player"))
	text = text:gsub("^#%d+%s*", "")
	-- « 45,2 61,8 » à la française.
	text = text:gsub("^(%d+),(%d+)%s+(%d+),(%d+)", "%1.%2 %3.%4")
	local x, y, title = text:match("^(%d+%.?%d*)[%s,]+(%d+%.?%d*)%s*(.*)$")
	x, y = tonumber(x), tonumber(y)
	if not map or not x or not y or x > 100 or y > 100 then
		return ns.Print(L["écris par exemple |cffffd100/ph point 45.2 61.8 Forge|r, ou |cffffd100/ph point stop|r pour tout effacer."])
	end
	AddPoint(map, x / 100, y / 100, title)
end

---------------------------------------------------------------- objectif
local function QuestPlace(quest)
	local asked = {}
	for _, map in ipairs({ GetQuestUiMapID(quest, true) or 0, C_Map.GetBestMapForUnit("player") or 0 }) do
		if map > 0 and not asked[map] then
			asked[map] = true
			for _, poi in ipairs(C_QuestLog.GetQuestsOnMap(map) or {}) do
				if poi.questID == quest then return map, poi.x, poi.y end
			end
		end
	end
	return C_QuestLog.GetNextWaypoint(quest)
end

-- Parmi plusieurs endroits possibles d'un même personnage, celui où une de tes quêtes en cours t'envoie déjà.
function ns.QuestSpot(spots)
	local best, near = nil, 40
	for i = 1, (C_QuestLog.GetNumQuestLogEntries()) do
		local info = C_QuestLog.GetInfo(i)
		if info and not info.isHeader and info.questID then
			local map, x, y = QuestPlace(info.questID)
			local continent, wx, wy
			if map and x and y then continent, wx, wy = ToWorld(map, x, y) end
			for _, s in ipairs(continent and spots or {}) do
				local far = s.wx and s.continent == continent and Distance(s.wx, s.wy, wx, wy) or math.huge
				if far < near then best, near = s, far end
			end
		end
	end
	return best
end

-- Quête de donjon : le jeu ne donne pas d'endroit, mais elle est rangée sous le nom du donjon dans le journal. On guide vers l'entrée.
-- instance = carte;x;y, tiré de PixelHub_Gear/Data.lua.
local DOORS = {
	[33] = "1421;0.4472;0.6777", [34] = "1429;0.1981;0.3555", [36] = "1436;0.3816;0.7748", [43] = "1413;0.4769;0.3498", [47] = "1413;0.4227;0.8987",
	[48] = "1440;0.1650;0.1103", [70] = "1418;0.3521;0.1029", [90] = "1426;0.1767;0.3915", [109] = "1435;0.7730;0.3592", [129] = "1413;0.5091;0.9288",
	[189] = "1420;0.8508;0.3138", [209] = "1446;0.3873;0.1990", [229] = "1428;0.3299;0.2517", [230] = "1427;0.2715;0.7248", [249] = "1445;0.5290;0.7771",
	[289] = "1422;0.6905;0.7297", [329] = "1423;0.2609;0.1044", [349] = "1443;0.2910;0.6287", [389] = "1454;0.5296;0.4887", [429] = "1444;0.6204;0.3327",
	[2959] = "1421;0.6960;0.4610", [2998] = "1437;0.2450;0.7340", [2999] = "1420;0.6330;0.6750", [3065] = "1455;0.7710;0.5130",
}
local function Plain(name)
	return (name:lower():gsub("^les? ", ""):gsub("^la ", ""):gsub("^l['’]", ""):gsub("^the ", ""))
end
local function Door(quest)
	local index = C_QuestLog.GetHeaderIndexForQuest(quest)
	local info = index and C_QuestLog.GetInfo(index)
	local place = info and info.title and Plain(info.title)
	if not place or place == "" then return end
	for id, spot in pairs(DOORS) do
		local name = GetRealZoneText(id)
		if name and name ~= "" and Plain(name) == place then
			local map, x, y = strsplit(";", spot)
			return tonumber(map), tonumber(x), tonumber(y), info.title
		end
	end
end

local function FindGoal()
	if chosen and C_SuperTrack.GetSuperTrackedQuestID() ~= chosen then chosen = nil end
	local point = not chosen and Points()[1]
	if point then
		return { quest = 0, point = point, title = point.title, continent = point.continent, wx = point.wx, wy = point.wy }
	end
	local quest = C_SuperTrack.GetSuperTrackedQuestID()
	local title, map, x, y, door, known
	if quest and quest > 0 then
		title = C_QuestLog.GetTitleForQuestID(quest) or L["ta quête"]
		map, x, y = QuestPlace(quest)
		if not (map and x and y) then
			map, x, y = ns.QuestSpotKnown(quest)
			known = map ~= nil
		end
		if not (map and x and y) then map, x, y, door = Door(quest) end
	elseif ns.Opt(KEY, "waypoint") and C_SuperTrack.IsSuperTrackingUserWaypoint() then
		local point = C_Map.GetUserWaypoint()
		if point then title, map, x, y = L["ton repère"], point.uiMapID, point.position.x, point.position.y end
	end
	if not title then return nil end
	local continent, wx, wy
	if map and x and y then continent, wx, wy = ToWorld(map, x, y) end
	if quest and quest > 0 and continent and continent ~= Player() then
		-- But sur un autre continent : le jeu connaît parfois l'étape à prendre ici (zeppelin, bateau, portail).
		local m, a, b = C_QuestLog.GetNextWaypoint(quest)
		if m and a and b then
			local c, sx, sy = ToWorld(m, a, b)
			if c and c == Player() then map, x, y, continent, wx, wy = m, a, b, c, sx, sy end
		end
	end
	return { quest = quest or 0, title = title, map = map, x = x, y = y, continent = continent, wx = wx, wy = wy, door = door, known = known }
end

---------------------------------------------------------------- trajet
local cancelSearch, cancelPlan

local function CancelSearch()
	if cancelSearch then cancelSearch() end
	if cancelPlan then cancelPlan() end
	cancelSearch, cancelPlan, waiting = nil, nil, false
end

-- Le terrain (une vingtaine de Mo par continent) n'est chargé que si un trajet en a besoin.
local terrain = false
local function LoadTerrain(continent)
	if not terrain then
		terrain = true
		if not PixelHubTerrain then C_AddOns.LoadAddOn("PixelHub_Terrain") end
	end
	return PixelHubTerrain and PixelHubTerrain.Has(continent)
end

-- Aucun trajet trouvé : on réessaie de moins en moins souvent, ou dès que tu as bougé.
local fails, failX, failY = 0, 0, 0
local charted = false -- ce continent a un relevé de terrain
-- Le calcul va vite tant que le joueur attend de pouvoir partir, plus doucement pour la suite, et se fait oublier en combat ou après un échec.
local legs = 0 -- morceaux exacts déjà trouvés
local function Pace()
	if not PixelHubTerrain or not PixelHubTerrain.Hurry then return end
	local busy = waiting and fails == 0 and not InCombatLockdown()
	PixelHubTerrain.Hurry(busy and (legs < 2 and (not route or route.draft) and 12 or 5) or nil)
end

-- Distance de chaque point jusqu'à l'arrivée, comptée une seule fois.
local function Count(points)
	points[#points].rest = 0
	for i = #points - 1, 1, -1 do points[i].rest = points[i + 1].rest + Distance(points[i][1], points[i][2], points[i + 1][1], points[i + 1][2]) end
	return points
end

-- Y a-t-il un bateau, un zeppelin ou un tram qui vaille mieux que la marche ? direct : longueur à pied, si elle est connue.
-- Si oui, le but devient le quai de départ ; le vrai but attend dans goal.final. Sinon, on appelle Walk.
local function Plan(target, direct, Walk)
	local continent, px, py = Player()
	if not continent or not LoadTerrain(continent) then return Walk() end
	local over
	local stop = ns.PlanTrip({ continent = continent, wx = px, wy = py }, target, direct, target.ban, function(step)
		over, cancelPlan = true, nil
		if target ~= goal then return end
		if not step then return Walk() end
		CancelSearch()
		goal, route, sketch, retryAt, fails = { quest = target.quest, title = step.title, continent = step.continent, wx = step.wx, wy = step.wy, final = target, step = step }, nil, nil, 0, 0
		if target.talk then
			target.talk = nil
			ns.Print((L["« %s » : %s"]):format(target.title, step.say))
		end
		C_Timer.After(0, function() if ns.Active(KEY) then Check() end end)
	end)
	if not over then cancelPlan = stop end
end

-- D'abord une esquisse de tout le trajet, montrée aussitôt sur la carte. Puis le trajet exact, par morceaux de LEG yards le long de l'esquisse :
-- le premier suffit pour partir, et l'ensemble demande deux fois moins de calcul que d'un seul coup, pour la même longueur.
local LEG = 900
local function RequestRoute(px, py)
	local target = goal
	if fails > 0 and Distance(px, py, failX, failY) > 80 then fails, retryAt = 0, 0 end
	if waiting or GetTime() < retryAt or not PixelHubTerrain and InCombatLockdown() then return end
	charted = LoadTerrain(target.continent)
	if not charted then return end
	waiting, retryAt, legs = true, GetTime() + 4, 0
	local roads, exact, rough, stop = ns.Opt(KEY, "roads"), {}, {}, nil
	cancelSearch = function() if stop then stop() end end

	local function Done()
		cancelSearch, waiting, sketch = nil, false, nil
		Pace()
	end
	local function Fail()
		Done()
		route = nil
		if target.step then -- ce quai est hors d'atteinte : une autre traversée, ou à pied
			local final = target.final
			final.ban = final.ban or {}
			final.ban[target.step.index], final.planned, final.judged, final.lost = true, nil, nil, nil
			goal, retryAt = final, 0
			return
		end
		fails, failX, failY = fails + 1, px, py
		retryAt = GetTime() + (fails == 1 and #rough > 0 and 0 or math.min(60, 4 * 2 ^ fails)) -- par morceaux, il a pu se tromper d'étage : on retente d'un seul tenant
		if not target.lost then -- vraiment introuvable à pied : un ascenseur, un bateau ?
			target.lost = true
			return Plan(target, nil, function() end)
		end
		if fails == 2 and not target.told then
			target.told = true
			ns.Print((L["aucun trajet à pied trouvé vers « %s » : la flèche donne la direction, à vol d'oiseau."]):format(target.title))
		end
	end
	local function Finish()
		Done()
		fails, route = 0, Count(exact)
		-- Le moteur s'arrête au plus près quand le but est hors d'atteinte (corniche, étage, bâtiment fermé).
		local gap = Distance(exact[#exact][1], exact[#exact][2], target.wx, target.wy)
		route.gap = gap > GAP and gap or 0
		if route.gap > 300 and not target.step and not target.lost then -- une île ? on cherche un bateau
			target.lost = true
			return Plan(target, route[1].rest + gap * 4, function() end)
		end
		if route.gap > 0 and not target.told and not target.step then
			target.told = true
			ns.Print((L["le trajet s'arrête à %d m de « %s » : la fin n'est pas accessible à pied d'après mon relevé."]):format(gap, target.title))
		end
	end
	-- Les morceaux exacts, puis le reste de l'esquisse.
	local function Draft(from)
		local points = { draft = true }
		for i, p in ipairs(exact) do points[i] = { p[1], p[2] } end
		for i = from + 1, #rough do table.insert(points, { rough[i][1], rough[i][2], rough = true }) end
		route, sketch = Count(points), nil
	end
	-- L'étape suivante de l'esquisse, à LEG yards ou plus ; nil : droit au but. Une fin trop courte est jointe au dernier morceau.
	local function Next(from)
		local far = 0
		for i = from + 1, #rough - 1 do
			far = far + Distance(rough[i - 1][1], rough[i - 1][2], rough[i][1], rough[i][2])
			if far >= LEG then
				return Distance(rough[i][1], rough[i][2], target.wx, target.wy) >= LEG / 3 and i or nil
			end
		end
	end
	-- Un morceau : d'un point (z : son étage) à l'étape « to », ou droit au but si « to » est absent.
	-- L'esquisse ignore les étages : dans un tunnel, une étape peut être introuvable, et le moteur fouillerait tout le continent. On passe alors à la suivante.
	local turn, skipped = 0, 0
	local function Leg(x, y, z, to)
		turn = turn + 1
		local mine, tx, ty = turn, target.wx, target.wy
		if to then tx, ty = rough[to][1], rough[to][2] end
		local function Skip()
			skipped = skipped + 1
			Leg(x, y, z, skipped < 3 and Next(to) or nil)
		end
		stop = PixelHubTerrain.Walk(target.continent, x, y, tx, ty, roads, function(found)
			if target ~= goal or mine ~= turn then return end
			local last = found and #found > 1 and found[#found]
			if to and not (last and Distance(last.x, last.y, tx, ty) <= GAP) then return Skip() end
			if not last then return Fail() end
			for i, w in ipairs(found) do
				if i > 1 or #exact == 0 then table.insert(exact, { w.x, w.y }) end
			end
			legs, skipped = legs + 1, 0
			if not to then return Finish() end
			Draft(to)
			Pace()
			Leg(last.x, last.y, last.z, Next(to))
		end, z)
		if to then
			C_Timer.After(2, function()
				if target ~= goal or mine ~= turn or not waiting then return end
				stop()
				Skip()
			end)
		end
	end

	if not PixelHubTerrain.Sketch or fails > 0 or Distance(px, py, target.wx, target.wy) < 300 then
		Leg(px, py)
	else
		stop = PixelHubTerrain.Sketch(target.continent, px, py, target.wx, target.wy, roads, function(found, reason)
			if target ~= goal then return end
			if not found or #found < 3 then
				if reason ~= "unreachable" or target.step or target.judged then return Leg(px, py) end
				target.judged = true
				return Plan(target, nil, function() Leg(px, py) end)
			end
			local yards, first = 0, nil
			for i, w in ipairs(found) do
				rough[i] = { w.x, w.y }
				if i > 1 then yards = yards + Distance(rough[i - 1][1], rough[i - 1][2], w.x, w.y) end
				if not first and i < #found and yards >= LEG * 0.6 then first = i end
			end
			if not route then
				sketch = { yards = yards }
				for i, p in ipairs(rough) do sketch[i] = { p[1], p[2] } end
			end
			if yards < 2500 or target.step or target.judged then return Leg(px, py, nil, first) end
			target.judged = true
			Plan(target, yards, function() Leg(px, py, nil, first) end)
		end)
	end
	Pace()
end

-- Ce qu'il reste à parcourir depuis le joueur, son écart au trajet, et la longueur.
local function Remaining(px, py)
	if not route then return { { px, py }, { goal.wx, goal.wy } }, 0, Distance(px, py, goal.wx, goal.wy) end
	local best, at, bx, by = math.huge, 1, px, py
	for i = 1, #route - 1 do
		local a, b = route[i], route[i + 1]
		local dx, dy = b[1] - a[1], b[2] - a[2]
		local len = dx * dx + dy * dy
		local t = len > 0 and math.max(0, math.min(1, ((px - a[1]) * dx + (py - a[2]) * dy) / len)) or 0
		local x, y = a[1] + t * dx, a[2] + t * dy
		local d = (px - x) * (px - x) + (py - y) * (py - y)
		if d < best then best, at, bx, by = d, i, x, y end
	end
	best = math.sqrt(best)
	local points = { { px, py }, { bx, by } }
	for i = at + 1, #route do table.insert(points, route[i]) end
	local after = route[math.min(at + 1, #route)]
	return points, best, best + Distance(bx, by, after[1], after[2]) + after.rest + (route.gap or 0)
end

---------------------------------------------------------------- billes
local function NewLayer()
	local layer = CreateFrame("Frame")
	layer.beads, layer.used = {}, 0
	function layer:Begin() self.used = 0 end
	function layer:Bead(x, y, size, point, alpha)
		self.used = self.used + 1
		local b = self.beads[self.used]
		if not b then
			b = self:CreateTexture(nil, "OVERLAY")
			Paint(b, Color())
			self.beads[self.used] = b
		end
		b:SetSize(size, size)
		b:SetPoint("CENTER", self, point, x, y)
		b:SetAlpha(alpha)
		b:Show()
	end
	function layer:Finish()
		for i = self.used + 1, #self.beads do self.beads[i]:Hide() end
	end
	return layer
end

-- Pose une bille tous les « step » le long d'une ligne brisée. Emit renvoie false pour arrêter.
local function Along(points, step, phase, Emit)
	local offset, travelled, guard = phase, 0, 0
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local len = Distance(a[1], a[2], b[1], b[2])
		while offset <= len and len > 0 do
			guard = guard + 1
			local t = offset / len
			if guard > 6000 or Emit(a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, travelled + offset) == false then return end
			offset = offset + step
		end
		offset, travelled = offset - len, travelled + len
	end
end

local function Phase(step)
	return ns.Opt(KEY, "flow") and (GetTime() * 0.9 % 1) * step or 0
end

local function NewMark()
	local mark = CreateFrame("Frame", nil, world)
	mark:SetSize(30, 30)
	local pin = mark:CreateTexture(nil, "ARTWORK")
	pin:SetAllPoints()
	pin:SetAtlas("Waypoint-MapPin-Tracked")
	mark.number = ns.Text(mark, 12, nil, "CENTER")
	mark.number:SetPoint("BOTTOM", mark, "TOP", 0, -2)
	return mark
end

-- Pose un calque sur la carte. Renvoie sa vue et une fonction : monde (yards) -> pixels du calque.
function OpenWorld(layer)
	local map = WorldMapFrame
	local canvas = map:GetCanvas()
	local w, h, zoom = canvas:GetWidth(), canvas:GetHeight(), map:GetCanvasScale()
	if not zoom or zoom <= 0 or w <= 0 then return end
	if layer.canvas ~= canvas then
		layer.canvas = canvas
		layer:SetParent(canvas)
		layer:SetAllPoints(canvas)
	end

	local stitched = OpenMapAPI and OpenMapAPI.IsStitched and OpenMapAPI.CanvasFromWorldPos and OpenMapAPI.IsStitched()
	local levels = map:GetPinFrameLevelsManager()
	local level = levels and levels:GetValidFrameLevel("PIN_FRAME_LEVEL_AREA_POI") or canvas:GetFrameLevel() + 1
	if stitched and OpenMapAPI.ArtTopLevel then level = math.max(level, (OpenMapAPI.ArtTopLevel() or 0) + 1) end
	layer:SetFrameLevel(level)

	local shown = map:GetMapID()
	return { map = map, canvas = canvas, zoom = zoom, shown = shown, stitched = stitched, width = w, height = h }, function(continent, wx, wy)
		local x, y
		if stitched then
			x, y = OpenMapAPI.CanvasFromWorldPos(continent, wx, wy)
		else
			local _, pos = C_Map.GetMapPosFromWorldPos(continent, CreateVector2D(wx, wy), shown)
			if pos then x, y = pos:GetXY() end
		end
		if x and y then return x * w, -y * h end
	end
end

-- Tes points, numérotés s'il y en a plusieurs. Taille constante quel que soit le zoom.
local function DrawMarks(view, Project)
	local list, mine = Points(), #Points()
	-- Le jeu n'affiche rien au bout du tracé (lieu caché, entrée de donjon, quai) : sans repère, il aurait l'air de ne mener à rien.
	if goal and goal.wx and (goal.known or goal.door or goal.step) then
		list = { unpack(list) }
		table.insert(list, goal)
	end
	for i, point in ipairs(list) do
		local x, y = Project(point.continent, point.wx, point.wy)
		local mark = marks[i] or NewMark()
		marks[i] = mark
		mark:SetShown(x ~= nil)
		if x then
			mark:SetScale(1 / view.zoom)
			mark:ClearAllPoints()
			mark:SetPoint("BOTTOM", world, "TOPLEFT", x * view.zoom, y * view.zoom)
			mark.number:SetText(mine > 1 and i <= mine and i or "")
		end
	end
	for i = #list + 1, #marks do marks[i]:Hide() end
end

-- Les points du trajet ne bougent pas sur une carte donnée : leur place n'est calculée qu'une fois (« stamp » : la carte en cours).
local stamp, seenMap, seenWidth, seenStitched, seenX, seenY = 0, nil, nil, nil, nil, nil
local function DrawWorld(view, Project, points, alpha)
	local map, canvas, zoom = view.map, view.canvas, view.zoom
	local onCanvas, solid = {}, nil -- solid : longueur du trajet exact ; après, ce n'est encore que l'esquisse
	if view.shown ~= seenMap or view.width ~= seenWidth or view.stitched ~= seenStitched then
		stamp, seenMap, seenWidth, seenStitched = stamp + 1, view.shown, view.width, view.stitched
	end
	-- La carte peut glisser sous le calque sans changer de numéro (OpenMap) : le but sert de témoin.
	local ex, ey = Project(goal.continent, goal.wx, goal.wy)
	if ex ~= seenX or ey ~= seenY then stamp, seenX, seenY = stamp + 1, ex, ey end
	for _, p in ipairs(points) do
		local c = p.place
		if not c or c.stamp ~= stamp then
			local x, y = Project(goal.continent, p[1], p[2])
			c = { x, y, stamp = stamp }
			p.place = c
		end
		if p.rough and not solid then
			solid = 0
			for i = 2, #onCanvas do solid = solid + Distance(onCanvas[i - 1][1], onCanvas[i - 1][2], onCanvas[i][1], onCanvas[i][2]) end
		end
		if c[1] then table.insert(onCanvas, c) end -- un point hors de cette carte n'efface pas les autres
	end

	-- Seule la partie visible de la carte reçoit des billes.
	local window, scale = map.ScrollContainer, canvas:GetEffectiveScale()
	local windowScale = window:GetEffectiveScale()
	local left = (window:GetLeft() * windowScale) / scale - canvas:GetLeft()
	local right = (window:GetRight() * windowScale) / scale - canvas:GetLeft()
	local top = (window:GetTop() * windowScale) / scale - canvas:GetTop()
	local bottom = (window:GetBottom() * windowScale) / scale - canvas:GetTop()
	local step, size = 13 / zoom, 10 / zoom
	Along(onCanvas, step, Phase(step), function(x, y, far)
		if x >= left and x <= right and y <= top and y >= bottom then world:Bead(x, y, size, "TOPLEFT", alpha or solid and far > solid and 0.55 or 1) end
		return world.used < 500
	end)
end

-- Minicarte : demi-largeur, test « dans la carte », et conversion monde -> pixels depuis le centre.
function ns.MiniView(px, py)
	local radius = C_Minimap.GetViewRadius()
	if not radius or radius <= 0 then return end
	local half = Minimap:GetWidth() / 2
	local perYard, edge = half / radius, half * 0.94
	local facing = GetCVar("rotateMinimap") == "1" and ns.Readable(GetPlayerFacing()) or 0
	local cos, sin = math.cos(facing), math.sin(facing)
	local square = GetMinimapShape and GetMinimapShape() == "SQUARE"
	return half, function(x, y)
		if square then return math.abs(x) < edge and math.abs(y) < edge end
		return x * x + y * y < edge * edge
	end, function(wx, wy)
		local up, right = (wx - px) * perYard, (py - wy) * perYard
		return right * cos + up * sin, up * cos - right * sin
	end
end

-- Le joueur court rarement pile sur le trajet : les billes partent de lui et le rejoignent en douceur, au lieu de défiler à côté.
local function Join(points, length)
	local p, b = points[1], points[2]
	local ox, oy, reach = p[1] - b[1], p[2] - b[2], math.min(60, length * 0.7)
	if not route or #points < 3 or reach < 6 or ox * ox + oy * oy < 1 then return points end
	local out, done = { p }, 0
	for i = 2, #points - 1 do
		local a, c = points[i], points[i + 1]
		local len = Distance(a[1], a[2], c[1], c[2])
		local at = 0
		while done + at < reach and at < len do
			local t, k = at / len, 1 - (done + at) / reach
			if done + at > 0 then table.insert(out, { a[1] + (c[1] - a[1]) * t + ox * k, a[2] + (c[2] - a[2]) * t + oy * k }) end
			at = at + 6
		end
		done = done + len
		if done >= reach or i == #points - 1 then
			for j = i + 1, #points do table.insert(out, points[j]) end
			return out
		end
	end
	return out
end

local function DrawMini(points, px, py, length)
	local half, Inside, Project = ns.MiniView(px, py)
	if not half then return end
	points = Join(points, length)
	-- Seul le début du trajet tient sur la minicarte : inutile de convertir le reste.
	local flat, length = {}, 0
	for i, p in ipairs(points) do
		flat[i] = { Project(p[1], p[2]) }
		if i > 1 then length = length + Distance(flat[i - 1][1], flat[i - 1][2], flat[i][1], flat[i][2]) end
		if length > half * 8 + 24 then break end
	end
	Along(flat, 12, 8 + Phase(12), function(x, y, travelled)
		if Inside(x, y) then mini:Bead(x, y, 9, "CENTER", 1) end
		return travelled < half * 8 and mini.used < 80
	end)
end

---------------------------------------------------------------- distance et temps
local function Clock(seconds)
	seconds = math.max(1, math.floor(seconds + 0.5))
	if seconds < 60 then return ("%d s"):format(seconds) end
	return ("%d min %02d"):format(math.floor(seconds / 60), seconds % 60)
end

local function BuildHud()
	hud = CreateFrame("Frame", nil, UIParent)
	hud:SetSize(210, 46)
	hud:SetFrameStrata("LOW")
	ns.Movable(hud, "path", "TOP", 0, -48, L["Guidage"])
	ns.Skin(hud, false, 0.85)
	hud.arrow = hud:CreateTexture(nil, "ARTWORK")
	hud.arrow:SetSize(34, 34)
	hud.arrow:SetPoint("LEFT", 7, 0)
	hud.arrow:SetTexture(ARROW)
	hud.title = ns.Text(hud, 12, ns.C.dim)
	hud.title:SetPoint("TOPLEFT", 48, -8)
	hud.title:SetSize(154, 13)
	hud.info = ns.Text(hud, 14)
	hud.info:SetPoint("BOTTOMLEFT", 48, 8)
end

-- Le point du trajet situé « ahead » yards devant le joueur : la flèche anticipe les virages.
local function Ahead(points, ahead)
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local len = Distance(a[1], a[2], b[1], b[2])
		if len >= ahead and len > 0 then
			local t = ahead / len
			return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
		end
		ahead = ahead - len
	end
	return points[#points][1], points[#points][2]
end

local function DrawHud(points, px, py, length)
	-- À l'arrêt, on compte la vitesse de course.
	local speed, run = GetUnitSpeed("player")
	speed, run = ns.Readable(speed) or 0, ns.Readable(run) or 7
	hud.speed = speed > 1 and speed or hud.speed or run
	-- Le texte ne change que quelques fois par seconde.
	local now = GetTime()
	if hud.shown ~= goal or now - (hud.at or 0) >= 0.2 then
		hud.shown, hud.at = goal, now
		hud.title:SetText(goal.title)
		-- Sans trajet, seule la distance à vol d'oiseau est vraie : on le dit, et on n'annonce pas de temps.
		hud.info:SetText(not route and waiting and fails == 0 and (sketch and "|cffffd15c~ " .. math.floor(sketch.yards / 100 + 0.5) * 100 .. " m|r   " or "") .. L["calcul du trajet..."] or route and ((route.draft and "|cffffd15c~ %d m|r   %s" or "|cffffd15c%d m|r   %s")):format(length, Clock(length / math.max(1, hud.speed))) or (L["|cffffd15c%d m|r à vol d'oiseau"]):format(length))
	end
	local facing = ns.Readable(GetPlayerFacing())
	hud.arrow:SetShown(facing ~= nil)
	if facing then
		local tx, ty = Ahead(points, 22)
		if route and (route.gap or 0) > 0 and length - route.gap < 22 then tx, ty = goal.wx, goal.wy end -- au bout du trajet : le but lui-même
		hud.arrow:SetRotation(math.atan2(ty - py, tx - px) - facing)
	end
	hud:Show()
end

---------------------------------------------------------------- suivi
local function Describe()
	if not ns.Active(KEY) then return "" end
	if not goal then return L["Clique sur une quête pour la suivre, ou fais Maj + clic droit sur la carte pour poser un point."] end
	if not goal.wx then return (L["Le jeu ne donne pas l'emplacement de « %s »."]):format(goal.title) end
	local continent = Player()
	if not continent then return L["Position inconnue ici (donjon ?)."] end
	if continent ~= goal.continent then return (L["« %s » est sur un autre continent."]):format(goal.title) end
	local how = route and L["Trajet à pied"] or waiting and L["Calcul du trajet"]
		or PixelHubTerrain and L["Ligne droite : aucun trajet à pied trouvé"]
		or L["Ligne droite : le dossier PixelHub_Terrain manque ou est désactivé"]
	local more = goal.point and #Points() - 1 or 0
	return (L["Destination : %s%s\n%s."]):format(goal.title, more > 0 and (L[" (puis %d autre%s)"]):format(more, more > 1 and "s" or "") or "", how)
end

-- Une fois par seconde : l'objectif a-t-il changé, le joueur s'est-il écarté ?
local lastC, lastX, lastY -- où était le joueur au dernier passage
function Check()
	local new, was = FindGoal(), goal and (goal.final or goal)
	local same = was and new and was.quest == new.quest and was.point == new.point and was.continent == new.continent
		and (was.wx == new.wx or was.wx and new.wx and Distance(was.wx, was.wy, new.wx, new.wy) < 5)
	local here, hx, hy = Player()
	if here then
		local step = goal and goal.step
		if step and same then
			-- Arrivé de l'autre côté (autre continent, bond, ou près de la sortie) : on repart de là.
			local jumped = lastC and (here ~= lastC or Distance(hx, hy, lastX, lastY) > 300)
			local out, lift = step.out, step.kind == "lift"
			local far = here == goal.continent and Distance(hx, hy, goal.wx, goal.wy) or 0
			if lift and goal.boarded and far > 60 then
				same = false -- sorti de l'ascenseur, en haut ou en bas
			elseif here ~= goal.continent or jumped or goal.boarded and not lift and here == out.continent and Distance(hx, hy, out.wx, out.wy) < 150 then
				same = false
			else
				if far < (lift and 20 or 45) then
					goal.boarded = true
				elseif goal.boarded and far > 200 and (ns.Readable(GetUnitSpeed("player")) or 0) > 6 then
					goal.boarded = nil -- parti à pied : on y ramène
				end
			end
		end
		lastC, lastX, lastY = here, hx, hy
	end
	if not same then
		CancelSearch()
		goal, route, sketch, retryAt, fails = new, nil, nil, 0, 0
	end
	if goal and goal.wx then
		local continent, px, py = here, hx, hy
		if continent and continent ~= goal.continent then
			if goal.planned ~= continent and (PixelHubTerrain or not InCombatLockdown()) then
				local target = goal
				target.planned = continent -- par le tram, on change de monde sans être arrivé : à refaire de l'autre côté
				Plan(target, nil, function()
					if target.talk then ns.Print((L["« %s » est sur un autre continent."]):format(target.title)) end
				end)
			end
		elseif continent and not goal.boarded and not UnitOnTaxi("player") then
			local _, stray = Remaining(px, py)
			if not route or stray > STRAY then RequestRoute(px, py) end
		end
	end
	Pace()
	if status and status:IsVisible() then status:SetText(Describe()) end
end

-- Après un clic du joueur : on lui dit quelle traversée prendre, maintenant ou dès qu'elle est choisie.
function Tell()
	local target = goal and (goal.final or goal)
	if not target or not target.wx then return end
	if goal.step then
		ns.Print((L["« %s » : %s"]):format(target.title, goal.step.say))
	elseif Player() ~= target.continent and target.planned and not cancelPlan then
		ns.Print((L["« %s » est sur un autre continent."]):format(target.title))
	else
		target.talk = true
	end
end

local clock, idle = 0, false
local function Draw(_, elapsed)
	clock = clock + elapsed
	if clock < 0.05 then return end
	clock = 0
	-- Ni objectif, ni carte ouverte : tout est déjà effacé, rien à faire.
	local busy = goal and goal.wx or ns.editing or WorldMapFrame and WorldMapFrame:IsVisible()
	if not busy and idle then return end
	idle = not busy
	world:Begin()
	mini:Begin()
	local guided, reached = false, false
	local view, Project
	if WorldMapFrame and WorldMapFrame:IsVisible() then
		view, Project = OpenWorld(world)
		if view then DrawMarks(view, Project) end
	end
	if goal and goal.wx then
		local continent, px, py = Player()
		local near = continent == goal.continent and Distance(px, py, goal.wx, goal.wy) <= ARRIVED
		reached = near and goal.point ~= nil
		if goal.boarded and continent == goal.continent then
			near = true
			if ns.Opt(KEY, "hud") then
				guided, hud.shown = true, nil
				hud.title:SetText(goal.title)
				hud.info:SetText(L["embarque ici"])
				hud.arrow:Hide()
				hud:Show()
			end
		end
		if continent == goal.continent and not near then
			local points, _, length = Remaining(px, py)
			-- Pas de billes en ligne droite : elles te feraient courir dans une falaise. Sauf si le relevé de terrain manque.
			local drawn = route or not charted
			if drawn and ns.Opt(KEY, "world") and view then DrawWorld(view, Project, points) end
			if not route and sketch and ns.Opt(KEY, "world") and view then DrawWorld(view, Project, sketch, 0.55) end
			if drawn and ns.Opt(KEY, "mini") and Minimap:IsVisible() then DrawMini(points, px, py, length) end
			if ns.Opt(KEY, "hud") then guided = true; DrawHud(points, px, py, length) end
		end
	end
	world:Finish()
	mini:Finish()
	if not guided then
		-- Dans le mode Édition, le cadre reste visible pour que tu puisses le placer.
		local sample = ns.editing and ns.Opt(KEY, "hud")
		if sample then
			hud.title:SetText(L["Ta destination"])
			hud.info:SetText("|cffffd15c250 m|r   36 s")
			hud.arrow:Show()
			hud.shown = nil
		end
		hud:SetShown(sample)
	end
	if reached and goal.point == Points()[1] then Arrived() end
end

---------------------------------------------------------------- Maj + clic droit sur la carte
local function OnMapClick(map, mouse, x, y)
	if mouse ~= "RightButton" or not IsShiftKeyDown() or not ns.Active(KEY) or not ns.Opt(KEY, "points") then return false end
	local shown = map:GetMapID()
	if OpenMapAPI and OpenMapAPI.CursorPosition and OpenMapAPI.IsStitched() then
		-- La carte assemblée déborde de la carte du jeu : on demande la vraie zone à OpenMap.
		local u, v = OpenMapAPI.CursorPosition()
		shown = u and OpenMapAPI.MapAt(u, v)
		if not shown then return true end
		x, y = OpenMapAPI.MapFromWorld(shown, u, v)
	elseif shown and x and y then
		-- Sur la carte d'un continent, prendre la zone sous la souris.
		local zone = C_Map.GetMapInfoAtPosition(shown, x, y)
		local continent, wx, wy = ToWorld(shown, x, y)
		if zone and zone.mapID ~= shown and continent then
			local _, pos = C_Map.GetMapPosFromWorldPos(continent, CreateVector2D(wx, wy), zone.mapID)
			if pos then
				shown = zone.mapID
				x, y = pos:GetXY()
			end
		end
	end
	if not shown or not x or not y or x < 0 or x > 1 or y < 0 or y > 1 then return true end

	-- Sur un point existant : on l'enlève.
	local view, Project = OpenWorld(world)
	local continent, wx, wy = ToWorld(shown, x, y)
	if view and continent then
		local cx, cy = Project(continent, wx, wy)
		for i, point in ipairs(Points()) do
			local mx, my = Project(point.continent, point.wx, point.wy)
			-- La pointe est en bas de l'épingle : on vise son milieu.
			if cx and mx and Distance(cx, cy, mx, my + 14 / view.zoom) < 18 / view.zoom then
				RemovePoint(i)
				return true
			end
		end
	end
	AddPoint(shown, x, y)
	return true
end

local function WatchMap()
	WorldMapFrame:AddCanvasClickHandler(OnMapClick, 110)
end

-- /way, que beaucoup de sites utilisent, si aucun autre addon ne l'a pris.
ns.On("PLAYER_LOGIN", function()
	C_Timer.After(3, function()
		for name in pairs(SlashCmdList) do
			for i = 1, 5 do
				local command = _G["SLASH_" .. name .. i]
				if command and command:lower() == "/way" then return end
			end
		end
		SLASH_PIXELHUBWAY1 = "/way"
		SlashCmdList.PIXELHUBWAY = ns.PointCommand
	end)
end)

-- Cliquer sur une quête, c'est vouloir y aller : elle remplace le guidage en cours et passe devant tes points.
-- Le jeu suit aussi une quête tout seul (acceptée, rendue, arrivée en jeu) : là, on ne touche à rien.
local quiet = 0
local function Quiet(seconds) quiet = math.max(quiet, GetTime() + seconds) end
ns.On("QUEST_ACCEPTED", function() Quiet(1.5) end)
ns.On("QUEST_TURNED_IN", function() Quiet(1.5) end)
ns.On("PLAYER_ENTERING_WORLD", function() Quiet(5) end)
hooksecurefunc(C_SuperTrack, "SetSuperTrackedQuestID", function(quest)
	if not ns.db or not ns.Active(KEY) or not quest or quest <= 0 then return end
	C_Timer.After(0.1, function()
		if not ns.Active(KEY) or GetTime() < quiet or C_SuperTrack.GetSuperTrackedQuestID() ~= quest then return end
		chosen = quest
		local list = Points()
		for i = #list, 1, -1 do
			if list[i].guide then table.remove(list, i) end
		end
		Check()
		Tell()
		if goal and not goal.wx then ns.Print((L["Le jeu ne donne pas l'emplacement de « %s »."]):format(goal.title))
		elseif goal and goal.door then ns.Print((L["« %s » se passe dans un donjon (%s) : cap sur l'entrée."]):format(goal.title, goal.door))
		elseif goal and (goal.final or goal).known then ns.Print((L["le jeu ne montre pas où aller pour « %s ». D'après mes données, c'est au repère, au bout du tracé."]):format((goal.final or goal).title)) end
	end)
end)

local driver, ticker
ns.On("SUPER_TRACKING_CHANGED", function()
	if ns.Active(KEY) then C_Timer.After(0.1, function() if ns.Active(KEY) then Check() end end) end
end)

-- Un objectif est déjà suivi : le terrain se charge pendant l'écran de chargement plutôt qu'en jeu.
ns.On("PLAYER_ENTERING_WORLD", function()
	if not ns.Active(KEY) then return end
	local quest = C_SuperTrack.GetSuperTrackedQuestID()
	if Points()[1] or quest and quest > 0 then LoadTerrain((select(8, GetInstanceInfo()))) end
end)

ns.NewModule({
	key = KEY,
	icon = "Ability_Rogue_Sprint",
	art = "hunter-survival",
	group = L["Quêtes et carte"],
	name = L["Chemin"],
	desc = L["Des billes te guident vers la quête que tu suis, ou vers tes points. Maj + clic droit sur la carte pose un point, ou l'enlève."],
	default = true,
	options = {
		{ key = "world", name = L["Billes sur la carte"], default = true },
		{ key = "mini", name = L["Billes sur la minicarte"], default = true },
		{ key = "hud", name = L["Flèche, distance et temps restants à l'écran"], default = true },
		{ key = "roads", name = L["Suivre les routes plutôt que couper à travers champs"], default = true },
		{ key = "flow", name = L["Billes animées vers l'objectif"], default = true },
		{ key = "points", name = L["Maj + clic droit sur la carte pour poser un point"], default = true },
		{ key = "waypoint", name = L["Guider aussi vers mes repères de carte"], default = true },
	},
	Changed = function()
		CancelSearch()
		route, sketch, retryAt = nil, nil, 0
		Check()
	end,
	Enable = function()
		if not driver then
			world, mini = NewLayer(), NewLayer()
			BuildHud()
			hud.arrow:SetVertexColor(unpack(Color().rgb))
			mini:SetParent(Minimap)
			mini:SetAllPoints(Minimap)
			mini:SetFrameLevel(Minimap:GetFrameLevel() + 4)
			driver = CreateFrame("Frame")
			driver:SetScript("OnUpdate", Draw)
			if WorldMapFrame then WatchMap() else EventUtil.ContinueOnAddOnLoaded("Blizzard_WorldMap", WatchMap) end
		end
		world:Show()
		mini:Show()
		driver:Show()
		ticker = C_Timer.NewTicker(1, Check)
	end,
	Disable = function()
		ticker:Cancel()
		driver:Hide()
		world:Hide()
		mini:Hide()
		hud:Hide()
		CancelSearch()
		goal, route, sketch = nil, nil, nil
	end,
	BuildPage = function(page, anchor, width)
		local label = ns.Text(page, 13)
		label:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -10)
		label:SetText(L["Couleur des billes"])
		local marks = {}
		local function Mark()
			for key, mark in pairs(marks) do mark:SetShown(key == Color().key) end
		end
		for i, color in ipairs(COLORS) do
			local b = CreateFrame("Button", nil, page)
			b:SetSize(24, 24)
			b:SetPoint("LEFT", label, "LEFT", 120 + i * 32, 0)
			local ball = b:CreateTexture(nil, "ARTWORK")
			ball:SetSize(18, 18)
			ball:SetPoint("CENTER")
			Paint(ball, color)
			local mark = b:CreateTexture(nil, "BACKGROUND")
			mark:SetAllPoints()
			mark:SetColorTexture(1, 0.82, 0.36, 0.55)
			marks[color.key] = mark
			b:SetScript("OnClick", function()
				ns.db.modules[KEY].color = color.key
				if world then
					for _, layer in ipairs({ world, mini }) do
						for _, bead in ipairs(layer.beads) do Paint(bead, color) end
					end
					hud.arrow:SetVertexColor(unpack(color.rgb))
				end
				Mark()
			end)
		end
		Mark()
		status = ns.Text(page, 13, ns.C.gold)
		status:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -40)
		status:SetWidth(width)
		status:SetText(Describe())
		local clear = ns.Button(page, L["Effacer mes points"], 170, function()
			ClearPoints()
			status:SetText(Describe())
		end)
		clear:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -94)
		ns.Button(page, L["Choisir les sons"], 170, function() ns.ShowSounds("arrive") end):SetPoint("LEFT", clear, "RIGHT", 10, 0)
	end,
})
