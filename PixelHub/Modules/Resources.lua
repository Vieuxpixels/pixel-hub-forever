-- Ressources : où trouver tout ce qui touche aux métiers (cuir, minerai, herbe, poisson, plan...), et comment le fabriquer.
-- Les données sont dans PixelHub_Resources, chargé à la première recherche.
local _, ns = ...
local L = ns.L
local C = ns.C
local KEY = "resources"
local DOT = "Interface\\AddOns\\PixelHub\\bead_grey"
local KINDS = {
	K = { name = L["dépeçage"], rgb = { 1, 0.55, 0.20 } }, D = { name = L["butin"], rgb = { 1, 0.35, 0.30 } },
	O = { name = L["récolte"], rgb = { 0.40, 1, 0.45 } }, V = { name = L["marchand"], rgb = { 1, 0.88, 0.30 } },
	P = { name = L["pêche"], rgb = { 0.40, 0.75, 1 } },
}
local GENRES = { h = L["cueillette"], m = L["minage"], f = L["banc de poissons"], c = L["à ramasser"] }
-- Lignes de métier du jeu.
local SKILLS = { [129] = L["Secourisme"], [164] = L["Forge"], [165] = L["Travail du cuir"], [171] = L["Alchimie"], [182] = L["Herboristerie"],
	[185] = L["Cuisine"], [186] = L["Minage"], [197] = L["Couture"], [202] = L["Ingénierie"], [333] = L["Enchantement"], [356] = L["Pêche"],
	[393] = L["Dépeçage"] }
local ORDER = { K = 1, D = 1, O = 1, P = 2, V = 3 }
local ROWS, ROW, WIDTH = 11, 38, 440
local MOST_DOTS = 900

local window
local found          -- résultat en cours : { id, name, zones, list, points }
local view = "zone"  -- "zone", "world", "craft" ou "search"
local trail = {}     -- objets vus avant celui-ci, pour revenir en arrière
local zone           -- carte détaillée ; nil = celle du joueur
local places = {}    -- créatures et objets déjà lus

---------------------------------------------------------------- données
local function Data()
	if not PixelHubResources then C_AddOns.LoadAddOn("PixelHub_Resources") end
	return PixelHubResources
end

-- « nom;...|1411:x,y,x,y|1413:... »
local function Place(kind, id)
	local key = (kind == "O" and "o" or "c") .. id
	if places[key] == nil then
		local raw = (kind == "O" and Data().objects or Data().npcs)[id]
		if not raw then places[key] = false; return false end
		local head, rest = raw:match("^([^|]*)(.*)$")
		local place = { maps = {} }
		if kind == "O" then
			local name, genre, skill = head:match("^(.-);(.-);(%d+)$")
			place.name, place.genre, place.skill = name, genre, tonumber(skill)
		else
			local name, low, high, rank, camp = head:match("^(.-);(%d+);(%d+);(%d+);(.*)$")
			place.name, place.low, place.high, place.rank, place.camp = name, tonumber(low), tonumber(high), tonumber(rank), camp
		end
		for map, list in rest:gmatch("|(%d+):([^|]*)") do
			local spots = {}
			for x, y in list:gmatch("(%d+),(%d+)") do table.insert(spots, { tonumber(x) / 1000, tonumber(y) / 1000 }) end
			place.maps[tonumber(map)] = spots
		end
		places[key] = place
	end
	return places[key]
end

local function ZoneName(map)
	local info = map and C_Map.GetMapInfo(map)
	return info and info.name or L["Zone inconnue"]
end

-- Le module Pêche range ses prises par nom de zone.
local byName
local function MapByName(name)
	if not byName then
		byName = {}
		for _, info in ipairs(C_Map.GetMapChildrenInfo(947, Enum.UIMapType.Zone, true) or {}) do byName[info.name] = info.mapID end
	end
	return byName[name]
end

-- Lignes de l'onglet Fabrication : une par recette, puis une par composant.
local function Recipes(raw)
	local rows, names = {}, Data().items
	local function Name(id) return names[id] and names[id]:match("^(.-);") or C_Item.GetItemInfo(id) or L["Objet "] .. id end
	for kind, list in raw:gmatch("|([FA]):([^|]*)") do
		for skill, level, needs, last in list:gmatch("(%d+)/(%d+)/([^/,]*)/([^,]*)") do
			skill, level = SKILLS[tonumber(skill)] or L["Métier"], tonumber(level)
			if level > 1 then skill = skill .. " (" .. level .. ")" end
			local link = tonumber(last:match("^%d+"))
			if link == 0 then link = nil end
			if kind == "A" then
				table.insert(rows, { id = link, name = link and L["Apprend : "] .. Name(link) or L["Apprend un enchantement"], info = skill, head = true })
			else
				table.insert(rows, { id = link, name = skill, info = link and Name(link) or L["S'apprend chez un maître du métier"], head = true })
			end
			for id, count in needs:gmatch("(%d+)%*(%d+)") do
				table.insert(rows, { id = tonumber(id), name = Name(tonumber(id)), count = tonumber(count) })
			end
		end
	end
	return rows
end

-- Pour chaque zone : ses sources, leur niveau et un rendement estimé (nombre d'endroits x chance).
local function Search(id)
	local data = Data()
	if not data then return nil end
	local raw = data.items[id]
	local result = { id = id, zones = {}, points = 0 }
	local mine = (UnitFactionGroup("player")) == "Alliance" and "A" or "H"
	local level = UnitLevel("player")

	local function Add(map, row)
		local z = result.zones[map]
		if not z then
			z = { map = map, rows = {}, score = 0, weight = 0, levels = 0, low = 99, high = 0 }
			result.zones[map] = z
		end
		table.insert(z.rows, row)
		z.caught = z.caught or row.caught
		if row.kind == "V" or row.kind == "P" then return end
		local value = row.count * row.chance
		z.score = z.score + value
		if row.place.low then
			z.weight, z.levels = z.weight + value, z.levels + value * row.place.high
			if row.chance >= 0.02 then z.low, z.high = math.min(z.low, row.place.low), math.max(z.high, row.place.high) end
		end
	end

	if raw then
		local name, class, sub, rest = raw:match("^(.-);(%d+);(%d+)(.*)$")
		result.name, result.dust = name, class == "7" and sub == "12"
		result.craft = Recipes(rest)
		raw = rest
		for kind, list in raw:gmatch("|([KDOV]):([^|]*)") do
			for source in list:gmatch("[^,]+") do
				local who, chance = source:match("^(%d+)=?(%d*)$")
				local place = Place(kind, tonumber(who))
				local camp = place and place.camp or ""
				local friend = camp:find(mine, 1, true) ~= nil
				-- Pas de créature amie à tuer, ni de marchand du camp d'en face.
				if place and not (kind == "V" and camp ~= "" and not friend) and not ((kind == "K" or kind == "D") and friend) then
					for map, spots in pairs(place.maps) do
						Add(map, { kind = kind, place = place, chance = (tonumber(chance) or 0) / 1000, count = #spots, spots = spots, map = map })
					end
				end
			end
		end
	end
	-- La base ne connaît pas les poissons : on se sert de tes propres prises (module Pêche).
	local fished = ns.db.fishing and ns.db.fishing.zones or {}
	for name, z in pairs(fished) do
		local count = z.fish and z.fish[id]
		if count then
			local map = MapByName(name)
			if map then Add(map, { kind = "P", place = { name = L["Pêche"] }, chance = 0, caught = count, count = 0, spots = {}, map = map }) end
		end
	end
	if not raw and not next(result.zones) then return nil end

	result.name = result.name or (C_Item.GetItemInfo(id)) or L["Objet "] .. id
	result.list = {}
	for _, z in pairs(result.zones) do
		z.level = z.weight > 0 and z.levels / z.weight or nil
		z.hard = z.level ~= nil and z.level > level + 3
		z.rank = z.score * (z.hard and 0.02 or 1)
		table.sort(z.rows, function(a, b)
			if ORDER[a.kind] ~= ORDER[b.kind] then return ORDER[a.kind] < ORDER[b.kind] end
			if a.chance ~= b.chance then return a.chance > b.chance end
			return a.place.name < b.place.name
		end)
		for _, row in ipairs(z.rows) do result.points = result.points + row.count end
		table.insert(result.list, z)
	end
	table.sort(result.list, function(a, b)
		-- Tes coins de pêche passent devant.
		if a.caught ~= b.caught then return (a.caught or 0) > (b.caught or 0) end
		if a.rank ~= b.rank then return a.rank > b.rank end
		return a.map < b.map
	end)
	result.craft = result.craft or {}
	result.best = 0
	for _, z in ipairs(result.list) do result.best = math.max(result.best, z.rank) end
	return result
end

---------------------------------------------------------------- positions dans le monde
local corners = {}
local function World(map, x, y)
	local c = corners[map]
	if c == nil then
		-- Une zone est un rectangle : ses deux coins suffisent pour convertir tous ses points.
		local continent, ax, ay = ns.ToWorld(map, 0, 0)
		local _, bx, by = ns.ToWorld(map, 1, 1)
		c = continent and bx and { continent, ax, ay, bx - ax, by - ay } or false
		corners[map] = c
	end
	if c then return c[1], c[2] + y * c[4], c[3] + x * c[5] end
end

ns.RecipePlace, ns.RecipeZone, ns.RecipeWorld = Place, ZoneName, World

-- Tous les points de la recherche, les plus rentables d'abord.
local function Points()
	if not found.dots then
		found.dots = {}
		for _, z in ipairs(found.list) do
			for _, row in ipairs(z.rows) do
				for _, s in ipairs(row.spots) do
					local continent, wx, wy = World(z.map, s[1], s[2])
					if continent then
						table.insert(found.dots, { continent = continent, wx = wx, wy = wy, row = row, chance = row.chance })
					end
				end
			end
		end
		table.sort(found.dots, function(a, b) return a.chance > b.chance end)
	end
	return found.dots
end

local function Guide(row)
	local continent, px, py = ns.PlayerWorld()
	local best, bx, by, bc
	for _, s in ipairs(row.spots) do
		local c, wx, wy = World(row.map, s[1], s[2])
		if c then
			local far = c == continent and (wx - px) ^ 2 + (wy - py) ^ 2 or math.huge
			if not best or far < best then best, bx, by, bc = far, wx, wy, c end
		end
	end
	if best then ns.GuideTo(row.place.name, bc, bx, by) end
end

---------------------------------------------------------------- points sur la carte et la minicarte
local big, small, driver
local drawn, zoomed          -- drawn : carte déjà dessinée, false = à refaire, nil = rien d'affiché
local close, closeAt = {}, 0 -- points proches du joueur, relevés chaque seconde

local function Dot(layer, i, kind)
	local dot = layer.dots[i]
	if not dot then
		dot = layer:CreateTexture(nil, "OVERLAY")
		dot:SetTexture(DOT)
		layer.dots[i] = dot
	end
	dot:SetVertexColor(unpack(KINDS[kind].rgb))
	return dot
end

local function HideFrom(layer, first)
	for i = first, #layer.dots do layer.dots[i]:Hide() end
end

local tip = false
local function Hover(view_)
	local best, near = nil, (9 / view_.zoom) ^ 2
	if view_.map.ScrollContainer:IsMouseOver() then
		local scale = view_.canvas:GetEffectiveScale()
		local cx, cy = GetCursorPosition()
		cx, cy = cx / scale - view_.canvas:GetLeft(), cy / scale - view_.canvas:GetTop()
		for _, p in ipairs(big.shown) do
			local far = (p.x - cx) ^ 2 + (p.y - cy) ^ 2
			if far < near then best, near = p.row, far end
		end
	end
	if best and (tip or not GameTooltip:IsShown()) then
		tip = true
		GameTooltip:SetOwner(UIParent, "ANCHOR_CURSOR")
		GameTooltip:SetText(best.place.name)
		if best.place.low and best.kind ~= "V" then
			GameTooltip:AddLine((L["Niveau %s%s"]):format(best.place.low == best.place.high and best.place.low or best.place.low .. "-" .. best.place.high, best.place.rank == 1 and L[" élite"] or ""), 1, 1, 1)
		end
		GameTooltip:AddLine(best.kind == "V" and L["Vend : "] .. found.name
			or (L["%s : %d %% (%s)"]):format(found.name, math.max(1, best.chance * 100 + 0.5), KINDS[best.kind].name), 1, 0.82, 0.36)
		GameTooltip:Show()
	elseif not best and tip then
		tip = false
		GameTooltip:Hide()
	end
end

local function DrawBig()
	if not found or not ns.Opt(KEY, "map") or not WorldMapFrame or not WorldMapFrame:IsVisible() then
		if drawn ~= nil then HideFrom(big, 1); drawn = nil end
		if tip then tip = false; GameTooltip:Hide() end
		return
	end
	local v, Project = ns.OpenWorld(big)
	if not v then return end
	local key = found.id .. ":" .. tostring(v.shown) .. ":" .. tostring(v.stitched) .. ":" .. v.width
	if key ~= drawn then
		-- Les positions ne dépendent ni du zoom ni du défilement : on ne les calcule qu'une fois par carte.
		drawn, zoomed = key, nil
		big.shown = {}
		for _, p in ipairs(Points()) do
			if #big.shown >= MOST_DOTS then break end
			local x, y = Project(p.continent, p.wx, p.wy)
			if x and (v.stitched or x >= 0 and x <= v.width and y <= 0 and y >= -v.height) then
				table.insert(big.shown, { x = x, y = y, row = p.row })
				local dot = Dot(big, #big.shown, p.row.kind)
				dot:SetPoint("CENTER", big, "TOPLEFT", x, y)
				dot:Show()
			end
		end
		HideFrom(big, #big.shown + 1)
	end
	if v.zoom ~= zoomed then
		zoomed = v.zoom
		for i = 1, #big.shown do big.dots[i]:SetSize(9 / v.zoom, 9 / v.zoom) end
	end
	Hover(v)
end

local function DrawSmall()
	local n = 0
	if found and ns.Opt(KEY, "mini") and Minimap:IsVisible() then
		local continent, px, py = ns.PlayerWorld()
		if continent then
			local half, Inside, Project = ns.MiniView(px, py)
			if GetTime() >= closeAt then
				closeAt = GetTime() + 1
				wipe(close)
				for _, p in ipairs(Points()) do
					if p.continent == continent and math.abs(p.wx - px) < 500 and math.abs(p.wy - py) < 500 then table.insert(close, p) end
				end
			end
			for _, p in ipairs(half and close or {}) do
				if n < 60 then
					local x, y = Project(p.wx, p.wy)
					if Inside(x, y) then
						n = n + 1
						local dot = Dot(small, n, p.row.kind)
						dot:SetSize(8, 8)
						dot:SetPoint("CENTER", small, "CENTER", x, y)
						dot:Show()
					end
				end
			end
		end
	end
	if n > 0 or small.used then HideFrom(small, n + 1) end
	small.used = n > 0
end

local function StartDrawing()
	if driver then return end
	big, small = CreateFrame("Frame"), CreateFrame("Frame", nil, Minimap)
	big.dots, small.dots, big.shown = {}, {}, {}
	small:SetAllPoints(Minimap)
	small:SetFrameLevel(Minimap:GetFrameLevel() + 3)
	driver = CreateFrame("Frame")
	local clock = 0
	driver:SetScript("OnUpdate", function(_, elapsed)
		clock = clock + elapsed
		if clock < 0.1 then return end
		clock = 0
		DrawBig()
		DrawSmall()
	end)
end

---------------------------------------------------------------- fenêtre
local function MyZone()
	return ns.Readable(C_Map.GetBestMapForUnit("player"))
end

local function OpenMap(map)
	if OpenMapAPI and OpenMapAPI.IsStitched and OpenMapAPI.IsStitched() and WorldMapFrame:IsShown() then
		local u, v = OpenMapAPI.WorldFromMap(map, 0.5, 0.5)
		if u then
			local _, _, now = OpenMapAPI.GetView()
			return OpenMapAPI.ShowWorld(u, v, math.max(now or 1, 8))
		end
	end
	if WorldMapFrame and WorldMapFrame:IsShown() then return WorldMapFrame:SetMapID(map) end
	if InCombatLockdown() then return ns.Print(L["la carte ne peut pas s'ouvrir en combat."]) end
	OpenWorldMap(map)
end

local function Plural(n, one, many) return ("%d %s"):format(n, n > 1 and many or one) end

local function FillSource(row, s)
	local p, mine = s.place, UnitLevel("player")
	local parts = {}
	if s.kind == "P" then
		table.insert(parts, L["tu en as pris "] .. s.caught .. L[" ici"])
	else
		if p.low and s.kind ~= "V" then
			local levels = p.low == p.high and p.low or p.low .. "-" .. p.high
			table.insert(parts, (L["%sNiv. %s%s|r"]):format(p.high > mine + 3 and "|cffff6a50" or "|cffb8b2a6", levels, p.rank == 1 and L[" élite"] or ""))
		end
		table.insert(parts, p.skill and p.skill > 1 and (L["%s (compétence %d)"]):format(GENRES[p.genre], p.skill) or GENRES[p.genre] or KINDS[s.kind].name)
		table.insert(parts, Plural(s.count, L["endroit"], L["endroits"]))
	end
	row.dot:SetTexture(DOT)
	row.dot:SetSize(14, 14)
	row.dot:Show()
	row.dot:SetVertexColor(unpack(KINDS[s.kind].rgb))
	row.name:SetText(p.name)
	row.info:SetText(table.concat(parts, "  -  "))
	row.value:SetText(s.kind == "V" and L["à vendre"] or s.kind == "P" and "" or s.chance < 0.01 and L["< 1 %"] or (L["%d %%"]):format(s.chance * 100 + 0.5))
	row.action = s.count > 0 and function() Guide(s) end or nil
	row.hint = s.count > 0 and L["Clic : te guider vers le plus proche"] or nil
end

local function FillZone(row, z)
	local mobs, nodes, sellers, fish = 0, 0, 0, false
	for _, s in ipairs(z.rows) do
		if s.kind == "V" then sellers = sellers + 1 elseif s.kind == "O" then nodes = nodes + s.count
		elseif s.kind == "P" then fish = true else mobs = mobs + 1 end
	end
	local parts = {}
	if z.high > 0 then table.insert(parts, (L["%sNiv. %s|r"]):format(z.hard and "|cffff6a50" or "|cffb8b2a6", z.low == z.high and z.low or z.low .. "-" .. z.high)) end
	if mobs > 0 then table.insert(parts, Plural(mobs, L["créature"], L["créatures"])) end
	if nodes > 0 then table.insert(parts, Plural(nodes, L["récolte"], L["récoltes"])) end
	if sellers > 0 then table.insert(parts, Plural(sellers, L["marchand"], L["marchands"])) end
	if fish then table.insert(parts, L["pêche"]) end
	row.dot:Hide()
	row.name:SetText(ZoneName(z.map) .. (z.map == MyZone() and L["  |cffffd15c(tu es ici)|r"] or ""))
	row.info:SetText(table.concat(parts, "  -  "))
	row.value:SetText(z.caught and "|cff5ad973" .. Plural(z.caught, L["pris"], L["pris"]) .. "|r" or z.hard and L["trop haut"] or z.score == 0 and "" or z.rank >= found.best * 0.6 and "|cff5ad973excellent|r"
		or z.rank >= found.best * 0.25 and L["bon"] or L["faible"])
	row.action = function() view, zone, window.offset = "zone", z.map, 0; window.Refresh(); if WorldMapFrame:IsShown() then OpenMap(z.map) end end
	row.hint = L["Clic : voir le détail de cette zone"]
end

local Show

local function ItemIcon(row, id)
	row.dot:SetShown(id ~= nil)
	if not id then return end
	row.dot:SetTexture(C_Item.GetItemIconByID(id) or "Interface\\Icons\\INV_Misc_QuestionMark")
	row.dot:SetSize(22, 22)
	row.dot:SetVertexColor(1, 1, 1)
end

-- Ouvre un autre objet depuis la fenêtre ; la flèche de retour ramène au précédent.
local function Follow(id)
	local from = found and found.id
	if from ~= id and Show(id) then
		if from then table.insert(trail, from) end
		window.Refresh()
	end
end

local function FillCraft(row, c)
	ItemIcon(row, c.id)
	row.name:SetText((c.head and "|cffffd15c" or "") .. c.name .. (c.head and "|r" or ""))
	if c.head then
		row.info:SetText(c.info)
		row.value:SetText(c.id and L["voir"] or "")
	else
		local have = C_Item.GetItemCount(c.id, true) or 0
		row.info:SetText(L["Composant"])
		row.value:SetText(("%s%d / %d|r"):format(have >= c.count and "|cff5ad973" or "|cffff6a50", have, c.count))
	end
	row.action = c.id and function() Follow(c.id) end or nil
	row.hint = c.id and L["Clic : où le trouver"] or nil
end

local function Plain(text) return ns.Plain(strtrim(text or "")) end

local function Matching(words)
	local list, data = {}, Data()
	for id, raw in pairs(data and data.items or {}) do
		local name, class = raw:match("^(.-);(%d+)")
		local at = Plain(name):find(words, 1, true)
		if at then
			-- D'abord les matières, puis les objets fabriqués, puis les plans.
			local sort = (class == "7" or class == "5" or class == "3") and 1 or class == "9" and 3 or 2
			table.insert(list, { id = id, name = name, at = at, sort = sort })
		end
	end
	table.sort(list, function(a, b)
		if a.sort ~= b.sort then return a.sort < b.sort end
		if a.at ~= b.at then return a.at < b.at end
		if a.name ~= b.name then return a.name < b.name end
		return a.id < b.id
	end)
	return list
end

function Show(id)
	local result = Search(id)
	if not result then return false end
	found, zone, closeAt = result, nil, 0
	if drawn then drawn = false end
	ns.db.resources = { tracked = id }
	view = result.zones[MyZone() or 0] and "zone" or #result.list == 0 and #result.craft > 0 and "craft" or "world"
	StartDrawing()
	if window then
		window.offset = 0
		window.search:SetText("")
		window.search:ClearFocus()
	end
	return true
end

local function Build()
	window = CreateFrame("Frame", "PixelHubResourcesFrame", UIParent)
	window:Hide()
	window:SetSize(WIDTH, 150 + ROWS * ROW + 56)
	window:SetFrameStrata("HIGH")
	window:SetToplevel(true)
	ns.Movable(window, "resources", "LEFT", 60, 0)
	ns.Skin(window, true)
	table.insert(UISpecialFrames, "PixelHubResourcesFrame")
	window.offset = 0
	ns.Cover(window, "resources", 56)
	window.emblem = ns.Emblem(window, 36)
	window.icon = ns.Icon(window, 40, "INV_Misc_QuestionMark")
	window.icon:SetPoint("TOPLEFT", 18, -16)
	window.title = ns.Title(window, 20)
	window.title:SetPoint("TOPLEFT", 68, -18)
	window.title:SetWordWrap(false)
	window.sub = ns.Text(window, 12, C.dim)
	window.sub:SetPoint("TOPLEFT", 68, -42)
	ns.Button(window, "X", 26, function() window:Hide() end):SetPoint("TOPRIGHT", -14, -14)
	window.back = ns.Button(window, L["Retour"], 66, function()
		local id = table.remove(trail)
		if id then Show(id); window.Refresh() end
	end)
	window.back:SetPoint("TOPRIGHT", -46, -14)

	local box = ns.Input(window, WIDTH - 36, L["Chercher une ressource : cuir, cuivre, feuillargent..."])
	box:SetPoint("TOPLEFT", 18, -68)
	box:HookScript("OnTextChanged", function(self)
		local words = Plain(self:GetText())
		if words ~= "" then view = "search" elseif view == "search" then view = "world" end
		window.offset = 0
		if window.Refresh then window.Refresh() end
	end)
	window.search = box

	window.tabs = {
		zone = ns.PictureTab(window, (WIDTH - 52) / 3, 32, "path", "INV_Misc_Map_01", L["Ma zone"], function() box:SetText(""); view, zone, window.offset = "zone", nil, 0; window.Refresh() end),
		world = ns.PictureTab(window, (WIDTH - 52) / 3, 32, "minimap", "INV_Misc_Map02", L["Dans le monde"], function() box:SetText(""); view, window.offset = "world", 0; window.Refresh() end),
		craft = ns.PictureTab(window, (WIDTH - 52) / 3, 32, "forge", "Trade_BlackSmithing", L["Fabrication"], function() box:SetText(""); view, window.offset = "craft", 0; window.Refresh() end),
	}
	window.tabs.zone:SetPoint("TOPLEFT", 18, -102)
	window.tabs.world:SetPoint("LEFT", window.tabs.zone, "RIGHT", 8, 0)
	window.tabs.craft:SetPoint("LEFT", window.tabs.world, "RIGHT", 8, 0)

	window.rows = {}
	for i = 1, ROWS do
		local row = CreateFrame("Button", nil, window)
		row:SetSize(WIDTH - 36, ROW - 3)
		row:SetPoint("TOPLEFT", 18, -140 - (i - 1) * ROW)
		local back = row:CreateTexture(nil, "BACKGROUND")
		back:SetAllPoints()
		back:SetColorTexture(0, 0, 0, 0.35)
		local hover = row:CreateTexture(nil, "HIGHLIGHT")
		hover:SetAllPoints()
		hover:SetColorTexture(1, 1, 1, 0.07)
		row.dot = row:CreateTexture(nil, "ARTWORK")
		row.dot:SetTexture(DOT)
		row.dot:SetSize(14, 14)
		row.dot:SetPoint("CENTER", row, "LEFT", 16, 0)
		row.name = ns.Text(row, 13)
		row.name:SetPoint("TOPLEFT", 34, -4)
		row.name:SetWidth(WIDTH - 150)
		row.name:SetWordWrap(false)
		row.info = ns.Text(row, 11, C.dim)
		row.info:SetPoint("BOTTOMLEFT", 34, 4)
		row.value = ns.Text(row, 14, C.gold, "RIGHT")
		row.value:SetPoint("RIGHT", -10, 0)
		row:SetScript("OnClick", function(self) if self.action then self.action() end end)
		row:SetScript("OnEnter", function(self)
			if not self.hint then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(self.hint)
			GameTooltip:Show()
		end)
		row:SetScript("OnLeave", function() GameTooltip:Hide() end)
		window.rows[i] = row
	end
	window.empty = ns.Text(window, 13, C.dim)
	window.empty:SetPoint("TOPLEFT", 20, -148)
	window.empty:SetWidth(WIDTH - 40)
	window.hint = ns.Text(window, 11, C.dim, "RIGHT")
	window.hint:SetPoint("BOTTOMRIGHT", -20, 22)
	window.map = ns.Button(window, L["Voir sur la carte"], 150, function()
		local z = view == "zone" and (zone or MyZone()) or (found.list[1] and found.list[1].map)
		if not z then return end
		OpenMap(z)
	end)
	window.map:SetPoint("BOTTOMLEFT", 18, 14)
	window.clear = ns.Button(window, L["Ne plus afficher"], 140, function()
		found, zone, view = nil, nil, "world"
		wipe(trail)
		ns.db.resources = nil
		window.Refresh()
	end)
	window.clear:SetPoint("LEFT", window.map, "RIGHT", 8, 0)
	-- Composants manquants de la première recette, vers la liste d'achats de l'hôtel des ventes.
	window.shop = ns.Button(window, L["Acheter les composants"], 180, function()
		local count, recipe = 0, 0
		for _, c in ipairs(found.craft) do
			if c.head then recipe = recipe + 1 elseif recipe == 1 then
				local missing = c.count - (C_Item.GetItemCount(c.id, true) or 0)
				if missing > 0 then ns.AuctionNeed(c.id, c.count, c.name, found.id); count = count + 1 end
			end
		end
		ns.Print(count > 0 and count .. L[" composant(s) ajouté(s) à ta liste d'achats."] .. ns.ShopHint() or L["tu as déjà tous les composants."])
	end)
	window.shop:SetPoint("BOTTOMLEFT", 18, 14)
	-- Une recette que tu connais : la fabriquer d'ici.
	window.make = ns.Button(window, L["Créer"], 110, function(self) ns.CraftMake(self.recipe, self.skill) end)
	window.make:SetPoint("BOTTOMRIGHT", -18, 14)

	function window.Refresh()
		local list, Fill = {}, nil
		window.empty:SetText("")
		if view == "search" then
			for _, m in ipairs(Matching(Plain(box:GetText()))) do table.insert(list, m) end
			Fill = function(row, m)
				ItemIcon(row, m.id)
				row.name:SetText(m.name)
				row.info:SetText(m.sort == 1 and L["Matière"] or m.sort == 2 and L["Objet fabriqué ou utilisé par un métier"] or L["Plan ou recette"])
				row.value:SetText("")
				row.action = function() wipe(trail); Show(m.id); window.Refresh() end
				row.hint = nil
			end
			if #list == 0 then window.empty:SetText(Data() and L["Aucune ressource de ce nom."] or L["Le dossier PixelHub_Resources manque ou est désactivé."]) end
		elseif not found then
			window.empty:SetText(L["Tape un nom, ou fais Ctrl + clic sur un objet de métier dans tes sacs."])
		elseif view == "zone" then
			local z = found.zones[zone or MyZone() or 0]
			list, Fill = z and z.rows or list, FillSource
			if not z then window.empty:SetText(L["Rien de connu dans cette zone. Regarde dans le monde."]) end
		elseif view == "craft" then
			list, Fill = found.craft, FillCraft
			if #list == 0 then window.empty:SetText(found.dust and L["S'obtient en désenchantant des objets magiques."] or L["Cet objet ne se fabrique pas."]) end
		else
			list, Fill = found.list, FillZone
			if #list == 0 then
				window.empty:SetText(found.dust and L["S'obtient en désenchantant des objets magiques."]
					or #found.craft > 0 and L["Ne se trouve pas dans la nature : regarde l'onglet Fabrication."]
					or L["Aucun endroit connu. Si c'est un poisson, la zone sera retenue dès que tu en pêcheras un."])
			end
		end
		if view ~= "search" and #list == 0 then Fill = nil end
		window.title:SetText(found and found.name or L["Ressources"])
		window.sub:SetText(not found and "" or view == "zone" and (ZoneName(zone or MyZone())) or view == "craft" and L["Fabrication"] or Plural(#found.list, L["zone connue"], L["zones connues"]))
		window.icon.art:SetTexture(found and C_Item.GetItemIconByID(found.id) or "Interface\\Icons\\INV_Misc_Bag_10")
		window.tabs.zone.name:SetText(zone and zone ~= MyZone() and L["< Ma zone"] or L["Ma zone"])
		for key, tab in pairs(window.tabs) do tab.On(view == key) end
		if found and #found.craft == 0 and view ~= "craft" then window.tabs.craft.name:SetTextColor(unpack(C.dim)) end
		window.back:SetShown(#trail > 0)
		-- L'emblème se range contre la croix, ou contre « Retour » ; un nom long rétrécit pour ne pas passer dessous.
		local edge = #trail > 0 and 118 or 46
		window.emblem:SetPoint("TOPRIGHT", -edge, -14)
		local room = WIDTH - edge - 36 - 68 - 8
		window.title:SetWidth(0)
		ns.Fit(window.title, room)
		window.title:SetWidth(room)
		window.map:SetShown(found ~= nil and #found.list > 0)
		window.shop:SetShown(found ~= nil and view == "craft" and #found.craft > 0 and ns.Active("auction"))
		if window.shop:IsShown() then window.map:Hide() end
		local recipe, skill, ready
		if found and view == "craft" then recipe, skill, ready = ns.CraftKnown(found.id) end
		window.make.recipe, window.make.skill = recipe, skill
		window.make:SetShown(recipe ~= nil)
		window.make:SetAlpha(ready and 1 or 0.5)
		window.hint:SetPoint("BOTTOMRIGHT", -20, recipe and 46 or 22)
		window.clear:SetShown(found ~= nil and not window.shop:IsShown() and not recipe)
		window.offset = math.max(0, math.min(window.offset, #list - ROWS))
		window.hint:SetText(#list > ROWS and L["Molette : suite"] or "")
		for i, row in ipairs(window.rows) do
			local entry = list[window.offset + i]
			row:SetShown(entry ~= nil)
			if entry then Fill(row, entry) end
		end
	end
	window:EnableMouseWheel(true)
	window:SetScript("OnMouseWheel", function(_, delta)
		window.offset = window.offset - delta
		window.Refresh()
	end)
	window:SetScript("OnShow", window.Refresh)
end

local function Open()
	if not window then Build() end
	if window:IsShown() then window.Refresh() else window:Show() end
end

-- craft : ouvrir sur l'onglet Fabrication, pour le module Métiers.
-- Pour l'hôtel des ventes : ouvrir la fiche d'un objet, ou guider vers sa meilleure source dans une zone.
function ns.ResourceShow(id, craft)
	if not ns.Active(KEY) then return ns.Print(L["le module Ressources n'est pas actif."]) end
	if not Show(id) then return ns.Print(L["je ne connais aucun endroit où trouver cet objet."]) end
	if craft and #found.craft > 0 then view = "craft" end
	wipe(trail)
	Open()
end

function ns.ResourceGuide(id, map)
	if not ns.Active(KEY) or not Show(id) then return false end
	local z = found.zones[map]
	if not z then return false end
	for _, row in ipairs(z.rows) do
		if row.count > 0 and row.kind ~= "V" and not (row.place.high and row.place.high > UnitLevel("player") + 2) then
			Guide(row)
			return true
		end
	end
	return false
end

ns.On("ZONE_CHANGED_NEW_AREA", function()
	if window and window:IsShown() then window.Refresh() end
end)
-- Un achat ou une fabrication : les composants affichés suivent.
ns.On("BAG_UPDATE_DELAYED", function()
	if window and window:IsShown() and view == "craft" then window.Refresh() end
end)

---------------------------------------------------------------- clic sur un objet
-- Ctrl + clic reste l'essayage sur les armes et armures (2 et 4). Le reste : matières et plans d'office,
-- et ce que la base ou tes prises connaissent (potions, plats, sacs, poissons). load : charger la base au besoin.
local function IsResource(id, load)
	local _, _, _, _, _, class = C_Item.GetItemInfoInstant(id)
	if not class or class == 2 or class == 4 then return false end
	if class == 3 or class == 5 or class == 7 or class == 9 then return true end
	local data = load and Data() or PixelHubResources
	local fishing = ns.db.fishing
	return data ~= nil and data.items[id] ~= nil or fishing and fishing.catches and fishing.catches[id] ~= nil or false
end

-- Ctrl + clic est l'essayage des équipements : sans effet sur une ressource, donc libre.
-- Alt + clic est pris par Craftseeker et les liens Wowhead de mUI, Ctrl + clic droit par GearMatic.
local function Pressed()
	return IsControlKeyDown() and not IsShiftKeyDown() and not IsAltKeyDown() and GetMouseButtonClicked() ~= "RightButton"
end

ns.On("PLAYER_LOGIN", function()
	hooksecurefunc("HandleModifiedItemClick", function(link)
		link = ns.Readable(link)
		if type(link) ~= "string" or not ns.Active(KEY) or not Pressed() then return end
		local id = tonumber(link:match("item:(%d+)"))
		if not id or not IsResource(id, true) then return end
		if Show(id) then
			wipe(trail)
			Open()
		else
			ns.Print(Data() and L["je ne connais pas cet objet."] or L["le dossier PixelHub_Resources manque ou est désactivé."])
		end
	end)
	TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
		local id = data and ns.Readable(data.id)
		if not id or tooltip ~= GameTooltip or not ns.Active(KEY) or not ns.Opt(KEY, "hint") or not IsResource(id) then return end
		tooltip:AddLine(L["Ctrl + clic : où le trouver, comment le fabriquer"], 0.45, 0.85, 0.45)
	end)
end)

function ns.ResourcesCommand(words)
	if not ns.Active(KEY) then return ns.Print(L["le module Ressources n'est pas actif."]) end
	if not window then Build() end
	words = strtrim(words or "")
	if words == "" and window:IsShown() then return window:Hide() end
	Open()
	if words ~= "" then window.search:SetText(words) end
end

ns.NewModule({
	key = KEY,
	icon = "INV_Misc_Pelt_Wolf_01",
	art = "hunter-beastmastery",
	group = L["Quêtes et carte"],
	name = L["Ressources"],
	desc = L["Tout ce qui touche aux métiers : où trouver cuir, minerai, herbe, poisson ou plan, et avec quoi fabriquer un objet. |cffffd15cCtrl + clic|r sur l'objet, ou |cffffd15c/ph trouver cuir|r."],
	default = true,
	options = {
		{ key = "map", name = L["Points sur la carte"], default = true },
		{ key = "mini", name = L["Points sur la minicarte"], default = true },
		{ key = "hint", name = L["Rappel dans l'infobulle des ressources"], default = true },
	},
	Changed = function() if drawn then drawn = false end end,
	Enable = function()
		-- La dernière ressource suivie reste sur la carte d'une session à l'autre.
		local last = ns.db.resources and ns.db.resources.tracked
		if last then C_Timer.After(2, function() if ns.Active(KEY) and not found then Show(last) end end) end
	end,
	Disable = function()
		found = nil
		if window then window:Hide() end
	end,
	BuildPage = function(page, anchor)
		ns.Button(page, L["Chercher une ressource"], 210, function() ns.ResourcesCommand() end):SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -12)
	end,
})
