-- Courrier : tout récupérer d'un clic, et une liste de destinataires (rerolls, favoris, récents).
local _, ns = ...
local L = ns.L
local C = ns.C
local KEY = "mail"
local WIDTH, ROWS, ROW = 210, 15, 21
local RECENT_MAX = 8
local panel, take, gold, state, list, input
local kinds, nothing = {}, nil -- boutons « joindre par catégorie »
local KINDS = 10
local rows, scroll, hovered = {}, 0, nil

---------------------------------------------------------------- carnet d'adresses
-- { alts = { [nom] = { class, realm, faction } }, favorites = { nom = true }, recent = { nom, ... } }
local function Book()
	local book = ns.db.mail or {}
	ns.db.mail = book
	book.alts, book.favorites, book.recent = book.alts or {}, book.favorites or {}, book.recent or {}
	return book
end

-- Dans Forever, un personnage a un prénom et un nom de famille : le courrier a besoin des deux.
local function FullName()
	local first, surname = UnitNameUnmodified("player")
	first, surname = ns.Readable(first), ns.Readable(surname)
	if not first then return end
	if not surname or surname == "" then return first, first end
	return first .. Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR .. surname, first
end

local function Remember()
	local name, first = FullName()
	if not name then return end
	local book = Book()
	if book.version ~= 2 then
		-- Avant la v0.6.2, seul le prénom était retenu : ces rerolls reviendront, complets, à leur prochaine connexion.
		book.version = 2
		for alt in pairs(book.alts) do
			if not alt:find("%s") then book.alts[alt] = nil end
		end
	end
	if first ~= name then book.alts[first] = nil end
	if first ~= name and book.favorites[first] then book.favorites[first], book.favorites[name] = nil, true end
	local _, class = UnitClass("player")
	book.alts[name] = { class = class, realm = GetRealmName(), faction = UnitFactionGroup("player") }
	return name
end

local function Entries()
	local book, me = Book(), (FullName())
	local entries, seen = {}, { [me or ""] = true }
	local function Section(title, names)
		if #names == 0 then return end
		table.insert(entries, { header = title })
		for _, name in ipairs(names) do table.insert(entries, { name = name }) end
	end
	local function Sorted(set, Keep)
		local names = {}
		for name, info in pairs(set) do
			if not seen[name] and Keep(info) then table.insert(names, name) end
		end
		table.sort(names)
		for _, name in ipairs(names) do seen[name] = true end
		return names
	end
	local realm, faction = GetRealmName(), UnitFactionGroup("player")
	Section(L["Favoris"], Sorted(book.favorites, function() return true end))
	Section(L["Mes rerolls"], Sorted(book.alts, function(a) return a.realm == realm and a.faction == faction end))
	local recent = {}
	for _, name in ipairs(book.recent) do
		if not seen[name] then table.insert(recent, name) end
	end
	Section(L["Récents"], recent)
	return entries
end

local function AddRecent(name)
	local recent = Book().recent
	for i = #recent, 1, -1 do
		if recent[i] == name then table.remove(recent, i) end
	end
	table.insert(recent, 1, name)
	recent[RECENT_MAX + 1] = nil
end

local function DrawList()
	local entries, book = Entries(), Book()
	scroll = math.max(0, math.min(scroll, #entries - ROWS))
	for i, row in ipairs(rows) do
		local e = entries[i + scroll]
		row.entry = e
		row:SetShown(e ~= nil)
		if e and e.header then
			row.text:SetText(e.header)
			row.text:SetTextColor(unpack(C.gold))
			row.star:SetText("")
			row.glow:Hide()
		elseif e then
			local alt = book.alts[e.name]
			local color = alt and RAID_CLASS_COLORS[alt.class]
			row.text:SetText("   " .. e.name)
			row.text:SetTextColor(unpack(color and { color.r, color.g, color.b } or C.text))
			row.star:SetText((book.favorites[e.name] or hovered == row) and "*" or "")
			row.star:SetTextColor(unpack(book.favorites[e.name] and C.gold or C.dim))
			row.glow:SetShown(hovered == row)
		end
	end
	list.empty:SetShown(#entries == 0)
end

local function OnRowClick(row, button)
	local name = row.entry and row.entry.name
	if not name then return end
	if button == "RightButton" then
		local book = Book()
		if IsShiftKeyDown() then
			-- Oublier complètement ce nom.
			book.favorites[name], book.alts[name] = nil, nil
			for i = #book.recent, 1, -1 do
				if book.recent[i] == name then table.remove(book.recent, i) end
			end
		else
			book.favorites[name] = not book.favorites[name] and true or nil
		end
		return DrawList()
	end
	if not SendMailFrame:IsShown() then MailFrameTab_OnClick(nil, 2) end
	SendMailNameEditBox:SetText(name)
	SendMailSubjectEditBox:SetFocus()
end

---------------------------------------------------------------- récupération
local job -- { index, goldOnly, items, money, failed, tries, wait }

local function State(text)
	if state then state:SetText(text) end
end

local function Finish(reason)
	local j = job
	if not j then return end
	job = nil
	C_Mail.SetOpeningAll(false)
	take.Label(L["Tout récupérer"])
	State(reason or L["Terminé."])
	-- L'or arrive un instant après le dernier courrier.
	C_Timer.After(0.7, function()
		local won, parts = GetMoney() - j.money, {}
		if j.items > 0 then table.insert(parts, (L["%d objet%s"]):format(j.items, j.items > 1 and "s" or "")) end
		if won > 0 then table.insert(parts, C_CurrencyInfo.GetCoinTextureString(won)) end
		local text = #parts > 0 and L["Récupéré : "] .. table.concat(parts, L[" et "]) .. "." or L["Rien à récupérer."]
		local shown, total = GetInboxNumItems()
		local cod = 0
		for i = 1, shown do
			if (select(6, GetInboxHeaderInfo(i)) or 0) > 0 then cod = cod + 1 end
		end
		if cod > 0 then text = text .. (L[" %d contre remboursement laissé%s."]):format(cod, cod > 1 and "s" or "") end
		if total > shown then text = text .. (L[" Encore %d courriers à venir."]):format(total - shown) end
		ns.Print((reason and reason .. " " or "") .. text)
		if not job then State(text) end
	end)
end

local function NextAttachment(index)
	for slot = ATTACHMENTS_MAX_RECEIVE, 1, -1 do
		if HasInboxItem(index, slot) then
			local _, id = GetInboxItem(index, slot)
			if not (id and job.failed[id]) then return slot end
		end
	end
end

-- On remonte depuis le dernier courrier : quand l'un disparaît, les suivants à traiter ne bougent pas.
local function Step()
	local j = job
	while j.index >= 1 do
		local _, _, _, _, money, cod, _, count, _, _, _, _, isGM = GetInboxHeaderInfo(j.index)
		local slot
		-- Jamais les contre remboursement ni les messages des MJ : à ouvrir soi-même.
		if not (cod and cod > 0) and not isGM and j.tries < 12 then
			if money and money > 0 then
				j.tries, j.wait = j.tries + 1, 0.15
				return TakeInboxMoney(j.index)
			end
			slot = not j.goldOnly and count and count > 0 and NextAttachment(j.index)
			if slot then
				if C_Container.CalculateTotalNumberOfFreeBagSlots() <= (ns.Opt(KEY, "reserve") and 2 or 0) then
					return Finish(L["Sacs pleins."])
				end
				j.tries, j.wait = j.tries + 1, 0.15
				return TakeInboxItem(j.index, slot)
			end
		end
		j.index, j.tries = j.index - 1, 0
	end
	Finish()
end

local function Tick(_, elapsed)
	if not job then return end
	job.wait = job.wait - elapsed
	if job.wait > 0 then return end
	if C_Mail.IsCommandPending() then job.wait = 0.1 return end
	Step()
end

local function Collect(goldOnly)
	if job then return Finish(L["Arrêté."]) end
	job = { index = (GetInboxNumItems()), goldOnly = goldOnly, items = 0, money = GetMoney(), failed = {},
		tries = 0, wait = 0 }
	C_Mail.SetOpeningAll(true)
	take.Label(L["Arrêter"])
	State(L["Récupération en cours..."])
end

ns.On("MAIL_SUCCESS", function(item)
	if job and item then job.items, job.tries = job.items + 1, 0 end
end)
ns.On("MAIL_FAILED", function(item)
	if job and item then job.failed[item] = true end
end)

---------------------------------------------------------------- joindre par catégorie
-- Les composants sont séparés par type (tissu, cuir, herbe...), le reste par grande famille.
local FAMILIES = {}
for _, name in ipairs({ "Consumable", "Weapon", "Armor", "Gem", "Reagent", "Recipe", "ItemEnhancement" }) do
	FAMILIES[Enum.ItemClass[name]] = true
end

-- Ce qui peut partir par courrier : ni lié, ni gris, ni déjà joint.
local function Sendable()
	local groups, order = {}, {}
	for bag = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS or 4 do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if info and not info.isBound and not info.isLocked and (info.quality or 1) > 0 then
				local _, _, _, _, icon, class, sub = C_Item.GetItemInfoInstant(info.itemID)
				local goods = class == Enum.ItemClass.Tradegoods
				if goods or FAMILIES[class] then
					local id = goods and 100 + sub or class
					local g = groups[id]
					if not g then
						local label = goods and C_Item.GetItemSubClassInfo(class, sub) or C_Item.GetItemClassInfo(class)
						g = { id = id, label = label or L["Divers"], icon = icon, count = 0, places = {} }
						groups[id] = g
						table.insert(order, g)
					end
					g.count = g.count + info.stackCount
					table.insert(g.places, { bag, slot })
				end
			end
		end
	end
	table.sort(order, function(a, b)
		if (a.id >= 100) ~= (b.id >= 100) then return a.id >= 100 end -- composants d'abord
		return a.id < b.id
	end)
	return order
end

local function DrawKinds()
	local groups = Sendable()
	for i, b in ipairs(kinds) do
		local g = groups[i]
		b.group = g
		b:SetShown(g ~= nil)
		if g then
			b.icon.art:SetTexture(g.icon)
			b.count:SetText(g.count)
		end
	end
	nothing:SetShown(#groups == 0)
end

local function FreeSlot()
	for i = 1, ATTACHMENTS_MAX_SEND do
		if not HasSendMailItem(i) then return i end
	end
end

local function Attach(group)
	if not group or GetCursorInfo() then return end
	local left = 0
	for _, place in ipairs(group.places) do
		local slot = FreeSlot()
		if slot then
			C_Container.PickupContainerItem(place[1], place[2])
			ClickSendMailItemButton(slot)
			ClearCursor() -- si le jeu a refusé l'objet, il retourne dans le sac
		else
			left = left + 1
		end
	end
	if left > 0 then ns.Print((L["courrier plein : il reste %d pile%s de « %s »."]):format(left, left > 1 and "s" or "", group.label)) end
end

local function DetachAll()
	for i = 1, ATTACHMENTS_MAX_SEND do
		if HasSendMailItem(i) then ClickSendMailItemButton(i, true) end
	end
end

---------------------------------------------------------------- panneau
-- Le haut du panneau suit l'onglet : récupérer, ou joindre.
local function Mode()
	local sendingTab = SendMailFrame:IsShown()
	take:SetShown(not sendingTab)
	gold:SetShown(not sendingTab)
	state:SetShown(not sendingTab)
	panel.attach:SetShown(sendingTab)
	if sendingTab then DrawKinds() end
end

local function AddFavorite()
	local name = strtrim(input:GetText())
	-- Champ vide : on prend le nom déjà écrit dans « À ».
	if name == "" and SendMailFrame:IsShown() then name = strtrim(SendMailNameEditBox:GetText()) end
	input:SetText("")
	input:ClearFocus()
	if name == "" then return end
	Book().favorites[name] = true
	scroll = 0
	DrawList()
end

-- Courriers qui expirent dans moins de trois jours.
local function Summary()
	if job then return end
	local shown, total = GetInboxNumItems()
	local urgent = 0
	for i = 1, shown do
		local _, _, _, _, money, _, days, count = GetInboxHeaderInfo(i)
		if days and days < 3 and ((money or 0) > 0 or (count or 0) > 0) then urgent = urgent + 1 end
	end
	local text = total == 0 and L["Aucun courrier."] or (L["%d courrier%s."]):format(total, total > 1 and "s" or "")
	if urgent > 0 then text = text .. (L["\n|cffff8c4d%d expire%s bientôt !|r"]):format(urgent, urgent > 1 and "nt" or "") end
	State(text)
end

local function Build()
	panel = CreateFrame("Frame", nil, MailFrame)
	panel:SetSize(WIDTH, 506)
	panel:SetPoint("TOPLEFT", MailFrame, "TOPRIGHT", 12, 0)
	panel:EnableMouse(true)
	ns.Skin(panel, true)
	panel:SetScript("OnUpdate", Tick)
	panel:SetScript("OnHide", function() if job then Finish(L["Arrêté."]) end end)

	local title = ns.Title(panel, 20, nil, "CENTER")
	title:SetPoint("TOP", 0, -15)
	title:SetText(L["Courrier"])
	ns.Cover(panel, "mail", 40)
	ns.Icon(panel, 26, "INV_Letter_15"):SetPoint("TOPLEFT", 12, -12)
	ns.Emblem(panel, 30):SetPoint("TOPRIGHT", -10, -10)

	take = ns.MainButton(panel, L["Tout récupérer"], WIDTH - 24, function() Collect(false) end)
	take:SetPoint("TOP", 0, -54)
	gold = ns.Button(panel, L["Or seulement"], WIDTH - 24, function() Collect(true) end)
	gold:SetPoint("TOP", take, "BOTTOM", 0, -5)
	state = ns.Text(panel, 11, C.dim)
	state:SetPoint("TOPLEFT", 14, -126)
	state:SetWidth(WIDTH - 26)

	panel.attach = CreateFrame("Frame", nil, panel)
	panel.attach:SetPoint("TOPLEFT", 12, -50)
	panel.attach:SetSize(WIDTH - 24, 92)
	local caption = ns.Text(panel.attach, 11, C.dim)
	caption:SetPoint("TOPLEFT", 1, 0)
	caption:SetText(L["Joindre tous les objets d'un type"])
	nothing = ns.Text(panel.attach, 12, C.dim)
	nothing:SetPoint("TOPLEFT", 1, -22)
	nothing:SetText(L["Rien à envoyer dans tes sacs."])
	for i = 1, KINDS do
		local b = CreateFrame("Button", nil, panel.attach)
		b:SetSize(34, 34)
		b:SetPoint("TOPLEFT", ((i - 1) % 5) * 38, -17 - math.floor((i - 1) / 5) * 38)
		b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		b.icon = ns.Icon(b, 34, "INV_Misc_Bag_08")
		b.icon:SetPoint("CENTER")
		b.count = ns.Text(b.icon, 11, C.text, "RIGHT")
		b.count:SetPoint("BOTTOMRIGHT", -2, 2)
		b:SetScript("OnClick", function(self, button)
			if button == "RightButton" then DetachAll() else Attach(self.group) end
		end)
		b:SetScript("OnEnter", function(self)
			if not self.group then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(self.group.label)
			GameTooltip:AddLine(L["Clic : tout joindre"], 1, 1, 1)
			GameTooltip:AddLine(L["Clic droit : vider les pièces jointes"], 1, 1, 1)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		kinds[i] = b
	end

	-- Ajouter un favori à la main.
	local field = CreateFrame("Frame", nil, panel)
	field:SetPoint("BOTTOMLEFT", 12, 13)
	field:SetSize(WIDTH - 58, 26)
	ns.Skin(field)
	input = CreateFrame("EditBox", nil, field)
	input:SetPoint("TOPLEFT", 8, 0)
	input:SetPoint("BOTTOMRIGHT", -6, 0)
	input:SetAutoFocus(false)
	input:SetMaxLetters(77)
	input:SetFont(STANDARD_TEXT_FONT, 12, "")
	input:SetTextColor(unpack(C.text))
	local ghost = ns.Text(field, 12, C.dim)
	ghost:SetPoint("LEFT", 8, 0)
	ghost:SetText(L["Ajouter un nom..."])
	local function Ghost() ghost:SetShown(input:GetText() == "" and not input:HasFocus()) end
	input:SetScript("OnTextChanged", Ghost)
	input:SetScript("OnEditFocusGained", Ghost)
	input:SetScript("OnEditFocusLost", Ghost)
	input:SetScript("OnEnterPressed", AddFavorite)
	input:SetScript("OnEscapePressed", input.ClearFocus)
	local add = ns.Button(panel, "+", 26, AddFavorite)
	add:SetPoint("LEFT", field, "RIGHT", 6, 0)

	SendMailFrame:HookScript("OnShow", Mode)
	SendMailFrame:HookScript("OnHide", Mode)

	list = CreateFrame("Frame", nil, panel)
	list:SetPoint("BOTTOM", 0, 46)
	list:SetSize(WIDTH - 20, ROWS * ROW)
	list:EnableMouseWheel(true)
	list:SetScript("OnMouseWheel", function(_, delta) scroll = scroll - delta; DrawList() end)
	list.empty = ns.Text(list, 12, C.dim)
	list.empty:SetPoint("TOPLEFT", 6, -6)
	list.empty:SetWidth(WIDTH - 32)
	list.empty:SetText(L["Connecte-toi une fois avec chacun de tes rerolls : ils apparaîtront ici tout seuls. Pour un ami, écris son nom en bas."])
	for i = 1, ROWS do
		local row = CreateFrame("Button", nil, list)
		row:SetSize(WIDTH - 20, ROW)
		row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW)
		row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		row.glow = row:CreateTexture(nil, "BACKGROUND")
		row.glow:SetAllPoints()
		row.glow:SetColorTexture(1, 0.75, 0.25, 0.15)
		row.text = ns.Text(row, 13)
		row.text:SetPoint("LEFT", 6, 0)
		row.star = ns.Text(row, 16, C.gold, "RIGHT")
		row.star:SetPoint("RIGHT", -8, -3)
		row:SetScript("OnClick", OnRowClick)
		row:SetScript("OnEnter", function(self)
			hovered = self
			DrawList()
			if self.entry and self.entry.name then
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:SetText(self.entry.name)
				GameTooltip:AddLine(L["Clic : lui écrire"], 1, 1, 1)
				GameTooltip:AddLine(L["Clic droit : ajouter ou retirer des favoris"], 1, 1, 1)
				GameTooltip:AddLine(L["Maj + clic droit : retirer de la liste"], 1, 1, 1)
				GameTooltip:Show()
			end
		end)
		row:SetScript("OnLeave", function()
			hovered = nil
			DrawList()
			GameTooltip:Hide()
		end)
		rows[i] = row
	end
end

local function Open()
	if not ns.Active(KEY) or not MailFrame then return end
	if not panel then Build() end
	Remember()
	scroll = 0
	panel:Show()
	DrawList()
	Summary()
	Mode()
end

ns.On("MAIL_SHOW", Open)
local function RefreshKinds()
	if panel and panel:IsVisible() and SendMailFrame:IsShown() then DrawKinds() end
end
ns.On("BAG_UPDATE_DELAYED", RefreshKinds)
ns.On("MAIL_SEND_INFO_UPDATE", RefreshKinds)
ns.On("MAIL_CLOSED", function() if job then Finish(L["Arrêté."]) end end)
ns.On("MAIL_INBOX_UPDATE", function() if panel and panel:IsVisible() then Summary() end end)

---------------------------------------------------------------- envoi
local sending
ns.On("PLAYER_LOGIN", function()
	hooksecurefunc("SendMail", function(name) sending = ns.Readable(name) end)
end)

ns.On("MAIL_SEND_SUCCESS", function()
	local name = sending
	sending = nil
	if not name or name == "" or not ns.Active(KEY) then return end
	AddRecent(name)
	if panel and panel:IsVisible() then
		DrawList()
		if ns.Opt(KEY, "keep") then
			-- Le jeu vide le champ juste après l'envoi.
			C_Timer.After(0.1, function()
				if SendMailFrame:IsShown() and SendMailNameEditBox:GetText() == "" then SendMailNameEditBox:SetText(name) end
			end)
		end
	end
end)

ns.NewModule({
	key = KEY,
	icon = "INV_Letter_02",
	art = "mage-fire",
	group = L["Échanges"],
	name = L["Courrier"],
	desc = L["Un panneau à côté de la boîte aux lettres : tout récupérer d'un clic, joindre par type d'objet, et tes rerolls, favoris et destinataires récents."],
	default = true,
	conflicts = { "posty", "postal" },
	options = {
		{ key = "reserve", name = L["Garder 2 places libres dans les sacs"], default = true },
		{ key = "keep", name = L["Garder le destinataire après un envoi"], default = false },
	},
	Enable = Remember,
	Disable = function() if panel then panel:Hide() end end,
})
