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
-- str agi sta int spi ; ap / rap / fap : puissance d'attaque (mêlée, distance, formes de druide) ; sp : sorts et soins ; sd : dégâts des sorts ; heal : soins ;
-- holy fire nature frost shadow arcane : dégâts d'une école ; critm crits critr, hitm hits hitr : en mêlée, avec les sorts, à distance ;
-- mp5 ; arm : armure ; def / block : défense, valeur de blocage ; dps, odps, rdps : arme principale, secondaire, à distance ;
-- crit hit haste exp dodge parry blockr : en score, comme le jeu les transmet.
-- Dans l'ordre des arbres du jeu, puis l'ours du druide : même arbre que le félin, mais pas les mêmes statistiques. role : à défaut de talents lisibles. usual : la spécialisation supposée sans aucun point.
local SPECS = {
	WARRIOR = { { L["Armes"], "arms" }, { L["Fureur"], "fury" }, { "Protection", "protection", "TANK" }, usual = 1 },
	PALADIN = { { L["Sacré"], "holy", "HEALER" }, { "Protection", "protection", "TANK" }, { L["Vindicte"], "retribution" }, usual = 3 },
	HUNTER = { { L["Maîtrise des bêtes"], "beastmastery" }, { L["Précision"], "marksmanship" }, { L["Survie"], "survival" }, usual = 1 },
	ROGUE = { { L["Assassinat"], "assassination" }, { "Combat", "combat" }, { L["Finesse"], "subtlety" }, usual = 2 },
	PRIEST = { { "Discipline", "discipline", "HEALER" }, { L["Sacré"], "holy", "HEALER" }, { L["Ombre"], "shadow" }, usual = 3 },
	SHAMAN = { { L["Élémentaire"], "elemental" }, { L["Amélioration"], "enhancement" }, { L["Restauration"], "restoration", "HEALER" }, usual = 2 },
	MAGE = { { L["Arcanes"], "arcane" }, { L["Feu"], "fire" }, { L["Givre"], "frost" }, usual = 3 },
	WARLOCK = { { "Affliction", "affliction" }, { L["Démonologie"], "demonology" }, { "Destruction", "destruction" }, usual = 1 },
	DRUID = { { L["Équilibre"], "balance" }, { L["Farouche (dégâts)"], "feral" }, { L["Restauration"], "restoration", "HEALER" }, { L["Farouche (tank)"], "bear", "TANK" }, usual = 2 },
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
	ITEM_MOD_CRIT_MELEE_RATING_SHORT = "critm", ITEM_MOD_HIT_MELEE_RATING_SHORT = "hitm", ITEM_MOD_CRIT_SPELL_RATING_SHORT = "crits", ITEM_MOD_HIT_SPELL_RATING_SHORT = "hits",
	ITEM_MOD_CRIT_RANGED_RATING_SHORT = "critr", ITEM_MOD_HIT_RANGED_RATING_SHORT = "hitr",
	ITEM_MOD_HOLY_DAMAGE_DONE_SHORT = "holy", ITEM_MOD_FIRE_DAMAGE_DONE_SHORT = "fire", ITEM_MOD_NATURE_DAMAGE_DONE_SHORT = "nature",
	ITEM_MOD_FROST_DAMAGE_DONE_SHORT = "frost", ITEM_MOD_SHADOW_DAMAGE_DONE_SHORT = "shadow", ITEM_MOD_ARCANE_DAMAGE_DONE_SHORT = "arcane",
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

-- Statistiques qui ne servent pas à tout le monde. Les écoles de magie comptent comme des dégâts des sorts, pour la spécialisation qui s'en sert.
local FIGHTS = { WARRIOR = true, ROGUE = true, HUNTER = true, ["PALADIN/protection"] = true, ["PALADIN/retribution"] = true, ["SHAMAN/enhancement"] = true, ["DRUID/feral"] = true, ["DRUID/bear"] = true }
local SCHOOLS = { holy = {}, fire = {}, nature = {}, frost = {}, shadow = {}, arcane = {} }
for spec, list in pairs({ ["PRIEST/shadow"] = "shadow", ["WARLOCK/affliction"] = "shadow", ["WARLOCK/demonology"] = "shadow", ["WARLOCK/destruction"] = "shadow fire", ["MAGE/arcane"] = "arcane", ["MAGE/fire"] = "fire",
	["MAGE/frost"] = "frost", ["DRUID/balance"] = "nature arcane", ["SHAMAN/elemental"] = "nature", ["SHAMAN/enhancement"] = "nature", ["PALADIN/retribution"] = "holy", ["PALADIN/protection"] = "holy" }) do
	for school in list:gmatch("%a+") do SCHOOLS[school][spec] = true end
end

-- Ce que devient une statistique pour ce personnage : son nom dans les poids, deux noms pour la puissance des sorts, rien si elle ne lui sert pas.
local function Useful(stat, who)
	local spec = who.class .. "/" .. SPECS[who.class][who.spec][2]
	if stat == "sp" then return "sd", "heal" end
	if SCHOOLS[stat] then return SCHOOLS[stat][spec] and stat or nil end
	if stat == "fap" then return (spec == "DRUID/feral" or spec == "DRUID/bear") and "ap" or nil end
	local base, how = stat:match("^(crit)([msr])$")
	if not base then base, how = stat:match("^(hit)([msr])$") end
	if not base then return stat end
	local fights = FIGHTS[who.class] or FIGHTS[spec]
	if how == "m" and fights or how == "s" and not fights or how == "r" and who.class == "HUNTER" then return base end
end

-- La valeur d'un lot de statistiques. Dégâts et soins ensemble valent de la puissance des sorts.
local function Worth(stats, who, weights)
	local total, damage, heal = 0, stats.sd or 0, stats.heal or 0
	local both = damage > 0 and heal > 0 and math.min(damage, heal) or 0
	for stat, amount in pairs(stats) do
		if stat == "sd" or stat == "heal" then amount = amount - both end
		total = total + amount * (weights[SCHOOLS[stat] and "sd" or stat] or 0)
	end
	return total + both * (weights.sp or 0)
end

local late -- vrai si la dernière comparaison s'est faite sans tous les textes : le jeu les envoie un peu après
local notes = {} -- lien .. classe .. spé .. main -> note
local function Score(link, who, off)
	if not link then return 0 end
	local key = link .. "|" .. who.class .. who.spec .. "/" .. (who.level or 60) .. (off and "o" or "")
	if notes[key] then return notes[key] end
	local given = C_Item.GetItemStats(link)
	if type(given) ~= "table" then return nil end -- pas encore chargé par le jeu
	local _, _, _, place = C_Item.GetItemInfoInstant(link)
	local far = place == "INVTYPE_RANGED" or place == "INVTYPE_RANGEDRIGHT" or place == "INVTYPE_THROWN"
	local stats, shown, seen = {}, {}, {}
	for name, amount in pairs(given) do
		local stat = STATS[name]
		amount = ns.Readable(amount)
		if stat and amount then
			if stat == "dps" then stat = far and "rdps" or off and "odps" or stat end
			for _, use in pairs({ Useful(stat, who) }) do stats[use] = (stats[use] or 0) + amount end
		end
	end
	-- Les effets « Équipé : » s'ajoutent, sauf si la ligne affichée est une statistique que le jeu vient déjà de donner.
	local lines, partial = ns.GearText(link)
	for _, line in ipairs(lines) do
		for _, use in pairs({ Useful(line[1], who) }) do
			shown[use] = (shown[use] or 0) + line[2]
			seen[use] = seen[use] or line[3] or math.abs((stats[use] or 0) - line[2]) < 0.5
		end
	end
	for use, amount in pairs(shown) do stats[use] = seen[use] and amount or (stats[use] or 0) + amount end
	local total = Worth(stats, who, Weights(who))
	if partial then late = true else notes[key] = total end
	return total
end

---------------------------------------------------------------- un objet fait pour ce rôle, ou pas
-- Ce que « coûte » un point de chaque statistique sur un objet : 1 pour les caractéristiques et les scores, le reste à proportion.
local COST = { ap = 0.5, rap = 0.5, fap = 0.5, sp = 0.86, sd = 0.86, heal = 0.45, mp5 = 2.5, block = 0.65, holy = 0.86, fire = 0.86, nature = 0.86, frost = 0.86, shadow = 0.86, arcane = 0.86 }
local BASE = { arm = true, dps = true, odps = true, rdps = true } -- ce que tout objet de ce type a : ne dit rien du rôle
local RATED = { crit = true, critm = true, crits = true, critr = true, hit = true, hitm = true, hits = true, hitr = true, haste = true, exp = true, def = true, dodge = true, parry = true, block = true, blockr = true }
local MAIN = { "str", "agi", "int", "spi", "sp", "ap", "sta" }

-- Un objet bien plus fort que le tien peut être fait pour un autre rôle : des bottes d'agilité pour un soigneur, par exemple.
-- Renvoie alors, en %, ce qu'il vaut de moins que le même objet avec les bonnes statistiques ; nil s'il convient, ou si rien ne permet de le dire.
local function Misfit(link, who)
	local given = C_Item.GetItemStats(link)
	if type(given) ~= "table" then return end
	local stats, seen, weights = {}, {}, Weights(who)
	local tank = SPECS[who.class][who.spec][3] == "TANK"
	for name, amount in pairs(given) do
		local stat = STATS[name]
		amount = ns.Readable(amount)
		if stat and amount and amount > 0 then
			-- Une arme se juge d'abord à ses dégâts, pour qui frappe avec.
			if stat == "dps" and math.max(weights.dps or 0, weights.rdps or 0) >= 1 then return end
			stats[stat] = (stats[stat] or 0) + amount
		end
	end
	for _, line in ipairs((ns.GearText(link))) do
		if line[2] > 0 and not (line[3] or math.abs((stats[line[1]] or 0) - line[2]) < 0.5) then seen[line[1]] = (seen[line[1]] or 0) + line[2]
		elseif line[2] > 0 and not stats[line[1]] then seen[line[1]] = line[2] end
	end
	for stat, amount in pairs(seen) do stats[stat] = (stats[stat] or 0) + amount end
	local top = 0
	for _, stat in ipairs(MAIN) do
		if stat ~= "sta" or tank then top = math.max(top, (weights[stat] or 0) / (COST[stat] or 1)) end
	end
	if top <= 0 then return end
	local budget, told, useful, worth = 0, 0, 0, 0
	for stat, amount in pairs(stats) do
		if not BASE[stat] then
			local size, value = amount * (COST[stat] or 1), 0
			for _, use in pairs({ Useful(stat, who) }) do value = math.max(value, amount * (weights[SCHOOLS[use] and "sd" or use] or 0)) end
			if stat == "sp" then value = math.max(value, amount * (weights.sp or 0)) end -- dégâts et soins ensemble
			budget, worth = budget + size, worth + value
			-- L'Endurance sert à tout le monde : elle ne désigne un rôle que pour un tank. Un score compte dès qu'il sert.
			if stat ~= "sta" or tank then
				told = told + size
				useful = useful + (RATED[stat] and (value > 0 and size or 0) or math.min(size, value / top))
			end
		end
	end
	if told <= 0 or told < budget / 3 or useful / told >= 0.1 then return end
	return math.max(10, math.min(100, (1 - worth / (budget * top)) * 100))
end

---------------------------------------------------------------- bonus d'ensemble
-- GearSets.lua donne, pour chaque ensemble, ce que rapporte chaque palier. On compte les pièces portées par « who » lui-même :
-- les lignes « Ensemble » de l'infobulle, elles, parlent toujours de tes pièces à toi.
local function SetOf(link) return link and select(16, C_Item.GetItemInfo(link)) or nil end
local function Id(link) return tonumber(tostring(link):match("item:(%d+)")) or link end

local function SetWorth(set, pieces, who)
	local stats = {}
	for need, list in ns.GearSets[set]:gmatch("(%d+)([^;]+)") do
		if tonumber(need) <= pieces then
			for stat, amount in list:gmatch("(%a+)=(-?[%d.]+)") do
				for _, use in pairs({ Useful(stat, who) }) do stats[use] = (stats[use] or 0) + tonumber(amount) end
			end
		end
	end
	return Worth(stats, who, Weights(who))
end

-- Ce que ces objets rapportent en bonus d'ensemble, une fois mis avec le reste de l'équipement. empty : les emplacements qu'ils prennent.
local function Bonus(who, empty, ...)
	local total, done = 0, {}
	for i = 1, 2 do
		local set = SetOf((select(i, ...)))
		if set and ns.GearSets[set] and not done[set] then
			done[set] = true
			local worn, ids = 0, {} -- deux fois la même pièce ne compte qu'une fois
			for slot = 1, 18 do
				local link = who.gear[slot]
				if link and not empty[slot] and SetOf(link) == set and not ids[Id(link)] then worn, ids[Id(link)] = worn + 1, true end
			end
			local all = worn
			for n = 1, 2 do
				local link = select(n, ...)
				if link and SetOf(link) == set and not ids[Id(link)] then all, ids[Id(link)] = all + 1, true end
			end
			if all > worn then total = total + SetWorth(set, all, who) - SetWorth(set, worn, who) end
		end
	end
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
		local hold = { [16] = true, [17] = true }
		local won, lost = Bonus(who, hold, link), Bonus(who, hold, main, other)
		return { slot = 16, gain = new + won - a - b - lost, old = a + b + lost, set = won - lost, empty = main == nil and other == nil }
	end
	if both and slots[1] == 17 then return nil, "hands" end -- main gauche contre arme à deux mains : pas comparable seule
	local best
	for _, slot in ipairs(slots) do
		local off = slot == 17
		if not (off and class == 2 and (not who.dual or both)) then
			local new, old = Score(link, who, off), Score(who.gear[slot], who, off)
			if not new or not old then return end
			local won, lost = Bonus(who, { [slot] = true }, link), Bonus(who, { [slot] = true }, who.gear[slot])
			new, old = new + won, old + lost
			if not best or new - old > best.gain then best = { slot = slot, gain = new - old, old = old, set = won - lost, empty = who.gear[slot] == nil } end
		end
	end
	return best
end

-- r.late : à redemander un peu plus tard, un effet manque encore.
local function Judge(link, who)
	late = nil
	local r, why = Compare(link, who)
	if not r then return nil, why end
	r.late = late
	r.percent = r.old > 0 and r.gain / r.old * 100 or (r.gain > 0 and 100 or 0)
	r.better = r.gain > 0 and (r.empty or r.percent >= GAIN)
	-- Pas fait pour ce rôle : du moins, en rouge, même si l'objet porté est très faible. Ni flèche, ni proposition, ni équipement automatique.
	local short = Misfit(link, who)
	if short then r.unfit, r.better, r.percent = true, false, math.min(-short, r.percent) end
	return r
end

-- « +12 % », « -8 % », « = » ou « vide » (rien à cet emplacement), en couleur.
local function Label(r)
	if r.empty and r.gain > 0 and not r.unfit then return L["|cff5ad973emplacement vide|r"] end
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
	local role = ns.Readable(UnitGroupRolesAssigned(unit))
	if talent then return class == "DRUID" and talent == 2 and role == "TANK" and 4 or talent end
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
local ROLES = { TANK = L["tank"], HEALER = L["soin"], DAMAGER = L["dégâts"] }

-- « Protection (tank) » : le nom de la spécialisation et ce qu'elle fait.
local function RoleName(spec)
	if spec[1]:find("(", 1, true) then return spec[1] end
	return ("%s (%s)"):format(spec[1], ROLES[spec[3] or "DAMAGER"])
end

-- Ce que vaut tout l'équipement porté, pour chiffrer un emplacement vide.
local function Total(who)
	local total = 0
	for slot = 1, 18 do total = total + (Score(who.gear[slot], who, slot == 17) or 0) end
	return total
end

local function Verdict(r, who)
	if r.unfit then return L["|cffff6a50pas pour ce rôle, |r"] .. Label(r) end
	if r.old + r.gain <= 0 and r.old <= 0 then return L["|cffb8b2a6aucune stat utile|r"] end
	if r.old > 0 or r.gain <= 0 then return Label(r) end
	-- Rien à quoi se comparer (emplacement vide, ou objet porté sans valeur pour ce rôle) : le gain se rapporte à tout l'équipement.
	local all = Total(who)
	if all <= 0 then return Label(r) end
	return (r.empty and L["|cff5ad973emplacement vide, +%.1f %% au total|r"] or L["|cff5ad973+%.1f %% au total|r"]):format(math.min(999, r.gain / all * 100))
end

-- Une ligne par rôle de la classe, le tien en premier.
local function Compared(tooltip, link)
	local mine, why = Judge(link, me)
	if not mine then
		if why == "hands" then tooltip:AddLine(L["Pas comparable seul : tu tiens une arme à deux mains"], 0.62, 0.60, 0.56) end
		return
	end
	local need = select(5, C_Item.GetItemInfo(link)) or 0
	tooltip:AddDoubleLine(L["Par rapport à ce que tu portes"], need > me.level and L["au niveau "] .. need or " ", C.gold[1], C.gold[2], C.gold[3], 1, 0.85, 0.30)
	tooltip:AddDoubleLine(RoleName(SPECS[me.class][me.spec]) .. L[", ton rôle"], Verdict(mine, me), 1, 1, 1)
	if ns.Opt(KEY, "roles") then
		for i, spec in ipairs(SPECS[me.class]) do
			if i ~= me.spec then
				local who = setmetatable({ spec = i }, { __index = me })
				local r = Judge(link, who)
				if r then tooltip:AddDoubleLine(RoleName(spec), Verdict(r, who), 0.62, 0.60, 0.56) end
			end
		end
	end
	if math.abs(mine.set) >= 0.5 then tooltip:AddLine(mine.set > 0 and L["Compte un bonus d'ensemble en plus"] or L["Compte un bonus d'ensemble perdu"], 0.62, 0.60, 0.56) end
end

local function Wanted(tooltip)
	return ns.Active(KEY) and ns.Opt(KEY, "tip") and me.class and (tooltip == GameTooltip or tooltip == ItemRefTooltip)
end

local function OnTooltip(tooltip)
	if not Wanted(tooltip) then return end
	local _, link = TooltipUtil.GetDisplayedItem(tooltip)
	link = ns.Readable(link)
	if type(link) ~= "string" then return end
	for slot = 1, 18 do if me.gear[slot] == link then return end end -- tu le portes déjà
	Compared(tooltip, link)
end

-- Une recette (maître de métier, fenêtre des métiers, lien) est un sort pour le jeu, même si l'infobulle montre l'objet : on retrouve ce qu'elle fabrique.
local makes -- sort -> objet
local function Product(spell)
	local info = Safe(C_TradeSkillUI.GetRecipeSchematic, spell, false)
	local item = info and ns.Readable(info.outputItemID)
	if item and item > 0 then return item end
	-- Le jeu ne répond pas : nos propres données, chargées seulement devant un maître ou dans la fenêtre des métiers.
	if not makes then
		if not PixelHubUses then
			if not (ClassTrainerFrame and ClassTrainerFrame:IsShown() or ProfessionsFrame and ProfessionsFrame:IsShown()) then return end
			C_AddOns.LoadAddOn("PixelHub_Uses")
		end
		if not PixelHubUses then return end
		makes = {}
		for _, list in pairs(PixelHubUses.recipes) do
			for id, made in list:gmatch("(%d+)/(%d+)/%d+/%d+/%d+/%d*/[%d%*%+]+") do makes[tonumber(id)] = tonumber(made) end
		end
	end
	return makes[spell]
end

-- Chez un maître, en dernier recours : l'objet de la ligne survolée, si le jeu sait le donner.
local function Taught(tooltip)
	local row = ClassTrainerFrame and ClassTrainerFrame:IsShown() and GetTrainerServiceItemLink and tooltip:GetOwner()
	if not row or not row.showingTooltip then return end
	local link = Safe(GetTrainerServiceItemLink, row:GetID())
	return link and tonumber(tostring(ns.Readable(link)):match("item:(%d+)"))
end

local function OnRecipe(tooltip, data)
	if not Wanted(tooltip) then return end
	local spell = data and ns.Readable(data.id)
	local item = type(spell) == "number" and Product(spell) or Taught(tooltip)
	if not item or item <= 0 or not SLOTS[Place(item) or ""] then return end
	for slot = 1, 18 do if me.gear[slot] and Id(me.gear[slot]) == item then return end end
	Compared(tooltip, "item:" .. item)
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

---------------------------------------------------------------- récompenses de quête au choix
-- Une flèche sur l'objet qui t'améliore le plus, une pièce sur celui qui se revend le mieux : fenêtre du donneur de quête et journal.
local COIN = "coin-gold"
local rewards = setmetatable({}, { __mode = "k" }) -- bouton de récompense -> { arrow, coin }

-- Une petite plaque sombre au liseré de la couleur du thème, comme les fenêtres de Pixel-Hub et de Pixel-UI, avec un symbole du jeu dedans.
-- Animée par le jeu lui-même, et seulement tant qu'elle est affichée : le liseré respire, la flèche monte et descend, la pièce tourne de temps en temps.
local function Step(group, kind, order, time, wait)
	local a = group:CreateAnimation(kind)
	a:SetOrder(order)
	a:SetDuration(time)
	a:SetSmoothing("IN_OUT")
	if wait then a:SetStartDelay(wait) end
	return a
end

local function Alive(rim, sign, spin)
	local breath, move = rim:CreateAnimationGroup(), sign:CreateAnimationGroup()
	breath:SetLooping("BOUNCE")
	local fade = Step(breath, "Alpha", 1, 0.9)
	fade:SetFromAlpha(1)
	fade:SetToAlpha(0.4)
	if spin then
		move:SetLooping("REPEAT")
		for i = 1, 2 do -- la pièce se met sur la tranche, puis revient de face
			local turn_ = Step(move, "Scale", i, 0.25, i == 1 and 1.4 or nil)
			turn_:SetScaleFrom(i == 1 and 1 or 0.1, 1)
			turn_:SetScaleTo(i == 1 and 0.1 or 1, 1)
		end
	else
		move:SetLooping("BOUNCE")
		Step(move, "Translation", 1, 0.55):SetOffset(0, 2)
	end
	return breath, move
end

local function Badge(button, corner, atlas, w, h, spin)
	local size = button.smallItemButton and 14 or 17 -- les deux plaques tiennent l'une sur l'autre, même sur la petite icône du journal
	local rim = button:CreateTexture(nil, "OVERLAY", nil, 5)
	rim:SetSize(size, size)
	rim:SetPoint(corner, button.Icon, corner, 0, 0)
	local plate = button:CreateTexture(nil, "OVERLAY", nil, 6)
	plate:SetColorTexture(0.07, 0.05, 0.05, 1)
	plate:SetPoint("TOPLEFT", rim, "TOPLEFT", 1, -1)
	plate:SetPoint("BOTTOMRIGHT", rim, "BOTTOMRIGHT", -1, 1)
	local sign = button:CreateTexture(nil, "OVERLAY", nil, 7)
	sign:SetAtlas(atlas)
	sign:SetSize(size * w, size * h)
	sign:SetPoint("CENTER", rim, "CENTER", 0, spin and 0 or -1)
	local breath, move = Alive(rim, sign, spin)
	local on
	return function(show)
		rim:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 1) -- relue à chaque fois : le thème peut changer
		for _, t in ipairs({ rim, plate, sign }) do t:SetShown(show) end
		if show == on then return end
		on = show
		for _, group in ipairs({ breath, move }) do
			if show then group:Play() else group:Stop() end
		end
	end
end

local function MarkReward(button, best, dear)
	local m = rewards[button]
	if not m then
		if not best and not dear then return end
		m = { arrow = Badge(button, "BOTTOMLEFT", ARROW, 0.70, 0.74), coin = Badge(button, "TOPLEFT", COIN, 0.72, 0.72, true) }
		rewards[button] = m
	end
	m.arrow(best)
	m.coin(dear)
end

-- Les objets proposés, avec leur note et leur prix de revente. nil si le jeu ne les a pas encore tous chargés ; last : on se contente des effets déjà lus.
local function Choices(frame, log, last)
	local list = {}
	for _, button in ipairs(frame.RewardButtons) do
		if button:IsShown() and button.type == "choice" and button.objectType == "item" then
			-- Dans le journal, le jeu répond pour la quête sélectionnée : elle a pu changer depuis l'affichage.
			if log and C_QuestLog.GetSelectedQuest() ~= button.questID then return {} end
			local i = button:GetID()
			local link = ns.Readable((log and GetQuestLogItemLink or GetQuestItemLink)("choice", i))
			local name, need, price, _
			if link then name, _, _, _, need, _, _, _, _, _, price = C_Item.GetItemInfo(link) end
			if not name then return end
			local count
			if log then _, _, count = GetQuestLogChoiceInfo(i) else _, _, count = GetQuestItemInfo("choice", i) end
			local r = Judge(link, me)
			if r and r.late and not last then return end
			local later = (need or 0) > me.level
			table.insert(list, { button = button, price = (price or 0) * math.max(1, ns.Readable(count) or 1),
				later = later, gain = r and r.better and (later or Wearable(link)) and r.gain or nil })
		end
	end
	return list
end

local turn = 0 -- un nouvel affichage annule les essais du précédent
local function PaintRewards(try)
	local info = QuestInfoFrame
	local frame = info and info.rewardsFrame
	if not frame or not frame.RewardButtons then return end
	turn = turn + 1
	for _, button in ipairs(frame.RewardButtons) do MarkReward(button, false, false) end
	if not ns.Active(KEY) or not ns.Opt(KEY, "reward") or not me.class or not frame:IsShown() then return end
	try = try or 1
	local list = Choices(frame, info.questLog, try >= 12)
	if not list then
		local mine = turn
		if try < 12 then C_Timer.After(0.3, function() if turn == mine then PaintRewards(try + 1) end end) end
		return
	end
	if #list < 2 then return end
	local best, top, low
	for _, c in ipairs(list) do
		-- Ce que tu peux mettre tout de suite passe avant ce qui attend un niveau.
		if c.gain and (not best or best.later and not c.later or best.later == c.later and c.gain > best.gain) then best = c end
		top, low = math.max(top or 0, c.price), math.min(low or c.price, c.price)
	end
	for _, c in ipairs(list) do MarkReward(c.button, c == best, top > low and c.price == top) end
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

local waiting = false -- un objet du sac attend un texte du jeu

-- Le meilleur gain disponible dans tes sacs.
local function BestInBags()
	local best
	for bag = 0, 4 do
		for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			local link = info and ns.Readable(info.hyperlink)
			if link and not skipped[link] and C_Item.IsEquippableItem(link) and Wearable(link) then
				local r = Judge(link, me)
				-- Un effet pas encore chargé : ni proposé ni mis d'office sur une note incomplète, on repasse juste après.
				if r and r.late then waiting = true end
				if r and r.better and not r.late and (not best or r.gain > best.r.gain) then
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

---------------------------------------------------------------- annonce à l'écran
-- Ce qui vient d'être mis et ce que ça rapporte. Une ligne par objet, trois au plus à la fois, les autres attendent leur tour.
local TOAST_W, TOAST_H, TOAST_GAP, HOLD, FADE = 400, 68, 6, 6, 0.6
local stack               -- { rows, waiting, host }
local Settle

-- « +4 Agilité   -2 Endurance » : les trois changements qui comptent le plus pour ta spécialisation. olds : un ou deux objets remplacés.
local function Changes(link, olds, who)
	local weights, list = Weights(who), {}
	local new = C_Item.GetItemStats(link)
	if type(new) ~= "table" then return "" end
	for name, stat in pairs(STATS) do
		local delta, weight = ns.Readable(new[name]) or 0, 0
		for _, old in ipairs(olds) do
			local given = C_Item.GetItemStats(old)
			if type(given) ~= "table" then return "" end
			delta = delta - (ns.Readable(given[name]) or 0)
		end
		for _, use in pairs({ Useful(stat, who) }) do weight = weight + (weights[SCHOOLS[use] and "sd" or use] or 0) end
		if math.abs(delta) >= 0.05 and weight > 0 and _G[name] then
			table.insert(list, { text = _G[name], delta = delta, force = math.abs(delta) * weight })
		end
	end
	table.sort(list, function(a, b) if a.force ~= b.force then return a.force > b.force end return a.text < b.text end)
	local parts = {}
	for i = 1, math.min(3, #list) do
		local n = list[i].delta
		local shown = ("%+.1f"):format(n):gsub("%.0$", "")
		parts[i] = (n > 0 and "|cff5ad973" or "|cffff6a50") .. shown .. "|r " .. list[i].text
	end
	return table.concat(parts, "   ")
end

local function BuildRow()
	local row = CreateFrame("Frame", nil, stack.host)
	row:Hide()
	row:SetSize(TOAST_W, TOAST_H)
	ns.Skin(row, false, 0.94)
	row.bar = row:CreateTexture(nil, "ARTWORK")
	row.bar:SetSize(3, TOAST_H - 4)
	row.bar:SetPoint("LEFT", 2, 0)
	row.icon = ns.Icon(row, 46, "INV_Misc_QuestionMark")
	row.icon:SetPoint("LEFT", 13, 0)
	row.title = ns.Text(row, 12, C.dim)
	row.title:SetPoint("TOPLEFT", 70, -9)
	row.name = ns.Text(row, 15)
	row.name:SetPoint("TOPLEFT", 70, -25)
	row.stats = ns.Text(row, 12)
	row.stats:SetPoint("TOPLEFT", 70, -46)
	for _, text in ipairs({ row.title, row.name, row.stats }) do text:SetWordWrap(false) end
	row.gain = ns.Text(row, 22, nil, "RIGHT")
	row.gain:SetPoint("RIGHT", -12, 0)
	row.flash = row:CreateTexture(nil, "OVERLAY")
	row.flash:SetAllPoints()
	row.flash:SetColorTexture(1, 0.95, 0.8, 1)
	row.flash:SetBlendMode("ADD")
	return row
end

local function BuildStack()
	stack = CreateFrame("Frame", nil, UIParent)
	stack:Hide()
	stack:SetSize(TOAST_W, TOAST_H)
	stack:SetFrameStrata("HIGH")
	ns.Movable(stack, "gearToast", "TOPLEFT", 20, -20, L["Équipement : annonce"]) -- loin du personnage
	stack:EnableMouse(false) -- les clics passent au travers
	stack.host = CreateFrame("Frame", nil, stack)
	stack.host:SetSize(TOAST_W, TOAST_H)
	stack.rows, stack.waiting = {}, {}
	for i = 1, 3 do stack.rows[i] = BuildRow() end
	stack:SetScript("OnUpdate", function(_, elapsed) Settle(elapsed) end)
end

-- Avec l'interface d'origine, le portrait du joueur peut être dans ce coin : l'annonce se met dessous. Une place choisie à la main ne bouge pas.
local function Corner()
	if ns.db.positions.gearToast then return end
	local y, f = -20, PlayerFrame
	if f and f:IsVisible() then
		local k = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
		local left, bottom, high = (f:GetLeft() or 9999) * k, (f:GetBottom() or 0) * k, UIParent:GetHeight()
		if left < 20 + TOAST_W and bottom > high / 2 then y = math.min(y, bottom - high - 8) end
	end
	stack:ClearAllPoints()
	stack:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 20, y)
end

-- La pile part vers le bas, ou vers le haut si elle est dans la moitié basse. Les lignes entrent par le bord le plus proche.
local function Anchor()
	stack.host:ClearAllPoints()
	stack.host:SetPoint("CENTER", stack)
	local up = (stack:GetBottom() or 999) + TOAST_H / 2 < UIParent:GetHeight() / 2
	local right = (stack:GetLeft() or 0) + TOAST_W / 2 > UIParent:GetWidth() / 2
	return up, right and 40 or -40
end

local function Fill(row, t)
	local name, _, quality = C_Item.GetItemInfo(t.link)
	local color = ITEM_QUALITY_COLORS[quality or 1] or ITEM_QUALITY_COLORS[1]
	local r, room = t.r, TOAST_W - 82
	row.gain:SetText("")
	if r.percent and not r.empty then
		row.gain:SetText(r.percent < 1 and ("|cff5ad973+%.1f %%|r"):format(math.max(0.1, r.percent)) or Label(r))
		room = room - (row.gain:GetStringWidth() or 0) - 12
	end
	for _, text in ipairs({ row.title, row.name, row.stats }) do text:SetWidth(room) end
	row.title:SetText(t.title)
	row.name:SetText((color and color.hex or "|cffffffff") .. (name or L["Objet"]) .. "|r")
	row.stats:SetText(t.stats)
	-- Un nom long rétrécit un peu avant d'être coupé. Mesuré sans largeur imposée : le jeu donnerait sinon celle du texte coupé.
	row.name:SetWidth(0)
	ns.Fit(row.name, room)
	row.name:SetWidth(room)
	row.icon.art:SetTexture(C_Item.GetItemIconByID(t.link))
	row.bar:SetColorTexture(color and color.r or 1, color and color.g or 1, color and color.b or 1, 1)
	row.age, row.y, row.on = 0, nil, true
end

function Settle(elapsed)
	local up, from = Anchor()
	local live = 0
	for _, row in ipairs(stack.rows) do if row.on then live = live + 1 end end
	while live < #stack.rows and stack.waiting[1] do
		-- Une ligne libre passe à la fin : les plus anciennes restent en tête.
		for i, row in ipairs(stack.rows) do
			if not row.on then
				table.insert(stack.rows, table.remove(stack.rows, i))
				Fill(row, table.remove(stack.waiting, 1))
				live = live + 1
				break
			end
		end
	end
	local place = 0
	for _, row in ipairs(stack.rows) do
		if row.on then
			row.age = row.age + elapsed
			if row.age >= HOLD + FADE then row.on = false end
		end
		row:SetShown(row.on or false)
		if row.on then
			local t = row.age
			local enter = 1 - math.min(1, t / 0.3)
			local goal = place * (TOAST_H + TOAST_GAP)
			row.y = row.y and row.y + (goal - row.y) * math.min(1, elapsed * 12) or goal
			row:ClearAllPoints()
			row:SetPoint("CENTER", stack.host, "CENTER", from * enter * enter, up and row.y or -row.y)
			row:SetAlpha(math.min(1, t / 0.2, math.max(0, (HOLD + FADE - t) / FADE)))
			row.flash:SetAlpha(0.45 * math.max(0, 1 - t / 0.5))
			place = place + 1
		end
	end
	if place == 0 and not stack.waiting[1] and not ns.editing then stack:Hide() end
end

local function Announce(t)
	if not stack then BuildStack() end
	table.insert(stack.waiting, t)
	if not stack:IsShown() then Corner() end
	stack:Show()
	Settle(0)
end

local function Silence()
	if not stack then return end
	wipe(stack.waiting)
	for _, row in ipairs(stack.rows) do row.on = false; row:Hide() end
	stack:Hide()
end

-- Mode Édition : la place de l'annonce se voit et se déplace, même quand rien n'est annoncé.
EventRegistry:RegisterCallback("EditMode.Enter", function()
	if not ns.Active(KEY) or not ns.Opt(KEY, "toast") then return end
	if not stack then BuildStack() end
	Corner()
	stack:Show()
end, KEY .. "Toast")
EventRegistry:RegisterCallback("EditMode.Exit", function() Silence() end, KEY .. "Toast")

local function Preview()
	for _, slot in ipairs({ 16, 5, 7, 8, 18 }) do
		local link = ns.Readable(GetInventoryItemLink("player", slot))
		if link then return Announce({ link = link, r = { percent = 12 }, title = L["Aperçu : gain fictif"], stats = Changes(link, {}, me) }) end
	end
	ns.Print(L["mets d'abord un objet : l'aperçu montre ce que tu portes."])
end

---------------------------------------------------------------- objet mis : son et annonce
-- Carte, clic dans le sac ou équipement automatique : tout passe par ici.
local cheered = 0
local taken = {}          -- objets que tu as retirés : les remettre (après une canne à pêche, par exemple) ne s'annonce pas
local dropped             -- main gauche tout juste vidée par une arme à deux mains : { link, at }

-- Ce que rapporte l'objet à l'emplacement où il a vraiment été mis (Judge prend le meilleur des deux pour une bague ou une arme).
local function Measure(link, slot, who)
	local r = Judge(link, who)
	if not r or r.slot == slot then return r end
	late = nil
	local old = who.gear[slot]
	local a, b = Score(link, who, slot == 17), Score(old, who, slot == 17)
	if not a or not b then return end
	local won, lost = Bonus(who, { [slot] = true }, link), Bonus(who, { [slot] = true }, old)
	b = b + lost
	r = { slot = slot, gain = a + won - b, old = b, empty = old == nil, late = late, unfit = r.unfit }
	r.percent = b > 0 and r.gain / b * 100 or (r.gain > 0 and 100 or 0)
	return r
end

-- Un effet « Équipé : » arrive parfois un peu après l'objet : on attend le bon chiffre avant de l'afficher.
local function Tell(link, slot, who, try)
	if not ns.Active(KEY) or not ns.Opt(KEY, "toast") then return end
	local r = Measure(link, slot, who)
	if r and r.late and try < 4 then return C_Timer.After(0.5, function() Tell(link, slot, who, try + 1) end) end
	if not r or r.gain <= 0 or r.unfit then return end
	local olds, names = {}, {}
	table.insert(olds, who.gear[slot])
	if slot == 16 and Place(link) == "INVTYPE_2HWEAPON" then table.insert(olds, who.gear[17]) end
	for i, old in ipairs(olds) do names[i] = C_Item.GetItemInfo(old) or L["Objet"] end
	Announce({ link = link, r = r, stats = Changes(link, olds, who),
		title = #olds == 0 and L["Équipé, l'emplacement était vide"] or (L["Équipé à la place de %s"]):format(table.concat(names, " + ")) })
end

ns.On("PLAYER_EQUIPMENT_CHANGED", function(slot)
	if not ns.Active(KEY) or not me.class or not slot or slot > 18 then return end
	local old, new = me.gear[slot], ns.Readable(GetInventoryItemLink("player", slot))
	if new == old then return end
	-- L'équipement d'avant, main gauche comprise, quel que soit l'ordre dans lequel le jeu annonce les deux mains.
	local who = setmetatable({ gear = {} }, { __index = me })
	for i = 1, 18 do who.gear[i] = me.gear[i] end
	if slot == 16 and dropped and GetTime() - dropped.at < 0.3 then who.gear[17] = who.gear[17] or dropped.link end
	dropped = slot == 17 and old and not new and { link = old, at = GetTime() } or nil
	local r = new and Measure(new, slot, who)
	me.gear[slot] = new
	if old then taken[old] = true end
	if not r or r.gain <= 0 or r.unfit then return end
	if GetTime() - cheered > 1 then
		cheered = GetTime()
		ns.Play("gear", (select(3, C_Item.GetItemInfo(new))))
	end
	if not taken[new] then
		who.class, who.spec, who.level, who.dual = me.class, me.spec, me.level, me.dual
		Tell(new, slot, who, 1)
	end
end)

---------------------------------------------------------------- mise à jour
local pending, again = false, 0
local function Later()
	if pending or not ns.Active(KEY) then return end
	pending = true
	C_Timer.After(0.4, function()
		pending = false
		if not ns.Active(KEY) then return end
		ReadMe()
		waiting = false
		MarkAll()
		PaintRewards()
		Consider()
		if ns.LootChanged then ns.LootChanged() end
		if waiting and again < 10 then
			again = again + 1
			Later()
		end
	end)
end
local function Anew() again = 0; Later() end
ns.On("PLAYER_ENTERING_WORLD", Anew)
ns.On("PLAYER_EQUIPMENT_CHANGED", Anew)
ns.On("BAG_UPDATE_DELAYED", Anew)
ns.On("PLAYER_LEVEL_UP", Later)
ns.On("PLAYER_REGEN_ENABLED", Later)
ns.On("TRAIT_CONFIG_UPDATED", Later)
ns.On("PLAYER_REGEN_DISABLED", function() if card then card:Hide() end end)

ns.On("PLAYER_LOGIN", function()
	TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, OnTooltip)
	TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Spell, OnRecipe)
	for _, frame in ipairs(BagFrames()) do hooksecurefunc(frame, "UpdateItems", Mark) end
	-- Les modèles de page gardent leur propre référence à QuestInfo_ShowRewards : il faut suivre les deux fonctions.
	for _, name in ipairs({ "QuestInfo_Display", "QuestInfo_ShowRewards" }) do
		if _G[name] then hooksecurefunc(name, function() PaintRewards() end) end
	end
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
		{ key = "roles", name = L["Dans l'infobulle, montrer aussi les autres rôles de ta classe"], default = true },
		{ key = "arrow", name = L["Flèche verte sur les objets meilleurs, dans les sacs"], default = true },
		{ key = "reward", name = L["Récompenses de quête : flèche sur le meilleur objet, pièce sur le mieux revendu"], default = true },
		{ key = "toast", name = L["Annoncer à l'écran l'objet mis et son gain"], default = true },
		{ key = "popup", name = L["Me proposer d'équiper un objet meilleur"], default = true },
		{ key = "group", name = L["Évaluer aussi l'équipement du groupe pour les jets"], default = true },
		{ key = "auto", name = L["Équiper tout seul, hors combat, sauf ce qui se lierait"], default = false },
	},
	Changed = function() MarkAll(); PaintRewards(); Later() end,
	Enable = function()
		ticker = C_Timer.NewTicker(2.5, InspectNext)
		Later()
	end,
	Disable = function()
		ticker:Cancel()
		ns.UpgradesHide()
		Silence()
		if card then card:Hide() end
		MarkAll()
		PaintRewards()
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
		local count = #SPECS[me.class]
		local w = (width - 8 * count) / (count + 1)
		for i = 0, count do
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
		local next_ = ns.Button(page, L["Mes prochains objets"], 190, function() ns.UpgradesCommand() end)
		next_:SetPoint("LEFT", sound, "RIGHT", 10, 0)
		ns.Button(page, L["Tester l'annonce"], 150, Preview):SetPoint("LEFT", next_, "RIGHT", 10, 0)
	end,
})
