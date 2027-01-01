-- Pixel-Hub : noyau (événements, réglages, gestion des modules)
local ADDON, ns = ...
local L = ns.L

ns.modules, ns.byKey = {}, {}
ns.version = "0.36.10"
ns.author = "Vieuxpixels"
ns.home = "https://github.com/Vieuxpixels/pixel-hub-forever"
ns.born, ns.updated = "2026-12-22", "2027-01-01" -- première version, et date de celle-ci (page À propos) : à changer à chaque version

-- « 2026-12-23 » s'écrit 23/12/2026 en français ; ailleurs on garde la forme internationale, sans ambiguïté.
function ns.Date(iso)
	return ns.french and iso:gsub("(%d+)-(%d+)-(%d+)", "%3/%2/%1") or iso
end

function ns.Print(...)
	print(L["|cffffd100Pixel-Hub|r :"], ...)
end

-- Le client Forever peut fournir des valeurs « secrètes », illisibles par un addon.
function ns.Readable(value)
	if canaccessvalue and not canaccessvalue(value) then return nil end
	return value
end

---------------------------------------------------------------- événements
local handlers = {}
local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, ...)
	for _, fn in ipairs(handlers[event]) do fn(...) end
end)

function ns.On(event, fn)
	if not handlers[event] then
		handlers[event] = {}
		events:RegisterEvent(event)
	end
	table.insert(handlers[event], fn)
end

---------------------------------------------------------------- modules
-- m = { key, name, icon, art, group, desc, default, conflicts, options, Enable, Disable }
function ns.NewModule(m)
	table.insert(ns.modules, m)
	ns.byKey[m.key] = m
	return m
end

function ns.Active(key)
	return ns.byKey[key].running == true
end

function ns.Opt(key, option)
	return ns.db.modules[key][option]
end

function ns.Refresh(m)
	local want = ns.db.modules[m.key].enabled and not m.conflict
	if want and not m.running then
		m.running = true
		if m.Enable then m.Enable() end
	elseif not want and m.running then
		m.running = false
		if m.Disable then m.Disable() end
	end
end

function ns.SetEnabled(m, enabled)
	ns.db.modules[m.key].enabled = enabled
	ns.Refresh(m)
end

local function Clean(text)
	return (text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):lower():gsub("[%s%-_']", "")
end

-- Un module se met en pause si un autre addon actif fait déjà le même travail.
local function FindConflicts()
	for i = 1, C_AddOns.GetNumAddOns() do
		local name, title = C_AddOns.GetAddOnInfo(i)
		if name ~= ADDON and C_AddOns.IsAddOnLoaded(i) then
			local folder, label = Clean(name), Clean(title)
			for _, m in ipairs(ns.modules) do
				for _, needle in ipairs(m.conflicts or {}) do
					-- « =nom » : le nom exact du dossier, pour les noms trop courants.
					local exact = needle:match("^=(.+)")
					if exact and folder == exact or not exact and (folder:find(needle, 1, true) or label:find(needle, 1, true)) then
						m.conflict = name
					end
				end
			end
		end
	end
end

local function LoadSettings()
	PixelHubDB = type(PixelHubDB) == "table" and PixelHubDB or {}
	local db = PixelHubDB
	db.modules = db.modules or {}
	db.positions = db.positions or {}
	db.windows = db.windows or {}
	for _, m in ipairs(ns.modules) do
		local s = db.modules[m.key] or {}
		db.modules[m.key] = s
		if s.enabled == nil then s.enabled = m.default end
		for _, o in ipairs(m.options or {}) do
			if s[o.key] == nil then s[o.key] = o.default end
		end
	end
	ns.db = db
	-- v0.19 : les sons sont réunis dans la page « Sons » ; on reprend les choix faits avant.
	if not db.tunes then
		db.tunes = {}
		for _, key in ipairs({ "gear", "loot" }) do
			local s = db.modules[key] or {}
			for _, t in ipairs(ns.TUNES) do if s.tune == t[2] then db.tunes[key] = t[1] end end
			if s.sound == false then db.tunes[key] = "none" end
			s.tune, s.sound = nil, nil
		end
	end
	-- v0.14 : le thème de faction devient celui de départ, une seule fois.
	if not db.factionTheme then db.factionTheme, db.theme = true, "faction" end
	ns.SetTheme(db.theme or "faction")
end

ns.On("PLAYER_LOGIN", function()
	LoadSettings()
	FindConflicts()
	for _, m in ipairs(ns.modules) do ns.Refresh(m) end
	ns.Print("v" .. ns.version .. L[" chargé. Tape |cffffd100/ph|r pour ouvrir le hub."])
end)

---------------------------------------------------------------- commandes
SLASH_PIXELHUB1, SLASH_PIXELHUB2 = "/ph", "/pixelhub"
-- Les commandes marchent dans les deux langues.
local ENGLISH = { usage = "conso", buttons = "boutons", fishing = "peche", herbarium = "album", sort = "tri", crafts = "metiers", professions = "metiers", bags = "tri", books = "livres", book = "livres", loot = "butin", report = "bilan", items = "objets", item = "objets",
	gear = "stuff", errors = "erreurs", graphics = "image", find = "trouver", ah = "hv", look = "habit", about = "apropos" }
SlashCmdList.PIXELHUB = function(msg)
	local raw = strtrim(msg or ""):gsub("^%a+", function(word) return ENGLISH[word:lower()] end)
	msg = raw:lower()
	if msg == "rec" then
		ns.StartRecording()
	elseif msg == "conso" then
		ns.Usage()
	elseif msg == "boutons" then
		ns.ListButtons()
	elseif msg == "peche" or msg == "pêche" then
		ns.FishingCommand()
	elseif msg == "livres" or msg == "livre" then
		ns.BooksCommand()
	elseif msg == "tri" or msg == "sacs" then
		ns.SortCommand()
	elseif msg == "metiers" or msg == "métiers" or msg == "metier" then
		ns.CraftsCommand()
	elseif msg == "talents" or msg == "talent" then
		ns.TalentsCommand()
	elseif msg == "secrets" or msg == "secret" then
		ns.SecretsCommand()
	elseif msg == "album" or msg == "herbier" then
		ns.AlbumCommand()
	elseif msg:match("^butin") then
		ns.LootCommand(msg:sub(6))
	elseif msg:match("^bilan") then
		ns.ReportCommand(msg:sub(6))
	elseif msg == "jcj" or msg == "pvp" or msg == "bg" then
		ns.ReportCommand("pvp")
	elseif msg == "objets" or msg == "objet" then
		ns.UpgradesCommand()
	elseif msg == "stuff" or msg == "equipement" or msg == "équipement" then
		ns.GearCommand()
	elseif msg == "erreurs" then
		ns.ShowModule("errors")
	elseif msg == "image" then
		ns.GraphicsCommand()
	elseif msg:match("^point") then
		ns.PointCommand(raw:sub(6))
	elseif msg:match("^trouver") or msg:match("^ressource") then
		ns.ResourcesCommand(raw:match("^%S+%s*(.*)$"))
	elseif msg == "hv" or msg:match("^hv ") then
		ns.AuctionCommand(raw:sub(3))
	elseif msg == "apropos" or msg == "à propos" or msg == "propos" then
		ns.ShowAbout()
	elseif msg == "habit alliance" or msg == "habit horde" then
		-- Relu puis effacé par UI.lua au chargement : le rechargement suivant revient à la vraie faction.
		PixelHubDB.look = msg == "habit alliance" and "Alliance" or "Horde"
		ReloadUI()
	elseif msg == "reset" then
		wipe(ns.db.positions)
		wipe(ns.db.windows)
		ns.Print(L["positions remises à zéro. Tape /reload pour finir."])
	else
		ns.ToggleHub()
	end
end

function PixelHub_OnCompartmentClick()
	ns.ToggleHub()
end
