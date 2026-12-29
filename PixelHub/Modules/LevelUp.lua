-- Niveau : la fête à chaque montée de niveau (personnage 3D, stats, sorts débloqués, temps passé).
local _, ns = ...
local L = ns.L
local C = ns.C
local KEY = "levelup"
local WIDTH, HEIGHT, HOLD, FADE = 640, 250, 12, 0.8
local STAR = "Interface\\Cooldown\\star4"
local LEVEL_UP_SOUND = 888 -- joué pour l'aperçu seulement : le jeu s'en charge à un vrai niveau
local CHEER, DANCE = 68, 69
local ROOM = 1.4
local card

---------------------------------------------------------------- temps passé au niveau
local played -- { seconds, at }

local function LevelTime()
	return played and played.seconds + GetTime() - played.at
end

local function RequestPlayed()
	-- On demande le temps de jeu sans que le chat affiche ses deux lignes habituelles.
	local muted = {}
	for i = 1, NUM_CHAT_WINDOWS or 10 do
		local chat = _G["ChatFrame" .. i]
		if chat and chat:IsEventRegistered("TIME_PLAYED_MSG") then
			chat:UnregisterEvent("TIME_PLAYED_MSG")
			table.insert(muted, chat)
		end
	end
	RequestTimePlayed()
	C_Timer.After(5, function()
		for _, chat in ipairs(muted) do chat:RegisterEvent("TIME_PLAYED_MSG") end
	end)
end

ns.On("TIME_PLAYED_MSG", function(_, level)
	played = { seconds = level, at = GetTime() }
end)

local function Duration(seconds)
	local hours, minutes = math.floor(seconds / 3600), math.floor(seconds / 60) % 60
	if hours > 0 then return (L["%d h %02d min"]):format(hours, minutes) end
	return ("%d min"):format(math.max(1, minutes))
end

---------------------------------------------------------------- maître de classe
-- Le jeu ne donne pas aux addons les sorts à acheter : on retient la liste vue chez le maître.
local function TrainerList()
	local _, class = UnitClass("player")
	ns.db.trainer = ns.db.trainer or {}
	ns.db.trainer[class] = ns.db.trainer[class] or {}
	return ns.db.trainer[class]
end

ns.TrainerList = TrainerList

local function ScanTrainer()
	if not (ns.Active(KEY) or ns.Active("spells")) or IsTradeskillTrainer() or C_Trainer.GetTrainerType() ~= Enum.TrainerType.General then return end
	-- Affiche un instant tous les sorts, puis remet les filtres comme tu les avais.
	local changed = {}
	for _, kind in ipairs({ "available", "unavailable" }) do
		if not GetTrainerServiceTypeFilter(kind) then
			table.insert(changed, kind)
			SetTrainerServiceTypeFilter(kind, true)
		end
	end
	local list, added = TrainerList(), 0
	for i = 1, GetNumTrainerServices() do
		local name, kind, icon, level = GetTrainerServiceInfo(i)
		local data = (kind == "available" or kind == "unavailable") and C_TooltipInfo.GetTrainerService(i)
		if name and data and data.id then
			if not list[data.id] then added = added + 1 end
			list[data.id] = { level = level or 1, icon = icon, cost = (GetTrainerServiceCost(i)) or 0 }
		end
	end
	for _, kind in ipairs(changed) do SetTrainerServiceTypeFilter(kind, false) end
	if added > 0 then ns.Print((L["%d sort(s) de ton maître retenu(s)."]):format(added)) end
end

ns.On("TRAINER_SHOW", function()
	-- Les noms et les prix arrivent parfois avec un léger retard.
	C_Timer.After(0.3, ScanTrainer)
	C_Timer.After(2, ScanTrainer)
end)

-- Sorts du maître pour ce niveau, leur prix total, et le prochain niveau où il y en aura.
local function TrainerSpells(level)
	local spells, cost, following = {}, 0, nil
	for id, info in pairs(TrainerList()) do
		if info.level == level then
			table.insert(spells, { id = id, icon = info.icon })
			cost = cost + info.cost
		elseif info.level > level then
			following = math.min(following or info.level, info.level)
		end
	end
	table.sort(spells, function(a, b) return a.id < b.id end)
	return spells, cost, following
end

---------------------------------------------------------------- données
local function UnlockedSpells(level)
	local ids, seen = {}, {}
	local function Add(id)
		if id and not seen[id] then seen[id] = true; table.insert(ids, id) end
	end
	for _, id in ipairs(C_SpellBook.GetCurrentLevelSpells(level) or {}) do Add(id) end
	if #ids == 0 then
		local bank = Enum.SpellBookSpellBank.Player
		for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
			local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
			for slot = info and info.itemIndexOffset + 1 or 1, info and info.itemIndexOffset + info.numSpellBookItems or 0 do
				local item = C_SpellBook.GetSpellBookItemInfo(slot, bank)
				if item and C_SpellBook.GetSpellBookItemLevelLearned(slot, bank) == level then Add(item.spellID) end
			end
		end
	end
	local spells = {}
	for _, id in ipairs(ids) do table.insert(spells, { id = id, icon = C_Spell.GetSpellTexture(id) }) end
	return spells
end

-- gains : écarts donnés par le jeu. preview : les gains sont fictifs, à ajouter aux stats actuelles.
local function StatLines(gains, preview)
	local lines = {}
	local function Add(label, gain, current)
		gain, current = ns.Readable(gain), ns.Readable(current)
		if not gain or gain <= 0 then return end
		local before = current and (preview and current or current - gain)
		table.insert(lines, { label = label, gain = gain, before = before })
	end
	for i, stat in ipairs({ "strength", "agility", "stamina", "intellect", "spirit" }) do
		local _, effective = UnitStat("player", i)
		Add(_G["SPELL_STAT" .. i .. "_NAME"], gains[stat], effective)
	end
	Add(HEALTH, gains.health, UnitHealthMax("player"))
	Add(MANA, gains.mana, UnitPowerMax("player", Enum.PowerType.Mana))
	return lines
end

---------------------------------------------------------------- construction
local function Glow(parent, atlas, size, color, alpha)
	local t = parent:CreateTexture(nil, "BACKGROUND", nil, 2)
	if C_Texture.GetAtlasExists(atlas) then t:SetAtlas(atlas) else t:SetTexture(STAR) end
	t:SetSize(size, size)
	t:SetBlendMode("ADD")
	t:SetVertexColor(color[1], color[2], color[3])
	t.alpha = alpha
	return t
end

-- Bande horizontale qui s'efface à ses deux bouts.
local function Band(parent, layer, height, color, alpha, plateau)
	local band = CreateFrame("Frame", nil, parent)
	band:SetHeight(height)
	local solid = CreateColor(color[1], color[2], color[3], alpha)
	local clear = CreateColor(color[1], color[2], color[3], 0)
	local left, middle, right = band:CreateTexture(nil, layer), band:CreateTexture(nil, layer), band:CreateTexture(nil, layer)
	for _, t in ipairs({ left, middle, right }) do
		t:SetTexture("Interface\\Buttons\\WHITE8X8")
		t:SetHeight(height)
	end
	left:SetPoint("LEFT")
	left:SetPoint("RIGHT", middle, "LEFT")
	middle:SetPoint("CENTER")
	right:SetPoint("RIGHT")
	right:SetPoint("LEFT", middle, "RIGHT")
	left:SetGradient("HORIZONTAL", clear, solid)
	middle:SetGradient("HORIZONTAL", solid, solid)
	right:SetGradient("HORIZONTAL", solid, clear)
	function band.Stretch(width)
		band:SetWidth(width)
		middle:SetWidth(width * plateau)
	end
	return band
end

local function Spark(s, spread)
	s.age, s.life = 0, 1.2 + math.random() * 1.8
	local side = math.random() < 0.55
	s.x = side and (math.random() - 0.5) * 190 - 215 or (math.random() - 0.5) * WIDTH
	s.y = -HEIGHT / 2 + math.random() * (spread or 90)
	s.vx, s.vy = (math.random() - 0.5) * 26, 35 + math.random() * 75
	s.size = 8 + math.random() * 18
end

local function Build()
	local _, class = UnitClass("player")
	local tint = RAID_CLASS_COLORS[class] or NORMAL_FONT_COLOR
	tint = { tint.r, tint.g, tint.b }

	card = CreateFrame("Frame", nil, UIParent)
	card:SetSize(WIDTH, HEIGHT)
	card:SetFrameStrata("FULLSCREEN_DIALOG") -- devant toutes les fenêtres, hub compris
	ns.Movable(card, "levelup", "CENTER", 0, 20)
	card:SetClampRectInsets(0, 0, 80, 0) -- le personnage dépasse au-dessus de la carte : sa tête reste à l'écran

	card.shade = Band(card, "BACKGROUND", HEIGHT, { 0.01, 0.01, 0.025 }, 0.97, 0.62) -- l'annonce du jeu passe derrière : elle se lisait au travers
	card.shade:SetPoint("CENTER")
	card.top = Band(card, "ARTWORK", 2, C.gold, 1, 0.3)
	card.top:SetPoint("CENTER", card, "TOP")
	card.bottom = Band(card, "ARTWORK", 2, C.gold, 1, 0.3)
	card.bottom:SetPoint("CENTER", card, "BOTTOM")

	-- Halo aux couleurs de ta classe, derrière le personnage.
	local halo = CreateFrame("Frame", nil, card)
	halo:SetSize(1, 1)
	halo:SetPoint("CENTER", card, "LEFT", 105, 20)
	halo:SetFrameLevel(card:GetFrameLevel() + 2)
	card.rays = {
		Glow(halo, "ArtifactsFX-StarBurst", 380, tint, 0.85),
		Glow(halo, "AftLevelup-WhiteStarBurst", 300, C.gold, 0.75),
		Glow(halo, "ArtifactsFX-SpinningGlowys", 280, C.gold, 0.9),
	}
	for _, r in ipairs(card.rays) do r:SetPoint("CENTER") end

	-- Ton personnage en 3D : il acclame, puis danse.
	local model = CreateFrame("PlayerModel", nil, card)
	-- Cadre plus haut que le personnage et caméra reculée d'autant : même taille, mais un saut n'est plus coupé.
	model:SetSize(230 * ROOM, 320 * ROOM)
	model:SetPoint("CENTER", card, "BOTTOMLEFT", 105, 162)
	model:SetFrameLevel(card:GetFrameLevel() + 4)
	model:SetScript("OnModelLoaded", function(self)
		self.ready, self.file = true, self:GetModelFileID()
		self:SetCamDistanceScale(ROOM)
		self:SetFacing(0.25)
		self:SetAnimation(CHEER)
	end)
	model:SetScript("OnAnimFinished", function(self)
		self:SetAnimation(ns.Opt(KEY, "dance") and DANCE or CHEER)
	end)
	card.model = model

	local front = CreateFrame("Frame", nil, card)
	front:SetAllPoints()
	front:SetFrameLevel(card:GetFrameLevel() + 6)

	-- Le titre tombe en place : son cadre rétrécit autour d'un point fixe.
	local anchor = CreateFrame("Frame", nil, front)
	anchor:SetSize(1, 1)
	anchor:SetPoint("CENTER", front, "TOPLEFT", 410, -34)
	card.titleBox = CreateFrame("Frame", nil, front)
	card.titleBox:SetSize(400, 44)
	card.titleBox:SetPoint("CENTER", anchor)
	card.title = ns.Title(card.titleBox, 36, C.gold, "CENTER")
	card.title:SetPoint("CENTER")

	card.lines, card.spells = {}, {}
	for i = 1, 7 do
		local line = CreateFrame("Frame", nil, front)
		line:SetSize(215, 20)
		line.label = ns.Text(line, 14)
		line.label:SetPoint("LEFT")
		line.value = ns.Text(line, 14, C.good, "RIGHT")
		line.value:SetPoint("RIGHT")
		-- Le total a sa propre colonne : il reste aligné, que le gain ait un ou trois chiffres.
		line.total = ns.Text(line, 14, nil, "RIGHT")
		line.total:SetPoint("RIGHT", -46, 0)
		line.x, line.y = 215, -64 - (i - 1) * 21
		card.lines[i] = line
	end

	card.spellTitle = ns.Text(front, 13, C.gold)
	card.spellTitle:SetPoint("TOPLEFT", 460, -66)
	for i = 1, 8 do
		local b = CreateFrame("Button", nil, front)
		b:SetSize(1, 1)
		b:SetPoint("CENTER", front, "TOPLEFT", 477 + ((i - 1) % 4) * 41, -106 - math.floor((i - 1) / 4) * 41)
		b.icon = ns.Icon(b, 36, "INV_Misc_QuestionMark")
		b.icon:SetPoint("CENTER")
		b:SetHitRectInsets(-18, -18, -18, -18)
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT", 18, 0)
			GameTooltip:SetSpellByID(self.spell)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		card.spells[i] = b
	end

	card.hint = ns.Text(front, 12, C.dim)
	card.hint:SetWidth(165)

	card.footer = ns.Text(front, 12, C.dim, "CENTER")
	card.footer:SetPoint("BOTTOM", 90, 12)
	local close = ns.Button(front, "X", 24, function() card:Hide() end)
	close:SetPoint("TOPRIGHT", -14, -12)

	-- Étincelles et éclair d'ouverture.
	card.sparks = {}
	for i = 1, 34 do
		local s = front:CreateTexture(nil, "OVERLAY")
		s:SetTexture(STAR)
		s:SetBlendMode("ADD")
		local c = i % 3 == 0 and tint or C.gold
		s:SetVertexColor(c[1], c[2], c[3])
		card.sparks[i] = s
	end
	card.flash = Glow(front, "AftLevelup-WhiteStarBurst", 100, { 1, 1, 1 }, 1)
	card.flash:SetPoint("CENTER", card, "LEFT", 105, 20)
end

-- Le jeu peut ignorer la première demande, ou vider le modèle ensuite : on redemande, sans insister au-delà de 15 essais.
local function AskModel(model, elapsed)
	local lost = model.file and not model:GetModelFileID()
	if model.tries >= 15 or (model.ready and not lost) then return end
	model.wait = model.wait - elapsed
	if model.wait > 0 then return end
	model.wait, model.tries, model.ready, model.file = 0.5, model.tries + 1, false, nil
	model:SetUnit("player")
	model:SetFacing(0.25)
end

---------------------------------------------------------------- animation
local function Clamp(x) return math.max(0, math.min(1, x)) end
local function EaseOut(x) x = 1 - Clamp(x); return 1 - x * x * x end
local function Pop(x) -- dépasse un peu sa taille avant de se poser
	x = Clamp(x) - 1
	return 1 + 2.7 * x * x * x + 1.7 * x * x
end

local function Animate(self, elapsed)
	self.age = self.age + elapsed
	-- La carte attend tant que la souris est dessus.
	if self.age > HOLD and self:IsMouseOver() then self.age = HOLD end
	local t = self.age
	if t >= HOLD + FADE then return self:Hide() end
	self:SetAlpha(Clamp(t / 0.15) * Clamp((HOLD + FADE - t) / FADE))

	local open = EaseOut(t / 0.6)
	self.shade.Stretch(math.max(1, (WIDTH + 160) * open))
	self.top.Stretch(math.max(1, (WIDTH + 100) * open))
	self.bottom.Stretch(math.max(1, (WIDTH + 100) * open))
	self.titleBox:SetScale(1 + 1.4 * (1 - EaseOut((t - 0.15) / 0.45)))
	self.titleBox:SetAlpha(Clamp((t - 0.15) / 0.25))
	self.model:SetAlpha(Clamp((t - 0.1) / 0.4))
	AskModel(self.model, elapsed)

	local pulse = 0.85 + 0.15 * math.sin(t * 2.4)
	for i, r in ipairs(self.rays) do
		r:SetRotation(t * ({ 0.18, -0.28, 0.45 })[i])
		r:SetAlpha(r.alpha * pulse * open)
	end
	local burst = Clamp(t / 0.7)
	self.flash:SetSize(120 + 700 * burst, 120 + 700 * burst)
	self.flash:SetAlpha(1 - burst)

	for i, line in ipairs(self.lines) do
		local s = line.stat
		if s then
			local p = EaseOut((t - 0.55 - i * 0.14) / 0.35)
			line:SetAlpha(p)
			line:SetPoint("TOPLEFT", line.x + 30 * (1 - p), line.y)
			local gained = math.floor(s.gain * EaseOut((t - 0.7 - i * 0.14) / 0.7) + 0.5)
			if gained ~= line.shown then
				line.shown = gained
				line.value:SetText(("+%d"):format(gained))
				line.total:SetText(s.before and ("%d"):format(s.before + gained) or "")
			end
		end
	end
	self.spellTitle:SetAlpha(Clamp((t - 1.2) / 0.3))
	for i, b in ipairs(self.spells) do
		if b.spell then b.icon:SetScale(math.max(0.01, Pop((t - 1.3 - i * 0.12) / 0.35))) end
	end
	self.hint:SetAlpha(Clamp((t - 1.8) / 0.4))
	self.footer:SetAlpha(Clamp((t - 2) / 0.4))

	for _, s in ipairs(self.sparks) do
		s.age = s.age + elapsed
		if s.age >= s.life then Spark(s) end
		local k = s.age / s.life
		s:SetPoint("CENTER", self, "CENTER", s.x + s.vx * s.age, s.y + s.vy * s.age)
		s:SetSize(s.size * (1 - k * 0.5), s.size * (1 - k * 0.5))
		s:SetAlpha(math.sin(k * math.pi) * 0.9)
	end
end

local function Celebrate(level, gains, seconds, preview)
	if not card then Build() end
	card.title:SetText(L["Niveau "] .. level)
	local stats = StatLines(gains, preview)
	for i, line in ipairs(card.lines) do
		line.stat, line.shown = stats[i], nil
		line:SetShown(stats[i] ~= nil)
		if stats[i] then line.label:SetText(stats[i].label) end
	end

	local known = next(TrainerList()) ~= nil
	local spells, cost, following = TrainerSpells(level)
	local title, hint = L["À apprendre"], nil
	if #spells > 0 then
		if #spells > #card.spells then title = (L["À apprendre (%d)"]):format(#spells) end
		hint = L["Coût : "] .. C_CurrencyInfo.GetCoinTextureString(cost)
	else
		spells = UnlockedSpells(level)
		if #spells > 0 then
			title = L["Sorts débloqués"]
		elseif known then
			title = L["Rien à apprendre"]
			hint = following and (L["Prochains sorts au niveau %d."]):format(following)
		else
			hint = L["Parle à ton maître de classe : tes prochains sorts s'afficheront ici."]
		end
	end
	card.spellTitle:SetText(title)
	card.hint:SetText(((hint or ""):gsub(" ([:!?])", "\194\160%1"))) -- jamais un « : » seul en début de ligne
	card.hint:ClearAllPoints()
	local rowsOfIcons = math.ceil(math.min(#spells, #card.spells) / 4)
	card.hint:SetPoint("TOPLEFT", 460, -90 - rowsOfIcons * 41)
	for i, b in ipairs(card.spells) do
		local spell = spells[i]
		b.spell = spell and spell.id
		b:SetShown(spell ~= nil)
		if spell then b.icon.art:SetTexture(spell.icon) end
	end

	local footer = {}
	if preview then table.insert(footer, L["Aperçu : gains fictifs"]) end
	if (gains.talents or 0) > 0 then
		table.insert(footer, (L["|cffffd15c+%d point%s de talent|r"]):format(gains.talents, gains.talents > 1 and "s" or ""))
	end
	if seconds then table.insert(footer, L["Temps à ce niveau : "] .. Duration(seconds)) end
	card.footer:SetText(table.concat(footer, "     "))

	for _, s in ipairs(card.sparks) do
		Spark(s, HEIGHT)
		s.age = math.random() * s.life
	end
	card.age = 0
	card:SetAlpha(0)
	card:SetScript("OnUpdate", Animate)
	card:Show()
	local model = card.model
	model:ClearModel()
	model.ready, model.file, model.tries, model.wait = false, nil, 0, 0
	AskModel(model, 0)
end

---------------------------------------------------------------- déclenchement
local pending

local function ShowPending()
	local p = pending
	pending = nil
	if not p or not ns.Active(KEY) then return end
	Celebrate(p.level, p.gains, p.seconds)
	if ns.Opt(KEY, "screenshot") then C_Timer.After(2.5, Screenshot) end
end

ns.On("PLAYER_LEVEL_UP", function(level, health, mana, talents, _, strength, agility, stamina, intellect, spirit)
	local seconds = LevelTime()
	played = { seconds = 0, at = GetTime() }
	if not ns.Active(KEY) then return end
	local gains = pending and pending.gains or {}
	local new = { health = health, mana = mana, talents = talents, strength = strength, agility = agility,
		stamina = stamina, intellect = intellect, spirit = spirit }
	for stat, value in pairs(new) do
		value = ns.Readable(value)
		if value then gains[stat] = (gains[stat] or 0) + value end
	end
	pending = { level = level, gains = gains, seconds = seconds }
	-- Un instant pour que le jeu mette les stats à jour.
	C_Timer.After(0.5, function()
		if not (ns.Opt(KEY, "wait") and InCombatLockdown()) then ShowPending() end
	end)
end)

ns.On("PLAYER_REGEN_ENABLED", ShowPending)

local function Preview()
	Celebrate(math.min(60, UnitLevel("player") + 1), {
		strength = math.random(1, 2), agility = math.random(1, 2), stamina = math.random(1, 3),
		intellect = math.random(1, 3), spirit = math.random(1, 3), health = math.random(14, 26),
		mana = UnitPowerMax("player", Enum.PowerType.Mana) ~= 0 and math.random(15, 30) or 0, talents = 1,
	}, LevelTime(), true)
	PlaySound(LEVEL_UP_SOUND)
end

ns.NewModule({
	key = KEY,
	icon = "Spell_Holy_HolyBolt",
	art = "priest-holy",
	group = L["Personnage"],
	name = L["Niveau"],
	desc = L["Fête chaque niveau : ton personnage, tes stats gagnées, tes sorts à apprendre et ton temps de jeu. Glisse la carte pour la déplacer."],
	default = true,
	conflicts = { "gnomelevelup" },
	options = {
		{ key = "wait", name = L["Attendre la fin du combat"], default = true },
		{ key = "dance", name = L["Danse de la victoire"], default = true },
		{ key = "screenshot", name = L["Prendre une capture d'écran"], default = false },
	},
	Enable = RequestPlayed,
	Disable = function() if card then card:Hide() end end,
	BuildPage = function(page, anchor)
		local test = ns.Button(page, L["Tester l'annonce"], 150, Preview)
		test:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -12)
	end,
})
