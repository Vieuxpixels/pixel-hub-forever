-- Journal d'erreurs : montre ce que !PixelHub_Errors a relevé (dossier à part, chargé avant tous les addons).
local _, ns = ...
local L = ns.L
local C = ns.C
local KEY = "errors"
local LINES, LINE = 8, 38
local panel, reader
local everything = false -- false : cette session seulement
local told = 0

local function List()
	local list, db = {}, PixelHubErrorsDB
	for i = db and #db.errors or 0, 1, -1 do -- la plus récente d'abord
		local e = db.errors[i]
		if everything or e.session == db.session then table.insert(list, e) end
	end
	return list
end

-- « Interface/AddOns/X/Fichier.lua:12: texte » devient « Fichier.lua:12: texte ».
local function Short(message)
	return (message:gsub("^%.*[^:\n]*[/\\]([^/\\:]+:%d+:)", "%1"):gsub("\n.*", ""))
end

local function Full(e)
	local parts = { ("%s   x%d   %s"):format(e.addon or L["Addon inconnu"], e.count, date(L["%d/%m %H:%M"], e.time)), "", e.message }
	if e.stack then table.insert(parts, L["\nPile d'appels :\n"] .. e.stack) end
	if e.locals then table.insert(parts, L["\nVariables :\n"] .. e.locals) end
	return (table.concat(parts, "\n"):gsub("|", "||"))
end

---------------------------------------------------------------- texte à copier
local function Read(title, text)
	if not reader then
		reader = CreateFrame("Frame", "PixelHubErrorReader", UIParent)
		reader:Hide()
		reader:SetSize(620, 460)
		reader:SetFrameStrata("DIALOG")
		ns.Movable(reader, "errors", "CENTER", 0, 0)
		ns.Skin(reader, true)
		table.insert(UISpecialFrames, "PixelHubErrorReader")
		ns.Cover(reader, "errors", 40)
		ns.Icon(reader, 26, "INV_Misc_Bomb_04"):SetPoint("TOPLEFT", 16, -12)
		reader.title = ns.Title(reader, 18)
		reader.title:SetPoint("TOPLEFT", 52, -16)
		ns.Button(reader, "X", 26, function() reader:Hide() end):SetPoint("TOPRIGHT", -14, -14)
		local hint = ns.Text(reader, 12, C.dim)
		hint:SetPoint("BOTTOMLEFT", 20, 16)
		hint:SetText(L["Tout est sélectionné : Ctrl+C pour copier. Molette pour défiler."])
		local scroll = CreateFrame("ScrollFrame", nil, reader)
		scroll:SetPoint("TOPLEFT", 20, -50)
		scroll:SetPoint("BOTTOMRIGHT", -20, 40)
		local box = CreateFrame("EditBox", nil, scroll)
		box:SetMultiLine(true)
		box:SetAutoFocus(false)
		box:SetFont(STANDARD_TEXT_FONT, 12, "")
		box:SetTextColor(unpack(C.text))
		box:SetWidth(580)
		scroll:SetScrollChild(box)
		scroll:EnableMouseWheel(true)
		scroll:SetScript("OnMouseWheel", function(self, delta)
			self:SetVerticalScroll(math.max(0, math.min(self:GetVerticalScrollRange(), self:GetVerticalScroll() - delta * 40)))
		end)
		box:SetScript("OnEscapePressed", function() reader:Hide() end)
		reader.scroll, reader.box = scroll, box
	end
	reader.title:SetText(title)
	reader.box:SetText(text)
	reader:Show()
	reader.scroll:SetVerticalScroll(0)
	reader.box:SetFocus()
	reader.box:HighlightText()
end

---------------------------------------------------------------- page du hub
local function Build(page, anchor, width)
	panel = CreateFrame("Frame", nil, page)
	panel:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -10)
	panel:SetSize(width, 34 + LINES * LINE)
	panel.offset, panel.rows = 0, {}
	panel.scope = ns.Button(panel, "", 150, function()
		everything, panel.offset = not everything, 0
		panel.Refresh()
	end)
	panel.scope:SetPoint("TOPLEFT")
	local copy = ns.Button(panel, L["Tout copier"], 120, function()
		local texts = {}
		for _, e in ipairs(List()) do table.insert(texts, Full(e)) end
		Read(L["Journal d'erreurs"], #texts > 0 and table.concat(texts, "\n\n----------------------------------------\n\n") or L["Aucune erreur."])
	end)
	copy:SetPoint("LEFT", panel.scope, "RIGHT", 10, 0)
	local clear = ns.Button(panel, L["Effacer"], 100, function()
		if PixelHubErrorsDB then wipe(PixelHubErrorsDB.errors) end
		panel.offset = 0
		panel.Refresh()
	end)
	clear:SetPoint("LEFT", copy, "RIGHT", 10, 0)
	panel.empty = ns.Text(panel, 13, C.good)
	panel.empty:SetPoint("TOPLEFT", 0, -44)
	panel.empty:SetWidth(width)

	for i = 1, LINES do
		local row = CreateFrame("Button", nil, panel)
		row:SetSize(width, LINE - 4)
		row:SetPoint("TOPLEFT", 0, -38 - (i - 1) * LINE)
		local back = row:CreateTexture(nil, "BACKGROUND")
		back:SetAllPoints()
		back:SetColorTexture(0, 0, 0, 0.35)
		local hover = row:CreateTexture(nil, "HIGHLIGHT")
		hover:SetAllPoints()
		hover:SetColorTexture(1, 1, 1, 0.07)
		row.addon = ns.Text(row, 13, C.gold)
		row.addon:SetPoint("TOPLEFT", 8, -4)
		row.when = ns.Text(row, 11, C.dim, "RIGHT")
		row.when:SetPoint("TOPRIGHT", -8, -5)
		row.message = ns.Text(row, 11, C.text)
		row.message:SetPoint("BOTTOMLEFT", 8, 4)
		row.message:SetWidth(width - 16)
		row.message:SetWordWrap(false)
		row:SetScript("OnClick", function(self) Read(self.error.addon or L["Addon inconnu"], Full(self.error)) end)
		panel.rows[i] = row
	end

	function panel.Refresh()
		local list = List()
		panel.offset = math.max(0, math.min(panel.offset, #list - LINES))
		panel.scope.Label(everything and L["Toutes"] or L["Cette session"])
		panel.empty:SetText(#list > 0 and "" or not PixelHubErrors and L["Le dossier !PixelHub_Errors manque ou est désactivé."]
			or everything and L["Aucune erreur enregistrée."] or L["Aucune erreur depuis le dernier chargement."])
		for i, row in ipairs(panel.rows) do
			local e = list[panel.offset + i]
			row.error = e
			row:SetShown(e ~= nil)
			if e then
				row.addon:SetText(e.addon or L["Addon inconnu"])
				row.when:SetText(("x%d   %s"):format(e.count, date(L["%d/%m %H:%M"], e.time)))
				row.message:SetText((Short(e.message):gsub("|", "||")))
			end
		end
	end
	panel:EnableMouseWheel(true)
	panel:SetScript("OnMouseWheel", function(_, delta)
		panel.offset = panel.offset - delta
		panel.Refresh()
	end)
	panel:SetScript("OnShow", panel.Refresh)
	panel.Refresh()
end

---------------------------------------------------------------- nouvelles erreurs
local function Tell(e)
	-- Cinq lignes par session au plus : au-delà, le chat deviendrait illisible.
	if not ns.Opt(KEY, "notify") or told >= 5 then return end
	told = told + 1
	ns.Print((L["erreur de |cffff8c4d%s|r. Détails : |cffffd100/ph erreurs|r%s"]):format(e.addon or L["un addon"],
		told == 5 and L[" (les suivantes seront notées sans message)"] or ""))
end

local function Changed(e, new)
	if new then
		-- Le gestionnaire d'erreurs tourne en plein milieu du code fautif : on attend l'image suivante.
		C_Timer.After(0, function() if ns.Active(KEY) then Tell(e) end end)
	end
	if panel and panel:IsVisible() then C_Timer.After(0, panel.Refresh) end
end

ns.On("ADDON_ACTION_FORBIDDEN", function()
	if ns.Active(KEY) and ns.Opt(KEY, "popup") then
		C_Timer.After(0, function() StaticPopup_Hide("ADDON_ACTION_FORBIDDEN") end)
	end
end)

ns.NewModule({
	key = KEY,
	icon = "INV_Misc_Bomb_05",
	art = "warlock-demonology",
	group = L["Outils"],
	name = L["Journal d'erreurs"],
	desc = L["Note les erreurs de tous tes addons, avec le nom du fautif. Clique sur une ligne pour la lire et la copier."],
	default = true,
	conflicts = { "buggrabber" },
	options = {
		{ key = "notify", name = L["Me prévenir dans le chat"], default = true },
		{ key = "popup", name = L["Masquer la fenêtre « action bloquée » du jeu"], default = false },
	},
	Enable = function()
		if not PixelHubErrors then return end
		PixelHubErrorsDB.off = nil
		PixelHubErrors.Changed = Changed
		-- Erreurs survenues pendant le chargement, avant que ce module existe.
		for _, e in ipairs(PixelHubErrorsDB.errors) do
			if e.session == PixelHubErrorsDB.session and e.addon ~= nil then Tell(e) end
		end
	end,
	Disable = function()
		if not PixelHubErrors then return end
		PixelHubErrorsDB.off = true
		PixelHubErrors.Changed = nil
	end,
	BuildPage = Build,
})
