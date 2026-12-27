-- Langue de Pixel-Hub. Les textes sont écrits en français dans le code : L["texte"] donne la traduction, ou le texte lui-même.
-- Langue choisie dans la page Apparence ; sans choix, celle du jeu : français sur un client français, anglais ailleurs (Locale_enUS.lua).
-- Le choix est lu ici parce que le .toc demande les réglages avant les fichiers (LoadSavedVariablesFirst).
local _, ns = ...
local chosen = type(PixelHubDB) == "table" and PixelHubDB.language
ns.client = GetLocale() == "frFR" and "fr" or "en" -- langue des textes du jeu lui-même (infobulles, noms)
ns.french = (chosen or ns.client) == "fr"
ns.L = setmetatable({}, { __index = function(_, text) return text end })

-- « 3,5 » en français, « 3.5 » ailleurs.
function ns.Decimal(text)
	if ns.french then text = text:gsub("%.", ",") end
	return text
end
