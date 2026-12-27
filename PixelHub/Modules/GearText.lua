-- Lecture des effets permanents « Équipé : » dans l'infobulle d'un objet, pour le module Équipement.
-- Les phrases sont celles du jeu (sorts de Forever, relevés le 2026-12-27), jamais inventées : ce qui n'est pas reconnu ne compte pas.
-- Un effet passager, au hasard, réservé à un sort, à un familier, à une zone ou à un type d'ennemi n'est donc jamais compté.
local _, ns = ...
local FR = ns.client == "fr" -- la langue du jeu, pas celle choisie pour Pixel-Hub

-- Noms des statistiques : ceux de GearWeights.lua, plus critm / crits / critr (mêlée, sorts, distance), hitm / hits / hitr,
-- fap (formes de druide) et holy fire nature frost shadow arcane (dégâts d'une seule école).
-- Points de score pour 1 % (WoWSims Forever).
local RATING = { crit = 14, critm = 14, crits = 14, critr = 14, hit = 10, hitm = 10, hits = 10, hitr = 10, haste = 10, exp = 10, dodge = 12, parry = 15, blockr = 5 }

---------------------------------------------------------------- mise au propre
-- Minuscules, apostrophes et espaces ordinaires, nombres remplacés par « # ». Renvoie le texte et ses nombres.
local function Clean(text)
	text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("’", "'"):gsub("\194\160", " "):gsub("\226\128\175", " ")
	text = text:gsub("É", "é"):lower():gsub("%s+", " "):gsub(" %%", "%%"):gsub("^ ", ""):gsub("[ .]+$", "")
	if not FR then text = text:gsub("(%d),(%d%d%d)", "%1%2") end
	local numbers = {}
	text = text:gsub("[+-]?%d+[.,]?%d*", function(n)
		local tail = n:match("[.,]$") or ""
		table.insert(numbers, tonumber((n:gsub("[.,]$", ""):gsub(",", ".")))) -- « 14. » : le point finit la phrase
		return "#" .. tail
	end)
	if FR then text = text:gsub("points? de mana", "points de mana"):gsub("(toutes les #) s%a*", "%1 s") end
	return text, numbers
end

---------------------------------------------------------------- phrases connues
-- phrase -> statistiques, dans l'ordre de ses nombres
local PHRASES = {}
local function Add(phrase, ...) PHRASES[phrase] = { ... } end

if FR then
	for what, stat in pairs({
		["vos chances de toucher"] = "hit", ["les chances de toucher"] = "hit", ["les chances de toucher avec tous les sorts et attaques"] = "hit",
		["vos chances de toucher avec tous les sorts et attaques"] = "hit", ["les chances de toucher avec les sorts et les attaques"] = "hit",
		["vos chances de toucher avec les sorts"] = "hits", ["vos chances de toucher avec des sorts"] = "hits", ["vos chances de toucher avec tous les sorts"] = "hits",
		["vos chances de toucher avec une arme de trait"] = "hitr", ["vos chances de toucher avec les armes de mêlée"] = "hitm",
		["vos chances d'infliger un coup critique"] = "crit", ["vos chances de coup critique"] = "crit",
		["vos chances de coup critique avec les sorts et attaques"] = "crit", ["les chances de coup critique avec les sorts et attaques"] = "crit",
		["vos chances d'infliger un coup critique avec vos attaques en mêlée"] = "critm", ["vos chances de coup critique avec les armes à distance"] = "critr",
		["vos chances d'infliger un coup critique avec vos sorts"] = "crits", ["vos chances d'infliger un coup critique avec un sort"] = "crits", ["les chances de coup critique des sorts"] = "crits",
		["vos chances d'esquiver"] = "dodge", ["vos chances d'esquiver une attaque"] = "dodge", ["vos chances de parer une attaque"] = "parry",
		["vos chances de bloquer les attaques avec un bouclier"] = "blockr", ["vos chances de bloquer les attaques avec votre bouclier"] = "blockr",
		["vos vitesses d'attaque et d'incantation"] = "haste",
	}) do
		Add("augmente " .. what .. " de #%", stat)
		Add("augmente de #% " .. what, stat)
	end
	Add("améliore vos chances de toucher de #%", "hit")
	Add("réduit les chances que vos attaques soient esquivées ou parées de #%", "exp")
	Add("réduit de #% les chances que vos attaques soient esquivées ou parées", "exp")
	for what, stat in pairs({ force = "str", ["agilité"] = "agi", endurance = "sta", intelligence = "int", esprit = "spi" }) do
		local the = stat == "str" and "la force" or "l'" .. what
		Add("# en " .. what, stat)
		Add("# à " .. the, stat)
		Add("# " .. what, stat)
		Add("augmente " .. the .. " de #", stat)
	end
	Add("# à la puissance d'attaque", "ap")
	Add("# de puissance d'attaque", "ap")
	Add("# attack power", "ap") -- oubliée par la traduction du jeu
	Add("augmente de # la puissance d'attaque", "ap")
	Add("# à la puissance des attaques à distance", "rap")
	Add("# à la puissance d'attaque pour les formes de félin, d'ours et d'ours redoutable uniquement", "fap")
	Add("esprit augmenté de #", "spi")
	Add("défense augmentée de #", "def")
	Add("augmente votre défense de #", "def")
	for _, phrase in ipairs({ "augmente de # la valeur de blocage de votre bouclier", "augmente la valeur de blocage de votre bouclier de #", "augmente le score de blocage de votre bouclier de #" }) do Add(phrase, "block") end
	Add("rend # points de mana toutes les # s", "mp5")
	for _, phrase in ipairs({ "les dégâts et les soins produits par les sorts et effets magiques", "les dégâts et soins des sorts et effets magiques", "les soins et dégâts produits par les sorts et effets magiques",
		"les dégâts infligés et les soins prodigués par les sorts et effets magiques", "les soins et dégâts des sorts" }) do
		Add("augmente " .. phrase .. " de # au maximum", "sp")
		Add("augmente de # au maximum " .. phrase, "sp")
	end
	Add("augmente de # au maximum les dégâts des sorts et des effets magiques", "sd")
	Add("augmente les soins prodigués par les sorts et effets de # au maximum", "heal")
	Add("augmente les soins d'un maximum de # et les dégâts d'un maximum de # pour tous les sorts et effets magiques", "heal", "sd")
	Add("augmente les soins prodigués d'un maximum de # et les dégâts d'un maximum de # pour tous les sorts et effets magiques", "heal", "sd")
	Add("augmente les soins prodigués d'un maximum de # et les dégâts infligés d'un maximum de # pour tous les sorts et effets magiques", "heal", "sd")
	Add("augmente les soins prodigués par les sorts et les effets d'un maximum de # et les dégâts infligés d'un maximum de #", "heal", "sd")
	Add("augmente les soins prodigués par les sorts et les effets d'un maximum de # et les dégâts infligés par les sorts et les effets d'un maximum de #", "heal", "sd")
	for of, stat in pairs({ ["du sacré"] = "holy", ["de feu"] = "fire", ["de nature"] = "nature", ["de givre"] = "frost", ["d'ombre"] = "shadow", ["des arcanes"] = "arcane" }) do
		Add("augmente les dégâts infligés par les sorts et effets " .. of .. " de # au maximum", stat)
		Add("augmente de # au maximum les dégâts des sorts et des effets " .. of, stat)
	end
	Add("# à la puissance d'attaque, dégâts des sorts augmentés d'au maximum # et soins des sorts augmentés d'au maximum #", "ap", "sd", "heal")
	Add("# à la puissance d'attaque et soins des sorts augmentés d'au maximum #", "ap", "heal")
else
	for what, stat in pairs({
		["your chance to hit"] = "hit", ["your chance to hit with all spells and attacks"] = "hit", ["your chance to hit with spells and attacks"] = "hit", ["your chance to hit with spells"] = "hits",
		["your chance to hit with ranged weapons"] = "hitr", ["your chance to get a critical strike"] = "crit", ["your critical strike chance with spells and attacks"] = "crit",
		["your chance to get a critical strike with melee attacks"] = "critm", ["your chance to get a critical strike with melee and ranged attacks"] = "critm",
		["your critical strike chance with ranged weapons"] = "critr", ["your chance to get a critical strike with spells"] = "crits", ["spell critical strike chance"] = "crits",
		["your chance to dodge an attack"] = "dodge", ["your chance to parry an attack"] = "parry", ["your chance to block attacks with a shield"] = "blockr", ["your attack speed and casting speed"] = "haste",
	}) do
		Add("improves " .. what .. " by #%", stat)
		Add("increases " .. what .. " by #%", stat)
	end
	Add("reduces the chance for your attacks to be dodged or parried by #%", "exp")
	Add("reduces the chance for your melee attacks to be dodged or parried by #%", "exp")
	for what, stat in pairs({ strength = "str", agility = "agi", stamina = "sta", intellect = "int", spirit = "spi" }) do
		Add("# " .. what, stat)
		Add("increases " .. what .. " by #", stat)
	end
	Add("# attack power", "ap")
	Add("# ranged attack power", "rap")
	Add("# attack power in cat, bear, and dire bear forms only", "fap")
	Add("# armor", "arm")
	Add("increased defense #", "def")
	Add("increases defense by #", "def")
	Add("increases the block value of your shield by #", "block")
	Add("restores # mana per # sec", "mp5")
	Add("increases damage and healing done by magical spells and effects by up to #", "sp")
	Add("increases damage and healing done by up to # for all magical spells and effects", "sp")
	Add("increases spell damage and healing by up to #", "sp")
	Add("increases damage done by magical spells and effects by up to #", "sd")
	Add("increases healing done by spells and effects by up to #", "heal")
	Add("increases healing done by magical spells and effects by up to #", "heal")
	Add("increases healing done by up to # and damage done by up to # for all magical spells and effects", "heal", "sd")
	Add("increases healing done by spells and effects by up to # and damage done by spells and effects by up to #", "heal", "sd")
	for _, school in ipairs({ "holy", "fire", "nature", "frost", "shadow", "arcane" }) do Add("increases damage done by " .. school .. " spells and effects by up to #", school) end
	Add("# attack power, up to # increased damage from spells, and up to # increased healing from spells", "ap", "sd", "heal")
	Add("# attack power and up to # increased healing from spells", "ap", "heal")
end

-- Enchantements en pourcentage : écrits sans « Équipé : ».
local ENCHANTS = FR and { ["#% aux chances de coup critique"] = true, ["#% blocage"] = true } or { ["#% critical strike chance"] = true, ["#% block"] = true }
Add(FR and "#% aux chances de coup critique" or "#% critical strike chance", "crit")
Add(FR and "#% blocage" or "#% block", "blockr")

---------------------------------------------------------------- début de ligne
-- Le jeu français écrit « Equipé : » devant un sort, « Équipé : » ou « Équiper : » devant une statistique.
local STARTS = { FR and "equipé :" or "equip:", "équipé :", "équiper :", ((Clean(ITEM_SPELL_TRIGGER_ONEQUIP or ""))) }
local function Body(line)
	for _, start in ipairs(STARTS) do
		if start ~= "" and line:sub(1, #start) == start then return (line:sub(#start + 1):gsub("^ ", "")) end
	end
end

-- Lignes que le jeu écrit pour les statistiques de l'objet lui-même : on part de ses propres modèles.
local OWN = {}
for name, stats in pairs({ ATTACK_POWER = { "ap" }, RANGED_ATTACK_POWER = { "rap" }, BLOCK_CHANCE = { "blockr" }, BLOCK_VALUE = { "block" }, CRIT_PERCENT = { "crit" }, DEFENSE = { "def" },
	DODGE_PCT = { "dodge" }, EXPERTISE_PCT = { "exp" }, HASTE_PCT = { "haste" }, HIT_PERCENT = { "hit" }, PARRY_PCT = { "parry" }, MANA_REGEN = { "mp5" }, SPELL_DAMAGE = { "sd" }, SPELL_HEALING = { "heal" },
	SPELL_HEALING_INCREASE_DAMAGE = { "heal", "sd" }, SPELL_POWER = { "sp" }, HOLY_DAMAGE = { "holy" }, FIRE_DAMAGE = { "fire" }, NATURE_DAMAGE = { "nature" }, FROST_DAMAGE = { "frost" },
	SHADOW_DAMAGE = { "shadow" }, ARCANE_DAMAGE = { "arcane" } }) do
	local model = _G["TOOLTIP_ITEM_STAT_" .. name .. "_INCREASE"]
	if type(model) == "string" then
		model = model:gsub("%%%d?%$?%.?%d*[dfs]", "1"):gsub("%%%%", "%%"):gsub("[$|][l4]([^:;]*):([^;]*);", "%2")
		local body = Body((Clean(model)))
		if body then OWN[body] = stats end
	end
end

---------------------------------------------------------------- lecture
-- Ce qui suit l'effet permanent : « Cet effet est triplé dans les forêts », « , doublée contre les morts-vivants »...
local AFTER = FR and { ", plus #", ". valeur doublée", ", doublée" } or { ", doubled " }
-- Une suite qui restreint l'effet lui-même : la phrase ne compte pas.
local ONLY = FR and { "seulement", "uniquement", " dure " } or { "only", " lasts " }

-- Renvoie les statistiques d'une phrase, sans « Équipé : » : { { stat, valeur } }, et si c'est une ligne de l'objet lui-même. nil : inconnue.
local function Read(body, numbers)
	local stats, own = OWN[body], true
	if not stats then stats, own = PHRASES[body], false end
	if not stats then
		local cut = body:find(". ", 1, true)
		for _, after in ipairs(AFTER) do
			local at = body:find(after, 1, true)
			if at and (not cut or at < cut) then cut = at end
		end
		if not cut then return end
		for _, word in ipairs(ONLY) do if body:find(word, cut, true) then return end end
		stats = PHRASES[body:sub(1, cut - 1)]
		if not stats then return end
	end
	local out = {}
	for i, stat in ipairs(stats) do
		if numbers[i] then table.insert(out, { stat, numbers[i] * (RATING[stat] or 1), own }) end
	end
	return out
end
function ns.GearPhrase(text) return Read(Clean(text)) end -- pour dev/make_sets.py et les tests

-- Les effets permanents d'un objet : { { stat, valeur, ligne de l'objet lui-même } }, et vrai si le jeu n'a pas encore tout chargé.
function ns.GearText(link)
	local out, late = {}, false
	local tip = C_TooltipInfo and C_TooltipInfo.GetHyperlink and C_TooltipInfo.GetHyperlink(link)
	for _, line in ipairs(tip and tip.lines or {}) do
		local text = ns.Readable(line.leftText)
		if type(text) == "string" then
			if text == RETRIEVING_ITEM_INFO then late = true end
			local clean, numbers = Clean(text)
			local body = Body(clean) or ENCHANTS[clean] and clean
			if body == "" then late = true end -- le texte du sort arrive un peu après
			for _, found in ipairs(body and Read(body, numbers) or {}) do table.insert(out, found) end
		end
	end
	return out, late
end
