-- Quêtes inédites : signale les quêtes qui n'existaient pas dans le WoW Classic d'origine.
local _, ns = ...
local L = ns.L
local KEY = "newquests"
local STAR = "Interface\\AddOns\\PixelHub\\new"
local TEAL = { 0.30, 0.85, 0.90 }
local stars = {}  -- [ligne de texte] = étoile
local panels = {} -- habillage des pages de la fenêtre de quête
local list

local function IsNew(id)
	if not id or id <= 0 then return false end
	local ranges = ns.VanillaQuestRanges
	local low, high = 1, #ranges
	while low <= high do
		local middle = math.floor((low + high) / 2)
		if id < ranges[middle][1] then
			high = middle - 1
		elseif id > ranges[middle][2] then
			low = middle + 1
		else
			return false
		end
	end
	return true
end

-- Une étoile à la fin du nom. Le texte du jeu n'est pas modifié.
local function Mark(owner, text, show)
	local star = stars[text]
	if not show then
		if star then star:Hide() end
		return
	end
	if not star then
		star = owner:CreateTexture(nil, "OVERLAY")
		star:SetTexture(STAR)
		star:SetSize(13, 13)
		stars[text] = star
	end
	star:ClearAllPoints()
	star:SetPoint("TOPLEFT", text, "TOPLEFT", math.min(text:GetUnboundedStringWidth(), text:GetWidth()) + 2, 1)
	star:Show()
end

---------------------------------------------------------------- fenêtre du donneur de quête
local function PaintWindow()
	local new = ns.Active(KEY) and ns.Opt(KEY, "window") and IsNew(ns.Readable(GetQuestID()))
	for _, name in ipairs({ "QuestFrameDetailPanel", "QuestFrameProgressPanel", "QuestFrameRewardPanel" }) do
		local panel = _G[name]
		if new and panel and panel.Bg and not panels[name] then
			local art = CreateFrame("Frame", nil, panel)
			art:SetAllPoints(panel.Bg)
			art:SetFrameLevel(panel:GetFrameLevel())
			local tint = art:CreateTexture(nil, "BORDER", nil, 7)
			tint:SetTexture("Interface\\Buttons\\WHITE8X8")
			tint:SetAllPoints()
			tint:SetGradient("VERTICAL", CreateColor(TEAL[1], TEAL[2], TEAL[3], 0.45), CreateColor(TEAL[1], TEAL[2], TEAL[3], 0))
			local label = ns.Text(art, 13, TEAL, "RIGHT")
			label:SetPoint("BOTTOMRIGHT", art, "TOPRIGHT", -26, 9)
			label:SetText(L["Quête inédite"])
			local star = art:CreateTexture(nil, "OVERLAY")
			star:SetTexture(STAR)
			star:SetSize(18, 18)
			star:SetPoint("LEFT", label, "RIGHT", 3, 0)
			panels[name] = art
		end
		if panels[name] then panels[name]:SetShown(new) end
	end
end
for _, event in ipairs({ "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE" }) do
	ns.On(event, PaintWindow)
end

---------------------------------------------------------------- journal et suivi à l'écran
local function PaintLog()
	if not QuestScrollFrame or not QuestScrollFrame.titleFramePool then return end
	local on = ns.Active(KEY) and ns.Opt(KEY, "log")
	for button in QuestScrollFrame.titleFramePool:EnumerateActive() do
		Mark(button, button.Text, on and IsNew(button.questID))
	end
end

local function PaintTracker()
	local on = ns.Active(KEY) and ns.Opt(KEY, "tracker")
	for _, module in ipairs({ QuestObjectiveTracker or false, CampaignQuestObjectiveTracker or false }) do
		if module and module.usedBlocks then
			for _, blocks in pairs(module.usedBlocks) do
				for id, block in pairs(blocks) do
					if block.HeaderText then Mark(block, block.HeaderText, on and type(id) == "number" and IsNew(id)) end
				end
			end
		end
	end
end

local queued = false
local function Later()
	if queued then return end
	queued = true
	C_Timer.After(0, function()
		queued = false
		PaintTracker()
	end)
end

local function Paint()
	PaintWindow()
	PaintLog()
	PaintTracker()
end

ns.On("PLAYER_LOGIN", function()
	if QuestLogQuests_Update then hooksecurefunc("QuestLogQuests_Update", PaintLog) end
	for _, module in ipairs({ QuestObjectiveTracker or false, CampaignQuestObjectiveTracker or false }) do
		if module and module.EndLayout then hooksecurefunc(module, "EndLayout", Later) end
	end
end)

---------------------------------------------------------------- page du hub
local function Summary()
	local names, total = {}, 0
	for i = 1, (C_QuestLog.GetNumQuestLogEntries()) do
		local info = C_QuestLog.GetInfo(i)
		if info and not info.isHeader and not info.isHidden then
			total = total + 1
			if IsNew(info.questID) then table.insert(names, info.title) end
		end
	end
	if #names == 0 then return (L["Aucune quête inédite dans ton journal (%d quêtes)."]):format(total) end
	return (L["|cffffd15cDans ton journal : %d inédite%s sur %d|r\n\n%s"]):format(#names, #names > 1 and "s" or "", total, table.concat(names, "\n"))
end

ns.NewModule({
	key = KEY,
	icon = "INV_Scroll_03",
	art = "druid-restoration",
	group = L["Quêtes et carte"],
	name = L["Quêtes inédites"],
	desc = L["Une étoile turquoise signale les quêtes créées pour WoW Forever, absentes du jeu d'origine."],
	default = true,
	conflicts = { "foreverquesttint" },
	options = {
		{ key = "window", name = L["Teinter la fenêtre du donneur de quête"], default = true },
		{ key = "log", name = L["Étoile dans le journal de quêtes"], default = true },
		{ key = "tracker", name = L["Étoile dans le suivi à l'écran"], default = true },
	},
	Changed = Paint, Enable = Paint, Disable = Paint,
	BuildPage = function(page, anchor, width)
		list = ns.Text(page, 13, ns.C.text)
		list:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -14)
		list:SetWidth(width)
		list:SetText(Summary())
		page:SetScript("OnShow", function() list:SetText(Summary()) end)
	end,
})
