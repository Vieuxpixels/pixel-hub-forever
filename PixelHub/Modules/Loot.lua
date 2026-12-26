-- Butin : qui a choisi Besoin ou Cupidité, les jets, le gagnant, et l'historique de tes donjons.
-- Lecture seule : ce module ne choisit et ne ramasse jamais rien à ta place.
-- Source : l'historique de butin du jeu (C_LootHistory), sinon les lignes de butin du chat.
local _, ns = ...
local L = ns.L
local C = ns.C
local KEY = "loot"
local NEED, OFF, GREED, WAIT, PASS = 1, 2, 3, 4, 5
local PICKS = {
	[NEED] = { name = L["Besoin"], icon = "lootroll-toast-icon-need-up", rgb = { 0.45, 0.90, 0.45 } },
	[OFF] = { name = L["Besoin (2e spé)"], icon = "lootroll-toast-icon-need-up", rgb = { 0.62, 0.82, 0.50 } },
	[GREED] = { name = L["Cupidité"], icon = "lootroll-toast-icon-greed-up", rgb = { 1, 0.80, 0.30 } },
	[WAIT] = { name = L["Réfléchit"], rgb = { 0.62, 0.60, 0.56 } },
	[PASS] = { name = L["Passe"], icon = "lootroll-toast-icon-pass-up", rgb = { 0.62, 0.60, 0.56 } },
}
-- Un gagnant annoncé sans que son choix soit connu.
local BLANK = { name = L["Gagnant"], rgb = { 1, 0.82, 0.36 } }
local function Pick(p) return p.won and p.pick == WAIT and BLANK or PICKS[p.pick] end
local CARDS, LINES = 3, 5     -- objets affichés en même temps, joueurs par objet
local CARD_W, LINE = 340, 18
local HOLD, LONG = 15, 40     -- secondes d'affichage d'un résultat
local MOST = 200              -- jets gardés dans l'historique

local drops = {}              -- jets en cours et résultats récents, du plus ancien au plus récent
local panel, window
local Changed                 -- plus bas : redessine

---------------------------------------------------------------- joueurs
local function FullName(unit)
	local first, surname = UnitNameUnmodified(unit)
	first, surname = ns.Readable(first), ns.Readable(surname)
	if not first then return end
	return surname and surname ~= "" and first .. " " .. surname or first
end

local myName -- en donjon le jeu peut cacher les noms : on garde le dernier lu
local function Me()
	myName = FullName("player") or myName
	return myName or L["Toi"]
end

-- La classe d'un membre du groupe, pour la couleur de son nom.
local function ClassOf(name)
	local raid, count = IsInRaid(), GetNumGroupMembers() or 0
	for i = 1, count do
		local unit = (raid and "raid" or "party") .. i
		if FullName(unit) == name then return ns.Readable((select(2, UnitClass(unit)))) end
	end
end

local function Colored(p)
	local color = p.class and RAID_CLASS_COLORS[p.class]
	local name = p.me and L["Toi"] or p.name
	return color and ("|cff%02x%02x%02x%s|r"):format(color.r * 255, color.g * 255, color.b * 255, name) or name
end

---------------------------------------------------------------- objets en jeu
local function ItemId(link) return link and tonumber(link:match("item:(%d+)")) end

local function Describe(drop, link)
	drop.link = link or drop.link
	drop.id = ItemId(drop.link) or drop.id
	if not drop.link then return end
	local name, _, quality = C_Item.GetItemInfo(drop.link)
	drop.name = name or drop.name or drop.link:match("%[(.-)%]")
	drop.quality = quality or drop.quality
	drop.icon = drop.icon or C_Item.GetItemIconByID(drop.id)
end

local function NewDrop(link)
	local drop = { players = {}, seen = GetTime() }
	Describe(drop, link)
	table.insert(drops, drop)
	return drop
end

local function Player(drop, name)
	local p = drop.players[name]
	if not p then
		p = { name = name, pick = WAIT }
		drop.players[name] = p
	end
	return p
end

-- Du meilleur au moins bon : gagnant, choix, puis jet.
local function Ranked(players)
	local list = {}
	for _, p in pairs(players) do table.insert(list, p) end
	table.sort(list, function(a, b)
		if (a.won or false) ~= (b.won or false) then return a.won or false end
		if a.pick ~= b.pick then return a.pick < b.pick end
		if (a.roll or 0) ~= (b.roll or 0) then return (a.roll or 0) > (b.roll or 0) end
		return a.name < b.name
	end)
	return list
end

---------------------------------------------------------------- historique
local function Store()
	ns.db.loot = ns.db.loot or { log = {}, run = 0 }
	return ns.db.loot
end

-- Un nouveau donjon commence une nouvelle série ; y revenir après une mort la continue.
local function Where()
	local store = Store()
	local name, kind, _, _, _, _, _, instance = GetInstanceInfo()
	name, kind, instance = ns.Readable(name), ns.Readable(kind), ns.Readable(instance)
	if kind == "party" or kind == "raid" then
		if store.instance ~= instance or time() - (store.last or 0) > 7200 then
			store.run = store.run + 1
			store.instance, store.place = instance, name or L["Donjon"]
		end
		store.last = time()
		return store.run, store.place
	end
	return 0, ns.Readable(GetRealZoneText()) or L["Dehors"]
end

local function Save(drop)
	if drop.test then return end
	local store, entry = Store(), drop.entry
	if not entry then
		-- Après un /reload, le jeu peut renvoyer un résultat déjà noté.
		for i = #store.log, math.max(1, #store.log - 40), -1 do
			if drop.stamp and store.log[i].stamp == drop.stamp then entry = store.log[i] end
		end
	end
	if not entry then
		local run, place = Where()
		entry = { at = time(), run = run, place = place, stamp = drop.stamp }
		table.insert(store.log, entry)
		while #store.log > MOST do table.remove(store.log, 1) end
	end
	drop.entry = entry
	entry.link, entry.name, entry.quality, entry.boss = drop.link, drop.name, drop.quality, drop.boss
	entry.rolls = {}
	for _, p in ipairs(Ranked(drop.players)) do
		if p.pick ~= WAIT or p.won then
			table.insert(entry.rolls, { name = p.name, class = p.class, pick = p.pick, roll = p.roll, won = p.won, me = p.me })
		end
	end
end

local function Finish(drop)
	Save(drop) -- les jets peuvent arriver juste après le nom du gagnant : on complète
	if drop.done then return end
	drop.done, drop.open = GetTime(), nil
	local best = Ranked(drop.players)[1]
	if best and best.won and best.me then ns.Play("loot", drop.quality) end
end

---------------------------------------------------------------- source 1 : l'historique du jeu
local STATE -- état du jeu -> notre choix
local function FromHistory(encounter, key)
	if not ns.Active(KEY) then return end
	local info = C_LootHistory.GetSortedInfoForDrop(encounter, key)
	local link = info and ns.Readable(info.itemHyperlink)
	if not link then return end
	if not STATE then
		local e = Enum.EncounterLootDropRollState
		STATE = { [e.NeedMainSpec] = NEED, [e.NeedOffSpec] = OFF, [e.Transmog] = GREED, [e.Greed] = GREED, [e.NoRoll] = WAIT, [e.Pass] = PASS }
	end
	local tag, id, drop = encounter .. ":" .. key, ItemId(link), nil
	for _, d in ipairs(drops) do
		if d.tag == tag then drop = d end
	end
	for _, d in ipairs(drops) do -- la fenêtre du jeu ou le chat l'ont annoncé avant : c'est le même objet
		if not drop and not d.tag and d.id == id and (not d.done or GetTime() - d.done < 5) then drop = d end
	end
	local winner, passed = info.winner, ns.Readable(info.allPassed)
	local start, length = ns.Readable(info.startTime), ns.Readable(info.duration)
	local stamp = tag .. ":" .. tostring(start)
	if not drop then
		-- Résultat d'avant le /reload : déjà noté, inutile de le remontrer.
		for _, e in ipairs(Store().log) do if e.stamp == stamp then return end end
		drop = NewDrop(link)
	end
	drop.tag, drop.stamp = tag, stamp
	Describe(drop, link)
	if not drop.boss then
		local fight = C_LootHistory.GetInfoForEncounter(encounter)
		drop.boss = fight and ns.Readable(fight.encounterName)
	end
	if not drop.ends and start and length and length > 0 then
		local unit = length > 1000 and 0.001 or 1 -- millisecondes ou secondes selon le client
		drop.length = length * unit
		drop.ends = GetTime() + (length - (C_LootHistory.GetLootHistoryTime() - start)) * unit
	end
	local players = {}
	for i, r in ipairs(info.rollInfos or {}) do
		local mine = ns.Readable(r.isSelf) == true
		local name = ns.Readable(r.playerName) or mine and Me() or L["Joueur "] .. i
		players[name] = {
			name = name, me = mine or nil, class = ns.Readable(r.playerClass), pick = STATE[ns.Readable(r.state)] or WAIT,
			roll = ns.Readable(r.roll), won = ns.Readable(r.isWinner) == true or nil,
		}
	end
	-- Une liste vide ou cachée ne remplace pas ce que le chat a dit.
	if next(players) then drop.players = players end
	local champion = winner and ns.Readable(winner.playerName)
	if champion then
		local p = Player(drop, champion)
		p.won, p.roll = true, p.roll or ns.Readable(winner.roll)
		p.class = p.class or ns.Readable(winner.playerClass)
		if p.pick == WAIT then p.pick = STATE[ns.Readable(winner.state)] or WAIT end
	end
	drop.passed = passed == true or nil
	if winner or drop.passed then Finish(drop) end
	Changed()
end

---------------------------------------------------------------- source 2 : les lignes du chat
-- Les phrases du jeu (dans ta langue) deviennent des motifs. « self » : la phrase parle de toi. Les plus précises d'abord.
local PHRASES = {
	-- Annonces abrégées, avec le jet : avant les autres, sinon « (Besoin - 54) » finirait dans le nom du joueur.
	{ "LOOT_ROLL_YOU_WON_NO_SPAM_NEED", "won", NEED, true }, { "LOOT_ROLL_YOU_WON_NO_SPAM_NEED_OFF_SPEC", "won", OFF, true }, { "LOOT_ROLL_YOU_WON_NO_SPAM_GREED", "won", GREED, true },
	{ "LOOT_ROLL_YOU_WON_NO_SPAM_DE", "won", GREED, true }, { "LOOT_ROLL_WON_NO_SPAM_NEED", "won", NEED }, { "LOOT_ROLL_WON_NO_SPAM_NEED_OFF_SPEC", "won", OFF },
	{ "LOOT_ROLL_WON_NO_SPAM_GREED", "won", GREED }, { "LOOT_ROLL_WON_NO_SPAM_DE", "won", GREED },
	{ "LOOT_ROLL_YOU_WON", "won", nil, true }, { "LOOT_ROLL_WON", "won" }, { "LOOT_ROLL_ALL_PASSED", "passed" },
	{ "LOOT_ROLL_NEED_SELF", "pick", NEED, true }, { "LOOT_ROLL_GREED_SELF", "pick", GREED, true }, { "LOOT_ROLL_TRANSMOG_SELF", "pick", GREED, true },
	{ "LOOT_ROLL_DISENCHANT_SELF", "pick", GREED, true }, { "LOOT_ROLL_PASSED_SELF_AUTO", "pick", PASS, true }, { "LOOT_ROLL_PASSED_SELF", "pick", PASS, true },
	{ "LOOT_ROLL_NEED", "pick", NEED }, { "LOOT_ROLL_GREED", "pick", GREED }, { "LOOT_ROLL_TRANSMOG", "pick", GREED }, { "LOOT_ROLL_DISENCHANT", "pick", GREED },
	{ "LOOT_ROLL_PASSED_AUTO", "pick", PASS }, { "LOOT_ROLL_PASSED_AUTO_FEMALE", "pick", PASS }, { "LOOT_ROLL_PASSED", "pick", PASS },
	{ "LOOT_ROLL_ROLLED_NEED_ROLE_BONUS", "pick", NEED }, { "LOOT_ROLL_ROLLED_NEED", "pick", NEED }, { "LOOT_ROLL_ROLLED_GREED", "pick", GREED },
	{ "LOOT_ROLL_ROLLED_TRANSMOG", "pick", GREED }, { "LOOT_ROLL_ROLLED_DE", "pick", GREED },
}
local patterns

-- Le lien [Butin] du début n'apporte rien et gêne la lecture.
local function Bare(text)
	return strtrim((text:gsub("|c[^|]-|HlootHistory:.-|h.-|h|r%s*:?%s*", ""):gsub("|HlootHistory:.-|h.-|h%s*:?%s*", "")))
end

local function Patterns()
	if patterns then return patterns end
	patterns = {}
	for _, p in ipairs(PHRASES) do
		local text = _G[p[1]]
		if type(text) == "string" then
			text = Bare(text):gsub("%%%d*%$?s", "\1"):gsub("%%%d*%$?d", "\2")
			text = text:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"):gsub("\1", "(.+)"):gsub("\2", "(%%d+)")
			table.insert(patterns, { "^" .. text .. "$", p[2], p[3], p[4] })
		end
	end
	return patterns
end

-- Renvoie ce que dit la ligne : { quoi, choix, moi, lien, joueur, jet }, ou nil si elle ne parle pas d'un jet.
local function Read(text)
	text = Bare(text)
	for _, p in ipairs(Patterns()) do
		local found = { text:match(p[1]) }
		if found[1] then
			local said = { kind = p[2], pick = p[3], me = p[4] }
			for _, part in ipairs(found) do
				if part:find("item:%d") then said.link = part
				elseif part:match("^%d+$") then said.roll = tonumber(part)
				else said.who = part end
			end
			if said.link and (said.me or said.who or said.kind == "passed") then return said end
		end
	end
end

local function FromChat(text)
	text = ns.Readable(text)
	if type(text) ~= "string" or not ns.Active(KEY) then return end
	local said = Read(text)
	if not said then return end
	local id, drop = ItemId(said.link), nil
	for _, d in ipairs(drops) do
		if d.id == id then
			if d.tag then return end -- l'historique du jeu suit déjà cet objet, en mieux
			if not d.done then drop = drop or d end
		end
	end
	drop = drop or NewDrop(said.link)
	Describe(drop, said.link)
	if said.kind == "passed" then
		drop.passed = true
		Finish(drop)
	else
		local me = said.me or said.who == Me()
		local p = Player(drop, me and Me() or said.who)
		p.me = me or nil
		p.class = p.class or (me and select(2, UnitClass("player"))) or ClassOf(p.name)
		p.pick, p.roll = said.pick or p.pick, said.roll or p.roll
		if said.kind == "won" then
			p.won = true
			Finish(drop)
		end
	end
	Changed()
end

---------------------------------------------------------------- fenêtres Besoin / Cupidité du jeu
local function Started(roll, length)
	if not ns.Active(KEY) then return end
	local icon, name, _, quality = GetLootRollItemInfo(roll)
	local link = GetLootRollItemLink and ns.Readable(GetLootRollItemLink(roll))
	if not link then -- autre façon de lire l'objet, si le client n'a pas la première
		local info = C_TooltipInfo.GetLootRollItem and C_TooltipInfo.GetLootRollItem(roll)
		link = info and ns.Readable(info.hyperlink)
	end
	if not link then return end
	local id, drop = ItemId(link), nil
	for _, d in ipairs(drops) do
		if not drop and d.id == id and not d.roll and not d.done then drop = d end
	end
	drop = drop or NewDrop(link)
	drop.roll, drop.open = roll, true
	drop.icon, drop.name, drop.quality = ns.Readable(icon) or drop.icon, ns.Readable(name) or drop.name, ns.Readable(quality) or drop.quality
	length = ns.Readable(length)
	if length then drop.length, drop.ends = length / 1000, GetTime() + length / 1000 end
	Changed()
end

ns.On("START_LOOT_ROLL", Started)
ns.On("LOOT_HISTORY_UPDATE_DROP", FromHistory)
ns.On("CHAT_MSG_LOOT", FromChat)
ns.On("CANCEL_LOOT_ROLL", function(roll)
	for _, d in ipairs(drops) do if d.roll == roll then d.open = nil end end
end)
ns.On("CANCEL_ALL_LOOT_ROLLS", function()
	for _, d in ipairs(drops) do d.open = nil end
end)
ns.On("PLAYER_ENTERING_WORLD", function()
	if ns.Active(KEY) then Me(); Where() end
end)

---------------------------------------------------------------- panneau à l'écran
local function ItemColor(quality)
	local color = ITEM_QUALITY_COLORS[quality or 1]
	return color and color.hex or "|cffffffff"
end

local function Tip(owner, link, rolls, boss)
	GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
	if link and not link:find("^test") then GameTooltip:SetHyperlink(link) else GameTooltip:SetText(L["Objet d'exemple"]) end
	if boss then GameTooltip:AddLine(boss, 0.72, 0.70, 0.65) end
	GameTooltip:AddLine(" ")
	for i, p in ipairs(rolls) do
		if i > 25 then GameTooltip:AddLine(L["et "] .. #rolls - 25 .. L[" autres"], 0.62, 0.60, 0.56) break end
		local pick = Pick(p)
		GameTooltip:AddDoubleLine((p.won and "|cffffd15c>|r " or "") .. Colored(p), pick.name .. (p.roll and "  " .. p.roll or ""), 1, 1, 1, unpack(pick.rgb))
	end
	GameTooltip:Show()
end

local function PickLine(parent, width)
	local line = CreateFrame("Frame", nil, parent)
	line:SetSize(width, LINE)
	line.gold = line:CreateTexture(nil, "BACKGROUND")
	line.gold:SetAllPoints()
	line.gold:SetColorTexture(1, 0.82, 0.25, 0.16)
	line.icon = line:CreateTexture(nil, "ARTWORK")
	line.icon:SetSize(15, 15)
	line.icon:SetPoint("LEFT", 6, 0)
	line.name = ns.Text(line, 12)
	line.name:SetPoint("LEFT", 27, 0)
	line.name:SetWidth(120)
	line.name:SetWordWrap(false)
	line.gain = ns.Text(line, 11, C.dim, "RIGHT") -- intérêt de l'objet pour ce joueur (module Équipement)
	line.gain:SetPoint("RIGHT", -128, 0)
	line.pick = ns.Text(line, 11, C.dim, "RIGHT")
	line.pick:SetPoint("RIGHT", -36, 0)
	line.roll = ns.Text(line, 13, C.gold, "RIGHT")
	line.roll:SetPoint("RIGHT", -8, 0)
	function line.Fill(p, link)
		line.gain:SetText(p.gain or ns.GearLabel(link, p.name, p.me) or "")
		local pick = Pick(p)
		line.gold:SetShown(p.won or false)
		line.icon:SetShown(pick.icon ~= nil)
		if pick.icon then line.icon:SetAtlas(pick.icon) end
		line.name:SetText(Colored(p))
		line.pick:SetText(pick.name)
		line.pick:SetTextColor(unpack(pick.rgb))
		line.roll:SetText(p.roll or "")
	end
	return line
end

local function Summary(drop, list)
	if drop.passed then return L["Tout le monde a passé"] end
	if list[1] and list[1].won then
		local p = list[1]
		return (p.me and L["|cff5ad973Tu as gagné !|r"] or L["Gagné par "] .. Colored(p)) .. (p.roll and " |cffffd15c(" .. p.roll .. ")|r" or "")
	end
	local waiting = 0
	for _, p in ipairs(list) do if p.pick == WAIT then waiting = waiting + 1 end end
	if #list == 0 then return L["En attente des choix..."] end
	return waiting == 0 and L["Tout le monde a choisi"] or (L["%d sur %d ont choisi"]):format(#list - waiting, #list)
end

local function Drop(drop)
	for i, d in ipairs(drops) do if d == drop then table.remove(drops, i) break end end
	Changed()
end

local function NewCard()
	local card = CreateFrame("Button", nil, panel)
	card:SetSize(CARD_W, 60)
	ns.Skin(card, false, 0.92)
	card.icon = ns.Icon(card, 34, "INV_Misc_QuestionMark")
	card.icon:SetPoint("TOPLEFT", 8, -8)
	card.name = ns.Text(card, 13)
	card.name:SetPoint("TOPLEFT", 50, -9)
	card.name:SetWidth(CARD_W - 84)
	card.name:SetWordWrap(false)
	card.sub = ns.Text(card, 12, C.dim)
	card.sub:SetPoint("TOPLEFT", 50, -27)
	card.back = card:CreateTexture(nil, "ARTWORK")
	card.back:SetColorTexture(0, 0, 0, 0.6)
	card.back:SetPoint("TOPLEFT", 8, -47)
	card.back:SetSize(CARD_W - 16, 4)
	card.bar = card:CreateTexture(nil, "ARTWORK", nil, 1)
	card.bar:SetPoint("LEFT", card.back, "LEFT")
	card.bar:SetHeight(4)
	card.lines = {}
	for i = 1, LINES do
		card.lines[i] = PickLine(card, CARD_W - 12)
		card.lines[i]:SetPoint("TOPLEFT", 6, -56 - (i - 1) * LINE)
	end
	card.more = ns.Text(card, 11, C.dim)
	ns.Button(card, "x", 20, function() Drop(card.drop) end):SetPoint("TOPRIGHT", -6, -6)
	card:SetScript("OnEnter", function(self) Tip(self, self.drop.link, Ranked(self.drop.players), self.drop.boss) end)
	card:SetScript("OnLeave", function() GameTooltip:Hide() end)
	card:SetScript("OnClick", function(self)
		if self.drop.link and HandleModifiedItemClick(self.drop.link) then return end
		ns.LootCommand()
	end)
	return card
end

local function FillCard(card, drop)
	card.drop = drop
	local list = Ranked(drop.players)
	card.icon.art:SetTexture(drop.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
	card.name:SetText(ItemColor(drop.quality) .. (drop.name or L["Objet"]) .. "|r")
	-- Tant que tu n'as pas choisi, ce que l'objet vaut pour toi passe devant.
	local own, choice = not drop.done and ns.GearLabel(drop.link, nil, true), nil
	for _, p in ipairs(list) do if p.me then choice = p.pick end end
	card.sub:SetText((own and (choice == nil or choice == WAIT) and L["Pour toi : "] .. own .. "  -  " or "") .. Summary(drop, list))
	-- Ceux qui passent ou réfléchissent sont comptés, pas listés.
	local shown, passed = 0, 0
	for _, p in ipairs(list) do
		if p.pick == PASS then passed = passed + 1
		elseif p.pick ~= WAIT or p.won then
			shown = shown + 1
			if shown <= LINES then card.lines[shown].Fill(p, drop.link) end
		end
	end
	for i, line in ipairs(card.lines) do line:SetShown(i <= shown) end
	local extra = {}
	if shown > LINES then table.insert(extra, "+ " .. shown - LINES .. L[" autres"]) end
	if passed > 0 then table.insert(extra, passed .. (passed > 1 and L[" ont passé"] or L[" a passé"])) end
	card.more:SetText(table.concat(extra, "  -  "))
	local rows = math.min(shown, LINES)
	card.more:ClearAllPoints()
	card.more:SetPoint("TOPLEFT", 12, -58 - rows * LINE)
	card.h = 58 + rows * LINE + (#extra > 0 and 18 or 4)
	card:SetHeight(card.h)
end

local function Tick()
	local now, gone = GetTime(), false
	local hold = ns.Opt(KEY, "long") and LONG or HOLD
	for _, card in ipairs(panel.cards) do
		local drop = card:IsShown() and card.drop
		if drop then
			if card:IsMouseOver() and drop.done then drop.done = math.max(drop.done, now - hold + 3) end -- la souris retient le résultat
			local left = drop.done and 1 - (now - drop.done) / hold or drop.ends and (drop.ends - now) / drop.length or 1
			left = math.max(0, math.min(1, left))
			card.bar:SetWidth(math.max(1, (CARD_W - 16) * left))
			if drop.done then card.bar:SetColorTexture(0.35, 0.85, 0.45, 0.8) else card.bar:SetColorTexture(1, 0.82 * left + 0.2 * (1 - left), 0.2, 0.9) end
		end
	end
	for i = #drops, 1, -1 do
		local d = drops[i]
		-- Un objet dont on n'a jamais eu le résultat disparaît aussi, une minute après la fin.
		if d.done and now - d.done > hold or not d.done and now > (d.ends or d.seen + 240) + 60 then
			table.remove(drops, i)
			gone = true
		end
	end
	if gone then Changed() end
end

local function BuildPanel()
	panel = CreateFrame("Frame", nil, UIParent)
	panel:SetSize(CARD_W, 116)
	panel:SetFrameStrata("MEDIUM")
	ns.Movable(panel, "loot", "BOTTOM", 330, 230, L["Butin"])
	panel.cards = {}
	for i = 1, CARDS do panel.cards[i] = NewCard() end
	local clock = 0
	panel:SetScript("OnUpdate", function(_, elapsed)
		clock = clock + elapsed
		if clock < 0.1 then return end
		clock = 0
		Tick()
	end)
	panel:EnableMouse(false)
end

function Changed()
	if panel then
		local show = ns.Active(KEY) and ns.Opt(KEY, "panel")
		local at = 0
		for i, card in ipairs(panel.cards) do
			-- Les plus récents d'abord, empilés vers le haut.
			local drop = show and drops[#drops - i + 1]
			card:SetShown(drop and true or false)
			if drop then
				FillCard(card, drop)
				card:ClearAllPoints()
				card:SetPoint("BOTTOMLEFT", 0, at)
				at = at + card.h + 8
			end
		end
		panel:SetShown(#drops > 0 and ns.Active(KEY) or ns.editing)
	end
	if window and window:IsShown() then window.Refresh() end
end
function ns.LootChanged() if #drops > 0 then Changed() end end

---------------------------------------------------------------- historique : fenêtre
local ROWS, ROW, WIDTH = 10, 44, 500
local view = "run" -- "run" (ce donjon), "all" (tout) ou "who" (par joueur)

local function Winner(e)
	local first = e.rolls[1]
	return first and first.won and first or nil
end

local function Listing()
	local store, out = Store(), {}
	if view == "who" then
		local by = {}
		for _, e in ipairs(store.log) do
			local w = e.run == store.run and store.run > 0 and Winner(e)
			if w then
				local p = by[w.name]
				if not p then
					p = { player = w, items = {} }
					by[w.name] = p
					table.insert(out, p)
				end
				table.insert(p.items, e)
			end
		end
		table.sort(out, function(a, b)
			if #a.items ~= #b.items then return #a.items > #b.items end
			return a.player.name < b.player.name
		end)
	else
		for i = #store.log, 1, -1 do
			local e = store.log[i]
			if view == "all" or e.run == store.run and store.run > 0 then table.insert(out, e) end
		end
	end
	return out
end

local function BuildWindow()
	window = CreateFrame("Frame", "PixelHubLootFrame", UIParent)
	window:Hide()
	window:SetSize(WIDTH, 118 + ROWS * ROW + 58)
	window:SetFrameStrata("HIGH")
	window:SetToplevel(true)
	ns.Movable(window, "loothistory", "CENTER", 0, 20)
	ns.Skin(window, true)
	table.insert(UISpecialFrames, "PixelHubLootFrame")
	window.offset = 0
	ns.Cover(window, "loot", 56)
	ns.Emblem(window, 36):SetPoint("TOPRIGHT", -50, -14)
	ns.Icon(window, 40, "INV_Misc_Dice_01"):SetPoint("TOPLEFT", 18, -16)
	local title = ns.Title(window, 20)
	title:SetPoint("TOPLEFT", 68, -18)
	title:SetText(L["Butin du groupe"])
	window.sub = ns.Text(window, 12, C.dim)
	window.sub:SetPoint("TOPLEFT", 68, -42)
	ns.Button(window, "X", 26, function() window:Hide() end):SetPoint("TOPRIGHT", -14, -14)
	local function Tab(key, art, icon, label)
		return ns.PictureTab(window, (WIDTH - 52) / 3, 36, art, icon, label, function()
			view, window.offset = key, 0
			window.Refresh()
		end)
	end
	window.tabs = {
		run = Tab("run", "gear", "INV_Misc_Dice_02", L["Dernier donjon"]),
		who = Tab("who", "invites", "INV_Misc_GroupNeedMore", L["Par joueur"]),
		all = Tab("all", "books", "INV_Misc_Book_11", L["Tout"]),
	}
	window.tabs.run:SetPoint("TOPLEFT", 18, -70)
	window.tabs.who:SetPoint("LEFT", window.tabs.run, "RIGHT", 8, 0)
	window.tabs.all:SetPoint("LEFT", window.tabs.who, "RIGHT", 8, 0)

	window.rows = {}
	for i = 1, ROWS do
		local row = CreateFrame("Button", nil, window)
		row:SetSize(WIDTH - 36, ROW - 3)
		row:SetPoint("TOPLEFT", 18, -116 - (i - 1) * ROW)
		local shade = row:CreateTexture(nil, "BACKGROUND")
		shade:SetAllPoints()
		shade:SetColorTexture(0, 0, 0, 0.35)
		local glow = row:CreateTexture(nil, "HIGHLIGHT")
		glow:SetAllPoints()
		glow:SetColorTexture(1, 1, 1, 0.07)
		row.icon = ns.Icon(row, 30, "INV_Misc_QuestionMark")
		row.icon:SetPoint("LEFT", 6, 0)
		row.name = ns.Text(row, 13)
		row.name:SetPoint("TOPLEFT", 46, -6)
		row.name:SetWidth(WIDTH - 200)
		row.name:SetWordWrap(false)
		row.info = ns.Text(row, 11, C.dim)
		row.info:SetPoint("BOTTOMLEFT", 46, 6)
		row.info:SetWidth(WIDTH - 200)
		row.info:SetWordWrap(false)
		row.value = ns.Text(row, 12, C.text, "RIGHT")
		row.value:SetPoint("TOPRIGHT", -10, -7)
		row.detail = ns.Text(row, 11, C.dim, "RIGHT")
		row.detail:SetPoint("BOTTOMRIGHT", -10, 6)
		row:SetScript("OnEnter", function(self)
			local e = self.entry
			if not e.items then return Tip(self, e.link, e.rolls, e.boss) end
			GameTooltip:SetOwner(self, "ANCHOR_LEFT")
			GameTooltip:SetText(Colored(e.player))
			for _, item in ipairs(e.items) do GameTooltip:AddLine(ItemColor(item.quality) .. (item.name or L["Objet"]) .. "|r") end
			GameTooltip:Show()
		end)
		row:SetScript("OnLeave", function() GameTooltip:Hide() end)
		row:SetScript("OnClick", function(self)
			if self.entry.link then HandleModifiedItemClick(self.entry.link) end
		end)
		window.rows[i] = row
	end
	window.scene = ns.Banner(window, "loot", WIDTH - 36, 190, 0.35, 0.8)
	window.scene:SetPoint("TOPLEFT", 18, -116)
	window.empty = ns.Text(window.scene, 14, C.text, "CENTER")
	window.empty:SetPoint("CENTER")
	window.empty:SetWidth(WIDTH - 90)
	window.clear = ns.Button(window, L["Vider l'historique"], 160, function(self)
		-- Deux clics : le premier demande confirmation.
		if not self.sure then
			self.sure = true
			self.Label(L["Vraiment tout vider ?"])
			C_Timer.After(4, function() self.sure = nil; self.Label(L["Vider l'historique"]) end)
			return
		end
		self.sure = nil
		self.Label(L["Vider l'historique"])
		wipe(Store().log)
		window.Refresh()
	end)
	window.clear:SetPoint("BOTTOMLEFT", 18, 14)
	window.hint = ns.Text(window, 11, C.dim, "RIGHT")
	window.hint:SetPoint("BOTTOMRIGHT", -20, 22)

	local function Fill(row, e)
		row.entry = e
		if e.items then
			row.icon.art:SetTexture(C_Item.GetItemIconByID(ItemId(e.items[#e.items].link) or 0) or "Interface\\Icons\\INV_Misc_QuestionMark")
			row.name:SetText(Colored(e.player))
			local names = {}
			for _, item in ipairs(e.items) do table.insert(names, item.name or L["Objet"]) end
			row.info:SetText(table.concat(names, ", "))
			row.value:SetText(#e.items .. (#e.items > 1 and L[" objets"] or L[" objet"]))
			row.detail:SetText("")
			return
		end
		local w = Winner(e)
		row.icon.art:SetTexture(C_Item.GetItemIconByID(ItemId(e.link) or 0) or "Interface\\Icons\\INV_Misc_QuestionMark")
		row.name:SetText(ItemColor(e.quality) .. (e.name or L["Objet"]) .. "|r")
		row.info:SetText((e.boss or e.place) .. "  -  " .. date(view == "all" and "%d/%m %H:%M" or "%H:%M", e.at))
		row.value:SetText(w and Colored(w) or L["|cff9e998fpersonne|r"])
		row.detail:SetText(w and Pick(w).name .. (w.roll and "  |cffffd15c" .. w.roll .. "|r" or "") or L["tout le monde a passé"])
	end

	function window.Refresh()
		local store, list = Store(), Listing()
		window.sub:SetText(view == "all" and #store.log .. L[" jets gardés"] or store.run > 0 and store.place or L["Aucun donjon pour l'instant"])
		for key, tab in pairs(window.tabs) do tab.On(key == view) end
		window.offset = math.max(0, math.min(window.offset, #list - ROWS))
		for i, row in ipairs(window.rows) do
			local e = list[window.offset + i]
			row:SetShown(e ~= nil)
			if e then Fill(row, e) end
		end
		window.scene:SetShown(#list == 0)
		window.empty:SetText(view == "all" and L["Aucun jet noté pour l'instant."] or L["Aucun jet dans ce donjon. Les prochains s'afficheront ici."])
		window.clear:SetShown(#store.log > 0)
		window.hint:SetText(#list > ROWS and L["Molette : suite"] or "")
	end
	window:EnableMouseWheel(true)
	window:SetScript("OnMouseWheel", function(_, delta)
		window.offset = window.offset - delta
		window.Refresh()
	end)
	window:SetScript("OnShow", window.Refresh)
end

---------------------------------------------------------------- exemple
-- Un jet inventé, joué en quelques secondes. Il n'entre pas dans l'historique.
local function Example()
	for i = #drops, 1, -1 do if drops[i].test then table.remove(drops, i) end end
	local drop = { test = true, seen = GetTime(), link = "test", name = L["Épée d'exemple"], quality = 3, icon = "Interface\\Icons\\INV_Sword_27",
		boss = L["Exemple"], length = 9, ends = GetTime() + 9, players = {} }
	table.insert(drops, drop)
	local cast = { { Me(), select(2, UnitClass("player")), GREED, 0, 74, "|cffff6a50-8 %|r" }, { "Brakka", "WARRIOR", NEED, 2, 58, "|cff5ad973+5 %|r" }, { "Selwyn", "PRIEST", PASS, 3 },
		{ "Mirelle", "ROGUE", NEED, 4, 91, "|cff5ad973+22 %|r" }, { "Torgan", "HUNTER", GREED, 6, 33 } }
	for i, c in ipairs(cast) do
		local p = Player(drop, c[1])
		p.class, p.me, p.gain = c[2], i == 1 or nil, c[6]
		C_Timer.After(c[4] + 1, function() p.pick = c[3]; Changed() end)
	end
	C_Timer.After(9, function()
		for _, c in ipairs(cast) do drop.players[c[1]].roll = c[5] end
		drop.players.Mirelle.won = true
		Finish(drop)
		Changed()
	end)
	Changed()
end

function ns.LootCommand(words)
	if not ns.Active(KEY) then return ns.Print(L["le module Butin n'est pas actif"] .. (ns.byKey[KEY].conflict and L[" : désactive d'abord l'addon Need."] or ".")) end
	if strtrim(words or "") == "test" then return Example() end
	if not window then BuildWindow() end
	window:SetShown(not window:IsShown())
end

EventRegistry:RegisterCallback("EditMode.Enter", function() if panel then panel:SetShown(ns.Active(KEY)) end end, KEY)
EventRegistry:RegisterCallback("EditMode.Exit", function() C_Timer.After(0, function() if panel then Changed() end end) end, KEY)

ns.NewModule({
	key = KEY,
	icon = "INV_Misc_Dice_01",
	art = "rogue-outlaw",
	group = L["Échanges"],
	name = L["Butin"],
	desc = L["En groupe : qui choisit Besoin ou Cupidité, les jets et le gagnant, en direct. |cffffd15c/ph butin|r ouvre l'historique de tes donjons."],
	default = true,
	conflicts = { "=need" },
	options = {
		{ key = "panel", name = L["Panneau des jets à l'écran"], default = true },
		{ key = "long", name = L["Garder les résultats 40 secondes au lieu de 15"], default = false },
	},
	Changed = function() Changed() end,
	Enable = function()
		if not panel then BuildPanel() end
		Changed()
	end,
	Disable = function()
		wipe(drops)
		panel:Hide()
		if window then window:Hide() end
	end,
	BuildPage = function(page, anchor)
		local try = ns.Button(page, L["Voir un exemple"], 160, function() ns.LootCommand("test") end)
		try:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -12)
		local past = ns.Button(page, L["Ouvrir l'historique"], 180, function() ns.LootCommand() end)
		past:SetPoint("LEFT", try, "RIGHT", 10, 0)
		ns.Button(page, L["Choisir le son"], 150, function() ns.ShowSounds("loot") end):SetPoint("LEFT", past, "RIGHT", 10, 0)
	end,
})
