-- Album de récolte : une case par plante, minerai, cuir, poisson et trésor, et les statistiques de la séance et du total.
local _, ns = ...
local L, C, M = ns.L, ns.C, ns.Market
local KEY = "album"
local IMG = "Interface\\AddOns\\PixelHub\\img\\nodes\\"
local PAUSE = 300 -- au-delà, le temps sans récolte ne compte pas
local FRESH = 1800 -- une séance sans récolte depuis une demi-heure est finie
local COLUMNS, LINES_, CELL_W, CELL_H = 8, 4, 106, 116
local WIDTH = COLUMNS * CELL_W + 36
local ROWS, ROW = 11, 38

-- Cuirs et poissons se reconnaissent à l'objet ramassé.
local BY_ITEM = {
	[2934] = "leather_light", [2318] = "leather_light", [783] = "leather_light", [2319] = "leather_medium", [4232] = "leather_medium", [4234] = "leather_heavy", [4235] = "leather_heavy",
	[4304] = "leather_thick", [8169] = "leather_thick", [8170] = "leather_rugged", [8171] = "leather_rugged",
	[6358] = "fish_dark", [6359] = "fish_fire", [21071] = "fish_sage", [21153] = "fish_sage", [6522] = "fish_deviate", [13422] = "eel",
}
-- Poissons ordinaires, tous dans la case « Poissons »
local FISH = {}
for _, id in ipairs({ 6289, 6291, 6303, 6308, 6317, 6361, 6362, 4603, 13754, 13755, 13756, 13758, 13759, 13760, 13888, 13889, 13893 }) do FISH[id] = true end
local NAMES = {
	leather_light = L["Cuir léger"], leather_medium = L["Cuir moyen"], leather_heavy = L["Cuir lourd"], leather_thick = L["Cuir épais"], leather_rugged = L["Cuir robuste"],
	fish = L["Poissons"], fish_fire = L["Lutjans de feu"], fish_dark = L["Bouches-noires"], fish_sage = L["Sagerelles"], fish_deviate = L["Poissons déviants"], eel = L["Anguilles"],
	chest = L["Coffres"], lockbox = L["Cantines"], crate = L["Caisses"], barrel = L["Tonneaux"], book = L["Livres"], clam = L["Palourdes géantes"],
	power_blue = L["Cristal bleu"], power_green = L["Cristal vert"], power_red = L["Cristal rouge"], power_yellow = L["Cristal jaune"],
	incendicite = L["Incendicite"], bloodstone = L["Pierre de sang"], indurium = L["Indurium"], ooze_iron = L["Fer couvert de limon"], obsidian = L["Obsidienne"], big_obsidian = L["Grande obsidienne"],
}
local PAGES = {
	{ key = "h", name = L["Plantes"], art = "beacons", icon = "INV_Misc_Flower_02" },
	{ key = "m", name = L["Minerais"], art = "resources", icon = "INV_Pick_02" },
	{ key = "s", name = L["Cuirs"], art = "questmobs", icon = "INV_Misc_Pelt_Wolf_01", list = { "leather_light", "leather_medium", "leather_heavy", "leather_thick", "leather_rugged" } },
	{ key = "f", name = L["Pêche"], art = "fishing", icon = "INV_Misc_Fish_02", list = { "fish", "fish_sage", "fish_dark", "fish_fire", "fish_deviate", "eel" } },
	{ key = "c", name = L["Trésors"], art = "loot", icon = "INV_Box_01", list = { "chest", "lockbox", "crate", "barrel", "book", "clam", "power_blue", "power_green", "power_red", "power_yellow" } },
	{ key = "stats", name = L["Statistiques"], art = "report", icon = "INV_Misc_Note_01" },
}

local window, toast
local view = "h"
local entries -- dessin -> { art, genre, skill, name, lines }

---------------------------------------------------------------- l'album
-- Une case par dessin, dans l'ordre des compétences.
local function Entries()
	if entries then return entries end
	entries = {}
	local pages = { h = {}, m = {} }
	for line, row in ipairs(ns.BEACONS) do
		local genre, art, skill = row[1], row[2], row[3]
		if pages[genre] then
			local e = entries[art]
			if not e then
				e = { art = art, genre = genre, skill = skill, name = ns.BEACON_NAMES[line] or NAMES[art], lines = {} }
				entries[art] = e
				table.insert(pages[genre], e)
			end
			e.lines[line] = true
		end
	end
	for _, page in ipairs(PAGES) do
		page.entries = pages[page.key] or {}
		for _, art in ipairs(page.list or {}) do
			local e = { art = art, genre = page.key, name = NAMES[art], lines = {} }
			entries[art] = e
			table.insert(page.entries, e)
		end
	end
	return entries
end

local function Store()
	local db = ns.db.album or {}
	ns.db.album = db
	db.found = db.found or {} -- dessin -> { n, first (heure), map, by = { carte = nombre } }
	db.items = db.items or {} -- objet -> nombre
	db.since = db.since or time()
	return db
end

-- La séance est gardée dans la sauvegarde : elle survit à un /reload.
local function NewSession()
	Store().session = { start = time(), last = nil, active = 0, found = {}, items = {} }
	return Store().session
end
local function Session()
	local s = Store().session
	if not s or s.last and time() - s.last > FRESH then return nil end
	return s
end

local function ZoneName(map)
	local info = map and C_Map.GetMapInfo(map)
	return info and info.name or L["Zone inconnue"]
end

local function Worth(id)
	return M.Usual(id) or M.Price(id) or M.VendorSell(id) or 0
end

local function Value(items)
	local sum = 0
	for id, n in pairs(items) do sum = sum + Worth(id) * n end
	return sum
end

---------------------------------------------------------------- première trouvaille
local function Celebrate(e)
	if not ns.Opt(KEY, "toast") then return end
	if not toast then
		toast = CreateFrame("Frame", nil, UIParent)
		toast:SetSize(200, 200)
		toast:SetFrameStrata("HIGH")
		ns.Movable(toast, "albumToast", "TOP", 0, -150, L["Album : trouvaille"])
		toast:EnableMouse(false) -- sinon elle bloquerait les clics au milieu de l'écran
		toast.beacon = ns.NewBeacon(toast)
		toast.beacon:SetPoint("BOTTOM", 0, 30)
		toast.text = toast:CreateFontString(nil, "OVERLAY")
		toast.text:SetFont(STANDARD_TEXT_FONT, 15, "OUTLINE")
		toast.text:SetPoint("BOTTOM", 0, 4)
	end
	ns.DressBeacon(toast.beacon, { genre = e.genre, art = e.art, name = e.name, color = { 1, 0.78, 0.30 } }, 84)
	toast.text:SetText(L["Nouveau dans l'album"])
	toast.text:SetTextColor(1, 0.88, 0.55)
	toast:Show()
	toast.beacon.enter:Stop()
	toast.beacon.enter:Play()
	ns.Play("album")
	toast.at = GetTime()
	local at = toast.at
	C_Timer.After(5, function()
		if toast.at ~= at then return end
		toast:Hide()
		for _, loop in ipairs(toast.beacon.loops) do loop:Stop() end
	end)
end

-- Un butin de plusieurs cases ne redessine la fenêtre qu'une fois.
local stale = false
local function Refresh()
	if stale or not window or not window:IsShown() then return end
	stale = true
	C_Timer.After(0, function()
		stale = false
		if window:IsShown() then window.Refresh() end
	end)
end

local function Touch()
	local s, now = Session() or NewSession(), time()
	if s.last then s.active = s.active + math.min(PAUSE, now - s.last) end
	s.last = now
	return s
end

local function Found(art)
	local e = Entries()[art]
	if not e then return end
	local all, s = Store().found, Touch()
	s.found[art] = (s.found[art] or 0) + 1
	local mine, map = all[art], ns.PlayerZone()
	if not mine then
		mine = { n = 0, first = time(), map = map, by = {} }
		all[art] = mine
		Celebrate(e)
	end
	mine.n = mine.n + 1
	if map then mine.by[map] = (mine.by[map] or 0) + 1 end
end

local function Took(id, count)
	local db, s = Store(), Touch()
	db.items[id] = (db.items[id] or 0) + count
	s.items[id] = (s.items[id] or 0) + count
end

---------------------------------------------------------------- relevé du butin
-- Chaque case de la fenêtre de butin dit d'où elle vient : on ne compte que les récoltes, pas les combats.
local counted, slots, skinned = {}, {}, 0
local open = false

ns.On("UNIT_SPELLCAST_SUCCEEDED", function(unit, _, spell)
	spell = unit == "player" and ns.Readable(spell)
	local name = spell and C_Spell.GetSpellName(spell)
	if name and name == C_Spell.GetSpellName(8613) then skinned = GetTime() end
end)

ns.On("LOOT_READY", function()
	if open or not ns.Active(KEY) then return end
	open = true
	wipe(slots)
	local fishing = IsFishingLoot and ns.Readable(IsFishingLoot())
	local skinning = GetTime() - skinned < 5
	local best, here -- dessin de ce butin, et identifiant de sa source
	for i = 1, GetNumLootItems() do
		local link = ns.Readable(GetLootSlotLink(i))
		local id = link and tonumber(link:match("item:(%d+)"))
		local guid = GetLootSourceInfo and ns.Readable((GetLootSourceInfo(i)))
		local art
		if fishing then
			art = id and BY_ITEM[id] or "fish"
		elseif guid and guid:find("^GameObject") then
			art = ns.BeaconArt(guid)
		elseif skinning and (not guid or guid:find("^Creature")) then
			art = id and BY_ITEM[id] or "leather"
		end
		if art and Entries()[art] or art == "leather" then
			if id then slots[i] = { id, ns.Readable((select(3, GetLootSlotInfo(i)))) or 1 } end
			if not best or best == "leather" or best == "fish" then best = art end
			here = guid
		end
	end
	-- Un filon se vide en plusieurs coups : il ne compte qu'une fois.
	if best and best ~= "leather" and not (here and not fishing and counted[here]) then
		if here then counted[here] = true end
		Found(best)
	end
	Refresh()
end)

ns.On("LOOT_SLOT_CLEARED", function(i)
	local got = slots[i]
	if not got then return end
	slots[i] = nil
	Took(got[1], got[2])
	Refresh()
end)
ns.On("LOOT_CLOSED", function() open = false end)

-- Reprend une fois l'herbier de FallenGlow, s'il est encore là. Ses noms sont en anglais, ou dans la langue du jeu.
local function Bare(name)
	return (name:lower():gsub("'", ""):gsub(" ", "_"):gsub("^small_", ""):gsub("^ooze_covered_", "ooze_"):gsub("_mineral_vein$", ""):gsub("_vein$", ""):gsub("_deposit$", ""))
end
local function Import(old)
	local db, count = Store(), 0
	db.imported = true
	local byName = {}
	for art, e in pairs(Entries()) do byName[e.name:lower()] = art end
	for name, was in pairs(old.collection or {}) do
		local art = Entries()[Bare(name)] and Bare(name) or byName[name:lower()]
		if art and type(was) == "table" and type(was.n) == "number" then
			local mine = db.found[art] or { n = 0, by = {} }
			mine.n = mine.n + was.n
			mine.first = math.min(mine.first or was.f or time(), was.f or time())
			mine.map = was.z or mine.map
			db.found[art] = mine
			db.since = math.min(db.since, mine.first)
			count = count + 1
		end
	end
	for map, names in pairs(old.stats and old.stats.zones or {}) do
		for name, n in pairs(names) do
			local mine = db.found[Bare(name)] or db.found[byName[name:lower()] or ""]
			if mine and type(n) == "number" then
				mine.by[map] = (mine.by[map] or 0) + n
			elseif type(n) == "number" and not Entries()[Bare(name)] then
				local art = ns.BeaconByName(name)
				if art and Entries()[art] then
					mine = db.found[art] or { n = 0, by = {}, first = old.stats.since or time(), map = map }
					mine.n, mine.by[map] = mine.n + n, (mine.by[map] or 0) + n
					db.found[art] = mine
				end
			end
		end
	end
	for id, item in pairs(old.session and old.session.items or {}) do
		local class = type(id) == "number" and select(6, C_Item.GetItemInfoInstant(id))
		if class == Enum.ItemClass.Tradegoods and type(item.count) == "number" then db.items[id] = (db.items[id] or 0) + item.count end
	end
	if count > 0 then ns.Print((L["%d sortes de récolte reprises de FallenGlow dans ton album."]):format(count)) end
end
-- FallenGlow comptait les poissons et les cuirs dans les objets, pas dans son herbier : on coche leurs cases d'après les quantités.
-- Date et lieu sont inconnus, donc absents. Une seule fois.
local function CatchUp()
	local db, more = Store(), {}
	db.caught = true
	for id, n in pairs(db.items) do
		local art = BY_ITEM[id] or FISH[id] and "fish"
		if art and Entries()[art] and not db.found[art] then more[art] = (more[art] or 0) + n end
	end
	for art, n in pairs(more) do db.found[art] = { n = n, by = {} } end
end
ns.On("PLAYER_LOGIN", function()
	if type(FallenGlowDB) == "table" and not Store().imported then Import(FallenGlowDB) end
	if Store().imported and not Store().caught then CatchUp() end
end)

---------------------------------------------------------------- la fenêtre
-- Zones où cette plante ou ce minerai pousse le plus. Relevé une fois par case : il faut lire tous les emplacements.
local function Places(e)
	if e.places then return e.places end
	local out = {}
	e.places = out
	if not next(e.lines) then return out end
	for map, raw in pairs(ns.BEACON_SPOTS) do
		local n = 0
		for line, points in raw:gmatch("(%d+):([^|]*)") do
			if e.lines[tonumber(line)] then n = n + select(2, points:gsub(",", "")) / 2 + 0.5 end
		end
		if n > 0 then table.insert(out, { map = map, n = n }) end
	end
	table.sort(out, function(a, b) return a.n > b.n end)
	return out
end

-- Guide vers l'emplacement le plus proche dans cette zone, sinon dans la zone la plus riche du continent.
local function Guide(e)
	local continent, px, py = ns.PlayerWorld()
	if not continent then return end
	local places, zone = CopyTable(Places(e), true), ns.PlayerZone()
	table.sort(places, function(a, b)
		if (a.map == zone) ~= (b.map == zone) then return a.map == zone end
		return a.n > b.n
	end)
	for _, place in ipairs(places) do
		local best, bx, by
		for line, points in ns.BEACON_SPOTS[place.map]:gmatch("(%d+):([^|]*)") do
			if e.lines[tonumber(line)] then
				for x, y in points:gmatch("(%d+),(%d+)") do
					local c, wx, wy = ns.ToWorld(place.map, x / 1000, y / 1000)
					local far = c == continent and (wx - px) ^ 2 + (wy - py) ^ 2
					if far and (not best or far < best) then best, bx, by = far, wx, wy end
				end
			end
		end
		if best then return ns.GuideTo(e.name .. " (" .. ZoneName(place.map) .. ")", continent, bx, by) end
	end
	ns.Print((L["aucun emplacement connu de « %s » sur ce continent."]):format(e.name))
end

-- Une même vignette peut regrouper plusieurs espèces. Les prises sont stockées par objet.
local function FishingPlaces(cell)
	local art = cell.entry.art
	local fish = {}
	for zone, stats in pairs(ns.db.fishing and ns.db.fishing.zones or {}) do
		for id, count in pairs(stats.fish or {}) do
			if (BY_ITEM[id] or FISH[id] and "fish") == art and count > 0 and zone ~= "?" and zone ~= "" then
				fish[id] = fish[id] or {}
				table.insert(fish[id], { name = zone, count = count })
			end
		end
	end
	local ids = {}
	for id in pairs(fish) do table.insert(ids, id) end
	if #ids == 0 then return end
	table.sort(ids)
	GameTooltip:AddLine(L["Où pêcher ce poisson ?"], 1, 0.82, 0.36)
	local index = cell.species or 1
	if index > #ids then index = 1 end
	local id = ids[index]
	local zones = fish[id]
	table.sort(zones, function(a, b)
		if a.count == b.count then return a.name < b.name end
		return a.count > b.count
	end)
	GameTooltip:AddLine(ns.Readable((C_Item.GetItemInfo(id))) or ("#" .. id), 0.45, 0.85, 1)
	local first = cell.firstZone or 1
	for i = first, math.min(first + 5, #zones) do
		GameTooltip:AddDoubleLine("  " .. zones[i].name, tostring(zones[i].count), 1, 1, 1, 1, 0.82, 0.36)
	end
	if #ids > 1 or #zones > 6 then
		GameTooltip:AddLine(L["Clic droit : voir la suite des prises"], 1, 0.82, 0.36)
	end
	cell.nextZone = first + 6 <= #zones and first + 6 or 1
	cell.nextSpecies = cell.nextZone == 1 and index % #ids + 1 or index
end

local function Hover(cell)
	local e = cell.entry
	local mine = Store().found[e.art]
	GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
	GameTooltip:SetText(e.name, 1, 0.82, 0.36)
	if (e.skill or 0) > 1 then GameTooltip:AddLine((L["Compétence demandée : %d"]):format(e.skill), 1, 1, 1) end
	if mine then
		GameTooltip:AddDoubleLine(L["Récoltés"], mine.n, 0.8, 0.8, 0.8, 1, 1, 1)
		if mine.first then GameTooltip:AddDoubleLine(L["Première fois"], ns.Date(date("%Y-%m-%d", mine.first)) .. (mine.map and ", " .. ZoneName(mine.map) or ""), 0.8, 0.8, 0.8, 1, 1, 1) end
		local zones = {}
		for map, n in pairs(mine.by) do table.insert(zones, { map, n }) end
		table.sort(zones, function(a, b) return a[2] > b[2] end)
		if zones[2] and e.art ~= "eel" and not e.art:find("^fish") then
			for i = 1, math.min(3, #zones) do GameTooltip:AddDoubleLine("  " .. ZoneName(zones[i][1]), zones[i][2], 0.63, 0.60, 0.57, 0.63, 0.60, 0.57) end
		end
	else
		GameTooltip:AddLine(L["Pas encore trouvé"], 0.63, 0.60, 0.57)
	end
	local places = Places(e)
	if places[1] then
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine(L["Où en trouver :"], 1, 0.82, 0.36)
		for i = 1, math.min(4, #places) do GameTooltip:AddLine("  " .. ZoneName(places[i].map), 1, 1, 1) end
		GameTooltip:AddLine(L["Clic : me guider au plus proche"], 0.45, 0.85, 0.45)
	end
	if e.art == "eel" or e.art:find("^fish") then FishingPlaces(cell) end
	GameTooltip:Show()
end

local function BuildCell(i)
	local cell = CreateFrame("Button", nil, window)
	cell:SetSize(CELL_W - 6, CELL_H - 6)
	cell:SetPoint("TOPLEFT", 21 + (i - 1) % COLUMNS * CELL_W, -152 - math.floor((i - 1) / COLUMNS) * CELL_H)
	cell.shade = cell:CreateTexture(nil, "BACKGROUND")
	cell.shade:SetAllPoints()
	local glow = cell:CreateTexture(nil, "HIGHLIGHT")
	glow:SetAllPoints()
	glow:SetColorTexture(1, 1, 1, 0.08)
	cell.halo = cell:CreateTexture(nil, "BORDER")
	cell.halo:SetTexture("Interface\\AddOns\\PixelHub\\img\\ember")
	cell.halo:SetBlendMode("ADD")
	cell.halo:SetSize(96, 96)
	cell.halo:SetPoint("TOP", 0, 6)
	cell.art = cell:CreateTexture(nil, "ARTWORK")
	cell.art:SetSize(74, 74)
	cell.art:SetPoint("TOP", 0, -4)
	cell.count = ns.Text(cell, 13, C.gold, "RIGHT")
	cell.count:SetPoint("TOPRIGHT", -5, -4)
	cell.name = ns.Text(cell, 11, C.text, "CENTER")
	cell.name:SetPoint("BOTTOM", 0, 5)
	cell.name:SetWidth(CELL_W - 12)
	cell:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	cell:SetScript("OnEnter", function(self)
		self.species, self.firstZone = 1, 1
		self.nextSpecies, self.nextZone = nil, nil
		Hover(self)
	end)
	cell:SetScript("OnLeave", function() GameTooltip:Hide() end)
	cell:SetScript("OnClick", function(self, button)
		if button == "RightButton" then
			if self.nextSpecies then
				self.species, self.firstZone = self.nextSpecies, self.nextZone
				Hover(self)
			end
			return
		end
		if next(self.entry.lines) then Guide(self.entry) end
	end)
	return cell
end

local function Clock(seconds)
	if seconds < 3600 then return ("%d min"):format(seconds / 60) end
	return ("%d h %02d"):format(math.floor(seconds / 3600), seconds % 3600 / 60)
end

-- Les genres de récolte d'une liste : « 12 plantes, 40 minerais ».
local function Kinds(found, count)
	local sums, parts = {}, {}
	for art, n in pairs(found) do
		local e = Entries()[art]
		if e then sums[e.genre] = (sums[e.genre] or 0) + (count and n or n.n) end
	end
	for _, page in ipairs(PAGES) do
		if sums[page.key] then table.insert(parts, page.name .. " : " .. sums[page.key]) end
	end
	return table.concat(parts, "   ")
end

local function Sorted(items)
	local out = {}
	for id, n in pairs(items) do table.insert(out, { id = id, n = n, value = Worth(id) * n }) end
	table.sort(out, function(a, b)
		if a.value ~= b.value then return a.value > b.value end
		return a.id < b.id
	end)
	return out
end

local function BuildStats()
	local stats = CreateFrame("Frame", nil, window)
	stats:SetPoint("TOPLEFT", 18, -146)
	stats:SetSize(WIDTH - 36, LINES_ * CELL_H)
	local half = (WIDTH - 52) / 2
	stats.sides = {}
	for side = 1, 2 do
		local s = CreateFrame("Frame", nil, stats)
		s:SetSize(half, LINES_ * CELL_H)
		s:SetPoint("TOPLEFT", (side - 1) * (half + 16), 0)
		s.title = ns.Title(s, 16)
		s.title:SetPoint("TOPLEFT", 2, -2)
		s.sum = ns.Text(s, 13, C.gold, "RIGHT")
		s.sum:SetPoint("TOPRIGHT", -2, -4)
		s.kinds = ns.Text(s, 11, C.dim)
		s.kinds:SetPoint("TOPLEFT", 2, -24)
		s.kinds:SetWidth(half - 4)
		s.empty = ns.Text(s, 13, C.dim, "CENTER")
		s.empty:SetPoint("TOP", 0, -120)
		s.empty:SetWidth(half - 40)
		s.rows = {}
		for i = 1, ROWS do
			local row = CreateFrame("Button", nil, s)
			row:SetSize(half, ROW - 3)
			row:SetPoint("TOPLEFT", 0, -42 - (i - 1) * ROW)
			local shade = row:CreateTexture(nil, "BACKGROUND")
			shade:SetAllPoints()
			shade:SetColorTexture(0, 0, 0, 0.35)
			row.icon = ns.Icon(row, 28, "INV_Misc_Bag_08")
			row.icon:SetPoint("LEFT", 5, 0)
			row.name = ns.Text(row, 13)
			row.name:SetPoint("LEFT", 42, 0)
			row.name:SetWidth(half - 190)
			row.name:SetWordWrap(false)
			row.value = ns.Text(row, 12, C.dim, "RIGHT")
			row.value:SetPoint("RIGHT", -8, 0)
			row.count = ns.Text(row, 12, C.dim, "RIGHT")
			row.count:SetPoint("RIGHT", -112, 0)
			row:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:SetItemByID(self.id)
				GameTooltip:Show()
			end)
			row:SetScript("OnLeave", function() GameTooltip:Hide() end)
			s.rows[i] = row
		end
		stats.sides[side] = s
	end
	function stats.Fill(s, title, sum, found, items, count, empty)
		s.title:SetText(title)
		s.sum:SetText(sum)
		s.kinds:SetText(Kinds(found, count))
		local list = Sorted(items)
		s.empty:SetText(#list == 0 and empty or "")
		for i, row in ipairs(s.rows) do
			local it = list[i]
			row:SetShown(it ~= nil)
			if it then
				row.id = it.id
				row.icon.art:SetTexture(C_Item.GetItemIconByID(it.id))
				row.name:SetText(M.Name(it.id) or L["Objet "] .. it.id)
				row.count:SetText("x" .. it.n)
				row.value:SetText(it.value > 0 and M.Coins(it.value) or "")
			end
		end
	end
	return stats
end

local function Build()
	Entries()
	window = CreateFrame("Frame", "PixelHubAlbumFrame", UIParent)
	window:Hide()
	window:SetSize(WIDTH, 152 + LINES_ * CELL_H + 52)
	window:SetFrameStrata("HIGH")
	window:SetToplevel(true)
	ns.Movable(window, "album", "CENTER", 0, 20)
	ns.Skin(window, true)
	table.insert(UISpecialFrames, "PixelHubAlbumFrame")
	ns.Cover(window, "album", 56)
	ns.Emblem(window, 36):SetPoint("TOPRIGHT", -50, -14)
	ns.Icon(window, 40, "INV_Misc_Book_11"):SetPoint("TOPLEFT", 18, -16)
	local title = ns.Title(window, 20)
	title:SetPoint("TOPLEFT", 68, -18)
	title:SetText(L["Album de récolte"])
	window.sub = ns.Text(window, 12, C.dim)
	window.sub:SetPoint("TOPLEFT", 68, -42)
	ns.Button(window, "X", 26, function() window:Hide() end):SetPoint("TOPRIGHT", -14, -14)

	local track = window:CreateTexture(nil, "ARTWORK")
	track:SetColorTexture(0, 0, 0, 0.55)
	track:SetPoint("TOPLEFT", 18, -70)
	track:SetSize(WIDTH - 36, 8)
	window.fill = window:CreateTexture(nil, "ARTWORK", nil, 1)
	window.fill:SetPoint("LEFT", track, "LEFT")
	window.fill:SetHeight(8)

	window.tabs = {}
	local w = (WIDTH - 36 - (#PAGES - 1) * 6) / #PAGES
	for i, page in ipairs(PAGES) do
		local tab = ns.PictureTab(window, w, 46, page.art, page.icon, page.name, function()
			view = page.key
			window.Refresh()
		end)
		tab:SetPoint("TOPLEFT", 18 + (i - 1) * (w + 6), -90)
		window.tabs[page.key] = tab
	end
	window.cells = {}
	for i = 1, COLUMNS * LINES_ do window.cells[i] = BuildCell(i) end
	window.stats = BuildStats()
	window.reset = ns.Button(window, L["Nouvelle séance"], 180, function()
		NewSession()
		window.Refresh()
	end)
	window.reset:SetPoint("BOTTOMLEFT", 18, 12)
	window.hint = ns.Text(window, 11, C.dim, "RIGHT")
	window.hint:SetPoint("BOTTOMRIGHT", -20, 20)

	function window.Refresh()
		local db = Store()
		local total, got = 0, 0
		local _, _, style = ns.BeaconTheme()
		local shown
		for _, page in ipairs(PAGES) do
			local mine = 0
			for _, e in ipairs(page.entries) do
				if db.found[e.art] then mine = mine + 1 end
			end
			total, got = total + #page.entries, got + mine
			if page.key == view then shown = page end
			window.tabs[page.key].On(page.key == view)
			window.tabs[page.key].Sub(page.key == "stats" and L["Séance et total"] or (L["%d sur %d"]):format(mine, #page.entries))
		end
		window.sub:SetText((L["%d trouvés sur %d"]):format(got, total))
		window.fill:SetWidth(math.max(1, (WIDTH - 36) * got / total))
		window.fill:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 0.9)
		for i, cell in ipairs(window.cells) do
			local e = shown.entries[i]
			cell:SetShown(e ~= nil)
			if e then
				local mine = db.found[e.art]
				cell.entry = e
				cell.shade:SetColorTexture(0, 0, 0, mine and 0.30 or 0.50)
				cell.halo:SetShown(mine ~= nil)
				cell.halo:SetVertexColor(C.gold[1], C.gold[2], C.gold[3], 0.45)
				cell.art:SetTexture(IMG .. style .. "\\" .. e.art)
				cell.art:SetDesaturated(not mine)
				cell.art:SetAlpha(mine and 1 or 0.28)
				cell.count:SetText(mine and mine.n or "")
				cell.name:SetText(e.name)
				cell.name:SetAlpha(mine and 1 or 0.55)
			end
		end
		local stats = view == "stats"
		window.stats:SetShown(stats)
		window.reset:SetShown(stats)
		window.hint:SetText(stats and L["Valeurs : hôtel des ventes si le prix est connu, sinon marchand"] or L["Survole une case pour les détails, clique pour être guidé"])
		if stats then
			local s = Session()
			local value = s and Value(s.items) or 0
			local side = window.stats.sides
			window.stats.Fill(side[1], L["Cette séance"], s and Clock(s.active) .. "   " .. M.Coins(value) .. (s.active >= 300 and "   " .. (L["%s / h"]):format(M.Coins(value / s.active * 3600)) or "") or "",
				s and s.found or {}, s and s.items or {}, true, L["Récolte une plante, un filon ou une peau : la séance démarre toute seule."])
			window.stats.Fill(side[2], (L["Depuis le %s"]):format(ns.Date(date("%Y-%m-%d", db.since))), M.Coins(Value(db.items)), db.found, db.items, false, L["Rien pour l'instant."])
		end
	end
	window:SetScript("OnShow", window.Refresh)
end

function ns.AlbumCommand()
	if not ns.Active(KEY) then return ns.Print(L["le module Album n'est pas actif."]) end
	if not window then Build() end
	window:SetShown(not window:IsShown())
end

ns.NewModule({
	key = KEY,
	icon = "INV_Misc_Book_11",
	art = "druid-restoration",
	group = L["Personnage"],
	name = L["Album de récolte"],
	desc = L["Une collection à compléter : plantes, minerais, cuirs, pêche et trésors, avec tes totaux, tes zones et la valeur de ta séance. |cffffd15c/ph album|r ouvre l'album."],
	default = true,
	options = {
		{ key = "toast", name = L["Fêter chaque nouvelle trouvaille à l'écran"], default = true },
	},
	Disable = function()
		if window then window:Hide() end
		if toast then toast:Hide() end
	end,
	BuildPage = function(page, anchor)
		ns.Button(page, L["Ouvrir l'album"], 220, ns.AlbumCommand):SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -12)
	end,
})
