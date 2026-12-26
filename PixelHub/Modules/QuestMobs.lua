-- Cibles de quête : un médaillon à gauche de la barre des ennemis qui font avancer une quête, avec le nombre restant.
local _, ns = ...
local L, C = ns.L, ns.C
local KEY = "questmobs"
local IMG = "Interface\\AddOns\\PixelHub\\img\\"
local LINE = Enum.TooltipDataLineType
local STYLES = {
	{ key = "medal", name = L["Médaillon"], kill = "medal_kill", loot = "medal_loot" },
	{ key = "bare", name = L["Épée"], kill = "bare_kill", loot = "bare_loot" },
	{ key = "gem", name = L["Losange"], kill = "gem", loot = "gem" },
}
local SIZES = { { 20, L["Petite"] }, { 26, L["Moyenne"] }, { 34, L["Grande"] } }

local marks, units, waiting = {}, {}, {} -- marque de chaque barre, barres à l'écran, barres à relire
local kinds -- objectif du journal -> "loot" ou "kill"
local queued = false
local AT_ONCE = 8 -- barres relues par image, pour ne pas faire d'à-coup dans une foule

local function Style()
	for _, style in ipairs(STYLES) do
		if style.key == ns.Opt(KEY, "style") then return style end
	end
	return STYLES[1]
end

local function Size() return ns.Opt(KEY, "size") or 26 end

---------------------------------------------------------------- lecture des quêtes
-- Le texte d'un objectif sans ses nombres ni sa ponctuation : l'infobulle et le journal ne l'écrivent pas pareil.
local function Bare(text)
	return (text:gsub("\194\160", ""):gsub("[%d%s%p]", ""))
end

-- Renvoie le texte de tous les objectifs, pour savoir si quelque chose a bougé.
local function ReadLog()
	local all = {}
	kinds = {}
	for i = 1, (C_QuestLog.GetNumQuestLogEntries()) do
		local info = C_QuestLog.GetInfo(i)
		if info and not info.isHeader then
			for _, objective in ipairs(C_QuestLog.GetQuestObjectives(info.questID) or {}) do
				if objective.text then
					kinds[Bare(objective.text)] = objective.type == "item" and "loot" or "kill"
					table.insert(all, objective.text)
				end
			end
		end
	end
	return table.concat(all, "\n")
end

-- Ce que cet ennemi apporte : sorte ("kill", "loot") et nombre restant. Rien s'il ne sert à aucune quête en cours.
-- En groupe, l'infobulle donne aussi les objectifs des autres, sous leur nom : on les saute.
local function Need(unit)
	if not ns.Readable(UnitCanAttack("player", unit)) or ns.Readable(UnitIsPlayer(unit)) ~= false then return end
	local info = C_TooltipInfo.GetUnit(unit)
	local lines = info and ns.Readable(info.lines)
	if not lines then return end
	local mine = true
	for _, line in ipairs(lines) do
		local kind = ns.Readable(line.type)
		if kind == LINE.QuestTitle then
			mine = true
		elseif kind == LINE.QuestPlayer then
			-- Prénom seul, ou suivi du nom de famille.
			local who, first = strtrim(ns.Readable(line.leftText) or ""), ns.Readable((UnitNameUnmodified("player"))) or "?"
			mine = who == UnitName("player") or who:match("^[^%s%-]+") == first
		elseif kind == LINE.QuestObjective and mine then
			local text = ns.Readable(line.leftText)
			if text and (not canaccessvalue or canaccessvalue(line.completed)) and not line.completed then
				local have, need = text:match("(%d+)%s*/%s*(%d+)")
				local left = have and tonumber(need) - tonumber(have)
				if left ~= 0 then
					if not kinds then ReadLog() end
					return kinds[Bare(text)] or "kill", left
				end
			end
		end
	end
end

---------------------------------------------------------------- marque
local function NewMark(parent)
	local mark = CreateFrame("Frame", nil, parent)
	mark.icon = mark:CreateTexture(nil, "ARTWORK")
	mark.icon:SetAllPoints()
	mark.count = mark:CreateFontString(nil, "OVERLAY")
	mark.count:SetPoint("CENTER", mark, "BOTTOMRIGHT", -3, 4)
	mark.pop = mark:CreateAnimationGroup()
	local grow = mark.pop:CreateAnimation("Scale")
	grow:SetScaleFrom(1.5, 1.5)
	grow:SetScaleTo(1, 1)
	grow:SetDuration(0.25)
	local fade = mark.pop:CreateAnimation("Alpha")
	fade:SetFromAlpha(0.3)
	fade:SetToAlpha(1)
	fade:SetDuration(0.25)
	return mark
end

local function Draw(mark, kind, left)
	local size = Size()
	if mark.size ~= size then
		mark.size = size
		mark:SetSize(size, size)
		mark.count:SetFont(STANDARD_TEXT_FONT, size >= 34 and 14 or size >= 26 and 12 or 10, "OUTLINE")
	end
	mark.icon:SetTexture(IMG .. Style()[kind])
	mark.count:SetText(left and ns.Opt(KEY, "count") and left or "")
end

-- À gauche de la barre, ou du symbole de raid ou de la flèche de cible de mUI quand ils occupent déjà la place.
-- Le jeu interdit de mesurer ces cadres (GetPoint, GetWidth...) : on s'y accroche sans rien leur demander d'autre.
local function Place(mark, plate)
	local frame = plate.UnitFrame
	local beside = frame and frame.HealthBarsContainer or plate
	local raid = frame and frame.RaidTargetFrame
	if raid and ns.Readable(raid:IsShown()) then beside = raid end
	-- mUI pose ses flèches sur son propre cadre, rangé dans la barre du jeu.
	local target = (plate.mUIPlate or plate).TargetIndicator
	if target and target.left and ns.Readable(target:IsShown()) and ns.Readable(target.left:IsShown()) then beside = target.left end
	mark:SetParent(frame or plate)
	mark:ClearAllPoints()
	mark:SetPoint("RIGHT", beside, "LEFT", -3, 0)
end

local function Hide(unit)
	local mark = marks[unit]
	if mark then
		mark:Hide()
		mark.kind, mark.left = nil, nil
	end
end

local function Update(unit)
	local plate = C_NamePlate.GetNamePlateForUnit(unit)
	local kind, left
	if plate then kind, left = Need(unit) end
	if not kind then return Hide(unit) end
	local mark = marks[unit]
	if not mark then
		mark = NewMark(plate)
		marks[unit] = mark
	end
	Place(mark, plate)
	Draw(mark, kind, left)
	mark:Show()
	if mark.kind ~= kind or mark.left ~= left then
		mark.kind, mark.left = kind, left
		mark.pop:Stop()
		mark.pop:Play()
	end
end

-- Toutes les barres à relire passent ensemble, une fois que le jeu a fini de les placer.
local Queue
-- unit : une barre ; true : toutes ; rien : seulement celles qui attendent déjà.
function Queue(unit)
	if unit == true then
		for shown in pairs(units) do waiting[shown] = true end
	elseif unit then
		waiting[unit] = true
	end
	if queued or not next(waiting) then return end
	queued = true
	C_Timer.After(0, function()
		queued = false
		local list = waiting
		waiting = {}
		if not ns.Active(KEY) then return end
		local done = 0
		for shown in pairs(list) do
			if units[shown] and done < AT_ONCE then
				done = done + 1
				Update(shown)
			elseif units[shown] then
				waiting[shown] = true
			end
		end
		if next(waiting) then Queue() end
	end)
end

local Follow
ns.On("NAME_PLATE_UNIT_ADDED", function(unit)
	units[unit] = true
	if not ns.Active(KEY) then return end
	Queue(unit)
	-- Une cible qui revient à l'écran : mUI finit sa barre un peu après nous.
	if ns.Readable(UnitIsUnit(unit, "target")) then C_Timer.After(0.2, Follow) end
end)

ns.On("NAME_PLATE_UNIT_REMOVED", function(unit)
	units[unit] = nil
	Hide(unit)
end)

-- Le jeu signale le journal bien plus souvent qu'il ne change : les barres ne sont relues que si un objectif a bougé.
local reading, before = false, nil
for _, event in ipairs({ "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_REMOVED" }) do
	ns.On(event, function()
		if reading or not ns.Active(KEY) then return end
		reading = true
		C_Timer.After(0.2, function()
			reading = false
			if not ns.Active(KEY) then return end
			local now = ReadLog()
			if now ~= before then
				before = now
				Queue(true)
			end
		end)
	end)
end

-- Le symbole de raid et la flèche de mUI, qui suit la cible : on se replace juste après eux.
local moving = false
function Follow()
	if moving or not next(marks) or not ns.Active(KEY) then return end
	moving = true
	C_Timer.After(0.05, function()
		moving = false
		for unit, mark in pairs(marks) do
			local plate = mark.kind and C_NamePlate.GetNamePlateForUnit(unit)
			if plate then Place(mark, plate) end
		end
	end)
end
ns.On("PLAYER_TARGET_CHANGED", Follow)
ns.On("RAID_TARGET_UPDATE", Follow)

---------------------------------------------------------------- page du hub
local samples = {}

local function Repaint()
	for _, sample in ipairs(samples) do Draw(sample, sample.kind, sample.left) end
	Queue(true)
end

local function Set(key, value)
	ns.db.modules[KEY][key] = value
	Repaint()
end

-- Fausse barre d'ennemi, pour voir le résultat tout de suite.
local function Sample(page, anchor, x, name, kind, left)
	local bar = page:CreateTexture(nil, "ARTWORK")
	bar:SetSize(150, 14)
	bar:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", x, -52)
	bar:SetColorTexture(0.70, 0.13, 0.11, 1)
	local edge = page:CreateTexture(nil, "BORDER")
	edge:SetPoint("TOPLEFT", bar, -1, 1)
	edge:SetPoint("BOTTOMRIGHT", bar, 1, -1)
	edge:SetColorTexture(0, 0, 0, 1)
	local label = ns.Text(page, 12, C.text, "CENTER")
	label:SetPoint("BOTTOM", bar, "TOP", 0, 4)
	label:SetText(name)
	local mark = NewMark(page)
	mark:SetPoint("RIGHT", bar, "LEFT", -3, 0)
	mark.kind, mark.left = kind, left
	table.insert(samples, mark)
	return bar
end

ns.NewModule({
	key = KEY,
	icon = "Ability_DualWield",
	art = "warrior-arms",
	group = L["Quêtes et carte"],
	name = L["Cibles de quête"],
	desc = L["Un médaillon à gauche de la barre des ennemis utiles à tes quêtes : épée à tuer, bourse à fouiller, et le nombre qu'il te reste."],
	default = true,
	options = {
		{ key = "count", name = L["Afficher le nombre restant"], default = true },
	},
	Enable = function()
		before = nil
		kinds = nil
		Queue(true)
	end,
	Disable = function() for unit in pairs(marks) do Hide(unit) end end,
	Changed = Repaint,
	BuildPage = function(page, anchor, width)
		local style = ns.Choices(page, anchor, -22, L["Style du signe"], STYLES, function() return Style().key end, function(v) Set("style", v) end)
		local size = ns.Choices(page, style, -24, L["Taille du signe"], SIZES, Size, function(v) Set("size", v) end)
		Sample(page, size, 40, L["À tuer"], "kill", 8)
		Sample(page, size, 260, L["À fouiller"], "loot", 3)
		local note = ns.Text(page, 13, C.dim)
		note:SetPoint("TOPLEFT", size, "BOTTOMLEFT", 0, -92)
		note:SetWidth(width)
		note:SetText(L["Le médaillon disparaît dès que l'objectif est rempli. Les barres des ennemis doivent être affichées (touche V par défaut)."])
		Repaint()
	end,
})
