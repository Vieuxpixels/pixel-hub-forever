-- Minicarte : range les boutons d'addons dans un tiroir.
local _, ns = ...
local L = ns.L
local toggle, drawer
local held = {}   -- [bouton] = sa place et ses scripts d'origine
local hooked = {} -- boutons dont on surveille les déplacements
local SIZE, PER_ROW = 36, 6
local placing = false

local function Name(b)
	return b:GetName() or ""
end

local function Layout()
	local list, n = {}, 0
	for b in pairs(held) do
		if b:IsShown() then table.insert(list, b) end
	end
	table.sort(list, function(a, b) return Name(a) < Name(b) end)
	placing = true
	for _, b in ipairs(list) do
		-- LibDBIcon verrouille le plan d'affichage de ses boutons : sans ce déverrouillage,
		-- ils restent dessinés derrière le tiroir.
		b:SetFixedFrameStrata(false)
		b:SetFixedFrameLevel(false)
		b:SetFrameStrata("DIALOG")
		b:SetFrameLevel(drawer:GetFrameLevel() + 10)
		b:SetAlpha(1)
		b:ClearAllPoints()
		b:SetPoint("CENTER", drawer, "TOPLEFT",
			(n % PER_ROW + 0.5) * SIZE + 6, -(math.floor(n / PER_ROW) + 0.5) * SIZE - 6)
		n = n + 1
	end
	placing = false
	drawer:SetSize(math.max(1, math.min(n, PER_ROW)) * SIZE + 12, math.max(1, math.ceil(n / PER_ROW)) * SIZE + 12)
	toggle.count:SetText(n)
end

-- Ce que le jeu a créé lui-même n'est pas un bouton d'addon.
local function IsBlizzard(b)
	local name = b:GetName()
	if name then return (issecurevariable(name)) end
	for _, owner in ipairs({ Minimap, MinimapCluster, MinimapBackdrop }) do
		for key, value in pairs(owner) do
			if value == b then return (issecurevariable(owner, key)) end
		end
	end
	return false
end

-- Les repères (quêtes, herbes, HandyNotes) sont aussi des boutons, mais petits et posés SUR la carte.
local function IsPin(b, name)
	local low = name:lower()
	for _, word in ipairs({ "pin%d*$", "node%d*$", "note%d+$", "poi%d*$", "questieframe" }) do
		if low:find(word) then return true end
	end
	local size = b:GetWidth()
	if size < 22 or size > 60 then return true end
	local x, y = b:GetCenter()
	local mx, my = Minimap:GetCenter()
	if not x or not mx then return false end
	local scale, mapScale = b:GetEffectiveScale(), Minimap:GetEffectiveScale()
	local dx, dy = (x * scale - mx * mapScale) / mapScale, (y * scale - my * mapScale) / mapScale
	return math.sqrt(dx * dx + dy * dy) < Minimap:GetWidth() / 2 * 0.8
end

-- Renvoie true, ou false et la raison.
local function IsAddonButton(b)
	if b == toggle or held[b] then return false, L["déjà géré"] end
	if b:IsForbidden() or not b:IsObjectType("Button") then return false end
	local name = Name(b)
	if name:find("^LibDBIcon10_") then return true end
	if IsBlizzard(b) then return false end
	if b:IsProtected() then return false, L["protégé par le jeu"] end
	if not (b:GetScript("OnClick") or b:GetScript("OnMouseUp") or b:GetScript("OnMouseDown")) then
		return false, L["non cliquable"]
	end
	if IsPin(b, name) then return false, L["repère de carte"] end
	return true
end

local function Candidates()
	local list = {}
	for _, parent in ipairs({ Minimap, MinimapCluster, MinimapBackdrop }) do
		for _, b in ipairs({ parent:GetChildren() }) do table.insert(list, b) end
	end
	-- Certains addons accrochent leur bouton à la minicarte sans l'y rattacher.
	for _, b in ipairs({ UIParent:GetChildren() }) do
		if not b:IsForbidden() and b:IsObjectType("Button") and b:GetNumPoints() > 0 then
			local _, anchor = b:GetPoint(1)
			if anchor == Minimap or anchor == MinimapCluster or anchor == MinimapBackdrop then table.insert(list, b) end
		end
	end
	return list
end

local function Take(b)
	local old = { parent = b:GetParent(), strata = b:GetFrameStrata(), level = b:GetFrameLevel(),
		fixedStrata = b:HasFixedFrameStrata(), fixedLevel = b:HasFixedFrameLevel(),
		alpha = b:GetAlpha(), drag = b:GetScript("OnDragStart"), points = {} }
	for i = 1, b:GetNumPoints() do old.points[i] = { b:GetPoint(i) } end
	held[b] = old
	b:SetParent(drawer)
	if b.fadeOut and b.fadeOut.Stop then b.fadeOut:Stop() end
	b:SetScript("OnDragStart", nil)
	if not hooked[b] then
		hooked[b] = true
		-- Si son addon le remet autour de la minicarte, on le range à nouveau.
		hooksecurefunc(b, "SetPoint", function()
			if held[b] and not placing then C_Timer.After(0, Layout) end
		end)
		-- LibDBIcon peut effacer les boutons quand la souris s'en va (mUI active cette option) : pas dans le tiroir.
		hooksecurefunc(b, "SetAlpha", function(_, alpha)
			if held[b] and ns.Readable(alpha) ~= 1 then b:SetAlpha(1) end
		end)
		if b.fadeOut and b.fadeOut.Play then
			hooksecurefunc(b.fadeOut, "Play", function(fade)
				if held[b] then
					fade:Stop()
					b:SetAlpha(1)
				end
			end)
		end
	end
end

local function Collect()
	if not ns.Active("minimap") or InCombatLockdown() then return end
	for _, b in ipairs(Candidates()) do
		if IsAddonButton(b) then Take(b) end
	end
	Layout()
end

local function Release()
	local back = held
	held = {}
	for b, old in pairs(back) do
		b:SetParent(old.parent)
		b:SetFrameStrata(old.strata)
		b:SetFrameLevel(old.level)
		b:SetFixedFrameStrata(old.fixedStrata)
		b:SetFixedFrameLevel(old.fixedLevel)
		b:SetAlpha(old.alpha)
		b:ClearAllPoints()
		for _, p in ipairs(old.points) do b:SetPoint(unpack(p)) end
		b:SetScript("OnDragStart", old.drag)
	end
end

-- /ph boutons : liste ce qui est resté autour de la minicarte, et pourquoi.
function ns.ListButtons()
	ns.Print(L["boutons restés autour de la minicarte :"])
	local count = 0
	for _, b in ipairs(Candidates()) do
		local _, reason = IsAddonButton(b)
		if reason and reason ~= L["repère de carte"] and reason ~= L["déjà géré"] or reason == L["repère de carte"] and b:GetWidth() >= 22 then
			count = count + 1
			print("  ", b:GetName() or L["(sans nom)"], "-", reason)
		end
	end
	if count == 0 then print(L["   aucun"]) end
end

ns.NewModule({
	key = "minimap",
	icon = "INV_Misc_Map_01",
	art = "hunter-marksmanship",
	group = L["Affichage"],
	name = L["Minicarte"],
	desc = L["Range les boutons d'addons dans un tiroir. Clic gauche pour l'ouvrir, clic droit pour le hub. Glisse le sac pour le déplacer."],
	default = true,
	conflicts = { "minimapbuttonbutton", "minimapbuttonbag" },
	Enable = function()
		if not toggle then
			toggle = CreateFrame("Button", nil, UIParent)
			toggle:SetSize(32, 32)
			toggle:SetFrameStrata("MEDIUM")
			ns.Movable(toggle, "minimap", "TOPRIGHT", -230, -30, L["Sac à boutons"])
			toggle:RegisterForClicks("LeftButtonUp", "RightButtonUp")
			toggle:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", "ADD")
			-- Même habillage que les boutons ronds de la minicarte.
			local icon = toggle:CreateTexture(nil, "ARTWORK")
			icon:SetSize(20, 20)
			icon:SetPoint("CENTER", 0, 1)
			icon:SetTexture("Interface\\Icons\\INV_Misc_Bag_08")
			icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			local ring = toggle:CreateTexture(nil, "OVERLAY")
			ring:SetSize(54, 54)
			ring:SetPoint("TOPLEFT")
			ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
			toggle.count = ns.Text(toggle, 11, ns.C.gold, "RIGHT")
			toggle.count:SetPoint("BOTTOMRIGHT", 0, 0)

			drawer = CreateFrame("Frame", nil, toggle)
			drawer:SetPoint("TOPRIGHT", toggle, "BOTTOMRIGHT", 0, -4)
			drawer:SetFrameStrata("DIALOG")
			drawer:SetFrameLevel(20)
			drawer:SetClampedToScreen(true)
			ns.Skin(drawer)
			drawer:Hide()

			toggle:SetScript("OnClick", function(_, button)
				if button == "RightButton" then return ns.ToggleHub() end
				Collect()
				drawer:SetShown(not drawer:IsShown())
			end)
		end
		toggle:Show()
		Collect()
		-- Certains addons créent leur bouton un peu après la connexion.
		C_Timer.After(3, Collect)
		C_Timer.After(10, Collect)
	end,
	Disable = function()
		Release()
		drawer:Hide()
		toggle:Hide()
	end,
})

---------------------------------------------------------------- bouton de Pixel-Hub
-- Indépendant du tiroir ci-dessus. MinimapButtonButton ne ramasse que les enfants de Minimap
-- dont le nom contient « MinimapButton » : garder ce nom, et créer le bouton dès le chargement.
local button = CreateFrame("Button", "PixelHubMinimapButton", Minimap)

local function Place(angle)
	local radius = Minimap:GetWidth() / 2 + 5
	button:ClearAllPoints()
	button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function FollowCursor()
	local scale = Minimap:GetEffectiveScale()
	local x, y = GetCursorPosition()
	local mx, my = Minimap:GetCenter()
	local angle = math.atan2(y / scale - my, x / scale - mx)
	ns.db.positions.button = angle
	Place(angle)
end

button:SetSize(31, 31)
button:SetFrameStrata("MEDIUM")
button:SetFrameLevel(8)
button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
button:RegisterForDrag("LeftButton")
button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", "ADD")
local icon = button:CreateTexture(nil, "ARTWORK")
icon:SetSize(18, 18)
icon:SetPoint("CENTER")
icon:SetTexture("Interface\\Icons\\INV_Misc_Book_11")
icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
local ring = button:CreateTexture(nil, "OVERLAY")
ring:SetSize(50, 50)
ring:SetPoint("TOPLEFT")
ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

button:SetScript("OnClick", function() ns.ToggleHub() end)
button:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", FollowCursor) end)
button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
button:SetScript("OnEnter", function(self)
	GameTooltip:SetOwner(self, "ANCHOR_LEFT")
	GameTooltip:SetText("Pixel-Hub")
	GameTooltip:AddLine(L["Clic : ouvrir ou fermer le hub"], 1, 1, 1)
	GameTooltip:Show()
end)
button:SetScript("OnLeave", function() GameTooltip:Hide() end)

local START = math.rad(200)
Place(START)
ns.On("PLAYER_LOGIN", function() Place(ns.db.positions.button or START) end)
