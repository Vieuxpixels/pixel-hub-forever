-- Équipement : note chaque objet selon ta spécialisation et le compare à ce que tu portes, pour toi et pour ton groupe.
-- Valeurs des statistiques : guides publics pour Forever recoupés (voir GearWeights.lua), selon le niveau du personnage.
local _, ns = ...
local L = ns.L
local C = ns.C
local KEY = "gear"
local GAIN = 3            -- % en dessous duquel un objet « meilleur » ne vaut pas le dérangement
local FRESH = 600         -- secondes avant de réinspecter un joueur
local ARROW = "bags-greenarrow"

---------------------------------------------------------------- ce que vaut un point de chaque statistique
-- Les poids sont dans GearWeights.lua (médiane de quatre sources publiques sur Forever, par palier de niveau).
-- str agi sta int spi ; ap / rap / fap : puissance d'attaque (mêlée, distance, féline) ; sp : sorts et soins ; sd : dégâts des sorts ; heal : soins ;
-- mp5 ; arm : armure ; def / block : défense, valeur de blocage ; dps, odps, rdps : arme principale, secondaire, à distance ;
-- crit hit haste exp dodge parry blockr : en score, comme le jeu les transmet.
-- Dans l'ordre des arbres du jeu. role : à défaut de talents lisibles. usual : la spécialisation supposée sans aucun point.
local SPECS = {
	WARRIOR = { { L["Armes"], "arms" }, { L["Fureur"], "fury" }, { "Protection", "protection", "TANK" }, usual = 1 },
	PALADIN = { { L["Sacré"], "holy", "HEALER" }, { "Protection", "protection", "TANK" }, { L["Vindicte"], "retribution" }, usual = 3 },
	HUNTER = { { L["Maîtrise des bêtes"], "beastmastery" }, { L["Précision"], "marksmanship" }, { L["Survie"], "survival" }, usual = 1 },
	ROGUE = { { L["Assassinat"], "assassination" }, { "Combat", "combat" }, { L["Finesse"], "subtlety" }, usual = 2 },
	PRIEST = { { "Discipline", "discipline", "HEALER" }, { L["Sacré"], "holy", "HEALER" }, { L["Ombre"], "shadow" }, usual = 3 },
	SHAMAN = { { L["Élémentaire"], "elemental" }, { L["Amélioration"], "enhancement" }, { L["Restauration"], "restoration", "HEALER" }, usual = 2 },
	MAGE = { { L["Arcanes"], "arcane" }, { L["Feu"], "fire" }, { L["Givre"], "frost" }, usual = 3 },
	WARLOCK = { { "Affliction", "affliction" }, { L["Démonologie"], "demonology" }, { "Destruction", "destruction" }, usual = 1 },
	DRUID = { { L["Équilibre"], "balance" }, { L["Farouche"], "feral", "TANK" }, { L["Restauration"], "restoration", "HEALER" }, usual = 2 },
}

local tuned = {}
local function Weights(who)
	local level = who.level or 60
	local step = level >= 60 and 7 or math.max(1, math.min(6, math.ceil(level / 10)))
	local key = who.class .. "/" .. SPECS[who.class][who.spec][2]
	if tuned[key .. step] then return tuned[key .. step] end
	local w = {}
	for stat, list in pairs(ns.GearWeights[key]) do
		local n = 0
		for value in list:gmatch("%S+") do
			n = n + 1
			if n == step then w[stat] = tonumber(value) end
		end
	end
	w.fap = w.ap
	tuned[key .. step] = w
	return w
end
-- Noms du jeu -> les nôtres.
local STATS = {
	ITEM_MOD_STRENGTH_SHORT = "str", ITEM_MOD_AGILITY_SHORT = "agi", ITEM_MOD_STAMINA_SHORT = "sta", ITEM_MOD_INTELLECT_SHORT = "int",
	ITEM_MOD_SPIRIT_SHORT = "spi", ITEM_MOD_ATTACK_POWER_SHORT = "ap", ITEM_MOD_RANGED_ATTACK_POWER_SHORT = "rap",
	ITEM_MOD_FERAL_ATTACK_POWER_SHORT = "fap", ITEM_MOD_SPELL_POWER_SHORT = "sp", ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = "sd",
	ITEM_MOD_SPELL_HEALING_DONE_SHORT = "heal", ITEM_MOD_MANA_REGENERATION_SHORT = "mp5", ITEM_MOD_POWER_REGEN0_SHORT = "mp5",
	RESISTANCE0_NAME = "arm", ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = "def", ITEM_MOD_BLOCK_VALUE_SHORT = "block",
	ITEM_MOD_DAMAGE_PER_SECOND_SHORT = "dps", ITEM_MOD_CRIT_RATING_SHORT = "crit", ITEM_MOD_HIT_RATING_SHORT = "hit",
	ITEM_MOD_CRIT_MELEE_RATING_SHORT = "crit", ITEM_MOD_HIT_MELEE_RATING_SHORT = "hit", ITEM_MOD_CRIT_SPELL_RATING_SHORT = "crit", ITEM_MOD_HIT_SPELL_RATING_SHORT = "hit",
	ITEM_MOD_EXPERTISE_RATING_SHORT = "exp", ITEM_MOD_HASTE_RATING_SHORT = "haste", ITEM_MOD_DODGE_RATING_SHORT = "dodge", ITEM_MOD_PARRY_RATING_SHORT = "parry", ITEM_MOD_BLOCK_RATING_SHORT = "blockr",
}
-- Types d'armes et d'armures par classe (sous-classes du jeu). heavy : l'armure apprise au niveau 40.
local USES = {
	WARRIOR = { armor = 3, heavy = 4, shield = true, weapons = "0 1 2 3 4 5 6 7 8 10 13 15 16 18" },
	PALADIN = { armor = 3, heavy = 4, shield = true, relic = 7, weapons = "0 1 4 5 6 7 8" },
	HUNTER = { armor = 2, heavy = 3, weapons = "0 1 2 3 6 7 8 10 13 15 16 18" },
	ROGUE = { armor = 2, weapons = "2 3 4 7 13 15 16 18" },
	PRIEST = { armor = 1, weapons = "4 10 15 19" },
	SHAMAN = { armor = 2, heavy = 3, shield = true, relic = 9, weapons = "0 1 4 5 10 13 15" },
	MAGE = { armor = 1, weapons = "7 10 15 19" }, WARLOCK = { armor = 1, weapons = "7 10 15 19" },
	DRUID = { armor = 2, relic = 8, weapons = "4 5 10 13 15" },
}
local SLOTS = {
	INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 },
	INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 },
	INVTYPE_CLOAK = { 15 }, INVTYPE_WEAPON = { 16, 17 }, INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_WEAPONOFFHAND = { 17 },
	INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 }, INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 },
}

---------------------------------------------------------------- notes
-- who = { class, spec, level, gear = { [emplacement] = lien }, dual }
local function Uses(who, class, sub, place)
	local can = USES[who.class]
	if not can then return false end
	if class == 2 then return (" " .. can.weapons .. " "):find(" " .. sub .. " ", 1, true) ~= nil end
	if class ~= 4 then return false end
	if sub == 6 then return can.shield == true end
	if sub >= 7 then return can.relic == sub end
	if place == "INVTYPE_CLOAK" then return true end
	return sub <= (who.level >= 40 and can.heavy or can.armor)
end

-- Points de score pour 1 % (WoWSims Forever). Le jeu affiche des pour cent mais transmet des scores.
local RATING = { crit = 14, hit = 10, haste = 10, exp = 10, dodge = 12, parry = 15, blockr = 5 }

-- « Équipé : augmente vos chances d'infliger un coup critique de 1% » : le texte affiché fait foi, il n'est pas toujours dans les statistiques.
-- Ces mots suivent la langue du jeu, pas celle choisie pour Pixel-Hub.
local FR = ns.client == "fr"
-- Le jeu français écrit « Equipé : », sans accent : on part de son propre texte.
local ON_EQUIP = (ITEM_SPELL_TRIGGER_ONEQUIP or (FR and "Equipé" or "Equip")):lower():gsub("[%s\194\160:]+$", "")
local LINES = FR and { { "critique", "crit" }, { "toucher", "hit" }, { "expertise", "exp" }, { "hâte", "haste" }, { "esquive", "dodge" }, { "parade", "parry" }, { "parer", "parry" }, { "bloquer", "blockr" } }
	or { { "critical", "crit" }, { "hit", "hit" }, { "expertise", "exp" }, { "haste", "haste" }, { "dodge", "dodge" }, { "parry", "parry" }, { "block", "blockr" } }
local function FromText(link)
	local out = {}
	local tip = C_TooltipInfo and C_TooltipInfo.GetHyperlink and C_TooltipInfo.GetHyperlink(link)
	for _, line in ipairs(tip and tip.lines or {}) do
		local text = ns.Readable(line.leftText)
		text = type(text) == "string" and text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):lower()
		-- Seulement les effets permanents : ni « Utiliser », ni bonus temporaire, ni bonus d'ensemble.
		if text and (text:sub(1, #ON_EQUIP) == ON_EQUIP or text:find("^%+")) and not text:find(" sec") then
			local digits = text:match("(%d+[.,]?%d*)%s*%%") or text:match("(%d+[.,]?%d*)\194\160%%")
			local amount = digits and tonumber((digits:gsub(",", ".")))
			for _, l in ipairs(amount and LINES or {}) do
				if text:find(l[1], 1, true) then
					out[l[2]] = (out[l[2]] or 0) + amount * RATING[l[2]]
					break
				end
			end
		end
	end
	return out
end

local notes = {} -- lien .. classe .. spé .. main -> note
local function Score(link, who, off)
	if not link then return 0 end
	local key = link .. "|" .. who.class .. who.spec .. "/" .. (who.level or 60) .. (off and "o" or "")
	if notes[key] then return notes[key] end
	local stats = C_Item.GetItemStats(link)
	if type(stats) ~= "table" then return nil end -- pas encore chargé par le jeu
	local _, _, _, place = C_Item.GetItemInfoInstant(link)
	local weights, total, shown = Weights(who), 0, FromText(link)
	local far = place == "INVTYPE_RANGED" or place == "INVTYPE_RANGEDRIGHT" or place == "INVTYPE_THROWN"
	for name, amount in pairs(stats) do
		local stat = STATS[name]
		amount = ns.Readable(amount)
		if stat and amount then
			if shown[stat] then amount = 0 end -- compté juste après, d'après le texte
			total = total + amount * (weights[stat == "dps" and (far and "rdps" or off and "odps") or stat] or 0)
		end
	end
	for stat, amount in pairs(shown) do total = total + amount * (weights[stat] or 0) end
	notes[key] = total
	return total
end

local function Place(link)
	if not link then return end
	local _, _, _, place, _, class, sub = C_Item.GetItemInfoInstant(link)
	return place, class, sub
end

-- Compare un objet à ce que porte « who ». Renvoie { slot, percent, gain, empty } ; nil si la question n'a pas de sens
-- (objet inutilisable, deux façons de tenir ses armes) ou si le jeu n'a pas encore chargé les objets.
local function Compare(link, who)
	local place, class, sub = Place(link)
	local slots = SLOTS[place or ""]
	if not slots or not SPECS[who.class] or not Uses(who, class, sub, place) then return end
	local main, other = who.gear[16], who.gear[17]
	local mainPlace, mainClass, mainSub = Place(main)
	local hands = slots[1] == 16 or slots[1] == 17
	if hands and mainClass == 2 and mainSub == 20 then return end -- canne à pêche en main
	local both = mainPlace == "INVTYPE_2HWEAPON"
	if place == "INVTYPE_2HWEAPON" then
		local new, a, b = Score(link, who), Score(main, who), Score(other, who, true)
		if not new or not a or not b then return end
		return { slot = 16, gain = new - a - b, old = a + b, empty = main == nil and other == nil }
	end
	if both and slots[1] == 17 then return end -- main gauche contre arme à deux mains : pas comparable seule
	local best
	for _, slot in ipairs(slots) do
		local off = slot == 17
		if not (off and class == 2 and (not who.dual or both)) then
			local new, old = Score(link, who, off), Score(who.gear[slot], who, off)
			if not new or not old then return end
			if not best or new - old > best.gain then best = { slot = slot, gain = new - old, old = old, empty = who.gear[slot] == nil } end
		end
	end
	return best
end

local function Judge(link, who)
	local r = Compare(link, who)
	if not r then return end
	r.percent = r.old > 0 and r.gain / r.old * 100 or (r.gain > 0 and 100 or 0)
	r.better = r.gain > 0 and (r.empty or r.percent >= GAIN)
	return r
end

-- « +12 % », « -8 % », « = » ou « vide » (rien à cet emplacement), en couleur.
local function Label(r)
	if r.empty and r.gain > 0 then return L["|cff5ad973emplacement vide|r"] end
	if math.abs(r.percent) < 1 then return L["|cffb8b2a6pareil|r"] end
	return (L["%s%+d %%|r"]):format(r.percent > 0 and "|cff5ad973" or "|cffff6a50", math.max(-100, math.min(999, r.percent)))
end

---------------------------------------------------------------- spécialisation
-- Le jeu range les trois arbres dans un seul : on lit les points dépensés dans chacun.
local function TalentSpec(config)
	if not config then return end
	local info = C_Traits.GetConfigInfo(config)
	local tree = info and info.treeIDs and info.treeIDs[1]
	local groups = tree and C_Traits.GetGroupDisplayInfoByTreeID(tree)
	if not groups or #groups == 0 then return end
	table.sort(groups, function(a, b) return a.orderIndex < b.orderIndex end)
	local ids, best, most = {}, nil, 0
	for i, g in ipairs(groups) do ids[i] = g.groupID end
	for _, g in ipairs(C_Traits.GetGroupCurrencyInfo(config, ids) or {}) do
		local spent = g.currencyInfos and g.currencyInfos[1] and ns.Readable(g.currencyInfos[1].spent) or 0
		for i, id in ipairs(ids) do
			if id == g.traitNodeGroupID and spent > most then best, most = i, spent end
		end
	end
	return best
end

local function Safe(fn, ...)
	local ok, value = pcall(fn, ...)
	return ok and value or nil
end

local me = { gear = {} }
local function Chosen()
	ns.db.gear = ns.db.gear or {}
	return ns.db.gear
end

local function MyKey()
	local first, surname = UnitNameUnmodified("player")
	return (ns.Readable(first) or "?") .. " " .. (ns.Readable(surname) or "")
end

local function ReadMe()
	local _, class = UnitClass("player")
	me.class, me.level = class, UnitLevel("player")
	local talent = Safe(function() return TalentSpec(C_ClassTalents.GetActiveConfigID()) end)
	me.auto = talent == nil
	me.spec = Chosen()[MyKey()] or talent or SPECS[class].usual
	if not SPECS[class][me.spec] then me.spec = SPECS[class].usual end
	me.dual = CanDualWield() and true or false
	for slot = 1, 18 do me.gear[slot] = ns.Readable(GetInventoryItemLink("player", slot)) end
	return me
end

---------------------------------------------------------------- groupe : inspection
local others = {}     -- nom -> { class, spec, level, gear, at }
local asked           -- { unit, name, at }

local function NameOf(unit)
	local first, surname = UnitNameUnmodified(unit)
	first, surname = ns.Readable(first), ns.Readable(surname)
	if first then return surname and surname ~= "" and first .. " " .. surname or first end
end

local function GuessSpec(unit, class)
	local talent = Safe(function() return TalentSpec(Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID) end)
	if talent then return talent end
	local role = ns.Readable(UnitGroupRolesAssigned(unit))
	for i, spec in ipairs(SPECS[class]) do
		if role and spec[3] == role then return i end
	end
	return SPECS[class].usual
end

local function ReadGear(unit, name)
	local _, class = UnitClass(unit)
	class = ns.Readable(class)
	if not class or not SPECS[class] then return end
	local level = ns.Readable(UnitLevel(unit)) or me.level or 1
	local who = { class = class, level = level, gear = {}, at = GetTime(), spec = GuessSpec(unit, class),
		dual = class == "ROGUE" or level >= 20 and (class == "WARRIOR" or class == "HUNTER") }
	local count = 0
	for slot = 1, 18 do
		who.gear[slot] = ns.Readable(GetInventoryItemLink(unit, slot))
		if who.gear[slot] then count = count + 1 end
	end
	if count > 0 then others[name] = who end
end

ns.On("INSPECT_READY", function()
	if not asked or not ns.Active(KEY) then return end
	local a = asked
	asked = nil
	if NameOf(a.unit) ~= a.name then return end
	ReadGear(a.unit, a.name)
	-- Certains objets arrivent un peu après la réponse : on relit une fois, puis on libère l'inspection.
	C_Timer.After(1, function()
		if NameOf(a.unit) == a.name then ReadGear(a.unit, a.name) end
		if not (InspectFrame and InspectFrame:IsShown()) and not asked then ClearInspectPlayer() end
		if ns.LootChanged then ns.LootChanged() end
	end)
end)

-- Un joueur à la fois, hors combat, à portée, et jamais pendant que tu inspectes quelqu'un.
local function InspectNext()
	if not ns.Opt(KEY, "group") or InCombatLockdown() or InspectFrame and InspectFrame:IsShown() then return end
	if asked and GetTime() - asked.at < 8 then return end
	asked = nil
	local raid, best, oldest = IsInRaid(), nil, nil
	for i = 1, GetNumGroupMembers() or 0 do
		local unit = (raid and "raid" or "party") .. i
		local name = UnitExists(unit) and not UnitIsUnit(unit, "player") and NameOf(unit)
		local at = name and (others[name] and others[name].at or 0)
		-- « tried » évite de rester bloqué sur un joueur qui ne répond pas.
		if name and (at == 0 or GetTime() - at > FRESH) and (others["?" .. name] or 0) < GetTime() - 30 and CanInspect(unit) then
			if not best or at < oldest then best, oldest = unit, at end
		end
	end
	if best then
		asked = { unit = best, name = NameOf(best), at = GetTime() }
		others["?" .. asked.name] = GetTime()
		NotifyInspect(best)
	end
end

-- Pour le module Butin : l'intérêt d'un objet pour un joueur du groupe, déjà mis en forme, ou nil.
function ns.GearLabel(link, name, isMe)
	if not ns.Active(KEY) or not link then return end
	local who = isMe and me or others[name]
	if not who or not who.class then return end
	local r = Judge(link, who)
	return r and Label(r), r
end

-- Pour l'hôtel des ventes et « Mes prochains objets ».
function ns.GearJudge(link) return ns.Active(KEY) and link and me.class and Judge(link, me) or nil end
function ns.GearCan(id)
	local place, class, sub = Place(id)
	return me.class and SLOTS[place or ""] and Uses(me, class, sub, place) and true or false
end
function ns.GearSpec() return me.class and SPECS[me.class][me.spec][1] end

---------------------------------------------------------------- infobulle
local function OnTooltip(tooltip)
	if not ns.Active(KEY) or not ns.Opt(KEY, "tip") or tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip or not me.class then return end
	local _, link = TooltipUtil.GetDisplayedItem(tooltip)
	link = ns.Readable(link)
	if type(link) ~= "string" then return end
	for slot = 1, 18 do if me.gear[slot] == link then return end end -- tu le portes déjà
	local r = Judge(link, me)
	if not r then return end
	local need = select(5, C_Item.GetItemInfo(link)) or 0
	local text = (r.empty and r.gain > 0 or math.abs(r.percent) < 1) and L["Pour toi : "] or r.percent > 0 and L["Mieux que le tien : "] or L["Moins bien que le tien : "]
	tooltip:AddDoubleLine(text .. Label(r) .. (need > me.level and L["  |cffffd84d(au niveau "] .. need .. ")|r" or ""),
		SPECS[me.class][me.spec][1], 0.93, 0.91, 0.86, 0.62, 0.60, 0.56)
end

---------------------------------------------------------------- sacs : flèches et meilleur objet
local arrows = setmetatable({}, { __mode = "k" }) -- bouton de sac -> flèche

local function Wearable(link)
	local need = select(5, C_Item.GetItemInfo(link))
	return need ~= nil and need <= me.level and C_PlayerInfo.CanUseItem(tonumber(link:match("item:(%d+)")) or 0)
end

local function Mark(frame)
	local on = ns.Active(KEY) and ns.Opt(KEY, "arrow") and me.class
	for _, button in frame:EnumerateValidItems() do
		local info = on and C_Container.GetContainerItemInfo(button:GetBagID(), button:GetID())
		local link = info and ns.Readable(info.hyperlink)
		local r = link and Wearable(link) and Judge(link, me)
		local arrow = arrows[button]
		if r and r.better and not arrow then
			arrow = button:CreateTexture(nil, "OVERLAY", nil, 6)
			arrow:SetAtlas(ARROW)
			arrow:SetSize(16, 17)
			arrow:SetPoint("BOTTOMLEFT", 1, 1)
			arrows[button] = arrow
		end
		if arrow then arrow:SetShown(r and r.better or false) end
	end
end

local function BagFrames()
	local list = {}
	if ContainerFrameCombinedBags then table.insert(list, ContainerFrameCombinedBags) end
	for i = 1, 13 do if _G["ContainerFrame" .. i] then table.insert(list, _G["ContainerFrame" .. i]) end end
	return list
end

ns.BagFrames = BagFrames

local function MarkAll()
	for _, frame in ipairs(BagFrames()) do if frame:IsShown() then Mark(frame) end end
end

local skipped = {} -- « plus tard » : jusqu'à la fin de la session

-- Le meilleur gain disponible dans tes sacs.
local function BestInBags()
	local best
	for bag = 0, 4 do
		for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			local link = info and ns.Readable(info.hyperlink)
			if link and not skipped[link] and C_Item.IsEquippableItem(link) and Wearable(link) then
				local r = Judge(link, me)
				if r and r.better and (not best or r.gain > best.r.gain) then
					best = { link = link, bag = bag, place = slot, r = r, icon = info.iconFileID,
						-- 2 : se lie quand on l'équipe. Un objet ordinaire (0) ne se lie jamais.
						binds = info.isBound ~= true and select(14, C_Item.GetItemInfo(link)) == 2 }
				end
			end
		end
	end
	return best
end

local card
local function Equip(found)
	if InCombatLockdown() then return ns.Print(L["impossible de changer d'équipement en combat."]) end
	-- L'objet peut avoir bougé : on ne met que celui qui a été proposé. Le jeu demande lui-même ton accord s'il se lie.
	C_Item.EquipItemByName(found.link, found.r.slot)
end

local function BuildCard()
	card = CreateFrame("Frame", nil, UIParent)
	card:Hide()
	card:SetSize(330, 84)
	card:SetFrameStrata("MEDIUM")
	ns.Movable(card, "gear", "TOP", 0, -150, L["Équipement"])
	ns.Skin(card, false, 0.94)
	card.icon = ns.Icon(card, 40, "INV_Misc_QuestionMark")
	card.icon:SetPoint("TOPLEFT", 10, -10)
	card.title = ns.Text(card, 12, C.dim)
	card.title:SetPoint("TOPLEFT", 60, -10)
	card.name = ns.Text(card, 14)
	card.name:SetPoint("TOPLEFT", 60, -27)
	card.name:SetWidth(258)
	card.name:SetWordWrap(false)
	card.wear = ns.Button(card, L["Équiper"], 110, function()
		Equip(card.found)
		card:Hide()
	end)
	card.wear:SetPoint("BOTTOMLEFT", 60, 8)
	ns.Button(card, L["Plus tard"], 100, function()
		skipped[card.found.link] = true
		card:Hide()
	end):SetPoint("LEFT", card.wear, "RIGHT", 8, 0)
	card:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		GameTooltip:SetHyperlink(self.found.link)
		GameTooltip:Show()
	end)
	card:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function Offer(found)
	if not card then BuildCard() end
	card.found = found
	local name, _, quality = C_Item.GetItemInfo(found.link)
	local color = ITEM_QUALITY_COLORS[quality or 1]
	card.icon.art:SetTexture(found.icon or C_Item.GetItemIconByID(found.link))
	card.title:SetText(found.r.empty and L["|cff5ad973Tu n'as rien à cet emplacement|r"] or L["Mieux que le tien : "] .. Label(found.r))
	card.name:SetText((color and color.hex or "|cffffffff") .. (name or L["Objet"]) .. "|r" .. (found.binds and L["  |cffffd84d(se liera)|r"] or ""))
	card:Show()
end

local seen, looked = {}, false -- objets déjà annoncés : un son par objet et par session, rien à la connexion
local worn = {} -- objets déjà mis d'office : jamais deux fois, pour ne pas se battre avec toi ou un autre addon
local function Consider(asked_)
	if InCombatLockdown() or UnitIsDeadOrGhost("player") then return end
	local found = BestInBags()
	local fresh = found and not seen[found.link] and looked
	looked = true
	if found then seen[found.link] = true end
	if found and ns.Opt(KEY, "auto") and not found.binds and not worn[found.link] then
		worn[found.link] = true
		Equip(found)
		ns.Print((L["%s équipé (%s)."]):format(found.link, Label(found.r)))
		return
	end
	if found and (ns.Opt(KEY, "popup") or asked_) then
		if fresh and not asked_ then ns.Play("offer", (select(3, C_Item.GetItemInfo(found.link)))) end
		return Offer(found)
	end
	if card then card:Hide() end
	if asked_ then ns.Print(L["rien de mieux dans tes sacs que ce que tu portes."]) end
end

---------------------------------------------------------------- son
-- Carte, clic dans le sac ou équipement automatique : tout passe par ici.
local cheered = 0
ns.On("PLAYER_EQUIPMENT_CHANGED", function(slot)
	if not ns.Active(KEY) or not me.class or not slot or slot > 18 then return end
	local old, new = me.gear[slot], ns.Readable(GetInventoryItemLink("player", slot))
	if new == old then return end
	local better = false
	if new and slot >= 11 and slot <= 14 then -- bagues et bijoux : l'emplacement exact, pas le plus faible des deux
		local a, b = Score(new, me), Score(old, me)
		better = a ~= nil and b ~= nil and a > b
	elseif new then
		local r = Judge(new, me)
		better = r ~= nil and r.gain > 0
	end
	me.gear[slot] = new
	if better and GetTime() - cheered > 1 then
		cheered = GetTime()
		ns.Play("gear", (select(3, C_Item.GetItemInfo(new))))
	end
end)

---------------------------------------------------------------- mise à jour
local pending = false
local function Later()
	if pending or not ns.Active(KEY) then return end
	pending = true
	C_Timer.After(0.4, function()
		pending = false
		if not ns.Active(KEY) then return end
		ReadMe()
		MarkAll()
		Consider()
		if ns.LootChanged then ns.LootChanged() end
	end)
end
ns.On("PLAYER_ENTERING_WORLD", Later)
ns.On("PLAYER_EQUIPMENT_CHANGED", Later)
ns.On("BAG_UPDATE_DELAYED", Later)
ns.On("PLAYER_LEVEL_UP", Later)
ns.On("PLAYER_REGEN_ENABLED", Later)
ns.On("TRAIT_CONFIG_UPDATED", Later)
ns.On("PLAYER_REGEN_DISABLED", function() if card then card:Hide() end end)

ns.On("PLAYER_LOGIN", function()
	TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, OnTooltip)
	for _, frame in ipairs(BagFrames()) do hooksecurefunc(frame, "UpdateItems", Mark) end
end)

function ns.GearCommand()
	if not ns.Active(KEY) then return ns.Print(L["le module Équipement n'est pas actif."]) end
	wipe(skipped)
	ReadMe()
	Consider(true)
end

local ticker
ns.NewModule({
	key = KEY,
	icon = "INV_Chest_Plate06",
	art = "warrior-protection",
	group = L["Personnage"],
	name = L["Équipement"],
	desc = L["Compare chaque objet à ce que tu portes, selon ta spécialisation : infobulles, flèches dans les sacs, et intérêt pour chaque joueur du groupe dans Butin. |cffffd15c/ph objets|r montre tes prochaines améliorations et où les trouver, |cffffd15c/ph stuff|r vérifie tes sacs."],
	default = true,
	options = {
		{ key = "tip", name = L["Comparaison dans les infobulles"], default = true },
		{ key = "arrow", name = L["Flèche verte sur les objets meilleurs, dans les sacs"], default = true },
		{ key = "popup", name = L["Me proposer d'équiper un objet meilleur"], default = true },
		{ key = "group", name = L["Évaluer aussi l'équipement du groupe pour les jets"], default = true },
		{ key = "auto", name = L["Équiper tout seul, hors combat, sauf ce qui se lierait"], default = false },
	},
	Changed = function() MarkAll(); Later() end,
	Enable = function()
		ticker = C_Timer.NewTicker(2.5, InspectNext)
		Later()
	end,
	Disable = function()
		ticker:Cancel()
		ns.UpgradesHide()
		if card then card:Hide() end
		MarkAll()
	end,
	BuildPage = function(page, anchor, width)
		ReadMe()
		local label = ns.Text(page, 13)
		label:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -10)
		local buttons = {}
		local function Show()
			local choice = Chosen()[MyKey()]
			label:SetText(L["Ta spécialisation : |cffffd15c"] .. SPECS[me.class][me.spec][1] .. "|r" .. (choice and L[" (choisie par toi)"] or me.auto and L[" (supposée : aucun talent)"] or L[" (d'après tes talents)"]))
			for i, b in pairs(buttons) do b:SetAlpha((choice or 0) == i and 1 or 0.6) end
		end
		local w = (width - 24) / 4
		for i = 0, 3 do
			local b = ns.Button(page, i == 0 and L["Automatique"] or SPECS[me.class][i][1], w, function()
				Chosen()[MyKey()] = i > 0 and i or nil
				ReadMe()
				Show()
				Later()
			end)
			b:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", i * (w + 8), -34)
			buttons[i] = b
		end
		Show()
		ns.Button(page, L["Vérifier mes sacs"], 150, ns.GearCommand):SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", width - 150, -2)
		local sound = ns.Button(page, L["Choisir le son"], 150, function() ns.ShowSounds("gear") end)
		sound:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -74)
		ns.Button(page, L["Mes prochains objets"], 190, function() ns.UpgradesCommand() end):SetPoint("LEFT", sound, "RIGHT", 10, 0)
	end,
})
