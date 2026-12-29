-- Mes prochains objets (/ph objets) : ce qui améliorerait ton équipement à ton niveau, où le trouver, et le guidage.
-- Les notes sont celles du module Équipement ; les provenances, celles de PixelHub_Gear (chargé à la première ouverture).
local _, ns = ...
local L = ns.L
local C, M = ns.C, ns.Market
local KEY = "upgrades"
local GREEN, GREY, RED = "|cff5ad973", "|cffa09a90", "|cffff6a50"
local WIDTH, HEIGHT, ROWS, ROW, LEFT = 900, 676, 10, 46, 214
local window
local slot, ahead, offset = 0, 0, 0       -- emplacement choisi (0 : tous), niveaux d'avance, défilement
local only = ""                           -- provenance choisie ("" : toutes)
local found, work = {}, nil               -- améliorations trouvées ; analyse en cours

local SLOT_NAMES = { { 1, L["Tête"] }, { 2, L["Cou"] }, { 3, L["Épaules"] }, { 15, L["Dos"] }, { 5, L["Torse"] }, { 9, L["Poignets"] }, { 10, L["Mains"] }, { 6, L["Taille"] }, { 7, L["Jambes"] }, { 8, L["Pieds"] },
	{ 11, L["Doigts"] }, { 13, L["Bijoux"] }, { 16, L["Arme"] }, { 17, L["Main gauche"] }, { 18, L["À distance"] } }
local SAME = { [12] = 11, [14] = 13 }
-- Dans l'ordre d'affichage : clé, bouton, icône.
local KINDS = { { "", L["Tout"], "INV_Chest_Plate06" }, { "Q", L["Quêtes"], "INV_Misc_Note_02" }, { "V", L["Marchands"], "INV_Misc_Bag_08" }, { "H", L["Enchères"], "INV_Misc_Coin_02" }, { "D", L["Créatures"], "Ability_Hunter_Pet_Wolf" },
	{ "B", L["Donjons"], "INV_Misc_Key_03" }, { "F", L["Artisanat"], "Trade_BlackSmithing" } }

---------------------------------------------------------------- données
local function Data()
	if not PixelHubGear then C_AddOns.LoadAddOn("PixelHub_Gear") end
	return PixelHubGear
end

local function Split(text, by)
	local out = {}
	for part in (text .. by):gmatch("([^" .. by .. "]*)" .. by) do table.insert(out, part) end
	return out
end

local npcs = {}
local function Npc(key)
	if npcs[key] == nil then
		local raw = Data().npcs[key]
		if not raw then npcs[key] = false; return false end
		local parts = Split(raw, "|")
		local h = Split(parts[1], ";")
		local n = { name = h[1], low = tonumber(h[2]) or 0, high = tonumber(h[3]) or 0, rank = tonumber(h[4]) or 0, side = h[5], spots = {} }
		for i = 2, #parts do
			local map, list = parts[i]:match("^(%d+):(.*)$")
			for x, y in (list or ""):gmatch("(%d+),(%d+)") do table.insert(n.spots, { map = tonumber(map), x = x / 1000, y = y / 1000 }) end
		end
		npcs[key] = n
	end
	return npcs[key]
end

local quests = {}
local function Quest(id)
	if quests[id] == nil then
		local raw = Data().quests[id]
		if not raw then quests[id] = false; return false end
		local h = Split(raw, ";")
		quests[id] = { id = id, name = h[1], level = tonumber(h[2]) or 0, need = tonumber(h[3]) or 0, side = h[4], classes = tonumber(h[5]) or 0,
			before = h[6] ~= "" and Split(h[6], ",") or {}, givers = Split(h[7], ","), event = h[8] == "e" }
	end
	return quests[id]
end

local CLASS_BIT = { WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8, PRIEST = 16, SHAMAN = 64, MAGE = 128, WARLOCK = 256, DRUID = 1024 }
local function ForMe(mask) return mask == 0 or bit.band(mask, CLASS_BIT[select(2, UnitClass("player"))] or 0) ~= 0 end
local function Camp() return ns.Camp() == "Alliance" and "A" or "H" end
local function Done(q) return C_QuestLog.IsQuestFlaggedCompleted(q) and true or false end

---------------------------------------------------------------- positions
-- Le point le plus proche de toi, et sa distance (math.huge sur un autre continent).
local function Nearest(spots)
	local here, px, py = ns.PlayerWorld()
	local best, far = spots[1], math.huge
	for _, s in ipairs(spots) do
		if not s.wx then s.continent, s.wx, s.wy = ns.ToWorld(s.map, s.x, s.y) end
		if s.wx and s.continent == here then
			local d = math.sqrt((s.wx - px) ^ 2 + (s.wy - py) ^ 2)
			if d < far then best, far = s, d end
		end
	end
	return best, far
end

-- Où aller pour cette source. Un donneur de quête peut exister à deux endroits, selon l'avancement de l'histoire.
local function Target(s)
	local best, far = Nearest(s.spots)
	if s.kind == "Q" and #s.spots > 1 then
		local known = ns.QuestSpot(s.spots)
		if known and known ~= best then return known, select(2, Nearest({ known })) end
	end
	return best, far
end

local function Zone(map)
	local info = C_Map.GetMapInfo(map)
	return info and info.name or "?"
end

local function Dungeon(id) return GetRealZoneText(id) or L["Donjon"] end
local doors = {}
local function Door(id)
	if not doors[id] then
		local h = Data().instances[id] and Split(Data().instances[id], ";")
		if not h then return end
		doors[id] = h[1] ~= "0" and { { map = tonumber(h[1]), x = tonumber(h[2]), y = tonumber(h[3]) } } or {} -- 0 : entrée inconnue
		doors[id].raid = h[4] == "r"
	end
	return doors[id]
end

-- Niveau d'un donjon dont les boss n'en ont pas dans les données : celui de l'ensemble de son butin (niveau requis médian, plus 5).
local depths, depthsOf
local function Depth(inst)
	if depthsOf ~= Data() then
		local needs = {}
		depths, depthsOf = {}, Data()
		for _, raw in pairs(Data().items) do
			local list, need = raw:match("|B:([^|]+)"), tonumber(raw:match("^%d+"))
			if list and need > 0 then
				for n in list:gmatch("(%d+)=%d+=") do
					n = tonumber(n)
					needs[n] = needs[n] or {}
					table.insert(needs[n], need)
				end
			end
		end
		for n, all in pairs(needs) do
			table.sort(all)
			depths[n] = all[math.ceil(#all / 2)] + 5
		end
	end
	return depths[inst] or 99
end

---------------------------------------------------------------- d'où vient un objet
local function Percent(mille) return mille >= 100 and (L["%d %%"]):format(mille / 10 + 0.5) or ns.Decimal((L["%.1f %%"]):format(mille / 10)) end

-- Mes métiers : numéro du métier -> niveau.
local function Skills()
	local out = {}
	for _, i in pairs({ GetProfessions() }) do
		local name, _, rank, _, _, _, line = GetProfessionInfo(i)
		line = ns.CraftLine(line, name) or line
		if line then out[line] = rank end
	end
	return out
end

-- Chaque provenance : { kind, ease (plus petit = plus simple), text, spots, title, far }. « level » : le niveau visé.
local function Sources(id, raw, level, skills)
	local out = {}
	local function Add(s) table.insert(out, s) end
	local money = GetMoney()
	-- Le marchand peut exiger une réputation.
	local rank
	local faction, standing = raw:match("|R:(%d+)=(%d+)")
	if faction then
		local info = C_Reputation.GetFactionDataByID(tonumber(faction))
		if not info or (info.reaction or 0) < tonumber(standing) then
			rank = (_G["FACTION_STANDING_LABEL" .. standing] or "?") .. (info and info.name and " : " .. (ns.Readable(info.name) or "?") or "")
		end
	end
	for part in raw:gmatch("|([^|]+)") do
		local kind, extra, list = part:match("^(%a)(%d*):(.*)$")
		if kind == "Q" then
			for n in list:gmatch("%d+") do
				local q = Quest(tonumber(n))
				if q and not q.event and (q.side == "" or q.side == Camp()) and ForMe(q.classes) and q.need <= level and q.level <= level + 3 and not Done(q.id) then
					local active = C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(q.id)
					local open = #q.before == 0
					for _, b in ipairs(q.before) do open = open or Done(tonumber(b)) end
					local spots, who = {}, nil
					for _, g in ipairs(q.givers) do
						local giver = Npc(g)
						if giver then
							who = who or giver.name
							for _, s in ipairs(giver.spots) do table.insert(spots, s) end
						end
					end
					Add({ kind = "Q", ease = (active and 0 or open and 10 or 25) + math.max(0, q.level - UnitLevel("player")) * 3, quest = q, spots = spots, title = who or q.name, active = active, closed = not open })
				end
			end
		elseif kind == "V" then
			local price, spots, title = tonumber(extra) or 0, {}, nil
			for n in list:gmatch("%d+") do
				local v = Npc("c" .. n)
				if v and (v.side == "" or v.side:find(Camp(), 1, true)) then
					for _, s in ipairs(v.spots) do
						s.name = v.name
						table.insert(spots, s)
					end
				end
			end
			if #spots > 0 then Add({ kind = "V", ease = (rank and 80 or 0) + (money >= price and 12 or 75), price = price, spots = spots, rank = rank }) end
		elseif kind == "D" then
			local best, rate
			for n, c in list:gmatch("(%d+)=(%d+)") do
				local m = Npc("c" .. n)
				c = tonumber(c)
				if m and not m.side:find(Camp(), 1, true) and m.high > 0 and m.low <= level + 3 and (not rate or c > rate) then best, rate = m, c end
			end
			if best then Add({ kind = "D", ease = 60 - math.min(35, rate / 10) + (best.rank > 0 and 10 or 0), npc = best, rate = rate, spots = best.spots, title = best.name }) end
		elseif kind == "B" then
			local best
			for inst, c, name, lv in list:gmatch("(%d+)=(%d+)=([^=,]*)=(%d+)") do
				lv = tonumber(lv)
				if lv == 0 then lv = Depth(tonumber(inst)) end
				if lv <= level + 5 and (not best or tonumber(c) > best.rate) then best = { rate = tonumber(c), inst = tonumber(inst), boss = name } end
			end
			local door = best and Door(best.inst)
			if best then Add({ kind = "B", raid = door and door.raid, ease = (door and door.raid and 90 or 70) - math.min(25, best.rate / 10), rate = best.rate, inst = best.inst, boss = best.boss, spots = door, title = Dungeon(best.inst) }) end
		elseif kind == "F" then
			local line, need = list:match("(%d+)/(%d+)")
			line, need = tonumber(line), tonumber(need)
			local info = C_TradeSkillUI.GetTradeSkillDisplayName and C_TradeSkillUI.GetTradeSkillDisplayName(line) or L["Métier"]
			Add({ kind = "F", ease = skills[line] and (skills[line] >= need and 15 or 45) or 55, craft = info, need = need, mine = skills[line] })
		end
	end
	local price, seen = M.OnSale(id)
	if price and time() - seen < 7 * 86400 then Add({ kind = "H", ease = money >= price and 14 or 77, price = price, seen = seen }) end
	for _, s in ipairs(out) do
		-- Sur un autre continent : possible, mais seulement si rien de plus proche ne convient.
		s.away = s.spots and s.spots[1] and select(2, Target(s)) == math.huge or nil
		if s.away then s.ease = s.ease + 30 end
	end
	table.sort(out, function(a, b) return a.ease < b.ease end)
	return out
end

-- Ce que vaut un objet compte tenu de l'effort : 1 pour ce qui est à ta porte.
local EFFORT = { Q = 1, V = 1, H = 1, D = 0.8, B = 0.6, F = 0.6 }
local function Reach(s)
	local k = EFFORT[s.kind]
	if s.kind == "F" and s.mine and s.mine >= s.need then k = 0.9 end
	if s.kind == "D" or s.kind == "B" then k = k * math.min(1, 0.35 + s.rate / 250) end -- 25 % de chance ou plus : plein tarif, ou presque
	if s.raid then k = k * 0.4 end
	if s.rank then k = k * 0.15 end
	if s.kind == "Q" and not s.spots[1] then k = k * 0.5 end -- on ne sait pas où la prendre
	if s.price and s.price > GetMoney() then k = k * 0.3 end
	if s.active then k = 2 elseif s.closed then k = k * 0.4 end
	return s.away and k * 0.15 or k -- un voyage : seulement si rien de proche ne vaut le coup
end

local function Describe(s)
	local far = ""
	if s.spots and s.spots[1] then
		local spot, d = Target(s)
		s.spot = spot
		far = "  " .. GREY .. Zone(spot.map) .. (d < math.huge and (", %d m"):format(d) or L[", loin d'ici"]) .. "|r"
		if s.kind == "V" then s.title = spot.name end
	elseif s.spots then far = "  " .. GREY .. L["lieu inconnu|r"]
	end
	if s.kind == "Q" then
		local name = C_QuestLog.GetTitleForQuestID(s.quest.id)
		if not name and C_QuestLog.RequestLoadQuestByID then C_QuestLog.RequestLoadQuestByID(s.quest.id) end
		return L["Quête : "] .. (ns.Readable(name) or s.quest.name) .. (s.active and GREEN .. L[" (en cours)|r"] or s.closed and GREY .. L[" (suite de quêtes)|r"] or "") .. far
	elseif s.kind == "V" then return L["Marchand : "] .. (s.title or "?") .. ", " .. M.Coins(s.price) .. (GetMoney() < s.price and RED .. L[" (trop cher)|r"] or "") .. (s.rank and RED .. " (" .. s.rank .. ")|r" or "") .. far
	elseif s.kind == "D" then return (L["Créature : %s (niv. %d%s), %s"]):format(s.npc.name, s.npc.high, s.npc.rank > 0 and L[" élite"] or "", Percent(s.rate)) .. far
	elseif s.kind == "B" then return (s.raid and L["Raid : "] or L["Donjon : "]) .. s.title .. ", " .. (Data().bosses and Data().bosses[s.boss] or s.boss) .. (s.rate > 0 and ", " .. Percent(s.rate) or "") .. far
	elseif s.kind == "F" then return ("%s %d"):format(s.craft, s.need) .. (s.mine and (s.mine >= s.need and GREEN .. L[" (tu peux l'apprendre)|r"] or GREY .. L[" (tu es à "] .. s.mine .. ")|r") or GREY .. L[" (à faire fabriquer)|r"])
	end
	return L["Hôtel des ventes : "] .. M.Coins(s.price) .. GREY .. "  " .. M.Ago(s.seen) .. "|r" .. (GetMoney() < s.price and RED .. L[" (trop cher)|r"] or "")
end

---------------------------------------------------------------- analyse
-- Le jeu ne connaît pas d'avance tous les objets : on les lui demande par petits paquets, sans à-coup.
local BATCH, TRIES = 60, 12
local function Judge(e, level, skills)
	local r = ns.GearJudge("item:" .. e.id)
	if not r then return false end
	if r.late and e.tries < TRIES then return true, true end
	if r.better then
		e.r, e.slot = r, SAME[r.slot] or r.slot
		e.sources = Sources(e.id, e.raw, level, skills)
		if #e.sources > 0 then table.insert(found, e) end
	end
	return true
end

local function Analyse()
	found, offset = {}, 0
	local level = math.min(60, UnitLevel("player") + ahead)
	local todo, skills = {}, Skills()
	for id, raw in pairs(Data().items) do
		local need, power, quality, mask = raw:match("^(%d+);(%d+);(%d+);(%d+)")
		need, power = tonumber(need), tonumber(power)
		-- Trop vieux pour toi : inutile d'interroger le jeu.
		if need <= level and power <= level + 12 and power >= level - 18 and ForMe(tonumber(mask)) and ns.GearCan(id) then
			local priced = M.OnSale(id)
			if priced or raw:find("|", 1, true) then table.insert(todo, { id = id, raw = raw, quality = tonumber(quality), tries = 0 }) end
		end
	end
	work = { list = todo, total = #todo, level = level, skills = skills }
end

local function Step()
	if not work then return end
	local later = {}
	for _ = 1, math.min(BATCH, #work.list) do
		local e = table.remove(work.list)
		local name, _, _, power, need = C_Item.GetItemInfo(e.id)
		if not name then
			e.tries = e.tries + 1
			C_Item.RequestLoadItemDataByID(e.id)
			if e.tries < TRIES then table.insert(later, e) end
		elseif (need or 0) <= work.level and (power or 0) <= work.level + 12 then -- les données ont des fiches vides : le jeu a le dernier mot
			-- Un effet « Équipé : » pas encore chargé : la note serait fausse, l'objet repasse en fin de file.
			e.tries = e.tries + 1
			if select(2, Judge(e, work.level, work.skills)) then table.insert(later, e) end
		end
	end
	-- Ceux qu'on attend repassent en fin de file.
	for _, e in ipairs(later) do table.insert(work.list, 1, e) end
	if #work.list == 0 then work = nil end
end

local function Best(e)
	for _, s in ipairs(e.sources) do if only == "" or s.kind == only then return s end end
end

local function Listing()
	local out, tops = {}, {}
	for _, e in ipairs(found) do
		e.source = Best(e)
		if e.source then
			e.worth = e.r.gain * Reach(e.source)
			local t = tops[e.slot]
			if not t or e.worth > t.worth then tops[e.slot] = e end
			if slot == 0 or slot == e.slot then table.insert(out, e) end
		end
	end
	table.sort(out, function(a, b)
		if a.worth ~= b.worth then return a.worth > b.worth end
		return a.id < b.id
	end)
	-- Deux récompenses d'une même quête au même emplacement : seule la meilleure compte.
	local single, seen = {}, {}
	for _, e in ipairs(out) do
		local key = e.source.kind == "Q" and e.source.quest.id .. ":" .. e.slot
		if not key or not seen[key] then table.insert(single, e) end
		if key then seen[key] = true end
	end
	out = single
	if slot == 0 then
		-- Vue d'ensemble : au plus trois objets par emplacement, sinon les armes prennent toute la place.
		local kept, count = {}, {}
		for _, e in ipairs(out) do
			count[e.slot] = (count[e.slot] or 0) + 1
			if count[e.slot] <= 3 then table.insert(kept, e) end
		end
		out = kept
	end
	return out, tops
end

-- « +64 % », puis « 5 fois mieux » : au-delà, un pourcentage ne parle plus.
local function Gain(r)
	if r.empty then return GREEN .. L["vide|r"] end
	return GREEN .. (r.percent < 200 and (L["+%d %%|r"]):format(r.percent) or r.percent < 1900 and ("x %d|r"):format(r.percent / 100 + 1) or "x 20|r")
end

---------------------------------------------------------------- fenêtre
local function Go(e)
	local s = e.source
	if s.kind == "H" then return ns.AuctionFind(e.id, (C_Item.GetItemInfo(e.id))) end
	if s.spots and not s.spots[1] then return ns.Print(L["je ne connais pas l'endroit exact, je ne peux pas t'y guider."]) end
	if not s.spots then return ns.Print(L["cet objet se fabrique : pas de lieu où te guider."]) end
	local spot = Target(s)
	if not spot.wx then return ns.Print(L["la carte de cette zone n'est pas encore prête, réessaie."]) end
	ns.GuideTo(s.kind == "V" and spot.name or s.title, spot.continent, spot.wx, spot.wy)
end

local function Tip(self)
	local e = self.entry
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetItemByID(e.id)
	GameTooltip:AddLine(" ")
	for i, s in ipairs(e.sources) do
		if i <= 5 then GameTooltip:AddLine(Describe(s), 0.93, 0.91, 0.86, true) end
	end
	GameTooltip:AddLine(e.source.kind == "H" and L["Clic : chercher à l'hôtel des ventes"] or e.source.spots and e.source.spots[1] and L["Clic : me guider"] or "", 0.45, 0.85, 0.45)
	GameTooltip:Show()
end

local function Build()
	window = CreateFrame("Frame", "PixelHubUpgradesFrame", UIParent)
	window:Hide()
	window:SetSize(WIDTH, HEIGHT)
	window:SetFrameStrata("HIGH")
	window:SetToplevel(true)
	ns.Movable(window, "upgrades", "CENTER", 0, 10)
	ns.Skin(window, true)
	table.insert(UISpecialFrames, "PixelHubUpgradesFrame")
	ns.Cover(window, "upgrades", 62)
	ns.Icon(window, 42, "INV_Misc_Gem_Variety_01"):SetPoint("TOPLEFT", 20, -16)
	local title = ns.Title(window, 22)
	title:SetPoint("TOPLEFT", 74, -17)
	title:SetText(L["Mes prochains objets"])
	window.sub = ns.Text(window, 12, C.dim)
	window.sub:SetPoint("TOPLEFT", 74, -43)
	ns.Emblem(window, 40):SetPoint("TOPRIGHT", -54, -16)
	ns.Button(window, "X", 28, function() window:Hide() end):SetPoint("TOPRIGHT", -16, -18)

	-- D'où l'objet peut venir : toutes les provenances, ou une seule.
	window.kinds = {}
	local w = (WIDTH - 40 - 6 * 6) / 7
	for i, k in ipairs(KINDS) do
		local b = ns.PictureTab(window, w, 32, ({ "gear", "newquests", "vendor", "auction", "path", "books", "forge" })[i], k[3], k[2], function()
			only, offset = k[1], 0
			window.Refresh()
		end)
		b:SetPoint("TOPLEFT", 20 + (i - 1) * (w + 6), -78)
		window.kinds[k[1]] = b
	end

	-- À gauche, tes emplacements avec le meilleur gain possible.
	window.slots = {}
	for i = 0, #SLOT_NAMES do
		local s = i == 0 and { 0, L["Tout l'équipement"] } or SLOT_NAMES[i]
		local b = CreateFrame("Button", nil, window)
		b:SetSize(LEFT, 29)
		b:SetPoint("TOPLEFT", 20, -122 - i * 31)
		b.shade = b:CreateTexture(nil, "BACKGROUND")
		b.shade:SetAllPoints()
		local lit = b:CreateTexture(nil, "HIGHLIGHT")
		lit:SetAllPoints()
		lit:SetColorTexture(1, 1, 1, 0.07)
		b.icon = ns.Icon(b, 24, i == 0 and "INV_Chest_Plate06" or "INV_Misc_QuestionMark")
		b.icon:SetPoint("LEFT", 3, 0)
		b.name = ns.Text(b, 13)
		b.name:SetPoint("LEFT", 34, 0)
		b.name:SetText(s[2])
		b.gain = ns.Text(b, 12, nil, "RIGHT")
		b.gain:SetPoint("RIGHT", -8, 0)
		b:SetScript("OnClick", function() slot, offset = s[1], 0; window.Refresh() end)
		b.slot = s[1]
		window.slots[i] = b
	end

	local wide = WIDTH - 40 - LEFT - 12
	window.rows = {}
	for i = 1, ROWS do
		local r = CreateFrame("Button", nil, window)
		r:SetSize(wide, ROW - 3)
		r:SetPoint("TOPRIGHT", -20, -122 - (i - 1) * ROW)
		local shade = r:CreateTexture(nil, "BACKGROUND")
		shade:SetAllPoints()
		shade:SetColorTexture(0, 0, 0, 0.42)
		local lit = r:CreateTexture(nil, "HIGHLIGHT")
		lit:SetAllPoints()
		lit:SetColorTexture(1, 1, 1, 0.07)
		r.edge = r:CreateTexture(nil, "ARTWORK")
		r.edge:SetPoint("TOPLEFT")
		r.edge:SetPoint("BOTTOMLEFT")
		r.edge:SetWidth(3)
		r.icon = ns.Icon(r, 34, "INV_Misc_QuestionMark")
		r.icon:SetPoint("LEFT", 8, 0)
		r.name = ns.Text(r, 14)
		r.name:SetPoint("TOPLEFT", 50, -6)
		r.name:SetWidth(wide - 210)
		r.name:SetWordWrap(false)
		r.from = ns.Text(r, 11)
		r.from:SetPoint("BOTTOMLEFT", 50, 6)
		r.from:SetWidth(wide - 130)
		r.from:SetWordWrap(false)
		r.gain = ns.Text(r, 15, nil, "RIGHT")
		r.gain:SetPoint("TOPRIGHT", -10, -6)
		r.slot = ns.Text(r, 11, C.dim, "RIGHT")
		r.slot:SetPoint("BOTTOMRIGHT", -10, 6)
		r:SetScript("OnClick", function(self)
			local link = select(2, C_Item.GetItemInfo(self.entry.id))
			if link and IsModifiedClick() and HandleModifiedItemClick(link) then return end
			Go(self.entry)
		end)
		r:SetScript("OnEnter", Tip)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		window.rows[i] = r
	end
	window.scene = ns.Banner(window, "upgrades", wide, ROWS * ROW - 3, 0.35, 0.8)
	window.scene:SetPoint("TOPRIGHT", -20, -122)
	local words = CreateFrame("Frame", nil, window.scene)
	words:SetSize(wide - 120, 100)
	words:SetPoint("CENTER")
	ns.Skin(words, false, 0.88)
	window.empty = ns.Text(words, 14, nil, "CENTER")
	window.empty:SetPoint("CENTER")
	window.empty:SetWidth(wide - 160)

	-- Niveaux d'avance.
	window.levels = {}
	for i, n in ipairs({ 0, 2, 5 }) do
		local b = ns.Button(window, n == 0 and L["À mon niveau"] or (L["+ %d niveaux"]):format(n), 112, function()
			ahead = n
			Analyse()
			window.Refresh()
		end)
		b:SetHeight(26)
		b:SetPoint("BOTTOMLEFT", 20 + LEFT + 12 + (i - 1) * 118, 14)
		window.levels[n] = b
	end
	window.foot = ns.Text(window, 11, C.dim, "RIGHT")
	window.foot:SetPoint("BOTTOMRIGHT", -22, 21)

	function window.Refresh()
		local list, tops = Listing()
		for _, k in ipairs(KINDS) do window.kinds[k[1]].On(only == k[1]) end
		for n, b in pairs(window.levels) do b:SetAlpha(n == ahead and 1 or 0.5) end
		for i, b in pairs(window.slots) do
			local on = b.slot == slot
			b.shade:SetColorTexture(on and C.gold[1] * 0.35 or 0, on and C.gold[2] * 0.35 or 0, on and C.gold[3] * 0.35 or 0, on and 0.75 or 0.42)
			if i > 0 then
				b.icon.art:SetTexture(GetInventoryItemTexture("player", b.slot) or "Interface\\PaperDoll\\UI-Backpack-EmptySlot")
				b.gain:SetText(tops[b.slot] and Gain(tops[b.slot].r) or GREY .. "-|r")
			end
		end
		-- Pendant l'analyse la liste est vide : on garde la place.
		offset = math.max(0, work and offset or math.min(offset, #list - ROWS))
		for i, r in ipairs(window.rows) do
			local e = list[offset + i]
			r:SetShown(e ~= nil)
			if e then
				r.entry = e
				local name, _, quality, _, need = C_Item.GetItemInfo(e.id)
				local color = ITEM_QUALITY_COLORS[quality or e.quality] or ITEM_QUALITY_COLORS[1]
				r.icon.art:SetTexture(C_Item.GetItemIconByID(e.id) or "Interface\\Icons\\INV_Misc_QuestionMark")
				r.edge:SetColorTexture(color.r or 1, color.g or 1, color.b or 1, 0.9)
				r.name:SetText((color.hex or "") .. (name or "?") .. "|r" .. ((need or 0) > UnitLevel("player") and "  " .. RED .. L["niv. "] .. need .. "|r" or ""))
				local more = #e.sources - 1
				r.from:SetText(Describe(e.source) .. (more > 0 and GREY .. "  (+" .. more .. ")|r" or ""))
				r.gain:SetText(Gain(e.r))
				for _, s in ipairs(SLOT_NAMES) do if s[1] == e.slot then r.slot:SetText(s[2]) end end
			end
		end
		window.scene:SetShown(#list == 0)
		window.empty:SetText(work and L["Je passe en revue les objets de ton niveau..."] or L["Rien de mieux à ton niveau par ce moyen.\nEssaie « + 2 niveaux », ou « Tout » en haut."])
		window.sub:SetText(work and (L["Analyse : %d %%"]):format((1 - #work.list / math.max(1, work.total)) * 100)
			or (L["%s, niveau %d  -  %d améliorations possibles"]):format(ns.GearSpec() or "", UnitLevel("player"), #found))
		window.foot:SetText(#list > ROWS and L["Clic : me guider ou acheter.  Molette : suite"] or L["Clic : me guider ou acheter"])
	end
	window:EnableMouseWheel(true)
	window:SetScript("OnMouseWheel", function(_, delta) offset = offset - delta * 2; window.Refresh() end)
	local clock = 0
	window:SetScript("OnUpdate", function(_, elapsed)
		clock = clock + elapsed
		if not work or clock < 0.1 then return end
		clock = 0
		Step()
		window.Refresh()
	end)
	window:SetScript("OnShow", function() Analyse(); window.Refresh() end)
end

-- L'équipement, le niveau ou les prix (scan de l'hôtel des ventes) ont changé : on recommence, un peu après.
local soon = false
function ns.UpgradesChanged()
	if soon or not window or not window:IsShown() then return end
	soon = true
	C_Timer.After(1, function()
		soon = false
		if not window:IsShown() then return end
		local keep = offset
		Analyse()
		offset = keep
		window.Refresh()
	end)
end
ns.On("PLAYER_EQUIPMENT_CHANGED", ns.UpgradesChanged)
ns.On("PLAYER_LEVEL_UP", ns.UpgradesChanged)
ns.On("QUEST_TURNED_IN", ns.UpgradesChanged)

function ns.UpgradesCommand()
	if not ns.Active(KEY) then return ns.Print(L["le module Objets n'est pas actif."]) end
	if not ns.Active("gear") then return ns.Print(L["active aussi le module Équipement : c'est lui qui note les objets."]) end
	if not Data() then return ns.Print(L["le dossier PixelHub_Gear est absent ou désactivé dans la liste des addons."]) end
	if not window then Build() end
	window:SetShown(not window:IsShown())
end
function ns.UpgradesHide() if window then window:Hide() end end

ns.NewModule({
	key = KEY,
	icon = "INV_Misc_Gem_Variety_01",
	art = "rogue-assassination",
	group = L["Personnage"],
	name = L["Objets"],
	desc = L["Mes prochains objets : ce qui améliorerait ton équipement à ton niveau, où le trouver (quête, marchand, enchères, créature, donjon, métier), et le guidage en un clic. Les notes viennent du module Équipement. |cffffd15c/ph objets|r ouvre la fenêtre."],
	default = true,
	Disable = ns.UpgradesHide,
	BuildPage = function(page, anchor)
		ns.Button(page, L["Ouvrir mes prochains objets"], 230, function() ns.UpgradesCommand() end):SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -12)
	end,
})
