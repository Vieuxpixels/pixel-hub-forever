-- Métiers (/ph metiers) : le chemin le moins cher pour monter un métier, l'équipement à fabriquer, avec les composants à réunir.
-- Dans la fenêtre des métiers du jeu : la chance de progresser de chaque recette.
-- Les mêmes services que SkillUp Forever (Cillian Berragan, GPL-3.0-or-later), réécrits ici : aucun code repris.
-- Recettes et couleurs : PixelHub_Uses (ForeverDB, GPL-3.0). Prix : module Hôtel des ventes, sinon marchands.
local _, ns = ...
local L = ns.L
local C, M = ns.C, ns.Market
local KEY = "crafts"
local WIDTH, HEIGHT, ROWS, ROW = 780, 650, 8, 54
local CRAFTS = { [129] = "Spell_Holy_SealOfSacrifice", [164] = "Trade_BlackSmithing", [165] = "INV_Misc_ArmorKit_17", [171] = "Trade_Alchemy", [185] = "INV_Misc_Food_15",
	[186] = "Trade_Mining", [197] = "Trade_Tailoring", [202] = "Trade_Engineering", [333] = "Trade_Engraving" }
local STEPS = { 75, 150, 225, 300 }
local STAY = 1.15        -- on ne change de recette que si l'autre est nettement moins chère
local GUESS = 4          -- sans prix connu : revente au marchand x 4, faute de mieux
local GREEN, GOLD, GREY, RED = "|cff5ad973", "|cffffd15c", "|cffa09a90", "|cffff6a50"

local window
local line, offset, goal = nil, 0, nil   -- métier choisi, défilement, compétence visée
local view = "route"                     -- route, équipement (wear) ou recettes à apprendre (learn)
local slot, reach = 0, 1                 -- équipement : emplacement choisi (0 : tous), jusqu'où chercher (voir REACH)
local recipes = {}                       -- métier -> recettes lues

---------------------------------------------------------------- données
local function Uses()
	if not PixelHubUses then C_AddOns.LoadAddOn("PixelHub_Uses") end
	return PixelHubUses
end

local me
local function Mine()
	if not me then
		local first, surname = UnitNameUnmodified("player")
		first = ns.Readable(first)
		if first and first ~= UNKNOWNOBJECT then me = first .. " " .. (ns.Readable(surname) or "") end
	end
	local db = ns.db.crafts or {}
	ns.db.crafts = db
	db[me or "?"] = db[me or "?"] or {} -- sort -> vrai : recette connue
	return db[me or "?"]
end

function ns.KnownRecipes() return Mine() end -- pour le tri des sacs

-- Le jeu ne donne les recettes connues que métier ouvert : elles sont notées à ce moment-là.
local reading = false
ns.On("TRADE_SKILL_LIST_UPDATE", function()
	if reading or not ns.Active(KEY) then return end
	reading = true
	C_Timer.After(0.5, function()
		reading = false
		if C_TradeSkillUI.IsTradeSkillLinked() or C_TradeSkillUI.IsTradeSkillGuild() or C_TradeSkillUI.IsNPCCrafting and C_TradeSkillUI.IsNPCCrafting() then return end -- le métier d'un autre
		local mine, new = Mine(), false
		local getIDs = C_TradeSkillUI.GetAllRecipeIDs or C_TradeSkillUI.GetFilteredRecipeIDs
		for _, spell in ipairs(getIDs and getIDs() or {}) do
			if not mine[spell] and M.Learned(spell) then mine[spell], new = true, true end
		end
		if new and ns.SortChanged then ns.SortChanged() end
		if new and window and window:IsShown() then window.Again() end
	end)
end)

local function Recipes(skill)
	if recipes[skill] then return recipes[skill] end
	local out = {}
	for spell, item, learn, yellow, grey, fee, needs in (Uses() and PixelHubUses.recipes[skill] or ""):gmatch("(%d+)/(%d+)/(%d+)/(%d+)/(%d+)/(%d*)/([%d%*%+]+)") do
		table.insert(out, { spell = tonumber(spell), item = tonumber(item), learn = tonumber(learn), yellow = tonumber(yellow), grey = tonumber(grey), fee = tonumber(fee), needs = needs })
	end
	recipes[skill] = out
	return out
end

-- Le numéro du métier. Le jeu donne parfois un autre numéro que celui des recettes (8167, par exemple) : le nom tranche alors.
local function LineOf(id, name)
	if CRAFTS[id or 0] then return id end
	for known in pairs(CRAFTS) do
		if name and C_TradeSkillUI.GetTradeSkillDisplayName and C_TradeSkillUI.GetTradeSkillDisplayName(known) == name then return known end
	end
end

ns.CraftLine = LineOf -- pour Tri, Objets et Hôtel des ventes

-- bonus : ce que la race ou l'équipement ajoute à la compétence. Il compte pour la difficulté, pas pour apprendre.
local function Skills()
	local out = {}
	for _, i in pairs({ GetProfessions() }) do
		local name, _, rank, most, _, _, id, bonus = GetProfessionInfo(i)
		local own = id -- le numéro que le jeu attend pour ouvrir le métier
		rank, most, id = ns.Readable(rank), ns.Readable(most), LineOf(id, name)
		if id and rank and most then table.insert(out, { id = id, own = own, name = name, rank = rank, most = most, bonus = ns.Readable(bonus) or 0 }) end
	end
	table.sort(out, function(a, b) return a.id < b.id end)
	return out
end

-- Chance de gagner un point : certaine en orange, puis elle baisse jusqu'à zéro au gris.
local function Chance(r, rank)
	if rank < r.yellow then return 1 end
	if rank >= r.grey then return 0 end
	return (r.grey - rank) / (r.grey - r.yellow)
end

-- Prix d'un composant, et vrai s'il est deviné. Le moins cher entre l'hôtel des ventes et un marchand.
local function Price(id)
	local price, vendor = M.Worth(id) or M.Price(id) or M.Usual(id), M.VendorBuy(id)
	if vendor and (not price or vendor < price) then return vendor end
	if price then return price end
	return math.max(1, M.VendorSell(id) * GUESS), true
end

-- Certains composants se fabriquent avec le même métier (rouleaux de tissu, barres, poudres) : own dit lesquels, et comment.
-- on : objets en cours de calcul, pour ne pas tourner en rond.
local own, on = {}, {}
local function Material(id)
	local price, guess = Price(id)
	local r = own[id]
	if not r or on[id] then return price, guess end
	on[id] = true
	local cost, unsure = 0, false
	for part, count in r.needs:gmatch("(%d+)%*(%d+)") do
		local each, doubt = Material(tonumber(part))
		cost, unsure = cost + each * tonumber(count), unsure or doubt
	end
	on[id] = nil
	-- Un vrai prix l'emporte sur un prix deviné ; à égalité, le moins cher.
	if guess and not unsure or (guess or false) == (unsure or false) and cost < price then return cost, unsure, r end
	return price, guess
end

-- Ce que coûtent les composants d'une recette, et vrai si un prix est deviné.
local function Parts(r)
	local cost, guess = 0, false
	for id, count in r.needs:gmatch("(%d+)%*(%d+)") do
		local price, unsure = Material(tonumber(id))
		cost, guess = cost + price * tonumber(count), guess or unsure
	end
	return cost, guess
end

local function Cost(r)
	local cost, guess = Parts(r)
	-- L'objet fabriqué se revend au marchand. Avec des prix devinés, on n'y compte pas : la recette paraîtrait gratuite.
	if r.item > 0 and not guess then cost = cost - M.VendorSell(r.item) end
	return math.max(1, cost), guess
end

-- Ajoute un composant à la liste, ou ce qu'il faut pour le fabriquer si c'est moins cher. made : déjà fabriqué en chemin.
local function Collect(needs, made, id, want)
	local have = math.min(want, made[id] or 0)
	made[id] = (made[id] or 0) - have
	want = want - have
	if want <= 0 then return end
	local _, _, r = Material(id)
	if not r then
		needs[id] = (needs[id] or 0) + want
		return
	end
	on[id] = true
	for part, count in r.needs:gmatch("(%d+)%*(%d+)") do Collect(needs, made, tonumber(part), tonumber(count) * want) end
	on[id] = nil
end

-- Les composants que ces métiers savent fabriquer, jusqu'à la compétence donnée (par défaut, celle du personnage).
local function Making(skills, to)
	local mine = Mine()
	wipe(own)
	for _, s in ipairs(skills) do
		for _, r in ipairs(Recipes(s.id)) do
			if r.item > 0 and (mine[r.spell] or r.fee and r.learn < (to or s.rank + 1)) then own[r.item] = own[r.item] or r end
		end
	end
end

---------------------------------------------------------------- le chemin
-- De la compétence actuelle à celle visée : à chaque point, la recette qui coûte le moins cher par point gagné.
local function Route(skill, from, to, bonus)
	local mine, list = Mine(), {}
	Making({ { id = skill } }, to)
	for _, r in ipairs(Recipes(skill)) do
		local known = mine[r.spell]
		-- Une recette de plan ne compte que si tu la connais déjà.
		if (known or r.fee) and r.grey > from + bonus and r.learn < to then
			local cost, guess = Cost(r)
			table.insert(list, { r = r, cost = cost, guess = guess, fee = known and 0 or r.fee, known = known })
		end
	end
	local legs, now = {}, nil
	local total, guess = 0, false
	for rank = from, to - 1 do
		local best, score
		for _, e in ipairs(list) do
			local chance = (e.known or e.r.learn <= rank) and Chance(e.r, rank + bonus) or 0
			if chance > 0 then
				local price = e.cost / chance
				if now and now.e == e then price = price / STAY else
					-- La leçon se rembourse sur les points que la recette peut encore donner.
					price = price + (e.used and 0 or e.fee) / math.max(1, math.min(to, e.r.grey - bonus) - rank)
				end
				if not score or price < score then best, score = e, price end
			end
		end
		if not best then
			if not now or now.e then
				now = { from = rank, to = rank }
				table.insert(legs, now)
			end
			now.to = rank + 1
		else
			if not now or now.e ~= best then
				now = { e = best, r = best.r, from = rank, to = rank, crafts = 0, lesson = not best.known and not best.used and best.fee or nil }
				table.insert(legs, now)
				total = total + (now.lesson or 0)
				best.used = true
			end
			now.to = rank + 1
			now.crafts = now.crafts + 1 / Chance(best.r, rank + bonus)
			guess = guess or best.guess
		end
	end
	-- Ce qu'une étape fabrique sert aux suivantes (les rouleaux de tissu, par exemple) : c'est autant de moins à trouver.
	local needs, made = {}, {}
	for _, leg in ipairs(legs) do
		if leg.r then
			leg.crafts = math.ceil(leg.crafts)
			leg.cost = leg.crafts * leg.e.cost
			total = total + leg.cost
			for id, count in leg.r.needs:gmatch("(%d+)%*(%d+)") do
				Collect(needs, made, tonumber(id), tonumber(count) * leg.crafts)
			end
			if leg.r.item > 0 then made[leg.r.item] = (made[leg.r.item] or 0) + leg.crafts end
		end
	end
	return legs, total, needs, guess
end

local function Missing(needs)
	local out = {}
	for id, count in pairs(needs) do
		local left = count - (C_Item.GetItemCount(id, true) or 0)
		if left > 0 then table.insert(out, { id = id, count = left }) end
	end
	table.sort(out, function(a, b) return a.id < b.id end)
	return out
end

---------------------------------------------------------------- l'équipement à fabriquer
-- Les notes viennent du module Équipement, les niveaux de PixelHub_Gear : les mêmes que dans « Mes prochains objets ».
local SLOTS = { { 1, L["Tête"] }, { 2, L["Cou"] }, { 3, L["Épaules"] }, { 15, L["Dos"] }, { 5, L["Torse"] }, { 9, L["Poignets"] }, { 10, L["Mains"] }, { 6, L["Taille"] }, { 7, L["Jambes"] }, { 8, L["Pieds"] },
	{ 11, L["Doigts"] }, { 13, L["Bijoux"] }, { 16, L["Arme"] }, { 17, L["Main gauche"] }, { 18, L["À distance"] } }
local PLACES = { INVTYPE_HEAD = 1, INVTYPE_NECK = 2, INVTYPE_SHOULDER = 3, INVTYPE_CLOAK = 15, INVTYPE_CHEST = 5, INVTYPE_ROBE = 5, INVTYPE_WRIST = 9, INVTYPE_HAND = 10, INVTYPE_WAIST = 6,
	INVTYPE_LEGS = 7, INVTYPE_FEET = 8, INVTYPE_FINGER = 11, INVTYPE_TRINKET = 13, INVTYPE_WEAPON = 16, INVTYPE_2HWEAPON = 16, INVTYPE_WEAPONMAINHAND = 16,
	INVTYPE_WEAPONOFFHAND = 17, INVTYPE_SHIELD = 17, INVTYPE_HOLDABLE = 17, INVTYPE_RANGED = 18, INVTYPE_RANGEDRIGHT = 18, INVTYPE_THROWN = 18, INVTYPE_RELIC = 18 }
-- Jusqu'où chercher : ce qui se fabrique ou s'apprend chez le maître tout de suite ; les plans en plus ; ce qui viendra aussi.
local REACH = { L["À ma portée"], L["Avec les plans"], L["Plus tard aussi"] }
local LATER = 5                          -- « plus tard » : niveaux d'avance sur le personnage
local OLD = 18                           -- un objet plus vieux que ça ne sert plus (niveau d'objet, comme « Mes prochains objets »)
local BATCH, TRIES = 40, 12
local CLASS_BIT = { WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8, PRIEST = 16, SHAMAN = 64, MAGE = 128, WARLOCK = 256, DRUID = 1024 }
local gear, work = {}, nil               -- objets trouvés ; analyse en cours

local function GearData()
	if not PixelHubGear then C_AddOns.LoadAddOn("PixelHub_Gear") end
	return PixelHubGear
end

local function Wearable(id)
	local raw = GearData() and PixelHubGear.items[id]
	if not raw then return end
	local need, power, quality, mask = raw:match("^(%d+);(%d+);(%d+);(%d+)")
	mask = tonumber(mask)
	if mask ~= 0 and bit.band(mask, CLASS_BIT[select(2, UnitClass("player"))] or 0) == 0 then return end
	return tonumber(need), tonumber(power), tonumber(quality)
end

-- 1 : connue ; 2 : à apprendre maintenant chez le maître ; 3 : plan à trouver, utilisable maintenant ; 4 : compétence trop basse.
local function State(r, skill)
	if Mine()[r.spell] then return 1 end
	if r.learn > skill.rank then return 4 end
	return r.fee and 2 or 3
end

-- La liste de ce qui peut se fabriquer et se porter. Le jeu note ensuite chaque objet, par petits paquets (Weigh).
local function Survey(skills)
	gear, work = {}, nil
	if not GearData() then return end
	local level, best = UnitLevel("player") + (reach == 3 and LATER or 0), {}
	for _, s in ipairs(skills) do
		for _, r in ipairs(Recipes(s.id)) do
			local state = State(r, s)
			if state <= 2 or reach == 3 or reach == 2 and state == 3 then
				local need, power, quality = Wearable(r.item)
				if need and need <= level and power <= level + 12 and power >= level - OLD and ns.GearCan(r.item) then
					-- Deux recettes pour le même objet : la plus facile à avoir.
					local old = best[r.item]
					if not old or state < old.state or state == old.state and r.learn < old.r.learn then
						best[r.item] = { id = r.item, r = r, skill = s, state = state, power = power, quality = quality, tries = 0 }
					end
				end
			end
		end
	end
	local todo = {}
	for _, e in pairs(best) do table.insert(todo, e) end
	table.sort(todo, function(a, b) return a.id < b.id end)
	if #todo > 0 then work = { list = todo, level = level, total = #todo } end
end

local function Weigh()
	local later = {}
	for _ = 1, math.min(BATCH, #work.list) do
		local e = table.remove(work.list)
		local name, _, quality, power, need = C_Item.GetItemInfo(e.id)
		if not name then
			e.tries = e.tries + 1
			C_Item.RequestLoadItemDataByID(e.id)
			if e.tries < TRIES then table.insert(later, e) end
		elseif (need or 0) <= work.level then -- le jeu a le dernier mot sur le niveau
			e.name, e.quality, e.power, e.need = name, quality or e.quality, power or e.power, need or 0
			e.slot = PLACES[select(4, C_Item.GetItemInfoInstant(e.id)) or ""]
			e.worn = C_Item.IsEquippedItem(e.id)
			-- nil : pas comparable (une arme à une main contre une à deux mains, par exemple).
			if not e.worn then e.label, e.judged = ns.GearLabel("item:" .. e.id, nil, true) end
			-- Un effet « Équipé : » pas encore chargé : la note serait fausse, l'objet repasse en fin de file.
			e.tries = e.tries + 1
			if e.judged and e.judged.late and e.tries < TRIES then table.insert(later, e)
			elseif e.slot then table.insert(gear, e) end
		end
	end
	for _, e in ipairs(later) do table.insert(work.list, 1, e) end
	if #work.list == 0 then work = nil end
end

-- Les améliorations d'abord, de la plus forte à la plus faible ; ensuite le reste, du plus récent au plus vieux.
local function Better(a, b)
	local x, y = a.judged and a.judged.better and a.judged.gain or 0, b.judged and b.judged.better and b.judged.gain or 0
	if x ~= y then return x > y end
	if a.power ~= b.power then return a.power > b.power end
	return a.id < b.id
end

-- only : le métier choisi, ou nil pour tous. tops : le meilleur objet de chaque emplacement.
local function Wardrobe(only)
	local out, tops, count = {}, {}, {}
	table.sort(gear, Better)
	for _, e in ipairs(gear) do
		if not only or e.skill.id == only then
			tops[e.slot] = tops[e.slot] or e
			count[e.slot] = (count[e.slot] or 0) + 1
			-- Vue d'ensemble : trois objets au plus par emplacement, sinon les armes prennent toute la place.
			if slot == e.slot or slot == 0 and count[e.slot] <= 3 then table.insert(out, e) end
		end
	end
	return out, tops
end

-- Combien d'exemplaires tes sacs et ta banque permettent.
local function Ready(r)
	local most
	for id, count in r.needs:gmatch("(%d+)%*(%d+)") do
		local n = math.floor((C_Item.GetItemCount(tonumber(id), true) or 0) / tonumber(count))
		most = most and math.min(most, n) or n
	end
	return most or 0
end

-- Ce qu'il manque pour en fabriquer un : les composants que tu as déjà, même intermédiaires, ne sont pas recomptés.
local function Lacking(r)
	local needs = {}
	for id, count in r.needs:gmatch("(%d+)%*(%d+)") do
		id = tonumber(id)
		local left = tonumber(count) - (C_Item.GetItemCount(id, true) or 0)
		if left > 0 then Collect(needs, {}, id, left) end
	end
	-- Un composant demandé tel quel par la recette a déjà ses exemplaires en sac déduits.
	local out = {}
	for id, count in pairs(needs) do
		local left = count
		if not (" +" .. r.needs):find("[ +]" .. id .. "%*") then left = count - (C_Item.GetItemCount(id, true) or 0) end
		if left > 0 then table.insert(out, { id = id, count = left }) end
	end
	table.sort(out, function(a, b) return a.id < b.id end)
	return out
end

local function Where(e)
	local text = e.skill.name .. " " .. e.r.learn
	if e.state == 1 then return GREEN .. L["connue"] .. "|r" end
	if e.state == 4 then return GREY .. text .. L[" (tu es à "] .. e.skill.rank .. ")" .. (e.r.fee and "" or ", " .. L["plan à trouver"]) .. "|r" end
	if e.state == 3 then return GOLD .. L["plan à trouver"] .. "|r  " .. GREY .. text .. "|r" end
	return (e.r.fee or 0) > 0 and (L["chez le maître, %s"]):format(M.Coins(e.r.fee)) or L["chez le maître"]
end

---------------------------------------------------------------- fenêtre
-- order : l'objet à fabriquer ; ses composants sont à acheter aussi chez le marchand. La liste veut le total à avoir, pas ce qui manque.
local function ToList(list, order)
	for _, e in ipairs(list) do ns.AuctionNeed(e.id, e.count + (C_Item.GetItemCount(e.id, true) or 0), M.Name(e.id), order) end
	if ns.Active("auction") then ns.Print((L["%d composant(s) dans ta liste d'achats de l'hôtel des ventes."]):format(#list) .. (order and ns.ShopHint() or "")) end
end

-- Les composants d'une recette, avec ce que tu en as : « 3 / 8 », en vert quand il y a assez.
local function Reagents(needs, times)
	for id, count in needs:gmatch("(%d+)%*(%d+)") do
		id = tonumber(id)
		local all = tonumber(count) * times
		local have = C_Item.GetItemCount(id, true) or 0
		GameTooltip:AddDoubleLine(M.Name(id) or "?", math.min(have, all) .. " / " .. all, 1, 1, 1, have >= all and 0.35 or 1, have >= all and 0.85 or 0.6, 0.45)
	end
end

local function WearTip(self)
	local e = self.entry
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetItemByID(e.id)
	GameTooltip:AddLine(" ")
	GameTooltip:AddDoubleLine(L["Pour le fabriquer :"], Where(e), 1, 0.82, 0.36, 1, 1, 1)
	Reagents(e.r.needs, 1)
	GameTooltip:AddLine(L["Clic : voir où trouver les composants"], 0.45, 0.85, 0.45)
	GameTooltip:Show()
end

-- La page « Équipement » de la fenêtre : les emplacements à gauche, les objets à droite.
local function BuildWear(wide)
	local page = CreateFrame("Frame", nil, window)
	page:SetPoint("TOPLEFT", 20, -134)
	page:SetSize(wide, ROWS * ROW)
	page:Hide()
	local side, tall = 176, 27
	page.slots = {}
	for i = 0, #SLOTS do
		local s = SLOTS[i] or { 0, L["Tout l'équipement"] }
		local b = CreateFrame("Button", nil, page)
		b:SetSize(side, tall - 2)
		b:SetPoint("TOPLEFT", 0, -i * tall)
		b.shade = b:CreateTexture(nil, "BACKGROUND")
		b.shade:SetAllPoints()
		local lit = b:CreateTexture(nil, "HIGHLIGHT")
		lit:SetAllPoints()
		lit:SetColorTexture(1, 1, 1, 0.07)
		b.icon = ns.Icon(b, 21, i == 0 and "INV_Chest_Plate06" or "INV_Misc_QuestionMark")
		b.icon:SetPoint("LEFT", 2, 0)
		b.name = ns.Text(b, 12)
		b.name:SetPoint("LEFT", 29, 0)
		b.name:SetText(s[2])
		b.gain = ns.Text(b, 11, nil, "RIGHT")
		b.gain:SetPoint("RIGHT", -6, 0)
		b.slot = s[1]
		b:SetScript("OnClick", function() slot, offset = s[1], 0; window.Refresh() end)
		page.slots[i] = b
	end
	local room = wide - side - 10
	page.rows = {}
	for i = 1, ROWS do
		local r = CreateFrame("Button", nil, page)
		r:SetSize(room, ROW - 3)
		r:SetPoint("TOPRIGHT", 0, -(i - 1) * ROW)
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
		r.icon = ns.Icon(r, 36, "INV_Misc_QuestionMark")
		r.icon:SetPoint("LEFT", 8, 0)
		r.name = ns.Text(r, 14)
		r.name:SetPoint("TOPLEFT", 52, -7)
		r.name:SetWidth(room - 230)
		r.name:SetWordWrap(false)
		r.from = ns.Text(r, 11, C.dim)
		r.from:SetPoint("BOTTOMLEFT", 52, 7)
		r.from:SetWidth(room - 250)
		r.from:SetWordWrap(false)
		r.gain = ns.Text(r, 13, nil, "RIGHT")
		r.gain:SetPoint("TOPRIGHT", -44, -8)
		r.cost = ns.Text(r, 11, nil, "RIGHT")
		r.cost:SetPoint("BOTTOMRIGHT", -44, 7)
		r.buy = ns.Button(r, "+", 28, function(self) ToList(self.lacking, r.entry.id) end)
		r.buy:SetPoint("RIGHT", -8, 0)
		r.make = ns.Button(r, L["Créer"], 62, function() ns.CraftMake(r.entry.r, r.entry.skill) end)
		r.make:SetPoint("RIGHT", -8, 0)
		r.buy:HookScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(L["Ajouter à ma liste d'achats"], 1, 0.82, 0.36)
			for _, e in ipairs(self.lacking) do GameTooltip:AddLine(e.count .. " " .. (M.Name(e.id) or "?"), 1, 1, 1) end
			GameTooltip:Show()
		end)
		r.buy:HookScript("OnLeave", function() GameTooltip:Hide() end)
		r:SetScript("OnEnter", WearTip)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		r:SetScript("OnClick", function(self)
			local link = select(2, C_Item.GetItemInfo(self.entry.id))
			if link and IsModifiedClick() and HandleModifiedItemClick(link) then return end
			ns.ResourceShow(self.entry.id, true)
		end)
		page.rows[i] = r
	end
	page.scene = ns.Banner(page, "crafts", room, ROWS * ROW - 3, 0.35, 0.8)
	page.scene:SetPoint("TOPRIGHT")
	local words = CreateFrame("Frame", nil, page.scene)
	words:SetSize(room - 80, 100)
	words:SetPoint("CENTER")
	ns.Skin(words, false, 0.88)
	page.empty = ns.Text(words, 14, nil, "CENTER")
	page.empty:SetPoint("CENTER")
	page.empty:SetWidth(room - 120)
	page.reach = {}
	for i, label in ipairs(REACH) do
		local b = ns.Button(page, label, 130, function()
			reach, offset = i, 0
			window.Again()
		end)
		b:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 20 + (i - 1) * 136, 17)
		page.reach[i] = b
	end
	local clock = 0
	page:SetScript("OnUpdate", function(_, elapsed)
		clock = clock + elapsed
		if not work or clock < 0.1 then return end
		clock = 0
		Weigh()
		window.Refresh()
	end)

	function page.Refresh(skills, only)
		Making(skills)
		local list, tops = Wardrobe(only)
		for i, b in ipairs(page.reach) do b:SetAlpha(i == reach and 1 or 0.5) end
		for i, b in pairs(page.slots) do
			local on = b.slot == slot
			b.shade:SetColorTexture(on and C.gold[1] * 0.35 or 0, on and C.gold[2] * 0.35 or 0, on and C.gold[3] * 0.35 or 0, on and 0.75 or 0.42)
			if i > 0 then
				local top = tops[b.slot]
				b.icon.art:SetTexture(GetInventoryItemTexture("player", b.slot) or "Interface\\PaperDoll\\UI-Backpack-EmptySlot")
				b.gain:SetText((top and top.judged and top.judged.better and (top.judged.empty and GREEN .. L["vide|r"] or top.label) or GREY .. "-|r"))
			end
		end
		-- Pendant une nouvelle analyse, la liste se remplit peu à peu : on ne perd pas la place.
		offset = math.max(0, work and offset or math.min(offset, #list - ROWS))
		for i, r in ipairs(page.rows) do
			local e = list[offset + i]
			r:SetShown(e ~= nil)
			if e then
				r.entry = e
				local color = ITEM_QUALITY_COLORS[e.quality] or ITEM_QUALITY_COLORS[1]
				r.icon.art:SetTexture(C_Item.GetItemIconByID(e.id) or "Interface\\Icons\\INV_Misc_QuestionMark")
				r.edge:SetColorTexture(color.r or 1, color.g or 1, color.b or 1, 0.9)
				r.name:SetText((color.hex or "") .. e.name .. "|r" .. (e.need > UnitLevel("player") and "  " .. RED .. L["niv. "] .. e.need .. "|r" or ""))
				r.from:SetText(Where(e))
				r.gain:SetText(e.worn and GREY .. L["tu le portes"] .. "|r" or e.label or GREY .. L["pas comparable"] .. "|r")
				local lacking = Lacking(e.r)
				r.buy.lacking = lacking
				r.buy:SetShown(#lacking > 0)
				-- Tout est là et la recette est connue : « Créer » prend la place du « + ».
				local make = e.state == 1 and Ready(e.r) > 0
				r.make:SetShown(make)
				r.gain:SetPoint("TOPRIGHT", make and -78 or -44, -8)
				r.cost:SetPoint("BOTTOMRIGHT", make and -78 or -44, 7)
				local cost, guess = Parts(e.r)
				r.cost:SetText(Ready(e.r) > 0 and GREEN .. L["composants réunis"] .. "|r" or (guess and "~ " or "") .. M.Coins(cost))
			end
		end
		page.scene:SetShown(#list == 0)
		page.empty:SetText(not ns.Active("gear") and L["Active aussi le module Équipement : c'est lui qui note les objets."]
			or not GearData() and L["Le dossier PixelHub_Gear est absent ou désactivé dans la liste des addons."]
			or #skills == 0 and L["Aucun de tes métiers ne fabrique d'équipement."]
			or work and L["Je passe en revue les objets de ton niveau..."]
			or L["Rien à porter de ton niveau ici.\nEssaie « Avec les plans » ou « Plus tard aussi », en bas."])
		return list
	end
	return page
end

local function Named(leg)
	return C_Spell.GetSpellName(leg.r.spell) or leg.r.item > 0 and M.Name(leg.r.item) or "?"
end

local function NeedText(needs)
	local parts = {}
	for id, count in needs:gmatch("(%d+)%*(%d+)") do table.insert(parts, count .. " " .. (M.Name(tonumber(id)) or "?")) end
	return table.concat(parts, ", ")
end

local function Tip(self)
	local leg = self.leg
	if not leg.r then return end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	if leg.r.item > 0 then GameTooltip:SetItemByID(leg.r.item) else GameTooltip:SetText(Named(leg), 1, 0.82, 0.36) end
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine(L["Pour cette étape :"], 1, 0.82, 0.36)
	Reagents(leg.r.needs, leg.crafts)
	GameTooltip:AddLine((L["Orange jusqu'à %d, gris à %d"]):format(leg.r.yellow, leg.r.grey), 0.63, 0.60, 0.57)
	GameTooltip:Show()
end

-- Origines d'une recette. Ne convertir les points du monde que pour la sélection.
local labels = { T = L["Maître"], V = L["Marchand"], D = L["Butin"], Q = L["Quête"] }
local priority = { T = 1, V = 2, Q = 3, D = 4 }
local function Sources(raw, side)
	local dbInstances = PixelHubResources.instances or {}
	local out, kinds, seen, level = {}, {}, {}, nil
	for kind, id, value, need, plan in raw:gmatch("([TVDQ]):(%d+):(%d+):(%d+):(%d+)") do
		id, value, need, plan = tonumber(id), tonumber(value), tonumber(need), tonumber(plan)
		local p = id > 0 and ns.RecipePlace(kind, id)
		local camp = p and p.camp or ""
		local friend = camp:find(side, 1, true)
		local task, faction
		if kind == "Q" then task, faction = (PixelHubResources.tasks[value] or ""):match("^(.*);(.*)$") end
		if (not faction or faction == "" or faction == side) and
			(kind == "D" and not friend or kind ~= "D" and (camp == "" or friend)) then
			if not seen[kind] then table.insert(kinds, labels[kind]); seen[kind] = true end
			level = math.min(level or need, need)
			table.insert(out, { kind = kind, place = p, name = p and p.name or "", task = task,
				instance = kind == "D" and dbInstances[id],
				price = kind ~= "Q" and value or 0, level = need, plan = plan })
		end
	end
	return out, table.concat(kinds, " / "), level or 0
end

-- Le filtre travaille sur les origines déjà filtrées par faction. Une recette ne
-- figure qu'une fois, même si plusieurs marchands de la zone proposent son plan.
local function Nearby(entry, zone)
	if not zone then return end
	local sources, kinds, seen, level = {}, {}, {}, nil
	for _, s in ipairs(entry.sources) do
		if (s.kind == "T" or s.kind == "V") and s.place and s.place.maps[zone] then
			if not seen[s.kind] then table.insert(kinds, labels[s.kind]); seen[s.kind] = true end
			level = math.min(level or s.level, s.level)
			table.insert(sources, s)
		end
	end
	if #sources == 0 then return end
	table.sort(sources, function(a,b)
		if a.kind ~= b.kind then return priority[a.kind] < priority[b.kind] end
		return a.name < b.name
	end)
	return { spell=entry.spell, name=entry.name, item=entry.item, rank=entry.rank,
		sources=sources, kinds=table.concat(kinds, " / "), level=level, zone=zone, teacher=sources[1].name }
end

local function Destinations(entry)
	local out = {}
	local continent, px, py = ns.PlayerWorld()
	for _, s in ipairs(entry.sources) do
		local located = false
		local maps = not s.instance and s.place and s.place.maps or {}
		if entry.zone then maps = { [entry.zone] = maps[entry.zone] } end
		for map, spots in pairs(maps) do
			local best
			for _, xy in ipairs(spots) do
				local c, x, y = ns.RecipeWorld(map, xy[1], xy[2])
				local d = c and c == continent and px and py and (x-px)^2 + (y-py)^2 or math.huge
				if not best or d < best.distance then
					best = { source = s, distance = d, map = map, c = c, x = x, y = y,
						zone = ("%s   %.1f, %.1f"):format(ns.RecipeZone(map), 100*xy[1], 100*xy[2]) }
				end
			end
			if best then table.insert(out, best); located = true end
		end
		if not located then table.insert(out, { source = s, distance = math.huge }) end
	end
	table.sort(out, function(a,b)
		if (not a.c) ~= (not b.c) then return not not a.c end
		local l, r = a.source, b.source
		if l.kind ~= r.kind then return priority[l.kind] < priority[r.kind] end
		if entry.zone and l.name ~= r.name then return l.name < r.name end
		if a.distance ~= b.distance then return a.distance < b.distance end
		if l.name ~= r.name then return l.name < r.name end
		return (a.map or 0) < (b.map or 0)
	end)
	return out
end

local function BuildLearn(wide)
	local page = CreateFrame("Frame", nil, window)
	page:SetSize(wide, 506)
	page:SetPoint("TOPLEFT", 20, -134)
	local selected, at, destinations, cached, catalogue, lastSkill, lastSide
	local count = 7
	local function Text(parent, x, y, w, size)
		local f = ns.Text(parent, size)
		f:SetPoint("TOPLEFT", x, -y)
		f:SetWidth(w)
		f:SetWordWrap(false)
		return f
	end
	local here, lastZone, lastLine = false, nil, nil
	page.zone = ns.Check(page, L["Dans cette zone"], function() return here end, function(on)
		here, offset, selected, at = on, 0, nil, 1
		window.Refresh()
	end)
	page.zone:SetWidth(172)
	page.zone:SetPoint("TOPLEFT", 5, 5)
	local heading = Text(page, 186, 2, 385, 13)
	local counter = Text(page, 579, 2, 95, 13)
	local function Scroll(n)
		offset = offset + n
		window.Refresh()
	end
	for i, sign in ipairs({"<", ">"}) do
		ns.Button(page, sign, 30, function() Scroll(i == 1 and -count or count) end):SetPoint("TOPRIGHT", (i-2)*34, 3)
	end
	local emptyZone = ns.Text(page, 14, C.dim, "CENTER")
	emptyZone:SetPoint("TOP", 0, -170)
	emptyZone:SetWidth(wide-36)
	local box = CreateFrame("Frame", nil, page)
	box:SetPoint("BOTTOMLEFT", 0, 6)
	box:SetSize(wide, 136)
	ns.Skin(box, false)
	local title = Text(box, 14, 12, 510, 16)
	local who = Text(box, 14, 41, 510, 14)
	local where = Text(box, 14, 68, 510, 14)
	local extra = Text(box, 14, 96, 510, 13)
	local number = Text(box, 596, 90, 90, 13)
	local guide = ns.MainButton(box, L["Tracer le chemin"], 190, function()
		local d = destinations and destinations[at]
		if d and d.c and not InCombatLockdown() then ns.GuideTo(d.source.name, d.c, d.x, d.y) end
	end)
	guide:SetPoint("TOPRIGHT", -14, -24)
	page.guide = guide
	local function Details()
		local d = destinations[at]
		guide:SetShown(d and d.c ~= nil or false)
		number:SetText(#destinations > 1 and ("%d / %d"):format(at, #destinations) or "")
		for _, b in ipairs(page.arrows) do b:SetShown(#destinations > 1) end
		local s = d and d.source
		local raw = s and PixelHubResources.items[s.plan]
		title:SetText(GOLD .. (raw and raw:match("^[^;]+") or selected.name) .. "|r")
		who:SetText(s and (labels[s.kind] .. "   " .. s.name) or L["Source inconnue"])
		where:SetText(d and (d.zone or s.instance and (s.instance .. "  -  " .. L["Position inconnue"]) or L["Position inconnue"]) or "")
		extra:SetText(s and ((s.task or (s.price > 0 and M.Coins(s.price) or "")) ..
			(s.level > 1 and "   " .. L["Niveau"] .. " " .. s.level or "")) or "")
	end
	page.arrows = {}
	for i, sign in ipairs({"<", ">"}) do
		local b = ns.Button(box, sign, 34, function()
			at = (at - 1 + (i == 1 and -1 or 1)) % #destinations + 1
			Details()
		end)
		b:SetPoint("TOPRIGHT", -14 + (i-2)*156, -83)
		page.arrows[i] = b
	end
	page.rows = {}
	for i = 1, count do
		local b = CreateFrame("Button", nil, page)
		b:SetPoint("TOPLEFT", 0, -30 - (i-1)*47)
		b:SetSize(wide, 44)
		local shade = b:CreateTexture(nil, "BACKGROUND")
		shade:SetAllPoints()
		local glow = b:CreateTexture(nil, "HIGHLIGHT")
		glow:SetAllPoints()
		glow:SetColorTexture(1,1,1,0.09)
		b.shade = shade
		b.icon = ns.Icon(b, 32, "INV_Misc_QuestionMark")
		b.icon:SetPoint("LEFT", 8, 0)
		b.name = Text(b, 52, 5, 400, 15)
		b.status = Text(b, 52, 24, 400, 12)
		b.kind = Text(b, 460, 14, 217, 13)
		b.rank = Text(b, 682, 13, 54, 15)
		b:SetScript("OnClick", function()
			selected, at = b.entry, 1
			window.Refresh()
		end)
		page.rows[i] = b
	end

	function page.Refresh(skill)
		local db = PixelHubResources
		local list, known = {}, Mine()
		local zone = here and ns.Readable(C_Map.GetBestMapForUnit("player")) or nil
		if zone == 0 then zone = nil end
		if zone ~= lastZone or line ~= lastLine then offset, selected, at, lastZone, lastLine = 0, nil, 1, zone, line end
		local level = ns.Readable(UnitLevel("player")) or 0
		local side = ns.Camp() == "Alliance" and "A" or "H"
		if lastSkill ~= line or cached ~= db or lastSide ~= side then
			lastSide = side
			lastSkill, cached, catalogue, selected = line, db, {}, nil
			for spell, raw in pairs(db and db.lessons or {}) do
				local name, id, rank, item, data = raw:match("^(.-);(%d+);(%d+);(%d+);(.*)$")
				if tonumber(id) == line then
					local sources, kinds, need = Sources(data, side)
					if data == "" or #sources > 0 then
						table.insert(catalogue, { spell = spell, rank = tonumber(rank), item = tonumber(item),
							name = C_Spell.GetSpellName(spell) or (name ~= "" and name or "#" .. spell),
							sources = sources, kinds = kinds, level = need })
					end
				end
			end
		end
		local available = 0
		for _, recipe in ipairs(catalogue or {}) do
			local e = recipe
			if here then
				recipe.byZone = recipe.byZone or {}
				if zone and recipe.byZone[zone] == nil then recipe.byZone[zone] = Nearby(recipe, zone) or false end
				e = zone and recipe.byZone[zone]
			end
			if e and not known[e.spell] then
				e.ready = skill.rank >= e.rank and level >= e.level
				if e.ready then available = available + 1 end
				table.insert(list, e)
			end
		end
		table.sort(list, function(a,b)
			if here and a.teacher ~= b.teacher then return a.teacher < b.teacher end
			if a.ready ~= b.ready then return a.ready end
			if a.rank ~= b.rank then return a.rank < b.rank end
			return a.name < b.name
		end)
		offset = math.max(0, math.min(offset, #list-count))
		window.sub:SetText(here and (zone and ns.RecipeZone(zone) .. "   /   " .. L["Maîtres et marchands"] or L["Zone inconnue"])
			or L["Ouvre le métier en jeu pour actualiser les recettes connues."])
		heading:SetText(not skill and L["Ce personnage n'a pas encore de métier de fabrication."] or
			not (db and db.lessons) and L["Données de recettes indisponibles"] or
			here and not zone and L["Zone inconnue"] or
			here and #list == 0 and "" or
			GREEN .. L["À mon niveau"] .. "  " .. available .. "|r      " .. GREY .. L["À venir"] .. "  " .. (#list-available) .. "|r")
		counter:SetText(#list > 0 and ("%d-%d / %d"):format(offset+1,math.min(offset+count,#list),#list) or "")
		local visible
		for i, b in ipairs(page.rows) do
			b.entry = list[offset+i]
			if b.entry and b.entry == selected then visible = true end
		end
		if not visible then selected, at = list[offset+1], 1 end
		for _, b in ipairs(page.rows) do
			local e = b.entry
			b:SetShown(e ~= nil)
			if e then
				local color = e.ready and GREEN or GREY
				b.shade:SetColorTexture(0,0,0,e == selected and 0.12 or 0.55)
				b.icon.art:SetTexture(C_Spell.GetSpellTexture(e.spell) or "Interface\\Icons\\INV_Misc_QuestionMark")
				b.name:SetText(color .. (e == selected and "> " or "") .. e.name .. "|r")
				b.status:SetText(color .. (e.ready and L["À mon niveau"] or L["À venir"]) .. "   " .. skill.name .. " " .. e.rank ..
					(e.level > 1 and "   " .. L["Niveau"] .. " " .. e.level or "") .. "|r")
				b.kind:SetText(color .. (e.teacher or (e.kinds ~= "" and e.kinds or L["Source inconnue"])) .. "|r")
				b.rank:SetText(color .. e.rank .. "|r")
			end
		end
		emptyZone:SetText(here and zone and skill and #list == 0 and db and db.lessons
			and L["Aucune recette manquante chez les maîtres et marchands du coin."] or "")
		box:SetShown(selected ~= nil)
		if not selected then destinations = {}; guide:Hide() end
		if selected then
			destinations = Destinations(selected)
			at = math.min(at or 1, math.max(1,#destinations))
			Details()
		end
	end
	return page
end


local function Build()
	window = CreateFrame("Frame", "PixelHubCraftsFrame", UIParent)
	window:Hide()
	window:SetSize(WIDTH, HEIGHT)
	window:SetFrameStrata("HIGH")
	window:SetToplevel(true)
	ns.Movable(window, "crafts", "CENTER", 0, 10)
	ns.Skin(window, true)
	table.insert(UISpecialFrames, "PixelHubCraftsFrame")
	ns.Cover(window, "crafts", 62)
	ns.Icon(window, 42, "INV_Misc_Gear_01"):SetPoint("TOPLEFT", 20, -16)
	local title = ns.Title(window, 22)
	title:SetPoint("TOPLEFT", 74, -17)
	title:SetText(L["Métiers"])
	window.sub = ns.Text(window, 12, C.dim)
	window.sub:SetPoint("TOPLEFT", 74, -43)
	ns.Emblem(window, 40):SetPoint("TOPRIGHT", -54, -16)
	ns.Button(window, "X", 28, function() window:Hide() end):SetPoint("TOPRIGHT", -16, -18)

	-- Les trois pages.
	window.views = {}
	for i, v in ipairs({ { "learn", L["Recettes à apprendre"] }, { "route", L["Monter le métier"] }, { "wear", L["Équipement à fabriquer"] } }) do
		local b = ns.Button(window, v[2], 158, function() window.View(v[1]) end)
		b:SetHeight(24)
		b:SetPoint("TOPRIGHT", -104 - (3 - i) * 163, -14)
		window.views[v[1]] = b
	end

	window.tabs = {}
	for i = 1, 4 do
		local tab = ns.PictureTab(window, (WIDTH - 58) / 4, 46, ({ "forge", "resources", "spells", "auction" })[i], "INV_Misc_QuestionMark", "", function()
			local id = window.tabs[i].skill.id
			-- Équipement : un second clic sur le même métier les remontre tous.
			if view == "wear" then window.only = window.only ~= id and id or nil else line, goal = id, nil end
			offset = 0
			window.Refresh()
		end)
		tab:SetPoint("TOPLEFT", 20 + (i - 1) * ((WIDTH - 58) / 4 + 6), -78)
		window.tabs[i] = tab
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
		r.span = ns.Text(r, 14, C.gold, "CENTER")
		r.span:SetPoint("LEFT", 6, 0)
		r.span:SetWidth(84)
		r.icon = ns.Icon(r, 36, "INV_Misc_QuestionMark")
		r.icon:SetPoint("LEFT", 96, 0)
		r.name = ns.Text(r, 14)
		r.name:SetPoint("TOPLEFT", 142, -7)
		r.name:SetWidth(wide - 290)
		r.name:SetWordWrap(false)
		r.needs = ns.Text(r, 11, C.dim)
		r.needs:SetPoint("BOTTOMLEFT", 142, 7)
		r.needs:SetWidth(wide - 290)
		r.needs:SetWordWrap(false)
		r.cost = ns.Text(r, 13, nil, "RIGHT")
		r.cost:SetPoint("TOPRIGHT", -10, -8)
		r.fee = ns.Text(r, 11, C.dim, "RIGHT")
		r.fee:SetPoint("BOTTOMRIGHT", -10, 7)
		r:SetScript("OnEnter", Tip)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		r:SetScript("OnClick", function(self)
			if self.leg.r and self.leg.r.item > 0 then ns.ResourceShow(self.leg.r.item, true) end
		end)
		window.rows[i] = r
	end
	window.scene = ns.Banner(window, "crafts", wide, ROWS * ROW - 3, 0.35, 0.8)
	window.scene:SetPoint("TOPLEFT", 20, -134)
	local words = CreateFrame("Frame", nil, window.scene)
	words:SetSize(460, 90)
	words:SetPoint("CENTER")
	ns.Skin(words, false, 0.88)
	window.empty = ns.Text(words, 14, nil, "CENTER")
	window.empty:SetPoint("CENTER")
	window.empty:SetWidth(420)

	window.learn = BuildLearn(wide)
	window.wear = BuildWear(wide)
	window.other = ns.Text(window, 11, C.dim)
	window.other:SetPoint("BOTTOMLEFT", 22, 58)
	window.other:SetText(L["Pêche, herboristerie et dépeçage montent en récoltant : voir les modules Pêche et Balises."])

	window.goals = {}
	for i, n in ipairs(STEPS) do
		local b = ns.Button(window, (L["Jusqu'à %d"]):format(n), 96, function()
			goal, offset = n, 0
			window.Refresh()
		end)
		b:SetPoint("BOTTOMLEFT", 20 + (i - 1) * 102, 17)
		window.goals[n] = b
	end
	window.buy = ns.MainButton(window, L["Ajouter à ma liste d'achats"], 280, function()
		ToList(Missing(window.needs or {}))
	end)
	window.buy:SetPoint("BOTTOMRIGHT", -20, 14)

	local function Tabs(skills, On)
		for i, tab in ipairs(window.tabs) do
			local s = skills[i]
			tab:SetShown(s ~= nil)
			if s then
				tab.skill = s
				tab.name:SetText(s.name)
				tab.icon.art:SetTexture("Interface\\Icons\\" .. CRAFTS[s.id])
				tab.Sub(s.rank .. " / " .. s.most)
				tab.On(On(s))
			end
		end
	end

	-- Les métiers du personnage qui fabriquent de l'équipement.
	local function Tailors()
		local out = {}
		for _, s in ipairs(GearData() and ns.Active("gear") and Skills() or {}) do
			for _, r in ipairs(Recipes(s.id)) do
				if PixelHubGear.items[r.item] then table.insert(out, s); break end
			end
		end
		return out
	end

	function window.View(which)
		if which then view, offset = which, 0 end
		if view == "wear" then Survey(Tailors()) end
		window.Refresh()
	end
	-- Une compétence, une recette, un niveau ou une pièce portée a changé : l'équipement est à revoir.
	function window.Again()
		if view == "wear" then Survey(Tailors()) end
		window.Refresh()
	end

	local function ShowWear()
		local skills = Tailors()
		local only
		for _, s in ipairs(skills) do if s.id == window.only then only = s end end
		window.only = only and only.id
		Tabs(skills, function(s) return not only or s == only end)
		local list = window.wear.Refresh(skills, window.only)
		local better = 0
		for _, e in ipairs(gear) do if (not only or e.skill.id == only.id) and e.judged and e.judged.better then better = better + 1 end end
		window.sub:SetText(work and (L["Analyse : %d %%"]):format((1 - #work.list / work.total) * 100)
			or #list == 0 and L["Ce que tes métiers peuvent te fabriquer à porter"]
			or (L["%s, niveau %d  -  %d améliorations à fabriquer"]):format(ns.GearSpec() or "", UnitLevel("player"), better))
	end

	function window.Refresh()
		local wear = view == "wear"
		for name, b in pairs(window.views) do b:SetAlpha(name == view and 1 or 0.55) end
		window.wear:SetShown(wear)
		window.learn:SetShown(view == "learn")
		window.other:SetShown(view == "route")
		if view ~= "route" then
			for _, r in ipairs(window.rows) do r:Hide() end
			for _, b in pairs(window.goals) do b:Hide() end
			window.scene:Hide()
			window.buy:Hide()
			if wear then return ShowWear() end
		end
		local skills = Skills()
		local skill
		for _, s in ipairs(skills) do if s.id == line then skill = s end end
		for _, s in ipairs(skills) do if not skill and s.rank < STEPS[#STEPS] then skill = s end end
		skill = skill or skills[1]
		line = skill and skill.id
		Tabs(skills, function(s) return s.id == line end)
		if view == "learn" then return window.learn.Refresh(skill) end
		local legs, total, guess = {}, 0, false
		window.needs = {}
		if skill then
			-- Par défaut, jusqu'au bout du rang actuel, ou du suivant s'il est fini.
			if not goal or goal <= skill.rank then
				goal = nil
				for _, n in ipairs(STEPS) do if not goal and n > skill.rank then goal = n end end
			end
			if goal then legs, total, window.needs, guess = Route(line, skill.rank, goal, skill.bonus) end
		end
		for n, b in pairs(window.goals) do
			b:SetShown(skill ~= nil and n > skill.rank)
			b:SetAlpha(n == goal and 1 or 0.5)
		end
		offset = math.max(0, math.min(offset, #legs - ROWS))
		for i, r in ipairs(window.rows) do
			local leg = legs[offset + i]
			r:SetShown(leg ~= nil)
			if leg then
				r.leg = leg
				r.span:SetText(leg.from .. " > " .. leg.to)
				if leg.r then
					r.icon.art:SetTexture(leg.r.item > 0 and C_Item.GetItemIconByID(leg.r.item) or C_Spell.GetSpellTexture(leg.r.spell) or "Interface\\Icons\\INV_Misc_QuestionMark")
					r.name:SetText(Named(leg) .. GOLD .. "  x" .. leg.crafts .. "|r")
					r.needs:SetText(NeedText(leg.r.needs))
					r.cost:SetText((leg.e.guess and "~ " or "") .. M.Coins(leg.cost))
					r.fee:SetText(leg.e.known and GREEN .. L["connue"] .. "|r" or leg.lesson and leg.lesson > 0 and (L["chez le maître, %s"]):format(M.Coins(leg.lesson)) or leg.r.learn <= 1 and L["vient avec le métier"] or L["chez le maître"])
				else
					r.icon.art:SetTexture("Interface\\Icons\\INV_Scroll_03")
					r.name:SetText(RED .. L["Aucune recette de maître pour ces points"] .. "|r")
					r.needs:SetText(L["Il faut un plan : hôtel des ventes, marchands ou butin."])
					r.cost:SetText("")
					r.fee:SetText("")
				end
			end
		end
		window.scene:SetShown(#legs == 0)
		window.empty:SetText(not skill and L["Ce personnage n'a pas encore de métier de fabrication."] or L["Ce métier est déjà au maximum."])
		window.buy:SetShown(#legs > 0)
		local text = L["Le chemin le moins cher pour monter tes métiers"]
		if #legs > 0 then
			text = (L["%s, de %d à %d : environ %s"]):format(skill.name, skill.rank, goal, M.Coins(total))
			if skill.rank >= skill.most then text = text .. "   -   " .. L["apprends d'abord le rang suivant chez le maître"]
			elseif goal > skill.most then text = text .. "   -   " .. (L["apprends le rang suivant avant %d"]):format(skill.most) end
			if guess then text = text .. "   " .. GREY .. L["(prix devinés : fais un scan)"] .. "|r" end
		end
		window.sub:SetText(text)
	end
	window:EnableMouseWheel(true)
	window:SetScript("OnMouseWheel", function(_, delta) offset = offset - delta; window.Refresh() end)
	window:SetScript("OnShow", window.Again)
end

-- Le joueur peut entrer en ville pendant que la page reste ouverte.
local function RefreshZone()
	if window and window:IsShown() and view == "learn" then window.Refresh() end
end
ns.On("ZONE_CHANGED_NEW_AREA", RefreshZone)
ns.On("ZONE_CHANGED", RefreshZone)
ns.On("ZONE_CHANGED_INDOORS", RefreshZone)

function ns.CraftsCommand()
	if not ns.Active(KEY) then return ns.Print(L["le module Métiers n'est pas actif."]) end
	if not Uses() then return ns.Print(L["le dossier PixelHub_Uses est absent ou désactivé dans la liste des addons."]) end
	if not PixelHubResources then C_AddOns.LoadAddOn("PixelHub_Resources") end
	if not window then Build() end
	window:SetShown(not window:IsShown())
end

---------------------------------------------------------------- la fenêtre des métiers du jeu
-- Le métier ouvert, s'il est à toi : ni celui d'un lien, ni celui de la guilde, ni celui d'un PNJ.
local function Opened()
	local T = C_TradeSkillUI
	if T.IsTradeSkillLinked() or T.IsTradeSkillGuild() or T.IsNPCCrafting and T.IsNPCCrafting() then return end
	local info = T.GetBaseProfessionInfo()
	local id = info and LineOf(info.professionID, info.professionName)
	for _, s in ipairs(id and Skills() or {}) do if s.id == id then return s end end
end

-- Pour la fiche d'un objet : la recette connue qui le fabrique, son métier, et vrai si les composants sont là.
function ns.CraftKnown(item)
	if not ns.Active(KEY) or not Uses() then return end
	local mine, found, from = Mine(), nil, nil
	for _, s in ipairs(Skills()) do
		for _, r in ipairs(Recipes(s.id)) do
			if r.item == item and mine[r.spell] then
				if Ready(r) > 0 then return r, s, true end
				found, from = found or r, from or s
			end
		end
	end
	return found, from, false
end

-- Fabrique un exemplaire. Toujours sur un clic du joueur ; le jeu veut que le métier soit ouvert.
function ns.CraftMake(r, skill)
	if Ready(r) == 0 then return ns.Print(L["il te manque des composants."]) end
	local open = Opened()
	if open and open.id == skill.id and C_TradeSkillUI.IsTradeSkillReady() then return C_TradeSkillUI.CraftRecipe(r.spell, 1, {}) end
	if C_TradeSkillUI.OpenTradeSkill(skill.own) then ns.Print(L["métier ouvert : clique encore une fois sur Créer."])
	else ns.Print(L["ouvre d'abord la fenêtre du métier."]) end
end

local byspell = {} -- métier -> sort -> recette
local function Recipe(skill, spell)
	if not byspell[skill] then
		byspell[skill] = {}
		for _, r in ipairs(Recipes(skill)) do byspell[skill][r.spell] = r end
	end
	return byspell[skill][spell]
end

-- La chance d'une recette telle que le jeu la montre, et sa fiche. La couleur et le gris du jeu passent avant nos données ;
-- s'ils les contredisent, nil : mieux vaut ne rien dire que se tromper.
local HUES = { [0] = "|cffff8040", "|cffffff00", "|cff40bf40", "|cff9a9a9a" } -- orange, jaune, vert, gris : l'ordre du jeu
local function Odds(info, skill)
	local r, hue = Recipe(skill.id, info.recipeID), info.relativeDifficulty
	if not info.learned and r and r.learn > skill.rank then return nil, r end
	if skill.rank >= skill.most or info.learned and not info.canSkillUp then return 0, r end
	if hue == 0 then return 1, r end
	if hue == 3 then return 0, r end
	if not r then return end
	local grey = ns.Readable(info.maxTrivialLevel)
	local chance = Chance({ yellow = r.yellow, grey = grey and grey > r.yellow and grey or r.grey }, skill.rank + skill.bonus)
	if hue and (chance == 0 or chance == 1) then return nil, r end
	return chance, r
end

local function Percent(chance) return (L["%d %%"]):format(math.floor(chance * 100 + 0.5)) end
local function Hue(info, chance) return HUES[chance == 0 and 3 or info.relativeDifficulty or chance == 1 and 0 or 1] end

-- Nos textes sont rangés ici, jamais dans les lignes du jeu : y écrire pourrait bloquer ses propres boutons.
local marks = setmetatable({}, { __mode = "k" })
local LABEL = 21 -- où commence le nom dans une ligne du jeu (ProfessionsRecipeListRecipeTemplate)

local function MarkRow(row, node, skill)
	local data = node and node.GetData and node:GetData()
	local info = data and data.recipeInfo
	local text = marks[row]
	if not info or not row.Label or not skill then
		if text then text:Hide() end
		return
	end
	info = Professions and Professions.GetHighestLearnedRecipe and Professions.GetHighestLearnedRecipe(info) or info
	local chance, r = Odds(info, skill)
	local value = chance and Hue(info, chance) .. Percent(chance) .. "|r" or r and not info.learned and r.learn > skill.rank and GREY .. (L["à %d"]):format(r.learn) .. "|r"
	if not value then
		if text then text:Hide() end
		return
	end
	if not text then
		text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight_NoShadow")
		text:SetJustifyH("RIGHT")
		marks[row] = text
	end
	text:SetText(value)
	local edge = row.LockedIcon and row.LockedIcon:IsShown() and 20 or 4
	text:ClearAllPoints()
	text:SetPoint("RIGHT", -edge, 0)
	text:Show()
	-- Un nom trop long est raccourci pour laisser la place ; il reste entier dans l'infobulle.
	local count = row.Count and row.Count:IsShown() and row.Count:GetStringWidth() or 0
	local room = row:GetWidth() - LABEL - edge - text:GetStringWidth() - 6 - count
	if room > 20 then row.Label:SetWidth(math.min(row.Label:GetUnboundedStringWidth(), room)) end
end

local function Marking() return ns.Active(KEY) and ns.Opt(KEY, "chance") and Uses() and Opened() or nil end

local list -- la liste de recettes du jeu, une fois accrochée
local function MarkList()
	if not list or not list:IsVisible() then return end
	local skill = Marking()
	list.ScrollBox:ForEachFrame(function(row, node) MarkRow(row, node, skill) end)
end

local function RecipeTip(_, row, data)
	local info = data and data.recipeInfo
	local skill = info and Marking()
	if not skill then return end
	info = Professions and Professions.GetHighestLearnedRecipe and Professions.GetHighestLearnedRecipe(info) or info
	local chance, r = Odds(info, skill)
	if not chance and not r then return end
	-- À côté de la fenêtre, après ses onglets : sur la ligne, l'infobulle cacherait les composants.
	GameTooltip:SetOwner(row, "ANCHOR_NONE")
	GameTooltip:ClearAllPoints()
	GameTooltip:SetPoint("TOPLEFT", ProfessionsFrame.ProfessionsOverviewTab or ProfessionsFrame, "TOPRIGHT", 6, 0)
	GameTooltip:SetText(info.name, 1, 0.82, 0.36)
	if skill.rank >= skill.most then
		GameTooltip:AddLine(L["Compétence au maximum : apprends d'abord le rang suivant."], 1, 0.6, 0.45, true)
	elseif chance then
		GameTooltip:AddDoubleLine(L["Chance de progresser"], Hue(info, chance) .. Percent(chance) .. "|r", 1, 1, 1)
		if chance > 0 and chance < 1 then GameTooltip:AddLine((L["Un point toutes les %s fabrications environ"]):format(ns.Decimal(("%.1f"):format(1 / chance))), 0.63, 0.60, 0.57) end
		if chance > 0 and (info.numSkillUps or 1) > 1 then GameTooltip:AddLine((L["%d points à la fois"]):format(info.numSkillUps), 0.63, 0.60, 0.57) end
	elseif r.learn > skill.rank then
		GameTooltip:AddLine((L["S'apprend à %d"]):format(r.learn), 1, 0.6, 0.45)
	end
	if r then
		GameTooltip:AddLine((L["Orange jusqu'à %d, gris à %d"]):format(r.yellow, r.grey), 0.63, 0.60, 0.57)
		Making({ skill })
		local cost, guess = Parts(r)
		GameTooltip:AddDoubleLine(L["Composants"], (guess and "~ " or "") .. M.Coins(cost), 1, 1, 1, 1, 1, 1)
		if chance and chance > 0 then
			local net, unsure = Cost(r)
			GameTooltip:AddDoubleLine(L["Prix d'un point"], (unsure and "~ " or "") .. M.Coins(math.max(1, math.floor(net / chance / math.max(1, info.numSkillUps or 1) + 0.5))), 1, 1, 1, 1, 1, 1)
			if not unsure and M.VendorSell(r.item) > 0 then GameTooltip:AddLine(L["revente au marchand déduite"], 0.63, 0.60, 0.57) end
		end
		if guess then GameTooltip:AddLine(L["(prix devinés : fais un scan)"], 0.63, 0.60, 0.57) end
	end
	GameTooltip:Show()
end

local button, dress
ns.On("TRADE_SKILL_SHOW", function()
	if not ProfessionsFrame or not ns.Active(KEY) then return end
	local page = ProfessionsFrame.CraftingPage
	if not list and page and page.RecipeList and page.RecipeList.ScrollBox then
		list = page.RecipeList
		ScrollUtil.AddInitializedFrameCallback(list.ScrollBox, function(_, row, node) MarkRow(row, node, Marking()) end, marks)
		EventRegistry:RegisterCallback("Professions.RecipeListOnEnter", RecipeTip, marks)
	end
	C_Timer.After(0, MarkList)
	-- Trois boutons au-dessus de la fenêtre.
	if not button and ns.Opt(KEY, "button") then
		local function Open(which)
			local info = C_TradeSkillUI.GetBaseProfessionInfo()
			local id = info and LineOf(info.professionID, info.professionName)
			if id then line, offset, goal = id, 0, nil end
			view, offset = which, 0
			local first = not window
			if window then window.only = which == "wear" and id or nil end
			if window and window:IsShown() then window.View(which) else ns.CraftsCommand() end
			-- La fenêtre vient d'être construite : elle ne savait pas encore quel métier montrer.
			if first and window and which == "wear" then
				window.only = id
				window.View(which)
			end
		end
		button = ns.Button(ProfessionsFrame, L["Monter ce métier au moins cher"], 230, function() Open("route") end)
		button:SetPoint("BOTTOMRIGHT", ProfessionsFrame, "TOPRIGHT", 0, 3)
		dress = ns.Button(button, L["Équipement à fabriquer"], 190, function() Open("wear") end)
		dress:SetPoint("RIGHT", button, "LEFT", -6, 0)
		local learn = ns.Button(dress, L["Recettes à apprendre"], 176, function()
			if not InCombatLockdown() then Open("learn") end
		end)
		learn:SetPoint("RIGHT", dress, "LEFT", -6, 0)
	end
	if button then button:SetShown(ns.Opt(KEY, "button")) end
end)

-- Une rafale d'événements ne compte qu'une fois.
local soon, whole = false, false
local function Soon(all)
	whole = whole or all
	if soon or not (window and window:IsShown() or list and list:IsVisible()) then return end
	soon = true
	C_Timer.After(0.5, function()
		soon = false
		MarkList()
		if window and window:IsShown() then if whole then window.Again() else window.Refresh() end end
		whole = false
	end)
end
for event, all in pairs({ SKILL_LINES_CHANGED = true, PLAYER_EQUIPMENT_CHANGED = true, PLAYER_LEVEL_UP = true, BAG_UPDATE_DELAYED = false, TRADE_SKILL_LIST_UPDATE = false }) do
	ns.On(event, function() Soon(all) end)
end

ns.NewModule({
	key = KEY,
	icon = "INV_Misc_Gear_01",
	art = "warrior-arms",
	group = L["Personnage"],
	name = L["Métiers"],
	desc = L["Le chemin le moins cher pour monter un métier de fabrication : quoi fabriquer, combien, à quel prix, et les composants qui te manquent dans ta liste d'achats. Aussi l'équipement que tes métiers peuvent te fabriquer, et la chance de progresser de chaque recette dans la fenêtre du jeu. |cffffd15c/ph metiers|r ouvre la fenêtre."],
	default = true,
	conflicts = { "skillupforever" },
	options = {
		{ key = "chance", name = L["Chances de progresser dans la fenêtre des métiers"], default = true },
		{ key = "button", name = L["Boutons au-dessus de la fenêtre des métiers"], default = true },
	},
	Changed = function()
		if button then button:SetShown(ns.Opt(KEY, "button")) end
		MarkList()
	end,
	Enable = MarkList,
	Disable = function()
		MarkList()
		if window then window:Hide() end
		if button then button:Hide() end
	end,
	BuildPage = function(page, anchor)
		ns.Button(page, L["Ouvrir les métiers"], 230, ns.CraftsCommand):SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -12)
	end,
})
