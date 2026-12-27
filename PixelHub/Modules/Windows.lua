-- Fenêtres : déplacer les fenêtres du jeu par leur barre de titre.
local _, ns = ...
local L = ns.L
local KEY = "windows"

-- La carte du monde est volontairement absente : OpenMap et Leatrix Maps la gèrent.
local FRAMES = {
	"CharacterFrame", "PlayerSpellsFrame", "ProfessionsFrame", "ProfessionsBookFrame", "FriendsFrame",
	"MerchantFrame", "MailFrame", "GossipFrame", "QuestFrame", "ClassTrainerFrame", "AuctionHouseFrame",
	"CommunitiesFrame", "CollectionsJournal", "PVEFrame", "InspectFrame", "BankFrame", "TradeFrame",
	"MacroFrame", "DressUpFrame", "GuildBankFrame",
}
local ready = {}
local moving

local function Apply(frame, name)
	local p = ns.db.windows[name]
	if not p or ready[name].busy or moving == frame or not ns.Active(KEY) or InCombatLockdown() then return end
	ready[name].busy = true
	frame:ClearAllPoints()
	frame:SetPoint(p[1], UIParent, p[2], p[3], p[4])
	ready[name].busy = false
end

local function Stop()
	if not moving then return end
	local frame = moving
	frame:StopMovingOrSizing()
	frame:SetUserPlaced(false)
	local a, _, b, x, y = frame:GetPoint(1)
	ns.db.windows[frame:GetName()] = { a, b, x, y }
	moving = nil
end

local function Prepare(name)
	local frame = _G[name]
	if ready[name] or type(frame) ~= "table" or not frame.GetObjectType or frame:IsForbidden() then return end
	if InCombatLockdown() then return end -- réessayé à la fin du combat
	ready[name] = {}
	frame:SetMovable(true)
	frame:SetClampedToScreen(true)
	local handle = frame.TitleContainer or frame
	handle:EnableMouse(true)
	handle:RegisterForDrag("LeftButton")
	handle:HookScript("OnDragStart", function()
		if ns.Active(KEY) and not InCombatLockdown() then
			moving = frame
			frame:StartMoving()
		end
	end)
	handle:HookScript("OnDragStop", Stop)
	handle:HookScript("OnMouseUp", function(_, button)
		if button == "RightButton" and IsShiftKeyDown() and ns.db.windows[name] then
			ns.db.windows[name] = nil
			ns.Print(L["position oubliée : rouvre la fenêtre pour la remettre à sa place."])
		end
	end)
	-- Le jeu replace ses fenêtres à chaque ouverture : on remet la nôtre juste après.
	hooksecurefunc(frame, "SetPoint", function() Apply(frame, name) end)
	frame:HookScript("OnShow", function() Apply(frame, name) end)
	Apply(frame, name)
end

local function PrepareAll()
	if not ns.Active(KEY) then return end
	for _, name in ipairs(FRAMES) do Prepare(name) end
end

ns.On("ADDON_LOADED", PrepareAll) -- plusieurs fenêtres n'existent qu'à leur première ouverture
ns.On("PLAYER_REGEN_ENABLED", PrepareAll)
ns.On("PLAYER_REGEN_DISABLED", Stop)

ns.NewModule({
	key = KEY,
	icon = "INV_Misc_Note_01",
	art = "mage-frost",
	group = L["Affichage"],
	name = L["Fenêtres"],
	desc = L["Glisse une fenêtre du jeu par sa barre de titre : sa place est mémorisée. Maj + clic droit sur le titre l'oublie. Inactif en combat."],
	default = true,
	conflicts = { "forevermove", "blizzmove", "moveany" },
	Enable = PrepareAll,
	Disable = Stop,
})
