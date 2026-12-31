-- Secrets (/ph secrets) : les suites cachées de WoW Forever, étape par étape, avec guidage et suivi par personnage.
-- Quêtes, objets et positions : ForeverDB (GPL-3.0). Marches à suivre : découvertes de la communauté, réécrites pour Pixel-Hub.
local _, ns = ...
local L = ns.L
local C = ns.C
local KEY = "secrets"
local WIDTH, HEIGHT, ROWS, ROW = 780, 660, 7, 66
local GREEN, GOLD, GREY, BLUE = "|cff5ad973", "|cffffd15c", "|cffa09a90", "|cff7fb8ff"

-- Une étape : title, text, at = { carte, x, y } ; elle est faite quand une de ses quêtes (done) est rendue, (take) acceptée,
-- ou un de ses objets (item) est dans tes sacs. side : un seul camp. Sans rien de tout ça, c'est toi qui la coches.
local SECRETS = {
	{ key = "bag", name = L["Sac de couchage"], sub = L["dès le niveau 25 environ"], icon = "INV_Misc_Bag_CenarionHerbBag", art = "windows", item = 211527,
		gain = L["Un sac de couchage : t'y reposer donne un petit bonus d'expérience."],
		steps = {
			{ side = "A", title = L["Les restes brûlés"], at = { 1436, 37.4, 50.7 }, take = { 79008 }, text = L["À la ferme des Alexston, fouille les restes brûlés près du chariot détruit et prends la quête."] },
			{ side = "A", title = L["La planche à clous"], at = { 1413, 46.4, 73.8 }, done = { 79008 }, text = L["À la tour incendiée au sud du camp Taurajo, rends la quête à la planche et prends la suite, « Tort-tue »."] },
			{ side = "H", title = L["Les restes brûlés"], at = { 1413, 46.4, 73.9 }, take = { 79007 }, text = L["À la tour incendiée au sud du camp Taurajo, fouille les restes brûlés et prends la quête."] },
			{ side = "H", title = L["La planche clouée"], at = { 1436, 37.4, 50.8 }, done = { 79007 }, text = L["À la ferme des Alexston, en zone de l'Alliance, rends la quête à la planche et prends la suite, « Tort-tue »."] },
			{ title = L["Le camp abandonné"], at = { 1442, 40.8, 52.6 }, done = { 79192 }, text = L["Le sentier part vers 50.9, 52.3, au nord-est de la retraite de Roche-Soleil. La Litière de poche est posée sur une caisse du camp."] },
			{ title = L["Le monticule de terre"], at = { 1442, 39.6, 49.8 }, done = { 79980 }, text = L["Au nord du camp, monte sur la colline et saute jusqu'au monticule. Vise bien : le vide est juste à côté."] },
			{ title = L["La figurine d'aigle"], at = { 1432, 49.4, 12.9 }, done = { 79974 }, text = L["Au grand barrage, saute sur les têtes sculptées du côté des Paluns : la figurine est là. Zone de l'Alliance."] },
			{ title = L["Le sac de messager"], at = { 1417, 22.5, 24.1 }, done = { 79975 }, text = L["Au mur de Thoradin, grimpe par le chariot renversé côté Hautebrande, traverse la salle et cherche le sac suspendu dehors, à droite."] },
			{ title = L["La besace roulée"], at = { 1417, 22.5, 24.2 }, done = { 79976 }, text = L["Juste sous le sac de messager. Rends la quête : le sac de couchage est à toi."] },
		} },
	{ key = "mason", name = L["Trésor de Mason"], sub = L["dès le niveau 48"], icon = "INV_Misc_Key_03", art = "newquests", item = 279471,
		gain = L["L'insigne d'agent d'Alcaz : un jouet qui te déguise en agent défias."],
		steps = {
			{ title = L["L'homme aux chaînes de fer"], done = { 96335 }, text = L["Donjon de l'île d'Alcaz. Ne tue pas tout de suite le premier boss : va d'abord au fond prendre la quête de Mason Connery, puis reviens le tuer pour sa clé et libère Mason."] },
			{ title = L["La malle de Connery"], at = { 1436, 43.4, 67.9 }, done = { 96337 }, text = L["À l'étage de l'auberge de Ruisselune. Tu y trouves la Boîte à documents : ne la vends surtout pas."] },
			{ side = "H", title = L["Secrets d'État"], at = { 1454, 32.5, 36.1 }, done = { 96376, 96377, 96379 }, text = L["Donne la boîte à Nazgrel, à Orgrimmar. Rix Xizzix, à Baie-du-Butin, la prend aussi. Tu reçois un insigne brisé."] },
			{ side = "A", title = L["Secrets d'État"], at = { 1453, 78.4, 71.1 }, done = { 96376, 96377, 96379 }, text = L["Donne la boîte à Renzik « le kriss », à Hurlevent. Rix Xizzix, à Baie-du-Butin, la prend aussi. Tu reçois un insigne brisé."] },
			{ title = L["Réunir six insignes"], item = { 279471 }, text = L["Il en faut six pour former l'insigne d'agent. Ils s'échangent : autres personnages, amis ou hôtel des ventes."] },
		} },
	{ key = "signs", name = L["Symboles de voyage"], sub = L["Profondeurs de Rochenoire"], icon = "INV_Misc_Map_01", art = "forge", item = 221315,
		gain = L["Un jouet qui plante un panneau avec ton message."],
		steps = {
			{ title = L["Entrer et ne pas traîner"], hint = L["Anneau de la Loi"], text = L["Depuis l’Anneau de la Loi, prends le pont à l’est vers le nord. En entrant sur le pont, cherche le nain amical en bas à gauche, au pied du pilier."] },
			{ title = L["Le pont au-dessus de la lave"], hint = L["Brasero de gauche"], text = L["Dégage le pont. À son extrémité nord, monte sur la rambarde de gauche près du petit brasero. Place-toi contre la paroi."] },
			{ title = L["Les sauts"], hint = L["Angle du mur"], text = L["Saute en avant sur la plateforme en longeant le mur. Au bout, enfonce-toi dans l’angle, épaule gauche au mur. Laisse-toi tomber sur le rocher."] },
			{ title = L["La plateforme cachée"], item = { 221315 }, hint = L["Sous le pont"], text = L["Parle au voyageur sur le rocher et termine sa quête avant de prendre la porte. Elle mène au-dessus d’Incendius, sans retour."] },
		} },
	{ key = "dawn", name = "Eluvi'tor", sub = L["niveau 60, raid à la fin"], icon = "INV_Sword_39", art = "upgrades", item = 284042,
		gain = L["Une épée à une main épique, et un feu follet pour compagnon. Longue suite : la dernière étape demande un raid de 40."],
		steps = {
			{ title = L["La torche du veilleur"], item = { 280612 }, at = { 1431, 21.0, 32.0 }, more = { {1431,45.9,78.3}, {1431,47.7,59.4}, {1431,17.2,54.8}, {1431,30.1,67.5}, {1431,66.1,34.0}, {1431,68.9,69.5}, {1431,28.7,33.3} }, text = L["Cherche le corps d’un veilleur au bois de la Pénombre. Accepte sa quête et rends-la sur place. Clic droit pour examiner le lieu suivant."] },
			{ title = L["L'héritage antique"], item = { 264908 }, at = { 2521, 42.0, 23.5 }, text = L["Un anneau. Les Éolides le reçoivent de Rorian le Cherchejour (quête « Il est temps de grandir ») ; les autres l'ont trouvé tout en haut du bâtiment voisin, vers 41.7, 23.4."] },
			{ title = L["La garde antique"], take = { 93161 }, at = { 2521, 58.2, 24.0 }, text = L["Aux ruines, allume la torche du veilleur : la garde d'épée apparaît, et sa quête avec."] },
			{ title = L["Ealaane Foulenimbus"], done = { 93161 }, at = { 2521, 66.0, 74.3 }, text = L["Apporte-lui la garde."] },
			{ title = L["L'ancienne épée éolide"], done = { 97029 }, at = { 2521, 48.9, 72.7 }, text = L["Elle change de place : ici, ou vers 50.4, 44.3 ; 66.3, 43.2 ; 59.9, 82.2. Rapporte-la à Ealaane pour obtenir Eluvi'ana."] },
			{ side = "H", title = L["Le globe d'eau"], done = { 6922 }, at = { 1440, 11.7, 34.3 }, text = L["Tue le Baron Aquanis dans les Profondeurs de Brassenoire, rends le globe à Je'neu Sancrea, puis reparle-lui pour le récupérer."] },
			{ side = "A", title = L["Le globe d'eau"], done = { 98028 }, at = { 1439, 58.9, 22.6 }, text = L["Réunis 20 fragments d'amulette sur les nagas de Mathystra, utilise l'amulette ici et tue le Baron Marinous. Rends le globe à Onu (43.5, 76.4), puis reparle-lui pour le récupérer."] },
			{ title = L["L'esprit bien-né"], at = { 1440, 15.7, 19.4 }, text = L["Porte l'héritage antique au doigt et garde le globe dans tes sacs : l'esprit apparaît sur la plage et t'envoie à la tour."] },
			{ title = "Athrikus Narassin", item = { 282404 }, at = { 1439, 57.0, 25.0 }, text = L["En haut de la tour. Sa clé ouvre le coffret derrière lui : prends son tome, puis retourne voir l'esprit."] },
			{ title = L["Mordent Ombrégale"], at = { 2652, 35.0, 46.5 }, text = L["Montre-lui la garde, Eluvi'ana et le tome. Il te demande trois objets de purification."] },
			{ title = L["L'Étoile d'Élune"], item = { 282548 }, at = { 1444, 58.4, 71.6 }, more = { {1444,58.5,71.0}, {1444,57.3,71.7}, {1444,59.7,72.0}, {1444,61.1,73.6} }, names = {L["Caveau"], L["Interrupteur 1 • étage"], L["Interrupteur 2"], L["Interrupteur 3"], L["Interrupteur 4"]}, text = L["Porte l’héritage antique. Quatre joueurs activent les interrupteurs ensemble. Ouvre le caveau au rez-de-chaussée. Clic droit pour choisir un poste."] },
			{ title = L["La granule abyssale"], item = { 282547 }, at = { 1447, 65.9, 54.1 }, text = L["Dans un coffre sous l'eau. Il faut avoir fini la suite de quêtes de Kirith jusqu'à « Azsharite »."] },
			{ title = L["Les larmes d'angoisse"], item = { 282431 }, at = { 1452, 53.6, 43.2 }, text = L["Sur les Bien-nés du lac Kel'theril, après avoir parlé à Mordent. Ça ne tombe pas à tous les coups."] },
			{ title = L["Purifier le globe"], item = { 282699 }, at = { 2482, 72.7, 37.2 }, more = { {2652,35.05,46.49} }, names = {L["Sanctuaire de la Coalescence"], L["Mordent Ombrégale"]}, text = L["Avec les trois objets, parle à Mordent. Au sanctuaire de la Coalescence à Hyjal, utilise le globe dans ton sac. Retourne voir Mordent."] },
			{ title = "Prince Tortheldrin", text = L["À Hache-Tripes, avec dans tes sacs le Sceau royal d'Eldre'Thalas de ta quête de classe. Parle au prince, puis au gardien du savoir Lydros."] },
			{ title = L["L'arcanum de lien"], item = { 282707, 283387 }, text = L["Un Libram de lien, 1 Diamant noir parfait, 2 Grands éclats brillants et 1 Cristal des arcanes. Utilise-le sur la garde, puis reparle au prince : il te donne une note."] },
			{ title = "Altairus", item = { 284042 }, at = { 2521, 58.1, 24.1 }, text = L["En raid, avec Eluvi'ana et Quel'Serrar dans le groupe. Pose la garde devant le dragon : son souffle doit la toucher pendant que deux joueurs canalisent chacun leur épée, une dizaine de secondes."] },
		} },
}

local window
local view, offset = "bag", 0

---------------------------------------------------------------- suivi
local me -- ton nom, lu une fois
local function Mine()
	if not me then
		local first, surname = UnitNameUnmodified("player")
		first = ns.Readable(first)
		if first and first ~= UNKNOWNOBJECT then me = first .. " " .. (ns.Readable(surname) or "") end
	end
	local db = ns.db.secrets or {}
	ns.db.secrets = db
	local name = me or "?"
	db[name] = db[name] or {} -- « clé du secret:numéro d'étape » = vrai : cochée à la main, ou vue dans tes sacs
	return db[name]
end

local function Side() return ns.Camp() == "Alliance" and "A" or "H" end

local function Any(list, test)
	for _, id in ipairs(list or {}) do if test(id) then return true end end
	return false
end

-- L'étape est-elle faite d'après le jeu ? Un objet vu une fois reste compté, même si la suite le consomme.
local function Seen(step, mark)
	if Any(step.done, C_QuestLog.IsQuestFlaggedCompleted) then return true end
	if Any(step.take, function(id) return C_QuestLog.IsQuestFlaggedCompleted(id) or C_QuestLog.IsOnQuest(id) end) then return true end
	if Any(step.item, function(id) return (C_Item.GetItemCount(id, true) or 0) > 0 end) then
		Mine()[mark] = true
		return true
	end
	return false
end

-- Les étapes de ton camp, avec leur état. Les précédentes d'une étape reconnue par le jeu sont faites aussi.
local function Steps(secret)
	local out, last = {}, 0
	local owned = secret.item and (C_Item.GetItemCount(secret.item, true) or 0) > 0 or PlayerHasToy and secret.item and PlayerHasToy(secret.item)
	for i, step in ipairs(secret.steps) do
		if not step.side or step.side == Side() then
			local mark = secret.key .. ":" .. i
			local seen = Seen(step, mark)
			table.insert(out, { step = step, mark = mark, sure = seen, done = seen or Mine()[mark] == true })
			if seen then last = #out end
		end
	end
	local done, next_ = 0, nil
	for i, s in ipairs(out) do
		if i < last or owned then s.done, s.sure = true, true end
		if s.done then done = done + 1 elseif not next_ then next_ = i end
	end
	return out, done, next_
end

local function Place(at)
	local info = C_Map.GetMapInfo(at[1])
	return ("%s  %.1f, %.1f"):format(info and info.name or L["Zone inconnue"], at[2], at[3])
end

-- Les variantes d’une étape partagent sa coche d’origine et son identifiant.
-- Le clic droit prépare la destination, le clic gauche démarre le guidage.
local function Target(step)
	local index = step.index or 1
	local xy = index == 1 and step.at or step.more[index-1]
	local name = step.names and step.names[index] or step.title
	return xy, name
end

local function Go(step)
	if step.hint then return ns.Print(step.text) end
	if not step.at then return ns.Print(L["cette étape se passe dans un donjon ou n'a pas de lieu précis."]) end
	local pos, name = Target(step)
	local continent, wx, wy = ns.ToWorld(pos[1], pos[2] / 100, pos[3] / 100)
	if not continent then return ns.Print((L["le jeu ne sait pas situer cet endroit : %s."]):format(Place(pos))) end
	ns.GuideTo(name, continent, wx, wy)
end

---------------------------------------------------------------- fenêtre
local function Current()
	for _, secret in ipairs(SECRETS) do if secret.key == view then return secret end end
end

local function Build()
	window = CreateFrame("Frame", "PixelHubSecretsFrame", UIParent)
	window:Hide()
	window:SetSize(WIDTH, HEIGHT)
	window:SetFrameStrata("HIGH")
	window:SetToplevel(true)
	ns.Movable(window, "secrets", "CENTER", 0, 10)
	ns.Skin(window, true)
	table.insert(UISpecialFrames, "PixelHubSecretsFrame")
	ns.Cover(window, "secrets", 62)
	ns.Icon(window, 42, "INV_Misc_Key_14"):SetPoint("TOPLEFT", 20, -16)
	local title = ns.Title(window, 22)
	title:SetPoint("TOPLEFT", 74, -17)
	title:SetText(L["Secrets"])
	local sub = ns.Text(window, 12, C.dim)
	sub:SetPoint("TOPLEFT", 74, -43)
	sub:SetText(L["Les suites cachées de WoW Forever, pas à pas"])
	ns.Emblem(window, 40):SetPoint("TOPRIGHT", -54, -16)
	ns.Button(window, "X", 28, function() window:Hide() end):SetPoint("TOPRIGHT", -16, -18)

	window.tabs = {}
	local w = (WIDTH - 40 - (#SECRETS - 1) * 6) / #SECRETS
	for i, secret in ipairs(SECRETS) do
		local tab = ns.PictureTab(window, w, 46, secret.art, secret.icon, secret.name, function()
			view, offset = secret.key, nil
			window.Refresh()
		end)
		tab:SetPoint("TOPLEFT", 20 + (i - 1) * (w + 6), -78)
		window.tabs[secret.key] = tab
	end
	window.gain = CreateFrame("Frame", nil, window)
	window.gain:SetSize(WIDTH - 40, 34)
	window.gain:SetPoint("TOPLEFT", 20, -130)
	window.gain.icon = ns.Icon(window.gain, 26, "INV_Misc_QuestionMark")
	window.gain.icon:SetPoint("LEFT", 2, 0)
	window.gain.text = ns.Text(window.gain, 13, C.gold)
	window.gain.text:SetPoint("LEFT", 38, 0)
	window.gain.text:SetWidth(WIDTH - 90)
	window.gain:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
		GameTooltip:SetItemByID(self.id)
		GameTooltip:Show()
	end)
	window.gain:SetScript("OnLeave", function() GameTooltip:Hide() end)

	local wide = WIDTH - 40
	window.rows = {}
	for i = 1, ROWS do
		local r = CreateFrame("Button", nil, window)
		r:SetSize(wide, ROW - 4)
		r:SetPoint("TOPLEFT", 20, -170 - (i - 1) * ROW)
		r.shade = r:CreateTexture(nil, "BACKGROUND")
		r.shade:SetAllPoints()
		local lit = r:CreateTexture(nil, "HIGHLIGHT")
		lit:SetAllPoints()
		lit:SetColorTexture(1, 1, 1, 0.06)
		r.digit = ns.Text(r, 18, C.gold, "CENTER")
		r.digit:SetPoint("LEFT", 6, 0)
		r.digit:SetWidth(30)
		r.title = ns.Text(r, 14)
		r.title:SetPoint("TOPLEFT", 44, -5)
		r.where = ns.Text(r, 11, nil, "RIGHT")
		r.where:SetPoint("TOPRIGHT", -104, -7)
		r.text = ns.Text(r, 12, C.dim)
		r.text:SetPoint("TOPLEFT", 44, -24)
		r.text:SetWidth(wide - 150)
		r.text:SetHeight(ROW - 30)
		r.text:SetJustifyV("TOP")
		r.check = ns.Button(r, "", 90, function()
			Mine()[r.entry.mark] = not r.entry.done or nil
			window.Refresh()
		end)
		r.check:SetPoint("RIGHT", -6, 0)
		r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		r:SetScript("OnClick", function(self, button)
			local step = self.entry.step
			if button == "RightButton" and step.more then
				step.index = (step.index or 1) % (#step.more + 1) + 1
				window.Refresh()
				if GameTooltip:GetOwner() == self then self:GetScript("OnEnter")(self) end
			elseif button ~= "RightButton" and not InCombatLockdown() then
				Go(step)
			end
		end)
		r:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(self.entry.step.title, 1, 0.82, 0.36)
			GameTooltip:AddLine(self.entry.step.text, 1, 1, 1, true)
			local step = self.entry.step
			if step.more then
				for n = 1, #step.more + 1 do
					local pos = n == 1 and step.at or step.more[n-1]
					local label = step.names and step.names[n] or (L["Lieu %d sur %d"]):format(n,#step.more+1)
					GameTooltip:AddLine(((step.index or 1) == n and GOLD .. "> " or GREY) .. label .. "   " .. Place(pos) .. "|r")
				end
				GameTooltip:AddLine(L["Clic droit : lieu suivant. Clic gauche : me guider."], 0.45, 0.85, 0.45)
			elseif step.at then GameTooltip:AddLine(L["Clic : me guider jusqu'ici"], 0.45, 0.85, 0.45) end
			GameTooltip:Show()
		end)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		window.rows[i] = r
	end
	window.foot = ns.Text(window, 11, C.dim, "CENTER")
	window.foot:SetPoint("BOTTOM", 0, 14)

	function window.Refresh()
		local list, upcoming
		for _, secret in ipairs(SECRETS) do
			local steps, done, first = Steps(secret)
			local tab = window.tabs[secret.key]
			tab.On(secret.key == view)
			tab.Sub(done == #steps and GREEN .. L["Terminé"] .. "|r" or done > 0 and (L["%d étapes sur %d"]):format(done, #steps) or secret.sub)
			if secret.key == view then list, upcoming = steps, first end
		end
		local secret = Current()
		window.gain.id = secret.item
		window.gain.icon.art:SetTexture(C_Item.GetItemIconByID(secret.item) or "Interface\\Icons\\INV_Misc_QuestionMark")
		window.gain.text:SetText(secret.gain)
		-- À l'ouverture d'un secret, on se place sur l'étape à faire.
		if not offset then offset = (upcoming or 1) - 2 end
		offset = math.max(0, math.min(offset, #list - ROWS))
		for i, r in ipairs(window.rows) do
			local s = list[offset + i]
			r:SetShown(s ~= nil)
			if s then
				r.entry = s
				local now = offset + i == upcoming
				r.shade:SetColorTexture(now and C.gold[1] * 0.28 or 0, now and C.gold[2] * 0.28 or 0, now and C.gold[3] * 0.28 or 0, now and 0.75 or 0.42)
				r.digit:SetText(offset + i)
				r.title:SetText((s.done and GREEN or now and GOLD or "") .. s.step.title .. (s.done and "  " .. L["(fait)"] or "") .. "|r")
				r.text:SetText(s.step.text)
				local step = s.step
				local label = step.hint or L["donjon"]
				if step.at then
					local point, name = Target(step)
					local prefix = step.more and ("%d/%d   "):format(step.index or 1,#step.more+1) or ""
					label = prefix .. Place(point)
					if step.names then
						r.title:SetText((s.done and GREEN or now and GOLD or "") .. step.title .. "  |r" .. BLUE .. name .. "|r" .. (s.done and "  " .. L["(fait)"] or ""))
					end
				end
				r.where:SetText((step.at and BLUE or GREY) .. label .. "|r")
				r:SetAlpha(s.done and 0.6 or 1)
				r.check:SetShown(not s.sure)
				r.check.Label(s.done and L["Décocher"] or L["C'est fait"])
			end
		end
		window.foot:SetText(#list > ROWS and L["Clic : me guider.  Molette : suite.  Les étapes reconnues par le jeu se cochent seules."] or L["Clic : me guider.  Les étapes reconnues par le jeu se cochent seules."])
	end
	window:EnableMouseWheel(true)
	window:SetScript("OnMouseWheel", function(_, delta) offset = (offset or 0) - delta; window.Refresh() end)
	window:SetScript("OnShow", function() offset = nil; window.Refresh() end)
end

function ns.SecretsCommand()
	if not ns.Active(KEY) then return ns.Print(L["le module Secrets n'est pas actif."]) end
	if not window then Build() end
	window:SetShown(not window:IsShown())
end

local soon = false
for _, event in ipairs({ "QUEST_ACCEPTED", "QUEST_TURNED_IN", "BAG_UPDATE_DELAYED" }) do
	ns.On(event, function()
		if soon or not window or not window:IsShown() then return end
		soon = true
		C_Timer.After(0.3, function()
			soon = false
			if window:IsShown() then window.Refresh() end
		end)
	end)
end

ns.NewModule({
	key = KEY,
	icon = "INV_Misc_Key_14",
	art = "rogue-subtlety",
	group = L["Quêtes et carte"],
	name = L["Secrets"],
	desc = L["Les suites cachées de WoW Forever, étape par étape : sac de couchage, trésor de Mason, symboles de voyage et Eluvi'tor. Un clic te guide, et ce que tu as déjà fait se coche tout seul. |cffffd15c/ph secrets|r ouvre la fenêtre."],
	default = true,
	conflicts = { "foreversecrets" },
	Disable = function() if window then window:Hide() end end,
	BuildPage = function(page, anchor)
		ns.Button(page, L["Ouvrir les secrets"], 230, ns.SecretsCommand):SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -12)
	end,
})
