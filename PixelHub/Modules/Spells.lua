-- Sorts : met les nouveaux rangs sur les barres d'action et montre ce que ton maître pourra t'apprendre.
-- La liste vient de ce que LevelUp.lua a lu chez le maître de classe (ns.TrainerList).
local _, ns = ...
local L = ns.L
local C = ns.C
local KEY = "spells"
local LAST_SLOT = 500 -- Forever a des barres au-delà des 180 emplacements habituels
local LINES, PER_LINE = 6, 8
local page -- partie « sorts à venir » de la page du hub

---------------------------------------------------------------- livre de sorts
local function Rank(id, subName)
	if not subName or subName == "" then subName = C_Spell.GetSpellSubtext(id) end
	return subName and tonumber(subName:match("%d+"))
end

-- nom -> meilleur rang connu { id, rank, slot }
local function Book()
	local best, bank = {}, Enum.SpellBookSpellBank.Player
	for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
		local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
		for slot = info and info.itemIndexOffset + 1 or 1, info and info.itemIndexOffset + info.numSpellBookItems or 0 do
			local item = C_SpellBook.GetSpellBookItemInfo(slot, bank)
			if item and item.itemType == Enum.SpellBookItemType.Spell and item.spellID then
				local rank = Rank(item.spellID, item.subName)
				if rank and (not best[item.name] or rank > best[item.name].rank) then
					best[item.name] = { id = item.spellID, rank = rank, slot = slot }
				end
			end
		end
	end
	return best
end

---------------------------------------------------------------- barres d'action
local function Place(slot, spell)
	C_SpellBook.PickupSpellBookItem(spell.slot, Enum.SpellBookSpellBank.Player)
	local placed = GetCursorInfo() == "spell"
	if placed then PlaceAction(slot) end
	ClearCursor()
	return placed
end

-- Remplace sur les barres les rangs dépassés que Wanted(id) accepte. Renvoie le nombre d'emplacements changés.
local function Upgrade(book, Wanted)
	local total, done = 0, {}
	for slot = 1, LAST_SLOT do
		local ok, kind, id = pcall(GetActionInfo, slot)
		if ok and kind == "spell" and id and Wanted(id) then
			local name = C_Spell.GetSpellName(id)
			local best, rank = name and book[name], Rank(id)
			if best and rank and best.rank > rank and Place(slot, best) then
				total = total + 1
				done[name] = best.rank
			end
		end
	end
	for name, rank in pairs(done) do ns.Print((L["%s : rang %d mis sur tes barres."]):format(name, rank)) end
	return total
end

local known         -- livre au dernier passage
local outdated = {} -- rangs qui viennent d'être dépassés

local function Apply()
	if not next(outdated) or InCombatLockdown() then return end -- repris à la fin du combat
	if GetCursorInfo() then return C_Timer.After(1, Apply) end  -- tu déplaces quelque chose
	Upgrade(Book(), function(id) return outdated[id] end)
	wipe(outdated)
end

local queued = false
local function Scan()
	queued = false
	local book = Book()
	if not next(book) then return end
	-- Seul l'ancien meilleur rang est remplacé : un rang plus bas, gardé exprès sur tes barres, y reste.
	if known and ns.Active(KEY) and ns.Opt(KEY, "bars") then
		for name, best in pairs(book) do
			local old = known[name]
			if old and best.rank > old.rank then outdated[old.id] = true end
		end
	end
	known = book
	Apply()
	if page and page:IsVisible() then page.Refresh() end
end

local function Queue()
	if queued then return end
	queued = true
	C_Timer.After(0.5, Scan)
end
ns.On("PLAYER_LOGIN", Queue)
ns.On("SPELLS_CHANGED", Queue)
ns.On("LEARNED_SPELL_IN_SKILL_LINE", Queue)
ns.On("PLAYER_REGEN_ENABLED", Apply)

---------------------------------------------------------------- sorts à venir
local function Learned(id, book)
	if C_SpellBook.IsSpellKnownOrInSpellBook(id) then return true end
	local name = C_Spell.GetSpellName(id)
	local best, rank = name and book[name], Rank(id)
	return best ~= nil and rank ~= nil and best.rank >= rank
end

-- Lignes à afficher : un niveau par ligne (ou plusieurs s'il y a beaucoup de sorts).
local function Upcoming()
	local mine, book, groups = UnitLevel("player"), Book(), {}
	for id, info in pairs(ns.TrainerList()) do
		if not Learned(id, book) then
			local level = info.level > mine and info.level or 0 -- 0 : à apprendre maintenant
			groups[level] = groups[level] or { level = level, cost = 0, spells = {} }
			groups[level].cost = groups[level].cost + info.cost
			table.insert(groups[level].spells, { id = id, icon = info.icon, cost = info.cost, level = info.level })
		end
	end
	local order, lines = {}, {}
	for _, g in pairs(groups) do table.insert(order, g) end
	table.sort(order, function(a, b) return a.level < b.level end)
	for _, g in ipairs(order) do
		table.sort(g.spells, function(a, b) return a.level < b.level or a.level == b.level and a.id < b.id end)
		for first = 1, #g.spells, PER_LINE do
			table.insert(lines, { group = g, first = first })
		end
	end
	return lines
end

local function BuildList(parent, anchor, width)
	page = CreateFrame("Frame", nil, parent)
	page:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -44)
	page:SetSize(width, 26 + LINES * 36)
	page.title = ns.Text(page, 13, C.gold)
	page.title:SetPoint("TOPLEFT")
	page.hint = ns.Text(page, 11, C.dim, "RIGHT")
	page.hint:SetPoint("TOPRIGHT")
	page.empty = ns.Text(page, 13, C.dim)
	page.empty:SetPoint("TOPLEFT", 0, -26)
	page.empty:SetWidth(width)
	page.offset, page.rows = 0, {}
	for i = 1, LINES do
		local row = CreateFrame("Frame", nil, page)
		row:SetSize(width, 34)
		row:SetPoint("TOPLEFT", 0, -22 - (i - 1) * 36)
		row.label = ns.Text(row, 13)
		row.label:SetPoint("LEFT")
		row.cost = ns.Text(row, 12, C.dim, "RIGHT")
		row.cost:SetPoint("RIGHT")
		row.icons = {}
		for n = 1, PER_LINE do
			local b = CreateFrame("Button", nil, row)
			b:SetSize(30, 30)
			b:SetPoint("LEFT", 92 + (n - 1) * 34, 0)
			b.icon = ns.Icon(b, 30, "INV_Misc_QuestionMark")
			b.icon:SetPoint("CENTER")
			b:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:SetSpellByID(self.spell.id)
				GameTooltip:AddLine((L["Niveau %d   %s"]):format(self.spell.level, C_CurrencyInfo.GetCoinTextureString(self.spell.cost)), 1, 0.82, 0.36)
				GameTooltip:Show()
			end)
			b:SetScript("OnLeave", function() GameTooltip:Hide() end)
			row.icons[n] = b
		end
		page.rows[i] = row
	end

	function page.Refresh()
		local lines = Upcoming()
		local most = math.max(0, #lines - LINES)
		page.offset = math.max(0, math.min(page.offset, most))
		page.title:SetText(L["Chez ton maître"])
		page.hint:SetText(most > 0 and L["Molette pour voir la suite"] or "")
		page.empty:SetText(#lines > 0 and "" or next(ns.TrainerList()) and L["Tu as tout appris."]
			or L["Parle une fois à ton maître de classe avec ce personnage : ses sorts s'afficheront ici."])
		for i, row in ipairs(page.rows) do
			local line = lines[page.offset + i]
			row:SetShown(line ~= nil)
			if line then
				local g, first = line.group, line.first == 1
				row.label:SetText(not first and "" or g.level == 0 and L["Maintenant"] or L["Niveau "] .. g.level)
				row.label:SetTextColor(unpack(g.level == 0 and C.good or C.text))
				row.cost:SetText(first and C_CurrencyInfo.GetCoinTextureString(g.cost) or "")
				for n, b in ipairs(row.icons) do
					b.spell = g.spells[line.first + n - 1]
					b:SetShown(b.spell ~= nil)
					if b.spell then b.icon.art:SetTexture(b.spell.icon) end
				end
			end
		end
	end
	page:EnableMouseWheel(true)
	page:SetScript("OnMouseWheel", function(_, delta)
		page.offset = page.offset - delta
		page.Refresh()
	end)
	page:SetScript("OnShow", page.Refresh)
	page.Refresh()
end

ns.NewModule({
	key = KEY,
	icon = "Spell_Fire_FlameBolt",
	art = "warlock-destruction",
	group = L["Personnage"],
	name = L["Sorts"],
	desc = L["Quand tu apprends un nouveau rang, il remplace l'ancien sur tes barres. En dessous : tes prochains sorts et leur prix."],
	default = true,
	conflicts = { "autorankup" },
	options = { { key = "bars", name = L["Mettre les nouveaux rangs sur mes barres"], default = false } },
	BuildPage = function(parent, anchor, width)
		local all = ns.Button(parent, L["Tout passer au meilleur rang"], 230, function()
			if InCombatLockdown() then return ns.Print(L["impossible en combat."]) end
			ClearCursor()
			if Upgrade(Book(), function() return true end) == 0 then ns.Print(L["tes barres ont déjà les meilleurs rangs."]) end
		end)
		all:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -8)
		BuildList(parent, anchor, width)
	end,
})
