-- Bilan, partie 2 : la fenêtre (/ph bilan) et le podium de fin de donjon.
local _, ns = ...
local L = ns.L
local C, R = ns.C, ns.Report
local KEY = "report"
local WIDTH, HEIGHT, PAD = 880, 664, 20
local WIDE, TOP = WIDTH - 2 * PAD, 128     -- largeur utile, haut des pages
local GOOD, BAD = "|cff5ad973", "|cffff6a50"
local window, card
local tab, days, who = "me", 0, nil        -- page, période (0, 6 ou 29 jours), fiche regardée (nil : toi)

---------------------------------------------------------------- petits outils
local function Count(n)
	n = math.floor((n or 0) + 0.5)
	if n >= 1e7 then return ns.Decimal(("%.1f M"):format(n / 1e6)) end
	local text, k = tostring(n), nil
	repeat text, k = text:gsub("^(-?%d+)(%d%d%d)", ns.french and "%1 %2" or "%1,%2") until k == 0
	return text
end

local function Coins(n)
	n = math.floor(n or 0)
	if n == 0 then return "0" end
	-- À partir de 10 po, le cuivre ne fait que brouiller la lecture.
	if n >= 100000 then n = n - n % 100 end
	return C_CurrencyInfo.GetCoinTextureString(n)
end

local function Length(seconds)
	seconds = math.floor(seconds or 0)
	if seconds >= 3600 then return ("%d h %02d"):format(seconds / 3600, seconds / 60 % 60) end
	return seconds >= 60 and ("%d min %02d"):format(seconds / 60, seconds % 60) or seconds .. " s"
end

local function Colored(name, class)
	local color = class and RAID_CLASS_COLORS[class]
	return color and ("|cff%02x%02x%02x%s|r"):format(color.r * 255, color.g * 255, color.b * 255, name) or name
end

local function Paint(parent, r, g, b, a, layer)
	local t = parent:CreateTexture(nil, layer or "BACKGROUND")
	t:SetColorTexture(r, g, b, a)
	return t
end

-- Une ligne à barre : icône facultative, titre, valeur, jauge derrière.
local function Bar(parent, w, h)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(w, h)
	b.wide = w
	Paint(b, 0, 0, 0, 0.42):SetAllPoints()
	b.fill = Paint(b, 1, 1, 1, 0.30, "BORDER")
	b.fill:SetPoint("LEFT")
	b.fill:SetHeight(h)
	local glow = Paint(b, 1, 1, 1, 0.07, "HIGHLIGHT")
	glow:SetAllPoints()
	b.icon = ns.Icon(b, h - 6, "INV_Misc_QuestionMark")
	b.icon:SetPoint("LEFT", 4, 0)
	b.name = ns.Text(b, 13)
	b.name:SetPoint("LEFT", h + 4, 0)
	b.name:SetWidth(w - h - 130)
	b.name:SetWordWrap(false)
	b.value = ns.Text(b, 13, nil, "RIGHT")
	b.value:SetPoint("RIGHT", -8, 0)
	function b.Set(name, value, part, r, g, bl)
		b.name:SetText(name)
		b.value:SetText(value)
		b.fill:SetWidth(math.max(1, b.wide * math.min(1, part or 0)))
		b.fill:SetColorTexture(r or C.gold[1], g or C.gold[2], bl or C.gold[3], 0.30)
	end
	b:Hide()
	return b
end

local function Panel(parent, w, h, title, icon)
	local p = CreateFrame("Frame", nil, parent)
	p:SetSize(w, h)
	ns.Skin(p, false, 0.72)
	if title then
		if icon then ns.Icon(p, 20, icon):SetPoint("TOPLEFT", 10, -8) end
		p.title = ns.Title(p, 15)
		p.title:SetPoint("TOPLEFT", icon and 38 or 12, -10)
		p.title:SetText(title)
	end
	return p
end

-- Grand chiffre illustré.
local function Tile(parent, w, art, icon, label)
	local t = ns.Banner(parent, art, w, 72, 0.35, 0.9)
	local i = ns.Icon(t, 44, icon)
	i:SetPoint("LEFT", 12, 0)
	t.value = ns.Title(t, 18, C.text)
	t.value:SetPoint("TOPLEFT", 66, -13)
	t.label = ns.Text(t, 11, C.dim)
	t.label:SetPoint("BOTTOMLEFT", 66, 13)
	t.label:SetText(label)
	t.gain = ns.Text(t, 12, nil, "RIGHT")
	t.gain:SetPoint("BOTTOMRIGHT", -10, 13)
	return t
end

local function Page(key)
	local p = CreateFrame("Frame", nil, window)
	p:SetSize(WIDE, HEIGHT - TOP - 16)
	p:SetPoint("TOPLEFT", PAD, -TOP)
	p:Hide()
	window.pages[key] = p
	return p
end

local PERIODS = { { 0, L["Aujourd'hui"] }, { 6, L["7 jours"] }, { 29, L["30 jours"] } }
local function Periods(parent)
	local set = {}
	for i, p in ipairs(PERIODS) do
		local b = ns.Button(parent, p[2], 96, function()
			days = p[1]
			window.Refresh()
		end)
		b:SetHeight(24)
		b:SetPoint("TOPRIGHT", -(#PERIODS - i) * 102, 0)
		set[i] = b
	end
	function set.Refresh() for i, p in ipairs(PERIODS) do set[i]:SetAlpha(days == p[1] and 1 or 0.5) end end
	return set
end

local function Shown() return who and R.Store().chars[who] or R.Mine() end

---------------------------------------------------------------- page « Personnage »
local LINE, HEADER, COLUMNS = 19, 34, 3
local function BuildMe()
	local p = Page("me")
	p.offset = 0
	p.name = ns.Title(p, 18)
	p.name:SetPoint("TOPLEFT", 0, -2)
	p.back = ns.Button(p, L["Revenir à moi"], 120, function() who = nil; window.Refresh() end)
	p.back:SetHeight(24)
	p.back:SetPoint("TOPRIGHT")
	p.periods = Periods(p)
	local w = (WIDE - 30) / 4
	p.tiles = {
		kills = Tile(p, w, "gear", "Ability_DualWield", L["Créatures tuées"]), quests = Tile(p, w, "newquests", "INV_Misc_Note_02", L["Quêtes finies"]),
		deaths = Tile(p, w, "books", "INV_Misc_Bone_HumanSkull_01", L["Morts"]), peak = Tile(p, w, "loot", "INV_Misc_Coin_02", L["Le plus d'or possédé"]),
	}
	for i, key in ipairs({ "kills", "quests", "deaths", "peak" }) do p.tiles[key]:SetPoint("TOPLEFT", (i - 1) * (w + 10), -32) end

	-- Les rubriques se rangent dans la colonne la plus courte ; la molette fait défiler si besoin.
	local clip = CreateFrame("ScrollFrame", nil, p)
	clip:SetPoint("TOPLEFT", 0, -114)
	clip:SetSize(WIDE, HEIGHT - TOP - 16 - 114 - 20)
	p.area = CreateFrame("Frame", nil, clip)
	p.area:SetSize(WIDE, 10)
	clip:SetScrollChild(p.area)
	p.cards = {}
	p.hint = ns.Text(p, 11, C.dim)
	p.hint:SetPoint("BOTTOMLEFT", 0, 0)
	clip:EnableMouseWheel(true)
	clip:SetScript("OnMouseWheel", function(_, delta)
		p.offset = math.max(0, math.min(p.offset - delta * 40, p.over or 0))
		clip:SetVerticalScroll(p.offset)
	end)
	p.clip = clip

	local wide = (WIDE - (COLUMNS - 1) * 10) / COLUMNS
	local function Card(i)
		if p.cards[i] then return p.cards[i] end
		local s = Panel(p.area, wide, 40, "")
		s.icon = ns.Icon(s, 20, "INV_Misc_QuestionMark")
		s.icon:SetPoint("TOPLEFT", 10, -8)
		s.title:SetPoint("TOPLEFT", 38, -10)
		s.lines = {}
		function s.Line(n)
			local l = s.lines[n]
			if not l then
				l = { name = ns.Text(s, 12, C.dim), value = ns.Text(s, 12, nil, "RIGHT") }
				l.name:SetPoint("TOPLEFT", 12, -HEADER - (n - 1) * LINE)
				l.value:SetPoint("TOPRIGHT", -12, -HEADER - (n - 1) * LINE)
				s.lines[n] = l
			end
			return l
		end
		p.cards[i] = s
		return s
	end

	function p.Refresh()
		local c = Shown()
		if not c then return end
		p.name:SetText(Colored(c.name or "?", c.class) .. (c.level and L["  |cffa09a90niveau "] .. c.level .. "|r" or ""))
		local mine = c == R.Mine()
		p.back:SetShown(not mine)
		for _, b in ipairs(p.periods) do b:SetShown(mine) end
		p.periods.Refresh()
		local function Gain(key, money)
			local n = mine and R.Gain(c, key, days) or 0
			return n > 0 and GOOD .. "+" .. (money and Coins(n) or Count(n)) .. "|r" or ""
		end
		for key, t in pairs(p.tiles) do
			t.value:SetText(key == "peak" and Coins(c.values.peak) or Count(c.values[key]))
			t.gain:SetText(key ~= "peak" and Gain(key) or "")
		end

		local sections = {}
		-- Ce que le jeu ne compte pas : relevé par Pixel-Hub, combat après combat.
		local life, best = c.life or {}, c.best or {}
		if (life.damage or 0) + (life.heal or 0) > 0 then
			table.insert(sections, { L["Mes records"], "Achievement_BG_winWSG", { L["Dégâts infligés"], Count(life.damage) }, { L["Soins prodigués"], Count(life.heal) }, { L["Dégâts subis"], Count(life.taken) },
				{ L["Interruptions"], Count(life.kick) }, { L["Meilleur combat, dégâts/s"], Count(best.damage) }, { L["Meilleur combat, soins/s"], Count(best.heal) }, { L["Plus gros total en un combat"], Count(best.damageFight) } })
		end
		for _, s in ipairs(R.SECTIONS) do
			local one = { s[1], s[2] }
			for i = 3, #s do
				local key = s[i][1]
				local n = c.values[key] or 0
				if n > 0 then
					local more = Gain(key)
					table.insert(one, { s[i][3], (more ~= "" and more .. "  " or "") .. Count(n) })
				end
			end
			if #one > 2 then table.insert(sections, one) end
		end
		local tall = {}
		for i = 1, COLUMNS do tall[i] = 0 end
		for i, s in ipairs(sections) do
			local at = 1
			for k = 2, COLUMNS do if tall[k] < tall[at] then at = k end end
			local one = Card(i)
			local h = HEADER + (#s - 2) * LINE + 8
			one:SetSize(wide, h)
			one:ClearAllPoints()
			one:SetPoint("TOPLEFT", (at - 1) * (wide + 10), -tall[at])
			one.title:SetText(s[1])
			one.icon.art:SetTexture("Interface\\Icons\\" .. s[2])
			for n = 1, math.max(#s - 2, #one.lines) do
				local l, data = one.Line(n), s[n + 2]
				l.name:SetText(data and data[1] or "")
				l.value:SetText(data and data[2] or "")
			end
			one:Show()
			tall[at] = tall[at] + h + 10
		end
		for i = #sections + 1, #p.cards do p.cards[i]:Hide() end
		local most = math.max(unpack(tall))
		p.area:SetHeight(math.max(10, most))
		p.over = math.max(0, most - (HEIGHT - TOP - 16 - 114 - 20))
		p.offset = math.min(p.offset, p.over)
		p.clip:SetVerticalScroll(p.offset)
		p.hint:SetText((not mine and c.at and L["Fiche du "] .. date(L["%d/%m à %H:%M"], c.at) .. ".  " or L["En vert : ce que tu as gagné sur la période.  "]) .. (p.over > 0 and L["Molette : suite"] or ""))
	end
end

---------------------------------------------------------------- page « Or »
local BARS = 14
local function BuildGold()
	local p = Page("gold")
	local title = ns.Title(p, 18)
	title:SetPoint("TOPLEFT", 0, -2)
	title:SetText(L["D'où vient ton or, où il part"])
	p.periods = Periods(p)
	local w = (WIDE - 30) / 4
	p.tiles = { Tile(p, w, "loot", "INV_Misc_Coin_02", L["Sur toi"]), Tile(p, w, "resources", "INV_Misc_Bag_10", L["Gagné"]),
		Tile(p, w, "forge", "Trade_BlackSmithing", L["Dépensé"]), Tile(p, w, "auction", "INV_Misc_Coin_01", L["Résultat"]) }
	for i, t in ipairs(p.tiles) do t:SetPoint("TOPLEFT", (i - 1) * (w + 10), -32) end
	local half = (WIDE - 10) / 2
	p.sides = {}
	for i, s in ipairs({ { "plus", L["Gains"], R.GAINS }, { "minus", L["Dépenses"], R.COSTS } }) do
		local box = Panel(p, half, 246, s[2])
		box:SetPoint("TOPLEFT", (i - 1) * (half + 10), -114)
		box.bars = {}
		for k = 1, 8 do
			box.bars[k] = Bar(box, half - 24, 24)
			box.bars[k]:SetPoint("TOPLEFT", 12, -34 - (k - 1) * 26)
		end
		box.none = ns.Text(box, 13, C.dim, "CENTER")
		box.none:SetPoint("CENTER", 0, -10)
		box.none:SetText(i == 1 and L["Rien gagné sur cette période."] or L["Rien dépensé sur cette période."])
		box.side, box.list = s[1], s[3]
		p.sides[i] = box
	end

	-- Quatorze jours en barres : vert au-dessus de la ligne, rouge en dessous.
	local graph = Panel(p, half, 136, L["Quatorze derniers jours"])
	graph:SetPoint("TOPLEFT", 0, -370)
	local step = (half - 24) / BARS
	local axis = Paint(graph, C.dim[1], C.dim[2], C.dim[3], 0.5, "ARTWORK")
	axis:SetPoint("TOPLEFT", 12, -82)
	axis:SetSize(half - 24, 1)
	graph.days = {}
	for i = 1, BARS do
		local d = CreateFrame("Frame", nil, graph)
		d:SetSize(step - 4, 96)
		d:SetPoint("TOPLEFT", 14 + (i - 1) * step, -34)
		d.up, d.down = Paint(d, 0.35, 0.85, 0.45, 0.85, "ARTWORK"), Paint(d, 1, 0.42, 0.31, 0.85, "ARTWORK")
		d.up:SetPoint("BOTTOMLEFT", d, "TOPLEFT", 0, -48)
		d.down:SetPoint("TOPLEFT", 0, -49)
		d:EnableMouse(true)
		d:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:AddLine(self.title or "", 1, 0.82, 0.36)
			GameTooltip:AddLine(L["Gagné : "] .. Coins(self.plus), 0.45, 0.85, 0.45)
			GameTooltip:AddLine(L["Dépensé : "] .. Coins(self.minus), 1, 0.5, 0.4)
			GameTooltip:Show()
		end)
		d:SetScript("OnLeave", function() GameTooltip:Hide() end)
		graph.days[i] = d
	end

	local always = Panel(p, half, 136, L["Depuis la création du personnage"])
	always:SetPoint("TOPLEFT", half + 10, -370)
	always.lines = {}
	for i, key in ipairs({ "looted", "questGold", "vendors", "auctions", "travel" }) do
		local name, value = ns.Text(always, 12, C.dim), ns.Text(always, 12, nil, "RIGHT")
		name:SetPoint("TOPLEFT", 12, -34 - (i - 1) * 19)
		value:SetPoint("TOPRIGHT", -12, -34 - (i - 1) * 19)
		name:SetText(R.byKey[key].name)
		always.lines[key] = value
	end

	function p.Refresh()
		local c = R.Mine()
		if not c then return end
		p.periods.Refresh()
		local g = R.Gold(c, days)
		p.tiles[1].value:SetText(Coins(c.money))
		p.tiles[2].value:SetText(Coins(g.gained))
		p.tiles[3].value:SetText(Coins(g.spent))
		local net = g.gained - g.spent
		p.tiles[4].value:SetText((net < 0 and BAD .. "-|r " or net > 0 and GOOD .. "+|r " or "") .. Coins(math.abs(net)))
		for i, box in ipairs(p.sides) do
			local list, top = {}, 1
			for _, s in ipairs(box.list) do
				local n = g[box.side][s[1]] or 0
				if n > 0 then table.insert(list, { s, n }); top = math.max(top, n) end
			end
			table.sort(list, function(a, b) return a[2] > b[2] end)
			for k, b in ipairs(box.bars) do
				local e = list[k]
				b:SetShown(e ~= nil)
				if e then
					b.icon.art:SetTexture("Interface\\Icons\\" .. e[1][3])
					b.Set(e[1][2], Coins(e[2]), e[2] / top, i == 1 and 0.35 or 1, i == 1 and 0.85 or 0.42, i == 1 and 0.45 or 0.31)
				end
			end
			box.none:SetShown(#list == 0)
		end
		local today, top = R.Day(), 1
		for i, d in ipairs(graph.days) do
			local day = today - BARS + i
			local one = c.gold[day]
			d.plus, d.minus = 0, 0
			if one then
				for _, v in pairs(one.plus) do d.plus = d.plus + v end
				for _, v in pairs(one.minus) do d.minus = d.minus + v end
			end
			d.title = date(L["%d/%m/%Y"], day * 86400 + 43200)
			top = math.max(top, d.plus, d.minus)
		end
		for _, d in ipairs(graph.days) do
			d.up:SetSize(step - 4, math.max(1, 46 * d.plus / top))
			d.down:SetSize(step - 4, math.max(1, 46 * d.minus / top))
			d.up:SetAlpha(d.plus > 0 and 1 or 0.2)
			d.down:SetShown(d.minus > 0)
		end
		for key, text in pairs(always.lines) do text:SetText(Coins(c.values[key])) end
	end
end

---------------------------------------------------------------- page « Combats »
local scope, kind, picked = "Current", "damage", nil
local LIST = 12
local function BuildFight()
	local p = Page("fight")
	p.scopes = {}
	for i, s in ipairs({ { "Current", L["Dernier combat"] }, { "Overall", L["Depuis la remise à zéro"] } }) do
		local b = ns.Button(p, s[2], i == 1 and 130 or 180, function() scope, picked = s[1], nil; window.Refresh() end)
		b:SetHeight(24)
		b:SetPoint("TOPLEFT", (i - 1) * 136, 0)
		p.scopes[s[1]] = b
	end
	p.length = ns.Text(p, 12, C.dim, "RIGHT")
	p.length:SetPoint("TOPRIGHT", 0, -6)
	p.kinds = {}
	local w = (WIDE - (#R.TYPES - 1) * 6) / #R.TYPES
	for i, t in ipairs(R.TYPES) do
		local b = ns.PictureTab(p, w, 32, "arena", t[4], t[2], function() kind, picked = t[1], nil; window.Refresh() end)
		b:SetPoint("TOPLEFT", (i - 1) * (w + 6), -34)
		p.kinds[t[1]] = b
	end
	local left, right = WIDE * 0.58, WIDE * 0.42 - 10
	local box = Panel(p, left, 432, L["Classement"])
	box:SetPoint("TOPLEFT", 0, -76)
	box.bars = {}
	for i = 1, LIST do
		local b = Bar(box, left - 24, 30)
		b:SetPoint("TOPLEFT", 12, -36 - (i - 1) * 32)
		b:SetScript("OnClick", function(self) picked = self.guid; window.Refresh() end)
		box.bars[i] = b
	end
	local spells = Panel(p, right, 432, L["Détail"])
	spells:SetPoint("TOPLEFT", left + 10, -76)
	spells.bars = {}
	for i = 1, LIST do
		spells.bars[i] = Bar(spells, right - 24, 30)
		spells.bars[i]:SetPoint("TOPLEFT", 12, -36 - (i - 1) * 32)
	end
	p.scene = ns.Banner(p, "arena", WIDE, 432, 0.5, 0.8)
	p.scene:SetPoint("TOPLEFT", 0, -76)
	p.scene:SetFrameLevel(box:GetFrameLevel() + 20)
	local words = CreateFrame("Frame", nil, p.scene)
	words:SetSize(520, 110)
	words:SetPoint("CENTER")
	ns.Skin(words, false, 0.88)
	p.words = ns.Text(words, 14, nil, "CENTER")
	p.words:SetPoint("CENTER", 0, 16)
	p.words:SetWidth(470)
	p.turnOn = ns.Button(words, L["Activer le compteur du jeu"], 220, function()
		C_CVar.SetCVar("damageMeterEnabled", "1")
		C_Timer.After(0.2, window.Refresh)
	end)
	p.turnOn:SetPoint("BOTTOM", 0, 10)

	function p.Refresh()
		for key, b in pairs(p.scopes) do b:SetAlpha(key == scope and 1 or 0.5) end
		for key, b in pairs(p.kinds) do b.On(key == kind) end
		local on = R.MeterOn()
		local list, total, seconds
		if on then list, total, seconds = R.Ranking(scope, kind) end
		p.scene:SetShown(not list or #list == 0)
		p.turnOn:SetShown(not on)
		p.words:SetText(not on and L["Le compteur de dégâts du jeu est coupé. Sans lui, Pixel-Hub ne peut rien mesurer."]
			or not list and L["Combat en cours. Le jeu cache les chiffres jusqu'à la fin du combat."] or L["Rien à montrer ici pour l'instant."])
		p.length:SetText(seconds and seconds > 0 and L["Durée du combat : "] .. Length(seconds) or "")
		list = list or {}
		local chosen
		for _, e in ipairs(list) do if e.guid and e.guid == picked or not picked and e.me then chosen = e end end
		chosen = chosen or list[1]
		local rate = kind == "damage" or kind == "heal"
		for i, b in ipairs(box.bars) do
			local e = list[i]
			b:SetShown(e ~= nil)
			if e then
				local color = RAID_CLASS_COLORS[e.class] or { r = 0.6, g = 0.6, b = 0.6 }
				b.guid = e.guid
				b.icon.art:SetAtlas("classicon-" .. e.class:lower())
				b.Set(i .. ".  " .. Colored(e.name, e.class), Count(e.amount) .. (rate and "  |cffa09a90" .. Count(e.rate) .. "/s|r" or "")
					.. (total > 0 and kind ~= "dead" and (L["  %d %%"]):format(e.amount / total * 100 + 0.5) or ""), e.amount / math.max(1, list[1].amount), color.r, color.g, color.b)
			end
		end
		spells.title:SetText(chosen and L["Détail : "] .. Colored(chosen.name, chosen.class) or L["Détail"])
		local detail = chosen and R.Spells(scope, kind, chosen.guid) or {}
		for i, b in ipairs(spells.bars) do
			local e = detail[i]
			b:SetShown(e ~= nil)
			if e then
				b.icon.art:SetTexture(C_Spell.GetSpellTexture(e.id))
				b.Set(C_Spell.GetSpellName(e.id) or "?", Count(e.amount), e.amount / math.max(1, detail[1].amount))
			end
		end
	end
end

---------------------------------------------------------------- podium
-- Une scène : la salle du trône, des marches qui montent l'une après l'autre, et les personnages en 3D dessus.
-- Sert en grand dans la carte de fin de donjon (5 joueurs, animée), en petit dans la page Donjons (3 joueurs, fixe).
local MEDAL = { { 1, 0.80, 0.25 }, { 0.80, 0.86, 0.95 }, { 0.90, 0.56, 0.28 }, { 0.62, 0.56, 0.50 }, { 0.62, 0.56, 0.50 } }
-- Par rang : largeur, hauteur de marche, hauteur du personnage, centre (part de la largeur), instant où la marche monte, gestes enchaînés.
-- 66 salue, 67 fait signe, 68 acclame, 69 danse, 80 applaudit, 82 montre ses muscles.
local BIG = { { 214, 150, 300, 0, 2.5, { 68, 82, 69, 69 } }, { 200, 122, 262, -0.215, 1.7, { 80, 68, 67 } }, { 200, 98, 262, 0.215, 1.0, { 67, 80, 68 } },
	{ 150, 46, 214, -0.405, 0.4, { 80, 66 } }, { 150, 46, 214, 0.405, 0.4, { 80, 67 } } }
local SMALL = { { 160, 92, 196, 0, 0, { 68, 82, 69, 69 } }, { 148, 66, 172, -0.325, 0, { 80, 68, 67 } }, { 148, 48, 172, 0.325, 0, { 67, 80, 68 } } }
local RISE, ROOM = 0.45, 1.3
local MERITS = { { "heal", L["Meilleur soigneur"] }, { "taken", L["A tout encaissé"] }, { "kick", L["Roi de l'interruption"] }, { "dispel", L["Le plus de dissipations"] },
	{ "avoid", L["Les pieds dans le feu"] }, { "dead", L["Abonné au cimetière"] } }
-- Les maîtres de classe servent de doublures quand un joueur est trop loin pour être affiché. { Horde, Alliance }
local DOUBLES = { WARRIOR = { 3353, 5479 }, HUNTER = { 3352, 5515 }, ROGUE = { 3328, 918 }, MAGE = { 5883, 5497 }, PRIEST = { 5489, 5489 },
	WARLOCK = { 3325, 5495 }, SHAMAN = { 3344, 3344 }, DRUID = { 3033, 5505 }, PALADIN = { 928, 928 } }
local WHITE = "Interface\\Buttons\\WHITE8X8"
local BEAM = "Interface\\Glues\\Models\\UI_NIGHTELF\\UI_Goblin_GodRays"
local FLOURISH = "Interface\\MajorFaction\\EvergreenToastCelebration"

local function Exists(path) return not GetFileIDFromPath or GetFileIDFromPath(path) and true or false end

local function Light(parent, level, atlas, size, rgb)
	local t = parent:CreateTexture(nil, "BACKGROUND", nil, level)
	if C_Texture.GetAtlasExists(atlas) then t:SetAtlas(atlas) else t:SetTexture("Interface\\Cooldown\\star4") end
	t:SetSize(size, size)
	t:SetBlendMode("ADD")
	t:SetVertexColor(rgb[1], rgb[2], rgb[3])
	return t
end

local function Fade(parent, w, h, level, bottom, top)
	local t = parent:CreateTexture(nil, "BACKGROUND", nil, level)
	t:SetTexture(WHITE)
	t:SetSize(w, h)
	t:SetGradient("VERTICAL", CreateColor(unpack(bottom)), CreateColor(unpack(top)))
	return t
end

-- L'unité du groupe qui porte ce nom, si elle est assez près pour être dessinée.
local function UnitOf(name)
	if name == R.FullName("player") then return "player" end
	for i = 1, 4 do
		local unit = "party" .. i
		if UnitExists(unit) and R.FullName(unit) == name and UnitIsVisible(unit) then return unit end
	end
end

local function Dress(step, e, test)
	local m = step.model
	step.crest:Show()
	step.crest.art:SetAtlas("classicon-" .. (e.class or "warrior"):lower())
	m.turn, m.ready, step.wants = 0, false, e
	m:ClearModel()
	local unit = (e.me or not test) and (e.me and "player" or UnitOf(e.name))
	if unit then
		m:SetUnit(unit)
	else
		-- La première demande ne fait souvent qu'interroger le serveur : on redemande jusqu'à ce que le personnage arrive.
		local double = DOUBLES[e.class or ""]
		local function Ask(tries)
			if step.wants ~= e or m.ready or not double or tries == 0 then return end
			m:SetCreature(double[ns.Alliance() and 2 or 1])
			C_Timer.After(0.4, function() Ask(tries - 1) end)
		end
		Ask(15)
	end
	m:SetFacing(step.turn)
end

local function BuildStep(stage, i, plan, w)
	local wide, tall, body, at = plan[1], plan[2], plan[3], plan[4]
	local rgb, big = MEDAL[i], plan == BIG[i]
	local step = CreateFrame("Frame", nil, stage)
	step:SetSize(wide, tall)
	step.x, step.tall, step.starts, step.turn = at * w, tall, plan[5], -at * 0.9
	step:SetFrameLevel(stage:GetFrameLevel() + (i == 1 and 14 or i <= 3 and 10 or 6))
	-- La pierre : sombre en bas, teintée de la médaille en haut, avec un nez de marche clair.
	Fade(step, wide, tall, 0, { 0.04, 0.03, 0.05, 1 }, { rgb[1] * 0.34, rgb[2] * 0.30, rgb[3] * 0.30, 1 }):SetPoint("CENTER")
	for _, side in ipairs({ "LEFT", "RIGHT" }) do
		local edge = Fade(step, 2, tall, 1, { rgb[1], rgb[2], rgb[3], 0.05 }, { rgb[1], rgb[2], rgb[3], 0.8 })
		edge:SetPoint(side)
	end
	local lid = Fade(step, wide + 10, 8, 2, { rgb[1] * 0.55, rgb[2] * 0.5, rgb[3] * 0.5, 1 }, { rgb[1], rgb[2], rgb[3], 1 })
	lid:SetPoint("TOP", 0, 3)
	local shine = Fade(step, wide, 26, 1, { rgb[1], rgb[2], rgb[3], 0 }, { rgb[1], rgb[2], rgb[3], 0.35 })
	shine:SetPoint("TOP", 0, -5)

	-- Le projecteur tombe du plafond sur la marche.
	if Exists(BEAM) and i <= 3 then
		step.beam = step:CreateTexture(nil, "BACKGROUND", nil, -4)
		step.beam:SetTexture(BEAM)
		step.beam:SetBlendMode("ADD")
		step.beam:SetVertexColor(rgb[1], rgb[2], rgb[3])
		step.beam:SetSize(wide * 1.1, body * 1.35)
		step.beam:SetPoint("BOTTOM", step, "TOP", 0, -10)
	end
	if i == 1 then
		-- Le soleil doré des butins légendaires.
		local sun = step:CreateTexture(nil, "BACKGROUND", nil, -6)
		sun:SetTexture("Interface\\LootFrame\\LegendaryToast")
		sun:SetTexCoord(0, 192 / 512, 8 / 512, 200 / 512)
		sun:SetBlendMode("ADD")
		sun:SetSize(body * 1.7, body * 1.7)
		step.halo = { sun, Light(step, -5, "ArtifactsFX-StarBurst", body * 1.3, rgb) }
		for _, t in ipairs(step.halo) do t:SetPoint("CENTER", step, "TOP", 0, body * 0.42) end
	end
	step.flash = Light(step, 3, "AftLevelup-WhiteStarBurst", body * 1.3, { 1, 1, 1 })
	step.flash:SetPoint("CENTER", step, "TOP", 0, 10)
	step.flash:SetAlpha(0)

	step.crest = ns.Icon(step, big and 56 or 40, "INV_Misc_QuestionMark")
	step.crest:SetPoint("BOTTOM", step, "TOP", 0, body * 0.25)
	local m = CreateFrame("PlayerModel", nil, step)
	-- Cadre agrandi et caméra reculée d'autant : même taille à l'écran, mais de la place pour les bras levés et les orcs.
	m:SetSize(body * ROOM, body * ROOM)
	-- Le jeu laisse un peu de vide sous les pieds : on descend le cadre pour les poser sur la marche.
	m:SetPoint("CENTER", step, "TOP", 0, body * 0.362)
	m:SetFrameLevel(step:GetFrameLevel() + 3)
	m:SetScript("OnModelLoaded", function(self)
		self.ready = true
		step.crest:Hide()
		self:SetCamDistanceScale(ROOM)
		self:SetFacing(step.turn)
		self:SetAnimation(plan[6][1])
	end)
	m:SetScript("OnAnimFinished", function(self)
		self.turn = ((self.turn or 0) + 1) % #plan[6]
		self:SetAnimation(plan[6][self.turn + 1])
	end)
	m:SetKeepModelOnHide(true) -- sinon la marche est vide en revenant sur la page
	step.model = m

	-- Gravé sur la face, devant les pieds.
	local face = CreateFrame("Frame", nil, step)
	face:SetAllPoints()
	face:SetFrameLevel(step:GetFrameLevel() + 4)
	step.face = face
	local small = i > 3
	step.name = ns.Title(face, small and 13 or big and 17 or 14, C.text, "CENTER")
	step.name:SetPoint("TOP", 0, small and -9 or -13)
	step.name:SetWidth(wide - 12)
	step.name:SetWordWrap(false)
	step.value = ns.Text(face, small and 11 or big and 14 or 12, C.text, "CENTER")
	step.value:SetPoint("TOP", 0, small and -26 or big and -36 or -31)
	if not small then
		step.rank = ns.Title(face, i == 1 and (big and 58 or 34) or big and 34 or 20, rgb, "CENTER")
		step.rank:SetPoint("BOTTOM", 0, i == 1 and 8 or 2)
		step.rank:SetText(i)
		step.rank:SetShown(tall >= 60)
	end
	return step
end

-- Feux d'artifice derrière les joueurs, et poussière d'or devant. Une étincelle est une petite lumière étirée dans son sens de vol.
local SPARK = "Interface\\Glues\\Models\\UI_EARTHEN\\Flare1_smooth"
local HUES = { { 1, 0.78, 0.25 }, { 1, 0.32, 0.22 }, { 0.35, 0.68, 1 }, { 0.80, 0.42, 1 }, { 0.40, 0.95, 0.50 } }
-- { départ, x, y (part de la scène), rayon, teinte }. Trois jeux d'étincelles se relaient : 1-2-3, 1-2-3...
local BURSTS = { { 0, 0.22, 0.30, 150, 1 }, { 0.35, 0.78, 0.26, 165, 2 }, { 0.9, 0.50, 0.20, 190, 1 }, { 2.2, 0.68, 0.34, 140, 3 }, { 2.7, 0.33, 0.22, 170, 4 }, { 3.2, 0.88, 0.36, 130, 1 },
	{ 4.5, 0.14, 0.34, 140, 5 }, { 4.9, 0.60, 0.22, 175, 2 }, { 5.3, 0.38, 0.28, 180, 1 } }
local LIFE, SPARKS = 2.0, 42
local function Flare(parent, layer)
	local t = parent:CreateTexture(nil, layer)
	t:SetTexture(Exists(SPARK) and SPARK or "Interface\\Cooldown\\star4")
	t:SetBlendMode("ADD")
	return t
end

local function BuildFireworks(stage, w, h)
	local back, front = CreateFrame("Frame", nil, stage), CreateFrame("Frame", nil, stage)
	back:SetAllPoints()
	back:SetFrameLevel(stage:GetFrameLevel() + 2)
	front:SetAllPoints()
	front:SetFrameLevel(stage:GetFrameLevel() + 24)
	local sets = {}
	for k = 1, 3 do
		sets[k] = { core = Flare(back, "ARTWORK") }
		for i = 1, SPARKS do
			-- Une couronne extérieure et une intérieure, un peu irrégulières.
			local inner = i % 3 == 0
			sets[k][i] = { t = Flare(back, "ARTWORK"), angle = (i + math.random() * 0.7) / SPARKS * 2 * math.pi, reach = (inner and 0.5 or 0.88) + math.random() * 0.14 }
		end
	end
	local dust = {}
	for i = 1, 44 do
		dust[i] = { t = Flare(front, "OVERLAY"), x = math.random() * w, y = math.random() * h, speed = 14 + math.random() * 30, size = 14 + math.random() * 20, beat = 1.5 + math.random() * 2.5 }
		dust[i].t:SetVertexColor(1, 0.80, 0.35)
	end
	local fx = {}
	function fx.At(age)
		back:SetShown(age > 0)
		front:SetShown(age > 0)
		if age <= 0 then return end
		for k, set in ipairs(sets) do
			local burst, t
			for n = k, #BURSTS, 3 do
				local since = age - BURSTS[n][1]
				if since >= 0 and since < LIFE then burst, t = BURSTS[n], since end
			end
			set.core:SetShown(burst ~= nil and t < 0.35)
			for _, one in ipairs(set) do one.t:SetShown(burst ~= nil) end
			if burst then
				local x, y, rgb = burst[2] * w, burst[3] * h, HUES[burst[5]]
				local left = 1 - t / LIFE
				local grown = 1 - math.exp(-3.2 * t)
				-- Blanc à l'éclat, puis la couleur.
				local white = math.max(0, 1 - t * 2.5)
				local r, g, b = rgb[1] + (1 - rgb[1]) * white, rgb[2] + (1 - rgb[2]) * white, rgb[3] + (1 - rgb[3]) * white
				if t < 0.35 then
					set.core:ClearAllPoints()
					set.core:SetPoint("CENTER", back, "TOPLEFT", x, -y)
					set.core:SetSize(burst[4] * 1.6, burst[4] * 1.6)
					set.core:SetVertexColor(r, g, b)
					set.core:SetAlpha(1 - t / 0.35)
				end
				for i, one in ipairs(set) do
					local far = burst[4] * one.reach * grown
					local dx, dy = math.cos(one.angle), math.sin(one.angle)
					-- La gravité courbe la trajectoire ; l'étincelle suit sa vitesse.
					local vx, vy = dx * math.exp(-3.2 * t) * 3.2 * burst[4] * one.reach, dy * math.exp(-3.2 * t) * 3.2 * burst[4] * one.reach - 44 * t
					one.t:ClearAllPoints()
					one.t:SetPoint("CENTER", back, "TOPLEFT", x + dx * far, -y + dy * far - 22 * t * t)
					one.t:SetSize(34 + 62 * left, 16 + 26 * left)
					one.t:SetRotation(math.atan2(vy, vx))
					one.t:SetVertexColor(r, g, b)
					one.t:SetAlpha(math.max(0, left ^ 1.3 * (t > 1 and 0.75 + 0.25 * math.sin(t * 24 + i * 2) or 1)))
				end
			end
		end
		local come = math.min(1, age / 1.5)
		for _, d in ipairs(dust) do
			local y = (d.y + age * d.speed) % h
			local glow = 0.5 + 0.5 * math.sin(age * d.beat + d.x)
			d.t:ClearAllPoints()
			d.t:SetPoint("CENTER", front, "BOTTOMLEFT", d.x + math.sin(age * 0.7 + d.y) * 14, y)
			d.t:SetSize(d.size * (0.7 + glow * 0.6), d.size * (0.7 + glow * 0.6))
			d.t:SetAlpha(come * glow * 0.85 * (1 - y / h))
		end
	end
	back:Hide()
	front:Hide()
	return fx
end

local function BuildPodium(parent, w, stageH, plan)
	local f = CreateFrame("Frame", nil, parent)
	local big = plan == BIG
	local columns = big and 3 or 2
	f:SetSize(w, stageH + 8 + 6 / columns * 50)
	local stage = CreateFrame("Frame", nil, f)
	stage:SetSize(w, stageH)
	stage:SetPoint("TOP")
	stage:SetClipsChildren(true) -- les marches sortent du sol, les étincelles restent dans la scène
	Fade(stage, w, stageH, -8, { 0.03, 0.02, 0.04, 1 }, { 0.03, 0.02, 0.04, 1 }):SetPoint("CENTER") -- tout au fond, sinon il cache la salle
	local hall = ns.Art(stage, "report", w, stageH, 0.5, -7)
	if hall then
		hall:SetPoint("CENTER")
		hall:SetVertexColor(0.62, 0.60, 0.66) -- un peu éteinte, pour que les joueurs et les lumières ressortent
	end
	Fade(stage, w, stageH * 0.5, -6, { 0.02, 0.01, 0.03, 0.85 }, { 0.02, 0.01, 0.03, 0 }):SetPoint("BOTTOM")
	Fade(stage, w, 110, -6, { 0.02, 0.01, 0.03, 0 }, { 0.02, 0.01, 0.03, 0.9 }):SetPoint("TOP")
	f.stage = stage

	local top = CreateFrame("Frame", nil, stage)
	top:SetAllPoints()
	top:SetFrameLevel(stage:GetFrameLevel() + 26)
	f.top = top
	f.title = ns.Title(top, big and 32 or 20, { 1, 0.86, 0.45 }, "CENTER")
	f.title:SetPoint("TOP", 0, big and -16 or -10)
	f.title:SetWidth(w - 90)
	f.sub = ns.Text(top, big and 14 or 12, C.text, "CENTER")
	f.sub:SetPoint("TOP", 0, big and -80 or -36)
	if big and Exists(FLOURISH) then
		local line = top:CreateTexture(nil, "ARTWORK")
		line:SetTexture(FLOURISH)
		line:SetTexCoord(5 / 512, 271 / 512, 411 / 512, 445 / 512)
		line:SetSize(290, 36)
		line:SetPoint("TOP", 0, -48)
	end

	f.steps = {}
	for i, one in ipairs(plan) do f.steps[i] = BuildStep(stage, i, one, w) end
	if big then f.sparks = BuildFireworks(stage, w, stageH) end

	f.merits = {}
	local half = (w - (columns - 1) * 8) / columns
	for i, m in ipairs(MERITS) do
		local b = CreateFrame("Frame", nil, f)
		b:SetSize(half, 46)
		b:SetPoint("TOPLEFT", (i - 1) % columns * (half + 8), -stageH - 8 - math.floor((i - 1) / columns) * 50)
		ns.Skin(b, false, 0.8)
		for _, t in ipairs(R.TYPES) do if t[1] == m[1] then ns.Icon(b, 32, t[4]):SetPoint("LEFT", 7, 0) end end
		local label = ns.Text(b, 11, C.dim)
		label:SetPoint("TOPLEFT", 47, -8)
		label:SetText(m[2])
		b.name = ns.Text(b, 13)
		b.name:SetPoint("BOTTOMLEFT", 47, 7)
		b.name:SetWidth(half - 120)
		b.name:SetWordWrap(false)
		b.value = ns.Text(b, 13, nil, "RIGHT")
		b.value:SetPoint("RIGHT", -10, 0)
		f.merits[m[1]] = b
	end

	-- L'état de la scène à l'instant « age ». Rejouable, et figé sur la fin quand on ne veut pas d'animation.
	local landed = 0
	function f.At(age)
		for i, step in ipairs(f.steps) do
			local part = math.max(0, math.min(1, (age - step.starts) / RISE))
			local up = 1 - (1 - part) ^ 3
			step:ClearAllPoints()
			step:SetPoint("BOTTOM", step.x, (up - 1) * (step.tall + 12))
			step.model:SetAlpha(math.max(0, math.min(1, (age - step.starts - RISE * 0.6) / 0.4)))
			step.crest:SetAlpha(part)
			local after = age - step.starts - RISE
			step.flash:SetAlpha(after > 0 and after < 0.6 and (0.6 - after) * (i == 1 and 1.6 or 0.9) or 0)
			if step.beam then
				step.beam:SetAlpha(math.max(0, math.min(1, after / 0.5)) * (0.42 + 0.10 * math.sin(age * 1.7 + i)))
				step.beam:SetRotation(math.sin(age * 0.6 + i * 2) * 0.05)
			end
			for k, t in ipairs(step.halo or {}) do
				t:SetAlpha(math.max(0, math.min(1, after / 0.6)) * (k == 1 and 0.75 or 0.35))
				t:SetRotation(age * (k == 1 and 0.12 or -0.3))
			end
			if step.shown and i == 1 and after > 0 and landed == 0 then
				landed = 1
				if f.Landed then f.Landed() end
			end
		end
		local winner = f.steps[1].starts + RISE
		f.top:SetAlpha(big and math.max(0, math.min(1, age / 0.4)) or 1)
		if f.sparks then f.sparks.At(age - winner) end
	end
	local age = 0
	stage:SetScript("OnUpdate", function(_, elapsed)
		age = age + elapsed
		f.At(age)
	end)
	function f.Play()
		age, landed = big and 0 or 60, big and 0 or 1
		f.At(age)
	end

	function f.Fill(run)
		if f.run == run and f.time == run.time and not big then return end -- la page se redessine souvent : on ne recharge pas les personnages pour rien
		f.run, f.time = run, run.time
		local list, total = R.Order(run, "damage")
		f.title:SetText(run.place or L["Donjon"])
		f.sub:SetText((L["%s de combat  -  %d boss  -  %s"]):format(Length(run.time), run.bosses or 0, run.done and L["terminé"] or L["en partie"]))
		for i, step in ipairs(f.steps) do
			local e = list[i]
			step.shown = e ~= nil
			step:SetShown(e ~= nil)
			if e then
				step.name:SetText(Colored(e.name, e.class))
				step.value:SetText((L["%s  -  %d %%"]):format(Count(e.amount), e.amount / math.max(1, total) * 100 + 0.5))
				Dress(step, e, run.test)
			end
		end
		for key, b in pairs(f.merits) do
			local e = R.Order(run, key)[1]
			b.name:SetText(e and Colored(e.name, e.class) or L["|cffa09a90personne|r"])
			b.value:SetText(e and Count(e.amount) or "")
			b:SetAlpha(e and 1 or 0.55)
		end
		f.Play()
	end
	return f
end

local function BuildCard()
	card = CreateFrame("Frame", "PixelHubPodiumFrame", UIParent)
	card:Hide()
	card:SetSize(984, 668)
	card:SetFrameStrata("HIGH")
	card:SetToplevel(true)
	ns.Movable(card, "podium", "CENTER", 0, 30)
	ns.Skin(card, true)
	table.insert(UISpecialFrames, "PixelHubPodiumFrame")
	card.podium = BuildPodium(card, 960, 500, BIG)
	card.podium:SetPoint("TOP", 0, -12)
	card.podium.Landed = function() ns.Play("podium") end
	local close = ns.Button(card, "X", 28, function() card:Hide() end)
	close:SetPoint("TOPRIGHT", -20, -20)
	close:SetFrameLevel(card:GetFrameLevel() + 60)
	local all = ns.Button(card, L["Tout le bilan"], 150, function() card:Hide(); ns.ReportCommand(L["donjons"]) end)
	all:SetPoint("BOTTOMLEFT", 12, 12)
	ns.Button(card, L["Revoir"], 110, function() card.podium.Play() end):SetPoint("LEFT", all, "RIGHT", 8, 0)
	ns.Button(card, L["Fermer"], 110, function() card:Hide() end):SetPoint("BOTTOMRIGHT", -12, 12)
end

-- Fin d'un donjon : appelé par la collecte, hors combat.
function R.Finished(run)
	if not run.test and (not ns.Opt(KEY, "card") or C_AddOns.IsAddOnLoaded("Podium")) then return end
	if not card then BuildCard() end
	card:Show() -- d'abord : le jeu ne charge pas un personnage dans un cadre caché
	card.podium.Fill(run)
end

local function Example()
	R.Finished({ test = true, place = L["Exemple : les Mortemines"], time = 1425, bosses = 6, done = true, players = {
		[R.Mine() and R.Mine().name or L["Toi"]] = { me = true, class = select(2, UnitClass("player")), damage = 48210, taken = 6120, kick = 4 },
		Brakka = { class = "WARRIOR", damage = 39870, taken = 52340, kick = 7, dead = 1 }, Selwyn = { class = "PRIEST", damage = 6100, heal = 61200, dispel = 9, taken = 4100 },
		Mirelle = { class = "ROGUE", damage = 51930, kick = 11, avoid = 3890, taken = 9800, dead = 3 }, Torgan = { class = "HUNTER", damage = 44100, taken = 3200, avoid = 800 } } })
end

---------------------------------------------------------------- page « Donjons »
local RUNS, side, open, scroll = 11, "runs", nil, 0
local function BuildRuns()
	local p = Page("runs")
	p.sides = {}
	for i, s in ipairs({ { "runs", L["Mes passages"] }, { "bosses", L["Boss de fin"] } }) do
		local b = ns.Button(p, s[2], 130, function() side, scroll = s[1], 0; window.Refresh() end)
		b:SetHeight(24)
		b:SetPoint("TOPLEFT", (i - 1) * 136, 0)
		p.sides[s[1]] = b
	end
	p.sum = ns.Text(p, 12, C.dim, "RIGHT")
	p.sum:SetPoint("TOPRIGHT", 0, -6)
	local left = 350
	p.list = CreateFrame("Frame", nil, p)
	p.list:SetSize(left, 480)
	p.list:SetPoint("TOPLEFT", 0, -34)
	p.rows = {}
	for i = 1, RUNS do
		local r = CreateFrame("Button", nil, p.list)
		r:SetSize(left, 40)
		r:SetPoint("TOPLEFT", 0, -(i - 1) * 43)
		r.shade = Paint(r, 0, 0, 0, 0.42)
		r.shade:SetAllPoints()
		Paint(r, 1, 1, 1, 0.07, "HIGHLIGHT"):SetAllPoints()
		r.name = ns.Text(r, 13)
		r.name:SetPoint("TOPLEFT", 10, -6)
		r.name:SetWidth(left - 100)
		r.name:SetWordWrap(false)
		r.info = ns.Text(r, 11, C.dim)
		r.info:SetPoint("BOTTOMLEFT", 10, 6)
		r.value = ns.Text(r, 13, C.gold, "RIGHT")
		r.value:SetPoint("RIGHT", -10, 0)
		r:SetScript("OnClick", function(self) open = self.run; window.Refresh() end)
		p.rows[i] = r
	end
	p.podium = BuildPodium(p, WIDE - left - 12, 326, SMALL)
	p.podium:SetPoint("TOPRIGHT", 0, -34)

	-- Boss de fin : trois colonnes, les vaincus en clair.
	p.bosses = CreateFrame("Frame", nil, p)
	p.bosses:SetSize(WIDE, 480)
	p.bosses:SetPoint("TOPLEFT", 0, -34)
	p.bars = {}
	local w = (WIDE - 12) / 2
	for i in ipairs(R.BOSSES) do
		local b = Bar(p.bosses, w, 26)
		b:SetPoint("TOPLEFT", (i - 1) % 2 * (w + 12), -math.floor((i - 1) / 2) * 29)
		b.icon.art:SetTexture("Interface\\Icons\\INV_Misc_Bone_HumanSkull_01")
		b.name:SetWidth(w - 90)
		p.bars[i] = b
	end
	p.scene = ns.Banner(p, "arena", WIDE, 470, 0.5, 0.8)
	p.scene:SetPoint("TOPLEFT", 0, -34)
	local words = CreateFrame("Frame", nil, p.scene)
	words:SetSize(520, 120)
	words:SetPoint("CENTER")
	ns.Skin(words, false, 0.88)
	local text = ns.Text(words, 14, nil, "CENTER")
	text:SetPoint("CENTER", 0, 18)
	text:SetWidth(470)
	text:SetText(L["Ton prochain donjon s'inscrira ici : durée, boss, et le podium du groupe."])
	ns.Button(words, L["Voir un exemple"], 160, Example):SetPoint("BOTTOM", 0, 12)
	p:EnableMouseWheel(true)
	p:SetScript("OnMouseWheel", function(_, delta) scroll = scroll - delta; window.Refresh() end)

	function p.Refresh()
		for key, b in pairs(p.sides) do b:SetAlpha(key == side and 1 or 0.5) end
		local list = {}
		local runs = R.Store().runs
		for i = #runs, 1, -1 do if R.People(runs[i]) > 0 then table.insert(list, runs[i]) end end
		local c = R.Mine()
		local onRuns = side == "runs"
		p.list:SetShown(onRuns and #list > 0)
		p.podium:SetShown(onRuns and #list > 0)
		p.scene:SetShown(onRuns and #list == 0)
		p.bosses:SetShown(not onRuns)
		if onRuns then
			p.sum:SetText(#list > 0 and ("%d %s"):format(#list, #list > 1 and L["passages notés"] or L["passage noté"]) or "")
			scroll = math.max(0, math.min(scroll, #list - RUNS))
			local found
			for _, r in ipairs(list) do if r == open then found = true end end
			if not found then open = list[1] end
			for i, r in ipairs(p.rows) do
				local run = list[scroll + i]
				r:SetShown(run ~= nil)
				r.run = run
				if run then
					local dead = 0
					for _, m in pairs(run.players) do dead = dead + (m.dead or 0) end
					r.shade:SetColorTexture(run == open and C.gold[1] * 0.35 or 0, run == open and C.gold[2] * 0.35 or 0, run == open and C.gold[3] * 0.35 or 0, run == open and 0.7 or 0.42)
					r.name:SetText(run.place)
					r.info:SetText(("%s  -  %s  -  %d %s"):format(date(L["%d/%m %H:%M"], run.at), run.hero or "", dead, dead > 1 and L["morts"] or L["mort"]))
					r.value:SetText(Length(run.time))
				end
			end
			if open then p.podium.Fill(open) end
		else
			local down = 0
			for i, b in ipairs(p.bars) do
				local boss = R.BOSSES[i]
				local n = c and c.values["boss" .. boss[1]] or 0
				local name = select(2, GetAchievementInfo(boss[1]))
				if n > 0 then down = down + 1 end
				b.Set(ns.Readable(name) or boss[2], n > 0 and "x" .. n or "", n > 0 and 1 or 0)
				b:Show()
				b:SetAlpha(n > 0 and 1 or 0.5)
			end
			p.sum:SetText((L["%d %s sur %d"]):format(down, down > 1 and L["vaincus"] or L["vaincu"], #R.BOSSES))
		end
	end
end

---------------------------------------------------------------- page « JcJ »
-- Deux vues : par champ de bataille (compteurs du jeu, depuis la création du personnage) et les parties notées une à une.
local LINES, view, field, span, everyone, down, sample = 10, "fields", 0, -1, false, 0, nil
local SPANS = { { -1, L["Tout"] }, { 6, L["7 jours"] }, { 29, L["30 jours"] } }
local RESULTS = { won = { L["Victoire"], 0.35, 0.85, 0.45 }, lost = { L["Défaite"], 1, 0.42, 0.31 }, draw = { L["Match nul"], 0.8, 0.8, 0.8 }, left = { L["Quittée"], 0.63, 0.60, 0.56 } }
local GRID = { { "blows", L["Coups fatals"], 446 }, { "kills", L["Victoires hon."], 536 }, { "deaths", L["Morts"], 586 }, { "damage", L["Dégâts"], 672 }, { "heal", L["Soins"], 752 }, { "honor", L["Honneur"], 828 } }

local function Percent(part) return part and (L["%d %%"]):format(part * 100 + 0.5) or "-" end
local function Average(n, times) return times > 0 and ns.Decimal(("%.1f"):format(n / times)) or "-" end
local function RateColor(part)
	if not part then return 0.63, 0.60, 0.56 end
	if part >= 0.5 then return 0.35, 0.85, 0.45 end
	return 1, 0.42, 0.31
end
local function FieldOf(map) for _, b in ipairs(R.BATTLES) do if b.map == map then return b end end end

-- Des chiffres inventés, pour voir la page avant sa première partie. Rien n'est enregistré.
local function Sample()
	local values, matches = { honor = 1284, killed = 212, duelsWon = 31, duelsLost = 24, bgBlows = 0, bg = 0, bgWon = 0 }, {}
	for i, n in ipairs({ { 64, 37, 512, 148, 171 }, { 41, 19, 366, 97, 122 }, { 12, 7, 214, 25, 38 }, { 23, 11, 149, 52, 67 } }) do
		local b = R.BATTLES[i]
		for k, key in ipairs(R.COUNTS) do values[key .. b.map] = n[k] end
		for k, goal in ipairs(b.goals) do values["goal" .. goal[1]] = n[1] * (4 - k) end
		values.bg, values.bgWon, values.bgBlows = values.bg + n[1], values.bgWon + n[2], values.bgBlows + n[4]
	end
	local now = time()
	for i = 1, 26 do
		local b, won = R.BATTLES[i * 7 % 4 + 1], i * 5 % 9 < 5
		table.insert(matches, { map = b.map, at = now - (27 - i) * 21000, time = 560 + i * 97 % 900, result = i == 14 and "left" or won and "won" or "lost", blows = i ~= 14 and i * 3 % 8 or nil, kills = 9 + i * 11 % 28,
			deaths = i * 5 % 7, damage = 8200 + i * 7919 % 31000, heal = i * 613 % 4200, honor = won and 210 + i * 17 % 90 or 80 + i * 13 % 50, goals = { { b.goals[1][2], 1 + i % 3 } } })
	end
	return { name = L["Exemple"], values = values, rank = 4, matches = matches }
end

-- Les chiffres à montrer : l'exemple, tous tes personnages réunis, ou la fiche regardée.
local function Fighters()
	if sample then return sample end
	local out, store = { values = {}, matches = {} }, R.Store()
	local shown, guids = Shown(), {}
	for guid, c in pairs(store.chars) do
		if everyone and c.own or not everyone and c == shown then
			guids[guid] = true
			for key, n in pairs(c.values) do out.values[key] = (out.values[key] or 0) + n end
		end
	end
	if everyone then out.name = L["Tous mes personnages"]
	elseif shown then
		out.name, out.rank, out.other = Colored(shown.name or "?", shown.class), shown.rank, not shown.own
		out.alliance = shown.faction == "Alliance"
	end
	for _, m in ipairs(store.matches) do if guids[m.owner] then table.insert(out.matches, m) end end
	return out
end

local function RankText(rank, alliance)
	if not rank then return "" end
	if rank <= 0 then return L["Rang JcJ : aucun"] end
	local title = _G["PVP_RANK_" .. (4 + rank) .. "_" .. (alliance and 1 or 0)]
	return L["Rang JcJ : "] .. rank .. (type(title) == "string" and " (" .. title .. ")" or "")
end

local function BuildBattles()
	local p = Page("pvp")
	p.views = {}
	for i, v in ipairs({ { "fields", L["Par champ de bataille"] }, { "matches", L["Mes parties"] } }) do
		local b = ns.Button(p, v[2], i == 1 and 170 or 120, function() view, down = v[1], 0; window.Refresh() end)
		b:SetHeight(24)
		b:SetPoint("TOPLEFT", (i - 1) * 176, 0)
		p.views[v[1]] = b
	end
	p.every = ns.Button(p, "", 180, function()
		if sample then sample = nil else everyone, down = not everyone, 0 end
		window.Refresh()
	end)
	p.every:SetHeight(24)
	p.every:SetPoint("TOPRIGHT")
	p.name = ns.Text(p, 13, nil, "RIGHT")
	p.name:SetPoint("RIGHT", p.every, "LEFT", -12, 0)
	p.name:SetWidth(340)
	p.name:SetWordWrap(false)
	local w = (WIDE - 30) / 4
	local function Tiles(parent, y, list)
		local set = {}
		for i, t in ipairs(list) do
			set[i] = Tile(parent, w, t[1], t[2], t[3])
			set[i]:SetPoint("TOPLEFT", (i - 1) * (w + 10), y)
		end
		return set
	end
	-- Le bas de la page : quelques chiffres côte à côte.
	local function Strip(parent, labels)
		local s = Panel(parent, WIDE, 48)
		s:SetPoint("BOTTOMLEFT")
		s.cells = {}
		for i, label in ipairs(labels) do
			local cell = CreateFrame("Frame", nil, s)
			cell:SetSize(WIDE / #labels, 48)
			cell:SetPoint("LEFT", (i - 1) * WIDE / #labels, 0)
			local value, text = ns.Text(cell, 15, nil, "CENTER"), ns.Text(cell, 11, C.dim, "CENTER")
			value:SetPoint("TOP", 0, -7)
			text:SetPoint("BOTTOM", 0, 7)
			text:SetText(label)
			s.cells[i] = value
		end
		return s
	end

	-- Vue 1 : une carte par champ de bataille.
	local f = CreateFrame("Frame", nil, p)
	f:SetAllPoints()
	p.fields = f
	f.tiles = Tiles(f, -32, { { "arena", "Achievement_BG_masterofallBGs", L["Taux de victoire"] }, { "path", "Achievement_BG_winWSG", L["Parties jouées"] },
		{ "gear", "Achievement_BG_killingblow_most", L["Coups fatals en champ"] }, { "invites", "INV_Sword_27", L["Victoires honorables"] } })
	f.cards = {}
	local wide, tall = (WIDE - 10) / 2, 170
	for i, b in ipairs(R.BATTLES) do
		local card = ns.Banner(f, b.art, wide, tall, 0.4, 0.94)
		card:SetPoint("TOPLEFT", (i - 1) % 2 * (wide + 10), -114 - math.floor((i - 1) / 2) * (tall + 10))
		ns.Icon(card, 34, b.icon):SetPoint("TOPLEFT", 10, -10)
		-- Les textes sont posés sur un voile sombre, pour rester lisibles sur la peinture.
		local veil = Paint(card, 0, 0, 0, 0.5, "BORDER")
		veil:SetPoint("BOTTOMLEFT", 1, 1)
		veil:SetSize(wide - 2, 104)
		local name = ns.Title(card, 16)
		name:SetPoint("TOPLEFT", 54, -18)
		name:SetText(b.name)
		card.rate = ns.Title(card, 26, C.text, "RIGHT")
		card.rate:SetPoint("TOPRIGHT", -14, -14)
		card.back = Paint(card, 0, 0, 0, 0.6, "ARTWORK")
		card.back:SetPoint("TOPLEFT", 12, -72)
		card.back:SetSize(wide - 24, 8)
		card.fill = card:CreateTexture(nil, "OVERLAY")
		card.fill:SetPoint("TOPLEFT", 12, -72)
		card.fill:SetHeight(8)
		card.count = ns.Text(card, 13)
		card.count:SetPoint("TOPLEFT", 12, -88)
		card.cells = {}
		for k, label in ipairs({ L["Coups fatals"], L["Victoires honorables"], L["Morts"] }) do
			local value, text = ns.Text(card, 14), ns.Text(card, 11, C.dim)
			value:SetPoint("TOPLEFT", 12 + (k - 1) * 134, -108)
			text:SetPoint("TOPLEFT", 12 + (k - 1) * 134, -127)
			text:SetText(label)
			card.cells[k] = value
		end
		card.goals = ns.Text(card, 12, C.dim)
		card.goals:SetPoint("BOTTOMLEFT", 12, 8)
		card.goals:SetWidth(wide - 24)
		card.goals:SetWordWrap(false)
		card:EnableMouse(true)
		card:SetScript("OnMouseUp", function() view, field, down = "matches", b.map, 0; window.Refresh() end)
		card:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
			GameTooltip:AddLine(L["Clic : voir tes parties ici"], 0.45, 0.85, 0.45)
			GameTooltip:Show()
		end)
		card:SetScript("OnLeave", function() GameTooltip:Hide() end)
		f.cards[i] = card
	end
	f.strip = Strip(f, { L["Duels gagnés"], L["Duels perdus"], L["Tué par un joueur"], L["Coups fatals par partie"], L["Champ favori"] })

	-- Vue 2 : les parties notées par Pixel-Hub.
	local g = CreateFrame("Frame", nil, p)
	g:SetAllPoints()
	p.matches = g
	g.filters, g.spans = {}, {}
	local x = 0
	local function Filter(set, key, label, width, onClick)
		local b = ns.Button(g, label, width, function() onClick(); down = 0; window.Refresh() end)
		b:SetHeight(24)
		b:SetPoint("TOPLEFT", x, -32)
		x = x + width + 6
		set[key] = b
	end
	Filter(g.filters, 0, L["Tous"], 70, function() field = 0 end)
	for _, b in ipairs(R.BATTLES) do Filter(g.filters, b.map, b.short, 100, function() field = b.map end) end
	x = WIDE - 3 * 96 - 12
	for _, s in ipairs(SPANS) do Filter(g.spans, s[1], s[2], 96, function() span = s[1] end) end
	g.tiles = Tiles(g, -64, { { "arena", "Achievement_BG_masterofallBGs", L["Taux de victoire"] }, { "levelup", "Achievement_BG_winbyten", L["Série en cours"] },
		{ "gear", "Achievement_BG_killingblow_most", L["Fatals / morts par partie"] }, { "report", "Achievement_BG_topDPS", L["Honneur par partie"] } })
	g.heads = {}
	for _, col in ipairs(GRID) do
		local t = ns.Text(g, 11, C.dim, "RIGHT")
		t:SetPoint("TOPRIGHT", g, "TOPLEFT", col[3], -146)
		t:SetText(col[2])
		table.insert(g.heads, t)
	end
	g.rows = {}
	for i = 1, LINES do
		local r = CreateFrame("Frame", nil, g)
		r:SetSize(WIDE, 28)
		r:SetPoint("TOPLEFT", 0, -163 - (i - 1) * 30)
		Paint(r, 0, 0, 0, 0.42):SetAllPoints()
		r.mark = Paint(r, 1, 1, 1, 1, "ARTWORK")
		r.mark:SetPoint("LEFT")
		r.mark:SetSize(4, 28)
		r.result, r.place, r.when = ns.Text(r, 13), ns.Text(r, 13), ns.Text(r, 11, C.dim)
		r.result:SetPoint("LEFT", 14, 0)
		r.place:SetPoint("LEFT", 92, 0)
		r.place:SetWidth(160)
		r.place:SetWordWrap(false)
		r.when:SetPoint("LEFT", 258, 0)
		for _, col in ipairs(GRID) do
			r[col[1]] = ns.Text(r, 13, nil, "RIGHT")
			r[col[1]]:SetPoint("RIGHT", r, "LEFT", col[3], 0)
		end
		r:EnableMouse(true)
		r:SetScript("OnEnter", function(self)
			local m = self.match
			if not m then return end
			GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
			GameTooltip:AddLine(self.title, 1, 0.82, 0.36)
			local c = R.Store().chars[m.owner or ""]
			if c then GameTooltip:AddLine(Colored(c.name or "?", c.class)) end
			if m.time > 0 then GameTooltip:AddDoubleLine(L["Durée"], Length(m.time), 0.63, 0.60, 0.56, 1, 1, 1) end
			for _, goal in ipairs(m.goals or {}) do GameTooltip:AddDoubleLine(goal[1], Count(goal[2]), 0.63, 0.60, 0.56, 1, 1, 1) end
			GameTooltip:Show()
		end)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		g.rows[i] = r
	end
	g.strip = Strip(g, { L["Parties"], L["Durée moyenne"], L["Record de coups fatals"], L["Record de dégâts"], L["Record de soins"], L["Meilleure série"] })
	g.scene = ns.Banner(g, "alterac", WIDE, 300, 0.5, 0.8)
	g.scene:SetPoint("TOPLEFT", 0, -163)
	local words = CreateFrame("Frame", nil, g.scene)
	words:SetSize(560, 110)
	words:SetPoint("CENTER")
	ns.Skin(words, false, 0.88)
	g.words = ns.Text(words, 14, nil, "CENTER")
	g.words:SetPoint("CENTER", 0, 18)
	g.words:SetWidth(520)
	ns.Button(words, L["Voir un exemple"], 160, function() sample, field, span, down = Sample(), 0, -1, 0; window.Refresh() end):SetPoint("BOTTOM", 0, 10)
	p:EnableMouseWheel(true)
	p:SetScript("OnMouseWheel", function(_, delta)
		if view ~= "matches" then return end
		down = down - delta
		window.Refresh()
	end)

	local function RefreshFields(who)
		local v = who.values
		local played, won = v.bg or 0, v.bgWon or 0
		local rate = played > 0 and won / played or nil
		f.tiles[1].value:SetText(Percent(rate))
		f.tiles[1].value:SetTextColor(RateColor(rate))
		f.tiles[1].gain:SetText(played > 0 and GOOD .. Count(won) .. "|r - " .. BAD .. Count(math.max(0, played - won)) .. "|r" or "")
		f.tiles[2].value:SetText(Count(played))
		f.tiles[3].value:SetText(Count(v.bgBlows))
		f.tiles[4].value:SetText(Count(v.honor))
		local favorite, most = "-", 0
		for i, card in ipairs(f.cards) do
			local b = R.BATTLES[i]
			local function Of(key) return v[key .. b.map] or 0 end
			local n, wins = Of("played"), Of("won")
			local part = n > 0 and wins / n or nil
			if n > most then favorite, most = b.short, n end
			card.rate:SetText(Percent(part))
			card.rate:SetTextColor(RateColor(part))
			card.fill:SetShown(wins > 0)
			card.fill:SetWidth(math.max(1, (wide - 24) * math.min(1, part or 0)))
			card.fill:SetColorTexture(RateColor(part))
			card.count:SetText(n == 0 and L["Pas encore joué"] or (L["%s jouées   %s gagnées   %s sans victoire"]):format(Count(n), GOOD .. Count(wins) .. "|r", BAD .. Count(math.max(0, n - wins)) .. "|r"))
			for k, key in ipairs({ "blows", "kills", "deaths" }) do
				local total = Of(key)
				card.cells[k]:SetText(Count(total) .. (n > 0 and (L["  |cffa09a90%s par partie|r"]):format(Average(total, n)) or ""))
				ns.Fit(card.cells[k], 128)
			end
			local goals = {}
			for _, goal in ipairs(b.goals) do table.insert(goals, goal[2] .. " : |cffffffff" .. Count(v["goal" .. goal[1]]) .. "|r") end
			card.goals:SetText(table.concat(goals, "     "))
		end
		local cells = f.strip.cells
		cells[1]:SetText(Count(v.duelsWon))
		cells[2]:SetText(Count(v.duelsLost))
		cells[3]:SetText(Count(v.killed))
		cells[4]:SetText(Average(v.bgBlows or 0, played))
		cells[5]:SetText(favorite)
	end

	local function RefreshMatches(who)
		for key, b in pairs(g.filters) do b:SetAlpha(key == field and 1 or 0.5) end
		for key, b in pairs(g.spans) do b:SetAlpha(key == span and 1 or 0.5) end
		local list, since = {}, span >= 0 and R.Day() - span
		for _, m in ipairs(who.matches) do
			if (field == 0 or m.map == field) and (not since or R.Day(m.at) >= since) then table.insert(list, m) end
		end
		local sum = R.Sum(list)
		g.tiles[1].value:SetText(Percent(sum.rate))
		g.tiles[1].value:SetTextColor(RateColor(sum.rate))
		g.tiles[1].gain:SetText(sum.rate and GOOD .. sum.won .. "|r - " .. BAD .. sum.lost .. "|r" or "")
		local run = math.abs(sum.streak)
		g.tiles[2].value:SetText(run == 0 and "-" or run .. " " .. (sum.streak > 0 and (run > 1 and L["victoires"] or L["victoire"]) or run > 1 and L["défaites"] or L["défaite"]))
		g.tiles[2].value:SetTextColor(RateColor(run > 0 and (sum.streak > 0 and 1 or 0) or nil))
		g.tiles[3].value:SetText(sum.scored > 0 and Average(sum.blows, sum.scored) .. " / " .. Average(sum.deaths, sum.scored) or "-")
		g.tiles[4].value:SetText(sum.scored > 0 and Count(sum.honor / sum.scored) or "-")
		g.scene:SetShown(#list == 0)
		for _, t in ipairs(g.heads) do t:SetShown(#list > 0) end
		g.words:SetText(who.other and L["Les parties d'un autre joueur ne sont pas visibles. Ses totaux sont dans « Par champ de bataille »."]
			or #who.matches > 0 and L["Aucune partie avec ce filtre."]
			or L["Tes prochaines parties s'inscriront ici une par une. Celles d'avant sont déjà comptées dans « Par champ de bataille »."])
		down = math.max(0, math.min(down, #list - LINES))
		for i, r in ipairs(g.rows) do
			local m = list[#list - down - i + 1] -- la plus récente en haut
			r.match = m
			r:SetShown(m ~= nil)
			if m then
				local result, b = RESULTS[m.result], FieldOf(m.map)
				r.title = b and b.name or m.place or "?"
				r.mark:SetColorTexture(result[2], result[3], result[4], 1)
				r.result:SetText(result[1])
				r.result:SetTextColor(result[2], result[3], result[4])
				r.place:SetText(r.title)
				r.when:SetText(date(L["%d/%m %H:%M"], m.at))
				for _, col in ipairs(GRID) do r[col[1]]:SetText(m.blows and Count(m[col[1]]) or "-") end
			end
		end
		local cells = g.strip.cells
		cells[1]:SetText(sum.total .. (#list > LINES and L["  |cffa09a90(molette : suite)|r"] or ""))
		cells[2]:SetText(sum.timed > 0 and Length(sum.time / sum.timed) or "-")
		for i, key in ipairs({ "blows", "damage", "heal" }) do cells[i + 2]:SetText(sum.top[key] and Count(sum.top[key]) or "-") end
		cells[6]:SetText(sum.best > 0 and sum.best .. " " .. (sum.best > 1 and L["victoires"] or L["victoire"]) or "-")
	end

	function p.Refresh()
		local who = Fighters()
		for key, b in pairs(p.views) do b:SetAlpha(key == view and 1 or 0.5) end
		p.every.Label(sample and L["Fermer l'exemple"] or everyone and L["Ce personnage"] or L["Tous mes personnages"])
		local rank = RankText(who.rank, who.alliance)
		p.name:SetText((who.name or "") .. (rank ~= "" and "   |cffa09a90" .. rank .. "|r" or ""))
		f:SetShown(view == "fields")
		g:SetShown(view == "matches")
		if view == "fields" then RefreshFields(who) else RefreshMatches(who) end
	end
end

---------------------------------------------------------------- page « Mes héros »
local HEROES, below, others = 11, 0, false
local COLS = { { "level", L["Niveau"], 330 }, { "kills", L["Tués"], 420 }, { "quests", L["Quêtes"], 510 }, { "deaths", L["Morts"], 590 }, { "money", L["Or"], 730 } }
local function BuildHeroes()
	local p = Page("heroes")
	-- Retirer une fiche : un premier clic demande confirmation, le second supprime. Le personnage joué reste.
	local sure
	local function Remove(guid)
		if guid == select(2, R.Mine()) then return end
		if sure == guid then
			sure = nil
			R.Store().chars[guid] = nil
			if who == guid then who = nil end
		else
			sure = guid
			C_Timer.After(4, function()
				if sure ~= guid then return end
				sure = nil
				if R.Visible() then window.Refresh() end
			end)
		end
		window.Refresh()
	end
	p.look = ns.Button(p, L["Regarder ma cible"], 160, function() R.Inspect("target") end)
	p.look:SetHeight(24)
	p.look:SetPoint("TOPLEFT")
	p.others = ns.Button(p, L["Joueurs regardés"], 160, function() others, below = not others, 0; window.Refresh() end)
	p.others:SetHeight(24)
	p.others:SetPoint("LEFT", p.look, "RIGHT", 6, 0)
	p.sum = ns.Text(p, 13, nil, "RIGHT")
	p.sum:SetPoint("TOPRIGHT", 0, -5)
	for _, col in ipairs(COLS) do
		local t = ns.Text(p, 11, C.dim, "RIGHT")
		t:SetPoint("TOPRIGHT", p, "TOPLEFT", col[3], -36)
		t:SetText(col[2])
	end
	p.rows = {}
	for i = 1, HEROES do
		local r = CreateFrame("Button", nil, p)
		r:SetSize(WIDE, 38)
		r:SetPoint("TOPLEFT", 0, -54 - (i - 1) * 40)
		r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		Paint(r, 0, 0, 0, 0.42):SetAllPoints()
		Paint(r, 1, 1, 1, 0.07, "HIGHLIGHT"):SetAllPoints()
		r.icon = ns.Icon(r, 28, "INV_Misc_QuestionMark")
		r.icon:SetPoint("LEFT", 5, 0)
		r.name = ns.Text(r, 14)
		r.name:SetPoint("LEFT", 44, 0)
		r.name:SetWidth(230)
		r.name:SetWordWrap(false)
		for _, col in ipairs(COLS) do
			r[col[1]] = ns.Text(r, 13, nil, "RIGHT")
			r[col[1]]:SetPoint("RIGHT", r, "LEFT", col[3], 0)
		end
		r.at = ns.Text(r, 11, C.dim, "RIGHT")
		r.at:SetPoint("RIGHT", -42, 0)
		r.drop = ns.Button(r, "X", 100, function() Remove(r.guid) end)
		r.drop:SetSize(24, 24)
		r.drop:SetPoint("RIGHT", -8, 0)
		r.drop:HookScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:AddLine(L["Retirer de la liste"], 1, 0.82, 0.36)
			GameTooltip:Show()
		end)
		r.drop:HookScript("OnLeave", function() GameTooltip:Hide() end)
		r:SetScript("OnClick", function(self, mouse)
			if mouse == "RightButton" then return Remove(self.guid) end
			who, tab = self.guid, "me"
			if select(2, R.Mine()) == who then who = nil end
			window.Refresh()
		end)
		r:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
			GameTooltip:AddLine(L["Clic : ouvrir sa fiche"], 0.45, 0.85, 0.45)
			if self.guid ~= select(2, R.Mine()) then GameTooltip:AddLine(L["Clic droit : retirer de la liste"], 0.45, 0.85, 0.45) end
			GameTooltip:Show()
		end)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		p.rows[i] = r
	end
	p.none = ns.Text(p, 14, C.dim, "CENTER")
	p.none:SetPoint("CENTER")
	p.none:SetText(L["Cible un joueur proche, puis clique sur « Regarder ma cible »."])
	p.hint = ns.Text(p, 11, C.dim)
	p.hint:SetPoint("BOTTOMLEFT")
	p:EnableMouseWheel(true)
	p:SetScript("OnMouseWheel", function(_, delta) below = below - delta; window.Refresh() end)

	function p.Refresh()
		local list, gold = {}, 0
		for guid, c in pairs(R.Store().chars) do
			if c.own then gold = gold + (c.money or 0) end
			if (c.own or false) ~= others then table.insert(list, { guid, c }) end
		end
		table.sort(list, function(a, b)
			if (a[2].level or 0) ~= (b[2].level or 0) then return (a[2].level or 0) > (b[2].level or 0) end
			return (a[2].name or "") < (b[2].name or "")
		end)
		p.others.Label(others and L["Mes personnages"] or L["Joueurs regardés"])
		p.sum:SetText(L["Or de tous mes personnages : "] .. Coins(gold))
		p.none:SetShown(#list == 0)
		below = math.max(0, math.min(below, #list - HEROES))
		for i, r in ipairs(p.rows) do
			local e = list[below + i]
			r:SetShown(e ~= nil)
			if e then
				local c = e[2]
				r.guid = e[1]
				r.icon.art:SetAtlas("classicon-" .. (c.class or "warrior"):lower())
				r.name:SetText(Colored(c.name or "?", c.class))
				r.level:SetText(c.level or "?")
				for _, key in ipairs({ "kills", "quests", "deaths" }) do r[key]:SetText(Count(c.values[key])) end
				r.money:SetText(c.money and Coins(c.money) or "|cffa09a90-|r")
				local asking = sure == r.guid
				r.drop:SetShown(r.guid ~= select(2, R.Mine()))
				r.drop:SetWidth(asking and 100 or 24)
				r.drop.Label(asking and BAD .. L["Supprimer ?"] .. "|r" or "X")
				r.at:SetText(not asking and c.at and date(L["%d/%m"], c.at) or "")
			end
		end
		p.hint:SetText((others and "" or L["Un personnage apparaît ici après sa première connexion avec ce module.  "]) .. (#list > HEROES and L["Molette : suite"] or ""))
	end
end

---------------------------------------------------------------- fenêtre
local TABS = { { "me", L["Personnage"], "report", "INV_Misc_Note_02" }, { "gold", L["Or"], "loot", "INV_Misc_Coin_02" }, { "fight", L["Combats"], "arena", "Ability_DualWield" },
	{ "runs", L["Donjons"], "books", "INV_Misc_Bone_HumanSkull_01" }, { "pvp", L["JcJ"], "invites", "Achievement_BG_winWSG" }, { "heroes", L["Mes héros"], "levelup", "INV_Misc_GroupLooking" } }
local function Build()
	window = CreateFrame("Frame", "PixelHubReportFrame", UIParent)
	window:Hide()
	window:SetSize(WIDTH, HEIGHT)
	window:SetFrameStrata("HIGH")
	window:SetToplevel(true)
	ns.Movable(window, "report", "CENTER", 0, 10)
	ns.Skin(window, true)
	table.insert(UISpecialFrames, "PixelHubReportFrame")
	ns.Cover(window, "report", 62)
	ns.Icon(window, 42, "Achievement_BG_winWSG"):SetPoint("TOPLEFT", 20, -16)
	local title = ns.Title(window, 22)
	title:SetPoint("TOPLEFT", 74, -17)
	title:SetText(L["Bilan"])
	window.sub = ns.Text(window, 12, C.dim)
	window.sub:SetPoint("TOPLEFT", 74, -43)
	window.sub:SetText(L["Ta vie, ton or et tes combats en chiffres"])
	ns.Emblem(window, 40):SetPoint("TOPRIGHT", -54, -16)
	ns.Button(window, "X", 28, function() window:Hide() end):SetPoint("TOPRIGHT", -16, -18)
	window.pages, window.tabs = {}, {}
	local w = (WIDE - (#TABS - 1) * 8) / #TABS
	for i, t in ipairs(TABS) do
		local b = ns.PictureTab(window, w, 38, t[3], t[4], t[2], function()
			tab = t[1]
			window.Refresh()
		end)
		b:SetPoint("TOPLEFT", PAD + (i - 1) * (w + 8), -78)
		window.tabs[t[1]] = b
	end
	BuildMe()
	BuildGold()
	BuildFight()
	BuildRuns()
	BuildBattles()
	BuildHeroes()
	function window.Refresh()
		for key, b in pairs(window.tabs) do b.On(key == tab) end
		for key, p in pairs(window.pages) do p:SetShown(key == tab) end
		window.pages[tab].Refresh()
	end
	window:SetScript("OnShow", function()
		R.Capture()
		R.Pump()
		window.Refresh()
	end)
end

function R.Visible() return window and window:IsShown() end
function R.Changed(guid)
	if guid and window then who, tab = guid, "me" end
	if R.Visible() then window.Refresh() end
end
ns.On("PLAYER_REGEN_DISABLED", function() if R.Visible() and tab == "fight" then window.Refresh() end end)

local WORDS = { ["or"] = "gold", gold = "gold", fight = "fight", fights = "fight", dungeon = "runs", dungeons = "runs", heroes = "heroes", pvp = "pvp", jcj = "pvp", bg = "pvp", combat = "fight", combats = "fight", stats = "fight", donjon = "runs", donjons = "runs", heros = "heroes", ["héros"] = "heroes" }
function ns.ReportCommand(words)
	if not ns.Active(KEY) then return ns.Print(L["le module Bilan n'est pas actif."]) end
	words = strtrim(words or "")
	if words == "test" then return Example() end
	if not window then Build() end
	if words == "cible" or words == "target" then
		window:Show()
		return R.Inspect("target")
	end
	if WORDS[words] then
		tab = WORDS[words]
		if window:IsShown() then window.Refresh() else window:Show() end
		return
	end
	who = nil
	window:SetShown(not window:IsShown())
end

ns.NewModule({
	key = KEY,
	icon = "Achievement_BG_winWSG",
	art = "warrior-arms",
	group = L["Personnage"],
	name = L["Bilan"],
	desc = L["Ta vie en chiffres : créatures, quêtes, morts, métiers, l'or gagné et dépensé par source, tes combats, tes champs de bataille, et le podium de chaque donjon. |cffffd15c/ph bilan|r ouvre la fenêtre, |cffffd15c/ph jcj|r tes champs de bataille."],
	default = true,
	options = { { key = "card", name = L["Podium du groupe à la fin d'un donjon"], default = true } },
	Enable = R.Start,
	Disable = function()
		if window then window:Hide() end
		if card then card:Hide() end
	end,
	BuildPage = function(page, anchor)
		local go = ns.Button(page, L["Ouvrir le bilan"], 160, function() ns.ReportCommand() end)
		go:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -12)
		local try = ns.Button(page, L["Voir un podium d'exemple"], 200, function() ns.ReportCommand("test") end)
		try:SetPoint("LEFT", go, "RIGHT", 10, 0)
		ns.Button(page, L["Choisir le son"], 150, function() ns.ShowSounds("podium") end):SetPoint("LEFT", try, "RIGHT", 10, 0)
	end,
})
