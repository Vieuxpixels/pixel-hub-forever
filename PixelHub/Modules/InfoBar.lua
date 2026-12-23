-- Barre d'infos : FPS, latence, coordonnées, durabilité, or.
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
}
local GAP, MARGIN = 14, 12
local layout -- cases affichées et leur texte le plus large, pour ne replacer que si ça change

local function Update()
	local wanted = {}
	for _, cell in ipairs(CELLS) do
		cell.shown = ns.Opt(KEY, cell.key)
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
	},
	Changed = Update,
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
		Update()
		bar:Show()
	end,
	Disable = function() bar:Hide() end,
})
