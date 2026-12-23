-- Graphismes : les réglages avancés du moteur dans un menu, gardés et remis à chaque connexion.
-- Bornes et préréglages repris de Panorama (GPL-3.0), qui les a relevés en jeu sur Forever.
local _, ns = ...
local L = ns.L
local C = ns.C
local KEY = "graphics"
local WIDTH, SIDE, ROWS, ROW = 620, 150, 9, 46
local INNER = WIDTH - SIDE - 52

-- { variable, nom, { min, max, pas } ou choix = { … } ou rien (interrupteur), levels = Bas/Moyen/Élevé/Ultra }
-- live : appliqué pendant le glissement ; hard : maximum à ne jamais dépasser ; flip : 0 = le plus fort
local function S(cvar, name, range, tip, more)
	local s = more or {}
	s.cvar, s.name, s.range, s.tip = cvar, name, range, tip
	return s
end
local farclip = S("farclip", L["Distance de vue"], { 185, 10000, 5 }, L["Jusqu'où le décor est dessiné. Coûteux."], { levels = { 400, 800, 2600, 7000 } })
local shadowLevel = S("shadowLevel", L["Qualité des ombres"], { 0, 2, 1 }, L["Finesse générale des ombres. Coûteux."], { levels = { 0, 1, 2, 2 } })
local ssao = S("SSAO", L["Occlusion ambiante"], { 0, 3, 1 }, L["Ombres douces dans les creux et les angles."], { levels = { 0, 1, 3, 3 } })
local water = S("waterDetail", L["Détail de l'eau"], { 0, 2, 1 }, L["Limité à 2 : la valeur 3 ferait planter le jeu à l'entrée des Ruines de Lordaeron."], { hard = 2, levels = { 0, 1, 2, 2 } })
local msaa = S("gxMultisample", L["Anticrénelage (MSAA)"], nil, L["Lisse les bords. Il faut ensuite cliquer sur « Relancer l'affichage »."], { choices = { 1, 2, 4, 8 }, restart = true, levels = { 1, 1, 4, 8 } })
local sharp = S("ResampleSharpness", L["Netteté"], { 0, 2, 0.1 }, L["Renforce les détails de l'image."], { live = true, flip = true })
local contrast = S("Contrast", L["Contraste"], { 0, 100, 1 }, L["Écart entre zones claires et sombres."], { live = true })
local bright = S("Brightness", L["Luminosité"], { 0, 100, 1 }, L["Luminosité de toute l'image."], { live = true })
local zoom = S("cameraDistanceMaxZoomFactor", L["Recul maximal de la caméra"], { 1, 4, 0.1 }, L["Jusqu'où la molette peut reculer la caméra."], { live = true })

local GROUPS = {
	{ name = L["Essentiel"], farclip, shadowLevel, ssao, water, msaa, sharp, contrast, bright, zoom },
	{ name = L["Paysage"], farclip,
		S("horizonfarclip", L["Distance de l'horizon"], { 1000, 5000, 8 }, L["Montagnes et silhouettes au loin."], { levels = { 1304, 1704, 2112, 5000 } }),
		S("detailDoodleDensity", L["Densité des petits décors"], { 0, 100, 1 }, L["Cailloux, fleurs et buissons."], { levels = { 25, 50, 75, 100 } }),
		S("groundEffectDensity", L["Densité de l'herbe"], { 16, 256, 8 }, L["Quantité d'herbe au sol."], { levels = { 32, 96, 256, 256 } }),
		S("groundEffectDist", L["Distance de l'herbe"], { 0, 500, 5 }, L["Jusqu'où l'herbe est visible. Coûteux."], { levels = { 40, 80, 300, 300 } }) },
	{ name = L["Ombres et lumière"], shadowLevel,
		S("shadowSoft", L["Ombres douces"], nil, L["Adoucit le bord des ombres."], { levels = { 0, 0, 1, 1 } }),
		S("shadowTextureSize", L["Finesse des ombres"], nil, L["4096 est très coûteux."], { choices = { 1024, 2048, 4096 }, levels = { 1024, 1024, 2048, 2048 } }),
		ssao,
		S("SSFX", L["Effets d'écran"], nil, L["Active les effets calculés sur l'image."], { levels = { 0, 1, 1, 1 } }),
		S("sunShafts", L["Rayons du soleil"], { 0, 2, 1 }, L["Rais de lumière à travers le décor."], { levels = { 0, 1, 2, 2 } }),
		S("graphicsLightMode", L["Éclairage"], { 0, 3, 1 }, L["Lumières secondaires : torches, sorts, lanternes."], { needs = "IsSecondaryLightingSupported" }),
		S("graphicsComputeEffects", L["Effets de calcul"], { 0, 4, 1 }, L["Brouillard et lumières calculés par la carte graphique."]) },
	{ name = L["Eau, ciel, météo"], water,
		S("skyCloudLod", L["Détail des nuages"], { 0, 3, 1 }, L["Finesse des nuages."], { levels = { 0, 1, 3, 3 } }),
		S("WeatherDensity", L["Intensité de la météo"], { 0, 3, 1 }, L["Quantité de pluie, de neige et de sable."], { levels = { 0, 1, 3, 3 } }),
		S("volumeFog", L["Brouillard en volume"], nil, L["Brume épaisse traversée par la lumière."], { levels = { 0, 0, 1, 1 } }),
		S("volumeFogLevel", L["Qualité du brouillard"], { 0, 3, 1 }, L["Demande le brouillard en volume."], { hard = 3, levels = { 0, 1, 3, 3 } }) },
	{ name = L["Effets"],
		S("ProjectedTextures", L["Marques de sorts au sol"], nil, L["Zones de sorts dessinées au sol. À garder pour les combats."], { levels = { 0, 1, 1, 1 } }),
		S("graphicsSpellDensity", L["Densité des sorts"], { 0, 2, 1 }, L["Effets des sorts des autres joueurs."], { needs = "IsSpellVisualDensitySystemSupported" }),
		S("spellClutter", L["Alléger les effets de sorts"], nil, L["Masque une partie des effets quand il y en a trop."], { levels = { 1, 0, 0, 0 } }),
		S("ffxDeath", L["Écran gris de la mort"], nil, L["Filtre affiché quand tu es un esprit."]),
		S("violenceLevel", L["Sang"], { 0, 5, 1 }, L["Quantité de sang dans les combats."]),
		S("physicsLevel", L["Physique"], { 0, 2, 1 }, L["Capes et objets qui bougent. Prend effet au prochain lancement du jeu."], { levels = { 0, 1, 2, 2 } }) },
	{ name = "Image", msaa, sharp,
		S("ResampleAlwaysSharpen", L["Toujours accentuer la netteté"], nil, L["Applique la netteté même en résolution native."]),
		S("bloomUserMult", L["Halo lumineux"], { 0, 1, 0.2 }, L["Lueur autour des lumières vives."], { live = true }),
		contrast, bright,
		S("Gamma", "Gamma", { 0.3, 2.8, 0.1 }, L["Éclaircit ou assombrit les tons moyens."], { live = true }),
		S("screenshotQuality", L["Qualité des captures d'écran"], { 1, 10, 1 }, L["10 : la meilleure."]) },
	{ name = L["Caméra et souris"], zoom,
		S("cameraZoomSpeed", L["Vitesse du zoom"], { 1, 50, 1 }, L["Vitesse de la molette."], { live = true }),
		S("test_cameraOverShoulder", L["Vue par-dessus l'épaule"], { -4, 4, 0.1 }, L["0 : caméra centrée. Ce réglage coupe l'option « garder le personnage centré »."], { live = true }),
		S("rawMouseEnable", L["Souris directe"], nil, L["Ignore l'accélération de Windows."]),
		S("LowLatencyMode", L["Latence réduite"], { 0, 5, 1 }, L["Reflex demande une carte NVIDIA, XeLL une carte Intel."], { names = { [0] = "Auto", L["Coupé"], L["Intégré"], "Reflex", "Reflex + Boost", "XeLL" } }) },
	{ name = L["Experts"],
		S("terrainLodDist", L["Détail du terrain au loin"], { 50, 1000, 10 }, L["Distance où le relief reste précis."]),
		S("wmoLodDist", L["Détail des bâtiments au loin"], { 50, 1000, 10 }, L["Distance où les bâtiments restent précis."]),
		S("entityLodDist", L["Détail des personnages au loin"], { 1, 50, 1 }, L["Distance où les personnages restent précis."]),
		S("doodadLodScale", L["Détail des objets au loin"], { 0, 200, 5 }, L["Distance où les objets restent précis."]),
		S("lodObjectCullSize", L["Taille des objets masqués"], { 0, 100, 1 }, L["Plus haut : plus de petits objets lointains disparaissent."]),
		S("lodObjectFadeScale", L["Fondu des objets"], { 25, 400, 5 }, L["Distance où les objets s'effacent."]),
		S("horizonStart", L["Début de l'horizon"], { 100, 8000, 50 }, L["Distance où commence le décor simplifié."]),
		S("groundEffectFade", L["Fondu de l'herbe"], { 0, 310, 5 }, L["Distance où l'herbe commence à s'effacer."]),
		S("shadowMode", L["Mode des ombres"], { 0, 4, 1 }, L["Quels objets projettent une ombre."]),
		S("shadowNumCascades", L["Paliers d'ombres"], { 0, 4, 1 }, L["Plus haut : ombres nettes plus loin."]),
		S("reflectionMode", L["Reflets sur l'eau"], { 0, 3, 1 }, L["Ce qui se reflète dans l'eau."]),
		S("rippleDetail", L["Ondulations de l'eau"], { 0, 2, 1 }, L["Vagues autour des personnages."]),
		S("DepthBasedOpacity", L["Bords d'eau adoucis"], nil, L["Transition douce entre l'eau et la rive."]),
		S("particleMTDensity", L["Densité des particules fines"], { 10, 100, 5 }, L["Fumée, poussière et étincelles."]),
		S("particleDensity", L["Densité des particules"], { 10, 100, 5 }, L["Effets de particules en général."]) },
	{ name = L["Écran HDR"],
		S("HDROutput", L["Sortie HDR"], nil, L["Seulement avec un écran HDR. Seule, elle assombrit l'image."]),
		S("useHDRPeakBrightness", L["Régler la luminosité de crête"], nil, L["À activer avec la sortie HDR."]),
		S("HDRPeakBrightness", L["Luminosité de crête"], { 80, 2000, 10 }, L["Le maximum de ton écran, en nits."], { live = true }),
		S("HDRFactor", L["Intensité HDR"], { 0, 10, 0.1 }, L["Demande la luminosité de crête."], { live = true }),
		S("useHDRBrightness", L["Régler la luminosité moyenne"], nil, L["À activer avec la sortie HDR."]),
		S("HDRBrightness", L["Luminosité moyenne"], { 80, 1000, 1 }, L["En nits."], { live = true }) },
}
local PRESETS = { L["Bas"], L["Moyen"], L["Élevé"], "Ultra" }

local all = {} -- [variable] = réglage
for _, group in ipairs(GROUPS) do
	for _, s in ipairs(group) do all[s.cvar] = s end
end

---------------------------------------------------------------- lecture et écriture
local window
local before = {}          -- valeurs à l'ouverture du menu
local delayed = {}         -- écritures refusées en combat
local restart = false      -- l'anticrénelage attend un redémarrage de l'affichage

local function Kept() -- { [variable] = texte } : ce que tu as choisi
	ns.db.graphics = ns.db.graphics or { values = {} }
	return ns.db.graphics
end

local function Exists(s)
	if s.needs and not (C_VideoOptions and C_VideoOptions[s.needs] and C_VideoOptions[s.needs]()) then return false end
	return C_CVar.GetCVar(s.cvar) ~= nil
end

local function Same(a, b)
	return a == b or tonumber(a) ~= nil and tonumber(a) == tonumber(b)
end

local function Number(s)
	return tonumber(C_CVar.GetCVar(s.cvar)) or 0
end

local function IsSwitch(s) return not s.range and not s.choices end

local function Write(s, value)
	if s.hard then value = math.min(tonumber(value) or 0, s.hard) end
	value = tostring(value)
	if Same(C_CVar.GetCVar(s.cvar), value) then return end
	if InCombatLockdown() then
		delayed[s] = value
		return
	end
	-- La vue décalée ne marche pas si le jeu force le personnage au centre.
	if s.cvar == "test_cameraOverShoulder" then
		local kept, centered = Kept(), C_CVar.GetCVar("CameraKeepCharacterCentered")
		if tonumber(value) ~= 0 and centered and centered ~= "0" then
			kept.centered = centered
			C_CVar.SetCVar("CameraKeepCharacterCentered", "0")
		elseif tonumber(value) == 0 and kept.centered then
			C_CVar.SetCVar("CameraKeepCharacterCentered", kept.centered)
			kept.centered = nil
		end
	end
	C_CVar.SetCVar(s.cvar, value)
	if s.restart then restart = true end
end

local function Choose(s, value)
	Write(s, value)
	-- Le moteur peut refuser ou corriger : on retient ce qu'il a vraiment gardé.
	Kept().values[s.cvar] = delayed[s] or C_CVar.GetCVar(s.cvar)
end

local function Apply()
	if not ns.Active(KEY) then return end
	for cvar, value in pairs(Kept().values) do
		local s = all[cvar]
		if s and ns.Opt(KEY, "login") and not s.restart and Exists(s) then Write(s, value) end
	end
	for _, s in pairs(all) do
		if s.hard and Exists(s) and Number(s) > s.hard then Write(s, s.hard) end
	end
end
ns.On("PLAYER_REGEN_ENABLED", function()
	local list = delayed
	delayed = {}
	for s, value in pairs(list) do Write(s, value) end
	if window and window:IsShown() then window.Refresh() end
end)

---------------------------------------------------------------- affichage des valeurs
local function Text(s, value)
	if s.names then return s.names[value] or tostring(value) end
	if s.choices then return s.cvar == "gxMultisample" and (value <= 1 and L["Coupé"] or value .. "x") or tostring(value) end
	local low, high, step = unpack(s.range)
	if s.flip then return (L["%d %%"]):format((high - value) / (high - low) * 100 + 0.5) end
	if step < 1 then return ("%.1f"):format(value) end
	if high - low <= 5 and low == 0 then return ("%d / %d"):format(value, high) end
	return ("%d"):format(value + 0.5)
end

local function Part(s, value)
	if s.choices then
		for i, choice in ipairs(s.choices) do
			if value <= choice then return (i - 1) / (#s.choices - 1) end
		end
		return 1
	end
	local part = (value - s.range[1]) / (s.range[2] - s.range[1])
	return s.flip and 1 - part or part
end

local function FromPart(s, part)
	if s.choices then return s.choices[math.floor(part * (#s.choices - 1) + 0.5) + 1] end
	if s.flip then part = 1 - part end
	local low, high, step = unpack(s.range)
	local value = low + math.floor((high - low) * part / step + 0.5) * step
	value = math.min(high, value)
	-- 0.1 + 0.2 laisserait des décimales parasites dans la configuration du jeu.
	return step < 1 and tonumber(("%.1f"):format(value)) or value
end

---------------------------------------------------------------- fenêtre
local function Reset(s)
	local default = C_CVar.GetCVarDefault(s.cvar)
	if default and default ~= "" then Write(s, default) end
	Kept().values[s.cvar] = nil
end

local function BuildRow(i)
	local row = CreateFrame("Frame", nil, window)
	row:SetSize(INNER, ROW - 4)
	row:SetPoint("TOPLEFT", SIDE + 24, -76 - (i - 1) * ROW)
	row:EnableMouse(true)
	row.name = ns.Text(row, 13)
	row.name:SetPoint("TOPLEFT")
	row.value = ns.Text(row, 13, C.gold, "RIGHT")
	row.value:SetPoint("TOPRIGHT", -30, 0)
	row.slider = ns.Slider(row, INNER - 30, function(part, dropped)
		local s = row.item
		local value = FromPart(s, part)
		row.value:SetText(Text(s, value))
		row.slider.Set(Part(s, value))
		if dropped then
			Choose(s, value)
			window.Refresh()
		elseif s.live and not InCombatLockdown() then
			Write(s, value)
		end
	end)
	row.slider:SetPoint("BOTTOMLEFT", 0, 2)
	row.switch = ns.Check(row, "", function() return row.item and Number(row.item) ~= 0 end, function(on)
		local s = row.item
		-- Certaines variables « activées » valent plus que 1 : on reprend alors la valeur du jeu.
		local default = tonumber(C_CVar.GetCVarDefault(s.cvar)) or 0
		Choose(s, on and (default ~= 0 and default or 1) or 0)
		window.Refresh()
	end)
	row.switch:SetPoint("LEFT", 0, 0)
	row.switch:SetSize(INNER - 34, 28)
	row.back = ns.Button(row, "X", 20, function()
		Reset(row.item)
		window.Refresh()
	end)
	row.back:SetSize(20, 20)
	row.back:SetPoint("RIGHT")
	local function Tip(self)
		local s = row.item
		if not s then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(s.name)
		GameTooltip:AddLine(s.tip, 1, 1, 1, true)
		if Kept().values[s.cvar] then GameTooltip:AddLine(L["Réglé par toi. La croix remet la valeur du jeu."], 0.35, 0.85, 0.45, true) end
		GameTooltip:AddLine(s.cvar, 0.5, 0.5, 0.5)
		GameTooltip:Show()
	end
	for _, f in ipairs({ row, row.slider, row.switch }) do
		f:HookScript("OnEnter", Tip)
		f:HookScript("OnLeave", function() GameTooltip:Hide() end)
	end
	return row
end

local function Snapshot()
	wipe(before)
	for cvar, s in pairs(all) do
		if Exists(s) then before[cvar] = { value = C_CVar.GetCVar(cvar), kept = Kept().values[cvar] } end
	end
end

-- Image et icône de chaque rubrique, dans l'ordre de GROUPS.
local LOOKS = {
	{ "windows", "INV_Misc_Spyglass_02" }, { "path", "INV_Misc_Flower_02" }, { "books", "Spell_Shadow_Twilight" },
	{ "fishing", "Spell_Nature_CallStorm" }, { "molten", "Spell_Holy_MagicalSentry" }, { "graphics", "INV_Misc_Gem_Diamond_01" },
	{ "minimap", "Ability_Hunter_EagleEye" }, { "diagnostic", "INV_Misc_Gear_01" }, { "newquests", "INV_Misc_Note_01" },
}

local function Build()
	window = CreateFrame("Frame", "PixelHubGraphicsFrame", UIParent)
	window:Hide()
	window:SetSize(WIDTH, 76 + ROWS * ROW + 98)
	window:SetFrameStrata("HIGH")
	window:SetToplevel(true)
	ns.Movable(window, "graphics", "RIGHT", -40, 0)
	ns.Skin(window, true, 0.92)
	table.insert(UISpecialFrames, "PixelHubGraphicsFrame")
	local title = ns.Title(window, 24, nil, "CENTER")
	title:SetPoint("TOP", 0, -18)
	title:SetText(L["Graphismes"])
	ns.Cover(window, "graphics", 52)
	ns.Emblem(window, 38):SetPoint("TOPRIGHT", -56, -12)
	window.fps = ns.Text(window, 14, C.gold)
	window.fps:SetPoint("TOPLEFT", 22, -24)
	ns.Button(window, "X", 28, function() window:Hide() end):SetPoint("TOPRIGHT", -16, -16)

	window.group, window.offset, window.rows, window.tabs = GROUPS[1], 0, {}, {}
	for i, group in ipairs(GROUPS) do
		local look = LOOKS[i] or LOOKS[1]
		local tab = ns.PictureTab(window, SIDE - 6, 32, look[1], look[2], group.name, function()
			window.group, window.offset = group, 0
			window.Refresh()
		end)
		tab:SetPoint("TOPLEFT", 14, -76 - (i - 1) * 37)
		window.tabs[i] = tab
	end
	for i = 1, ROWS do window.rows[i] = BuildRow(i) end

	window.hint = ns.Text(window, 11, C.dim, "RIGHT")
	window.hint:SetPoint("BOTTOMRIGHT", -24, 92)
	ns.Rule(window, WIDTH - 40):SetPoint("BOTTOM", 0, 86)
	local label = ns.Text(window, 13, C.dim)
	label:SetPoint("BOTTOMLEFT", 20, 56)
	label:SetText(L["Préréglages"])
	for i, name in ipairs(PRESETS) do
		ns.Button(window, name, 90, function()
			for _, s in pairs(all) do
				if s.levels and Exists(s) then Choose(s, s.levels[i]) end
			end
			ns.Print((L["préréglage « %s » appliqué. « Annuler » remet tes valeurs."]):format(name))
			window.Refresh()
		end):SetPoint("BOTTOMLEFT", 110 + (i - 1) * 98, 48)
	end
	ns.Button(window, L["Annuler"], 110, function()
		for cvar, old in pairs(before) do
			Write(all[cvar], old.value)
			Kept().values[cvar] = old.kept
		end
		ns.Print(L["valeurs d'avant l'ouverture du menu remises."])
		window.Refresh()
	end):SetPoint("BOTTOMLEFT", 20, 14)
	ns.Button(window, L["Tout aux valeurs du jeu"], 200, function()
		for cvar in pairs(CopyTable(Kept().values)) do
			if all[cvar] then Reset(all[cvar]) end
		end
		window.Refresh()
	end):SetPoint("BOTTOMLEFT", 138, 14)
	window.restart = ns.Button(window, L["Relancer l'affichage"], 180, function()
		if InCombatLockdown() then return ns.Print(L["impossible en combat."]) end
		restart = false
		ConsoleExec("gxRestart")
		window.Refresh()
	end)
	window.restart:SetPoint("BOTTOMRIGHT", -20, 14)

	function window.Refresh()
		local shown = {}
		for _, s in ipairs(window.group) do
			if Exists(s) then table.insert(shown, s) end
		end
		local most = math.max(0, #shown - ROWS)
		window.offset = math.max(0, math.min(window.offset, most))
		window.hint:SetText(most > 0 and L["Molette pour voir la suite"] or "")
		for i, tab in ipairs(window.tabs) do
			tab.On(GROUPS[i] == window.group)
		end
		for i, row in ipairs(window.rows) do
			local s = shown[window.offset + i]
			row.item = s
			row:SetShown(s ~= nil)
			if s then
				local switch, mine = IsSwitch(s), Kept().values[s.cvar] ~= nil
				row.switch:SetShown(switch)
				row.slider:SetShown(not switch)
				row.name:SetShown(not switch)
				row.value:SetShown(not switch)
				row.back:SetShown(mine)
				if switch then
					row.switch.Label(s.name)
					row.switch.Update()
				else
					local value = Number(s)
					row.name:SetText(s.name)
					row.value:SetText(Text(s, value))
					row.slider.Set(Part(s, value))
				end
			end
		end
		window.restart:SetShown(restart)
	end
	window:EnableMouseWheel(true)
	window:SetScript("OnMouseWheel", function(_, delta)
		window.offset = window.offset - delta
		window.Refresh()
	end)
	window:SetScript("OnShow", function()
		Snapshot()
		window.Refresh()
	end)
	local clock = 1
	window:SetScript("OnUpdate", function(_, elapsed)
		clock = clock + elapsed
		if clock < 0.5 then return end
		clock = 0
		window.fps:SetText(("%d FPS"):format(GetFramerate()))
	end)
end

function ns.GraphicsCommand()
	if not ns.Active(KEY) then return ns.Print(L["le module Graphismes n'est pas actif."]) end
	if not window then Build() end
	window:SetShown(not window:IsShown())
end

---------------------------------------------------------------- reprise de Panorama
ns.On("PLAYER_LOGIN", function()
	local kept, old = Kept(), PanoramaDB
	if kept.imported or type(old) ~= "table" or type(old.values) ~= "table" then return end
	kept.imported = true
	local count = 0
	for cvar in pairs(type(old.touched) == "table" and old.touched or {}) do
		local s, value = all[cvar], old.values[cvar]
		if type(value) == "boolean" then value = value and 1 or 0 end
		if s and type(value) == "number" and kept.values[cvar] == nil then
			kept.values[cvar] = tostring(s.hard and math.min(value, s.hard) or value)
			count = count + 1
		end
	end
	ns.Print((L["%d réglages de Panorama repris."]):format(count))
end)

ns.NewModule({
	key = KEY,
	icon = "INV_Misc_Eye_01",
	art = "shaman-elemental",
	group = L["Affichage"],
	name = L["Graphismes"],
	desc = L["Distance de vue, ombres, eau, caméra... dans un menu maison avec tes images par seconde en direct. |cffffd15c/ph image|r l'ouvre."],
	default = true,
	conflicts = { "panorama" },
	options = { { key = "login", name = L["Remettre mes réglages à chaque connexion"], default = true } },
	Enable = function() C_Timer.After(1, Apply) end,
	Disable = function() if window then window:Hide() end end,
	BuildPage = function(page, anchor, width)
		local open = ns.Button(page, L["Ouvrir le menu Graphismes"], 230, ns.GraphicsCommand)
		open:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -12)
		local note = ns.Text(page, 13, C.dim)
		note:SetPoint("TOPLEFT", open, "BOTTOMLEFT", 0, -14)
		note:SetWidth(width)
		note:SetText(L["Déplace la fenêtre pour voir l'effet pendant que tu règles. Tes choix passent avant ceux du menu Graphismes du jeu à la connexion suivante."])
	end,
})
