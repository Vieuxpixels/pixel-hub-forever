-- Bilan, partie 1 : la collecte. Compteurs du jeu, or par source, combats et donjons.
-- Les numéros des statistiques viennent de Forever IRS (licence MIT, © 2026 Forever IRS contributors). Le reste est maison.
local _, ns = ...
local L = ns.L
local KEY = "report"
local R = {}
ns.Report = R
function R.Changed() end -- remplacé par la fenêtre
function R.Finished() end

---------------------------------------------------------------- compteurs du jeu
-- { titre, icône, { clé, numéro, libellé, argent }, ... }
R.SECTIONS = {
	{ "Combat", "Ability_DualWield", { "blows", 1487, L["Coups fatals"] }, { "critters", 108, L["Bestioles tuées"] }, { "falling", 114, L["Morts de chute"] },
		{ "camped", 64222, L["Fois campé"] }, { "hogger", 594, L["Tué par Lardeur"] } },
	{ L["Aventure"], "INV_Misc_Map_01", { "dropped", 94, L["Quêtes abandonnées"] }, { "flights", 349, L["Vols pris"] }, { "hearth", 353, L["Pierres de foyer"] },
		{ "summons", 2277, L["Invocations acceptées"] }, { "factions", 931, L["Factions rencontrées"] }, { "dungeons", 932, L["Donjons visités"] },
		{ "dungeonDeaths", 918, L["Morts en donjon"] }, { "raids10", 933, L["Raids à 10"] }, { "raids20", 934, L["Raids à 20"] }, { "raids40", 64184, L["Raids à 40"] } },
	{ L["Métiers"], "Trade_BlackSmithing", { "alchemy", 1527, L["Alchimie"] }, { "smith", 1532, L["Forge"] }, { "enchant", 1535, L["Enchantement"] },
		{ "engineer", 1544, L["Ingénierie"] }, { "herbs", 1538, L["Herboristerie"] }, { "leather", 1536, L["Travail du cuir"] }, { "mining", 1537, L["Minage"] },
		{ "skinning", 1541, L["Dépeçage"] }, { "tailor", 1542, L["Couture"] }, { "aid", 281, L["Secourisme"] }, { "cooking", 1524, L["Cuisine"] }, { "fishing", 1519, L["Pêche"] } },
	{ L["Savoir-faire"], "INV_Scroll_03", { "rAlchemy", 1729, L["Recettes d'alchimie"] }, { "rSmith", 1730, L["Plans de forge"] }, { "rEnchant", 178, L["Formules d'enchantement"] },
		{ "rEngineer", 1734, L["Schémas d'ingénierie"] }, { "rLeather", 1740, L["Patrons de cuir"] }, { "rTailor", 1741, L["Patrons de couture"] }, { "rSmelt", 3216, L["Recettes de fonte"] },
		{ "rCooking", 1745, L["Recettes de cuisine"] }, { "rAid", 1748, L["Manuels de secourisme"] }, { "fish", 1518, L["Poissons pêchés"] }, { "disenchanted", 181, L["Objets désenchantés"] } },
	{ L["Joueur contre joueur"], "INV_Sword_27", { "honor", 588, L["Victoires honorables"] }, { "bg", 839, L["Champs de bataille"] }, { "bgWon", 840, L["Champs de bataille gagnés"] },
		{ "bgBlows", 1491, L["Coups fatals en champ"] }, { "duelsWon", 319, L["Duels gagnés"] }, { "duelsLost", 320, L["Duels perdus"] }, { "killed", 1501, L["Tué par un joueur"] },
		{ "flags", 395, L["Drapeaux du Goulet pris"] }, { "bases", 64348, L["Bases d'Arathi attaquées"] }, { "towers", 394, L["Tours d'Alterac prises"] }, { "islands", 64179, L["Îles Sombrelance jouées"] } },
	{ L["Provisions et trésors"], "INV_Misc_Food_15", { "food", 347, L["Repas"] }, { "drinks", 346, L["Boissons"] }, { "potions", 345, L["Potions de soins"] }, { "bandages", 344, "Bandages" },
		{ "epics", 342, L["Objets épiques"] }, { "mounts", 339, L["Montures"] } },
	{ L["Émotions"], "INV_Misc_Toy_07", { "hugs", 1042, L["Câlins"] }, { "waves", 1065, L["Saluts"] }, { "cheers", 1045, L["Acclamations"] }, { "lols", 1066, L["Fous rires"] }, { "palms", 1047, L["Consternations"] } },
}
-- Hors des rubriques : grands chiffres et or.
local OTHER = { { "kills", 107, L["Créatures tuées"] }, { "quests", 98, L["Quêtes finies"] }, { "deaths", 60, L["Morts"] }, { "peak", 334, L["Le plus d'or possédé"], true },
	{ "acquired", 328, L["Total gagné"], true }, { "looted", 333, L["Butin"], true }, { "questGold", 326, L["Quêtes"], true }, { "vendors", 921, L["Ventes aux marchands"], true },
	{ "auctions", 919, L["Hôtel des ventes"], true }, { "travel", 1146, L["Dépensé en vols"], true } }
-- Boss de fin : numéro et nom de secours (le jeu donne le sien, en français).
R.BOSSES = { { 15028, "Mutanus" }, { 63570, "Edwin VanCleef" }, { 1092, L["Archimage Arugal"] }, { 15029, "Bazil Thredd" }, { 6137, "Aku'mai" }, { 6140, L["Thermojoncteur"] },
	{ 6139, L["Charlga Trancheflanc"] }, { 1093, L["Commandant Mograine"] }, { 6786, L["Grande inquisitrice Blanchetête"] }, { 6141, "Amnennar" }, { 6142, "Archaedas" },
	{ 1094, L["Ukorz Scalpessable"] }, { 6143, L["Princesse Theradras"] }, { 6144, L["Ombre d'Eranikus"] }, { 1095, L["Empereur Thaurissan"] }, { 6146, L["Roi Gordok"] },
	{ 6145, L["Seigneur Wyrmthalak"] }, { 1096, L["Général Drakkisath"] }, { 15030, L["Sombre Maître Gandling"] }, { 1097, L["Baron Vaillefendre"] }, { 1098, "Onyxia" },
	{ 63571, "Rath'mael" }, { 63572, "Shade of the Archmage" }, { 63589, "Lyn the Ignored" }, { 63573, "Durgen Dirgehammer" }, { 63574, "Nanaya" }, { 63590, "Cinder" },
	{ 63592, "Bolt" }, { 63593, "Snowtalon" }, { 63575, "Blazeroar" }, { 63580, "The Wild King" }, { 63581, "Sonya Darkhallow" } }
-- Champs de bataille : carte, nom, nom court, peinture (UI.lua), icône. Puis les numéros des compteurs du jeu et les objectifs propres au lieu.
-- Numéros lus dans les données du client 1.60.1. « Jouées » et « gagnées » remontent à la création du personnage.
R.BATTLES = {
	{ map = 489, name = L["Goulet des Chanteguerres"], short = L["Goulet"], art = "warsong", icon = "Achievement_BG_winWSG",
		played = 52, won = 105, kills = 1115, blows = 1497, deaths = 56, goals = { { 395, L["Drapeaux pris"] }, { 586, L["Drapeaux rendus"] } } },
	{ map = 529, name = L["Bassin d'Arathi"], short = "Arathi", art = "arathi", icon = "Achievement_BG_winAB",
		played = 55, won = 51, kills = 1114, blows = 1496, deaths = 59, goals = { { 64348, L["Bases attaquées"] }, { 64349, L["Bases défendues"] } } },
	{ map = 30, name = L["Vallée d'Alterac"], short = "Alterac", art = "alterac", icon = "Achievement_BG_winAV",
		played = 53, won = 49, kills = 1113, blows = 1495, deaths = 57, goals = { { 394, L["Tours prises"] }, { 393, L["Tours défendues"] } } },
	{ map = 2997, name = L["Îles Sombrelance"], short = L["Sombrelance"], art = "darkspear", icon = "Achievement_Zone_Stranglethorn_01",
		played = 64179, won = 64176, kills = 64180, blows = 64181, deaths = 64182, goals = { { 64352, L["Drapeaux pris"] }, { 64350, L["Bases attaquées"] }, { 64351, L["Bases défendues"] } } },
}
R.COUNTS = { "played", "won", "kills", "blows", "deaths" }

R.byKey = {}
local fields = {}
local function Field(f)
	local one = { key = f[1], id = f[2], name = f[3], money = f[4] }
	R.byKey[one.key] = one
	table.insert(fields, one)
end
for _, s in ipairs(R.SECTIONS) do for i = 3, #s do Field(s[i]) end end
for _, f in ipairs(OTHER) do Field(f) end
for _, b in ipairs(R.BATTLES) do
	for _, key in ipairs(R.COUNTS) do Field({ key .. b.map, b[key], b.name }) end
	for _, goal in ipairs(b.goals) do Field({ "goal" .. goal[1], goal[1], goal[2] }) end
end
for _, b in ipairs(R.BOSSES) do Field({ "boss" .. b[1], b[1], b[2] }) end

-- Le jeu répond par un texte : « 493 », « 1 234 », « 27 » suivi d'une icône de pièce, ou « -- » pour zéro.
function R.Number(raw, money)
	raw = ns.Readable(raw)
	if type(raw) == "number" then return raw end
	if type(raw) ~= "string" then return end
	if raw:match("^%-*$") then return raw ~= "" and 0 or nil end
	if money and raw:find("|[TA]") then
		local total
		for digits, icon in raw:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gmatch("(%d[^|]*)|[TA]([^|]*)|[ta]") do
			icon = icon:lower()
			local unit = icon:find("gold") and 10000 or icon:find("silver") and 100 or icon:find("copper") and 1
			if not unit then return end
			total = (total or 0) + tonumber((digits:gsub("%D", ""))) * unit
		end
		return total
	end
	return tonumber((raw:match("^%d[%d%s.,\194\160\226\128\175]*") or ""):gsub("%D", ""), 10)
end

-- Lit tous les compteurs. Une valeur cachée par le jeu garde l'ancienne.
local function ReadInto(values, getter)
	local got = 0
	for _, f in ipairs(fields) do
		if f.valid == nil then f.valid = C_AchievementInfo.IsValidAchievement(f.id) and true or false end
		local n = f.valid and R.Number((getter(f.id)), f.money)
		if n then values[f.key], got = n, got + 1 end
	end
	return got
end

---------------------------------------------------------------- personnages
function R.Store()
	local s = ns.db.report or {}
	ns.db.report = s
	s.chars, s.runs, s.matches = s.chars or {}, s.runs or {}, s.matches or {}
	return s
end

local function FullName(unit)
	local first, surname = UnitNameUnmodified(unit)
	first, surname = ns.Readable(first), ns.Readable(surname)
	if not first then return end
	return surname and surname ~= "" and first .. " " .. surname or first
end

R.FullName = FullName

-- Jour local, en nombre entier.
function R.Day(at)
	local d = date("*t", at)
	if type(d) ~= "table" then return math.floor((at or time()) / 86400) end
	return math.floor(time({ year = d.year, month = d.month, day = d.day, hour = 12 }) / 86400)
end

local function Sheet(unit)
	local guid = ns.Readable(UnitGUID(unit))
	if not guid then return end
	local chars = R.Store().chars
	local c = chars[guid] or { values = {} }
	chars[guid] = c
	c.name = FullName(unit) or c.name or "?"
	c.class = ns.Readable((select(2, UnitClass(unit)))) or c.class
	c.level = ns.Readable(UnitLevel(unit)) or c.level
	c.faction = ns.Readable((UnitFactionGroup(unit))) or c.faction
	return c, guid
end

local mine, myGuid
function R.Mine()
	if not mine then
		mine, myGuid = Sheet("player")
		if not mine then return end
		mine.own = true
	end
	mine.life, mine.gold, mine.marks, mine.best = mine.life or {}, mine.gold or {}, mine.marks or {}, mine.best or {}
	return mine, myGuid
end

-- Une photo par jour (la première), pour pouvoir dire « +12 depuis hier ». 31 jours gardés.
local KEPT = 31
local function Mark(c)
	local day, last = R.Day(), c.marks[#c.marks]
	if last and last.day == day then return end
	local copy = {}
	for k, v in pairs(c.values) do if v ~= 0 then copy[k] = v end end
	table.insert(c.marks, { day = day, values = copy })
	while #c.marks > KEPT do table.remove(c.marks, 1) end
end

function R.Capture()
	local c = R.Mine()
	if not c or not GetStatistic then return end
	Sheet("player")
	c.money = ns.Readable(GetMoney()) or c.money
	if ReadInto(c.values, GetStatistic) == 0 then return end
	-- Le rang JcJ de Forever est une faction de renom (numéro lu dans PVPRankFrame.lua du jeu).
	local rank = C_MajorFactions and C_MajorFactions.GetMajorFactionProgressionInfo and ns.Readable(C_MajorFactions.GetMajorFactionProgressionInfo(2800))
	c.rank = rank and ns.Readable(rank.renownLevel) or c.rank
	c.at = time()
	Mark(c)
end

-- Ce qui a changé depuis « days » jours (0 : aujourd'hui).
function R.Gain(c, key, days)
	local since = R.Day() - days
	for _, m in ipairs(c.marks or {}) do
		if m.day >= since then return (c.values[key] or 0) - (m.values[key] or 0) end
	end
	return 0
end

---------------------------------------------------------------- fiche d'un autre joueur
local asked
local function EndInspect(text)
	local a = asked
	asked = nil
	if not a then return end
	ClearAchievementComparisonUnit()
	-- La fenêtre des hauts faits du jeu ne supporte pas une réponse qu'elle n'a pas demandée : on l'a mise de côté.
	if a.quiet then a.quiet:RegisterEvent("INSPECT_ACHIEVEMENT_READY") end
	if text then ns.Print(text) end
	R.Changed(text == nil and a.guid or nil)
end

function R.Inspect(unit)
	local guid = UnitExists(unit) and ns.Readable(UnitGUID(unit))
	if not guid or not UnitIsPlayer(unit) then return ns.Print(L["cible d'abord un joueur proche."]) end
	if UnitIsUnit(unit, "player") then R.Capture(); return R.Changed(guid) end
	if InCombatLockdown() then return ns.Print(L["impossible en combat, réessaie juste après."]) end
	if AchievementFrame and AchievementFrame:IsShown() then return ns.Print(L["ferme d'abord la fenêtre des hauts faits."]) end
	if not CanInspect(unit, false) then return ns.Print(L["ce joueur est trop loin pour être regardé."]) end
	EndInspect()
	asked = { guid = guid, unit = unit }
	local frame = AchievementFrameComparison
	if frame and frame:IsEventRegistered("INSPECT_ACHIEVEMENT_READY") then
		frame:UnregisterEvent("INSPECT_ACHIEVEMENT_READY")
		asked.quiet = frame
	end
	SetAchievementComparisonUnit(unit)
	local this = asked
	C_Timer.After(10, function() if asked == this then EndInspect(L["ce joueur n'a pas répondu. Rapproche-toi et réessaie."]) end end)
end

ns.On("INSPECT_ACHIEVEMENT_READY", function(guid)
	if not asked or ns.Readable(guid) ~= asked.guid then return end
	if ns.Readable(UnitGUID(asked.unit)) ~= asked.guid then return EndInspect(L["tu as changé de cible."]) end
	local c = Sheet(asked.unit)
	local got = ReadInto(c.values, GetComparisonStatistic)
	c.at = time()
	EndInspect(got == 0 and L["le jeu n'a rien envoyé pour ce joueur."] or nil)
end)

---------------------------------------------------------------- or : d'où il vient, où il part
R.GAINS = { { "loot", L["Butin"], "INV_Misc_Bag_10" }, { "quest", L["Quêtes"], "INV_Misc_Note_02" }, { "sell", L["Ventes aux marchands"], "INV_Misc_Bag_08" },
	{ "auction", L["Hôtel des ventes"], "INV_Misc_Coin_02" }, { "mail", L["Courrier"], "INV_Letter_15" }, { "trade", L["Échanges"], "INV_Misc_GroupLooking" } }
R.COSTS = { { "repair", L["Réparations"], "Trade_BlackSmithing" }, { "buy", L["Achats aux marchands"], "INV_Misc_Bag_08" }, { "auction", L["Hôtel des ventes"], "INV_Misc_Coin_02" },
	{ "learn", L["Maîtres et sorts"], "INV_Misc_Book_09" }, { "fly", L["Vols"], "Ability_Mount_Wyvern_01" }, { "mail", L["Courrier"], "INV_Letter_15" },
	{ "trade", L["Échanges"], "INV_Misc_GroupLooking" }, { "other", L["Autres"], "INV_Misc_QuestionMark" } }

local wallet, place, leftAt = nil, nil, 0
local repair, quest, sale     -- montants attendus : { montant, heure }
local lastLoot                -- dernier gain rangé en butin, si la quête s'annonce après
local function Fresh(e, delay) return e and GetTime() - e.at <= (delay or 3) end

local function Book(side, key, amount)
	if amount == 0 then return end
	local c = R.Mine()
	if not c then return end
	local day = R.Day()
	local d = c.gold[day] or { plus = {}, minus = {} }
	c.gold[day] = d
	d[side][key] = (d[side][key] or 0) + amount
	for old in pairs(c.gold) do if old < day - 60 then c.gold[old] = nil end end
end

local SELL = { merchant = "sell", auction = "auction", mail = "mail", trade = "trade" }
local SPEND = { merchant = "buy", auction = "auction", mail = "mail", trade = "trade", trainer = "learn", taxi = "fly" }
local function Money()
	local now = ns.Readable(GetMoney())
	if not now then return end
	local delta = wallet and now - wallet or 0
	wallet = now
	if delta == 0 or not ns.Active(KEY) then return end
	-- Certains paiements arrivent juste après la fermeture de la fenêtre (les vols).
	local where = place or GetTime() - leftAt <= 2 and R.left or nil
	if where == "merchant" and Fresh(repair) and delta >= -repair.amount and delta ~= 0 then
		-- Réparation, seule ou regroupée par le jeu avec la vente des objets gris.
		local rest = delta + repair.amount
		if delta < 0 then
			Book("minus", "repair", repair.amount)
			repair = nil
			delta = rest
		end
	end
	if delta > 0 then
		if Fresh(quest) then
			local part = math.min(delta, quest.amount)
			Book("plus", "quest", part)
			quest, delta = nil, delta - part
		end
		if where == "mail" and Fresh(sale, 5) then
			local part = math.min(delta, sale.amount)
			Book("plus", "auction", part)
			sale, delta = nil, delta - part
		end
		local key = SELL[where] or "loot"
		Book("plus", key, delta)
		lastLoot = key == "loot" and { amount = delta, at = GetTime() } or nil
	elseif delta < 0 then
		Book("minus", SPEND[where] or "other", -delta)
	end
	R.Changed()
end
ns.On("PLAYER_MONEY", Money)

for event, key in pairs({ MERCHANT_SHOW = "merchant", AUCTION_HOUSE_SHOW = "auction", MAIL_SHOW = "mail", TRADE_SHOW = "trade", TRAINER_SHOW = "trainer", TAXIMAP_OPENED = "taxi" }) do
	ns.On(event, function() place = key end)
end
for event, key in pairs({ MERCHANT_CLOSED = "merchant", AUCTION_HOUSE_CLOSED = "auction", MAIL_CLOSED = "mail", TRADE_CLOSED = "trade", TRAINER_CLOSED = "trainer", TAXIMAP_CLOSED = "taxi" }) do
	ns.On(event, function()
		if place == key then place, R.left, leftAt = nil, key, GetTime() end
	end)
end
hooksecurefunc("RepairAllItems", function(guild)
	local cost = not guild and ns.Readable((GetRepairAllCost()))
	if cost and cost > 0 then repair = { amount = cost, at = GetTime() } end
end)
hooksecurefunc("TakeInboxMoney", function(index)
	if not GetInboxInvoiceInfo or ns.Readable((GetInboxInvoiceInfo(index))) ~= "seller" then return end
	local amount = ns.Readable((select(5, GetInboxHeaderInfo(index))))
	if amount and amount > 0 then sale = { amount = amount, at = GetTime() } end
end)
ns.On("QUEST_TURNED_IN", function(_, _, amount)
	amount = ns.Readable(amount) or 0
	if amount <= 0 or not ns.Active(KEY) then return end
	-- L'or peut arriver avant ou après l'annonce de la quête.
	if Fresh(lastLoot, 1) and lastLoot.amount == amount then
		Book("plus", "loot", -amount)
		Book("plus", "quest", amount)
		lastLoot = nil
	else
		quest = { amount = amount, at = GetTime() }
	end
end)

-- Totaux sur « days » jours (0 : aujourd'hui) : gains, dépenses, et leur détail.
function R.Gold(c, days)
	local since, out = R.Day() - days, { plus = {}, minus = {}, gained = 0, spent = 0 }
	for day, d in pairs(c.gold or {}) do
		if day >= since then
			for k, v in pairs(d.plus) do out.plus[k], out.gained = (out.plus[k] or 0) + v, out.gained + v end
			for k, v in pairs(d.minus) do out.minus[k], out.spent = (out.minus[k] or 0) + v, out.spent + v end
		end
	end
	return out
end

---------------------------------------------------------------- combats
-- Le compteur de dégâts du jeu ne se laisse lire qu'une fois le combat fini.
R.TYPES = {
	{ "damage", L["Dégâts"], "DamageDone", "INV_Sword_27" }, { "heal", L["Soins"], "HealingDone", "Spell_Holy_FlashHeal" }, { "taken", L["Dégâts subis"], "DamageTaken", "INV_Shield_06" },
	{ "avoid", L["Évitables"], "AvoidableDamageTaken", "Spell_Fire_Fire" }, { "kick", "Interrupts", "Interrupts", "Ability_Kick" },
	{ "dispel", L["Dissipations"], "Dispels", "Spell_Holy_DispelMagic" }, { "dead", L["Morts"], "Deaths", "Ability_Rogue_FeignDeath" },
}
local KIND = {}
for _, t in ipairs(R.TYPES) do KIND[t[1]] = t[3] end

function R.MeterOn()
	return C_DamageMeter and C_CVar.GetCVar("damageMeterEnabled") == "1" and C_DamageMeter.IsDamageMeterAvailable() or false
end

-- Classement d'un combat (« Current » : le dernier, « Overall » : l'ensemble). nil si le jeu cache encore les chiffres.
function R.Ranking(scope, key)
	if not C_DamageMeter or InCombatLockdown() then return end
	local s = C_DamageMeter.GetCombatSessionFromType(Enum.DamageMeterSessionType[scope], Enum.DamageMeterType[KIND[key]])
	s = ns.Readable(s)
	local sources = s and ns.Readable(s.combatSources)
	if not sources then return end
	local list, by, total = {}, {}, 0
	for _, e in ipairs(sources) do
		local name, amount, rate = ns.Readable(e.name), ns.Readable(e.totalAmount), ns.Readable(e.amountPerSecond)
		if not name or not amount then return end
		if key == "dead" then amount, rate = 1, 0 end -- une ligne par mort
		if e.classFilename and e.classFilename ~= "" then
			local p = by[name]
			if not p then
				p = { name = name, class = e.classFilename, me = e.isLocalPlayer or nil, guid = ns.Readable(e.sourceGUID), amount = 0, rate = 0 }
				by[name] = p
				table.insert(list, p)
			end
			p.amount, p.rate, total = p.amount + amount, p.rate + (rate or 0), total + amount
		end
	end
	table.sort(list, function(a, b)
		if a.amount ~= b.amount then return a.amount > b.amount end
		return a.name < b.name
	end)
	return list, total, ns.Readable(s.durationSeconds)
end

-- Les sorts d'un joueur, du plus fort au plus faible.
function R.Spells(scope, key, guid)
	if not guid or key == "dead" or InCombatLockdown() then return {} end
	local s = ns.Readable(C_DamageMeter.GetCombatSessionSourceFromType(Enum.DamageMeterSessionType[scope], Enum.DamageMeterType[KIND[key]], guid))
	local out, by = {}, {}
	for _, e in ipairs(s and ns.Readable(s.combatSpells) or {}) do
		local id, amount = ns.Readable(e.spellID), ns.Readable(e.totalAmount)
		if id and amount then
			if not by[id] then
				by[id] = { id = id, amount = 0 }
				table.insert(out, by[id])
			end
			by[id].amount = by[id].amount + amount
		end
	end
	table.sort(out, function(a, b) return a.amount > b.amount end)
	return out
end

---------------------------------------------------------------- donjons
local RUNS = 60
-- Total des boss de fin vaincus ; nil si le jeu cache un des chiffres.
local function BossTotal()
	local n = 0
	for _, b in ipairs(R.BOSSES) do
		if C_AchievementInfo.IsValidAchievement(b[1]) then
			local raw = GetStatistic(b[1])
			if canaccessvalue and not canaccessvalue(raw) then return end
			n = n + (R.Number(raw) or 0)
		end
	end
	return n
end

local bosses -- total des boss de fin, lu en entrant
local function Inside()
	local name, kind, _, _, _, _, _, instance = GetInstanceInfo()
	kind = ns.Readable(kind)
	if kind == "party" or kind == "raid" then return ns.Readable(instance), ns.Readable(name) or L["Donjon"] end
end

-- Le passage en cours. Revenir dans l'heure dans le même donjon le continue, sauf si son boss de fin est mort.
local function Run()
	local c, guid = R.Mine()
	local instance, name = Inside()
	if not c or not instance then return end
	local runs = R.Store().runs
	local run = runs[#runs]
	if not run or run.owner ~= guid or run.instance ~= instance or run.done and run.left or time() - run.last > 3600 then
		run = { owner = guid, hero = c.name, instance = instance, place = name, at = time(), last = time(), time = 0, bosses = 0, players = {} }
		table.insert(runs, run)
		while #runs > RUNS do table.remove(runs, 1) end
		bosses = BossTotal()
	end
	run.last = time()
	return run
end

function R.People(run)
	local n = 0
	for _ in pairs(run.players) do n = n + 1 end
	return n
end

-- Classement d'un passage sur un critère, du meilleur au moins bon (les zéros sont écartés).
function R.Order(run, key)
	local list, total = {}, 0
	for name, p in pairs(run.players) do
		local amount = p[key] or 0
		if amount > 0 then
			table.insert(list, { name = name, class = p.class, me = p.me, amount = amount })
			total = total + amount
		end
	end
	table.sort(list, function(a, b)
		if a.amount ~= b.amount then return a.amount > b.amount end
		return a.name < b.name
	end)
	return list, total
end

local function ShowCard(run)
	if run.shown or R.People(run) < 2 then return end
	run.shown = true
	R.Finished(run)
end

-- Ajoute ce qui s'est passé depuis la dernière lecture : au personnage, et au donjon en cours.
local function Pump()
	if not ns.Active(KEY) or not R.MeterOn() then return true end
	local c = R.Mine()
	if not c or InCombatLockdown() then return false end
	local now, length = {}, nil
	for _, t in ipairs(R.TYPES) do
		local list, _, seconds = R.Ranking("Overall", t[1])
		if not list then return false end
		length = length or seconds
		for _, p in ipairs(list) do
			local one = now[p.name] or { class = p.class, me = p.me }
			now[p.name] = one
			one[t[1]] = p.amount
		end
	end
	local seen, run = c.seen or {}, Run()
	local function Since(value, before)
		value, before = value or 0, before or 0
		return value >= before and value - before or value
	end
	for name, p in pairs(now) do
		local before = seen[name] or {}
		for _, t in ipairs(R.TYPES) do
			local key = t[1]
			local more = Since(p[key], before[key])
			if more > 0 then
				if p.me then c.life[key] = (c.life[key] or 0) + more end
				if run then
					local mate = run.players[name] or { class = p.class, me = p.me }
					run.players[name] = mate
					mate[key] = (mate[key] or 0) + more
				end
			end
		end
	end
	if run then run.time = run.time + Since(length, seen["*"] and seen["*"].time) end
	c.life.since = c.life.since or time()
	now["*"] = { time = length or 0 }
	c.seen = now
	-- Records : seulement sur un vrai combat, pas sur un lapin.
	for _, key in ipairs({ "damage", "heal" }) do
		local list, _, seconds = R.Ranking("Current", key)
		for _, p in ipairs(list or {}) do
			if p.me and (seconds or 0) >= 8 then
				c.best[key] = math.max(c.best[key] or 0, p.rate)
				c.best[key .. "Fight"] = math.max(c.best[key .. "Fight"] or 0, p.amount)
			end
		end
	end
	return true
end
R.Pump = Pump

local waiting = false
local function After(tries)
	if waiting then return end
	waiting = true
	C_Timer.After(1, function()
		waiting = false
		if not ns.Active(KEY) then return end
		if not Pump() then
			-- Un équipier se bat encore : on réessaie un peu, sinon ce sera après le prochain combat.
			if tries > 0 and not InCombatLockdown() then After(tries - 1) end
			return
		end
		local runs = R.Store().runs
		local run = runs[#runs]
		if run and run.owner == myGuid and not run.shown then
			-- Fini : boss de fin mort, ou sorti vivant après au moins un boss.
			if run.done or not Inside() and run.bosses > 0 and not UnitIsDeadOrGhost("player") then ShowCard(run) end
		end
		R.Changed()
	end)
end

ns.On("PLAYER_REGEN_ENABLED", function() After(8) end)
ns.On("DAMAGE_METER_RESET", function()
	local c = ns.db and ns.Active(KEY) and R.Mine()
	if c then c.seen = nil end
end)
ns.On("ENCOUNTER_END", function(_, name, _, _, success)
	if not ns.Active(KEY) or ns.Readable(success) ~= 1 then return end
	local run = Run()
	if not run then return end
	run.bosses = run.bosses + 1
	run.boss = ns.Readable(name) or run.boss
	-- Le compteur « boss de fin » du jeu avance peu après : c'est lui qui dit que le donjon est terminé.
	C_Timer.After(3, function()
		local total = BossTotal()
		if bosses and total and total > bosses then run.done = true end
		After(8)
	end)
end)
ns.On("LFG_COMPLETION_REWARD", function()
	local run = ns.Active(KEY) and Run()
	if run then
		run.done = true
		After(8)
	end
end)

---------------------------------------------------------------- champs de bataille
-- Une ligne par partie. Le jeu cache le tableau des scores aux addons pendant la partie : tout se lit à la fin.
-- result : "won", "lost", "draw", ou "left" (sorti, ou déconnecté, avant la fin).
local MATCHES = 1000
local function Score(info, key) return ns.Readable(info[key]) end

local function Keep(match)
	local list = R.Store().matches
	table.insert(list, match)
	while #list > MATCHES do table.remove(list, 1) end
	R.Changed()
end

-- La partie où l'on est, gardée dans les réglages : un /reload ne la perd pas.
local function Match()
	local name, kind, _, _, _, _, _, map = GetInstanceInfo()
	name, kind, map = ns.Readable(name), ns.Readable(kind), ns.Readable(map)
	if kind ~= "pvp" or not map then return end
	local c, guid = R.Mine()
	if not c then return end
	local m = c.match
	if not m or m.map ~= map or m.over and not C_PvP.IsMatchComplete() then
		if C_PvP.IsMatchComplete() then return end -- arrivé après la fin : rien à compter
		m = { owner = guid, map = map, place = name, at = time() }
		c.match = m
	end
	return m, c, guid
end

local function Finish(winner, seconds, tries)
	local m, c, guid = Match()
	if not m or m.over then return end
	local side = ns.Readable(GetBattlefieldArenaFaction())
	winner = ns.Readable(winner) or ns.Readable(C_PvP.GetActiveMatchWinner())
	-- Le résultat est mis de côté tout de suite : sortir avant l'arrivée des scores ne doit pas passer pour un abandon.
	m.ended = true
	if winner and side then m.result = winner == side and "won" or winner == (side + 1) % 2 and "lost" or "draw" end
	seconds = ns.Readable(seconds) or ns.Readable(C_PvP.GetActiveMatchDuration())
	m.time = m.time or seconds and seconds > 0 and seconds or time() - m.at
	local info = ns.Readable(C_PvP.GetScoreInfoByPlayerGuid(guid))
	local ready = info and Score(info, "killingBlows") and Score(info, "damageDone")
	if (not ready or not m.result) and tries > 0 then
		RequestBattlefieldScoreData()
		C_Timer.After(1, function() Finish(winner, seconds, tries - 1) end)
		return
	end
	m.over = true
	if not m.result then return end -- sans résultat sûr, mieux vaut ne rien noter
	local one = { owner = guid, map = m.map, place = m.place, at = m.at, time = m.time, result = m.result }
	if ready then
		one.blows, one.kills, one.deaths = Score(info, "killingBlows"), Score(info, "honorableKills"), Score(info, "deaths")
		one.damage, one.heal, one.honor = Score(info, "damageDone"), Score(info, "healingDone"), Score(info, "honorGained")
		for _, s in ipairs(ns.Readable(info.stats) or {}) do
			local label, n = ns.Readable(s.name), ns.Readable(s.pvpStatValue)
			if label and label ~= "" and n and n > 0 then
				one.goals = one.goals or {}
				table.insert(one.goals, { label, n })
			end
		end
	end
	Keep(one)
	-- Les compteurs du jeu avancent un peu après la fin.
	C_Timer.After(4, function() if ns.Active(KEY) then R.Capture(); R.Changed() end end)
end

ns.On("PVP_MATCH_COMPLETE", function(winner, seconds) if ns.Active(KEY) then Finish(winner, seconds, 6) end end)
ns.On("PLAYER_ENTERING_WORLD", function()
	if not ns.Active(KEY) then return end
	if Match() then
		if C_PvP.IsMatchComplete() then Finish(nil, nil, 6) end
		return
	end
	local c = R.Mine()
	local kind = ns.Readable((select(2, GetInstanceInfo())))
	if not c or not c.match or kind == "pvp" then return end
	local m = c.match
	c.match = nil
	if not m.over and (m.result or not m.ended) then Keep({ owner = m.owner, map = m.map, place = m.place, at = m.at, time = m.time or 0, result = m.result or "left" }) end
end)

-- Bilan d'une liste de parties, de la plus ancienne à la plus récente.
function R.Sum(list)
	local o = { won = 0, lost = 0, draw = 0, left = 0, scored = 0, timed = 0, time = 0, streak = 0, best = 0,
		blows = 0, kills = 0, deaths = 0, damage = 0, heal = 0, honor = 0, top = {} }
	for _, m in ipairs(list) do
		o[m.result] = o[m.result] + 1
		-- Série : positive en victoires, négative en défaites. Un match nul ou une partie quittée ne la change pas.
		if m.result == "won" then
			o.streak = o.streak > 0 and o.streak + 1 or 1
			o.best = math.max(o.best, o.streak)
		elseif m.result == "lost" then
			o.streak = o.streak < 0 and o.streak - 1 or -1
		end
		if m.time > 0 then o.time, o.timed = o.time + m.time, o.timed + 1 end
		if m.blows then
			o.scored = o.scored + 1
			for _, key in ipairs({ "blows", "kills", "deaths", "damage", "heal", "honor" }) do
				local n = m[key] or 0
				o[key] = o[key] + n
				if n > (o.top[key] or 0) then o.top[key] = n end
			end
		end
	end
	o.total = #list
	o.rate = o.won + o.lost > 0 and o.won / (o.won + o.lost) or nil
	return o
end

---------------------------------------------------------------- démarrage
-- Reprend une fois les fiches déjà enregistrées par Forever IRS (toi et les joueurs regardés).
local IRS = { kills = "kills", critters = "critters", quests = "quests", questsAbandoned = "dropped", deaths = "deaths", falling = "falling", peakGold = "peak", acquired = "acquired",
	killingBlows = "blows", dungeons = "dungeons", flights = "flights", hearth = "hearth", summons = "summons", factions = "factions", honorKills = "honor", bgPlayed = "bg", bgWon = "bgWon",
	duelsWon = "duelsWon", duelsLost = "duelsLost", pvpDeaths = "killed", looted = "looted", questGold = "questGold", vendors = "vendors", auctions = "auctions", travel = "travel",
	food = "food", drinks = "drinks", healthPotions = "potions", bandages = "bandages", epics = "epics", mounts = "mounts", camped = "camped", dungeonDeaths = "dungeonDeaths",
	alchemy = "alchemy", blacksmithing = "smith", enchanting = "enchant", engineering = "engineer", herbalism = "herbs", leatherworking = "leather", mining = "mining", skinning = "skinning",
	tailoring = "tailor", firstAid = "aid", cooking = "cooking", fishing = "fishing", leatherworkingPatterns = "rLeather", cookingRecipes = "rCooking", firstAidManuals = "rAid",
	smeltingRecipes = "rSmelt", fishCaught = "fish" }
local function Import()
	local store, old = R.Store(), type(ForeverIRSDB) == "table" and ForeverIRSDB.characters
	if store.imported or type(old) ~= "table" then return end
	store.imported = true
	local count = 0
	for guid, e in pairs(old) do
		local s = type(e) == "table" and type(e.snapshots) == "table" and e.snapshots[#e.snapshots]
		if s and not store.chars[guid] and type(s.values) == "table" then
			local c = { name = s.name, class = s.classFile, level = s.level, faction = s.faction, own = s.own or nil, at = s.at, values = {} }
			for from, to in pairs(IRS) do
				local v = s.values[from]
				if type(v) == "table" and type(v.number) == "number" then c.values[to] = v.number end
			end
			store.chars[guid] = c
			count = count + 1
		end
	end
	if count > 0 then ns.Print((L["Bilan : %d %s de Forever IRS."]):format(count, count > 1 and L["fiches reprises"] or L["fiche reprise"])) end
end

function R.Start()
	wallet = ns.Readable(GetMoney())
	Import()
	C_Timer.After(5, function() if ns.Active(KEY) then R.Capture(); R.Changed() end end)
end

ns.On("PLAYER_ENTERING_WORLD", function(first)
	if not ns.Active(KEY) then return end
	wallet = ns.Readable(GetMoney()) or wallet
	local c = R.Mine()
	if c and ns.Readable(first) then c.seen = nil end -- nouvelle connexion : le compteur du jeu repart de zéro
	if c and Inside() then
		bosses = BossTotal()
	elseif not UnitIsDeadOrGhost("player") then
		local runs = R.Store().runs
		if runs[#runs] then runs[#runs].left = true end
	end
	After(8)
end)
ns.On("PLAYER_LOGOUT", function() if ns.Active(KEY) then R.Capture() end end)
local soon = false
ns.On("CRITERIA_UPDATE", function()
	if soon or not ns.Active(KEY) or not (R.Visible and R.Visible()) then return end
	soon = true
	C_Timer.After(2, function()
		soon = false
		R.Capture()
		R.Changed()
	end)
end)
