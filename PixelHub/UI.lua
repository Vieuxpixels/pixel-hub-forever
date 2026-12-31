-- Pixel-Hub : habillage moderne et fantasy (panneaux sombres, filets d'or, art du jeu)
local _, ns = ...
local L = ns.L

local C = {
	text = { 0.93, 0.91, 0.86 }, dim = { 0.62, 0.60, 0.56 }, gold = { 1, 0.82, 0.36 },
	bronze = { 0.52, 0.40, 0.20 }, good = { 0.45, 0.85, 0.45 }, warn = { 1, 0.55, 0.30 },
}
ns.C = C

---------------------------------------------------------------- couleur du thème
-- C.gold est la couleur d'accent et C.bronze celle des filets. Changer de thème modifie ces tables sur place,
-- puis relance les « peintres » : chaque élément coloré en a déclaré un avec Themed().
-- « /ph habit alliance » : habillage de l'autre faction pour une seule session (captures d'écran). L'apparence seulement :
-- les données (quêtes, vendeurs, livres) suivent toujours la vraie faction du personnage, avec ns.Camp().
local look = PixelHubDB and PixelHubDB.look
if look then PixelHubDB.look = nil end
function ns.Camp() return UnitFactionGroup("player") == "Alliance" and "Alliance" or "Horde" end
function ns.Alliance() return (look or ns.Camp()) == "Alliance" end
-- Le thème « faction » suit le personnage connecté : bleu et acier pour l'Alliance, rouge et cuir pour la Horde.
local FACTION = {
	[true] = { rgb = { 0.47, 0.73, 1 }, stone = { 0.40, 0.52, 0.72 }, art = "paladin-protection" },
	[false] = { rgb = { 1, 0.47, 0.30 }, stone = { 0.74, 0.46, 0.36 }, art = "warrior-fury" },
}
function ns.FactionArt() return FACTION[ns.Alliance()].art end

ns.THEMES = {
	{ key = "faction", name = L["Ta faction"] },
	{ key = "gold", name = L["Or"], rgb = { 1, 0.82, 0.36 } }, { key = "orange", name = "Orange", rgb = { 1, 0.56, 0.16 } },
	{ key = "red", name = L["Rouge"], rgb = { 1, 0.40, 0.32 } }, { key = "pink", name = L["Rose"], rgb = { 1, 0.56, 0.80 } },
	{ key = "purple", name = L["Violet"], rgb = { 0.76, 0.58, 1 } }, { key = "blue", name = L["Bleu"], rgb = { 0.46, 0.76, 1 } },
	{ key = "teal", name = "Turquoise", rgb = { 0.36, 0.88, 0.88 } }, { key = "green", name = L["Vert"], rgb = { 0.54, 0.90, 0.46 } },
	{ key = "silver", name = L["Argent"], rgb = { 0.86, 0.89, 0.94 } }, { key = "class", name = L["Ta classe"] },
}
local painters, accent = {}, "|cffffd15c"

local function Themed(paint)
	table.insert(painters, paint)
	paint()
end

-- Nuance de la couleur d'accent.
local function Shade(k, alpha)
	return { C.gold[1] * k, C.gold[2] * k, C.gold[3] * k, alpha or 1 }
end

local function ThemeColor(theme)
	if theme.key == "faction" then return FACTION[ns.Alliance()].rgb end
	if theme.rgb then return theme.rgb end
	local _, class = UnitClass("player")
	local color = RAID_CLASS_COLORS[class] or NORMAL_FONT_COLOR
	return { color.r, color.g, color.b }
end

function ns.SetTheme(key)
	for _, theme in ipairs(ns.THEMES) do
		if theme.key == key then
			local rgb = ThemeColor(theme)
			for i = 1, 3 do
				C.gold[i] = rgb[i]
				C.bronze[i] = rgb[i] * 0.52
			end
			accent = ("|cff%02x%02x%02x"):format(rgb[1] * 255, rgb[2] * 255, rgb[3] * 255)
			ns.db.theme = key
			for _, paint in ipairs(painters) do paint() end
			return
		end
	end
end

local WHITE = "Interface\\Buttons\\WHITE8X8"
local TITLE_FONT = QuestFont_Huge:GetFont() -- la police des titres de quête

local function NewText(parent, font, size, color, justify)
	local fs = parent:CreateFontString(nil, "OVERLAY")
	fs:SetFont(font, size, "")
	fs:SetTextColor(unpack(color or C.text))
	-- Dans les textes, |cffffd15c désigne la couleur d'accent, quel que soit le thème.
	local SetText, raw = fs.SetText, nil
	fs.SetText = function(self, value)
		raw = value
		if type(value) == "string" then value = value:gsub("|cffffd15c", accent) end
		SetText(self, value)
	end
	table.insert(painters, function()
		if color == C.gold then fs:SetTextColor(unpack(C.gold)) end
		if type(raw) == "string" and raw:find("|cffffd15c", 1, true) then fs:SetText(raw) end
	end)
	fs:SetJustifyH(justify or "LEFT")
	fs:SetShadowOffset(1, -1)
	fs:SetShadowColor(0, 0, 0, 1)
	return fs
end

function ns.Text(parent, size, color, justify)
	return NewText(parent, STANDARD_TEXT_FONT, size, color, justify)
end

function ns.Title(parent, size, color, justify)
	return NewText(parent, TITLE_FONT, size, color or C.gold, justify)
end

-- Aplat de couleur, éventuellement en dégradé vertical (bas, haut).
local function Gradient(t, bottom, top)
	t:SetGradient("VERTICAL", CreateColor(unpack(bottom)), CreateColor(unpack(top or bottom)))
end

local function Flat(frame, layer, level, bottom, top)
	local t = frame:CreateTexture(nil, layer, nil, level)
	t:SetTexture(WHITE)
	Gradient(t, bottom, top)
	return t
end

-- Le même, dans des nuances de la couleur d'accent : { force, opacité }.
local function Tinted(frame, layer, level, bottom, top)
	local t = frame:CreateTexture(nil, layer, nil, level)
	t:SetTexture(WHITE)
	Themed(function() Gradient(t, Shade(unpack(bottom)), Shade(unpack(top or bottom))) end)
	return t
end

local function Outline(frame, inset, color, alpha)
	for _, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
		local t = (color == C.bronze or color == C.gold) and Tinted(frame, "BORDER", 0, { color == C.gold and 1 or 0.52, alpha })
			or Flat(frame, "BORDER", 0, { color[1], color[2], color[3], alpha })
		if side == "TOP" or side == "BOTTOM" then
			local y = side == "TOP" and -inset or inset
			t:SetHeight(1)
			t:SetPoint(side .. "LEFT", inset, y)
			t:SetPoint(side .. "RIGHT", -inset, y)
		else
			local x = side == "LEFT" and inset or -inset
			t:SetWidth(1)
			t:SetPoint("TOP" .. side, x, -inset)
			t:SetPoint("BOTTOM" .. side, x, inset)
		end
	end
end

-- Losange doré, posé sur les angles et au milieu des filets.
local function Gem(frame, size, point, relative, x, y)
	for i, force in ipairs({ 0.05, 1 }) do
		local t = Tinted(frame, "ARTWORK", i, { force })
		t:SetSize(size - (i - 1) * 3, size - (i - 1) * 3)
		t:SetPoint("CENTER", relative or frame, point, x or 0, y or 0)
		t:SetRotation(math.rad(45))
	end
end

-- Le panneau commun à toutes les fenêtres de Pixel-Hub.
function ns.Skin(frame, gems, alpha)
	for i = 1, 4 do -- ombre douce
		local shadow = Flat(frame, "BACKGROUND", -8, { 0, 0, 0, 0.12 })
		shadow:SetPoint("TOPLEFT", -i * 2, i * 2)
		shadow:SetPoint("BOTTOMRIGHT", i * 2, -i * 2)
	end
	Flat(frame, "BACKGROUND", -7, { 0.035, 0.035, 0.05, alpha or 0.96 }, { 0.085, 0.08, 0.10, alpha or 0.96 }):SetAllPoints()
	Outline(frame, 0, { 0, 0, 0 }, 1)
	Outline(frame, 1, C.bronze, 1)
	if gems then
		-- Grandes fenêtres : la pierre et le cadre de métal de l'interface de Forever.
		local stone = frame:CreateTexture(nil, "BACKGROUND", nil, -7)
		stone:SetTexture("Interface\\FrameGeneral\\UI-Background-Rock", "REPEAT", "REPEAT")
		stone:SetHorizTile(true)
		stone:SetVertTile(true)
		stone:SetAllPoints()
		Themed(function()
			local rgb = ns.db and ns.db.theme == "faction" and FACTION[ns.Alliance()].stone or { 0.62, 0.56, 0.50 }
			stone:SetVertexColor(rgb[1], rgb[2], rgb[3])
		end)
		stone:SetAlpha(0.55)
		if NineSliceUtil and NineSliceUtil.GetLayout("Dialog") then
			local metal = CreateFrame("Frame", nil, frame)
			metal:SetPoint("TOPLEFT", -7, 7)
			metal:SetPoint("BOTTOMRIGHT", 7, -7)
			metal:EnableMouse(false)
			NineSliceUtil.ApplyLayoutByName(metal, "Dialog")
			-- Contour à la couleur du thème (rouge Horde, bleu Alliance), le même que Pixel-UI : métal teinté et trait vif.
			local pieces = { metal:GetRegions() }
			for _, piece in ipairs(pieces) do piece:SetDesaturated(true) end
			Themed(function()
				for _, piece in ipairs(pieces) do piece:SetVertexColor(C.gold[1] * 0.9 + 0.1, C.gold[2] * 0.9 + 0.1, C.gold[3] * 0.9 + 0.1) end
			end)
			Outline(frame, 2, C.gold, 0.75)
			return
		end
		Outline(frame, 5, C.bronze, 0.35)
		for _, p in ipairs({ "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }) do
			Gem(frame, 11, p, nil, p:find("LEFT") and 2 or -2, p:find("TOP") and -2 or 2)
		end
	end
end

-- Une peinture calée à droite, qui se fond dans le sombre vers la gauche où se trouve le texte. Renvoie la peinture.
local DARK = { 0.05, 0.05, 0.07 }
local function Melt(frame, name, w, h, x, y, level)
	local base = Flat(frame, "BACKGROUND", level, { DARK[1], DARK[2], DARK[3], 1 })
	base:SetPoint("TOPRIGHT", x, y)
	base:SetSize(w, h)
	local shown = w * 0.68
	local art = ns.Art(frame, name, shown, h, 0.35, level + 1)
	if art then art:SetPoint("TOPRIGHT", x, y) end
	local fade = frame:CreateTexture(nil, "BACKGROUND", nil, level + 2)
	fade:SetTexture(WHITE)
	fade:SetGradient("HORIZONTAL", CreateColor(DARK[1], DARK[2], DARK[3], 1), CreateColor(DARK[1], DARK[2], DARK[3], 0))
	fade:SetPoint("TOPRIGHT", x, y)
	fade:SetSize(shown, h)
	return art
end

-- Bandeau illustré : une image du jeu, assombrie en bas pour rester lisible, et un filet doré.
function ns.Banner(parent, name, w, h, focus, dark)
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(w, h)
	Flat(f, "BACKGROUND", -8, { 0.05, 0.05, 0.07, 1 }):SetAllPoints()
	f.art = ns.Art(f, name, w, h, focus or 0.35, -7)
	if f.art then f.art:SetPoint("CENTER") end
	Flat(f, "BACKGROUND", -6, { 0.02, 0.02, 0.03, dark or 0.92 }, { 0.02, 0.02, 0.03, (dark or 0.92) * 0.15 }):SetAllPoints()
	Outline(f, 0, C.bronze, 1)
	return f
end

-- Onglet illustré : image, icône, titre et une ligne d'explication. tab.On(vrai) l'allume.
-- Un texte plus large que sa place (une traduction, souvent) rétrécit un peu au lieu de déborder.
local function Fit(text, room)
	text:SetTextScale(1)
	local wide = text:GetStringWidth()
	if room > 0 and wide > room then text:SetTextScale(math.max(0.72, room / wide)) end
end
ns.Fit = Fit

function ns.PictureTab(parent, w, h, art, icon, label, onClick)
	local tab = CreateFrame("Button", nil, parent)
	tab:SetSize(w, h)
	local banner
	if ns.Painted(art) then
		banner = CreateFrame("Frame", nil, tab)
		banner.art = Melt(banner, art, w, h, 0, 0, -8)
		Outline(banner, 0, C.bronze, 1)
	else
		banner = ns.Banner(tab, art, w, h, 0.35, 0.95)
	end
	banner:SetAllPoints()
	banner:EnableMouse(false)
	local top = CreateFrame("Frame", nil, tab)
	top:SetAllPoints()
	top:SetFrameLevel(banner:GetFrameLevel() + 1)
	top:EnableMouse(false)
	local lit = CreateFrame("Frame", nil, top)
	lit:SetAllPoints()
	Tinted(lit, "BACKGROUND", 0, { 1, 0.30 }, { 1, 0.02 }):SetAllPoints()
	Outline(lit, 0, C.bronze, 1)
	Outline(lit, 1, C.bronze, 1)
	Gem(lit, 9, "BOTTOM")
	lit:Hide()
	local hover = CreateFrame("Frame", nil, top)
	hover:SetAllPoints()
	Tinted(hover, "BACKGROUND", 1, { 1, 0.14 }, { 1, 0.04 }):SetAllPoints()
	hover:Hide()
	local size = math.min(36, h - 10)
	tab.icon = ns.Icon(top, size, icon)
	tab.icon:SetPoint("LEFT", h > 40 and 9 or 5, 0)
	tab.name = ns.Text(top, h > 40 and 14 or 12)
	tab.name:SetPoint("LEFT", tab.icon, "RIGHT", 9, h > 40 and 8 or 0)
	tab.name:SetText(label)
	local room = w - size - (h > 40 and 26 or 20)
	Fit(tab.name, room)
	tab.sub = ns.Text(top, 11, C.dim)
	tab.Sub = function(value) tab.sub:SetText(value); Fit(tab.sub, room) end
	tab.sub:SetPoint("LEFT", tab.icon, "RIGHT", 9, -9)
	tab.sub:SetShown(h > 40)
	function tab.On(on)
		lit:SetShown(on)
		tab.name:SetTextColor(unpack(on and C.gold or C.text))
		if banner.art then
			banner.art:SetDesaturated(not on)
			banner.art:SetAlpha(on and 0.7 or 0.55) -- plus clair, le texte de l'onglet allumé se lisait mal (capture du 27/12/2026)
		end
	end
	tab:SetScript("OnEnter", function() hover:Show() end)
	tab:SetScript("OnLeave", function() hover:Hide() end)
	tab:SetScript("OnClick", onClick)
	return tab
end

-- Bouton principal d'une fenêtre : plein, dans la couleur du thème.
function ns.MainButton(parent, label, width, onClick)
	local button = ns.Button(parent, label, width, onClick)
	button:SetHeight(34)
	Tinted(button, "BACKGROUND", 2, { 0.34 }, { 0.62 }):SetAllPoints()
	Outline(button, 1, C.bronze, 1)
	Gem(button, 9, "LEFT")
	Gem(button, 9, "RIGHT")
	local shine = Tinted(button, "BACKGROUND", 3, { 1, 0.10 }, { 1, 0.45 })
	shine:SetAllPoints()
	shine:Hide()
	button:HookScript("OnEnter", function() shine:Show() end)
	button:HookScript("OnLeave", function() shine:Hide() end)
	return button
end

-- Habille une fenêtre : son image en fond discret, un bandeau net en haut, l'emblème de faction et un filet.
-- Tout est dessiné sur la fenêtre elle-même : ses textes et ses boutons restent au-dessus.
function ns.Cover(frame, name, height)
	local w, h = frame:GetWidth(), frame:GetHeight()
	local back = ns.Art(frame, name, w - 10, h - 10, 0.5, -6)
	if back then
		back:SetPoint("CENTER")
		back:SetAlpha(ns.Painted(name) and 0.16 or 0.26)
	end
	if ns.Painted(name) then
		Melt(frame, name, w - 10, height, -5, -5, -5)
		ns.Rule(frame, w - 10, true):SetPoint("TOP", 0, -5 - height)
		return
	end
	local top = ns.Art(frame, name, w - 10, height, 0.35, -5)
	if top then
		top:SetPoint("TOP", 0, -5)
		top:SetAlpha(0.9)
	end
	local veil = Flat(frame, "BACKGROUND", -4, { 0.02, 0.02, 0.03, 0.80 }, { 0.02, 0.02, 0.03, 0.25 })
	veil:SetPoint("TOP", 0, -5)
	veil:SetSize(w - 10, height)
	ns.Rule(frame, w - 10, true):SetPoint("TOP", 0, -5 - height)
end

-- Emblème de ta faction.
function ns.Emblem(parent, size)
	local t = parent:CreateTexture(nil, "ARTWORK")
	t:SetSize(size, size)
	-- Le grand emblème du jeu (256 pixels), sans ses marges : l'icône JcJ était agrandie, donc floue. Le filtre évite les bords en escalier.
	t:SetTexture(ns.Alliance() and "Interface\\Timer\\Alliance-Logo" or "Interface\\Timer\\Horde-Logo", "CLAMP", "CLAMP", "TRILINEAR")
	t:SetTexCoord(0.115, 0.885, 0.115, 0.885)
	return t
end

function ns.Rule(parent, width, gem)
	local t = Tinted(parent, "ARTWORK", 0, { 0.52, gem and 0.9 or 0.25 })
	t:SetSize(width, 1)
	if gem then Gem(parent, 9, "CENTER", t) end
	return t
end

function ns.Sound(name)
	PlaySound(SOUNDKIT[name])
end

-- Les moments qui ont un son au choix (page « Sons » du hub). Un module joue le sien avec ns.Play(clé, qualité).
-- Les petits clics de l'interface restent ceux du jeu et passent par ns.Sound.
ns.MOMENTS = {
	{ key = "gear", name = L["Je mets un objet meilleur"], default = "upgrade", module = "gear" },
	{ key = "offer", name = L["Un objet meilleur arrive dans mes sacs"], default = "forged", module = "gear" },
	{ key = "loot", name = L["Je gagne un jet de butin"], default = "legend", module = "loot" },
	{ key = "sold", name = L["Une de mes enchères est vendue"], default = "coins", module = "auction" },
	{ key = "book", name = L["Je trouve un livre"], default = "rune", module = "books" },
	{ key = "go", name = L["Je choisis une destination"], default = "ping", module = "path" },
	{ key = "arrive", name = L["J'arrive à destination"], default = "world", module = "path" },
	{ key = "beacon", name = L["Une plante, un filon ou un coffre est tout près"], default = "ping", module = "beacons" },
	{ key = "album", name = L["Une nouveauté entre dans l'album"], default = "recipe", module = "album" },
	{ key = "podium", name = L["Mon groupe finit un donjon"], default = "cheers", module = "report" },
}
-- L'amélioration change avec la qualité de l'objet.
ns.TUNES = { -- une ligne par famille : butin, forge, trésor, réussite, gloire, magie, signaux
	{ "upgrade", L["Amélioration"], "UI_ITEM_UPGRADE_UI_ITEM_UPGRADED" }, { "legend", L["Légendaire"], "UI_LEGENDARY_LOOT_TOAST" }, { "forged", L["Forgé"], "UI_WARFORGED_ITEM_LOOT_TOAST" }, { "corrupted", L["Corrompu"], "UI_CORRUPTED_ITEM_LOOT_TOAST" },
	{ "azerite", L["Azérite"], "UI_AZERITE_EMPOWERED_ITEM_LOOT_TOAST" }, { "attire", L["Parure"], "UI_COSMETIC_ITEM_TOAST_SHOW" }, { "artifact", L["Artefact"], "UI_70_ARTIFACT_FORGE_TRAIT_GOLD_TRAIT" }, { "relic", L["Relique"], "UI_70_ARTIFACT_FORGE_RELIC_PLACE" },
	{ "reforge", "Reforge", "UI_REFORGING_REFORGE" }, { "rune", "Rune", "UI_RUNECARVING_UPGRADE_COMPLETE" }, { "recipe", L["Recette apprise"], "UI_PROFESSIONS_NEW_RECIPE_LEARNED_TOAST" }, { "quill", L["Plume"], "IG_WRITE_QUEST" },
	{ "coins", L["Pièces d'or"], "LOOT_WINDOW_COIN_SOUND" }, { "chest", L["Coffre doré"], "UI_GARRISON_COMMAND_TABLE_CHEST_UNLOCK_GOLD_SUCCESS" }, { "vault", L["Grand coffre"], "UI_WEEKLY_REWARD_CONFIRMED_REWARD" }, { "dig", L["Trésor enfoui"], "UI_DIG_SITE_COMPLETION_TOAST" },
	{ "quest", L["Quête finie"], "IG_QUEST_LIST_COMPLETE" }, { "world", L["Expédition"], "UI_WORLDQUEST_COMPLETE" }, { "mission", L["Mission réussie"], "UI_GARRISON_COMMAND_TABLE_MISSION_SUCCESS_STINGER" }, { "cheers", L["Acclamations"], "UI_MISSION_SUCCESS_CHEERS" },
	{ "level", L["Niveau gagné"], 888 }, { "prestige", "Prestige", "UI_PVP_HONOR_PRESTIGE_RANK_UP" }, { "talents", L["Talents"], "UI_HERO_TALENTS_UNLOCKED" }, { "keystone", L["Clé mythique"], "UI_70_CHALLENGE_MODE_KEYSTONE_UPGRADE" },
	{ "bastion", "Bastion", "UI_COVENANT_CHOICE_CELEBRATION_ANIMATION_BASTION" }, { "ardenweald", L["Sylvarden"], "UI_COVENANT_CHOICE_CELEBRATION_ANIMATION_ARDENWEALD" }, { "revendreth", "Revendreth", "UI_COVENANT_CHOICE_CELEBRATION_ANIMATION_REVENDRETH" }, { "maldraxxus", "Maldraxxus", "UI_COVENANT_CHOICE_CELEBRATION_ANIMATION_MALDRAXXUS" },
	{ "chime", L["Carillon"], "UI_EVENT_SCHEDULER_CHIME" }, { "ping", L["Signal"], "MAP_PING" }, { "ready", L["Appel"], "READY_CHECK" },
	{ "none", L["Aucun son"] },
}

function ns.TuneOf(moment)
	local chosen = ns.db.tunes and ns.db.tunes[moment]
	local fallback
	for _, m in ipairs(ns.MOMENTS) do if m.key == moment then fallback = m.default end end
	for _, wanted in ipairs({ chosen or fallback, fallback }) do
		for _, t in ipairs(ns.TUNES) do if t[1] == wanted then return t end end
	end
end

function ns.Play(moment, quality)
	local tune = ns.TuneOf(moment)
	local sound = tune[3]
	if not sound then return end
	if tune[1] == "upgrade" and (quality or 1) >= 3 then sound = sound .. (quality >= 4 and "_EPIC" or "_RARE") end
	return PlaySound(SOUNDKIT[sound] or tonumber(sound) or SOUNDKIT.IG_QUEST_LIST_COMPLETE)
end

function ns.Button(parent, label, width, onClick)
	local button = CreateFrame("Button", nil, parent)
	button:SetSize(width, 28)
	Tinted(button, "BACKGROUND", 0, { 0.12 }, { 0.24 }):SetAllPoints()
	local glow = Tinted(button, "BACKGROUND", 1, { 1, 0.28 }, { 1, 0.05 })
	glow:SetAllPoints()
	glow:Hide()
	Outline(button, 0, C.bronze, 1)
	local text = ns.Text(button, 13, C.gold, "CENTER")
	text:SetPoint("CENTER")
	text:SetText(label)
	local function Adjust() if width >= 40 then Fit(text, button:GetWidth() - 12) end end
	Adjust()
	button.Label = function(value) text:SetText(value); Adjust() end
	button:SetScript("OnSizeChanged", Adjust)
	button:SetScript("OnEnter", function() glow:Show() end)
	button:SetScript("OnLeave", function() glow:Hide() end)
	button:SetScript("OnClick", onClick)
	return button
end

-- Interrupteur glissant.
function ns.Check(parent, label, get, set)
	local switch = CreateFrame("Button", nil, parent)
	switch:SetSize(400, 28)
	local track = CreateFrame("Frame", nil, switch)
	track:SetSize(34, 16)
	track:SetPoint("LEFT")
	local off = Flat(track, "BACKGROUND", 0, { 0.03, 0.03, 0.04, 1 })
	off:SetAllPoints()
	local on = Tinted(track, "BACKGROUND", 1, { 0.45 }, { 0.80 })
	on:SetAllPoints()
	Outline(track, 0, C.bronze, 1)
	local knob = Flat(track, "ARTWORK", 0, { 0.70, 0.67, 0.60, 1 }, { 1, 0.97, 0.88, 1 })
	knob:SetSize(12, 12)
	local text = ns.Text(switch, 13)
	text:SetPoint("LEFT", track, "RIGHT", 12, 0)
	text:SetText(label)

	local function Update()
		local value = get() and true or false
		on:SetShown(value)
		knob:ClearAllPoints()
		knob:SetPoint(value and "RIGHT" or "LEFT", value and -2 or 2, 0)
		text:SetTextColor(unpack(value and C.text or C.dim))
	end
	switch:SetScript("OnEnter", function() text:SetTextColor(unpack(C.gold)) end)
	switch:SetScript("OnLeave", Update)
	switch.Update = Update
	switch.Label = function(value) text:SetText(value) end
	switch:SetScript("OnClick", function()
		set(not get())
		Update()
		ns.Sound(get() and "IG_MAINMENU_OPTION_CHECKBOX_ON" or "IG_MAINMENU_OPTION_CHECKBOX_OFF")
	end)
	Update()
	return switch
end

-- Curseur. Changed(part, dropped) reçoit la position (0 à 1) pendant le glissement, puis au lâcher.
-- Une ligne de réglage à choix : un libellé, puis un bouton par choix ({ valeur, nom } ou { key =, name = }).
function ns.Choices(parent, anchor, gap, label, list, get, set)
	local text = ns.Text(parent, 13, C.text)
	text:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, gap)
	text:SetText(label)
	local buttons = {}
	local function Show()
		for _, b in ipairs(buttons) do b:SetAlpha(b.value == get() and 1 or 0.5) end
	end
	for i, choice in ipairs(list) do
		local value = choice.key or choice[1]
		local b = ns.Button(parent, choice.name or choice[2], 110, function()
			set(value)
			Show()
		end)
		b.value = value
		b:SetPoint("LEFT", text, "LEFT", 130 + (i - 1) * 118, 0)
		buttons[i] = b
	end
	Show()
	return text
end

-- Réglage à liste : un libellé, une flèche de chaque côté du choix en cours. list : { { valeur, nom }, ... }.
function ns.Picker(parent, label, list, get, set)
	local row = CreateFrame("Frame", nil, parent)
	row:SetSize(470, 28)
	local text = ns.Text(row, 13, C.text)
	text:SetPoint("LEFT")
	text:SetText(label)
	local name = ns.Text(row, 13, C.gold, "CENTER")
	name:SetPoint("CENTER", row, "LEFT", 300, 0)
	local function Index()
		for i, choice in ipairs(list) do
			if choice[1] == get() then return i end
		end
		return 1
	end
	function row.Update() name:SetText(list[Index()][2]) end
	for step = -1, 1, 2 do
		local b = ns.Button(row, step < 0 and "<" or ">", 30, function()
			set(list[(Index() - 1 + step) % #list + 1][1])
			row.Update()
		end)
		b:SetPoint("CENTER", row, "LEFT", 300 + step * 122, 0)
		b.step = step
	end
	row.Update()
	return row
end

function ns.Slider(parent, width, Changed)
	local bar = CreateFrame("Button", nil, parent)
	bar:SetSize(width, 18)
	local track = Flat(bar, "BACKGROUND", 0, { 0.03, 0.03, 0.04, 1 })
	track:SetPoint("LEFT")
	track:SetSize(width, 6)
	local fill = Tinted(bar, "BACKGROUND", 1, { 0.45 }, { 0.80 })
	fill:SetPoint("LEFT")
	fill:SetHeight(6)
	local knob = Flat(bar, "ARTWORK", 0, { 0.70, 0.67, 0.60, 1 }, { 1, 0.97, 0.88, 1 })
	knob:SetSize(10, 16)
	function bar.Set(part)
		part = math.max(0, math.min(1, part))
		fill:SetWidth(math.max(1, part * width))
		knob:ClearAllPoints()
		knob:SetPoint("CENTER", bar, "LEFT", 5 + part * (width - 10), 0)
	end
	local function Follow()
		local x = GetCursorPosition() / bar:GetEffectiveScale() - bar:GetLeft()
		bar.part = math.max(0, math.min(1, (x - 5) / (width - 10)))
		Changed(bar.part, false)
	end
	bar:SetScript("OnMouseDown", function(self)
		self:SetScript("OnUpdate", Follow)
	end)
	local function Drop(self)
		if not self:GetScript("OnUpdate") then return end
		self:SetScript("OnUpdate", nil)
		if self.part then Changed(self.part, true) end
		self.part = nil
	end
	bar:SetScript("OnMouseUp", Drop)
	bar:SetScript("OnHide", Drop)
	return bar
end

-- Champ de saisie avec un texte d'invite.
function ns.Input(parent, width, hint)
	local box = CreateFrame("EditBox", nil, parent)
	box:SetSize(width, 26)
	Flat(box, "BACKGROUND", 0, { 0, 0, 0, 0.45 }):SetAllPoints()
	Outline(box, 0, C.bronze, 1)
	box:SetFont(STANDARD_TEXT_FONT, 13, "")
	box:SetTextColor(unpack(C.text))
	box:SetTextInsets(9, 9, 0, 0)
	box:SetAutoFocus(false)
	box.ghost = ns.Text(box, 13, C.dim)
	box.ghost:SetPoint("LEFT", 9, 0)
	box.ghost:SetText(hint)
	local function Ghost() box.ghost:SetShown((box:GetText() or "") == "" and not box:HasFocus()) end
	box:SetScript("OnTextChanged", Ghost)
	box:SetScript("OnEditFocusGained", Ghost)
	box:SetScript("OnEditFocusLost", Ghost)
	box:SetScript("OnEnterPressed", box.ClearFocus)
	box:SetScript("OnEscapePressed", function(self)
		self:SetText("")
		self:ClearFocus()
	end)
	return box
end

-- Icône du jeu dans un cadre fin.
function ns.Icon(parent, size, name)
	local holder = CreateFrame("Frame", nil, parent)
	holder:SetSize(size, size)
	Outline(holder, 0, C.bronze, 1)
	holder.art = holder:CreateTexture(nil, "BACKGROUND")
	holder.art:SetPoint("TOPLEFT", 1, -1)
	holder.art:SetPoint("BOTTOMRIGHT", -1, 1)
	holder.art:SetTexture("Interface\\Icons\\" .. name)
	holder.art:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	return holder
end

---------------------------------------------------------------- mode Édition du jeu
-- Nos cadres y apparaissent comme ceux du jeu, avec la même grille et le même réglage d'aimantation.
-- On ne fait que lire les données du jeu : s'y inscrire pour de bon bloquerait des actions protégées.
local SNAP = 8
local overlays, guides = {}, {}
ns.editing = false

local function Selected(overlay)
	for _, o in ipairs(overlays) do
		if o == overlay then o:ShowSelected() else o:ShowHighlighted() end
	end
end

-- Bords (gauche, droite, bas, haut) des autres éléments visibles.
local function Neighbours(moving)
	local list = {}
	local function Add(frame, Sides)
		if frame == moving or frame == moving.parent or not frame:IsVisible() then return end
		local ok, l, r, b, t = pcall(Sides, frame)
		if ok and l and r and b and t then table.insert(list, { l, r, b, t }) end
	end
	for frame in pairs(EditModeMagnetismManager.magneticFrames) do
		if frame.GetScaledSelectionSides then Add(frame, frame.GetScaledSelectionSides) end
	end
	for _, o in ipairs(overlays) do
		Add(o, function(self)
			local l, b, w, h = self:GetRect()
			return l, l + w, b, b + h
		end)
	end
	return list
end

-- Décalage qui aligne [low, high] sur la ligne la plus proche, et la position de cette ligne.
local function Snap(low, high, screen, grid, near)
	local best, shift, at = SNAP
	local middle = (low + high) / 2
	local function Try(from, to)
		if math.abs(to - from) < best then best, shift, at = math.abs(to - from), to - from, to end
	end
	Try(low, 0)
	Try(high, screen)
	Try(middle, screen / 2)
	for _, edge in ipairs(near) do
		for _, line in ipairs({ edge[1], edge[2] }) do
			Try(low, line)
			Try(high, line)
		end
		Try(middle, (edge[1] + edge[2]) / 2)
	end
	for _, line in pairs(grid or {}) do
		Try(low, line)
		Try(high, line)
		Try(middle, line)
	end
	return shift or 0, at
end

local function Guide(name, at)
	local g = guides[name]
	if not g then
		guides.frame = guides.frame or CreateFrame("Frame", nil, UIParent)
		guides.frame:SetAllPoints()
		guides.frame:SetFrameStrata("HIGH")
		g = guides.frame:CreateTexture(nil, "OVERLAY")
		g:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 0.9)
		guides[name] = g
	end
	g:SetShown(at ~= nil)
	if not at then return end
	g:ClearAllPoints()
	if name == "x" then
		g:SetSize(1, UIParent:GetHeight())
		g:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", at, 0)
	else
		g:SetSize(UIParent:GetWidth(), 1)
		g:SetPoint("LEFT", UIParent, "BOTTOMLEFT", 0, at)
	end
end

local function Follow(overlay)
	local scale = UIParent:GetEffectiveScale()
	local cx, cy = GetCursorPosition()
	local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
	local w, h = overlay.w, overlay.h
	local l = math.max(0, math.min(sw - w, cx / scale - overlay.dx))
	local b = math.max(0, math.min(sh - h, cy / scale - overlay.dy))
	local lineX, lineY
	if EditModeManagerFrame.snapEnabled then
		-- Un voisin n'attire que s'il est en face ou au contact, comme pour les éléments du jeu.
		local beside, above = {}, {}
		for _, n in ipairs(overlay.near) do
			if b <= n[4] + SNAP and b + h >= n[3] - SNAP then table.insert(beside, { n[1], n[2] }) end
			if l <= n[2] + SNAP and l + w >= n[1] - SNAP then table.insert(above, { n[3], n[4] }) end
		end
		local grid = EditModeMagnetismManager.magneticGridLines
		local dx, dy
		dx, lineX = Snap(l, l + w, sw, grid and grid.vertical, beside)
		dy, lineY = Snap(b, b + h, sh, grid and grid.horizontal, above)
		l, b = l + dx, b + dy
	end
	Guide("x", lineX)
	Guide("y", lineY)
	overlay.l, overlay.b = l, b
	overlay.parent:ClearAllPoints()
	overlay.parent:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l, b)
end

-- Range la position par rapport au bord d'écran le plus proche : elle reste bonne si la résolution change.
local function Drop(overlay)
	overlay:SetScript("OnUpdate", nil)
	Guide("x")
	Guide("y")
	if not overlay.l then return end
	local sw, sh, w, h, l, b = UIParent:GetWidth(), UIParent:GetHeight(), overlay.w, overlay.h, overlay.l, overlay.b
	local x, y, side, edge = l + w / 2 - sw / 2, b + h / 2 - sh / 2, "", ""
	if l < math.abs(x) and l <= sw - l - w then
		x, side = l, "LEFT"
	elseif sw - l - w < math.abs(x) then
		x, side = l + w - sw, "RIGHT"
	end
	if b < math.abs(y) and b <= sh - b - h then
		y, edge = b, "BOTTOM"
	elseif sh - b - h < math.abs(y) then
		y, edge = b + h - sh, "TOP"
	end
	local point = edge .. side
	if point == "" then point = "CENTER" end
	overlay.parent:ClearAllPoints()
	overlay.parent:SetPoint(point, UIParent, point, x, y)
	ns.db.positions[overlay.key] = { point, point, x, y }
	overlay.l = nil
end

local function Editable(frame, key, label)
	local o = CreateFrame("Frame", nil, frame, "EditModeSystemSelectionTemplate")
	o:SetAllPoints()
	o.parent, o.key = frame, key
	o.system = { GetSystemName = function() return L["Pixel-Hub : "] .. label end }
	o:SetScript("OnMouseDown", function(self) Selected(self) end)
	o:SetScript("OnDragStart", function(self)
		if InCombatLockdown() then return end
		local scale = UIParent:GetEffectiveScale()
		local cx, cy = GetCursorPosition()
		local l, b, w, h = frame:GetRect()
		self.dx, self.dy, self.w, self.h = cx / scale - l, cy / scale - b, w, h
		self.near = Neighbours(self)
		self:SetScript("OnUpdate", Follow)
	end)
	o:SetScript("OnDragStop", Drop)
	o:SetScript("OnHide", Drop)
	table.insert(overlays, o)
	if ns.editing then o:ShowHighlighted() else o:Hide() end
end

EventRegistry:RegisterCallback("EditMode.Enter", function()
	ns.editing = true
	Selected(nil)
end, ns)
EventRegistry:RegisterCallback("EditMode.Exit", function()
	ns.editing = false
	for _, o in ipairs(overlays) do o:Hide() end
end, ns)
ns.On("PLAYER_LOGIN", function()
	-- Choisir un élément du jeu désélectionne les nôtres.
	if EditModeManagerFrame then
		hooksecurefunc(EditModeManagerFrame, "SelectSystem", function()
			if ns.editing then Selected(nil) end
		end)
	end
end)

-- Rend un cadre à nous déplaçable et mémorise sa place. Avec un nom (label), il est aussi dans le mode Édition.
function ns.Movable(frame, key, point, x, y, label)
	if label then Editable(frame, key, label) end
	local p = ns.db.positions[key]
	if p then
		frame:SetPoint(p[1], UIParent, p[2], p[3], p[4])
	else
		frame:SetPoint(point, UIParent, point, x, y)
	end
	frame:SetMovable(true)
	frame:SetClampedToScreen(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		self:SetUserPlaced(false)
		local a, _, b, px, py = self:GetPoint(1)
		ns.db.positions[key] = { a, b, px, py }
	end)
end

-- Illustration du jeu recadrée pour remplir w x h sans déformation.
-- focus : hauteur du regard dans l'image (0 = haut, 1 = bas).
-- name : une peinture (clé de PAINTINGS, par exemple celle d'un module) ou une illustration de talents.
function ns.Art(parent, name, w, h, focus, level)
	if ns.Painted(name) then return ns.Painting(parent, name, w, h, level) end
	if ns.byKey[name or ""] then name = ns.byKey[name].art end -- peinture absente du jeu : l'illustration du module
	local atlas = "talents-background-" .. (name or "")
	local info = C_Texture.GetAtlasExists(atlas) and C_Texture.GetAtlasInfo(atlas)
	if not info then return end
	local t = parent:CreateTexture(nil, "BACKGROUND", nil, level or 0)
	t:SetAtlas(atlas)
	t:SetSize(w, h)
	local l, r, top, bottom = info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord
	local keepW = math.min(1, (w / h) * info.height / info.width)
	local keepH = math.min(1, (h / w) * info.width / info.height)
	local x, y = (1 - keepW) * 0.5, (1 - keepH) * focus
	local spanX, spanY = r - l, bottom - top
	t:SetTexCoord(l + spanX * x, l + spanX * (x + keepW), top + spanY * y, top + spanY * (y + keepH))
	return t
end

---------------------------------------------------------------- peintures
-- Les écrans de chargement du jeu, une peinture par module (clé du module) : fichier, proportions d'origine, haut et bas de
-- la partie peinte (le reste est un cadre et un logo), point d'intérêt x et y, part de la hauteur montrée.
local PAINTINGS = {
	diagnostic = { "LoadScreenGnomeregan", 4 / 3, 0.25, 0.77, 0.45, 0.5, 1 },
	infobar = { "LoadScreenDeepRunTram", 4 / 3, 0.25, 0.8, 0.95, 0.8, 0.95 },
	vendor = { "Expansion10\\Main\\Loadscreen_CinderbrewMeaderyDungeon", 16 / 9, 0.16, 0.83, 0.32, 0.6, 0.85 },
	minimap = { "LoadScreenWorld", 4 / 3, 0.03, 0.97, 0.5, 0.45, 0.62 },
	windows = { "LoadScreenSkywall", 4 / 3, 0.3, 0.79, 0.6, 0.5, 1 },
	invites = { "LoadScreenPvpBattleground", 4 / 3, 0.215, 0.97, 0.5, 0.1, 0.72 },
	levelup = { "LoadScreenKalimdor4wide", 16 / 9, 0.26, 0.97, 0.02, 0.1, 0.68 },
	path = { "LoadScreenTwinPeaksBG", 4 / 3, 0.275, 0.785, 0.5, 0.5, 1 },
	mail = { "LoadScreen_GoldRush", 4 / 3, 0.24, 0.86, 0.1, 0.2, 0.85 },
	spells = { "LoadScreen_MageArtifact", 16 / 9, 0.335, 0.77, 0.35, 0.5, 1 },
	fishing = { "LoadScreenBlackFathomDeeps", 4 / 3, 0.255, 0.78, 0.1, 0.5, 1 },
	newquests = { "Camelot160\\Main\\LoadScreen_Camelot_ZephrasIsle", 16 / 9, 0.16, 0.83, 0.7, 0.45, 0.8 },
	questmobs = { "LoadScreenRaid", 4 / 3, 0.25, 0.775, 0.75, 0.35, 1 },
	sort = { "LoadScreenDeadmines", 4 / 3, 0.25, 0.79, 0.4, 0.5, 1 },
	talents = { "LoadScreen_MageArtifact", 16 / 9, 0.26, 0.78, 0.35, 0.43, 1 },
	crafts = { "LoadScreenRagefireChasm", 4 / 3, 0.25, 0.79, 0.6, 0.6, 1 },
	secrets = { "LoadScreenSunkenTemple", 4 / 3, 0.25, 0.79, 0.55, 0.5, 1 },
	album = { "LoadScreenHyjal", 4 / 3, 0.25, 0.775, 0.6, 0.45, 1 },
	beacons = { "LoadScreenEnviroment", 4 / 3, 0.25, 0.775, 0.5, 0.5, 1 },
	graphics = { "Expansion09\\Main\\LoadScreen_EmeraldDreamZone", 16 / 9, 0.16, 0.83, 0.35, 0.4, 0.9 },
	errors = { "LoadScreenNaxxramas", 4 / 3, 0.25, 0.79, 0, 0.3, 1 },
	resources = { "Camelot160\\Main\\LoadScreen_Camelot_Excavation", 16 / 9, 0.16, 0.83, 0.8, 0.7, 0.9 },
	auction = { "Expansion10\\Main\\Loadscreen_Raid_Casino", 16 / 9, 0.16, 0.83, 0.45, 0.3, 0.85 },
	books = { "LoadScreenScholomance", 4 / 3, 0.25, 0.79, 0.8, 0.8, 0.95 },
	loot = { "LoadScreen_IslandExpeditions", 16 / 9, 0.3, 0.8, 0.55, 0.5, 1 },
	gear = { "LoadScreenBlackrockSpire", 4 / 3, 0.25, 0.79, 0.1, 0.3, 1 },
	report = { "LoadScreenMogushanPalace", 4 / 3, 0.25, 0.815, 0.5, 0.45, 1 },
	upgrades = { "Expansion08\\Main\\LoadScreen_TazaveshTheVeiledMarket", 16 / 9, 0.16, 0.83, 0.15, 0.5, 0.8 },
	-- pour les onglets et les décors
	arena = { "LoadScreenOrgrimmarArena", 4 / 3, 0.285, 0.855, 0.2, 0.4, 1 },
	warsong = { "Loadscreen_WarsongGulch_Update_wide", 16 / 9, 0.31, 0.845, 0, 0.5, 1 },
	arathi = { "Loadingscreen_ArathiBasin_update_wide", 16 / 9, 0.31, 0.845, 1, 0.5, 1 },
	alterac = { "LoadScreenPvpBattleground", 4 / 3, 0.215, 0.97, 0.5, 0.12, 0.72 },
	darkspear = { "LoadScreenZulGurub", 4 / 3, 0.25, 0.79, 0.5, 0.5, 1 },
	forge = { "LoadScreenBlackrockDepths", 4 / 3, 0.255, 0.78, 0.5, 0.5, 1 },
	molten = { "LoadScreenMoltenCore", 4 / 3, 0.255, 0.78, 0.2, 0.6, 1 },
	undermine = { "Expansion10\\Main\\Loadscreen_Zone_Undermine", 16 / 9, 0.16, 0.83, 0.55, 0.4, 1 },
	horde = { "Camelot160\\Main\\LoadScreen_Camelot_Kalimdor", 16 / 9, 0.16, 0.83, 0.5, 0.45, 1 },
	alliance = { "Camelot160\\Main\\LoadScreen_Camelot_EasternKingdom", 16 / 9, 0.16, 0.83, 0.5, 0.35, 1 },
}
local LOADING = "Interface\\Glues\\LOADINGSCREENS\\"
if GetFileIDFromPath then
	for key, p in pairs(PAINTINGS) do
		if not GetFileIDFromPath(LOADING .. p[1]) then PAINTINGS[key] = nil end
	end
end

function ns.Painted(name) return PAINTINGS[name or ""] ~= nil end

-- Pose la peinture d'un module, recadrée pour remplir w x h sans déformation ni logo. spare : illustration de talents de secours.
function ns.Painting(parent, key, w, h, level, spare)
	local p = PAINTINGS[key]
	if not p then return ns.Art(parent, spare, w, h, 0.35, level) end
	local t = parent:CreateTexture(nil, "BACKGROUND", nil, level or 0)
	t:SetTexture(LOADING .. p[1])
	t:SetSize(w, h)
	local tall = (p[4] - p[3]) * p[7]
	local wide = w / h * tall / p[2]
	if wide > 1 then tall, wide = tall / wide, 1 end
	local left, top = (1 - wide) * p[5], p[3] + (p[4] - p[3] - tall) * p[6]
	t:SetTexCoord(left, left + wide, top, top + tall)
	return t
end

---------------------------------------------------------------- fenêtre du hub
-- À gauche les rubriques, à droite des tuiles (une par module) qui défilent : le nombre de modules est libre.
-- Une tuile ouvre la page du module à la place des tuiles.
local WIDTH, HEIGHT, SIDE = 1400, 806, 190
local HEAD, FOOT = 96, 46 -- bandeau du haut ; pied d'une tuile, sous son image
local PAGE_WIDTH = WIDTH - SIDE - 50
local BANNER = 150
local COLUMNS, GAP = 6, 12
local TILE_W, TILE_H = (PAGE_WIDTH - (COLUMNS - 1) * GAP) / COLUMNS, 150
local LINES = math.floor((HEIGHT - HEAD - 14 - 40 - 20 + GAP) / (TILE_H + GAP))
local GROUPS = { L["Affichage"], L["Quêtes et carte"], L["Personnage"], L["Échanges"], L["Outils"] }
local ALL, LOOK, NOISE, ABOUT = L["Tous les modules"], L["Apparence"], L["Sons"], L["À propos"]
local about
local hub, grid, look, noise, back
local view, offset, opened = ALL, 0, nil -- rubrique, première ligne de tuiles, module ouvert
local tabs, tiles, pages = {}, {}, {}

-- L'illustration de talents de ta classe, en filigrane.
local CLASS_ART = {
	WARRIOR = "warrior-arms", PALADIN = "paladin-holy", HUNTER = "hunter-beastmastery", ROGUE = "rogue-assassination",
	PRIEST = "priest-holy", SHAMAN = "shaman-elemental", MAGE = "mage-arcane", WARLOCK = "warlock-destruction",
	DRUID = "druid-restoration",
}

local function Status(m)
	if m.conflict then return L["En pause"], C.warn end
	if m.running then return L["Actif"], C.good end
	return L["Coupé"], C.dim
end

-- Minuscules sans accents, pour la recherche.
local PLAIN = { ["é"] = "e", ["è"] = "e", ["ê"] = "e", ["ë"] = "e", ["à"] = "a", ["â"] = "a", ["î"] = "i", ["ï"] = "i",
	["ô"] = "o", ["û"] = "u", ["ù"] = "u", ["ç"] = "c", ["É"] = "e", ["È"] = "e", ["Ê"] = "e", ["À"] = "a", ["Ç"] = "c" }
local function Plain(text)
	return (text:gsub("[\195][\128-\191]", PLAIN):lower())
end
ns.Plain = Plain

local function Matches(m, words)
	if words == "" then return view == ALL or m.group == view end
	-- La recherche porte sur tous les modules, options comprises.
	local text = m.name .. " " .. m.desc
	for _, o in ipairs(m.options or {}) do text = text .. " " .. o.name end
	return Plain(text):find(words, 1, true) ~= nil
end

local function BuildPage(m)
	local page = CreateFrame("Frame", nil, hub)
	page:SetPoint("TOPLEFT", SIDE + 25, -HEAD - 14)
	page:SetSize(PAGE_WIDTH, HEIGHT - HEAD - 28)

	-- Bandeau illustré, titre posé dessus.
	local banner = CreateFrame("Frame", nil, page)
	banner:SetPoint("TOPLEFT")
	banner:SetSize(PAGE_WIDTH, BANNER)
	Flat(banner, "BACKGROUND", -8, { 0.05, 0.05, 0.07, 1 }):SetAllPoints()
	Melt(banner, m.key, PAGE_WIDTH, BANNER, 0, 0, -7)
	Outline(banner, 0, C.bronze, 1)
	Gem(banner, 9, "BOTTOM")

	local icon = ns.Icon(banner, 44, m.icon)
	icon:SetPoint("LEFT", 22, 0)
	local title = ns.Title(banner, 28)
	title:SetPoint("LEFT", icon, "RIGHT", 14, 0)
	title:SetText(m.name)
	local desc = ns.Text(page, 13, C.dim)
	desc:SetPoint("TOPLEFT", 0, -BANNER - 14)
	desc:SetWidth(PAGE_WIDTH)
	desc:SetText(m.desc)

	local last = desc
	if m.conflict then
		local warn = ns.Text(page, 13, C.warn)
		warn:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, -10)
		warn:SetWidth(PAGE_WIDTH)
		warn:SetText(m.conflict .. L[" fait déjà ce travail. Désactive-le pour utiliser ce module."])
		last = warn
	end

	local settings = ns.db.modules[m.key]
	local main = ns.Check(page, L["Activer ce module"], function() return settings.enabled end, function(v)
		ns.SetEnabled(m, v)
	end)
	main:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, -14)
	page.main = main
	last = main
	for _, o in ipairs(m.options or {}) do
		local c = ns.Check(page, o.name, function() return settings[o.key] end, function(v)
			settings[o.key] = v
			if m.Changed and m.running then m.Changed() end
		end)
		c:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, -2)
		last = c
	end
	if m.BuildPage then m.BuildPage(page, last, PAGE_WIDTH) end
	return page
end

local function BuildLook()
	look = CreateFrame("Frame", nil, hub)
	look:SetPoint("TOPLEFT", SIDE + 25, -HEAD - 14)
	look:SetSize(PAGE_WIDTH, HEIGHT - HEAD - 28)
	local title = ns.Title(look, 24)
	title:SetPoint("TOPLEFT")
	title:SetText(LOOK)
	local desc = ns.Text(look, 13, C.dim)
	desc:SetPoint("TOPLEFT", 0, -38)
	desc:SetWidth(PAGE_WIDTH)
	desc:SetText(L["Couleur de toutes les fenêtres de Pixel-Hub. « Ta faction » change tout seul entre tes personnages de la Horde et de l'Alliance. Celle des billes se règle dans le module Chemin."])
	look.marks = {}
	for i, theme in ipairs(ns.THEMES) do
		local b = CreateFrame("Button", nil, look)
		b:SetSize(100, 74)
		b:SetPoint("TOPLEFT", ((i - 1) % 5) * 112, -84 - math.floor((i - 1) / 5) * 88)
		Flat(b, "BACKGROUND", 0, { 0, 0, 0, 0.35 }):SetAllPoints()
		local rgb = ThemeColor(theme)
		local swatch = Flat(b, "ARTWORK", 0, { rgb[1] * 0.5, rgb[2] * 0.5, rgb[3] * 0.5, 1 }, { rgb[1], rgb[2], rgb[3], 1 })
		swatch:SetPoint("TOP", 0, -10)
		swatch:SetSize(80, 32)
		local name = ns.Text(b, 12, nil, "CENTER")
		name:SetPoint("BOTTOM", 0, 10)
		name:SetText(theme.name)
		local mark = CreateFrame("Frame", nil, b)
		mark:SetAllPoints()
		Outline(mark, 0, C.bronze, 1)
		Outline(mark, 1, C.bronze, 1)
		look.marks[theme.key] = mark
		Flat(b, "HIGHLIGHT", 0, { 1, 1, 1, 0.08 }):SetAllPoints()
		b:SetScript("OnClick", function()
			ns.SetTheme(theme.key)
			ns.Sound("IG_MAINMENU_OPTION_CHECKBOX_ON")
			look.Refresh()
		end)
	end
	-- Langue : les textes sont lus au chargement, il faut donc recharger l'interface.
	local head = ns.Text(look, 15, C.gold)
	head:SetPoint("TOPLEFT", 0, -368)
	head:SetText("Langue / Language")
	local hint = ns.Text(look, 13, C.dim)
	hint:SetPoint("TOPLEFT", 0, -392)
	hint:SetWidth(PAGE_WIDTH)
	hint:SetText(L["L'interface se recharge aussitôt. Les noms d'objets, de créatures et de lieux restent dans la langue du jeu."])
	look.languages = {}
	for i, e in ipairs({ { nil, L["Automatique"] }, { "fr", "Français" }, { "en", "English" } }) do
		local b = ns.Button(look, e[2], 130, function()
			if ns.db.language == e[1] then return end
			ns.db.language = e[1]
			ReloadUI()
		end)
		b:SetPoint("TOPLEFT", (i - 1) * 140, -420)
		look.languages[i] = { button = b, key = e[1] }
	end
	function look.Refresh()
		for _, e in ipairs(look.languages) do e.button:SetAlpha(ns.db.language == e.key and 1 or 0.55) end
		for key, mark in pairs(look.marks) do mark:SetShown(key == (ns.db.theme or "faction")) end
	end
end

local function BuildTile(i)
	local tile = CreateFrame("Button", nil, grid)
	tile:SetSize(TILE_W, TILE_H)
	tile:SetPoint("TOPLEFT", ((i - 1) % COLUMNS) * (TILE_W + GAP), -40 - math.floor((i - 1) / COLUMNS) * (TILE_H + GAP))
	Flat(tile, "BACKGROUND", -8, { 0.05, 0.05, 0.07, 1 }):SetAllPoints()
	local foot = Flat(tile, "BACKGROUND", 2, { 0.06, 0.055, 0.075, 1 }, { 0.11, 0.10, 0.13, 1 })
	foot:SetPoint("BOTTOMLEFT")
	foot:SetSize(TILE_W, FOOT)
	ns.Rule(tile, TILE_W):SetPoint("BOTTOM", 0, FOOT)
	Outline(tile, 0, C.bronze, 1)
	local hover = CreateFrame("Frame", nil, tile)
	hover:SetAllPoints()
	Flat(hover, "BACKGROUND", 0, { 1, 1, 1, 0.10 }):SetAllPoints()
	Outline(hover, 0, C.bronze, 1)
	Outline(hover, 1, C.bronze, 1)
	hover:Hide()
	tile.icon = ns.Icon(tile, 32, "INV_Misc_QuestionMark")
	tile.icon:SetPoint("BOTTOMLEFT", 7, 7)
	tile.name = ns.Text(tile, 14)
	tile.name:SetPoint("BOTTOMLEFT", 47, 24)
	tile.status = ns.Text(tile, 11)
	tile.status:SetPoint("BOTTOMLEFT", 47, 8)
	-- L'interrupteur évite d'ouvrir la page juste pour couper un module.
	tile.switch = ns.Check(tile, "", function() return tile.module and ns.db.modules[tile.module.key].enabled end, function(v)
		ns.SetEnabled(tile.module, v)
		ns.RefreshHub()
	end)
	tile.switch:SetSize(34, 20)
	tile.switch:SetPoint("TOPRIGHT", -7, -6)
	local plate = Flat(tile.switch, "BACKGROUND", -1, { 0, 0, 0, 0.65 }) -- lisible sur une peinture claire
	plate:SetPoint("LEFT", -2, 0)
	plate:SetSize(38, 20)
	tile.art = {}
	tile:SetScript("OnClick", function(self)
		ns.Sound("IG_ABILITY_PAGE_TURN")
		ns.Select(self.module)
	end)
	tile:SetScript("OnEnter", function(self)
		hover:Show()
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(self.module.name)
		GameTooltip:AddLine(self.module.desc, 1, 1, 1, true)
		if self.module.conflict then GameTooltip:AddLine(L["En pause : "] .. self.module.conflict .. L[" fait déjà ce travail."], 1, 0.55, 0.30, true) end
		GameTooltip:Show()
	end)
	tile:SetScript("OnLeave", function()
		hover:Hide()
		GameTooltip:Hide()
	end)
	return tile
end

local function RefreshGrid()
	local words = Plain(strtrim(grid.search:GetText() or ""))
	grid.ghost:SetShown(words == "" and not grid.search:HasFocus())
	local found = {}
	for _, m in ipairs(ns.modules) do
		if Matches(m, words) then table.insert(found, m) end
	end
	local rows = math.ceil(#found / COLUMNS)
	offset = math.max(0, math.min(offset, rows - LINES))
	grid.title:SetText(words == "" and view or L["Recherche"])
	grid.empty:SetShown(#found == 0)
	grid.track:SetShown(rows > LINES)
	if rows > LINES then
		local height = LINES * (TILE_H + GAP) - GAP
		grid.thumb:SetHeight(height * LINES / rows)
		grid.thumb:SetPoint("TOP", grid.track, "TOP", 0, -height * offset / rows)
	end
	for i, tile in ipairs(tiles) do
		local m = found[offset * COLUMNS + i]
		tile.module = m
		tile:SetShown(m ~= nil)
		if m then
			for _, art in pairs(tile.art) do art:Hide() end
			if not tile.art[m.key] then
				tile.art[m.key] = ns.Painting(tile, m.key, TILE_W, TILE_H - FOOT, 0, m.art)
				if tile.art[m.key] then tile.art[m.key]:SetPoint("TOP") end
			end
			local art = tile.art[m.key]
			if art then
				art:Show()
				art:SetDesaturated(not m.running)
				art:SetAlpha(m.running and 1 or 0.45)
			end
			local label, color = Status(m)
			tile.icon.art:SetTexture("Interface\\Icons\\" .. m.icon)
			tile.icon.art:SetDesaturated(not m.running)
			tile.name:SetText(m.name)
			tile.name:SetTextColor(unpack(m.running and C.text or C.dim))
			tile.status:SetText(label)
			tile.status:SetTextColor(unpack(color))
			tile.switch.Update()
		end
	end
end

local function BuildGrid()
	grid = CreateFrame("Frame", nil, hub)
	grid:SetPoint("TOPLEFT", SIDE + 25, -HEAD - 14)
	grid:SetSize(PAGE_WIDTH, HEIGHT - HEAD - 28)
	grid.title = ns.Title(grid, 20)
	grid.title:SetPoint("TOPLEFT", 0, -3)
	grid.empty = ns.Text(grid, 13, C.dim)
	grid.empty:SetPoint("TOPLEFT", 0, -48)
	grid.empty:SetText(L["Aucun module ne correspond."])

	local box = ns.Input(grid, 190, L["Rechercher..."])
	box:SetPoint("TOPRIGHT", 0, 0)
	grid.search, grid.ghost = box, box.ghost
	box:HookScript("OnTextChanged", function() offset = 0; RefreshGrid() end)
	box:HookScript("OnEditFocusGained", RefreshGrid)
	box:HookScript("OnEditFocusLost", RefreshGrid)

	grid.track = CreateFrame("Frame", nil, grid)
	grid.track:SetSize(4, LINES * (TILE_H + GAP) - GAP)
	grid.track:SetPoint("TOPLEFT", grid, "TOPRIGHT", 8, -40)
	Flat(grid.track, "BACKGROUND", 0, { 0, 0, 0, 0.5 }):SetAllPoints()
	grid.thumb = Tinted(grid.track, "ARTWORK", 0, { 0.6 })
	grid.thumb:SetWidth(4)
	grid:EnableMouseWheel(true)
	grid:SetScript("OnMouseWheel", function(_, delta)
		offset = offset - delta
		RefreshGrid()
	end)
	for i = 1, LINES * COLUMNS do tiles[i] = BuildTile(i) end
end

-- Page « Sons » : en haut les moments, en bas les sons. On choisit un moment, puis on clique sur un son pour l'écouter et le garder.
local function BuildNoise()
	noise = CreateFrame("Frame", nil, hub)
	noise:SetPoint("TOPLEFT", SIDE + 25, -HEAD - 14)
	noise:SetSize(PAGE_WIDTH, HEIGHT - HEAD - 28)
	noise.moment = ns.MOMENTS[1].key
	local title = ns.Title(noise, 24)
	title:SetPoint("TOPLEFT")
	title:SetText(NOISE)
	local desc = ns.Text(noise, 13, C.dim)
	desc:SetPoint("TOPLEFT", 0, -38)
	desc:SetWidth(PAGE_WIDTH)
	desc:SetText(L["Choisis un moment, puis clique sur un son : il se joue et devient le tien, sur tous tes personnages. Le son de montée de niveau, lui, vient du jeu."])
	local arts = { gear = { "gear", "INV_Chest_Plate06" }, offer = { "vendor", "INV_Misc_Bag_08" }, loot = { "loot", "INV_Misc_Dice_01" },
		sold = { "auction", "INV_Misc_Coin_01" }, book = { "books", "INV_Misc_Book_09" }, go = { "path", "Ability_Rogue_Sprint" }, arrive = { "minimap", "INV_Misc_Map_01" },
		beacon = { "beacons", "INV_Misc_Flower_02" }, album = { "album", "INV_Misc_Book_11" }, podium = { "report", "Achievement_BG_winWSG" } }
	noise.moments, noise.tunes = {}, {}
	for i, m in ipairs(ns.MOMENTS) do
		local tab = ns.PictureTab(noise, (PAGE_WIDTH - 10) / 2, 46, arts[m.key][1], arts[m.key][2], m.name, function()
			noise.moment = m.key
			noise.Refresh()
		end)
		tab:SetPoint("TOPLEFT", (i - 1) % 2 * ((PAGE_WIDTH - 10) / 2 + 10), -84 - math.floor((i - 1) / 2) * 52)
		noise.moments[m.key] = tab
	end
	local heading = ns.Text(noise, 14)
	local below = -94 - math.ceil(#ns.MOMENTS / 2) * 52
	heading:SetPoint("TOPLEFT", 0, below)
	local w = (PAGE_WIDTH - 18) / 4
	for i, t in ipairs(ns.TUNES) do
		local b = ns.Button(noise, t[2], w, function()
			ns.db.tunes = ns.db.tunes or {}
			ns.db.tunes[noise.moment] = t[1]
			if ns.Play(noise.moment, 3) == false then ns.Print((L["« %s » ne se joue pas : absent de ton jeu, ou effets sonores coupés."]):format(t[2])) end
			noise.Refresh()
		end)
		b:SetHeight(24)
		b:SetPoint("TOPLEFT", (i - 1) % 4 * (w + 6), below - 22 - math.floor((i - 1) / 4) * 28)
		noise.tunes[t[1]] = b
	end
	noise.all = ns.Button(noise, L["Mettre ce son partout"], 200, function()
		local tune = ns.TuneOf(noise.moment)[1]
		ns.db.tunes = ns.db.tunes or {}
		for _, m in ipairs(ns.MOMENTS) do ns.db.tunes[m.key] = tune end
		ns.Play(noise.moment, 3)
		noise.Refresh()
	end)
	noise.all:SetPoint("TOPLEFT", 0, below - 258)
	noise.reset = ns.Button(noise, L["Remettre les sons d'origine"], 220, function()
		ns.db.tunes = {}
		noise.Refresh()
	end)
	noise.reset:SetPoint("LEFT", noise.all, "RIGHT", 10, 0)
	function noise.Refresh()
		for _, m in ipairs(ns.MOMENTS) do
			local tab = noise.moments[m.key]
			tab.On(m.key == noise.moment)
			tab.Sub(ns.TuneOf(m.key)[2] .. (ns.Active(m.module) and "" or L["  -  module coupé"]))
			if m.key == noise.moment then heading:SetText("|cffffd15c" .. m.name .. "|r") end
		end
		local chosen = ns.TuneOf(noise.moment)[1]
		for key, b in pairs(noise.tunes) do b:SetAlpha(key == chosen and 1 or 0.55) end
	end
end

-- Page « À propos » : l'auteur, les dates, la licence et les projets dont Pixel-Hub se sert (détail dans CREDITS.txt).
local THANKS = {
	{ "ForeverDB", L["Objets, quêtes, marchands, ressources et livres"], "INV_Misc_Book_09" },
	{ "ForeverDB.net", L["Butin des boss, donjons et réputations"], "INV_Misc_Bone_HumanSkull_01" },
	{ "Shortest Path Forever  -  cjber", L["Moteur de marche et relevé du terrain"], "Ability_Rogue_Sprint" },
	{ "Polestar  -  Fitz", L["Une partie des routes et du moteur"], "INV_Misc_Map_01" },
	{ "WoWSims Forever", L["Simulateur, pour estimer l'intérêt des objets"], "INV_Sword_04" },
	{ "wow-mcp  -  sam-dumont", L["Poids des statistiques pendant la montée de niveau"], "INV_Chest_Plate06" },
	{ "Forever IRS", L["Chiffres de statistiques du bilan"], "INV_Misc_Note_01" },
	{ "Questie, pfQuest, AllTheThings, Drop Tables, VMaNGOS, cMaNGOS", L["Bases de la communauté réunies par ForeverDB"], "INV_Misc_GroupLooking" },
}

local function BuildAbout()
	about = CreateFrame("Frame", nil, hub)
	about:SetPoint("TOPLEFT", SIDE + 25, -HEAD - 14)
	about:SetSize(PAGE_WIDTH, HEIGHT - HEAD - 28)
	local card = CreateFrame("Frame", nil, about)
	card:SetPoint("TOPLEFT")
	card:SetSize(PAGE_WIDTH, 164)
	Melt(card, "path", PAGE_WIDTH, 164, 0, 0, -7)
	Flat(card, "BACKGROUND", 2, { 0, 0, 0, 0.55 }):SetAllPoints()
	Outline(card, 0, C.bronze, 1)
	local logo = card:CreateTexture(nil, "ARTWORK")
	logo:SetTexture("Interface\\AddOns\\PixelHub\\logo")
	logo:SetSize(120, 120)
	logo:SetPoint("LEFT", 24, 0)
	local title = ns.Title(card, 30)
	title:SetPoint("TOPLEFT", 168, -28)
	title:SetText("Pixel-Hub Forever")
	local by = ns.Text(card, 17)
	by:SetPoint("TOPLEFT", 168, -70)
	by:SetText((L["Créé par %s"]):format(ns.author))
	local pitch = ns.Text(card, 13, C.dim)
	pitch:SetPoint("TOPLEFT", 168, -102)
	pitch:SetWidth(PAGE_WIDTH - 200)
	pitch:SetText(L["Un seul hub à la place d'une pile d'addons, pour World of Warcraft: Forever. Gratuit, et chaque module se coupe."])

	local w = (PAGE_WIDTH - 36) / 4
	for i, e in ipairs({ { L["Version"], ns.version }, { L["Date de création"], ns.Date(ns.born) }, { L["Dernière mise à jour"], ns.Date(ns.updated) }, { L["Licence"], "GPL-3.0" } }) do
		local box = CreateFrame("Frame", nil, about)
		box:SetSize(w, 58)
		box:SetPoint("TOPLEFT", (i - 1) * (w + 12), -178)
		Flat(box, "BACKGROUND", 0, { 0, 0, 0, 0.35 }):SetAllPoints()
		Outline(box, 0, C.bronze, 0.6)
		local label = ns.Text(box, 12, C.dim)
		label:SetPoint("TOPLEFT", 14, -10)
		label:SetText(e[1])
		local value = ns.Text(box, 16)
		value:SetPoint("TOPLEFT", 14, -29)
		value:SetText(e[2])
	end

	local head = ns.Title(about, 18)
	head:SetPoint("TOPLEFT", 0, -258)
	head:SetText(L["Merci à ceux qui partagent leur travail"])
	local half = (PAGE_WIDTH - 12) / 2
	for i, e in ipairs(THANKS) do
		local row = CreateFrame("Frame", nil, about)
		row:SetSize(half, 48)
		row:SetPoint("TOPLEFT", (i - 1) % 2 * (half + 12), -288 - math.floor((i - 1) / 2) * 54)
		Flat(row, "BACKGROUND", 0, { 0, 0, 0, 0.30 }):SetAllPoints()
		ns.Icon(row, 36, e[3]):SetPoint("LEFT", 8, 0)
		local name = ns.Text(row, 14)
		name:SetPoint("TOPLEFT", 56, -8)
		name:SetText(e[1])
		local what = ns.Text(row, 12, C.dim)
		what:SetPoint("TOPLEFT", 56, -28)
		what:SetText(e[2])
	end
	local foot = ns.Text(about, 12, C.dim)
	foot:SetPoint("TOPLEFT", 0, -510)
	foot:SetWidth(PAGE_WIDTH)
	foot:SetText(L["Sources et licences complètes : fichiers CREDITS.txt et LICENSE.txt dans les dossiers de l'addon. Projet de fan, sans lien avec Blizzard Entertainment."])
	-- Un addon ne peut pas ouvrir de page web : l'adresse se copie, et revient si on l'efface.
	local function Address(parent, width, url)
		local link = ns.Input(parent, width, "")
		local function Keep() if link:GetText() ~= url then link:SetText(url) end end
		link:HookScript("OnTextChanged", Keep)
		link:HookScript("OnEditFocusGained", function(self) self:HighlightText() end)
		Keep()
		return link
	end
	local GIT, FORGE = "https://github.com/Vieuxpixels/", "https://www.curseforge.com/wow/addons/"
	local label = ns.Text(about, 14)
	label:SetPoint("TOPLEFT", 0, -536)
	label:SetText(L["Signaler un bug ou voir le code (clic, puis Ctrl+C) :"])
	Address(about, 420, ns.home):SetPoint("TOPLEFT", 0, -556)
	Address(about, 420, FORGE .. "pixel-hub-forever"):SetPoint("TOPLEFT", half + 12, -556)

	-- Les autres addons de l'auteur : sur cette page et nulle part ailleurs (Blizzard interdit la publicité dans les addons).
	-- Leurs deux adresses à copier. Installé : aussi son logo et un bouton qui l'ouvre ; absent : une icône du jeu.
	local same = ns.Title(about, 18)
	same:SetPoint("TOPLEFT", 0, -594)
	same:SetText(L["Du même auteur"])
	for i, e in ipairs({
		{ "Pixel-UI Forever", L["L'interface assortie"], "PIXELUI", L["Ouvrir les réglages"], "pixel-ui-forever", "PixelUI\\img\\logo", "INV_Misc_Spyglass_02", "pixel-ui-forever" },
		{ "Pixel-Cards Forever", L["425 cartes à collectionner"], "PIXELCARDS", L["Ouvrir l'album"], "pixel-cards-forever", "PixelCards\\img\\icone", "INV_Misc_Ticket_Tarot_Blessings", "pixel-cards" },
	}) do
		local row = CreateFrame("Frame", nil, about)
		row:SetSize(half, 56)
		row:SetPoint("TOPLEFT", (i - 1) * (half + 12), -620)
		Flat(row, "BACKGROUND", 0, { 0, 0, 0, 0.30 }):SetAllPoints()
		local icon = ns.Icon(row, 36, e[7])
		icon:SetPoint("LEFT", 8, 0)
		local name = ns.Text(row, 14)
		name:SetPoint("TOPLEFT", 56, -8)
		name:SetText(e[1])
		if SlashCmdList[e[3]] then
			icon.art:SetTexture("Interface\\AddOns\\" .. e[6])
			icon.art:SetTexCoord(0, 1, 0, 1)
			local open = ns.Button(row, e[4], 148, function()
				hub:Hide()
				SlashCmdList[e[3]]("")
			end)
			open:SetHeight(22)
			open:SetPoint("TOPLEFT", 56, -28)
		else
			local what = ns.Text(row, 12, C.dim)
			what:SetPoint("TOPLEFT", 56, -32)
			what:SetText(e[2])
		end
		for k, url in ipairs({ GIT .. e[5], FORGE .. e[8] }) do
			local link = Address(row, 350, url)
			link:SetFont(STANDARD_TEXT_FONT, 11, "")
			link:SetHeight(23)
			link:SetPoint("TOPRIGHT", -8, -4 - (k - 1) * 25)
		end
	end
end

local function BuildTab(name, y)
	local tab = CreateFrame("Button", nil, hub)
	tab:SetSize(SIDE - 14, 34)
	tab:SetPoint("TOPLEFT", 8, y)
	tab.glow = Tinted(tab, "BACKGROUND", 0, { 1, 0.10 }, { 1, 0.20 })
	tab.glow:SetAllPoints()
	tab.bar = Tinted(tab, "ARTWORK", 0, { 0.7 }, { 1 })
	tab.bar:SetPoint("TOPLEFT")
	tab.bar:SetPoint("BOTTOMLEFT")
	tab.bar:SetWidth(3)
	Flat(tab, "HIGHLIGHT", 0, { 1, 1, 1, 0.05 }):SetAllPoints()
	tab.name = ns.Text(tab, 13)
	tab.name:SetPoint("LEFT", 14, 0)
	tab.name:SetText(name)
	tab.count = ns.Text(tab, 12, C.dim, "RIGHT")
	tab.count:SetPoint("RIGHT", -10, 0)
	tab:SetScript("OnClick", function()
		ns.Sound("IG_ABILITY_PAGE_TURN")
		view, offset, opened = name, 0, nil
		grid.search:SetText("")
		ns.RefreshHub()
	end)
	tabs[name] = tab
end

function ns.RefreshHub()
	if not hub then return end
	for name, tab in pairs(tabs) do
		local on = name == view or opened and opened.group == name and view == ALL
		tab.glow:SetShown(name == view)
		tab.bar:SetShown(on)
		tab.name:SetTextColor(unpack(name == view and C.gold or C.text))
	end
	grid:SetShown(not opened and view ~= LOOK and view ~= NOISE and view ~= ABOUT)
	back:SetShown(opened ~= nil)
	if view == LOOK and not look then BuildLook() end
	if look then
		look:SetShown(not opened and view == LOOK)
		look.Refresh()
	end
	if view == NOISE and not noise then BuildNoise() end
	if noise then
		noise:SetShown(not opened and view == NOISE)
		noise.Refresh()
	end
	if view == ABOUT and not about then BuildAbout() end
	if about then about:SetShown(not opened and view == ABOUT) end
	for m, page in pairs(pages) do
		if page:IsShown() ~= (m == opened) then page:SetShown(m == opened) end
	end
	if grid:IsShown() then RefreshGrid() end
end

function ns.Select(m)
	pages[m] = pages[m] or BuildPage(m)
	pages[m]:Hide()
	opened = m
	if view == LOOK or view == NOISE or view == ABOUT then view = ALL end
	pages[m].main.Update()
	ns.RefreshHub()
	UIFrameFadeIn(pages[m], 0.25, 0, 1)
end

local function BuildHub()
	hub = CreateFrame("Frame", "PixelHubFrame", UIParent)
	hub:SetSize(WIDTH, HEIGHT)
	hub:SetFrameStrata("HIGH")
	-- Sur un petit écran, toute la fenêtre rétrécit pour tenir.
	local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
	if sw > 0 and sh > 0 then hub:SetScale(math.min(1, sw * 0.97 / WIDTH, sh * 0.95 / HEIGHT)) end
	hub:SetToplevel(true)
	ns.Movable(hub, "hub", "CENTER", 0, 40)
	ns.Skin(hub, true)
	table.insert(UISpecialFrames, "PixelHubFrame") -- Échap ferme la fenêtre

	local _, class = UnitClass("player")
	local art = ns.Art(hub, CLASS_ART[class], WIDTH - SIDE - 6, HEIGHT - HEAD - 6, 0.5, -6)
	if art then
		art:SetPoint("BOTTOMRIGHT", -6, 6)
		art:SetAlpha(0.20)
	end

	-- En-tête et colonne de gauche.
	local side = Flat(hub, "BACKGROUND", -5, { 0, 0, 0, 0.35 })
	side:SetPoint("TOPLEFT", 6, -HEAD)
	side:SetPoint("BOTTOMRIGHT", hub, "BOTTOMLEFT", SIDE, 6)
	-- Le continent de ta faction, dessiné pour WoW Forever.
	local land = ns.Painting(hub, ns.Alliance() and "alliance" or "horde", WIDTH - 10, HEAD - 5, -5, CLASS_ART[class])
	if land then land:SetPoint("TOP", 0, -5) end
	local shade = Flat(hub, "BACKGROUND", -4, { 0.03, 0.02, 0.02, 0.88 }, { 0.03, 0.02, 0.02, 0.45 })
	shade:SetPoint("TOP", 0, -5)
	shade:SetSize(WIDTH - 10, HEAD - 5)
	local title = ns.Title(hub, 34, nil, "CENTER")
	title:SetPoint("TOP", 0, -32)
	title:SetText("Pixel-Hub Forever")
	ns.Rule(hub, WIDTH - 12, true):SetPoint("TOP", 0, -HEAD)
	local version = ns.Text(hub, 11, C.dim)
	version:SetPoint("BOTTOMLEFT", 22, 18)
	ns.Emblem(hub, 76):SetPoint("BOTTOM", hub, "BOTTOMLEFT", SIDE / 2 + 3, 44)
	version:SetText("v" .. ns.version .. "  -  " .. ns.author)
	local close = ns.Button(hub, "X", 28, function() hub:Hide() end)
	close:SetPoint("TOPRIGHT", -16, -16)
	back = ns.Button(hub, L["< Retour"], 96, function()
		ns.Sound("IG_ABILITY_PAGE_TURN")
		opened = nil
		ns.RefreshHub()
	end)
	back:SetPoint("TOPLEFT", 16, -16)

	-- Rubriques : un module qui en déclare une nouvelle la fait apparaître toute seule.
	local count, order = {}, CopyTable(GROUPS)
	for _, m in ipairs(ns.modules) do
		m.group = m.group or L["Autres"]
		if not count[m.group] and not tContains(order, m.group) then table.insert(order, m.group) end
		count[m.group] = (count[m.group] or 0) + 1
	end
	BuildTab(ALL, -HEAD - 14)
	tabs[ALL].count:SetText(#ns.modules)
	local y = -HEAD - 60
	for _, name in ipairs(order) do
		if count[name] then
			BuildTab(name, y)
			tabs[name].count:SetText(count[name])
			y = y - 38
		end
	end
	ns.Rule(hub, SIDE - 40):SetPoint("TOPLEFT", 20, y - 2)
	BuildTab(LOOK, y - 14)
	BuildTab(NOISE, y - 52)
	BuildTab(ABOUT, y - 90)

	BuildGrid()
	hub:Hide()
	hub:SetScript("OnShow", function()
		ns.Sound("IG_QUEST_LOG_OPEN")
		ns.RefreshHub()
	end)
	hub:SetScript("OnHide", function() ns.Sound("IG_QUEST_LOG_CLOSE") end)
end

function ns.ToggleHub()
	if not ns.db then return end
	if not hub then BuildHub() end
	hub:SetShown(not hub:IsShown())
end

function ns.ShowModule(key)
	if not hub then BuildHub() end
	ns.Select(ns.byKey[key])
	hub:Show()
end

-- Ouvre la page des sons sur un moment précis.
function ns.ShowSounds(moment)
	if not hub then BuildHub() end
	view, opened = NOISE, nil
	if not noise then BuildNoise() end
	noise.moment = moment or noise.moment
	hub:Show()
	ns.RefreshHub()
end

function ns.ShowAbout()
	if not hub then BuildHub() end
	view, opened = ABOUT, nil
	hub:Show()
	ns.RefreshHub()
end
