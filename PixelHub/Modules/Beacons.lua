-- Balises : un dessin lumineux au-dessus de la plante, du filon ou du coffre le plus proche, et leurs emplacements sur les cartes.
-- C'est le jeu qui choisit l'objet : la « cible douce » d'interaction, une seule à la fois, à une vingtaine de mètres.
local _, ns = ...
local L, C = ns.L, ns.C
local KEY = "beacons"
local IMG = "Interface\\AddOns\\PixelHub\\img\\"
local LINES = { h = 182, m = 186, f = 356, s = 393 } -- métier demandé par chaque genre
-- Rendus des dessins : un dossier d'images chacun.
local STYLES = { { "auto", L["Selon le décor"] }, { "paint", L["Peinture"] }, { "gold", L["Orfèvrerie"] }, { "arcane", L["Arcane"] }, { "ink", L["Grimoire"] }, { "dusk", L["Crépuscule"] }, { "abyss", L["Ténèbres"] } }
-- Décors : cadre autour du dessin, avec la pointe et le rendu qui vont avec. mote : ce qui volette autour.
local DECOS = {
	Human = { "deco_human", "human", "paint" }, Dwarf = { "deco_dwarf", "dwarf", "gold" }, NightElf = { "deco_nelf", "nelf", "arcane" }, Gnome = { "deco_gnome", "gnome", "gold" },
	Orc = { "deco_orc", "orc", "dusk" }, Scourge = { "deco_undead", "bone", "abyss" }, Tauren = { "deco_tauren", "tauren", "ink" }, Troll = { "deco_troll", "troll", "dusk" },
	thorns = { "thorns", "dagger", "dusk" }, runes = { nil, "crystal", "arcane", halo = "halo" }, medal = { "medal", "none", "paint", medal = true }, none = { nil, "beam", "paint" },
	xmas = { "deco_xmas", "xmas", "dusk", mote = "flake" }, hallow = { "deco_hallow", "bone", "dusk", mote = "bat" }, dead = { "deco_dead", "bone", "dusk", mote = "petal" },
	brew = { "deco_brew", "wheat", "paint", mote = "bubble" }, fire = { "deco_fire", "fire", "dusk" }, noble = { "deco_noble", "feather", "paint", mote = "petal" },
	love = { "deco_love", "heart", "dusk", mote = "petal" }, lunar = { "deco_lunar", "tassel", "gold" },
}
local LOOKS = {
	{ "auto", L["Ma race"] }, { "Human", L["Humain"] }, { "Dwarf", L["Nain"] }, { "NightElf", L["Elfe de la nuit"] }, { "Gnome", "Gnome" }, { "Orc", "Orc" }, { "Scourge", L["Mort-vivant"] },
	{ "Tauren", "Tauren" }, { "Troll", "Troll" }, { "thorns", L["Ronces"] }, { "runes", L["Runes"] }, { "medal", L["Médaillon"] }, { "none", L["Halo seul"] },
}
local TIPS = {
	{ "auto", L["Selon le décor"] }, { "crystal", L["Cristal"] }, { "arrow", L["Flèche"] }, { "ribbon", L["Vrille"] }, { "beam", L["Rayon"] }, { "dagger", L["Dague"] }, { "talon", L["Serres"] },
	{ "human", L["Épée"] }, { "dwarf", L["Burin"] }, { "nelf", L["Glaive"] }, { "gnome", L["Foreuse"] }, { "orc", L["Hachoir"] }, { "bone", L["Os"] }, { "tauren", L["Plumes"] }, { "troll", L["Lance"] }, { "none", L["Aucune"] },
}
-- Fêtes : dates (mois et jour) où leur décor remplace le mien en automatique.
local FESTS = {
	{ "auto", L["À leur date"] }, { "never", L["Jamais"] }, { "xmas", L["Noël"], 1215, 1302 }, { "lunar", L["Nouvel an lunaire"], 120, 210 }, { "love", L["Saint-Valentin"], 211, 217 },
	{ "noble", L["Printemps"], 320, 420 }, { "fire", L["Feu du solstice"], 621, 705 }, { "brew", L["Fête des brasseurs"], 920, 1006 }, { "hallow", "Halloween", 1018, 1101 }, { "dead", L["Jour des morts"], 1102, 1103 },
}
local TIP = 0.66 -- hauteur de la pointe, en part de la taille du dessin
local SIZES = { { 64, L["Petite"] }, { 84, L["Moyenne"] }, { 108, L["Grande"] } }
local GLOWS = { { 0, L["Éteint"] }, { 0.55, L["Discret"] }, { 1, L["Normal"] }, { 1.6, L["Intense"] } }
local HEIGHTS = { { -25, L["Basse"] }, { 10, L["Moyenne"] }, { 50, L["Haute"] } }
local RED, ORANGE, YELLOW, GREEN, GREY = { 1, 0.27, 0.20 }, { 1, 0.55, 0.18 }, { 1, 0.88, 0.25 }, { 0.35, 0.95, 0.40 }, { 0.72, 0.72, 0.72 }
local GOLD, BLUE = { 1, 0.78, 0.30 }, { 0.45, 0.75, 1 }
-- Réglages du jeu empruntés tant que le module tourne ; les valeurs d'origine sont dans la sauvegarde.
local BORROWED = {
	SoftTargetInteract = "3", SoftTargetInteractArc = "2", SoftTargetInteractRange = "50", SoftTargetInteractRangeIsHard = "0",
	SoftTargetIconGameObject = "1", SoftTargetNameplateInteract = false, -- false : changé objet par objet
}
local REST = 300     -- secondes pendant lesquelles un endroit qu'on vient de récolter disparaît des cartes
local MOST = 500     -- pastilles sur la carte du monde

local known          -- numéro d'objet -> { genre, dessin, compétence }
local skills = {}    -- numéro de métier -> niveau
local current        -- l'objet montré : { genre, art, skill, name, guid }
local beacon, faded  -- notre balise, et la barre du jeu qu'elle cache
local heard = {}     -- objets déjà annoncés par un son
local rested = {}    -- endroits récoltés il y a peu

---------------------------------------------------------------- reconnaître un objet
local function Known(id)
	if not known then
		known = {}
		for _, row in ipairs(ns.BEACONS) do
			for i = 4, #row do known[row[i]] = row end
		end
	end
	return known[id]
end

-- Renvoie si un niveau a changé, puis si un métier a été appris ou oublié.
local function ReadSkills()
	local old, changed, other = skills, false, false
	skills = {}
	for _, i in pairs({ GetProfessions() }) do
		local _, _, rank, _, _, _, line, bonus = GetProfessionInfo(i)
		rank = ns.Readable(rank)
		if line and rank then
			skills[line] = rank + (ns.Readable(bonus) or 0)
			if skills[line] ~= old[line] then changed = true end
			if not old[line] then other = true end
		end
	end
	for line in pairs(old) do
		if not skills[line] then changed, other = true, true end
	end
	return changed, other
end

-- Couleur de la difficulté, comme dans les fenêtres de métier. Rien si l'objet n'est pas récoltable.
local function Difficulty(genre, skill)
	local rank = skills[LINES[genre] or 0]
	if not rank then return end
	local over = rank - skill
	return over < 0 and RED or over < 25 and ORANGE or over < 50 and YELLOW or over < 100 and GREEN or GREY, over >= 0
end

-- La couleur de l'objet s'il faut le montrer.
local function Wanted(genre, skill)
	if genre == "c" then return ns.Opt(KEY, "chest") and GOLD end
	if genre == "q" then return ns.Opt(KEY, "quest") and BLUE end
	if genre == "b" then return ns.Opt(KEY, "mail") and BLUE end
	if genre == "l" then return ns.Opt(KEY, "loot") and GOLD end
	if genre == "f" then return ns.Opt(KEY, "pools") and skills[LINES.f] and BLUE end
	if genre == "o" then return ns.Opt(KEY, "other") and GREY end
	if not skill then return GOLD end
	local color, able = Difficulty(genre, skill)
	if not able and ns.Opt(KEY, "unable") then return end
	return color or GREY
end

local CHESTS = { { "cantine", "lockbox" }, { "footlocker", "lockbox" }, { "strongbox", "lockbox" }, { "coffre", "chest" }, { "chest", "chest" }, { "malle", "chest" }, { "caisse", "crate" }, { "crate", "crate" } }
local function ByName(name)
	local low = name:lower()
	if low:find("tonneau", 1, true) or low:find("barrel", 1, true) then return "c", "barrel" end
	for _, c in ipairs(CHESTS) do
		if low:find(c[1], 1, true) then return "c", c[2] end
	end
	if low:find("mailbox", 1, true) or low:find("te aux lettres", 1, true) then return "b", "mailbox" end
	if low:find("^filon") or low:find("^gisement") or low:find(" vein$") or low:find(" deposit$") then return "m", "iron" end
end

-- Pour l'album : le dessin d'un objet du monde, d'après son identifiant ou son nom.
function ns.BeaconByName(name)
	local genre, art = ByName(name)
	return genre ~= "b" and art or nil
end
function ns.BeaconArt(guid)
	local id = tonumber(guid:match("^GameObject%-%d+%-%d+%-%d+%-%d+%-(%d+)"))
	local row = id and Known(id)
	if row then return row[2] end
	return current and current.guid == guid and ns.BeaconByName(current.name) or nil
end

-- Une bête morte : à dépecer (l'infobulle du jeu le dit), ou encore pleine de butin.
local HIDES = { { 18, "leather_light" }, { 29, "leather_medium" }, { 39, "leather_heavy" }, { 47, "leather_thick" }, { 99, "leather_rugged" } }
local function Corpse(guid)
	if not ns.Readable(UnitIsDead("softinteract")) then return end
	local found = { guid = guid, name = ns.Readable((UnitName("softinteract"))) or "" }
	if CanLootUnit and ns.Readable((CanLootUnit(guid))) then
		found.genre, found.art = "l", "purse"
	elseif skills[LINES.s] then
		local info = C_TooltipInfo.GetUnit("softinteract")
		for _, line in ipairs(info and info.lines or {}) do
			local level = ns.Readable(line.leftText) == UNIT_SKINNABLE_LEATHER and ns.Readable(UnitLevel("softinteract"))
			if level then
				if level < 1 then level = 63 end
				found.genre = "s"
				found.skill = level <= 10 and 1 or level <= 20 and (level - 10) * 10 or level * 5
				for i = #HIDES, 1, -1 do
					if level <= HIDES[i][1] then found.art = HIDES[i][2] end
				end
			end
		end
	end
	if not found.genre then return end
	found.color = Wanted(found.genre, found.skill)
	return found.color and found
end

-- Le jeu sélectionne le flotteur interactif pendant la canalisation du joueur.
local function Bobber(id, name)
    local low = name:lower()
    return id == 35591 or low == "bouchon de pêche" or low == "flotteur de pêche"
        or low == "fishing bobber" or low == "fishing float"
end

local function Look()
	local guid = ns.Readable(UnitGUID("softinteract"))
	if guid and guid:find("^Creature") then return Corpse(guid) end
	local id = guid and tonumber(guid:match("^GameObject%-%d+%-%d+%-%d+%-%d+%-(%d+)"))
	if not id then return end
	local found = { guid = guid, id = id, name = ns.Readable((UnitName("softinteract"))) or "" }
	if Bobber(id, found.name) then
        if not ns.Opt(KEY, "bobber") or not UnitChannelInfo then return end
        local channel = ns.Readable((UnitChannelInfo("player")))
        if not channel or channel ~= C_Spell.GetSpellName(7620) then return end
        found.genre, found.art, found.color = "float", "bobber", BLUE
        return found
    end
    local row = Known(id)
	if row then
		found.genre, found.art, found.skill = row[1], row[2], row[3]
	else
		found.genre, found.art = ByName(found.name)
	end
	if (not found.genre or found.genre == "c") and ns.Readable(C_QuestLog.UnitIsRelatedToActiveQuest("softinteract")) then
		found.genre, found.art = "q", "scroll"
	end
	if not found.genre then found.genre, found.art = "o", "thing" end
	found.color = Wanted(found.genre, found.skill)
	return found.color and found
end

---------------------------------------------------------------- la balise
local function Loop(region, how, build)
	local group = region:CreateAnimationGroup()
	group:SetLooping(how)
	build(group)
	return group
end

-- Éclats du glitter : place (en part de la taille), grosseur, durée, retard.
local GLITTER = {
	{ -0.62, 0.30, 0.22, 1.5, 0.0 }, { 0.55, 0.42, 0.28, 1.9, 0.5 }, { 0.68, -0.12, 0.18, 1.3, 1.1 }, { -0.48, -0.40, 0.24, 1.7, 1.4 }, { 0.10, 0.62, 0.16, 1.4, 0.8 },
	{ -0.20, 0.50, 0.12, 1.2, 1.7 }, { 0.36, -0.48, 0.14, 1.6, 0.2 }, { -0.70, -0.06, 0.13, 1.8, 0.9 }, { 0.30, 0.20, 0.17, 2.1, 1.2 }, { -0.28, 0.08, 0.12, 1.5, 0.4 },
	{ 0.04, -0.58, 0.13, 1.4, 1.6 }, { -0.44, 0.56, 0.11, 1.7, 0.6 },
}

local function Fade(group, from, to, time, wait)
	local fade = group:CreateAnimation("Alpha")
	fade:SetFromAlpha(from)
	fade:SetToAlpha(to)
	fade:SetDuration(time)
	fade:SetStartDelay(wait or 0)
end

local function NewBeacon(parent)
	local b = CreateFrame("Frame", nil, parent)
	local body = CreateFrame("Frame", nil, b)
	body:SetAllPoints()
	b.body = body
	local function Layer(level, sub, image, light)
		local t = body:CreateTexture(nil, level, nil, sub)
        t:SetSnapToPixelGrid(false)
        t:SetTexelSnappingBias(0)
		if image then t:SetTexture(IMG .. image) end
		if light then t:SetBlendMode("ADD") end
		return t
	end
	b.halo = Layer("BACKGROUND", 1, nil, true)
	b.beam = Layer("BACKGROUND", 2, "beam", true)
	b.bloom, b.aura = Layer("BACKGROUND", 3, "glow", true), Layer("ARTWORK", 0, "glow", true)
	b.gold, b.tint = Layer("ARTWORK", 1), Layer("ARTWORK", 2)
	b.ring, b.glass = Layer("ARTWORK", 3), Layer("ARTWORK", 4, "medal_tint")
	b.icon = Layer("ARTWORK", 5)
	b.name = body:CreateFontString(nil, "OVERLAY")
	b.name:SetFont(STANDARD_TEXT_FONT, 14, "OUTLINE")
	b.note = body:CreateFontString(nil, "OVERLAY")
	b.note:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
	b.note:SetPoint("TOP", body, "BOTTOM", 0, -2)
	b.loops = {
		Loop(body, "REPEAT", function(group)
			-- Deux trajets successifs pour éviter le retournement du mode BOUNCE.
			for order, offset in ipairs({ 6, -6 }) do
				local motion = group:CreateAnimation("Translation")
				motion:SetOrder(order)
				motion:SetOffset(0, offset)
				motion:SetDuration(2.8)
				motion:SetSmoothing("IN_OUT")
			end
		end),
		Loop(b.halo, "REPEAT", function(group)
			local turn = group:CreateAnimation("Rotation")
			turn:SetDegrees(-360)
			turn:SetDuration(40)
		end),
	}
	table.insert(b.loops, Loop(b.bloom, "BOUNCE", function(group) Fade(group, 0.35, 1, 1.1) end))
	b.stars, b.motes = {}, {}
	for i, g in ipairs(GLITTER) do
		local star = Layer("OVERLAY", 1, "star", true)
		star:SetAlpha(0)
		b.stars[i] = star
		table.insert(b.loops, Loop(star, "REPEAT", function(group)
			Fade(group, 0, 1, g[4] * 0.35, g[5])
			Fade(group, 1, 0, g[4] * 0.65, g[5] + g[4] * 0.35)
			local turn = group:CreateAnimation("Rotation")
			turn:SetDegrees(50)
			turn:SetDuration(g[4])
			turn:SetStartDelay(g[5])
		end))
	end
	-- Poussière qui monte de l'objet.
	for i = 1, 5 do
		local mote = Layer("OVERLAY", 0, "mote", true)
		mote:SetAlpha(0)
		b.motes[i] = mote
		table.insert(b.loops, Loop(mote, "REPEAT", function(group)
			local time = 1.8 + i * 0.27
			local rise = group:CreateAnimation("Translation")
			rise:SetOffset((i % 3 - 1) * 9, 78)
			rise:SetDuration(time)
			Fade(group, 0, 0.9, time * 0.3)
			Fade(group, 0.9, 0, time * 0.7, time * 0.3)
		end))
	end
	b.enter = b:CreateAnimationGroup()
	Fade(b.enter, 0, 1, 0.22)
	return b
end

local function Festival()
	local wanted = ns.Opt(KEY, "fest") or "auto"
	if wanted == "never" then return end
	if wanted ~= "auto" then return wanted end
	local today = tonumber(date("%m%d"))
	for _, f in ipairs(FESTS) do
		if f[3] and (today >= f[3] and today <= f[4] or today + 1200 <= f[4]) then return f[1] end
	end
end

-- Couronne dorée fixe ; les fêtes gardent leur décor et leur pointe.
local SIGNATURE = { "deco_signature", "crystal", "paint", signature = true }
local function Theme()
    local fest = Festival()
    return fest and DECOS[fest] or SIGNATURE, fest and DECOS[fest][2] or "crystal", "paint"
end
ns.BeaconTheme = Theme

-- Diamètre et opacité du halo, de la lueur pulsée et de la lueur fixe.
local LIGHTS = {
	[0] = { width = 1, halo = 0, pulse = 0, aura = 0 },
	[0.55] = { width = 0.78, halo = 0.18, pulse = 0.10, aura = 0.12 },
	[1] = { width = 1, halo = 0.70, pulse = 0.42, aura = 0.38 },
	[1.6] = { width = 1.28, halo = 1, pulse = 0.95, aura = 0.85 },
}

local function Dress(b, what, size)
	local r, g, bl = unpack(what.color)
	local deco, point, style = Theme()
	local ring, medal = deco[1], deco.medal
	local tip = point == "none" and 0 or size * TIP
	local around = medal and 0.62 or (ring or deco.halo) and 0.70 or 0.52
	local middle = tip + size * around -- centre du dessin, depuis la pointe
	local function Put(t, w, h, y)
		t:SetSize(w, h)
		t:ClearAllPoints()
		t:SetPoint("CENTER", b.body, "BOTTOM", 0, y)
	end
	b:SetSize(size, middle + size * around)
	
	b.halo:SetTexture(IMG .. (deco.halo or "ember"))
	local light = LIGHTS[ns.Opt(KEY, "glow")] or LIGHTS[1]
	local width = size * light.width
	local haloSize = width * (deco.halo and 2.1 or 1.8)
	Put(b.halo, haloSize, haloSize, middle)
	Put(b.bloom, width * 2.7, width * 2.7, middle)
	Put(b.aura, width * 1.5, width * 1.5, middle)
	b.halo:SetShown(light.halo > 0)
	b.bloom:SetShown(light.pulse > 0)
	b.aura:SetShown(light.aura > 0)
	b.halo:SetVertexColor(r, g, bl)
	b.halo:SetAlpha(light.halo)
	b.bloom:SetVertexColor(r, g, bl, light.pulse)
	b.aura:SetVertexColor(0.4 + r * 0.6, 0.4 + g * 0.6, 0.4 + bl * 0.6)
	b.aura:SetAlpha(light.aura)
	b.ring:SetShown(ring ~= nil)
	b.glass:SetShown(medal or false)
	if ring then
		b.ring:SetTexture(IMG .. ring)
		local wide = size * (medal and 1.25 or ring == "thorns" and 1.4 or 1.65)
		Put(b.ring, wide, wide, middle)
		Put(b.glass, wide, wide, middle)
		b.glass:SetVertexColor(r, g, bl)
	end
	local beam, drawn = point == "beam", point ~= "beam" and point ~= "none"
	b.beam:SetShown(beam)
	if beam then Put(b.beam, size, tip * 1.4, tip * 0.62) end
	b.beam:SetVertexColor(r, g, bl, 0.9)
	b.gold:SetShown(drawn and point ~= "crystal")
	b.tint:SetShown(drawn)
	if drawn then
		b.gold:SetTexture(IMG .. "tip_" .. point)
		b.tint:SetTexture(IMG .. "tip_" .. point .. "_tint")
		b.tint:SetVertexColor(r, g, bl)
		Put(b.gold, tip, tip, tip * 0.5)
		Put(b.tint, tip, tip, tip * 0.5)
	end
	b.icon:SetTexture(IMG .. "nodes\\" .. style .. "\\" .. what.art)
	Put(b.icon, size * (medal and 0.80 or 1), size * (medal and 0.80 or 1), middle + (medal and size * 0.10 or 0))
	b.name:ClearAllPoints()
	b.name:SetPoint("BOTTOM", b.body, "BOTTOM", 0, middle + size * (ring and not medal and 0.82 or around + 0.06))
	b.name:SetText(ns.Opt(KEY, "name") and what.name or "")
	b.name:SetTextColor(r, g, bl)
	local rank = skills[LINES[what.genre] or 0]
	local short = what.skill and rank and rank < what.skill
	b.note:SetText(short and (L["Il te faut %d (tu as %d)"]):format(what.skill, rank) or "")
	b.note:SetTextColor(r, g, bl)
	local glitter = ns.Opt(KEY, "glitter")
	for i, star in ipairs(b.stars) do
		local at = GLITTER[i]
		local flying = deco.mote and i % 2 == 1
		star:SetTexture(IMG .. (flying and "mote_" .. deco.mote or "star"))
		star:SetShown(glitter)
		star:SetSize(size * at[3], size * at[3])
		star:ClearAllPoints()
		star:SetPoint("CENTER", b.body, "BOTTOM", size * at[1] * 1.15, middle + size * at[2] * 1.15)
		star:SetVertexColor(0.55 + r * 0.45, 0.55 + g * 0.45, 0.55 + bl * 0.45)
	end
	for i, mote in ipairs(b.motes) do
		mote:SetShown(glitter)
		mote:SetSize(size * 0.10, size * 0.10)
		mote:ClearAllPoints()
		mote:SetPoint("CENTER", b.body, "BOTTOM", size * (i - 3) * 0.17, middle - size * 0.35)
		mote:SetVertexColor(r, g, bl)
	end
	for _, loop in ipairs(b.loops) do
		if not loop:IsPlaying() then loop:Play() end
	end
end

ns.NewBeacon, ns.DressBeacon = NewBeacon, Dress

local previousAlpha
local function Unfade()
	if faded and ns.Readable(faded:GetAlpha()) == 0 then faded:SetAlpha(previousAlpha) end
	faded, previousAlpha = nil, nil
end

-- Le jeu peut recréer la barre ou rétablir son opacité après l'apparition.
local function MaskPlate(plate)
	local frame = plate.UnitFrame
	if frame ~= faded then Unfade() end
	if not frame or frame:IsForbidden() then return end
	local alpha = ns.Readable(frame:GetAlpha())
	if alpha and alpha > 0 then
		faded, previousAlpha = frame, alpha
		frame:SetAlpha(0)
	end
end

local function Clear()
	Unfade()
	if beacon and beacon:IsShown() then
		beacon:Hide()
		for _, loop in ipairs(beacon.loops) do loop:Stop() end
	end
end

-- La barre que le jeu accroche à l'objet donne sa place à l'écran. Elle peut arriver un peu après l'objet.
local function Attach()
	local plate = current and C_NamePlate.GetNamePlateForUnit("softinteract")
	if not plate then return Clear() end
	if not beacon then beacon = NewBeacon(plate) end
	MaskPlate(plate)
	beacon.plate = plate
	beacon:SetParent(plate)
	beacon:ClearAllPoints()
	beacon:SetPoint("BOTTOM", plate, "BOTTOM", 0, ns.Opt(KEY, "height") or 10)
	Dress(beacon, current, ns.Opt(KEY, "size") or 84)
	if beacon.guid ~= current.guid or not beacon:IsShown() then
		beacon.guid = current.guid
		beacon:Show()
		beacon.enter:Stop()
		beacon.enter:Play()
	end
	local now = GetTime()
	local silent = current.genre == "float" and ns.Opt(KEY, "quietBobber")
	if not silent and (heard[current.guid] or 0) < now then ns.Play("beacon") end
	heard[current.guid] = now + 60
end

local function SetGame(name, value)
	if C_CVar.GetCVar(name) and C_CVar.GetCVar(name) ~= value then C_CVar.SetCVar(name, value) end
end

-- Canne en main, le module Pêche a déjà emprunté une partie de ces réglages : on change alors la valeur qu'il rendra.
local function Lent() return ns.db.fishing and ns.db.fishing.cvars or {} end

local function Check()
	if not ns.Active(KEY) then return end
	current = Look()
	-- Barre d'objet seulement pour ce qu'on montre : sinon les cadavres et les bancs en auraient une aussi.
	SetGame("SoftTargetNameplateInteract", current and "1" or ns.db.modules[KEY].kept.SoftTargetNameplateInteract or "0")
	if current then Attach() else Clear() end
end

local function FishingChanged(unit)
    if unit == "player" and ns.Active(KEY) and ns.Opt(KEY, "bobber") then
        C_Timer.After(0, Check)
    end
end
ns.On("UNIT_SPELLCAST_CHANNEL_START", FishingChanged)
ns.On("UNIT_SPELLCAST_CHANNEL_STOP", function(unit)
	if unit == "player" and current and current.genre == "float" then
		current = nil
		Clear()
	end
	FishingChanged(unit)
end)

ns.On("PLAYER_SOFT_INTERACT_CHANGED", function()
	local now = GetTime()
	for guid, at in pairs(heard) do
		if at < now then heard[guid] = nil end
	end
	Check()
end)
ns.On("NAME_PLATE_UNIT_ADDED", function(unit)
	if current and ns.Active(KEY) and ns.Readable(UnitIsUnit(unit, "softinteract")) then C_Timer.After(0, Attach) end
end)
ns.On("NAME_PLATE_UNIT_REMOVED", function(unit)
	if beacon and beacon:IsShown() and C_NamePlate.GetNamePlateForUnit(unit) == beacon.plate then Clear() end
end)
-- Un cadavre fouillé change d'état sans que le jeu change de cible.
ns.On("LOOT_CLOSED", function()
	if ns.Active(KEY) then C_Timer.After(0.3, Check) end
end)
ns.On("SKILL_LINES_CHANGED", function()
	if not ns.Active(KEY) then return end
	-- Le jeu envoie cet événement pour un rien : on ne refait que ce qui a changé.
	local changed, other = ReadSkills()
	if changed then ns.RefreshBeacons(not other) end
end)

---------------------------------------------------------------- emplacements
local zones = {} -- carte -> liste de { genre, dessin, compétence, nom, x, y, continent, wx, wy }

local function Spots(map)
	if zones[map] then return zones[map] end
	local list = {}
	local function Add(row, name, x, y)
		local continent, wx, wy = ns.ToWorld(map, x, y)
		if continent then table.insert(list, { genre = row[1], art = row[2], skill = row[3], name = name, x = x, y = y, continent = continent, wx = wx, wy = wy }) end
	end
	for line, points in (ns.BEACON_SPOTS[map] or ""):gmatch("(%d+):([^|]*)") do
		line = tonumber(line)
		local row = ns.BEACONS[line]
		if skills[LINES[row[1]]] then
			for x, y in points:gmatch("(%d+),(%d+)") do Add(row, ns.BEACON_NAMES[line], x / 1000, y / 1000) end
		end
	end
	for _, own in ipairs(ns.db.nodes and ns.db.nodes[map] or {}) do
		local row = Known(own[1])
		if row and skills[LINES[row[1]] or 0] then Add(row, own[2], own[3], own[4]) end
	end
	zones[map] = list
	return list
end

local function Resting(spot)
	local now = GetTime()
	for i = #rested, 1, -1 do
		local r = rested[i]
		if r.till < now then
			table.remove(rested, i)
		elseif r.art == spot.art and r.continent == spot.continent and (r.wx - spot.wx) ^ 2 + (r.wy - spot.wy) ^ 2 < 45 ^ 2 then
			return true
		end
	end
end

-- Les pastilles à montrer sur cette carte.
local function Visible(map)
	local out = {}
	for _, spot in ipairs(Spots(map)) do
		if Wanted(spot.genre, spot.skill) and not Resting(spot) then table.insert(out, spot) end
	end
	return out
end

-- La zone du joueur, même dans une grotte ou un village qui a sa propre carte.
function ns.PlayerZone()
	local map = ns.Readable(C_Map.GetBestMapForUnit("player"))
	for _ = 1, 3 do
		local info = map and C_Map.GetMapInfo(map)
		if not info or not info.parentMapID or info.mapType <= Enum.UIMapType.Zone then break end
		map = info.parentMapID
	end
	return map
end

-- Récolte réussie : l'endroit se repose, et il est noté s'il manquait.
ns.On("UNIT_SPELLCAST_SUCCEEDED", function(unit, _, spell)
	spell = unit == "player" and ns.Readable(spell)
	if not spell or not ns.Active(KEY) or not current or not LINES[current.genre] then return end
	local name = C_Spell.GetSpellName(spell)
	if not name or name ~= C_Spell.GetSpellName(2366) and name ~= C_Spell.GetSpellName(2575) then return end
	local map = ns.PlayerZone()
	local continent, wx, wy = ns.PlayerWorld()
	local pos = map and continent and C_Map.GetPlayerMapPosition(map, "player")
	if not pos then return end
	table.insert(rested, { art = current.art, continent = continent, wx = wx, wy = wy, till = GetTime() + REST })
	for _, spot in ipairs(Spots(map)) do
		if spot.art == current.art and (spot.wx - wx) ^ 2 + (spot.wy - wy) ^ 2 < 60 ^ 2 then return ns.RefreshBeacons(true) end
	end
	local x, y = pos:GetXY()
	ns.db.nodes = ns.db.nodes or {}
	ns.db.nodes[map] = ns.db.nodes[map] or {}
	table.insert(ns.db.nodes[map], { current.id, current.name, math.floor(x * 1000 + 0.5) / 1000, math.floor(y * 1000 + 0.5) / 1000 })
	ns.RefreshBeacons()
end)

---------------------------------------------------------------- pastilles sur les cartes
local big, small, driver
local near, nearAt, used = {}, 0, 0 -- emplacements proches, prochain relevé, pastilles montrées sur la minicarte
local lastX, lastY, lastRadius, lastFacing
local drawn, zoomed
local tip -- l'emplacement dont l'infobulle est ouverte

local function Dot(layer, i, art)
	local dot = layer.dots[i]
	if not dot then
		dot = layer:CreateTexture(nil, "OVERLAY")
		layer.dots[i] = dot
	end
	if dot.art ~= art then
		dot.art = art
		dot:SetTexture(IMG .. "pins\\" .. art)
	end
	return dot
end

local function HideFrom(layer, first)
	for i = first, #layer.dots do layer.dots[i]:Hide() end
end

-- Les emplacements proches sont relevés une fois par seconde. Entre deux, rien n'est refait si le joueur n'a pas bougé,
-- et sa position n'est même pas demandée s'il n'y a rien autour.
local function Around(continent, px, py)
	wipe(near)
	local map = continent and ns.PlayerZone()
	for _, spot in ipairs(map and Spots(map) or {}) do
		if spot.continent == continent and math.abs(spot.wx - px) < 450 and math.abs(spot.wy - py) < 450
			and Wanted(spot.genre, spot.skill) and not Resting(spot) then table.insert(near, spot) end
	end
end

local function DrawSmall()
	local n, late = 0, GetTime() >= nearAt
	if not near[1] and not late then return end
	if late then nearAt = GetTime() + 1 end
	if ns.Opt(KEY, "mini") and next(skills) and Minimap:IsVisible() then
		local continent, px, py = ns.PlayerWorld()
		if late or not continent then Around(continent, px, py) end
		if near[1] then
			local radius, facing = C_Minimap.GetViewRadius(), ns.Readable(GetPlayerFacing())
			if not late and px == lastX and py == lastY and radius == lastRadius and facing == lastFacing then return end
			lastX, lastY, lastRadius, lastFacing = px, py, radius, facing
			local half, Inside, Project = ns.MiniView(px, py)
			for _, spot in ipairs(half and near or {}) do
				local x, y = Project(spot.wx, spot.wy)
				if Inside(x, y) then
					n = n + 1
					local dot = Dot(small, n, spot.art)
					dot:SetPoint("CENTER", small, "CENTER", x, y)
					if n > used then
						dot:SetSize(16, 16)
						dot:Show()
					end
					if n == 60 then break end
				end
			end
		end
	else
		wipe(near)
	end
	for i = n + 1, used do small.dots[i]:Hide() end
	used = n
end

local function Untip()
	if tip then
		tip = nil
		GameTooltip:Hide()
	end
end

local function Hover(view)
	local best, close = nil, (9 / view.zoom) ^ 2
	if view.map.ScrollContainer:IsMouseOver() then
		local scale = view.canvas:GetEffectiveScale()
		local cx, cy = GetCursorPosition()
		cx, cy = cx / scale - view.canvas:GetLeft(), cy / scale - view.canvas:GetTop()
		for _, p in ipairs(big.shown) do
			local far = (p.x - cx) ^ 2 + (p.y - cy) ^ 2
			if far < close then best, close = p.spot, far end
		end
	end
	if not best then return Untip() end
	if best == tip and GameTooltip:IsShown() then return end
	if tip or not GameTooltip:IsShown() then
		tip = best
		GameTooltip:SetOwner(UIParent, "ANCHOR_CURSOR")
		GameTooltip:SetText(best.name, unpack(Wanted(best.genre, best.skill) or GREY))
		if best.skill > 1 then GameTooltip:AddLine((L["Compétence demandée : %d"]):format(best.skill), 1, 1, 1) end
		GameTooltip:Show()
	end
end

local function DrawBig()
	if not ns.Opt(KEY, "map") or not next(skills) or not WorldMapFrame or not WorldMapFrame:IsVisible() then
		if drawn then HideFrom(big, 1) end
		drawn = nil
		return Untip()
	end
	local view, Project = ns.OpenWorld(big)
	if not view or not view.shown then return end
	local key = view.shown .. ":" .. tostring(view.stitched) .. ":" .. view.width
	if key ~= drawn then
		drawn, zoomed = key, nil
		big.shown = {}
		local info = C_Map.GetMapInfo(view.shown)
		for _, spot in ipairs(info and info.mapType == Enum.UIMapType.Zone and Visible(view.shown) or {}) do
			if #big.shown >= MOST then break end
			local x, y = Project(spot.continent, spot.wx, spot.wy)
			if x then
				table.insert(big.shown, { x = x, y = y, spot = spot })
				local dot = Dot(big, #big.shown, spot.art)
				dot:SetPoint("CENTER", big, "TOPLEFT", x, y)
				dot:Show()
			end
		end
		HideFrom(big, #big.shown + 1)
	end
	if view.zoom ~= zoomed then
		zoomed = view.zoom
		for i = 1, #big.shown do big.dots[i]:SetSize(15 / view.zoom, 15 / view.zoom) end
	end
	Hover(view)
end

-- keep : les emplacements n'ont pas changé, seulement ce qui se repose.
function ns.RefreshBeacons(keep)
	if not keep then wipe(zones) end
	drawn, nearAt = "", 0
end

---------------------------------------------------------------- page du hub
local samples = {}
local function Repaint()
	for _, s in ipairs(samples) do Dress(s, s.what, 84) end
	ns.RefreshBeacons()
	Check()
end

local function Set(key, value)
	ns.db.modules[KEY][key] = value
	Repaint()
end

ns.NewModule({
	key = KEY,
	icon = "INV_Misc_Flower_02",
	art = "druid-restoration",
	group = L["Quêtes et carte"],
	name = L["Balises"],
	desc = L["Un dessin lumineux au-dessus de la plante, du filon, du coffre ou de la bête à dépecer tout proche, dans la couleur de sa difficulté. Plantes, filons et bancs de poissons sont aussi sur les cartes."],
	default = true,
	conflicts = { "fallenglow" },
	options = {
		{ key = "name", name = L["Afficher le nom"], default = true },
		{ key = "glitter", name = L["Glitter"], default = true },
		{ key = "unable", name = L["Cacher ce que je ne peux pas récolter"], default = true },
		{ key = "chest", name = L["Coffres, caisses, tonneaux et livres"], default = true },
		{ key = "pools", name = L["Bancs de poissons et débris flottants"], default = true },
		{ key = "bobber", name = L["Mon bouchon de pêche"], default = true },
		{ key = "quietBobber", name = L["Couper le son de la balise du bouchon"], default = false },
		{ key = "quest", name = L["Objets de quête"], default = true },
		{ key = "mail", name = L["Boîtes aux lettres"], default = true },
		{ key = "loot", name = L["Cadavres encore pleins de butin"], default = false },
		{ key = "other", name = L["Autres objets (sièges, portes…)"], default = false },
		{ key = "mini", name = L["Emplacements sur la minicarte"], default = true },
		{ key = "map", name = L["Emplacements sur la carte"], default = true },
	},
	Changed = Repaint,
	Enable = function()
		local db, lent = ns.db.modules[KEY], Lent()
		db.kept = db.kept or {}
		for name, value in pairs(BORROWED) do
			local now = C_CVar.GetCVar(name)
			if now then
				if db.kept[name] == nil then db.kept[name] = lent[name] or now end
				if value and lent[name] then lent[name] = value elseif value then SetGame(name, value) end
			end
		end
		ReadSkills()
		ns.RefreshBeacons()
		if not driver then
			big, small = CreateFrame("Frame"), CreateFrame("Frame", nil, Minimap)
			big.dots, small.dots, big.shown = {}, {}, {}
			small:SetAllPoints(Minimap)
			small:SetFrameLevel(Minimap:GetFrameLevel() + 2)
			driver = CreateFrame("Frame")
			local clock = 0
			driver:SetScript("OnUpdate", function(_, elapsed)
				clock = clock + elapsed
				if clock < 0.05 then return end
				clock = 0
				if current and beacon and beacon:IsShown() then
					local plate = C_NamePlate.GetNamePlateForUnit("softinteract")
					if plate ~= beacon.plate or ns.Readable(UnitGUID("softinteract")) ~= beacon.guid then
						Clear()
					else
						MaskPlate(plate)
					end
				end
				DrawBig()
				DrawSmall()
			end)
		end
		driver:Show()
		big:Show()
		small:Show()
		Check()
	end,
	Disable = function()
		current = nil
		Clear()
		driver:Hide()
		big:Hide()
		small:Hide()
		Untip()
		local db, lent = ns.db.modules[KEY], Lent()
		for name, value in pairs(db.kept or {}) do
			-- Même valeur que la nôtre : laissée par un addon du même genre (FallenGlow). On rend celle du jeu.
			if value == BORROWED[name] then value = C_CVar.GetCVarDefault(name) or value end
			if lent[name] then lent[name] = value else SetGame(name, value) end
		end
		db.kept = nil
	end,
	BuildPage = function(page, anchor)
		local function Pick(label, list, key, default, column, line)
			local row = ns.Picker(page, label, list, function() return ns.Opt(KEY, key) or default end, function(v) Set(key, v) end)
			row:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", column * 540, -14 - line * 36)
		end
		Pick(L["Fêtes"], FESTS, "fest", "auto", 0, 0)
		Pick(L["Hauteur"], HEIGHTS, "height", 10, 1, 0)
        Pick(L["Éclat"], GLOWS, "glow", 1, 0, 1)
		ns.Button(page, L["Ouvrir l'album"], 220, ns.AlbumCommand):SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 540, -50)
		for i, what in ipairs({
			{ genre = "h", art = "mageroyal", color = GREEN, name = L["Rare"] },
			{ genre = "m", art = "copper", color = YELLOW, name = L["Probable"] },
			{ genre = "m", art = "truesilver", color = ORANGE, name = L["Point assuré"] },
			{ genre = "c", art = "chest", color = GOLD, name = L["Coffre"] },
		}) do
			local s = NewBeacon(page)
			s:SetPoint("BOTTOM", page, "TOPLEFT", 360 + i * 175, -505)
			s.what = what
			table.insert(samples, s)
			Dress(s, what, 84)
		end
	end,
})
