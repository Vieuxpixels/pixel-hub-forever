-- Pêche : une seule touche pour lancer et remonter, la tenue de pêche qui se met toute seule, et une fenêtre de suivi.
-- Chaque lancer et chaque remontée reste un appui de touche du joueur : rien n'est automatique.
local _, ns = ...
local L = ns.L
local C = ns.C
local KEY = "fishing"
local MAIN, OFF = 16, 17
local LINE_TIME = 30
local LURES = { -- objet, bonus, compétence requise ; du meilleur au moins bon
	{ 6533, 100, 100 }, { 6532, 75, 100 }, { 7307, 75, 100 }, { 6530, 50, 50 }, { 6811, 50, 50 }, { 6529, 25, 0 },
}
local RESTOCK = 10
local SLOT_OF = {
	INVTYPE_HEAD = 1, INVTYPE_NECK = 2, INVTYPE_SHOULDER = 3, INVTYPE_CHEST = 5, INVTYPE_ROBE = 5, INVTYPE_WAIST = 6,
	INVTYPE_LEGS = 7, INVTYPE_FEET = 8, INVTYPE_WRIST = 9, INVTYPE_HAND = 10, INVTYPE_FINGER = 11, INVTYPE_TRINKET = 13,
	INVTYPE_CLOAK = 15,
}
local FISHING = C_Spell.GetSpellName(7620) or L["Pêche"]

local fishing = false   -- la canne est en main
local castAt            -- heure du lancer tant que la ligne est dans l'eau
local restoring = false -- on est en train de remettre les armes
local closed = false    -- fenêtre fermée à la main jusqu'à la prochaine canne
local window
local session = { casts = 0, caught = 0, escaped = 0, value = 0, bites = 0, wait = 0, fish = {}, order = {} }

---------------------------------------------------------------- données
local function Store() -- commun au compte : prises, zones, attentes
	ns.db.fishing = ns.db.fishing or {}
	local s = ns.db.fishing
	s.catches, s.zones, s.gear = s.catches or {}, s.zones or {}, s.gear or {}
	s.wait, s.bites = s.wait or 0, s.bites or 0
	return s
end

local function Mine() -- équipement à remettre, par personnage
	local first, surname = UnitNameUnmodified("player")
	local me = (ns.Readable(first) or "?") .. " " .. (ns.Readable(surname) or "")
	local gear = Store().gear
	gear[me] = gear[me] or {}
	return gear[me]
end

local function Zone()
	local name, zones = ns.Readable(GetRealZoneText()) or "?", Store().zones
	zones[name] = zones[name] or { caught = 0, escaped = 0 }
	local zone = zones[name]
	zone.wait, zone.bites, zone.fish = zone.wait or 0, zone.bites or 0, zone.fish or {}
	return zone, name
end

local function Key()
	return ns.db.modules[KEY].key or "F"
end

local function KeyName()
	return GetBindingText(Key()) or Key()
end

local function Skill()
	local _, _, _, fish = GetProfessions()
	if not fish then return end
	local _, _, rank, max, _, _, _, bonus = GetProfessionInfo(fish)
	return ns.Readable(rank), ns.Readable(max), ns.Readable(bonus) or 0
end

---------------------------------------------------------------- objets
local function IsPole(id)
	if not id then return false end
	local _, _, _, _, _, class, sub = C_Item.GetItemInfoInstant(id)
	return class == 2 and sub == 20
end

-- La ligne « Requires Fishing (75) » change d'ordre selon la langue : « Pêche (75) requis » en français.
local requires
local function IsCondition(text)
	if not requires then
		requires = (ITEM_MIN_SKILL or L["Requiert %s (%d)"]):gsub("%%%d*%$?s", "\1"):gsub("%%%d*%$?d", "\2")
		requires = "^" .. requires:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"):gsub("\1", ".+"):gsub("\2", "%%d+")
	end
	return text:find(requires) ~= nil
end
local ON_USE = ITEM_SPELL_TRIGGER_ONUSE or L["Utilise :"]

-- « Équipé : Pêche augmentée de 5 », « Pêche +2 » -> 5, 2. Les conditions et les effets à utiliser ne comptent pas.
local function Bonus(tooltip)
	local best = 0
	for _, line in ipairs(tooltip and tooltip.lines or {}) do
		local text = ns.Readable(line.leftText)
		if text and text:lower():find(FISHING:lower(), 1, true) and not IsCondition(text)
			and text:sub(1, #ON_USE) ~= ON_USE then
			best = math.max(best, tonumber(text:match("%d+")) or 0)
		end
	end
	return best
end

local function EachBagItem(fn)
	for bag = 0, 4 do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local id = C_Container.GetContainerItemID(bag, slot)
			if id then fn(id, bag, slot) end
		end
	end
end

local function BestPole()
	local best, score
	EachBagItem(function(id, bag, slot)
		if not IsPole(id) then return end
		local _, _, _, level = C_Item.GetItemInfo(id)
		local value = Bonus(C_TooltipInfo.GetBagItem(bag, slot)) * 1000 + (level or 0)
		if not score or value > score then best, score = id, value end
	end)
	return best
end

-- Appâts utilisables dans les sacs, du meilleur au moins bon.
local function Lures()
	local rank, list = Skill() or 0, {}
	for _, l in ipairs(LURES) do
		local count = rank >= l[3] and C_Item.GetItemCount(l[1]) or 0
		if count > 0 then table.insert(list, { l[1], l[2], count }) end
	end
	return list
end

-- Celui que tu as choisi tant qu'il t'en reste, sinon le meilleur.
local function BestLure()
	local list = Lures()
	local pick = list[1]
	for _, l in ipairs(list) do
		if l[1] == ns.db.modules[KEY].pick then pick = l end
	end
	if pick then return pick[1], pick[2], pick[3] end
end

local function LureOn() -- secondes restantes
	for _, e in ipairs(C_Item.GetWeaponEnchantInfo(Enum.WeaponSlot.MainHand) or {}) do
		if e.hasEnchant then return (ns.Readable(e.timeLeft) or 0) / 1000 end
	end
end

---------------------------------------------------------------- réglages du jeu empruntés le temps de la pêche
local function Borrow(values)
	local s = Store()
	s.cvars = s.cvars or {}
	for name, value in pairs(values) do
		local now = C_CVar.GetCVar(name)
		if now then
			-- La valeur d'origine est écrite dans la sauvegarde : elle revient même après un plantage.
			if s.cvars[name] == nil then s.cvars[name] = now end
			if now ~= value then C_CVar.SetCVar(name, value) end
		end
	end
end

local function GiveBack(only)
	local saved = Store().cvars
	for name, value in pairs(saved or {}) do
		if not only or only[name] then
			C_CVar.SetCVar(name, value)
			saved[name] = nil
		end
	end
end

-- La touche « interagir » doit atteindre le bouchon dans toutes les directions.
local REACH = {
	SoftTargetInteract = "3", SoftTargetInteractArc = "2", SoftTargetInteractRange = "30",
	SoftTargetIconGameObject = "1", SoftTargetIconInteract = "1",
}
local LOUD = { Sound_EnableSFX = "1", Sound_SFXVolume = "1", Sound_MusicVolume = "0", Sound_AmbienceVolume = "0" }

---------------------------------------------------------------- la touche
local owner = CreateFrame("Frame", "PixelHubFishingKeys", UIParent)
local cast = CreateFrame("Button", "PixelHubFishingCast", UIParent, "SecureActionButtonTemplate")
cast:RegisterForClicks("AnyUp", "AnyDown")
cast:SetAttribute("type", "spell")
cast:SetAttribute("spell", FISHING)
local lure = CreateFrame("Button", "PixelHubFishingLure", UIParent, "SecureActionButtonTemplate")
lure:RegisterForClicks("AnyUp", "AnyDown")
lure:SetAttribute("type", "macro")

local function Bind()
	if InCombatLockdown() then return end
	ClearOverrideBindings(owner)
	local id = BestLure()
	local macro = id and ("/use item:%d\n/use %d"):format(id, MAIN) or ""
	lure:SetAttribute("macrotext", macro)
	if window then window.lure:SetAttribute("macrotext", macro) end
	if not fishing then return end
	if castAt then
		SetOverrideBinding(owner, true, Key(), "INTERACTTARGET")
	elseif id and ns.Opt(KEY, "lure") and not LureOn() then
		SetOverrideBindingClick(owner, true, Key(), "PixelHubFishingLure")
	else
		SetOverrideBindingClick(owner, true, Key(), "PixelHubFishingCast")
	end
end

---------------------------------------------------------------- équipement
local function GearOn()
	if not fishing or InCombatLockdown() or not ns.Opt(KEY, "gear") then return end
	local best = {}
	EachBagItem(function(id, bag, slot)
		local _, _, _, place = C_Item.GetItemInfoInstant(id)
		local where = SLOT_OF[place]
		local bonus = where and Bonus(C_TooltipInfo.GetBagItem(bag, slot)) or 0
		if bonus > 0 and (not best[where] or bonus > best[where].bonus) then best[where] = { id = id, bonus = bonus } end
	end)
	local mine = Mine()
	for slot, item in pairs(best) do
		if item.bonus > Bonus(C_TooltipInfo.GetInventoryItem("player", slot)) then
			mine.worn = mine.worn or {}
			if mine.worn[slot] == nil then mine.worn[slot] = GetInventoryItemID("player", slot) or false end
			C_Item.EquipItemByName(item.id, slot)
		end
	end
end

local function GearOff()
	local mine = Mine()
	if not mine.worn or InCombatLockdown() then return end -- repris à la fin du combat
	for slot, id in pairs(mine.worn) do
		if id then
			C_Item.EquipItemByName(id, slot)
		else
			PickupInventoryItem(slot)
			PutItemInBackpack()
		end
	end
	mine.worn = nil
end

local function Weapons()
	local mine = Mine()
	if not mine.main then return ns.Print(L["je ne connais pas encore tes armes : équipe-les une fois à la main."]) end
	restoring = true
	C_Item.EquipItemByName(mine.main, MAIN)
	-- La main gauche n'entre qu'une fois la canne à deux mains retirée.
	local tries = 0
	local function Second()
		tries = tries + 1
		if mine.off and GetInventoryItemID("player", OFF) ~= mine.off and tries <= 10 then
			if GetInventoryItemID("player", MAIN) == mine.main then C_Item.EquipItemByName(mine.off, OFF) end
			return C_Timer.After(0.35, Second)
		end
		restoring = false
	end
	C_Timer.After(0.3, Second)
end

local function Swap()
	if InCombatLockdown() then return ns.Print(L["impossible en combat."]) end
	if fishing then return Weapons() end
	local pole = BestPole()
	if not pole then return ns.Print(L["aucune canne à pêche dans tes sacs."]) end
	C_Item.EquipItemByName(pole, MAIN)
end

function ns.FishingCommand()
	if not ns.Active(KEY) then return ns.Print(L["le module Pêche n'est pas actif."]) end
	Swap()
end

---------------------------------------------------------------- fenêtre
local WIDTH = 320

local function Bar(parent, y, height, color)
	local bar = CreateFrame("Frame", nil, parent)
	bar:SetSize(WIDTH - 32, height)
	bar:SetPoint("TOPLEFT", 16, y)
	local back = bar:CreateTexture(nil, "BACKGROUND")
	back:SetAllPoints()
	back:SetColorTexture(0, 0, 0, 0.6)
	local fill = bar:CreateTexture(nil, "ARTWORK")
	fill:SetPoint("LEFT")
	fill:SetHeight(height)
	fill:SetColorTexture(color[1], color[2], color[3], 0.9)
	bar.text = ns.Text(bar, 12, nil, "CENTER")
	bar.text:SetPoint("CENTER")
	function bar.Fill(part)
		fill:SetShown(part > 0)
		if part > 0 then fill:SetWidth(math.max(1, (WIDTH - 32) * math.min(1, part))) end
	end
	return bar
end

local function Tip(frame, fill)
	frame:HookScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		fill(GameTooltip, self)
		GameTooltip:Show()
	end)
	frame:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

local function AverageWait()
	if session.bites >= 3 then return session.wait / session.bites, "" end
	local zone, s = Zone(), Store()
	if zone.bites >= 3 then return zone.wait / zone.bites, L[" (ici)"] end
	if s.bites >= 3 then return s.wait / s.bites, L[" (partout)"] end
end

local TOGGLES = {
	{ option = "boost", label = L["Son"], tip = L["Bruitages au maximum, musique et ambiance coupées tant que tu pêches."] },
	{ option = "lure", label = L["Appât"], tip = L["S'il n'y a pas d'appât sur la canne, ta touche en met un avant de lancer."] },
	{ option = "gear", label = L["Tenue"], tip = L["Met tes objets qui augmentent la pêche avec la canne, et remet les tiens ensuite."] },
	{ option = "loot", label = L["Butin"], tip = L["Ramasse tout seul ce que tu pêches."] },
}

-- Un seul avertissement par appât, même si le panneau est fermé.
local warned, lureClock = false, CreateFrame("Frame")
lureClock:Hide()
local elapsedLure = 0
lureClock:SetScript("OnUpdate", function(_, elapsed)
	elapsedLure = elapsedLure + elapsed
	if elapsedLure < 1 then return end
	elapsedLure = 0
	local left = LureOn()
	if not left or left > 30 then
		warned = false
	elseif left > 0 and not warned then
		warned = true
		if ns.Opt(KEY, "lureAlert") then
			PlaySound(SOUNDKIT.MAP_PING)
			ns.Print(L["Ton appât expire dans %d s."]:format(math.ceil(left)))
		end
	end
end)

-- Temps de ligne à l’eau de cette session, toutes espèces confondues.
-- Une pile de poissons compte pour un seul lancer dans le seuil de confiance.
local rates = {}
local function Estimate(goal, zoneName)
	local rate = rates[zoneName]
	local sample = rate and rate.items[goal.id]
	if not sample or sample.casts < 3 or rate.seconds <= 0 or goal.done then return "" end
	local seconds = (goal.total - session.fish[goal.id]) * rate.seconds / sample.quantity
	if seconds < 60 then return L["   ~%d s"]:format(math.ceil(seconds)) end
	return L["   ~%d min"]:format(math.ceil(seconds / 60))
end

local function GoalReached()
	local goal = session.goal
	if goal and not goal.done and session.fish[goal.id] >= goal.total then
		goal.done = true
		ns.Print((L["Objectif atteint : %s (%d/%d)"]):format(goal.name, session.fish[goal.id], goal.total))
	end
end

local Refresh, PickKey, Changed -- plus bas

local function BuildWindow()
	window = CreateFrame("Frame", nil, UIParent)
	window:SetSize(WIDTH, 456)
	window:SetFrameStrata("MEDIUM")
	window:Hide()
	ns.Movable(window, "fishing", "RIGHT", -260, 40, L["Pêche"])
	window:SetScript("OnDragStart", function(self)
		if not InCombatLockdown() then self:StartMoving() end -- elle contient un bouton protégé
	end)
	ns.Skin(window, true)
	local title = ns.Title(window, 20)
	title:SetPoint("TOPLEFT", 60, -13)
	title:SetText(L["Pêche"])
	ns.Cover(window, "fishing", 48)
	ns.Icon(window, 36, "Trade_Fishing"):SetPoint("TOPLEFT", 14, -11)
	ns.Emblem(window, 32):SetPoint("TOPRIGHT", -46, -13)
	window.zone = ns.Text(window, 12, C.dim)
	window.zone:SetPoint("TOPLEFT", 60, -36)
	local close = ns.Button(window, "X", 24, function()
		if InCombatLockdown() then return end
		closed = true
		window:Hide()
	end)
	close:SetPoint("TOPRIGHT", -14, -14)

	window.skill = ns.Text(window, 13)
	window.skill:SetPoint("TOPLEFT", 16, -60)
	window.bonus = ns.Text(window, 12, C.good, "RIGHT")
	window.bonus:SetPoint("TOPRIGHT", -16, -60)
	window.level = Bar(window, -78, 8, C.gold)
	window.note = ns.Text(window, 11, C.dim)
	window.note:SetPoint("TOPLEFT", 16, -90)
	window.line = Bar(window, -108, 20, { 0.20, 0.48, 0.75 })
	-- Repère doré : le moment où ça mord d'habitude.
	window.tick = window.line:CreateTexture(nil, "OVERLAY")
	window.tick:SetSize(2, 20)
	window.tick:SetColorTexture(1, 0.82, 0.36, 1)

	-- Appât : un clic le met sur la canne.
	local b = CreateFrame("Button", nil, window, "SecureActionButtonTemplate")
	b:RegisterForClicks("AnyUp", "AnyDown")
	b:SetAttribute("type1", "macro")
	b:SetSize(36, 36)
	b:SetPoint("TOPLEFT", 16, -138)
	b.icon = ns.Icon(b, 36, "INV_Misc_Food_26")
	b.icon:SetPoint("CENTER")
	window.lure = b
	-- Clic droit : choisir un autre appât.
	b:HookScript("OnClick", function(_, mouse, down)
		local list = Lures()
		if mouse ~= "RightButton" or down or #list == 0 or InCombatLockdown() then return end
		local now, at = BestLure(), 1
		for i, l in ipairs(list) do if l[1] == now then at = i end end
		ns.db.modules[KEY].pick = list[at % #list + 1][1]
		Changed()
	end)
	Tip(b, function(tip)
		local id, bonus, count = BestLure()
		if id then
			tip:SetItemByID(id)
			tip:AddLine(L["Clic droit : choisir un autre appât"], 1, 1, 1)
			tip:AddLine((L["Clic : le mettre sur la canne (+%d, %d dans tes sacs)"]):format(bonus, count), 0.35, 0.85, 0.45)
		else
			tip:SetText(L["Aucun appât utilisable dans tes sacs"])
			tip:AddLine(L["Les marchands de pêche en vendent."], 1, 1, 1)
		end
	end)
	window.lureName = ns.Text(window, 13)
	window.lureName:SetPoint("TOPLEFT", 62, -140)
	window.lureTime = ns.Text(window, 12, C.dim)
	window.lureTime:SetPoint("TOPLEFT", 62, -158)

	window.stats = {}
	for i, name in ipairs({ L["Lancers"], L["Prises"], L["Échappés"], L["Par heure"] }) do
		local x = 16 + (WIDTH - 32) / 4 * (i - 0.5)
		local value = ns.Title(window, 18, C.text, "CENTER")
		value:SetPoint("CENTER", window, "TOPLEFT", x, -192)
		local label = ns.Text(window, 11, C.dim, "CENTER")
		label:SetPoint("CENTER", window, "TOPLEFT", x, -209)
		label:SetText(name)
		window.stats[i] = value
	end
	window.value = ns.Text(window, 12)
	window.value:SetPoint("TOPLEFT", 16, -224)
	window.here = ns.Text(window, 12, C.dim)
	window.here:SetPoint("TOPLEFT", 16, -242)
	window.bites = ns.Text(window, 12, C.dim)
	window.bites:SetPoint("TOPLEFT", 16, -260)
	window.bites:SetWidth(WIDTH - 32)
	window.bites:SetWordWrap(false)

	window.goal = ns.Button(window, "", WIDTH - 32, function()
		session.goal = nil
		Refresh()
	end)
	window.goal:SetPoint("TOPLEFT", 16, -318)
	Tip(window.goal, function(tip) tip:SetText(L["Clic : arrêter le suivi"]) end)
	local editor = CreateFrame("Frame", nil, window)
	editor:SetSize(WIDTH - 32, 30)
	editor:SetPoint("TOPLEFT", 16, -318)
	editor:Hide()
	window.editor = editor
	local quantity = ns.Input(editor, 72, "20")
	quantity:SetNumeric(true)
	quantity:SetMaxLetters(5)
	quantity:SetPoint("LEFT")
	editor.quantity = quantity
	local function CloseEditor()
		quantity:ClearFocus()
		editor:Hide()
		Refresh()
	end
	local function Confirm()
		local total = tonumber(quantity:GetText())
		if not total or total < 1 then return end
		session.goal = { id = editor.item, total = total, name = editor.itemName }
		GoalReached()
		CloseEditor()
	end
	quantity:SetScript("OnEnterPressed", Confirm)
	quantity:SetScript("OnEscapePressed", CloseEditor)
	editor.confirm = ns.Button(editor, L["Objectif"], 105, Confirm)
	editor.confirm:SetPoint("LEFT", 78, 0)
	ns.Button(editor, CANCEL, 98, CloseEditor):SetPoint("RIGHT")

	window.empty = ns.Text(window, 12, C.dim)
	window.empty:SetPoint("TOPLEFT", 16, -292)
	window.empty:SetText(L["Tes prises s'afficheront ici."])
	window.fish = {}
	for i = 1, 8 do
		local f = CreateFrame("Button", nil, window)
		f:SetSize(32, 32)
		f:SetPoint("TOPLEFT", 16 + (i - 1) * 36.5, -282)
		f.icon = ns.Icon(f, 32, "INV_Misc_Fish_02")
		f.icon:SetPoint("CENTER")
		f.count = ns.Text(f.icon, 12, nil, "RIGHT")
		f.count:SetPoint("BOTTOMRIGHT", -2, 2)
		Tip(f, function(tip, self)

			tip:SetItemByID(self.id)
			tip:AddLine(L["Clic droit : choisir une quantité pour cette session"], 1, 0.82, 0.36)
			tip:AddLine((L["Cette session : %d   Depuis toujours : %d"]):format(session.fish[self.id] or 0, Store().catches[self.id] or 0), 0.35, 0.85, 0.45)
		end)
		f:RegisterForClicks("RightButtonUp")
		f:SetScript("OnClick", function(self)
			if not self.id then return end
			editor.item = self.id
			editor.itemName = ns.Readable((C_Item.GetItemInfo(self.id))) or ("#" .. self.id)
			window.goal:Hide()
			editor:Show()
			quantity:SetText(tostring(session.goal and session.goal.id == self.id and session.goal.total or 20))
			quantity:SetFocus()
			quantity:HighlightText()
			GameTooltip:Hide()
		end)
		window.fish[i] = f
	end

	window.key = ns.Button(window, "", 180, function() PickKey() end)
	window.key:SetPoint("TOPLEFT", 16, -364)
	window.swap = ns.Button(window, L["Armes"], 100, Swap)
	window.swap:SetPoint("TOPRIGHT", -16, -364)
	window.toggles = {}
	for i, t in ipairs(TOGGLES) do
		local button = ns.Button(window, t.label, 66, function()
			ns.db.modules[KEY][t.option] = not ns.Opt(KEY, t.option)
			Changed()
		end)
		button:SetPoint("TOPLEFT", 16 + (i - 1) * 74, -400)
		Tip(button, function(tip)
			tip:SetText(t.label .. (ns.Opt(KEY, t.option) and L[" : activé"] or L[" : désactivé"]))
			tip:AddLine(t.tip, 1, 1, 1, true)
		end)
		window.toggles[i] = button
	end
	local foot = ns.Text(window, 11, C.dim, "CENTER")
	foot:SetPoint("BOTTOM", 0, 10)
	foot:SetText(L["Vert : activé"])

	local clock = 0
	window:SetScript("OnUpdate", function(_, elapsed)
		clock = clock + elapsed
		if clock < 0.1 then return end
		clock = 0
		local left = castAt and castAt + LINE_TIME - GetTime() or 0
		window.line.Fill(math.max(0, left) / LINE_TIME)
		if not castAt then window.tick:Hide() end
		window.line.text:SetText(castAt and (L["%s pour remonter   %d s"]):format(KeyName(), math.max(0, left)) or KeyName() .. L[" pour lancer"])
	end)
end

function Refresh()
	if not window or not window:IsShown() then return end
	local zone, zoneName = Zone()
	window.zone:SetText(zoneName)
	local rank, max, bonus = Skill()
	window.skill:SetText(rank and (L["Pêche |cffffd15c%d|r / %d"]):format(rank, max) or L["Pêche non apprise"])
	window.bonus:SetText(bonus and bonus > 0 and (L["+%d équipement et appât"]):format(bonus) or "")
	window.level.Fill(rank and max > 0 and rank / max or 0)
	window.note:SetText(not rank and "" or rank >= max and L["Au maximum : vois un maître de pêche pour continuer."]
		or (L["Encore %d points avant le palier."]):format(max - rank))

	local id, plus, count = BestLure()
	local name = id and C_Item.GetItemInfo(id)
	window.lureName:SetText(id and ("%s  +%d  x%d"):format(name or L["Appât"], plus, count) or L["Aucun appât dans tes sacs"])
	window.lure.icon.art:SetDesaturated(id == nil)
	if id then window.lure.icon.art:SetTexture((select(5, C_Item.GetItemInfoInstant(id)))) end
	local left = LureOn()
	window.lureTime:SetText(left and (L["|cff5ad973Appât posé, encore %d min|r"]):format(math.ceil(left / 60)) or L["Pas d'appât sur la canne"])

	local spent = session.start and GetTime() - session.start or 0
	local hour = session.caught >= 3 and spent >= 60 and ("%d"):format(session.caught / spent * 3600 + 0.5) or "-"
	for i, v in ipairs({ session.casts, session.caught, session.escaped, hour }) do window.stats[i]:SetText(v) end
	local wait, since = AverageWait()
	window.value:SetText(L["Valeur "] .. (session.value > 0 and C_CurrencyInfo.GetCoinTextureString(session.value) or "-")
		.. (wait and (L["     Attente %.1f s%s"]):format(wait, since) or "")
		.. (session.last and (L["     dernière %.1f s"]):format(session.last) or ""))
	window.tick:SetShown(castAt ~= nil and wait ~= nil and wait < LINE_TIME)
	if wait then window.tick:SetPoint("LEFT", (WIDTH - 32) * (1 - math.min(wait, LINE_TIME) / LINE_TIME), 0) end
	local tries = zone.caught + zone.escaped
	window.here:SetText(tries >= 5 and (L["Échappés dans cette zone : %d %%"]):format(zone.escaped / tries * 100 + 0.5) or L["Échappés dans cette zone : -"])
	local ids, names = {}, {}
	for fish in pairs(zone.fish) do table.insert(ids, fish) end
	table.sort(ids, function(a, b) return zone.fish[a] > zone.fish[b] end)
	for i = 1, math.min(3, #ids) do table.insert(names, (C_Item.GetItemInfo(ids[i])) or nil) end
	window.bites:SetText(#names > 0 and L["Ça mord ici : "] .. table.concat(names, ", ") or "")

	local goal = session.goal
	window.goal:SetShown(goal ~= nil and not window.editor:IsShown())
	if goal then
		window.goal.Label(("%s%s   %d/%d|r"):format(goal.done and "|cff5ad973" or "|cffffd100", goal.name, session.fish[goal.id], goal.total) .. Estimate(goal, zoneName))
	end
	window.empty:SetShown(#session.order == 0)
	local tracked = goal and not goal.done and goal.id
	local index = 1
	for i, f in ipairs(window.fish) do
		if i == 1 and tracked then
			f.id = tracked
		else
			if tracked and session.order[index] == tracked then index = index + 1 end
			f.id = session.order[index]
			index = index + 1
		end
		f:SetShown(f.id ~= nil)
		if f.id then
			f.icon.art:SetTexture((select(5, C_Item.GetItemInfoInstant(f.id))))
			f.count:SetText(session.fish[f.id])
		end
	end
	window.key.Label(L["Touche : "] .. KeyName())
	for i, t in ipairs(TOGGLES) do
		window.toggles[i].Label((ns.Opt(KEY, t.option) and "|cff5ad973" or "|cff8a8578") .. t.label .. "|r")
	end
end

---------------------------------------------------------------- choix de la touche
local catcher
local MODIFIERS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, LMETA = true, RMETA = true }

function PickKey()
	if InCombatLockdown() then return end
	if not catcher then
		catcher = CreateFrame("Frame", nil, UIParent)
		catcher:SetScript("OnKeyDown", function(self, key)
			if MODIFIERS[key] or InCombatLockdown() then return end
			self:EnableKeyboard(false)
			self:Hide()
			if key == "ESCAPE" then return ns.Print(L["touche inchangée."]) end
			ns.db.modules[KEY].key = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "")
				.. (IsShiftKeyDown() and "SHIFT-" or "") .. key
			ns.Print(L["touche de pêche : "] .. KeyName() .. ".")
			Changed()
		end)
	end
	ns.Print(L["appuie sur la touche à utiliser pour pêcher (Échap pour annuler)."])
	catcher:Show()
	catcher:EnableKeyboard(true)
	catcher:SetPropagateKeyboardInput(false)
end

---------------------------------------------------------------- état général
local function Update()
	if InCombatLockdown() then return end -- repris à la fin du combat
	local main = GetInventoryItemID("player", MAIN)
	local pole = IsPole(main)
	if main and not pole and not restoring then
		local mine = Mine()
		mine.main = main
		mine.off = GetInventoryItemID("player", OFF)
	end
	local want = pole and ns.Active(KEY)
	if want ~= fishing then
		fishing, castAt = want, nil
		lureClock:SetShown(want)
		if want then
			closed = false
			C_Timer.After(0.5, GearOn)
		end
	end
	if want then
		Borrow(REACH)
		if ns.Opt(KEY, "boost") then Borrow(LOUD) else GiveBack(LOUD) end
	else
		GiveBack()
		GearOff()
	end
	Bind()
	if want and ns.Opt(KEY, "window") and not closed then
		if not window then BuildWindow(); Bind() end
		window:Show()
	elseif window then
		window:Hide()
	end
	Refresh()
end

function Changed()
	if not InCombatLockdown() and fishing then
		if ns.Opt(KEY, "gear") then GearOn() else GearOff() end
	end
	if ns.Opt(KEY, "window") then closed = false end
	Update()
end

local function Later()
	if ns.Active(KEY) then C_Timer.After(0.2, Update) end
end
ns.On("PLAYER_EQUIPMENT_CHANGED", Later)
ns.On("PLAYER_REGEN_ENABLED", Later)
ns.On("PLAYER_ENTERING_WORLD", Later)
ns.On("BAG_UPDATE_DELAYED", function() if fishing then Later() end end)
ns.On("SKILL_LINES_CHANGED", function() if fishing then Refresh() end end)
local function ZoneChanged()
	if fishing then Refresh() end
end
ns.On("ZONE_CHANGED_NEW_AREA", ZoneChanged)
ns.On("ZONE_CHANGED", ZoneChanged)
ns.On("PLAYER_REGEN_DISABLED", function()
	-- Juste avant le verrouillage du combat : la touche redevient normale et les armes reviennent.
	if not fishing then return end
	ClearOverrideBindings(owner)
	castAt = nil
	if ns.Opt(KEY, "combat") and Mine().main then Weapons() end
end)

---------------------------------------------------------------- ligne, prises et poissons perdus
local function Bite()
	if not castAt then return end
	local wait = GetTime() - castAt
	if wait < 1 or wait > LINE_TIME then return end
	local s = Store()
	local zone = Zone()
	session.last, session.wait, session.bites = wait, session.wait + wait, session.bites + 1
	zone.wait, zone.bites = zone.wait + wait, zone.bites + 1
	s.wait, s.bites = s.wait + wait, s.bites + 1
end

local castZone, started
local function EndCast()
	if not started then return end
	local duration = GetTime() - started
	started = nil
	if duration <= 0 or duration > LINE_TIME + 1 then return end
	local rate = rates[castZone]
	rate.seconds = rate.seconds + duration
end

local line = CreateFrame("Frame")
line:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_START", "player")
line:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player")
line:SetScript("OnEvent", function(_, event, _, _, spell)
	if not fishing or event ~= "UNIT_SPELLCAST_CHANNEL_START" and event ~= "UNIT_SPELLCAST_CHANNEL_STOP" then return end
	spell = ns.Readable(spell)
	if not spell or C_Spell.GetSpellName(spell) ~= FISHING then return end
	if event == "UNIT_SPELLCAST_CHANNEL_START" then
		castAt = GetTime()
		started = castAt
		castZone = select(2, Zone())
		rates[castZone] = rates[castZone] or { seconds = 0, items = {} }
		session.start = session.start or castAt
		session.casts = session.casts + 1
	else
		-- Le butin arrive juste après la fin de la canalisation : on garde l'heure du lancer un instant.
		EndCast()
		local at = castAt
		C_Timer.After(0.5, function()
			if castAt == at then castAt = nil; Bind() end
		end)
	end
	Bind()
	Refresh()
end)

-- Mémoriser les emplacements avant le ramassage automatique. Une fermeture
-- avec des objets encore présents (sacs pleins) abandonne les lignes en attente.
local pending
ns.On("LOOT_READY", function()
	if not fishing or pending or not IsFishingLoot() then return end
	Bite()
	EndCast()
	castAt = nil
	local zone, name = Zone()
	pending = { zone = zone, rate = castZone == name and rates[name], seen = {} }
	for i = 1, GetNumLootItems() do
		local link = ns.Readable(GetLootSlotLink(i))
		local id = link and tonumber(link:match("item:(%d+)"))
		if id then
			local count = ns.Readable((select(3, GetLootSlotInfo(i)))) or 1
			pending[i] = { id = id, count = count }
		end
	end
	if ns.Opt(KEY, "loot") then
		for i = GetNumLootItems(), 1, -1 do LootSlot(i) end
	end
	Bind()
	Refresh()
end)

ns.On("LOOT_SLOT_CLEARED", function(slot)
	slot = ns.Readable(slot)
	local item = pending and slot and pending[slot]
	if not item then return end
	pending[slot] = nil
	local id, count = item.id, item.count
	local s, zone = Store(), pending.zone
	if not pending.collected then
		pending.collected = true
		session.caught, zone.caught = session.caught + 1, zone.caught + 1
	end
	if not session.fish[id] then table.insert(session.order, 1, id) end
	session.fish[id] = (session.fish[id] or 0) + count
	s.catches[id] = (s.catches[id] or 0) + count
	zone.fish[id] = (zone.fish[id] or 0) + count
	session.value = session.value + ((ns.Readable((select(11, C_Item.GetItemInfo(id)))) or 0) * count)
	if pending.rate then
		local items = pending.rate.items
		local sample = items[id] or { casts = 0, quantity = 0 }
		items[id] = sample
		if not pending.seen[id] then sample.casts = sample.casts + 1 end
		pending.seen[id] = true
		sample.quantity = sample.quantity + count
	end
	if session.goal and session.goal.id == id then GoalReached() end
	Refresh()
end)
ns.On("LOOT_CLOSED", function() pending = nil end)

ns.On("UI_ERROR_MESSAGE", function(_, message)
	if not fishing or ns.Readable(message) ~= ERR_FISH_ESCAPED then return end
	Bite()
	local zone = Zone()
	session.escaped, zone.escaped = session.escaped + 1, zone.escaped + 1
	Refresh()
end)

---------------------------------------------------------------- racheter des appâts
ns.On("MERCHANT_SHOW", function()
	if not ns.Active(KEY) or not ns.Opt(KEY, "restock") or IsShiftKeyDown() then return end
	local rank = Skill()
	if not rank then return end
	for _, l in ipairs(LURES) do
		for i = 1, GetMerchantNumItems() do
			if rank >= l[3] and GetMerchantItemID(i) == l[1] then
				local info = C_MerchantFrame.GetItemInfo(i)
				local need = RESTOCK - C_Item.GetItemCount(l[1])
				local unit = info and info.price / math.max(1, info.stackCount) or 0
				if need > 0 and unit > 0 and GetMoney() >= unit * need then
					BuyMerchantItem(i, need)
					ns.Print((L["%d appât(s) acheté(s) pour %s."]):format(need, C_CurrencyInfo.GetCoinTextureString(math.ceil(unit * need))))
				end
				return
			end
		end
	end
end)

---------------------------------------------------------------- reprise des réglages de Forever Angler
ns.On("PLAYER_LOGIN", function()
	local old, s, settings = ForeverAnglerDB, Store(), ns.db.modules[KEY]
	if s.imported or type(old) ~= "table" then return end
	s.imported = true
	settings.key = type(old.key) == "string" and old.key or settings.key
	for mine, theirs in pairs({ boost = "boost", lure = "autoLure", gear = "tackle", loot = "autoLoot", combat = "combatSwap" }) do
		if type(old[theirs]) == "boolean" then settings[mine] = old[theirs] end
	end
	settings.restock = (tonumber(old.restock) or 0) > 0
	s.wait, s.bites = s.wait + (tonumber(old.biteSum) or 0), s.bites + (tonumber(old.biteN) or 0)
	for id, count in pairs(old.catches or {}) do s.catches[id] = (s.catches[id] or 0) + count end
	for name, z in pairs(old.zones or {}) do
		local zone = s.zones[name] or { caught = 0, escaped = 0 }
		s.zones[name] = zone
		zone.caught, zone.escaped = zone.caught + (z.k or 0), zone.escaped + (z.e or 0)
		zone.wait, zone.bites, zone.fish = (zone.wait or 0) + (z.bs or 0), (zone.bites or 0) + (z.bn or 0), zone.fish or {}
		for id, count in pairs(z.fish or {}) do zone.fish[id] = (zone.fish[id] or 0) + count end
	end
	ns.Print(L["ta touche, tes réglages et tes prises de Forever Angler sont repris."])
end)

ns.NewModule({
	key = KEY,
	icon = "Trade_Fishing",
	art = "shaman-restoration",
	group = L["Personnage"],
	name = L["Pêche"],
	desc = L["Canne en main, une seule touche lance la ligne puis remonte le poisson. |cffffd15c/ph peche|r échange la canne et tes armes."],
	default = true,
	conflicts = { "foreverangler", "betterfishing" },
	options = {
		{ key = "window", name = L["Fenêtre de pêche quand la canne est en main"], default = true },
		{ key = "boost", name = L["Bien entendre le bouchon (musique et ambiance coupées)"], default = true },
		{ key = "lure", name = L["Mettre un appât avec la même touche"], default = true },
		{ key = "lureAlert", name = L["Prévenir 30 secondes avant la fin de l’appât"], default = true },
		{ key = "gear", name = L["Mettre ma tenue de pêche avec la canne"], default = true },
		{ key = "loot", name = L["Ramasser le butin de pêche"], default = true },
		{ key = "combat", name = L["Reprendre mes armes si on m'attaque"], default = true },
		{ key = "restock", name = L["Racheter des appâts chez les marchands (jusqu'à 10)"], default = false },
	},
	Changed = Changed,
	Enable = Later, -- à la connexion, l'équipement n'est pas toujours déjà connu
	Disable = Update,
	BuildPage = function(page, anchor)
		local pick = ns.Button(page, L["Changer la touche"], 170, PickKey)
		pick:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -10)
		local swap = ns.Button(page, L["Canne / armes"], 150, ns.FishingCommand)
		swap:SetPoint("LEFT", pick, "RIGHT", 12, 0)
	end,
})
