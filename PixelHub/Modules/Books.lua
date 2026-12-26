-- Livres : les 40 livres de bibliothèque cachés dans le monde, sur la carte, avec guidage et suivi par personnage.
-- Titres, quêtes et positions : ForeverDB (GPL-3.0). Indications de lieu : réécrites pour Pixel-Hub.
local _, ns = ...
local L = ns.L
local C = ns.C
local KEY = "books"
local ICON = "Interface\\Icons\\INV_Misc_Book_09"
local ROWS, ROW, WIDTH = 10, 44, 480

-- objet, quête de remise, palier, titre, { carte, x, y, où chercher }...
local BOOKS = {
	{ 203755, 79092, 20, L["Journal de recherche de l'archimage Théocritus"], { 1429, 65.4, 70.1, L["Tour d'Azora, sur une table à mi-hauteur"] } },
	{ 203754, 79091, 20, L["Archimage Antonidas : L'autobiographie intégrale"], { 1455, 76.0, 10.4, L["Hall des explorateurs, sur une table au centre"] } },
	{ 208860, 79093, 20, L["Rumi de Gnomeregan : Le recueil d'œuvres"], { 1432, 35.6, 48.9, L["Thelsamar, à l'étage de l'auberge"] }, { 1436, 52.7, 53.8, L["Colline des sentinelles, dans l'auberge, derrière l'aubergiste"] } },
	{ 208185, 79095, 20, L["L'abécédaire métaphysique de l'apothicaire"], { 1420, 59.4, 52.3, L["Brill, chez l'alchimiste, sur l'étagère près de l'apothicaire Johaan"] } },
	{ 210177, 79096, 20, L["Ataeric : À propos des curiosités des arcanes"], { 1421, 43.4, 41.2, L["Le Sépulcre, dans le tombeau, sur une table"] } },
	{ 207972, 79094, 20, L["Les leçons de Ta'zo"], { 1454, 38.7, 78.4, L["Vallée des Esprits, sur la grande tablette à fresque"] } },
	{ 208800, 79097, 20, L["Baxtan : Sur les magies destructrices"], { 1413, 62.7, 36.3, L["Cabestan, dans l'atelier d'ingénierie, à côté de Gazlowe"] } },
	{ 209843, 78124, 20, L["Almanach de Nar'thalas vol. 74"], { 1439, 59.6, 22.2, L["Ruines de Mathystra, en bas des escaliers, au 3e palier"] } },
	{ 209844, 78127, 20, L["Abrégé de Dalaran vol. 23"], { 1421, 63.5, 63.2, L["Moulin-de-l'Ambre, bibliothèque du bâtiment principal, coin nord-est"] } },
	{ 209845, 78142, 20, L["Envoûtements et glamours"], { 1436, 45.4, 70.4, L["Ruisselune, bibliothèque de la première maison à gauche"] } },
	{ 209846, 78143, 20, L["Secrets des Rêveurs"], { 1413, 46.0, 36.5, L["Dans la grotte des Cavernes des lamentations, avant l'entrée du donjon, côté est"] } },
	{ 209847, 78145, 20, L["Manuel des systèmes arcaniques"], { 1413, 56.3, 8.8, L["La Videfange, tout en haut de la plateforme pétrolière, sur une chaise"] } },
	{ 209848, 78146, 20, L["Parchemins de Goaz"], { 1437, 33.6, 47.9, L["Excavations de Whelgar, dans une urne au niveau le plus bas"] } },
	{ 209849, 78147, 20, L["Crimes contre l'anatomie"], { 1431, 16.7, 28.4, L["Colline-aux-Corbeaux, dans les catacombes, par la crypte à l'ouest"] } },
	{ 209850, 78148, 20, L["Runes des rois-sorciers"], { 1432, 77.4, 14.0, L["Bastion des Mo'grosh, dans la caverne des ogres"] } },
	{ 209851, 78149, 20, L["Fureur de la terre"], { 1442, 74.4, 85.7, L["Poste Totem sinistre, sur un tonneau, sous une tente"] } },
	{ 213165, 79535, 35, L["Les basilics : faut-il avoir peur de se faire pétrifier ?"], { 1434, 41.5, 50.9, L["Mine aux cristaux, plateforme en bois à droite de l'entrée"] } },
	{ 215683, 79947, 35, L["Géomancie : une montagne de puissance"], { 1441, 34.4, 40.1, L["Cime de Noir-nuage, dans la plus grande hutte (on monte par 31, 37)"] } },
	{ 215815, 79948, 35, L["Les bases de la magie défensive"], { 1416, 48.4, 57.6, L["Fourche du gibet, chez les ogres, dans la première tour"] } },
	{ 215816, 79949, 35, L["Un tissage de mensonges : mythes et légendes démystifiés"], { 1417, 73.6, 65.2, L["Fanécorce, le village troll, devant une tente"] } },
	{ 215817, 79950, 35, L["Les démons et vous"], { 1443, 55.0, 26.2, L["Forteresse de Hache-Tonnerre, dans le grand bâtiment, sur un banc"] } },
	{ 215820, 79951, 35, L["Les Momies : le guide des morts-vivants répugnants"], { 1418, 56.7, 39.9, L["Dans la crypte, au pied sud de la butte (chemin vers 56, 45)"] } },
	{ 215822, 79952, 35, L["RwlRwlRwlRwl !"], { 1445, 57.2, 20.8, L["Colline des sorcières, camp des murlocs, au sol, côté est"] } },
	{ 215824, 79953, 35, L["Le soin des familiers démoniaques pour les pas doués"], { 1435, 61.5, 22.5, L["Sanctuaire des friches, en cage : la clé rouillée tombe sur les Perdus"] } },
	{ 220345, 81947, 45, L["Sorcellerie sanguine"], { 1435, 70.0, 51.0, L["Bassin des larmes"] } },
	{ 220346, 81949, 45, L["Légendes des Eaugures"], { 1446, 72.7, 47.8, L["Crique des Gréements"] } },
	{ 220347, 81951, 45, L["Le liminal et l'arcane"], { 1444, 50.6, 15.7, L["Livre lié au Rêve d'émeraude : peut-être absent de WoW Forever"] }, doubt = true },
	{ 220348, 81952, 45, L["Étiquette quotidienne"], { 1447, 20.7, 62.0, L["Campement des Haldarr"] } },
	{ 220349, 81953, 45, L["Plan de Formepierre"], { 1428, 29.0, 28.9, L["Mont Rochenoire, caveau central, un étage plus bas, sur la grande plateforme"] } },
	{ 220350, 81954, 45, L["Voyages venimeux"], { 1425, 36.0, 72.8, "Shadra'Alor" } },
	{ 220352, 81955, 45, L["Un esprit métallique"], { 1427, 37.8, 49.3, L["Le Chaudron"] } },
	{ 220353, 81956, 45, L["Codex d'adjurateur"], { 1419, 55.4, 32.2, L["Lieu exact non décrit : cherche autour du point"] } },
	{ 228132, 84395, 60, L["Pommes de terre mortes-vivantes"], { 1422, 38.2, 54.6, L["Champ de Felstone, dans la ferme, en haut de l'escalier"] } },
	{ 228133, 84396, 60, L["Magma ou lave ?"], { 1428, 26.4, 24.4, L["Mont Rochenoire, vers Lothos, porte de droite, sur la plateforme"] } },
	{ 228134, 84397, 60, L["Le guide complet du nord de Kalimdor"], { 1448, 65.2, 3.3, L["Repaire des Grumegueules, près du pont, au-dessus du marchand"] } },
	{ 228135, 84398, 60, L["Étude de la Lumière"], { 1423, 71.9, 48.3, L["Chapelle de l'Espoir de Lumière, au fond à gauche"] } },
	{ 228136, 84399, 60, L["Badaboum !"], { 1452, 60.7, 37.7, L["Long-Guet, chez l'alchimiste"] } },
	{ 228138, 84400, 60, L["La Dame et le Chevalier"], { 1423, 47.3, 42.2, L["Lieu exact non décrit : cherche autour du point"] } },
	{ 228140, 84401, 60, L["Le Fléau : menace morte-vivante ou phénomène incompris ?"], { 1423, 26.4, 15.1, L["Avant le pont de Stratholme, table près des gibets, à droite"] } },
	{ 228141, 84402, 60, L["La nécromancie pour les nuls"], { 1422, 69.4, 72.8, L["Caer Darrow, tout en haut de la Scholomance, côté extérieur"] } },
}
-- À qui rendre les livres, selon ton camp ; ceux du palier 60 vont à quelqu'un d'autre.
local DESKS = {
	Alliance = { { "Garion Wendell", 1453, 48.9, 86.5 }, { "Jennea Cannon", 1453, 49.5, 85.9 } },
	Horde = { { "Owen Thadd", 1458, 73.4, 33.0 }, { "Oran Snakewrithe", 1458, 73.2, 32.7 } },
}
-- Niveaux des zones (Shortest Path Forever, GPL-3.0). Les capitales n'en ont pas.
local LEVELS = { [1413] = { 10, 25 }, [1416] = { 30, 40 }, [1417] = { 30, 40 }, [1418] = { 35, 45 }, [1419] = { 45, 55 }, [1420] = { 1, 10 },
	[1421] = { 10, 20 }, [1422] = { 51, 58 }, [1423] = { 53, 60 }, [1425] = { 40, 50 }, [1427] = { 45, 50 }, [1428] = { 50, 58 },
	[1429] = { 1, 10 }, [1431] = { 18, 30 }, [1432] = { 10, 20 }, [1434] = { 30, 45 }, [1435] = { 35, 45 }, [1436] = { 10, 20 },
	[1437] = { 20, 30 }, [1439] = { 10, 20 }, [1441] = { 25, 35 }, [1442] = { 15, 27 }, [1443] = { 30, 40 }, [1444] = { 40, 50 },
	[1445] = { 35, 45 }, [1446] = { 40, 50 }, [1447] = { 45, 55 }, [1448] = { 48, 55 }, [1452] = { 53, 60 } }
-- Zones tenues par un seul camp.
local HELD = { [1429] = "Alliance", [1432] = "Alliance", [1436] = "Alliance", [1439] = "Alliance", [1455] = "Alliance",
	[1420] = "Horde", [1421] = "Horde", [1413] = "Horde", [1454] = "Horde" }
for i, b in ipairs(BOOKS) do
	b.item, b.quest, b.tier, b.title = b[1], b[2], b[3], b[4]
	b.order, b.spots = i, {}
	for k = 5, #b do table.insert(b.spots, { book = b, map = b[k][1], x = b[k][2] / 100, y = b[k][3] / 100, hint = b[k][4] }) end
end

local window, list
local view = "missing" -- "missing" (à trouver), "bags" (à rendre) ou "done" (rendus)

---------------------------------------------------------------- suivi
local me -- ton nom, lu une fois
local function Mine()
	if not me then
		local first, surname = UnitNameUnmodified("player")
		first = ns.Readable(first)
		local name = (first or "?") .. " " .. (ns.Readable(surname) or "")
		if first and first ~= UNKNOWNOBJECT then me = name end
		ns.db.books = ns.db.books or {}
		ns.db.books[name] = ns.db.books[name] or {}
		return ns.db.books[name]
	end
	ns.db.books = ns.db.books or {}
	ns.db.books[me] = ns.db.books[me] or {}
	return ns.db.books[me]
end

local function Camp() return ns.Camp() end

-- « done » : quête rendue ; « bags » : trouvé ; « missing » : à trouver.
local function State(b)
	if C_QuestLog.IsQuestFlaggedCompleted(b.quest) then return "done" end
	return Mine()[b.item] and "bags" or "missing"
end

-- Pour le tri des sacs : l'état d'un livre d'après son numéro d'objet, ou nil si ce n'en est pas un.
function ns.BookState(item)
	for _, b in ipairs(BOOKS) do
		if b.item == item then return State(b) end
	end
end

local function Counts()
	local n = { missing = 0, bags = 0, done = 0 }
	for _, b in ipairs(BOOKS) do
		local s = State(b)
		n[s] = n[s] + 1
	end
	return n
end

-- Un livre vu dans tes sacs ou ta banque est noté trouvé. Un choix fait à la main (vrai ou faux) reste.
local scanned = false
local function Scan()
	local mine, found = Mine(), nil
	for _, b in ipairs(BOOKS) do
		if mine[b.item] == nil and (C_Item.GetItemCount(b.item, true) or 0) > 0 then mine[b.item], found = true, b end
	end
	-- Pas de fête à la connexion pour ceux que tu avais déjà.
	if found and scanned then
		local n = Counts()
		ns.Play("book")
		ns.Print((L["livre trouvé : « %s » (%d sur %d)."]):format(found.title, n.bags + n.done, #BOOKS))
	end
	scanned = true
end

---------------------------------------------------------------- positions
local function Place(s)
	if s.continent == nil then
		local continent, wx, wy = ns.ToWorld(s.map, s.x, s.y)
		if not continent then return end -- la carte n'est pas encore prête : on réessaiera
		s.continent, s.wx, s.wy = continent, wx, wy
	end
	return s.continent, s.wx, s.wy
end

local function Near(b, continent, px, py)
	local best, far = b.spots[1], math.huge
	for _, s in ipairs(b.spots) do
		local c, wx, wy = Place(s)
		if c and c == continent then
			local d = math.sqrt((wx - px) ^ 2 + (wy - py) ^ 2)
			if d < far then best, far = s, d end
		end
	end
	return best, far
end

local function ZoneName(map)
	local info = C_Map.GetMapInfo(map)
	return info and info.name or L["Zone inconnue"]
end

local function Guide(s)
	local continent, wx, wy = Place(s)
	if continent then ns.GuideTo(s.book.title, continent, wx, wy) end
end

-- Le livre n'est risqué pour toi que dans une zone tenue par l'autre camp.
local function Enemy(map) return HELD[map] ~= nil and HELD[map] ~= Camp() end

-- Écart entre ton niveau et l'entrée de la zone : 0 = à ta portée.
local function Gap(map)
	local range = LEVELS[map]
	return range and math.max(0, range[1] - UnitLevel("player")) or 0
end

-- « Niv. 10-20 » en vert (à ta portée), jaune (un peu juste) ou rouge (trop haut).
local function LevelText(map)
	local range = LEVELS[map]
	if not range then return L["|cff5ad973Capitale|r"] end
	local gap = Gap(map)
	return (L["%sNiv. %d-%d|r"]):format(gap == 0 and "|cff5ad973" or gap <= 3 and "|cffffd84d" or "|cffff4a3a", range[1], range[2])
end

local function GuideDesk()
	local high, low = false, false
	for _, b in ipairs(BOOKS) do
		if State(b) == "bags" then
			if b.tier == 60 then high = true else low = true end
		end
	end
	local desk = DESKS[Camp()][high and not low and 2 or 1]
	local continent, wx, wy = ns.ToWorld(desk[2], desk[3] / 100, desk[4] / 100)
	if not continent then return end
	ns.GuideTo(desk[1], continent, wx, wy)
	if high and low then ns.Print((L["tes livres du palier 60 se rendent à |cffffd100%s|r, juste à côté."]):format(DESKS[Camp()][2][1])) end
end

---------------------------------------------------------------- carte et minicarte
local big, small, driver, hovered
local tip = false

-- L'icône du livre dans un cadre de couleur : or = à trouver, rouge = zone ennemie, vert = trouvé.
local PARTS = { "rim", "edge", "art" }
local function Pin(layer, i)
	local pin = layer.pins[i]
	if not pin then
		pin = {}
		for level, part in ipairs(PARTS) do pin[part] = layer:CreateTexture(nil, "OVERLAY", nil, level) end
		pin.rim:SetColorTexture(0, 0, 0, 0.9)
		pin.art:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		layer.pins[i] = pin
	end
	return pin
end

local GREEN, RED, GOLD = { 0.35, 0.95, 0.40 }, { 1, 0.25, 0.18 }, { 1, 0.82, 0.25 }
local function Put(layer, i, point, x, y, size, s)
	local pin = Pin(layer, i)
	local found = State(s.book) ~= "missing"
	-- L'habillage ne change presque jamais : seule la position suit le joueur.
	if pin.spot ~= s or pin.size ~= size or pin.found ~= found then
		pin.spot, pin.size, pin.found = s, size, found
		pin.rim:SetSize(size * 1.44, size * 1.44)
		pin.edge:SetSize(size * 1.28, size * 1.28)
		pin.edge:SetColorTexture(unpack(found and GREEN or Enemy(s.map) and RED or GOLD))
		pin.art:SetSize(size, size)
		pin.art:SetTexture(C_Item.GetItemIconByID(s.book.item) or ICON)
		pin.art:SetDesaturated(found)
	end
	for _, part in ipairs(PARTS) do
		pin[part]:SetPoint("CENTER", layer, point, x, y)
		pin[part]:Show()
	end
end

local function HideFrom(layer, first)
	for i = first, #layer.pins do
		for _, part in ipairs(PARTS) do layer.pins[i][part]:Hide() end
	end
end

local function Wanted(b) return State(b) == "missing" or not ns.Opt(KEY, "hide") end

local function Describe(s)
	local b, state = s.book, State(s.book)
	GameTooltip:SetText(b.title)
	GameTooltip:AddLine(s.hint, 1, 1, 1, true)
	GameTooltip:AddLine(ZoneName(s.map) .. "  -  " .. LevelText(s.map), 0.72, 0.70, 0.65)
	if Enemy(s.map) then GameTooltip:AddLine(L["Attention : zone de "] .. (HELD[s.map] == "Alliance" and L["l'Alliance"] or L["la Horde"]), 1, 0.42, 0.31) end
	GameTooltip:AddLine(state == "done" and L["Déjà rendu"] or state == "bags" and L["Trouvé, à rendre à "] .. DESKS[Camp()][b.tier == 60 and 2 or 1][1]
		or L["Pas encore trouvé"], 1, 0.82, 0.36)
end

local function Forget()
	hovered = nil
	if tip then tip = false; GameTooltip:Hide() end
end

local function Hover(v)
	local best, near = nil, (13 / v.zoom) ^ 2
	if v.map.ScrollContainer:IsMouseOver() then
		local scale = v.canvas:GetEffectiveScale()
		local cx, cy = GetCursorPosition()
		cx, cy = cx / scale - v.canvas:GetLeft(), cy / scale - v.canvas:GetTop()
		for _, p in ipairs(big.shown) do
			local far = (p.x - cx) ^ 2 + (p.y - cy) ^ 2
			if far < near then best, near = p.spot, far end
		end
	end
	if not best then return Forget() end
	if best == hovered and tip then return end
	hovered = best
	-- Une autre infobulle est déjà là : on ne la remplace pas, mais le clic marche.
	if tip or not GameTooltip:IsShown() then
		tip = true
		GameTooltip:SetOwner(UIParent, "ANCHOR_CURSOR")
		Describe(best)
		GameTooltip:AddLine(L["Clic : me guider jusqu'ici"], 0.45, 0.85, 0.45)
		GameTooltip:Show()
	end
end

local function DrawBig()
	if ns.Opt(KEY, "map") and WorldMapFrame and WorldMapFrame:IsVisible() then
		local v, Project = ns.OpenWorld(big)
		-- Redessiné si la carte ou le zoom change, sinon une fois par seconde.
		local key = v and tostring(v.shown) .. ":" .. tostring(v.stitched) .. ":" .. v.width .. ":" .. v.zoom
		if v and key == big.key and GetTime() < big.at then return Hover(v) end
		big.shown, big.key, big.at = {}, key, GetTime() + 1
		if v then
			for _, b in ipairs(BOOKS) do
				if Wanted(b) then
					for _, s in ipairs(b.spots) do
						local continent, wx, wy = Place(s)
						local x, y
						if continent then x, y = Project(continent, wx, wy) end
						if x and (v.stitched or x >= 0 and x <= v.width and y <= 0 and y >= -v.height) then
							table.insert(big.shown, { x = x, y = y, spot = s })
							Put(big, #big.shown, "TOPLEFT", x, y, 17 / v.zoom, s)
						end
					end
				end
			end
			Hover(v)
		end
	else
		if big.key == false then return end -- déjà effacé
		big.shown, big.key = {}, false
		Forget()
	end
	HideFrom(big, #big.shown + 1)
end

-- Les livres proches du joueur, relevés une fois par seconde : le reste du temps, il n'y a presque rien à faire.
local close, closeAt = {}, 0
local function Close(continent, px, py)
	if GetTime() >= closeAt then
		closeAt = GetTime() + 1
		wipe(close)
		for _, b in ipairs(BOOKS) do
			for _, s in ipairs(b.spots) do
				local c, wx, wy = Place(s)
				if c == continent and math.abs(wx - px) < 600 and math.abs(wy - py) < 600 and Wanted(b) then table.insert(close, s) end
			end
		end
	end
	return close[1] ~= nil
end

local function DrawSmall()
	local n = 0
	-- Aucun livre proche au dernier relevé : même la position du joueur n'est pas demandée.
	if ns.Opt(KEY, "mini") and Minimap:IsVisible() and (close[1] or GetTime() >= closeAt) then
		local continent, px, py = ns.PlayerWorld()
		if continent and Close(continent, px, py) then
			local half, Inside, Project = ns.MiniView(px, py)
			for _, s in ipairs(half and close or {}) do
				local x, y = Project(s.wx, s.wy)
				if Inside(x, y) then
					n = n + 1
					Put(small, n, "CENTER", x, y, 13, s)
				end
			end
		end
	end
	if n > 0 or small.used then HideFrom(small, n + 1) end
	small.used = n > 0
end

-- Un livre, une option ou une zone a changé : on redessine tout de suite.
local function Redraw() closeAt = 0; if big then big.key = nil end end

local function OnMapClick(_, mouse)
	if mouse ~= "LeftButton" or not hovered or not ns.Active(KEY) or IsShiftKeyDown() or IsControlKeyDown() or IsAltKeyDown() then return false end
	Guide(hovered)
	return true
end

local function StartDrawing()
	if driver then return driver:Show() end
	big, small = CreateFrame("Frame"), CreateFrame("Frame", nil, Minimap)
	big.pins, small.pins, big.shown = {}, {}, {}
	small:SetAllPoints(Minimap)
	small:SetFrameLevel(Minimap:GetFrameLevel() + 3)
	driver = CreateFrame("Frame")
	local clock = 0
	driver:SetScript("OnUpdate", function(_, elapsed)
		clock = clock + elapsed
		if clock < 0.1 then return end
		clock = 0
		DrawBig()
		DrawSmall()
	end)
	local function Watch() WorldMapFrame:AddCanvasClickHandler(OnMapClick, 105) end
	if WorldMapFrame then Watch() else EventUtil.ContinueOnAddOnLoaded("Blizzard_WorldMap", Watch) end
end

---------------------------------------------------------------- fenêtre
local function Listing()
	local continent, px, py = ns.PlayerWorld()
	local out = {}
	for _, b in ipairs(BOOKS) do
		if State(b) == view then
			local spot, far = Near(b, continent, px, py)
			-- D'abord ce qui est à ta portée, du plus proche au plus loin ; puis les zones de plus en plus dures ; enfin l'autre camp.
			local gap = Gap(spot.map)
			local rank = (b.doubt and 200 or 0) + (Enemy(spot.map) and 100 or 0) + (gap <= 3 and 0 or gap)
			table.insert(out, { book = b, spot = spot, far = far, rank = view == "missing" and rank or 0 })
		end
	end
	table.sort(out, function(a, b)
		if a.rank ~= b.rank then return a.rank < b.rank end
		if a.far ~= b.far then return a.far < b.far end
		return a.book.order < b.book.order
	end)
	return out
end

local function Refresh()
	if window and window:IsShown() then window.Refresh() end
end

local function Mark(b, value)
	Mine()[b.item] = value
	ns.Sound(value and "IG_MAINMENU_OPTION_CHECKBOX_ON" or "IG_MAINMENU_OPTION_CHECKBOX_OFF")
	Refresh()
end

local function Fill(row, e)
	local b = e.book
	row.entry = e
	row.name:SetText(b.title)
	row.name:SetWidth(WIDTH - (e.far == math.huge and 200 or 160))
	local parts = { ZoneName(e.spot.map) .. (#b.spots > 1 and L[" (2 endroits)"] or "") }
	table.insert(parts, LevelText(e.spot.map))
	if Enemy(e.spot.map) then table.insert(parts, "|cffff4a3a" .. (HELD[e.spot.map] == "Alliance" and L["zone de l'Alliance"] or L["zone de la Horde"]) .. "|r") end
	if b.doubt then table.insert(parts, L["à vérifier"]) end
	row.info:SetText(table.concat(parts, "  -  "))
	row.icon.art:SetTexture(C_Item.GetItemIconByID(b.item) or ICON)
	row.icon.art:SetDesaturated(view == "done")
	row.value:SetText(view == "done" and L["|cff5ad973rendu|r"] or view == "bags" and L["à rendre"]
		or e.far == math.huge and L["autre continent"] or ("%d m"):format(e.far))
end

local function Build()
	window = CreateFrame("Frame", "PixelHubBooksFrame", UIParent)
	window:Hide()
	window:SetSize(WIDTH, 136 + ROWS * ROW + 58)
	window:SetFrameStrata("HIGH")
	window:SetToplevel(true)
	ns.Movable(window, "books", "CENTER", 0, 20)
	ns.Skin(window, true)
	table.insert(UISpecialFrames, "PixelHubBooksFrame")
	window.offset = 0
	ns.Cover(window, "books", 56)
	ns.Emblem(window, 36):SetPoint("TOPRIGHT", -50, -14)
	ns.Icon(window, 40, "INV_Misc_Book_09"):SetPoint("TOPLEFT", 18, -16)
	local title = ns.Title(window, 20)
	title:SetPoint("TOPLEFT", 68, -18)
	title:SetText(L["Livres de bibliothèque"])
	window.sub = ns.Text(window, 12, C.dim)
	window.sub:SetPoint("TOPLEFT", 68, -42)
	ns.Button(window, "X", 26, function() window:Hide() end):SetPoint("TOPRIGHT", -14, -14)

	local track = window:CreateTexture(nil, "ARTWORK")
	track:SetColorTexture(0, 0, 0, 0.55)
	track:SetPoint("TOPLEFT", 18, -70)
	track:SetSize(WIDTH - 36, 8)
	window.fill = window:CreateTexture(nil, "ARTWORK", nil, 1)
	window.fill:SetPoint("LEFT", track, "LEFT")
	window.fill:SetHeight(8)

	local function Tab(key, art, icon, label)
		local tab = ns.PictureTab(window, (WIDTH - 52) / 3, 36, art, icon, label, function()
			view, window.offset = key, 0
			window.Refresh()
		end)
		return tab
	end
	window.tabs = {
		missing = Tab("missing", "minimap", "INV_Misc_Spyglass_03", L["À trouver"]),
		bags = Tab("bags", "spells", "INV_Misc_Bag_08", L["À rendre"]),
		done = Tab("done", "books", "INV_Misc_Book_11", L["Rendus"]),
	}
	window.tabs.missing:SetPoint("TOPLEFT", 18, -90)
	window.tabs.bags:SetPoint("LEFT", window.tabs.missing, "RIGHT", 8, 0)
	window.tabs.done:SetPoint("LEFT", window.tabs.bags, "RIGHT", 8, 0)

	window.rows = {}
	for i = 1, ROWS do
		local row = CreateFrame("Button", nil, window)
		row:SetSize(WIDTH - 36, ROW - 3)
		row:SetPoint("TOPLEFT", 18, -136 - (i - 1) * ROW)
		row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		local shade = row:CreateTexture(nil, "BACKGROUND")
		shade:SetAllPoints()
		shade:SetColorTexture(0, 0, 0, 0.35)
		local glow = row:CreateTexture(nil, "HIGHLIGHT")
		glow:SetAllPoints()
		glow:SetColorTexture(1, 1, 1, 0.07)
		row.icon = ns.Icon(row, 30, "INV_Misc_Book_09")
		row.icon:SetPoint("LEFT", 6, 0)
		row.name = ns.Text(row, 13)
		row.name:SetPoint("TOPLEFT", 46, -6)
		row.name:SetWidth(WIDTH - 190)
		row.name:SetWordWrap(false)
		row.info = ns.Text(row, 11, C.dim)
		row.info:SetPoint("BOTTOMLEFT", 46, 6)
		row.value = ns.Text(row, 13, C.gold, "RIGHT")
		row.value:SetPoint("RIGHT", -10, 0)
		row:SetScript("OnClick", function(self, mouse)
			local e = self.entry
			if mouse == "RightButton" then
				if view ~= "done" then Mark(e.book, view == "missing") end
			elseif view == "missing" then
				Guide(e.spot)
			elseif view == "bags" then
				GuideDesk()
			end
		end)
		row:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			Describe(self.entry.spot)
			if view == "missing" then
				GameTooltip:AddLine(L["Clic : me guider jusqu'ici"], 0.45, 0.85, 0.45)
				GameTooltip:AddLine(L["Clic droit : je l'ai déjà"], 0.45, 0.85, 0.45)
			elseif view == "bags" then
				GameTooltip:AddLine(L["Clic : me guider pour le rendre"], 0.45, 0.85, 0.45)
				GameTooltip:AddLine(L["Clic droit : je ne l'ai pas"], 0.45, 0.85, 0.45)
			end
			GameTooltip:Show()
		end)
		row:SetScript("OnLeave", function() GameTooltip:Hide() end)
		window.rows[i] = row
	end
	window.scene = ns.Banner(window, "books", WIDTH - 36, 190, 0.35, 0.8)
	window.scene:SetPoint("TOPLEFT", 18, -136)
	window.empty = ns.Text(window.scene, 14, C.text, "CENTER")
	window.empty:SetPoint("CENTER")
	window.empty:SetWidth(WIDTH - 90)
	window.go = ns.Button(window, L["Me guider au premier"], 200, function()
		if view == "bags" then return GuideDesk() end
		local e = list[1]
		if not e then return end
		Guide(e.spot)
		if Gap(e.spot.map) > 3 then ns.Print(L["attention, cette zone est encore trop haute pour toi."]) end
	end)
	window.go:SetPoint("BOTTOMLEFT", 18, 14)
	window.hint = ns.Text(window, 11, C.dim, "RIGHT")
	window.hint:SetPoint("BOTTOMRIGHT", -20, 22)

	function window.Refresh()
		list = Listing()
		local n = Counts()
		local got = n.bags + n.done
		window.sub:SetText((L["%d %s sur %d"]):format(got, got > 1 and L["trouvés"] or L["trouvé"], #BOOKS))
		window.fill:SetWidth(math.max(1, (WIDTH - 36) * got / #BOOKS))
		window.fill:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 0.9)
		window.tabs.missing.name:SetText((L["À trouver (%d)"]):format(n.missing))
		window.tabs.bags.name:SetText((L["À rendre (%d)"]):format(n.bags))
		window.tabs.done.name:SetText((L["Rendus (%d)"]):format(n.done))
		for key, tab in pairs(window.tabs) do tab.On(key == view) end
		window.offset = math.max(0, math.min(window.offset, #list - ROWS))
		for i, row in ipairs(window.rows) do
			local e = list[window.offset + i]
			row:SetShown(e ~= nil)
			if e then Fill(row, e) end
		end
		window.scene:SetShown(#list == 0)
		window.empty:SetText(view == "missing" and L["Tu as trouvé tous les livres. Bravo !"]
			or view == "bags" and L["Aucun livre à rendre pour l'instant."] or L["Tu n'as encore rendu aucun livre."])
		window.go:SetShown(#list > 0 and view ~= "done")
		window.go.Label(view == "bags" and L["Me guider pour les rendre"] or L["Me guider au premier"])
		window.hint:SetText(#list > ROWS and L["Molette : suite"] or "")
	end
	window:EnableMouseWheel(true)
	window:SetScript("OnMouseWheel", function(_, delta)
		window.offset = window.offset - delta
		window.Refresh()
	end)
	window:SetScript("OnShow", window.Refresh)
end

function ns.BooksCommand()
	if not ns.Active(KEY) then return ns.Print(L["le module Livres n'est pas actif."]) end
	if not window then Build() end
	window:SetShown(not window:IsShown())
end

---------------------------------------------------------------- événements
local pending = false
local function Later()
	if pending or not ns.Active(KEY) then return end
	pending = true
	C_Timer.After(0.5, function()
		pending = false
		if not ns.Active(KEY) then return end
		Scan()
		Redraw()
		Refresh()
	end)
end
ns.On("BAG_UPDATE_DELAYED", Later)
ns.On("QUEST_TURNED_IN", Later)
ns.On("ZONE_CHANGED_NEW_AREA", Later)

-- Reprend une fois, par personnage, les livres cochés dans HandyNotes - Forever Books (noms internes à cet addon).
local OLD = { defensive = 215815, web = 215816, mummies = 215820, stonewrought = 220349, conjurer = 220353, magma = 228133, anatomy = 209849,
	light = 228135, scourge = 228140, knight = 228138, theocritus = 203755, venomous = 220350, antonidas = 203754, rumi = 208860,
	runes = 209850, ataeric = 210177, digest = 209844, basilisks = 213165, ludite = 215824, sanguine = 220345, apothecary = 208185,
	necromancy = 228141, potatoes = 228132, bewitchments = 209845, goaz = 209848, etiquette = 220348, almanac = 209843, demons = 215817,
	rwl = 215822, northern = 228134, liminal = 220347, tazo = 207972, metal = 220352, fury = 209851, tidesages = 220346, arcanic = 209847,
	baxtan = 208800, dreamers = 209846, geomancy = 215683, kaboom = 228136 }
ns.On("PLAYER_LOGIN", function()
	local old = type(HandyNotes_ForeverBooksCharDB) == "table" and HandyNotes_ForeverBooksCharDB.collected
	if type(old) ~= "table" then return end
	local mine, count = Mine(), 0
	if mine.imported then return end
	mine.imported = true
	for name, got in pairs(old) do
		if got == true and OLD[name] and mine[OLD[name]] == nil then
			mine[OLD[name]] = true
			count = count + 1
		end
	end
	if count > 0 then ns.Print((L["%d livre(s) repris de Forever Books pour ce personnage."]):format(count)) end
end)

ns.NewModule({
	key = KEY,
	icon = "INV_Misc_Book_09",
	art = "mage-arcane",
	group = L["Quêtes et carte"],
	name = L["Livres"],
	desc = L["Les 40 livres de bibliothèque cachés dans le monde : sur la carte, avec guidage, et cochés dès que tu les trouves ou les rends. |cffffd15c/ph livres|r ouvre la liste."],
	default = true,
	conflicts = { "handynotesforeverbooks" },
	options = {
		{ key = "map", name = L["Livres sur la carte"], default = true },
		{ key = "mini", name = L["Livres sur la minicarte"], default = true },
		{ key = "hide", name = L["Cacher ceux que j'ai déjà trouvés"], default = true },
	},
	Changed = Redraw,
	Enable = function()
		StartDrawing()
		Redraw()
		Later()
	end,
	Disable = function()
		if window then window:Hide() end
		driver:Hide()
		Forget()
		HideFrom(big, 1)
		HideFrom(small, 1)
	end,
	BuildPage = function(page, anchor)
		ns.Button(page, L["Ouvrir la liste des livres"], 220, ns.BooksCommand):SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -12)
	end,
})
