-- Diagnostic : mesure image par image le temps consommé par chaque addon.
local _, ns = ...
local L = ns.L

---------------------------------------------------------------- loupe
-- Loupe : chronomètre les fonctions internes d'un addon pendant une mesure de /ph rec.
-- Les fonctions sont enveloppées au début de la mesure et remises à leur place à la fin.
local clock = debugprofilestop

-- Tables globales des addons à examiner, si elles existent.
local TARGETS = { "VoiceOver", "Spoken", "SpokenEnv" }
local SKIP = { _G = true, PreviousEnvironment = true, Libs = true }

local wrapped, stats, stack = {}, {}, {}

local function Leave(stat, began, ...)
	local spent = clock() - began
	local depth = #stack
	local children = stack[depth] or 0
	stack[depth] = nil
	if depth > 1 then stack[depth - 1] = stack[depth - 1] + spent end
	stat.calls, stat.total, stat.own = stat.calls + 1, stat.total + spent, stat.own + spent - children
	if spent > stat.worst then stat.worst = spent end
	return ...
end

local function Wrap(owner, key, fn, label)
	local stat = { name = label, calls = 0, total = 0, own = 0, worst = 0 }
	table.insert(stats, stat)
	local new = function(...)
		stack[#stack + 1] = 0
		return Leave(stat, clock(), fn(...))
	end
	table.insert(wrapped, { owner = owner, key = key, old = fn, new = new })
	rawset(owner, key, new)
end

local function WrapTable(owner, label, seen, depth)
	if seen[owner] then return end
	seen[owner] = true
	local functions, tables = {}, {}
	for key, value in pairs(owner) do
		if type(key) == "string" and not SKIP[key] then
			if type(value) == "function" then functions[key] = value
			elseif type(value) == "table" and depth > 0 then tables[key] = value end
		end
	end
	for key, fn in pairs(functions) do Wrap(owner, key, fn, label .. "." .. key) end
	for key, inner in pairs(tables) do WrapTable(inner, label .. "." .. key, seen, depth - 1) end
end

function ns.LoupeStart()
	wrapped, stats, stack = {}, {}, {}
	local seen = { [_G] = true }
	for _, name in ipairs(TARGETS) do
		local target = rawget(_G, name)
		if type(target) == "table" then WrapTable(target, name, seen, 1) end
	end
end

-- Une erreur dans une fonction chronométrée laisserait la pile déséquilibrée.
function ns.LoupeFrame()
	if stack[1] then stack = {} end
end

function ns.LoupeStop()
	for _, w in ipairs(wrapped) do
		if rawget(w.owner, w.key) == w.new then rawset(w.owner, w.key, w.old) end
	end
	wrapped = {}
	table.sort(stats, function(a, b) return a.own > b.own end)
	local lines = {}
	for i = 1, math.min(30, #stats) do
		local s = stats[i]
		if s.calls > 0 then
			lines[i] = (L["%s : %.0f ms propres, %.0f ms en tout, %d appels, pire %.0f ms"]):format(s.name, s.own, s.total, s.calls, s.worst)
		end
	end
	stats = {}
	return lines
end

---------------------------------------------------------------- mesure
local DURATION, LINES = 20, 8
local SPIKE, MAX_SPIKES = 0.04, 25 -- une image de plus de 40 ms est notée en détail

local recorder = CreateFrame("Frame")
recorder:Hide()
local run, summary, countdown
local lines = {}

local function Report()
	if not summary then return end
	if not run or not run.done then
		summary:SetText(L["Clique sur Enregistrer, puis refais ce qui ralentit (parler au garde, ouvrir la carte)."])
		return
	end
	table.sort(run.list, function(a, b) return a.peak > b.peak end)
	local verdict
	if run.worst < 0.05 then
		verdict = L["Aucun ralentissement net pendant la mesure."]
	elseif run.worstAddons / (run.worst * 1000) >= 0.5 then
		verdict = L["Pendant le pire blocage, les addons sont en cause : regarde le premier de la liste."]
	else
		verdict = L["Pendant le pire blocage, les addons pèsent peu : plutôt le jeu, le disque ou les graphismes."]
	end
	summary:SetText((L["Pire image : |cffffd15c%d ms|r, dont %d ms d'addons. Moyenne : %d FPS.\n%s"]):format(
		run.worst * 1000, run.worstAddons, run.frames / run.time, verdict))
	for i, line in ipairs(lines) do
		local r = run.list[i]
		line.name:SetText(r and r.peak >= 0.05 and r.name or "")
		line.value:SetText(r and r.peak >= 0.05 and ("%.1f ms   (%.0f)"):format(r.peak, r.total) or "")
	end
end

-- Les trois addons les plus lourds de l'image en cours.
local function Heaviest()
	local top = {}
	for _, r in ipairs(run.list) do
		if r.now >= 1 then table.insert(top, r) end
	end
	table.sort(top, function(a, b) return a.now > b.now end)
	local names = {}
	for i = 1, math.min(3, #top) do names[i] = ("%s %.1f"):format(top[i].name, top[i].now) end
	return table.concat(names, ", ")
end

-- Ce qui se passe pendant la mesure, pour relier un blocage à une action.
local function Mark(what)
	if run and not run.done then table.insert(run.marks, ("%.2f s : %s"):format(run.time, what)) end
end
for event, what in pairs({
	GOSSIP_SHOW = L["dialogue ouvert"], GOSSIP_CLOSED = L["dialogue fermé"], QUEST_DETAIL = L["quête proposée"],
	DYNAMIC_GOSSIP_POI_UPDATED = L["repère donné par le garde"], USER_WAYPOINT_UPDATED = L["repère de carte"],
	SUPER_TRACKING_CHANGED = L["suivi changé"], PLAYER_REGEN_DISABLED = L["début de combat"],
}) do
	ns.On(event, function() Mark(what) end)
end

-- Garde la dernière mesure dans les réglages : elle est écrite sur le disque au prochain /reload.
local function Save()
	table.sort(run.list, function(a, b) return a.peak > b.peak end)
	local addons = {}
	for i = 1, math.min(20, #run.list) do
		local r = run.list[i]
		addons[i] = (L["%s : pic %.1f ms, total %.0f ms"]):format(r.name, r.peak, r.total)
	end
	ns.db.lastRecording = {
		date = date("%Y-%m-%d %H:%M:%S"),
		zone = GetZoneText(),
		fps = math.floor(run.frames / run.time + 0.5),
		worst = (L["%.0f ms, dont %.0f ms d'addons"]):format(run.worst * 1000, run.worstAddons),
		addons = addons, spikes = run.spikes, marks = run.marks, functions = ns.LoupeStop(),
	}
end

recorder:SetScript("OnUpdate", function(self, elapsed)
	-- La première image sert d'amorce : elle ne correspond pas encore à la mesure.
	if run.skip then run.skip = false return end
	local metric = Enum.AddOnProfilerMetric.LastTime
	run.frames, run.time = run.frames + 1, run.time + elapsed
	local all = 0
	for _, r in ipairs(run.list) do
		local ms = C_AddOnProfiler.GetAddOnMetric(r.name, metric)
		all = all + ms
		r.now, r.total = ms, r.total + ms
		if ms > r.peak then r.peak = ms end
	end
	-- Le jeu compte parfois le travail d'un addon une image avant ou après le blocage qu'il cause :
	-- on compare donc avec les deux voisines.
	local now = { all = all, heavy = all >= 5 and Heaviest() or "" }
	local before = run.before or now
	if run.pending then
		local p = run.pending
		run.pending = nil
		if now.all > p.guilty.all then p.guilty = now end
		local ms = math.min(p.guilty.all, p.elapsed * 1000)
		if p.elapsed >= run.worst then run.worst, run.worstAddons = p.elapsed, ms end
		if #run.spikes < MAX_SPIKES then
			table.insert(run.spikes, ("%.2f s : %.0f ms, addons %.0f ms (%s)"):format(p.time, p.elapsed * 1000, ms, p.guilty.heavy))
		end
	end
	if elapsed >= SPIKE then
		run.pending = { time = run.time, elapsed = elapsed, guilty = before.all > now.all and before or now }
	elseif elapsed > run.worst then
		run.worst, run.worstAddons = elapsed, math.min(math.max(all, before.all), elapsed * 1000)
	end
	run.before = now
	ns.LoupeFrame()
	local map = WorldMapFrame and WorldMapFrame:IsShown() or false
	if map ~= run.map then
		run.map = map
		Mark(map and L["carte ouverte"] or L["carte fermée"])
	end
	local left = DURATION - run.time
	if countdown then countdown:SetText(left > 0 and (L["Mesure : %d s"]):format(math.ceil(left)) or "") end
	if left <= 0 then
		self:Hide()
		Save()
		run.done = true
		ns.Print(L["mesure terminée et enregistrée. Tape /reload pour l'écrire sur le disque."])
		ns.ShowModule("diagnostic")
		Report()
	end
end)

function ns.StartRecording()
	if not ns.Active("diagnostic") then
		ns.Print(L["active d'abord le module Diagnostic."])
		return
	end
	if not (C_AddOnProfiler and C_AddOnProfiler.IsEnabled()) then
		ns.Print(L["la mesure des addons est désactivée par le jeu."])
		return
	end
	run = { list = {}, frames = 0, time = 0, worst = 0, worstAddons = 0, skip = true,
		spikes = {}, marks = {}, map = WorldMapFrame and WorldMapFrame:IsShown() or false }
	for i = 1, C_AddOns.GetNumAddOns() do
		if C_AddOns.IsAddOnLoaded(i) then
			table.insert(run.list, { name = (C_AddOns.GetAddOnInfo(i)), peak = 0, total = 0, now = 0 })
		end
	end
	if recorder:IsShown() then ns.LoupeStop() end -- mesure relancée avant la fin
	if PixelHubFrame then PixelHubFrame:Hide() end
	ns.Print((L["mesure lancée pour %d secondes : va parler au PNJ."]):format(DURATION))
	ns.LoupeStart()
	recorder:Show()
end

---------------------------------------------------------------- consommation
-- /ph conso : mémoire et temps de calcul de Pixel-Hub, comparés à ceux des autres addons.
local function Size(kb) return kb >= 1024 and ns.Decimal((L["%.1f Mo"]):format(kb / 1024)) or (L["%d Ko"]):format(kb) end
local function Ms(ms) return ns.Decimal(("%.2f ms"):format(ms)) end

function ns.Usage()
	UpdateAddOnMemoryUsage()
	local timed = C_AddOnProfiler and C_AddOnProfiler.IsEnabled()
	local E = Enum.AddOnProfilerMetric
	local function Metric(name, metric) return timed and C_AddOnProfiler.GetAddOnMetric(name, metric) or 0 end
	local mine, all, list = { memory = 0, now = 0, average = 0, peak = 0, parts = {} }, { memory = 0, now = 0 }, {}
	for i = 1, C_AddOns.GetNumAddOns() do
		if C_AddOns.IsAddOnLoaded(i) then
			local name = C_AddOns.GetAddOnInfo(i)
			local e = { name = name, memory = GetAddOnMemoryUsage(name) or 0, now = Metric(name, E.RecentAverageTime), average = Metric(name, E.SessionAverageTime), peak = Metric(name, E.PeakTime) }
			all.memory, all.now = all.memory + e.memory, all.now + e.now
			if name:find("PixelHub", 1, true) then
				mine.memory, mine.now, mine.average, mine.peak = mine.memory + e.memory, mine.now + e.now, mine.average + e.average, math.max(mine.peak, e.peak)
				table.insert(mine.parts, name .. " " .. Size(e.memory))
			else
				table.insert(list, e)
			end
		end
	end
	local fps = GetFramerate()
	ns.Print((L["|cffffd15c%s|r de mémoire, sur %s pour tous tes addons."]):format(Size(mine.memory), Size(all.memory)))
	if timed then
		ns.Print((L["|cffffd15c%s|r par image en ce moment (%s en moyenne, pire image %s), sur %s pour tous tes addons. À %d FPS, une image dure %s."]):format(
			Ms(mine.now), Ms(mine.average), Ms(mine.peak), Ms(all.now), fps, Ms(1000 / math.max(1, fps))))
	end
	table.sort(list, function(a, b) return a.memory > b.memory end)
	local heavy = {}
	for i = 1, math.min(5, #list) do heavy[i] = list[i].name .. " " .. Size(list[i].memory) end
	ns.Print(L["les plus gros en mémoire : "] .. table.concat(heavy, ", ") .. ".")
	local slow = {}
	if timed then
		table.sort(list, function(a, b) return a.average > b.average end)
		for i = 1, math.min(5, #list) do slow[i] = list[i].name .. " " .. Ms(list[i].average) end
		ns.Print(L["les plus gourmands en calcul (moyenne par image) : "] .. table.concat(slow, ", ") .. ".")
	end
	-- Gardé dans les réglages, pour pouvoir comparer d'une version à l'autre.
	ns.db.usage = { version = ns.version, date = date("%Y-%m-%d %H:%M"), fps = math.floor(fps + 0.5), parts = mine.parts, heavy = heavy, slow = slow,
		now = Ms(mine.now), average = Ms(mine.average), peak = Ms(mine.peak), all = Size(all.memory) .. ", " .. Ms(all.now) }
end

---------------------------------------------------------------- correctif pour Spoken
-- À chaque dialogue, Spoken Quests (3.15.1) demande trois ou quatre fois « ce PNJ a-t-il une voix ? » et compare
-- alors toutes ses répliques entre elles : 300 à 400 ms par question pour un garde.
-- La réponse ne dépend que du PNJ : on la garde quelques secondes, et on évite les comparaisons
-- approchées, inutiles ici puisque Spoken teste ses propres textes, mot pour mot.
-- Rien n'est modifié dans les fichiers de Spoken.
local REMEMBER = 20

local function SpeedUpSpoken()
	local spoken = rawget(_G, "VoiceOver")
	local data = type(spoken) == "table" and rawget(spoken, "DataModules")
	local ask = type(data) == "table" and rawget(data, "HasGossipFor")
	local compare = ask and rawget(spoken, "FuzzySearchBestKeys")
	if type(ask) ~= "function" or type(compare) ~= "function" then return end

	local asking = false
	spoken.FuzzySearchBestKeys = function(...)
		if asking then return nil end
		return compare(...)
	end
	local answers = {}
	data.HasGossipFor = function(self, speaker, ...)
		local who = speaker and ns.Readable(speaker.unitGUID or speaker.name)
		if not who or not ns.Active("diagnostic") or not ns.Opt("diagnostic", "spoken") then
			return ask(self, speaker, ...)
		end
		local known = answers[who]
		if known and GetTime() - known.at < REMEMBER then return known.voiced end
		asking = true
		local ok, voiced = pcall(ask, self, speaker, ...)
		asking = false
		if not ok then error(voiced, 0) end
		answers[who] = { voiced = voiced, at = GetTime() }
		return voiced
	end
end
ns.On("PLAYER_LOGIN", SpeedUpSpoken)

ns.NewModule({
	key = "diagnostic",
	icon = "INV_Misc_Spyglass_03",
	art = "mage-arcane",
	group = L["Outils"],
	name = L["Diagnostic"],
	desc = L["Trouve l'addon qui fait ramer. La mesure dure 20 secondes. Raccourci : /ph rec. |cffffd15c/ph conso|r dit ce que Pixel-Hub consomme. À droite : le pire pic, puis le total en ms."],
	default = true,
	options = { { key = "spoken", name = L["Accélérer Spoken (blocages devant les PNJ)"], default = false } },
	Disable = function()
		if recorder:IsShown() then ns.LoupeStop() end
		recorder:Hide()
	end,
	BuildPage = function(page, anchor, width)
		local start = ns.Button(page, L["Enregistrer 20 s"], 150, ns.StartRecording)
		start:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 2, -12)
		countdown = ns.Text(page, 12)
		local usage = ns.Button(page, L["Consommation"], 130, ns.Usage)
		usage:SetPoint("LEFT", start, "RIGHT", 8, 0)
		countdown:SetPoint("LEFT", usage, "RIGHT", 14, 0)
		summary = ns.Text(page, 12)
		summary:SetPoint("TOPLEFT", start, "BOTTOMLEFT", -2, -14)
		summary:SetWidth(width)
		for i = 1, LINES do
			local line = CreateFrame("Frame", nil, page)
			line:SetSize(width, 17)
			line:SetPoint("BOTTOMLEFT", 0, (LINES - i) * 17)
			ns.Rule(line, width):SetPoint("BOTTOM")
			line.name = ns.Text(line, 12)
			line.name:SetPoint("LEFT", 6, 0)
			line.value = ns.Text(line, 12, nil, "RIGHT")
			line.value:SetPoint("RIGHT", -6, 0)
			lines[i] = line
		end
		Report()
	end,
})
