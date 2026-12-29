-- Barre d'infos : FPS, latence, coordonnées, durabilité, or, expérience.
local _, ns = ...
local L = ns.L
local bar, title, ruler
local KEY = "infobar"

local function Durability()
	local lowest
	for slot = 1, 18 do
		local current, maximum = GetInventoryItemDurability(slot)
		if current and maximum and maximum > 0 then
			lowest = math.min(lowest or 1, current / maximum)
		end
	end
	return lowest
end

local function Coordinates()
	local map = ns.Readable(C_Map.GetBestMapForUnit("player"))
	local pos = map and C_Map.GetPlayerMapPosition(map, "player") -- nil en donjon
	if not pos then return end
	local x, y = pos:GetXY()
	x, y = ns.Readable(x), ns.Readable(y)
	if x and y then return ("%.1f, %.1f"):format(x * 100, y * 100) end
end

local function Equipment()
	local d = Durability()
	if not d then return L["Équip. –"] end
	return (L["Équip. |cff%s%d%%|r"]):format(d < 0.25 and "ff5a46" or "5ad973", d * 100)
end

-- Le plus large que puisse devenir l'or tant qu'il garde le même nombre de chiffres.
local function WidestGold()
	local gold = math.floor(GetMoney() / 10000)
	local nines = gold > 0 and 10 ^ #tostring(gold) - 1 or 0
	return C_CurrencyInfo.GetCoinTextureString(nines * 10000 + 8888)
end

---------------------------------------------------------------- expérience
-- Le rythme porte sur la dernière demi-heure de jeu : il suit ce que tu fais maintenant, et une quête rendue ne le fausse pas longtemps.
local WINDOW, PAUSE, SOON = 1800, 120, 60
local track -- { who, start, seen, xp, max, total, gains = { { heure, gain }, ... } }, gardé dans les réglages pour survivre à un /reload

local function Leveling()
	return GameRulesUtil.CanShowExperienceBar() -- faux au niveau maximum, ou si l'expérience est coupée
end

local function StartTrack()
	local who, now, old = ns.Readable(UnitGUID("player")), GetTime(), ns.db.xp
	local pause = old and old.who == who and now - old.seen
	if pause and pause >= 0 and pause < PAUSE then track = old
	else track = { who = who, start = now, seen = now, total = 0, gains = {} } end
	ns.db.xp = track
end

-- Lu deux fois par seconde avec le reste de la barre.
local function Track()
	local now = GetTime()
	local xp, max = ns.Readable(UnitXP("player")), ns.Readable(UnitXPMax("player"))
	track.seen = now
	if not xp or not max or max <= 0 then return end
	if track.xp and xp ~= track.xp then
		-- Niveau passé : la fin de l'ancien, plus le début du nouveau.
		local gain = (max ~= track.max or xp < track.xp) and track.max - track.xp + xp or xp - track.xp
		table.insert(track.gains, { now, gain })
		track.total = track.total + gain
	end
	track.xp, track.max = xp, max
	while track.gains[1] and now - track.gains[1][1] > WINDOW do
		track.total = track.total - table.remove(track.gains, 1)[2]
	end
end

-- Expérience par heure ; rien tant qu'il n'y a pas une minute de recul et un premier gain.
local function Rate()
	local elapsed = math.min(GetTime() - track.start, WINDOW)
	if elapsed >= SOON and track.total > 0 then return track.total / elapsed * 3600 end
end

local function RateText()
	local rate, text = Rate(), "–"
	if rate and rate < 10000 then
		text = ("%d"):format(rate):gsub("^(%d)(%d%d%d)$", ns.french and "%1 %2" or "%1,%2")
	elseif rate then
		text = ns.Decimal(("%.1f k"):format(math.min(rate / 1000, 999.9)))
	end
	return (L["|cffffd100%s|r XP/h"]):format(text)
end

local function NextLevel()
	local rate, text = Rate(), "–"
	if rate and track.xp then
		local minutes = math.ceil((track.max - track.xp) / rate * 60)
		if minutes < 60 then text = (L["%d min"]):format(minutes)
		elseif minutes < 6000 then text = (L["%d h %02d"]):format(math.floor(minutes / 60), minutes % 60)
		else text = "> 99 h" end
	end
	return (L["Niv. %d : |cffffd100%s|r"]):format((ns.Readable(UnitLevel("player")) or 0) + 1, text)
end

-- Expérience doublée encore en réserve, en part d'un niveau (150 % au plus dans le jeu).
local function Rest()
	local rest, max = ns.Readable(GetXPExhaustion()) or 0, ns.Readable(UnitXPMax("player")) or 0
	local part = max > 0 and rest / max * 100 or 0
	return (L["Repos |cff%s%d%%|r"]):format(part > 0 and "5aa9ff" or "9d9d9d", math.min(math.ceil(part), 999))
end

-- Chaque valeur a une case de largeur fixe, mesurée sur son texte le plus large :
-- les chiffres changent, la barre ne bouge pas.
local CELLS = {
	{ key = "fps", widest = "888 FPS", side = "RIGHT", value = function()
		return ("|cffffd100%d|r FPS"):format(math.min(GetFramerate(), 999))
	end },
	{ key = "latency", widest = "888 ms", side = "RIGHT", value = function()
		local _, _, home, world = GetNetStats()
		return ("|cffffd100%d|r ms"):format(math.min(math.max(home, world), 999))
	end },
	{ key = "coords", widest = "88.8, 88.8", side = "CENTER", value = function() return Coordinates() or "–" end },
	{ key = "durability", widest = L["Équip. 100%"], side = "LEFT", value = Equipment },
	{ key = "gold", widest = WidestGold, side = "RIGHT", value = function()
		return C_CurrencyInfo.GetCoinTextureString(GetMoney())
	end },
	{ key = "xprate", widest = ns.Decimal("888.8 k") .. " XP/h", side = "RIGHT", when = Leveling, value = RateText },
	{ key = "xptime", widest = (L["Niv. %d : |cffffd100%s|r"]):format(88, (L["%d h %02d"]):format(88, 88)), side = "LEFT", when = Leveling, value = NextLevel },
	{ key = "xprest", widest = (L["Repos |cff%s%d%%|r"]):format("ffffff", 888), side = "LEFT", when = Leveling, value = Rest },
}
local GAP, MARGIN = 14, 12
local layout -- cases affichées et leur texte le plus large, pour ne replacer que si ça change

local function Update()
	Track()
	local wanted = {}
	for _, cell in ipairs(CELLS) do
		cell.shown = ns.Opt(KEY, cell.key) and (not cell.when or cell.when())
		if cell.shown then
			cell.sample = type(cell.widest) == "function" and cell.widest() or cell.widest
			table.insert(wanted, cell.sample)
		end
	end
	wanted = table.concat(wanted, "\n")
	if wanted ~= layout then
		local x = MARGIN
		for _, cell in ipairs(CELLS) do
			cell.text:SetShown(cell.shown)
			if cell.shown then
				ruler:SetText(cell.sample)
				local width = math.ceil(ruler:GetStringWidth()) + 3
				cell.text:SetWidth(width)
				cell.text:ClearAllPoints()
				cell.text:SetPoint("LEFT", bar, "LEFT", x, 0)
				x = x + width + GAP
			end
		end
		title:SetShown(x == MARGIN)
		bar:SetWidth(x == MARGIN and 90 or x - GAP + MARGIN)
		layout = wanted
	end
	for _, cell in ipairs(CELLS) do
		if cell.shown then cell.text:SetText(cell.value()) end
	end
end

ns.NewModule({
	key = KEY,
	icon = "INV_Misc_PocketWatch_01",
	art = "druid-balance",
	group = L["Affichage"],
	name = L["Barre d'infos"],
	desc = L["Une petite barre à placer où tu veux : glisse-la, ou utilise le mode Édition du jeu. Un clic droit ouvre le hub."],
	default = true,
	options = {
		{ key = "fps", name = L["Images par seconde"], default = true },
		{ key = "latency", name = L["Latence"], default = true },
		{ key = "coords", name = L["Coordonnées"], default = true },
		{ key = "durability", name = L["Durabilité la plus basse"], default = true },
		{ key = "gold", name = L["Or"], default = true },
		{ key = "xprate", name = L["Expérience par heure"], default = true },
		{ key = "xptime", name = L["Temps avant le prochain niveau"], default = true },
		{ key = "xprest", name = L["Bonus de repos restant"], default = true },
	},
	Changed = function() if bar and bar:IsShown() then Update() end end,
	Enable = function()
		if not bar then
			bar = CreateFrame("Frame", nil, UIParent)
			bar:SetSize(200, 28)
			bar:SetFrameStrata("LOW")
			ns.Movable(bar, "infobar", "TOP", 0, -8, L["Barre d'infos"])
			ns.Skin(bar, false, 0.85)
			title = ns.Text(bar, 12, ns.C.text, "CENTER")
			title:SetPoint("CENTER")
			title:SetText("Pixel-Hub")
			ruler = ns.Text(bar, 12)
			ruler:Hide()
			for _, cell in ipairs(CELLS) do
				cell.text = ns.Text(bar, 12, ns.C.text, cell.side)
				cell.text:SetWordWrap(false)
			end
			bar:SetScript("OnMouseUp", function(_, button)
				if button == "RightButton" then ns.ToggleHub() end
			end)
			local wait = 0
			bar:SetScript("OnUpdate", function(_, elapsed)
				wait = wait + elapsed
				if wait >= 0.5 then wait = 0; Update() end
			end)
		end
		StartTrack()
		Update()
		bar:Show()
	end,
	Disable = function() bar:Hide() end,
})
