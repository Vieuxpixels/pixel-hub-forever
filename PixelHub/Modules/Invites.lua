-- Invitations : refuse les groupes proposés par des inconnus, et les duels.
local _, ns = ...
local L = ns.L
local KEY = "invites"
local whispered = {} -- à qui tu as chuchoté récemment
local WINDOW = 900

local function Short(name)
	-- Prénom seul : le séparateur avec le nom de famille change selon l'événement.
	return (name:match("^[^%s%-]+") or name):lower()
end

ns.On("CHAT_MSG_WHISPER_INFORM", function(_, target)
	target = ns.Readable(target)
	if target then whispered[Short(target)] = GetTime() end
end)

local function Known(name, guid)
	local at = whispered[Short(name)]
	if at and GetTime() - at < WINDOW then return true end
	if C_FriendList.IsLegacyFriendSystemEnabled() and C_FriendList.IsFriend(guid) then return true end
	local account = C_BattleNet.GetAccountInfoByGUID(guid)
	return IsPlayerInGuildFromGUID(guid) or (account and account.isFriend) or false
end

ns.On("PARTY_INVITE_REQUEST", function(name, tank, healer, damage, _, _, _, guid)
	if not ns.Active(KEY) or not ns.Opt(KEY, "group") or tank or healer or damage then return end
	name, guid = ns.Readable(name), ns.Readable(guid)
	-- Dans le doute (identité illisible), on laisse l'invitation s'afficher.
	if not name or not guid or Known(name, guid) then return end
	C_Timer.After(0, function()
		DeclineGroup()
		StaticPopup_Hide("PARTY_INVITE")
		if ns.Opt(KEY, "notify") then ns.Print(L["invitation de "] .. name .. L[" refusée."]) end
	end)
end)

-- Le jeu ne donne que le nom du joueur, pas de quoi reconnaître un ami : tous les duels sont refusés.
local function RefuseDuel(popup)
	return function(name)
		if not ns.Active(KEY) or not ns.Opt(KEY, "duel") then return end
		name = ns.Readable(name) or L["joueur inconnu"]
		C_Timer.After(0, function()
			CancelDuel()
			StaticPopup_Hide(popup)
			if ns.Opt(KEY, "notify") then ns.Print(L["duel refusé ("] .. name .. ").") end
		end)
	end
end
ns.On("DUEL_REQUESTED", RefuseDuel("DUEL_REQUESTED"))
ns.On("DUEL_TO_THE_DEATH_REQUESTED", RefuseDuel("DUEL_TO_THE_DEATH_REQUESTED"))

ns.NewModule({
	key = KEY,
	icon = "INV_Letter_15",
	art = "paladin-holy",
	group = L["Échanges"],
	name = L["Invitations"],
	desc = L["Refuse les groupes des inconnus. Amis, guilde et joueurs à qui tu as chuchoté depuis moins de 15 minutes passent toujours. Les duels, eux, sont refusés à tout le monde."],
	default = false,
	conflicts = { "inviteblocker" },
	options = {
		{ key = "group", name = L["Refuser les groupes des inconnus"], default = true },
		{ key = "duel", name = L["Refuser tous les duels"], default = true },
		{ key = "notify", name = L["Me prévenir dans le chat"], default = true },
	},
})
