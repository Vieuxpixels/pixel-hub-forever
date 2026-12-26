-- Métiers (/ph metiers) : le chemin le moins cher pour monter un métier, avec les composants à réunir.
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
		if C_TradeSkillUI.IsTradeSkillLinked() or C_TradeSkillUI.IsTradeSkillGuild() then return end -- le métier d'un autre
		local mine, new = Mine(), false
		for _, spell in ipairs(C_TradeSkillUI.GetAllRecipeIDs() or {}) do
			if not mine[spell] and M.Learned(spell) then mine[spell], new = true, true end
		end
		if new and ns.SortChanged then ns.SortChanged() end
		if new and window and window:IsShown() then window.Refresh() end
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

local function Skills()
	local out = {}
	for _, i in pairs({ GetProfessions() }) do
		local name, _, rank, most, _, _, id = GetProfessionInfo(i)
		rank, most = ns.Readable(rank), ns.Readable(most)
		if CRAFTS[id or 0] and rank and most then table.insert(out, { id = id, name = name, rank = rank, most = most }) end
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

local function Cost(r)
	local cost, guess = 0, false
	for id, count in r.needs:gmatch("(%d+)%*(%d+)") do
		local price, unsure = Material(tonumber(id))
		cost, guess = cost + price * tonumber(count), guess or unsure
	end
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

---------------------------------------------------------------- le chemin
-- De la compétence actuelle à celle visée : à chaque point, la recette qui coûte le moins cher par point gagné.
local function Route(skill, from, to)
	local mine, list = Mine(), {}
	wipe(own)
	for _, r in ipairs(Recipes(skill)) do
		if r.item > 0 and (mine[r.spell] or r.fee and r.learn < to) then own[r.item] = own[r.item] or r end
	end
	for _, r in ipairs(Recipes(skill)) do
		local known = mine[r.spell]
		-- Une recette de plan ne compte que si tu la connais déjà.
		if (known or r.fee) and r.grey > from and r.learn < to then
			local cost, guess = Cost(r)
			table.insert(list, { r = r, cost = cost, guess = guess, fee = known and 0 or r.fee, known = known })
		end
	end
	local legs, now = {}, nil
	local total, guess = 0, false
	for rank = from, to - 1 do
		local best, score
		for _, e in ipairs(list) do
			local chance = (e.known or e.r.learn <= rank) and Chance(e.r, rank) or 0
			if chance > 0 then
				local price = e.cost / chance
				if now and now.e == e then price = price / STAY else
					-- La leçon se rembourse sur les points que la recette peut encore donner.
					price = price + (e.used and 0 or e.fee) / math.max(1, math.min(to, e.r.grey) - rank)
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
			now.crafts = now.crafts + 1 / Chance(best.r, rank)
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

---------------------------------------------------------------- fenêtre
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
	for id, count in leg.r.needs:gmatch("(%d+)%*(%d+)") do
		id = tonumber(id)
		local all = tonumber(count) * leg.crafts
		local have = C_Item.GetItemCount(id, true) or 0
		GameTooltip:AddDoubleLine(M.Name(id) or "?", math.min(have, all) .. " / " .. all, 1, 1, 1, have >= all and 0.35 or 1, have >= all and 0.85 or 0.6, 0.45)
	end
	GameTooltip:AddLine((L["Orange jusqu'à %d, gris à %d"]):format(leg.r.yellow, leg.r.grey), 0.63, 0.60, 0.57)
	GameTooltip:Show()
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

	window.tabs = {}
	for i = 1, 4 do
		local tab = ns.PictureTab(window, (WIDTH - 58) / 4, 46, ({ "forge", "resources", "spells", "auction" })[i], "INV_Misc_QuestionMark", "", function()
			line, offset, goal = window.tabs[i].skill.id, 0, nil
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

	local other = ns.Text(window, 11, C.dim)
	other:SetPoint("BOTTOMLEFT", 22, 58)
	other:SetText(L["Pêche, herboristerie et dépeçage montent en récoltant : voir les modules Pêche et Balises."])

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
		local list = Missing(window.needs or {})
		for _, e in ipairs(list) do ns.AuctionNeed(e.id, e.count, M.Name(e.id)) end
		if ns.Active("auction") then ns.Print((L["%d composant(s) dans ta liste d'achats de l'hôtel des ventes."]):format(#list)) end
	end)
	window.buy:SetPoint("BOTTOMRIGHT", -20, 14)

	function window.Refresh()
		local skills = Skills()
		local skill
		for _, s in ipairs(skills) do if s.id == line then skill = s end end
		for _, s in ipairs(skills) do if not skill and s.rank < STEPS[#STEPS] then skill = s end end
		skill = skill or skills[1]
		line = skill and skill.id
		for i, tab in ipairs(window.tabs) do
			local s = skills[i]
			tab:SetShown(s ~= nil)
			if s then
				tab.skill = s
				tab.name:SetText(s.name)
				tab.icon.art:SetTexture("Interface\\Icons\\" .. CRAFTS[s.id])
				tab.Sub(s.rank .. " / " .. s.most)
				tab.On(s.id == line)
			end
		end
		local legs, total, guess = {}, 0, false
		window.needs = {}
		if skill then
			-- Par défaut, jusqu'au bout du rang actuel, ou du suivant s'il est fini.
			if not goal or goal <= skill.rank then
				goal = nil
				for _, n in ipairs(STEPS) do if not goal and n > skill.rank then goal = n end end
			end
			if goal then legs, total, window.needs, guess = Route(line, skill.rank, goal) end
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
	window:SetScript("OnShow", window.Refresh)
end

function ns.CraftsCommand()
	if not ns.Active(KEY) then return ns.Print(L["le module Métiers n'est pas actif."]) end
	if not Uses() then return ns.Print(L["le dossier PixelHub_Uses est absent ou désactivé dans la liste des addons."]) end
	if not PixelHubResources then C_AddOns.LoadAddOn("PixelHub_Resources") end
	if not window then Build() end
	window:SetShown(not window:IsShown())
end

-- Un bouton au-dessus de la fenêtre des métiers du jeu.
local button
ns.On("TRADE_SKILL_SHOW", function()
	if button then return button:SetShown(ns.Active(KEY) and ns.Opt(KEY, "button")) end
	if not ProfessionsFrame or not ns.Active(KEY) or not ns.Opt(KEY, "button") then return end
	button = ns.Button(ProfessionsFrame, L["Monter ce métier au moins cher"], 230, function()
		local info = C_TradeSkillUI.GetBaseProfessionInfo()
		if info and CRAFTS[info.professionID or 0] then line, offset, goal = info.professionID, 0, nil end
		if window and window:IsShown() then window.Refresh() else ns.CraftsCommand() end
	end)
	button:SetPoint("BOTTOMRIGHT", ProfessionsFrame, "TOPRIGHT", 0, 3)
end)

local soon = false
for _, event in ipairs({ "SKILL_LINES_CHANGED", "BAG_UPDATE_DELAYED" }) do
	ns.On(event, function()
		if soon or not window or not window:IsShown() then return end
		soon = true
		C_Timer.After(0.5, function()
			soon = false
			if window:IsShown() then window.Refresh() end
		end)
	end)
end

ns.NewModule({
	key = KEY,
	icon = "INV_Misc_Gear_01",
	art = "warrior-arms",
	group = L["Personnage"],
	name = L["Métiers"],
	desc = L["Le chemin le moins cher pour monter un métier de fabrication : quoi fabriquer, combien, à quel prix, et les composants qui te manquent dans ta liste d'achats. |cffffd15c/ph metiers|r ouvre la fenêtre."],
	default = true,
	conflicts = { "skillupforever" },
	options = {
		{ key = "button", name = L["Bouton au-dessus de la fenêtre des métiers"], default = true },
	},
	Changed = function() if button then button:SetShown(ns.Opt(KEY, "button")) end end,
	Disable = function()
		if window then window:Hide() end
		if button then button:Hide() end
	end,
	BuildPage = function(page, anchor)
		ns.Button(page, L["Ouvrir les métiers"], 230, ns.CraftsCommand):SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -12)
	end,
})
