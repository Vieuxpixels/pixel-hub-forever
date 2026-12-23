-- Relève les erreurs des addons dès le début du chargement. L'affichage est dans PixelHub/Modules/Errors.lua.
-- PixelHubErrorsDB = { session, off, errors = { { message, addon, stack, locals, time, count, session } } }
local KEEP, PER_SECOND, LONGEST = 60, 10, 4000

local db = type(PixelHubErrorsDB) == "table" and PixelHubErrorsDB or {}
PixelHubErrorsDB = db
db.session = (tonumber(db.session) or 0) + 1
db.errors = type(db.errors) == "table" and db.errors or {}

PixelHubErrors = {} -- .Changed(erreur, nouvelle) est posé par le module

local function Secret(value)
	return issecretvalue and issecretvalue(value) or false
end

local function Trim(text)
	if Secret(text) or type(text) ~= "string" or text == "" then return nil end
	return #text > LONGEST and text:sub(1, LONGEST) .. "\n(...)" or text
end

-- L'addon en cause : celui que le jeu désigne, sinon le premier dossier cité qui n'est pas de Blizzard.
local function Culprit(message, stack)
	local named = message:match("tainted by '([^']+)'")
	if named then return named end
	for _, text in ipairs({ message, stack or "" }) do
		for folder in text:gmatch("AddOns[/\\]([^/\\]+)[/\\]") do
			if not folder:find("^Blizzard_") and folder ~= "!PixelHub_Errors" then return folder end
		end
	end
end

local second, inSecond = 0, 0
local function Store(message, stack, locals, addon)
	if db.off or Secret(message) then return end
	-- Une erreur répétée à chaque image ne doit pas ralentir le jeu.
	local now = math.floor(GetTime())
	if now ~= second then second, inSecond = now, 0 end
	inSecond = inSecond + 1
	if inSecond > PER_SECOND then return end

	message = Trim(tostring(message)) or "?"
	for i = #db.errors, 1, -1 do
		local e = db.errors[i]
		if e.message == message then
			local fresh = e.session ~= db.session
			e.count, e.time, e.session = (fresh and 0 or e.count) + 1, time(), db.session
			if fresh then
				e.stack, e.locals = Trim(stack), Trim(locals)
				table.insert(db.errors, table.remove(db.errors, i))
			end
			if PixelHubErrors.Changed then PixelHubErrors.Changed(e, fresh) end
			return
		end
	end
	local e = { message = message, stack = Trim(stack), locals = Trim(locals), time = time(), count = 1, session = db.session }
	e.addon = addon or Culprit(message, e.stack)
	table.insert(db.errors, e)
	while #db.errors > KEEP do table.remove(db.errors, 1) end
	if PixelHubErrors.Changed then PixelHubErrors.Changed(e, true) end
end

-- Le gestionnaire du jeu reste en place : on passe avant lui, puis on lui rend la main.
local previous = geterrorhandler()
seterrorhandler(function(message, ...)
	-- Niveau de la pile où l'erreur s'est produite, calculé comme le fait le jeu.
	local at = GetErrorCallstackHeight and GetErrorCallstackHeight()
	local level = at and GetCallstackHeight() - (at - 1) or 3
	pcall(Store, message, debugstack(level), debuglocals(level))
	if previous then return previous(message, ...) end
end)

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_ACTION_BLOCKED")
events:RegisterEvent("ADDON_ACTION_FORBIDDEN")
events:RegisterEvent("LUA_WARNING")
events:SetScript("OnEvent", function(_, event, a, b)
	if event == "LUA_WARNING" then
		pcall(Store, a, debugstack(3))
	else
		if Secret(a) or Secret(b) then return end
		local text = GetLocale() == "frFR" and "Action protégée refusée : %s a appelé %s" or "Protected action blocked: %s called %s"
		pcall(Store, text:format(a or "?", b or "?"), debugstack(3), nil, a)
	end
end)
