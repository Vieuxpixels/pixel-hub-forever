-- Tri des sacs (/ph tri) : pour chaque objet, garder, vendre au marchand, vendre à l'hôtel des ventes ou jeter, et pourquoi.
-- Les quêtes et les métiers viennent de PixelHub_Uses (chargé au premier besoin), les prix de l'hôtel des ventes,
-- les notes d'équipement du module Équipement. Rien n'est jamais vendu ni jeté sans un clic.
local _, ns = ...
local L = ns.L
local C, M = ns.C, ns.Market
local KEY = "sort"
local CLASS = { food = 0, bag = 1, weapon = 2, gem = 3, armor = 4, reagent = 5, ammo = 6, trade = 7, recipe = 9, quiver = 11, quest = 12, key = 13, misc = 15 }
local FOOD, POTION, ELIXIR = 5, 1, 2
local BUYBACK = 12        -- le marchand ne rend que les 12 derniers objets vendus : jamais plus par clic
local OLD, SOON = 8, 5    -- quêtes trop basses, et quêtes bientôt accessibles, en niveaux d'écart
local GREEN, GOLD, BLUE, RED, GREY = "|cff5ad973", "|cffffd84d", "|cff7fb8ff", "|cffff6a50", "|cffa09a90"
-- Outils de métier et objets de classe : jamais à vendre.
local TOOLS = {}
for _, id in ipairs({ 6948, 2901, 5956, 7005, 6219, 10498, 4471, 5060, 6218, 6339, 11130, 11145, 16207, 9149, 13503, 5175, 5176, 5177, 5178, 6256, 6365, 6366, 6367, 12225, 19970, 6265 }) do TOOLS[id] = true end
local WAYS = {
	vendor = { L["Marchand"], GOLD, "INV_Misc_Coin_01", "vendor", L["À vendre au marchand"], "Interface\\Icons\\INV_Misc_Coin_01" },
	auction = { L["Enchères"], BLUE, "INV_Hammer_20", "auction", L["À vendre à l'hôtel des ventes"], "Interface\\Icons\\INV_Hammer_20" },
	toss = { L["À jeter"], RED, "INV_Misc_Bone_HumanSkull_01", "errors", L["À jeter"], "Interface\\RaidFrame\\ReadyCheck-NotReady" },
	keep = { L["À garder"], GREEN, "INV_Misc_Bag_10", "gear", L["À garder"] },
	unsure = { L["À toi de voir"], GREY, "INV_Misc_QuestionMark", "diagnostic", L["À toi de voir"] },
}
local ORDER = { "vendor", "auction", "toss", "keep", "unsure" }

local window, near
local view, offset = "vendor", 0
local verdicts = {}       -- lien d'objet et liaison -> avis déjà rendu
local used                -- métier -> composants de tes recettes connues
local skills              -- métier -> { niveau, nom }

---------------------------------------------------------------- données
local function Uses()
	if not PixelHubUses then C_AddOns.LoadAddOn("PixelHub_Uses") end
	return PixelHubUses
end

local function Mine()
	local db = ns.db.sort or {}
	ns.db.sort = db
	db.mine = db.mine or {} -- objet -> "keep" ou "sell" : ton choix passe avant tout
	return db.mine
end

local function Skills()
	if skills then return skills end
	skills = {}
	for _, i in pairs({ GetProfessions() }) do
		local name, _, rank, _, _, _, line = GetProfessionInfo(i)
		rank, line = ns.Readable(rank), ns.CraftLine(line, name) or line
		if line and rank then skills[line] = { rank, name } end
	end
	return skills
end

local quests = {}
local function Quest(id)
	if quests[id] == nil then
		local name, level, need, side, classes, flags, skill = (PixelHubUses.quests[id] or ""):match("^([^;]*);(%d+);(%d+);(%u?);(%d+);(%l*);([%d/]*)$")
		quests[id] = name and { name = name, level = tonumber(level), need = tonumber(need), side = side, classes = tonumber(classes),
			again = flags:find("p") ~= nil, event = flags:find("e") ~= nil, line = tonumber(skill:match("^%d+")), rank = tonumber(skill:match("%d+$")) } or false
	end
	return quests[id]
end

-- Une quête que ce personnage pourrait faire un jour : bon camp, bonne classe, bon métier.
local function ForMe(q)
	if q.side ~= "" and q.side ~= (ns.Camp() == "Alliance" and "A" or "H") then return false end
	local class = select(3, UnitClass("player"))
	if q.classes > 0 and class and bit.band(q.classes, 2 ^ (class - 1)) == 0 then return false end
	return not q.line or Skills()[q.line] ~= nil
end

local function Titled(q) return ns.french and "« " .. q.name .. " »" or '"' .. q.name .. '"' end

-- L'état des quêtes qui demandent un objet : "now" (en cours), "next" (à ta portée), "later" (trop haute), "low" (trop basse),
-- "again" (répétable), "done" (toutes faites) ou "other" (pas pour toi). La plus utile l'emporte.
local RANKS = { now = 7, next = 6, later = 5, again = 4, low = 3, done = 2, other = 1 }
local function QuestState(list)
	local best, name
	local level = UnitLevel("player")
	for id in list:gmatch("%d+") do
		id = tonumber(id)
		local q = Quest(id)
		if q then
			local state
			if C_QuestLog.IsOnQuest(id) then state = "now"
			elseif C_QuestLog.IsQuestFlaggedCompleted(id) and not q.again then state = "done"
			elseif q.event or not ForMe(q) then state = "other"
			elseif q.again then state = "again"
			elseif q.need > level + SOON then state = "later"
			elseif q.level > 0 and q.level < level - OLD then state = "low"
			else state = "next" end
			if not best or RANKS[state] > RANKS[best] then best, name = state, Titled(q) end
		end
	end
	return best, name
end

---------------------------------------------------------------- avis
-- Où le vendre : ce que ça rapporte vraiment à l'hôtel des ventes, commission déduite, contre le prix du marchand.
local function Sell(item, why)
	local price = not item.bound and M.Worth(item.id)
	local net = price and price * (1 - M.Cut())
	if net and net > item.sell * 1.15 and net - item.sell >= 5 then return "auction", why, net end
	if not price and not item.bound and (item.class == CLASS.trade or item.class == CLASS.recipe or item.quality >= 2) and item.quality > 0 then
		return "auction", why .. L[" (prix inconnu : fais un scan)"], item.sell
	end
	if item.sell > 0 then return "vendor", why, item.sell end
end

local function Craft(list)
	local best
	for line, low, high in list:gmatch("(%d+)/(%d+)/(%d+)/%d+") do
		local mine = Skills()[tonumber(line)]
		if mine and mine[1] < tonumber(high) then
			local now = mine[1] >= tonumber(low)
			if not best or now and not best.now then best = { name = mine[2], low = tonumber(low), high = tonumber(high), now = now } end
		end
	end
	return best
end

-- Un composant qui ne fait plus progresser peut encore servir : une potion grise reste une bonne potion.
-- Renvoie la raison, ou rien s'il n'entre dans aucune recette connue de tes métiers.
local function StillUsed(id, list)
	for line in list:gmatch("(%d+)/%d+/%d+/%d+") do
		line = tonumber(line)
		local mine, raw = Skills()[line], PixelHubUses.recipes[line]
		if mine and raw and ns.KnownRecipes then
			used = used or {}
			if not used[line] then
				local known, parts = ns.KnownRecipes(), {}
				for spell, needs in raw:gmatch("(%d+)/%d+/%d+/%d+/%d+/%d*/([%d%*%+]+)") do
					if known[tonumber(spell)] then
						parts.read = true
						for part in needs:gmatch("(%d+)%*") do parts[tonumber(part)] = true end
					end
				end
				used[line] = parts
			end
			if used[line][id] then return (L["%s : sert encore à une recette que tu connais"]):format(mine[2]) end
			if not used[line].read then return (L["%s : ouvre ce métier une fois pour avoir un avis"]):format(mine[2]) end
		end
	end
end

local waits = {} -- lien -> relectures déjà faites
local missing, late = false, false -- fiche ou effet que le jeu n'a pas encore envoyé
local function Gear(item)
	if item.place == "INVTYPE_BODY" or item.place == "INVTYPE_TABARD" then return "unsure", L["une tenue : à toi de voir"] end
	if item.quality >= 6 then return "keep", L["objet hors du commun"] end
	if not ns.Active("gear") then
		if item.quality >= 2 then return "unsure", L["active le module Équipement pour avoir un avis"] end
	else
		if not ns.GearSpec() then return end -- le module Équipement ne t'a pas encore lu : pas d'avis pour l'instant
		local r = ns.GearJudge(item.link)
		-- Un effet « Équipé : » pas encore chargé : jamais « à vendre » sur une note incomplète. Relu tout seul un peu après.
		if r and r.late then
			waits[item.link] = (waits[item.link] or 0) + 1
			-- Un texte qui n'arrive jamais : on s'en tient à « à toi de voir ».
			if waits[item.link] <= 20 then missing, late = true, true end
			return "unsure", L["effet spécial, difficile à noter"]
		end
		if r and r.unfit and r.gain > 0 then return "unsure", L["pas les statistiques de ton rôle : à toi de voir"] end
		if r and r.gain > 0 then
			if item.need > UnitLevel("player") then return "keep", (L["mieux que ce que tu portes, au niveau %d"]):format(item.need) end
			if r.better then return "keep", L["mieux que ce que tu portes"] end
		end
		if not r and item.quality >= 2 and ns.GearCan(item.id) then return "unsure", L["effet spécial, difficile à noter"] end
	end
	if item.quality >= 4 then return "unsure", L["objet épique : à toi de voir"] end
	if item.bound and item.quality >= 2 and Skills()[333] then return "keep", L["à désenchanter"] end
	if item.bound and item.quality >= 3 then return "unsure", L["objet rare et lié : à toi de voir"] end
	return Sell(item, ns.GearCan(item.id) and L["moins bien que ce que tu portes"] or L["pas pour ta classe"])
end

local function Known(item)
	local info = C_TooltipInfo.GetBagItem(item.bag, item.slot)
	for _, line in ipairs(info and info.lines or {}) do
		if ns.Readable(line.leftText) == ITEM_SPELL_KNOWN then return true end
	end
end

local function Judge(item)
	local level, use = UnitLevel("player"), PixelHubUses and PixelHubUses.items[item.id] or ""
	local quest = C_Container.GetContainerItemQuestInfo(item.bag, item.slot)
	local choice = Mine()[item.id]

	-- Les quêtes en cours passent avant tout, même avant ton choix : vendre l'objet te ferait recommencer.
	local state, name = QuestState(use:match("q:([%d,]+)") or "")
	if state == "now" then return "keep", L["pour ta quête "] .. name end
	if quest and quest.isActive then return "keep", L["pour une quête en cours"] end
	if choice == "keep" then return "keep", L["choisi par toi"] end
	if choice == "sell" then
		local way, why, value = Sell(item, L["choisi par toi"])
		if way then return way, why, value end
	end

	local starts = quest and quest.questID or tonumber(use:match("s:(%d+)"))
	if starts and not C_QuestLog.IsQuestFlaggedCompleted(starts) and not C_QuestLog.IsOnQuest(starts) then
		local q = PixelHubUses and Quest(starts)
		if not q or ForMe(q) then return "keep", q and L["commence la quête "] .. Titled(q) or L["commence une quête"] end
	end
	if ns.BookState and ns.BookState(item.id) then
		if ns.BookState(item.id) ~= "done" then return "keep", L["livre de bibliothèque à rendre"] end
	end
	if item.loot then return "keep", L["à ouvrir"] end
	if TOOLS[item.id] or item.class == CLASS.key or item.class == CLASS.weapon and item.sub == 20 then return "keep", L["un outil dont tu te sers"] end
	if state == "next" then return "keep", L["pour la quête "] .. name end
	if state == "later" and (item.class == CLASS.quest or item.bound) then return "keep", L["pour plus tard, quête "] .. name end

	if item.class == CLASS.quest then
		if state == "again" then return "unsure", L["quête répétable "] .. name end
		if state == "low" then return "unsure", L["quête de bas niveau "] .. name end
		if state == "done" or state == "other" or PixelHubUses and PixelHubUses.lost[item.id] or starts then
			local why = state == "done" and L["quête déjà faite : "] .. name or state == "other" and L["quête pas pour toi : "] .. name or starts and L["quête déjà faite"] or L["sa quête n'existe plus"]
			local way, reason, value = Sell(item, why)
			if way then return way, reason, value end
			return "toss", why
		end
		return "unsure", L["objet de quête que je ne connais pas"]
	end

	if item.quality == 0 then
		local way, why, value = Sell(item, L["camelote"])
		if way then return way, why, value end
		return "toss", L["camelote sans valeur"]
	end

	if item.class == CLASS.weapon or item.class == CLASS.armor then return Gear(item) end

	-- Sans les données d'usage, un composant ou une recette passerait pour inutile : pas d'avis.
	if not PixelHubUses then return "unsure", L["le dossier PixelHub_Uses est absent : pas d'avis"] end
	local craft = Craft(use:match("r:([%d/,]+)") or "")
	if craft then
		return "keep", craft.now and (L["%s : utile jusqu'à %d"]):format(craft.name, craft.high) or (L["%s : utile à partir de %d"]):format(craft.name, craft.low)
	end

	local still = StillUsed(item.id, use:match("r:([%d/,]+)") or "")
	if still then return "unsure", still end

	if item.class == CLASS.recipe then
		if Known(item) then return Sell(item, L["recette déjà connue"]) end
		if C_PlayerInfo.CanUseItem(item.id) then return "keep", L["recette à apprendre"] end
		local line = tonumber((use:match("r:(%d+)")))
		return Sell(item, line and Skills()[line] and L["recette trop haute pour l'instant"] or L["recette d'un métier que tu n'as pas"])
	end
	if item.class == CLASS.food and (item.sub == FOOD or item.sub == POTION or item.sub == ELIXIR) then
		if level - math.max(1, item.need) >= 15 then return Sell(item, (L["dépassé : pour le niveau %d"]):format(math.max(1, item.need))) end
		return "keep", item.need > level and (L["utile au niveau %d"]):format(item.need) or L["utile à ton niveau"]
	end
	if item.class == CLASS.food then return "unsure", L["à utiliser"] end
	if item.class == CLASS.ammo or item.class == CLASS.quiver then
		local _, class = UnitClass("player")
		if class == "HUNTER" or class == "WARRIOR" or class == "ROGUE" then return "keep", L["munitions"] end
		return Sell(item, L["pas pour ta classe"])
	end
	if item.class == CLASS.trade or item.class == CLASS.gem or item.class == CLASS.reagent and use ~= "" then
		if state == "again" then
			local way, why, value = Sell(item, L["pas pour tes métiers, mais quête répétable "] .. name)
			if way then return way, why, value end
		end
		if use:find("r:", 1, true) then return Sell(item, L["pas pour tes métiers"]) end
		-- Composant absent des données : l'hôtel des ventes à la rigueur, jamais le marchand.
		local way, why, value = Sell(item, L["ne sert à aucune recette connue"])
		if way == "auction" or use ~= "" then return way, why, value end
		return "unsure", L["ne sert à aucune recette connue"]
	end
	if state == "low" or state == "done" or state == "other" then
		return Sell(item, (state == "done" and L["quête déjà faite : "] or state == "low" and L["quête de bas niveau "] or L["quête pas pour toi : "]) .. name)
	end
	return "unsure", L["je ne lui connais pas d'usage"]
end

-- Un objet du sac, avec ce que le jeu en sait. nil tant que le jeu n'a pas chargé sa fiche.
local Retry -- plus bas
local function Read(bag, slot)
	local info = C_Container.GetContainerItemInfo(bag, slot)
	local link = info and ns.Readable(info.hyperlink)
	if not link then return end
	local item = { id = info.itemID, link = link, bag = bag, slot = slot, count = info.stackCount or 1, bound = info.isBound, icon = info.iconFileID, loot = info.hasLoot, locked = info.isLocked }
	local name, _, quality, _, need, _, _, _, place, _, sell, class, sub = C_Item.GetItemInfo(link)
	if not name then
		missing = true
		C_Item.RequestLoadItemDataByID(info.itemID)
		return
	end
	item.name, item.quality, item.need, item.place, item.sell, item.class, item.sub = name, info.quality or quality or 1, need or 0, place, not info.hasNoValue and sell or 0, class, sub
	local key = link .. (item.bound and "+" or "") .. (item.loot and "o" or "")
	local v = verdicts[key]
	if not v then
		Uses()
		late = false
		local way, why, value = Judge(item)
		v = { way or "unsure", way and why or L["aucun marchand n'en veut"], value }
		if not late and (not ns.Active("gear") or ns.GearSpec()) then verdicts[key] = v end
	end
	item.way, item.why, item.value = v[1], v[2], v[3]
	return item
end

local function Each(fn)
	for bag = 0, 5 do
		for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
			local item = Read(bag, slot)
			if item then fn(item) end
		end
	end
end

---------------------------------------------------------------- vente au marchand
local function AtMerchant() return MerchantFrame and MerchantFrame:IsShown() end

local function Junk()
	local list, sum = {}, 0
	Each(function(item)
		if item.way == "vendor" and not item.locked then
			table.insert(list, item)
			sum = sum + item.sell * item.count
		end
	end)
	-- Le moins cher en premier : si tu te trompes, c'est lui qui sort de la liste de rachat.
	table.sort(list, function(a, b) return a.sell * a.count < b.sell * b.count end)
	return list, sum
end

local function SellNow()
	if InCombatLockdown() then return ns.Print(L["pas en combat."]) end
	local list = Junk()
	local count, sum = 0, 0
	for i = 1, math.min(BUYBACK, #list) do
		local item = list[i]
		-- Sans marchand, le même geste utiliserait l'objet : on revérifie à chaque fois, et que la case n'a pas changé.
		local now = AtMerchant() and C_Container.GetContainerItemInfo(item.bag, item.slot)
		if not now then break end
		if now.itemID == item.id and not now.isLocked then
			C_Container.UseContainerItem(item.bag, item.slot)
			count, sum = count + 1, sum + item.sell * item.count
		end
	end
	if count > 0 then
		ns.Print((L["%d objet(s) vendu(s) pour %s. Tu peux tous les racheter au marchand."]):format(count, M.Coins(sum)))
	end
end

---------------------------------------------------------------- marques sur les sacs
local marks = setmetatable({}, { __mode = "k" })
local function Mark(frame)
	local on = ns.Active(KEY) and ns.Opt(KEY, "marks")
	for _, button in frame:EnumerateValidItems() do
		local item = on and Read(button:GetBagID(), button:GetID())
		local image = item and WAYS[item.way][6]
		local mark = marks[button]
		if image and not mark then
			mark = button:CreateTexture(nil, "OVERLAY", nil, 6)
			mark:SetSize(15, 15)
			mark:SetPoint("TOPLEFT", 1, -1)
			mark:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			marks[button] = mark
		end
		if mark then
			if image then mark:SetTexture(image) end
			mark:SetShown(image ~= nil)
		end
	end
end

local function MarkAll()
	for _, frame in ipairs(ns.BagFrames()) do if frame:IsShown() then Mark(frame) end end
end

---------------------------------------------------------------- fenêtre
local WIDTH, HEIGHT, ROWS, ROW = 760, 640, 10, 44
local function Choose(item, choice)
	Mine()[item.id] = choice
	wipe(verdicts)
	MarkAll()
	window.Refresh()
end

local function Tip(row)
	GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
	GameTooltip:SetBagItem(row.item.bag, row.item.slot)
	GameTooltip:Show()
end

local function Build()
	window = CreateFrame("Frame", "PixelHubSortFrame", UIParent)
	window:Hide()
	window:SetSize(WIDTH, HEIGHT)
	window:SetFrameStrata("HIGH")
	window:SetToplevel(true)
	ns.Movable(window, "sort", "CENTER", 0, 10)
	ns.Skin(window, true)
	table.insert(UISpecialFrames, "PixelHubSortFrame")
	ns.Cover(window, "sort", 62)
	ns.Icon(window, 42, "INV_Misc_Bag_10"):SetPoint("TOPLEFT", 20, -16)
	local title = ns.Title(window, 22)
	title:SetPoint("TOPLEFT", 74, -17)
	title:SetText(L["Tri des sacs"])
	window.sub = ns.Text(window, 12, C.dim)
	window.sub:SetPoint("TOPLEFT", 74, -43)
	ns.Emblem(window, 40):SetPoint("TOPRIGHT", -54, -16)
	ns.Button(window, "X", 28, function() window:Hide() end):SetPoint("TOPRIGHT", -16, -18)

	window.tabs = {}
	local w = (WIDTH - 40 - 4 * 6) / 5
	for i, key in ipairs(ORDER) do
		local way = WAYS[key]
		local tab = ns.PictureTab(window, w, 46, way[4], way[3], way[1], function()
			view, offset = key, 0
			window.Refresh()
		end)
		tab:SetPoint("TOPLEFT", 20 + (i - 1) * (w + 6), -78)
		window.tabs[key] = tab
	end

	local wide = WIDTH - 40
	window.rows = {}
	for i = 1, ROWS do
		local r = CreateFrame("Button", nil, window)
		r:SetSize(wide, ROW - 3)
		r:SetPoint("TOPLEFT", 20, -134 - (i - 1) * ROW)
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
		r.icon = ns.Icon(r, 32, "INV_Misc_QuestionMark")
		r.icon:SetPoint("LEFT", 8, 0)
		r.name = ns.Text(r, 14)
		r.name:SetPoint("TOPLEFT", 48, -5)
		r.name:SetWidth(wide - 330)
		r.name:SetWordWrap(false)
		r.why = ns.Text(r, 11, C.dim)
		r.why:SetPoint("BOTTOMLEFT", 48, 5)
		r.why:SetWidth(wide - 330)
		r.why:SetWordWrap(false)
		r.value = ns.Text(r, 13, nil, "RIGHT")
		r.value:SetPoint("RIGHT", -140, 0)
		r.choice = ns.Button(r, "", 124, function() Choose(r.item, r.next) end)
		r.choice:SetPoint("RIGHT", -6, 0)
		r:SetScript("OnEnter", Tip)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		r:SetScript("OnClick", function(self)
			if IsModifiedClick() and HandleModifiedItemClick(self.item.link) then return end
			if self.item.way == "auction" and M.open then ns.AuctionFind(self.item.id, self.item.name) end
		end)
		window.rows[i] = r
	end
	window.scene = ns.Banner(window, "sort", wide, ROWS * ROW - 3, 0.35, 0.8)
	window.scene:SetPoint("TOPLEFT", 20, -134)
	local words = CreateFrame("Frame", nil, window.scene)
	words:SetSize(440, 80)
	words:SetPoint("CENTER")
	ns.Skin(words, false, 0.88)
	window.empty = ns.Text(words, 14, nil, "CENTER")
	window.empty:SetPoint("CENTER")
	window.empty:SetWidth(400)

	window.sell = ns.MainButton(window, "", 300, SellNow)
	window.sell:SetPoint("BOTTOMLEFT", 20, 14)
	window.foot = ns.Text(window, 11, C.dim, "RIGHT")
	window.foot:SetPoint("BOTTOMRIGHT", -22, 24)

	function window.Refresh()
		missing = false
		local lists, sums = {}, {}
		for _, key in ipairs(ORDER) do lists[key], sums[key] = {}, 0 end
		Each(function(item)
			table.insert(lists[item.way], item)
			sums[item.way] = sums[item.way] + (item.value or 0) * item.count
		end)
		for key, tab in pairs(window.tabs) do
			tab.On(key == view)
			tab.Sub((#lists[key] == 1 and L["%d objet"] or L["%d objets"]):format(#lists[key]))
		end
		local list = lists[view]
		table.sort(list, function(a, b)
			local x, y = (a.value or 0) * a.count, (b.value or 0) * b.count
			if x ~= y then return x > y end
			if a.name ~= b.name then return a.name < b.name end
			return a.bag * 100 + a.slot < b.bag * 100 + b.slot
		end)
		offset = math.max(0, math.min(offset, #list - ROWS))
		for i, r in ipairs(window.rows) do
			local item = list[offset + i]
			r:SetShown(item ~= nil)
			if item then
				r.item = item
				local color = ITEM_QUALITY_COLORS[item.quality] or ITEM_QUALITY_COLORS[1]
				r.icon.art:SetTexture(item.icon)
				r.edge:SetColorTexture(color.r or 1, color.g or 1, color.b or 1, 0.9)
				r.name:SetText((color.hex or "") .. item.name .. "|r" .. (item.count > 1 and GREY .. "  x" .. item.count .. "|r" or ""))
				r.why:SetText(item.why)
				r.value:SetText(item.value and item.value > 0 and M.Coins(item.value * item.count) or "")
				-- Le bouton propose le contraire de l'avis, ou de revenir à l'avis automatique.
				local mine = Mine()[item.id]
				r.next = nil
				if not mine then r.next = (view == "keep" or view == "unsure" and item.sell > 0) and "sell" or "keep" end
				r.choice.Label(mine and L["Avis automatique"] or r.next == "sell" and L["Plutôt vendre"] or L["Toujours garder"])
				r.choice:SetShown(mine ~= nil or r.next == "keep" or item.sell > 0)
			end
		end
		window.scene:SetShown(#list == 0)
		window.empty:SetText(missing and L["Je regarde tes sacs..."] or L["Rien ici pour l'instant."])
		local free = C_Container.CalculateTotalNumberOfFreeBagSlots() or 0
		window.sub:SetText((L["%d places libres"]):format(free) .. "   -   " .. (L["à vendre : %s"]):format(M.Coins(sums.vendor + sums.auction)))
		local ready, count = AtMerchant(), math.min(BUYBACK, #lists.vendor)
		window.sell:SetShown(view == "vendor" and #list > 0)
		window.sell.Label(ready and (L["Vendre %d objet(s)"]):format(count) or L["Ouvre un marchand pour vendre"])
		window.sell:SetAlpha(ready and 1 or 0.5)
		window.sell:SetEnabled(ready and true or false)
		window.foot:SetText(view == "vendor" and L["12 à la fois, pour pouvoir tout racheter"] or view == "auction" and L["À l'hôtel des ventes, clique pour voir les annonces"]
			or view == "toss" and L["Rien n'est détruit par l'addon : glisse l'objet hors du sac toi-même"] or "")
	end
	window:EnableMouseWheel(true)
	window:SetScript("OnMouseWheel", function(_, delta) offset = offset - delta * 2; window.Refresh() end)
	window:SetScript("OnShow", function()
		window.Refresh()
		-- Première ouverture : le jeu n'a pas encore toutes les fiches, on redessine quand elles arrivent.
		if missing then Retry() end
	end)
end

function ns.SortCommand()
	if not ns.Active(KEY) then return ns.Print(L["le module Tri des sacs n'est pas actif."]) end
	if not window then Build() end
	window:SetShown(not window:IsShown())
end

---------------------------------------------------------------- chez le marchand
local function ShowNear()
	if not ns.Active(KEY) or not ns.Opt(KEY, "merchant") or not AtMerchant() then
		if near then near:Hide() end
		return
	end
	local list, sum = Junk()
	if #list == 0 then
		if near then near:Hide() end
		return
	end
	if not near then
		near = ns.Button(MerchantFrame, "", 230, ns.SortCommand)
		near:SetPoint("BOTTOMRIGHT", MerchantFrame, "TOPRIGHT", 0, 3)
	end
	near.Label((L["Tri : %d à vendre, %s"]):format(#list, M.Coins(sum)))
	near:Show()
end

---------------------------------------------------------------- mise à jour
-- fresh : quelque chose change les avis (quête, niveau, équipement, prix). Sinon les sacs ont juste bougé.
-- Dans ce cas on laisse d'abord le module Équipement se relire (0,4 s).
local pending, renewing, again = false, false, 0
local Later
function Later(fresh)
	if fresh then
		if renewing then return end
		renewing = true
		return C_Timer.After(0.6, function()
			renewing = false
			wipe(verdicts)
			skills, used = nil, nil
			Later()
		end)
	end
	if pending or not ns.Active(KEY) then return end
	pending = true
	C_Timer.After(0.3, function()
		pending = false
		if not ns.Active(KEY) then return end
		missing = false
		MarkAll()
		if window and window:IsShown() then window.Refresh() end
		ShowNear()
		-- Des fiches manquaient : le jeu vient de les demander, on repasse, quelques fois au plus.
		if missing and again < 20 then
			again = again + 1
			Later()
		elseif not missing then
			again = 0
		end
	end)
end
ns.On("BAG_UPDATE_DELAYED", function() again = 0; Later() end)
function Retry() again = 0; Later() end
ns.On("MERCHANT_SHOW", function() Later() end)
ns.On("MERCHANT_CLOSED", function() Later() end)
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_LEVEL_UP", "PLAYER_EQUIPMENT_CHANGED", "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN", "TRAIT_CONFIG_UPDATED" }) do
	ns.On(event, function() Later(true) end)
end
-- Le jeu envoie cet événement pour un rien : seul un niveau de métier qui change compte.
ns.On("SKILL_LINES_CHANGED", function()
	if not ns.Active(KEY) or not skills then return end
	local old, changed = skills, false
	skills = nil
	for line, now in pairs(Skills()) do if not old[line] or old[line][1] ~= now[1] then changed = true end end
	for line in pairs(old) do if not skills[line] then changed = true end end
	if changed then Later(true) end
end)
function ns.SortChanged() Later(true) end -- nouveaux prix

local function OnTooltip(tooltip)
	if tooltip ~= GameTooltip or not ns.Active(KEY) or not ns.Opt(KEY, "tip") then return end
	-- Seulement les objets de tes sacs : l'avis dépend de la case (lié ou non, à ouvrir).
	local owner = tooltip:GetOwner()
	local item
	if owner and type(owner.item) == "table" and type(owner.item.why) == "string" then item = owner.item
	elseif owner and owner.GetBagID and owner.GetID then
		local bag = owner:GetBagID()
		if bag and bag >= 0 and bag <= 5 then item = Read(bag, owner:GetID()) end
	end
	if not item then return end
	local way = WAYS[item.way]
	tooltip:AddLine(way[2] .. way[5] .. "|r" .. GREY .. " : " .. item.why .. "|r", 1, 1, 1, true)
end
ns.On("PLAYER_LOGIN", function()
	TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, OnTooltip)
	for _, frame in ipairs(ns.BagFrames()) do hooksecurefunc(frame, "UpdateItems", Mark) end
end)

ns.NewModule({
	key = KEY,
	icon = "INV_Misc_Bag_10",
	art = "rogue-outlaw",
	group = L["Échanges"],
	name = L["Tri des sacs"],
	desc = L["Dit pour chaque objet s'il faut le garder, le vendre au marchand ou à l'hôtel des ventes, ou le jeter, et pourquoi : quêtes, métiers, équipement et prix. |cffffd15c/ph tri|r ouvre la liste. Rien n'est vendu ni jeté sans ton clic."],
	default = true,
	conflicts = { "keeportoss" },
	options = {
		{ key = "tip", name = L["L'avis et sa raison dans les infobulles"], default = true },
		{ key = "marks", name = L["Petite marque sur les objets à vendre ou à jeter, dans les sacs"], default = true },
		{ key = "merchant", name = L["Bouton de tri au-dessus du marchand"], default = true },
	},
	Changed = function() Later() ; MarkAll() end,
	Enable = function() Later(true) end,
	Disable = function()
		MarkAll()
		if window then window:Hide() end
		if near then near:Hide() end
	end,
	BuildPage = function(page, anchor)
		ns.Button(page, L["Ouvrir le tri des sacs"], 230, ns.SortCommand):SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -12)
	end,
})
