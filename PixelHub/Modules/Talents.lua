-- Projection locale à 60. Les seules écritures concernent le brouillon et les réglages de Pixel-Hub.
local _, ns = ...
local L, C, data = ns.L, ns.C, ns.TalentData
local KEY, MAX, WIDTH, HEIGHT = "talents", 51, 980, 680
local classes = { "WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","SHAMAN","MAGE","WARLOCK","DRUID" }
local roles = {
	WARRIOR = { L["Dégâts"], L["Dégâts"], L["Tank"] },
	PALADIN = { L["Soins"], L["Tank"], L["Dégâts"] },
	HUNTER = { L["Dégâts"], L["Dégâts"], L["Dégâts"] },
	ROGUE = { L["Dégâts"], L["Dégâts"], L["Dégâts"] },
	PRIEST = { L["Soins"], L["Soins"], L["Dégâts"] },
	SHAMAN = { L["Dégâts"], L["Dégâts"], L["Soins"] },
	MAGE = { L["Dégâts"], L["Dégâts"], L["Dégâts"] },
	WARLOCK = { L["Dégâts"], L["Dégâts"], L["Dégâts"] },
	DRUID = { L["Dégâts"], L["Félin"], L["Soins"], L["Ours"] },
}
local function ClassName(key)
	return ns.french and data[key].name or key:sub(1,1) .. key:sub(2):lower()
end
local function TreeName(tree) return ns.french and tree[1] or tree[2] end
local function Name(t)
	return (ns.french and t[7] ~= "" and t[7]) or (ns.french and C_Spell.GetSpellName(t[5])) or t[6]
end

-- Le code WoWSims a un chiffre par talent, de gauche à droite puis de haut en bas.
-- Les zéros de fin sont facultatifs. Un arbre central vide conserve les deux tirets.
local function Decode(class, code)
	if type(code) ~= "string" or not code:match("^[0-5%-]*$") then return end
	local plan = {}
	for part in (code .. "-"):gmatch("(%d*)%-") do
		local tree = class.trees[#plan+1]
		if not tree or #part > #tree[4] then return end
		local ranks = {}
		for i = 1, #tree[4] do ranks[i] = tonumber(part:sub(i,i)) or 0 end
		plan[#plan+1] = ranks
	end
	while #plan < 3 do
		local ranks = {}
		for i = 1, #class.trees[#plan+1][4] do ranks[i] = 0 end
		plan[#plan+1] = ranks
	end
	return plan
end

local function Encode(plan)
	local parts = {}
	for t, ranks in ipairs(plan) do parts[t] = table.concat(ranks):gsub("0+$","") end
	return (table.concat(parts,"-"):gsub("%-+$",""))
end

-- Recalculer les 3 arbres après chaque essai, y compris les paliers qui
-- dépendent du point retiré. Deux talents de la même rangée peuvent être liés.
local function Check(class, plan)
	if not plan then return nil, L["Modèle illisible"] end
	local total, sums = 0, {}
	for t, tree in ipairs(class.trees) do
		local ranks, nodes = plan[t], tree[4]
		local spent, above, row = 0, 0, -1
		for i, node in ipairs(nodes) do
			local tier, maximum, parent, rank = node[1], node[3], node[4], ranks[i]
			if row ~= tier then above, row = spent, tier end
			if rank < 0 or rank > maximum then return nil, L["Rang impossible"] end
			if rank > 0 then
				if above < tier * 5 then
					return nil, (L["%s demande %d points dans les rangées précédentes."]):format(Name(node), tier*5)
				end
				if parent > 0 and ranks[parent] < nodes[parent][3] then
					return nil, (L["%s demande le rang maximal de %s."]):format(Name(node), Name(nodes[parent]))
				end
			end
			spent = spent + rank
		end
		sums[t], total = spent, total + spent
	end
	if total > MAX then return nil, L["Les 51 points sont déjà répartis."] end
	return total, sums
end

local function Change(class, plan, t, i, delta)
	local ranks = plan[t]
	local old = ranks[i]
	ranks[i] = old + delta
	local total, reason = Check(class, plan)
	if not total then ranks[i] = old end
	return total, reason
end

local function Model(class, index)
	local goal = Decode(class, class.models[index][3])
	assert(Check(class, goal) == MAX, class.name .. " #" .. index)
	return goal
end

local function Free(tree, ranks, node)
	local n = 0
	for i, other in ipairs(tree[4]) do
		if other[1] < node[1] then n = n + ranks[i] end
	end
	local p = node[4]
	return n >= node[1]*5 and (p == 0 or ranks[p] == tree[4][p][3])
end

local window
local drafts = {}
local current, class, draft, target
local function SelectClass(key)
	current, class = key, data[key]
	if not drafts[key] then
		local plan = Decode(class, ns.db.talentPlans and ns.db.talentPlans[key])
		if not Check(class, plan) then plan = Decode(class, "") end
		drafts[key] = { points = plan, index = 1, history = {} }
	end
	draft = drafts[key]
	target = Model(class, draft.index)
end

local function Remember(code)
	local past = draft.history
	if #past == 64 then table.remove(past,1) end
	past[#past+1] = code
end

local function Replace(plan)
	local old = Encode(draft.points)
	if old ~= Encode(plan) then Remember(old); draft.points = plan end
	window.Refresh()
end

local function Edit(t, i, delta)
	local old = Encode(draft.points)
	local ok, why = Change(class, draft.points, t, i, delta)
	if ok then Remember(old) end
	window.Refresh(not ok and why or nil)
end

local function Total(ranks)
	local n = 0
	for _, v in ipairs(ranks) do n = n+v end
	return n
end

local function Text(parent, x, y, width, size, color, justify)
	local f = ns.Text(parent, size, color, justify)
	f:SetPoint("TOPLEFT", x, -y)
	f:SetWidth(width)
	f:SetWordWrap(false)
	return f
end

local function Tooltip(b)
	local n = b.node
	if not n then return end
	local tree = class.trees[b.branch]
	local rank = draft.points[b.branch][b.index]
	local want = target[b.branch][b.index]
	local spell = n[8][math.min(n[3],rank+1)] or n[5]
	GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
	if GameTooltip.SetSpellByID then GameTooltip:SetSpellByID(spell) else GameTooltip:SetText(Name(n)) end
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine(("%s    %d/%d"):format(Name(n),rank,n[3]),1,0.82,0.36)
	GameTooltip:AddLine((L["Rang du modèle : %d"]):format(want),0.50,0.87,1)
	if n[1] > 0 then GameTooltip:AddLine((L["%d points requis dans les rangées précédentes"]):format(n[1]*5),1,1,1,true) end
	if n[4] > 0 then
		local p = tree[4][n[4]]
		GameTooltip:AddLine((L["Prérequis : %s au rang %d"]):format(Name(p),p[3]),1,0.82,0.36,true)
	end
	GameTooltip:Show()
end

-- Une case par position utilisée, partagée entre les classes. Les chiffres
-- indiquent toujours le rang simulé, même lorsqu'un modèle est sélectionné.
local function Node(panel, tree, index)
	local b = CreateFrame("Button", nil, panel)
	b:SetSize(42,42)
	b.branch, b.index = tree, index
	b:RegisterForClicks("LeftButtonUp","RightButtonUp")
	b.edge = b:CreateTexture(nil,"BACKGROUND")
	b.edge:SetAllPoints()
	b.pic = b:CreateTexture(nil,"ARTWORK")
	b.pic:SetPoint("TOPLEFT",2,-2)
	b.pic:SetSize(38,38)
	b.pic:SetTexCoord(0.07,0.93,0.07,0.93)
	local glow = b:CreateTexture(nil,"HIGHLIGHT")
	glow:SetAllPoints()
	glow:SetColorTexture(1,1,1,0.20)
	local rank = b:CreateTexture(nil,"OVERLAY")
	rank:SetSize(32,16)
	rank:SetPoint("BOTTOMRIGHT",4,-4)
	rank:SetColorTexture(0.025,0.02,0.02,0.98)
	b.rank = ns.Text(b,12,C.text,"CENTER")
	b.rank:SetPoint("CENTER",rank,"CENTER",0,0)
	b.goal = ns.Text(b,12,C.gold,"CENTER")
	b.goal:SetPoint("TOPLEFT",-2,3)
	local badge = b:CreateTexture(nil,"OVERLAY")
	badge:SetSize(16,16)
	badge:SetPoint("CENTER",b.goal)
	badge:SetColorTexture(0.02,0.04,0.065,0.96)
	b.badge = badge
	b:SetScript("OnEnter", Tooltip)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	b:SetScript("OnClick", function(self, button)
		Edit(self.branch,self.index,button == "RightButton" and -1 or 1)
		if self:IsMouseOver() then Tooltip(self) end
	end)
	return b
end

local function Panel(index)
	local panel = CreateFrame("Frame", nil, window)
	panel:SetSize(308,414)
	panel:SetPoint("TOPLEFT",18+(index-1)*318,-175)
	ns.Skin(panel,false,0.83)
	panel.header = ns.PictureTab(panel,298,44,"spells","INV_Misc_QuestionMark","",function()
		window.Choose(index)
	end)
	panel.header:SetPoint("TOPLEFT",5,-5)
	panel.total = ns.Text(panel.header,18,C.gold,"RIGHT")
	panel.total:SetPoint("TOPRIGHT",panel.header,-10,-11)
	panel.rows = {}
	for r=0,6 do
		local n = Text(panel,8,68+r*49,24,11,C.dim,"RIGHT")
		n:SetText(r*5)
		panel.rows[r+1] = n
	end
	panel.nodes = {}
	return panel
end

local function FocusModel(which)
	draft.index = which
	target = Model(class,which)
	window.Refresh()
end

local function Build()
	window = CreateFrame("Frame","PixelHubTalentsFrame",UIParent)
	window:Hide()
	window:SetSize(WIDTH,HEIGHT)
	window:SetFrameStrata("HIGH")
	window:SetToplevel(true)
	ns.Movable(window,KEY,"CENTER",0,0)
	ns.Skin(window,true)
	ns.Cover(window,KEY,64)
	table.insert(UISpecialFrames,"PixelHubTalentsFrame")
	ns.Icon(window,40,"INV_Misc_Book_09"):SetPoint("TOPLEFT",20,-14)
	local title = ns.Title(window,22)
	title:SetPoint("TOPLEFT",74,-14)
	title:SetText(L["Simulateur de talents"])
	local subtitle = Text(window,74,42,495,12,C.dim)
	subtitle:SetText(L["Niveau 60   •   Simulation sans effet sur ton personnage"])
	local points = Text(window,564,15,312,19,C.gold,"RIGHT")
	local balance = Text(window,562,40,314,13,C.text,"RIGHT")
	ns.Emblem(window,36):SetPoint("TOPRIGHT",-53,-15)
	ns.Button(window,"X",27,function() window:Hide() end):SetPoint("TOPRIGHT",-15,-18)
	window.classes, window.panels = {}, {}
	for i,k in ipairs(classes) do
		local b = ns.Button(window,ClassName(k),100,function()
			SelectClass(k)
			window.Refresh()
		end)
		b:SetPoint("TOPLEFT",18+(i-1)*105,-77)
		window.classes[k] = b
	end
	local model = Text(window,20,118,190,11,C.dim)
	local spec = Text(window,20,135,420,18,C.gold)
	local note = Text(window,526,135,230,12,C.dim,"RIGHT")
	for i,arrow in ipairs({"<",">"}) do
		local b = ns.Button(window,arrow,30,function()
			FocusModel((draft.index-1+(i==1 and -1 or 1)) % #class.models+1)
		end)
		b:SetPoint("TOPLEFT",445+(i-1)*35,-126)
	end
	local source = Text(window,525,118,230,12,C.dim,"RIGHT")
	window.load = ns.MainButton(window,L["Charger le modèle"],192,function()
		Replace(Decode(class,class.models[draft.index][3]))
	end)
	window.load:SetPoint("TOPRIGHT",-18,-119)
	for t=1,3 do window.panels[t] = Panel(t) end
	local feedback = Text(window,20,601,942,13,C.dim)
	local help = Text(window,20,637,472,12,C.text)
	help:SetText(L["Clic gauche : ajouter un point. Clic droit : en retirer un."])
	window.undo = ns.Button(window,L["Annuler"],94,function()
		local prev = table.remove(draft.history)
		if prev then draft.points = Decode(class,prev); window.Refresh() end
	end)
	window.undo:SetPoint("TOPLEFT",500,-630)
	window.clear = ns.Button(window,L["Effacer"],96,function() Replace(Decode(class,"")) end)
	window.clear:SetPoint("TOPLEFT",600,-630)
	window.restore = ns.Button(window,L["Rappeler"],113,function()
		local saved = ns.db.talentPlans and ns.db.talentPlans[current]
		local copy = Decode(class,saved)
		if Check(class,copy) then Replace(copy) else window.Refresh(L["Aucun essai enregistré pour cette classe."]) end
	end)
	window.restore:SetPoint("TOPLEFT",702,-630)
	window.save = ns.Button(window,L["Enregistrer"],141,function()
		ns.db.talentPlans = ns.db.talentPlans or {}
		ns.db.talentPlans[current] = Encode(draft.points)
		window.Refresh(L["Essai enregistré pour cette classe."])
	end)
	window.save:SetPoint("TOPLEFT",821,-630)

	function window.Choose(t)
		FocusModel(t)
	end
	function window.Refresh(message)
		local spent, sums = Check(class,draft.points)
		local chosen = class.models[draft.index]
		local main = chosen[1]
		local name = TreeName(class.trees[main])
		model:SetText(L["MODÈLE JcE"] .. ("   %d / %d"):format(draft.index,#class.models))
		spec:SetText(name .. "   /   " .. roles[current][draft.index])
		source:SetText(draft.index == 3 and current == "DRUID" and L["Pixel-Hub • d’après Wowhead"] or "WoWSims Forever")
		note:SetText(L["Arbres vérifiés • Forever 1.60.1"])
		points:SetText((L["%d points disponibles sur 51"]):format(MAX-spent))
		balance:SetText(("%s   •   %d / %d / %d"):format(ClassName(current),unpack(sums)))
		for k, b in pairs(window.classes) do b:SetAlpha(k == current and 1 or 0.6) end
		local diff, targetCounts = 0, {}
		for t,panel in ipairs(window.panels) do
			local tree = class.trees[t]
			local nodes, ranks = tree[4], draft.points[t]
			targetCounts[t] = Total(target[t])
			panel.header.On(t == main)
			panel.header.icon.art:SetTexture(tree[3])
			panel.header.name:SetText(TreeName(tree))
			panel.header.Sub((L["Modèle : %d points"]):format(targetCounts[t]))
			panel.total:SetText(sums[t])
			for i = 1, math.max(#nodes,#panel.nodes) do
				local n = nodes[i]
				local b = panel.nodes[i]
				if not b then b=Node(panel,t,i); panel.nodes[i]=b end
				b:SetShown(n ~= nil)
				b.node = n
				if n then
					b:ClearAllPoints()
					b:SetPoint("TOPLEFT",48+64*n[2],-56-49*n[1])
					local value, want = ranks[i],target[t][i]
					local full = value == n[3]
					local open = value > 0 or spent < MAX and Free(tree,ranks,n)
					local border = full and C.gold or value > 0 and C.good or open and C.bronze or C.dim
					b.edge:SetColorTexture(border[1],border[2],border[3],open and 1 or 0.34)
					b.pic:SetTexture(C_Spell.GetSpellTexture(n[5]) or "Interface\\Icons\\INV_Misc_QuestionMark")
					b.pic:SetAlpha(open and 1 or 0.35)
					local color = full and "|cffffd15c" or (value > 0 or open) and "|cff78e890" or "|cffaaa49a"
					b.rank:SetText(color .. value .. "/" .. n[3] .. "|r")
					b.badge:SetShown(want ~= value)
					b.goal:SetText(want ~= value and ("|cff82d5ff" .. want .. "|r") or "")
					diff = diff + math.max(0,want-value)
				end
			end
		end
		feedback:SetText(message or (diff == 0 and L["Répartition identique au modèle."] or
			(L["Chiffre bleu : rang conseillé. Il reste %d points à placer pour suivre le modèle."]):format(diff)))
		window.undo:SetAlpha(#draft.history > 0 and 1 or 0.5)
		window.restore:SetAlpha(ns.db.talentPlans and ns.db.talentPlans[current] and 1 or 0.5)
		window.current, window.spent, window.totals, window.preset = current, spent, sums, draft.index
	end
	window:SetScript("OnShow", function() window.Refresh() end)
end

function ns.TalentsCommand()
	if not ns.Active(KEY) then return ns.Print(L["le module Talents est désactivé."]) end
	if not window then
		local _, token = UnitClass("player")
		SelectClass(data[ns.Readable(token)] and token or "WARRIOR")
		Build()
	end
	window:SetShown(not window:IsShown())
end

ns.NewModule({
	key=KEY, name=L["Talents"], group=L["Personnage"], icon="INV_Misc_Book_09", art="mage-arcane",
	desc=L["Simule les talents de chaque classe avec des modèles par spécialité. |cffffd15c/ph talents|r ouvre les trois arbres."],
	default=true,
	Disable=function() if window then window:Hide() end end,
	BuildPage=function(page, anchor)
		ns.Button(page,L["Ouvrir le simulateur"],230,ns.TalentsCommand):SetPoint("TOPLEFT",anchor,"BOTTOMLEFT",0,-12)
	end,
})
