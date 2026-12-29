-- Prix de l'hôtel des ventes : scan complet, historique, et ce qui rapporte à ton niveau. L'interface est dans Auction.lua.
local _, ns = ...
local L = ns.L
local KEY = "auction"
local AH = C_AuctionHouse
local M = { state = "idle", live = {} }
ns.Market = M

local KEEP = 21               -- jours d'historique
local TOP = 2147483647         -- au-delà, un prix ne s'écrit plus en nombre entier
local COOLDOWN = 15 * 60      -- le jeu accepte un scan complet tous les quarts d'heure
local BUDGET = 8              -- millisecondes de calcul par image, pour ne pas faire ramer le jeu
local GEAR = { [2] = true, [4] = true }
local NEUTRAL = { [1446] = true, [1434] = true, [1452] = true } -- Gadgetzan, Baie-du-Butin, Long-guet
local MINING, HERBS, SKINNING, FISHING = 186, 182, 393, 356

local usual = {}              -- [objet] = prix habituel déjà calculé
local gold = {}               -- listes « Faire de l'or » déjà calculées

---------------------------------------------------------------- données
local function Store()
	local db = ns.db.auction
	if not db then
		db = { markets = {}, list = {}, vendor = {} }
		ns.db.auction = db
	end
	return db
end
M.Store = Store

local function Key()
	return (GetRealmName() or "") .. "-" .. (M.neutral and L["Neutre"] or UnitFactionGroup("player") or "?")
end

local function Items(key)
	local all = Store().markets
	key = key or Key()
	all[key] = all[key] or { items = {} }
	return all[key].items, all[key]
end
M.Items = Items

function M.Cut() return M.neutral and 0.15 or 0.05 end

function M.Changed()
	wipe(usual)
	wipe(gold)
	if M.OnChange then M.OnChange() end
	if ns.UpgradesChanged then ns.UpgradesChanged() end
	if ns.SortChanged then ns.SortChanged() end
end

local function Day(t) return math.floor(t / 86400) end

-- h = « jour:habituel:mini:quantité;... », du plus ancien au plus récent.
function M.History(id)
	local list, r = {}, Items()[id]
	for day, ref, low, count in (r and r.h or ""):gmatch("(%d+):(%d+):(%d+):(%d+)") do
		table.insert(list, { day = tonumber(day), ref = tonumber(ref), low = tonumber(low), count = tonumber(count) })
	end
	return list
end

-- low : prix le plus bas ; ref : prix courant de l'ensemble des annonces (nil si on ne connaît que le plus bas).
-- guild : prix reçu d'un membre de la guilde, et non lu à l'hôtel des ventes.
local function Record(id, low, ref, count, t, key, guild)
	local items = Items(key)
	low = math.min(TOP, math.floor(low + 0.5))
	if low <= 0 then return end
	local r = items[id]
	if not r then r = {}; items[id] = r end
	if not r.t or t >= r.t then r.p, r.t, r.q, r.g = low, t, count, guild end
	usual[id] = nil
	if not ref then return end
	ref = math.min(TOP, math.floor(ref + 0.5))
	local days, today = {}, Day(t)
	for part in (r.h or ""):gmatch("[^;]+") do
		local day, was, least = part:match("^(%d+):(%d+):(%d+)")
		day = tonumber(day)
		if day == today then
			ref, low = math.floor((ref + tonumber(was)) / 2 + 0.5), math.min(low, tonumber(least))
		elseif today - day < KEEP then
			table.insert(days, part)
		end
	end
	table.insert(days, ("%d:%d:%d:%d"):format(today, ref, low, count))
	r.h = table.concat(days, ";")
end

local function Middle(list)
	table.sort(list)
	local n = #list
	return n > 0 and (list[math.floor((n + 1) / 2)] + list[math.ceil((n + 1) / 2)]) / 2 or nil, n
end

local function Median(r)
	local refs = {}
	for ref in (r and r.h or ""):gmatch("%d+:(%d+):%d+:%d+") do table.insert(refs, tonumber(ref)) end
	return Middle(refs)
end

-- Prix habituel : médiane des jours connus. Renvoie aussi le nombre de jours.
function M.Usual(id)
	local u = usual[id]
	if not u then
		u = { Median(Items()[id]) }
		usual[id] = u
	end
	return u[1], u[2]
end

function M.Price(id)
	local r = Items()[id]
	if r then return r.p, r.t, r.q end
end

function M.FromGuild(id)
	local r = Items()[id]
	return r and r.g or false
end

---------------------------------------------------------------- meilleures heures
-- La journée est coupée en huit tranches de trois heures (heure du joueur). Chaque relevé complet y note le prix
-- du moment en pourcentage du prix habituel : la tendance de fond ne fausse donc pas la comparaison entre les heures.
-- s = « tranche:pourcentage:relevés;... ». Au-delà de MOST relevés, les plus anciens s'effacent peu à peu.
local PART, MOST, CLEAR = 3, 20, 0.03
M.PART = PART

local function Slot(t) return math.floor(tonumber(date("%H", t)) / PART) + 1 end

-- into : la fiche d'un objet, ou l'hôtel des ventes entier.
local function Mark(into, percent, t)
	local slot, list, done = Slot(t), {}, false
	percent = math.max(20, math.min(500, percent))
	for k, was, n in (into.s or ""):gmatch("(%d+):([%d.]+):(%d+)") do
		k, was, n = tonumber(k), tonumber(was), tonumber(n)
		if k == slot then
			was, n, done = (was * n + percent) / (n + 1), math.min(MOST, n + 1), true
		end
		table.insert(list, ("%d:%.1f:%d"):format(k, was, n))
	end
	if not done then table.insert(list, ("%d:%.1f:1"):format(slot, percent)) end
	into.s = table.concat(list, ";")
end

-- { parts = { [tranche] = pourcentage }, known = tranches sûres, best = tranche, gain = écart avec la moyenne }.
-- Il faut trois tranches vues au moins deux fois, et un écart net, pour donner un conseil. Sans objet : tout l'hôtel des ventes.
function M.Hours(id)
	local items, market = Items()
	local out, sum, top = { parts = {}, known = 0 }, 0, nil
	local from = market
	if id then from = items[id] end
	for k, percent, n in (from and from.s or ""):gmatch("(%d+):([%d.]+):(%d+)") do
		k, percent = tonumber(k), tonumber(percent)
		if tonumber(n) >= 2 then
			out.parts[k], out.known, sum = percent, out.known + 1, sum + percent
			if not top or percent > out.parts[top] then top = k end
		end
	end
	if out.known >= 3 then
		out.gain = out.parts[top] / (sum / out.known) - 1
		if out.gain >= CLEAR then out.best = top end
	end
	return out
end

-- Encore en vente ? Un prix plus vieux que le dernier scan complet : le scan ne l'a pas revu, il est parti.
function M.OnSale(id)
	local price, seen, count = M.Price(id)
	local _, market = Items()
	if price and seen >= (market.scan or 0) then return price, seen, count end
end

local function Prices(id)
	local raw = PixelHubResources and PixelHubResources.prices[id]
	if raw then
		local buy, sell = raw:match("^(%d+);(%d+)$")
		return tonumber(buy), tonumber(sell)
	end
end

-- Prix d'achat chez un marchand (relevé en jeu, sinon la base) ; nil si aucun n'en vend.
function M.VendorBuy(id)
	local seen = Store().vendor[id]
	if seen then return seen end
	local buy = Prices(id)
	return buy and buy > 0 and buy or nil
end

function M.VendorSell(id)
	local _, sell = Prices(id)
	if sell and sell > 0 then return sell end
	return (select(11, C_Item.GetItemInfo(id))) or 0
end

function M.Name(id)
	-- D'abord ce qu'on a déjà : demander des milliers de noms au jeu le ferait ramer.
	local name = Store().names and Store().names[id]
	if name then return name end
	local raw = PixelHubResources and PixelHubResources.items[id]
	return raw and raw:match("^(.-);") or C_Item.GetItemInfo(id) or nil
end

function M.Level(id)
	return Store().levels and Store().levels[id] or (select(5, C_Item.GetItemInfo(id))) or 0
end

ns.On("MERCHANT_SHOW", function()
	if not ns.Active(KEY) then return end
	local vendor = Store().vendor
	for i = 1, GetMerchantNumItems() do
		local info, id = C_MerchantFrame.GetItemInfo(i), GetMerchantItemID(i)
		-- Seulement l'or, et le stock illimité.
		if info and id and info.price and info.price > 0 and not info.hasExtendedCost and info.numAvailable == -1 then
			vendor[id] = math.ceil(info.price / math.max(1, info.stackCount or 1))
		end
	end
end)

---------------------------------------------------------------- carnet de bord
-- Les derniers échanges avec le jeu, gardés dans PixelHubDB.auction.log pour comprendre une panne après coup.
function M.Log(what)
	local db = Store()
	db.log = db.log or {}
	table.insert(db.log, date("%H:%M:%S") .. " " .. what)
	while #db.log > 80 do table.remove(db.log, 1) end
end
for event, name in pairs({ AUCTION_HOUSE_BROWSE_FAILURE = L["recherche refusée"], AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED = L["demande perdue"],
	AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED = L["demande en file"], AUCTION_HOUSE_SHOW = L["ouverture"], AUCTION_HOUSE_CLOSED = L["fermeture"] }) do
	ns.On(event, function() if ns.Active(KEY) then M.Log(name) end end)
end

---------------------------------------------------------------- file d'attente du jeu
-- L'hôtel des ventes n'accepte qu'une demande à la fois. Une nouvelle demande du même type remplace l'ancienne.
local waiting, order = {}, {}
local pump
local function Next()
	if not M.open or #order == 0 or not AH.IsThrottledMessageSystemReady() then return end
	local kind = table.remove(order, 1)
	local fn = waiting[kind]
	waiting[kind] = nil
	fn()
end

function M.Ask(kind, fn)
	if AH.IsThrottledMessageSystemReady() and #order == 0 then return fn() end
	if not waiting[kind] then table.insert(order, kind) end
	waiting[kind] = fn
	-- Le signal du jeu peut manquer : on revérifie toutes les demi-secondes pour ne jamais rester bloqué.
	if pump then return end
	pump = true
	local function Again()
		Next()
		if M.open and #order > 0 then C_Timer.After(0.5, Again) else pump = nil end
	end
	C_Timer.After(0.5, Again)
end
ns.On("AUCTION_HOUSE_THROTTLED_SYSTEM_READY", Next)

---------------------------------------------------------------- lecture des annonces
-- Prix courant : celui atteint après 30 % des quantités, pour ignorer les annonces bradées ou absurdes.
local function Summary(rows)
	table.sort(rows, function(a, b) return a[1] < b[1] end)
	local total, sum = 0, 0
	for _, r in ipairs(rows) do total = total + r[2] end
	for _, r in ipairs(rows) do
		sum = sum + r[2]
		if sum >= total * 0.3 then return rows[1][1], r[1], total end
	end
end

local PRICE = { { sortOrder = Enum.AuctionHouseSortOrder.Price, reverseSort = false } }
M.SORT = PRICE

-- live[objet] = { commodity, rows = { { prix, nombre, annonce, à moi } }, t }
local function Read(id, commodity, key)
	local rows, others = {}, {}
	for i = 1, commodity and AH.GetNumCommoditySearchResults(id) or AH.GetNumItemSearchResults(key) do
		local r
		if commodity then r = AH.GetCommoditySearchResultInfo(id, i) else r = AH.GetItemSearchResultInfo(key, i) end
		local price = r and (commodity and r.unitPrice or r.buyoutAmount)
		if price and price > 0 then
			local mine = commodity and (r.numOwnerItems or 0) or r.containsOwnerItem and r.quantity or 0
			if mine > 0 then table.insert(rows, { price, mine, r.auctionID, true }) end
			if r.quantity > mine then
				table.insert(rows, { price, r.quantity - mine, r.auctionID, false })
				table.insert(others, { price, r.quantity - mine })
			end
		end
	end
	table.sort(rows, function(a, b)
		if a[1] ~= b[1] then return a[1] < b[1] end
		return not a[4] and b[4]
	end)
	M.live[id] = { commodity = commodity, key = key, rows = rows, t = time() }
	if #others > 0 then
		local low, ref, total = Summary(others)
		Record(id, low, ref, total, time())
	end
	if M.checking == id then M.checking = nil; C_Timer.After(0.1, M.CheckNext) end
	if M.OnListings then M.OnListings(id) end
end

ns.On("COMMODITY_SEARCH_RESULTS_UPDATED", function(id)
	if M.open and ns.Active(KEY) then Read(id, true) end
end)
ns.On("ITEM_SEARCH_RESULTS_UPDATED", function(key)
	if M.open and ns.Active(KEY) then Read(key.itemID, false, key) end
end)

function M.Search(id, key)
	M.Ask("search", function() AH.SendSearchQuery(key or AH.MakeItemKey(id), PRICE, true) end)
end

-- Vérifie une liste d'objets l'un après l'autre.
local queue = {}
function M.Check(list)
	wipe(queue)
	for _, e in ipairs(list) do table.insert(queue, e) end
	M.checking = nil
	M.CheckNext()
end

function M.CheckNext()
	if M.checking or not M.open then return end
	local e = table.remove(queue, 1)
	if M.OnChange then M.OnChange() end
	if not e then return end
	M.checking = e.id
	M.Ask("check", function() AH.SendSearchQuery(e.key or AH.MakeItemKey(e.id), PRICE, true) end)
	C_Timer.After(5, function()
		if M.checking == e.id then M.checking = nil; M.CheckNext() end
	end)
end
function M.Left() return #queue + (M.checking and 1 or 0) end

---------------------------------------------------------------- scan complet
function M.Wait() return math.max(0, COOLDOWN - (time() - (Store().lastFull or 0))) end

local function Status(state, part)
	M.state, M.part = state, part
	if M.OnStatus then M.OnStatus() end
end

-- Bonnes affaires d'un objet : annonces sous le prix marchand, ou nettement sous le prix habituel.
local function Deals(id, rows, into, record, cut)
	local sell = M.VendorSell(id)
	local class = select(6, C_Item.GetItemInfoInstant(id))
	local function Add(kind, limit, back)
		local count, cost, profit, top = 0, 0, 0, 0
		for _, r in ipairs(rows) do
			if r[1] > limit or count >= 40 then break end
			local n = math.min(r[2], 40 - count)
			count, cost, profit, top = count + n, cost + r[1] * n, profit + (back - r[1]) * n, r[1]
		end
		if count > 0 and profit >= (kind == "vendor" and 100 or 200) then
			table.insert(into, { id = id, kind = kind, low = rows[1][1], top = top, count = count, cost = cost, profit = profit, back = back })
			return true
		end
	end
	if sell > 0 and Add("vendor", sell - 1, sell) then return end
	local value, days = Median(record)
	-- Une pièce d'équipement a des bonus variables : il faut plusieurs jours de recul pour s'y fier.
	if value and (days >= 3 or not GEAR[class] and #rows >= 4) then
		Add("flip", value * 0.7, value * (1 - cut))
	end
end

-- from : l'hôtel des ventes du scan, retenu à la demande. La fenêtre a pu être fermée, ou une autre ouverte, pendant la lecture.
local function Finish(lots, from)
	local items, market = Items(from.key)
	local ids, now, deals, found, ratios = {}, time(), {}, {}, {}
	for id in pairs(lots) do table.insert(ids, id) end
	local i = 0
	local function Step()
		local stop = debugprofilestop() + BUDGET
		while i < #ids do
			i = i + 1
			local id = ids[i]
			local low, ref, total = Summary(lots[id])
			-- Comparé aux jours déjà connus, avant d'y ajouter celui-ci.
			local value, days = Median(items[id])
			Record(id, low, ref, total, now, from.key)
			if value and days >= 2 then
				Mark(items[id], ref / value * 100, now)
				table.insert(ratios, ref / value * 100)
			end
			table.insert(found, { id, low, ref, total })
			Deals(id, lots[id], deals, items[id], from.cut)
			if debugprofilestop() > stop then
				Status("reading", 0.7 + 0.3 * i / #ids)
				return C_Timer.After(0, Step)
			end
		end
		table.sort(deals, function(a, b) return a.profit > b.profit end)
		for n = #deals, 201, -1 do deals[n] = nil end
		market.deals, market.scan, market.count = deals, now, #ids
		if #ratios >= 50 then Mark(market, (Middle(ratios)), now) end
		M.Changed()
		Status("idle")
		ns.Print((L["hôtel des ventes scanné : %d objets, %d bonne(s) affaire(s)."]):format(#ids, #deals))
		M.Share(found, now)
	end
	Step()
end

function M.Scan()
	if not M.open or M.state ~= "idle" or M.Wait() > 0 then return end
	if not PixelHubResources then C_AddOns.LoadAddOn("PixelHub_Resources") end
	Status("waiting", 0)
	M.Log(L["scan demandé"])
	Store().lastFull = time()
	M.scanned, M.source = M.neutral, { key = Key(), cut = M.Cut() }
	AH.ReplicateItems()
	C_Timer.After(30, function()
		if M.state == "waiting" then
			Status("idle")
			ns.Print(L["le jeu n'a pas répondu au scan. Il sera possible de réessayer dans un quart d'heure."])
		end
	end)
end

ns.On("REPLICATE_ITEM_LIST_UPDATE", function()
	if M.state ~= "waiting" then return end
	local count, i, lots = AH.GetNumReplicateItems(), 0, {}
	local db, from = Store(), M.source
	db.names, db.levels = db.names or {}, db.levels or {}
	Status("reading", 0)
	local function Step()
		local stop = debugprofilestop() + BUDGET
		while i < count do
			for _ = 1, math.min(50, count - i) do
				local name, _, n, _, _, level, _, _, _, buyout, _, _, _, _, _, _, id = AH.GetReplicateItemInfo(i)
				i = i + 1
				if id and n and n > 0 and buyout and buyout > 0 then
					local rows = lots[id]
					if not rows then
						rows = {}
						lots[id] = rows
						if name and name ~= "" then db.names[id] = name end
						if level and level > 1 then db.levels[id] = level end
					end
					table.insert(rows, { buyout / n, n })
				end
			end
			if debugprofilestop() > stop then
				Status("reading", 0.7 * i / count)
				return C_Timer.After(0, Step)
			end
		end
		if not next(lots) then return Status("idle") end
		Finish(lots, from)
	end
	Step()
end)

---------------------------------------------------------------- faire de l'or
local function Skills()
	local list = {}
	for _, index in pairs({ GetProfessions() }) do
		local name, _, rank, _, _, _, line = GetProfessionInfo(index)
		line = ns.CraftLine(line, name) or line
		if line then list[line] = rank end
	end
	return list
end

-- Où trouver un objet, à ton niveau et avec tes métiers. Renvoie la zone, la chance et la source.
function M.Farm(id, skills)
	local data = PixelHubResources
	local raw = data and data.items[id]
	if not raw then return end
	local level, mine = UnitLevel("player"), UnitFactionGroup("player") == "Alliance" and "A" or "H"
	local best, score
	for kind, list in raw:gmatch("|([KDO]):([^|]*)") do
		if kind ~= "K" or skills[SKINNING] then
			for source, chance in list:gmatch("(%d+)=(%d+)") do
				chance = tonumber(chance) / 1000
				local place = (kind == "O" and data.objects or data.npcs)[tonumber(source)]
				if place and chance >= 0.05 and (not score or chance > score) then
					local ok, name
					if kind == "O" then
						local genre, skill
						name, genre, skill = place:match("^(.-);(.-);(%d+)")
						local line = genre == "h" and HERBS or genre == "m" and MINING or genre == "f" and FISHING
						ok = line and skills[line] and skills[line] >= tonumber(skill)
					else
						local high, rank, camp
						name, high, rank, camp = place:match("^(.-);%d+;(%d+);(%d+);(%u*)")
						high = tonumber(high)
						ok = high <= level + 2 and rank == "0" and not camp:find(mine, 1, true)
					end
					if ok then
						-- La zone où il y en a le plus ; il en faut assez pour que ça vaille le trajet.
						local most, zone = 0, nil
						for map, spots in place:gmatch("|(%d+):([^|]*)") do
							if #spots > most then most, zone = #spots, tonumber(map) end
						end
						if zone and most >= 50 then
							best, score = { zone = zone, source = name, chance = chance, kind = kind }, chance
						end
					end
				end
			end
		end
	end
	return best
end

-- Ce qu'un objet vaut vraiment : prix courant du dernier scan ou prix habituel, le plus prudent des deux.
-- Le prix le plus bas ne compte pas, une seule annonce bradée suffirait à le fausser.
local function Worth(id)
	local price, seen = M.Price(id)
	if not price or time() - seen > 3 * 86400 then return end
	local ref = tonumber((Items()[id].h or ""):match("(%d+):%d+:%d+$"))
	return ref and math.min(ref, (M.Usual(id))) or price
end
M.Worth = Worth

local function Known(spell)
	local ok, info = pcall(C_TradeSkillUI.GetRecipeInfo, spell)
	return ok and info and info.learned
end

M.Learned = Known

local function Yield(spell)
	local ok, info = pcall(C_TradeSkillUI.GetRecipeSchematic, spell, false)
	return ok and info and info.quantityMin and math.max(1, info.quantityMin) or 1
end

-- Coût des composants, au moins cher entre l'hôtel des ventes et un marchand. nil si un prix manque.
function M.Cost(needs)
	local cost = 0
	for id, count in needs:gmatch("(%d+)%*(%d+)") do
		id = tonumber(id)
		local price, vendor = M.Price(id), M.VendorBuy(id)
		if vendor and (not price or vendor < price) then price = vendor end
		if not price then return nil end
		cost = cost + price * tonumber(count)
	end
	return cost
end

function M.CraftCost(id)
	local raw = PixelHubResources and PixelHubResources.items[id]
	local list = raw and raw:match("|F:([^|]*)")
	local best
	for needs, spell in (list or ""):gmatch("%d+/%d+/([^/,]*)/[%d+]*/(%d+)") do
		local cost = M.Cost(needs)
		if cost then
			cost = cost / Yield(tonumber(spell))
			if not best or cost < best then best = cost end
		end
	end
	return best
end

local Build = {}

function Build.deals()
	local _, market = Items()
	local list, money = {}, GetMoney()
	-- Au bout d'une heure, les bonnes affaires sont parties.
	if not market.scan or time() - market.scan > 3600 then return list end
	for _, d in ipairs(market.deals or {}) do
		if d.low <= money then table.insert(list, d) end
	end
	return list
end

function Build.farm(done)
	local list, ids, skills = {}, {}, Skills()
	for id in pairs(Items()) do
		local _, _, _, _, _, class = C_Item.GetItemInfoInstant(id)
		local price = class == 7 and Worth(id)
		if price and price * (1 - M.Cut()) > M.VendorSell(id) then table.insert(ids, { id, price }) end
	end
	table.sort(ids, function(a, b) return a[2] > b[2] end)
	local i = 0
	local function Step()
		local stop = debugprofilestop() + BUDGET
		while i < #ids do
			i = i + 1
			local id, price = ids[i][1], ids[i][2]
			local spot = M.Farm(id, skills)
			if spot then
				spot.id, spot.price, spot.gain = id, price, price * spot.chance * (1 - M.Cut())
				table.insert(list, spot)
			end
			if debugprofilestop() > stop then return C_Timer.After(0, Step) end
		end
		table.sort(list, function(a, b) return a.gain > b.gain end)
		done(list)
	end
	Step()
end

function Build.craft()
	local list, skills = {}, Skills()
	for id, raw in pairs(PixelHubResources and PixelHubResources.items or {}) do
		local made = raw:match("|F:([^|]*)")
		local price = made and Worth(id)
		if price then
			local best
			for skill, level, needs, plans, spell in made:gmatch("(%d+)/(%d+)/([^/,]*)/([%d+]*)/(%d+)") do
				skill, spell = tonumber(skill), tonumber(spell)
				local cost = skills[skill] and skills[skill] >= tonumber(level) and M.Cost(needs)
				if cost then
					local profit = price * Yield(spell) * (1 - M.Cut()) - cost
					if profit >= 50 and (not best or profit > best.profit) then
						best = { id = id, price = price, cost = cost, profit = profit, skill = skill, known = Known(spell), plan = plans ~= "" }
					end
				end
			end
			if best then table.insert(list, best) end
		end
	end
	table.sort(list, function(a, b) return a.profit > b.profit end)
	return list
end

function Build.vendor()
	local list, mine = {}, UnitFactionGroup("player") == "Alliance" and "A" or "H"
	for id in pairs(Items()) do
		local buy, price = M.VendorBuy(id), Worth(id)
		if buy and price then
			local profit = price * (1 - M.Cut()) - buy
			if profit >= 20 and profit >= buy * 0.15 then
				-- Un marchand de ton camp, ou neutre.
				local zone, name
				local raw = PixelHubResources and PixelHubResources.items[id]
				for v in ((raw or ""):match("|V:([^|]*)") or ""):gmatch("%d+") do
					local place = PixelHubResources.npcs[tonumber(v)]
					local who, camp, map = (place or ""):match("^(.-);%d+;%d+;%d+;(%u*)|(%d+)")
					if who and (camp == "" or camp:find(mine, 1, true)) then zone, name = tonumber(map), who; break end
				end
				if zone or Store().vendor[id] then
					table.insert(list, { id = id, cost = buy, price = price, profit = profit, zone = zone, source = name })
				end
			end
		end
	end
	table.sort(list, function(a, b) return a.profit > b.profit end)
	return list
end

-- Renvoie la liste, ou nil si elle est en cours de calcul (OnChange préviendra).
function M.Gold(kind)
	if kind == "deals" then return Build.deals() end
	if not PixelHubResources then C_AddOns.LoadAddOn("PixelHub_Resources") end
	local level = UnitLevel("player")
	local ready = gold[kind]
	if ready and ready.level == level then return ready.list end
	if kind == "farm" then
		if ready and ready.busy then return nil end
		local job = { busy = true }
		gold[kind] = job
		Build.farm(function(list)
			job.busy, job.list, job.level = nil, list, level
			if M.OnChange then M.OnChange() end
		end)
		return job.list
	end
	gold[kind] = { list = Build[kind](), level = level }
	return gold[kind].list
end

---------------------------------------------------------------- prix partagés avec la guilde
-- Éteint par défaut. Après un scan complet, le prix de chaque objet part aux membres de la guilde qui ont aussi activé l'option.
-- Un message = version, royaume (empreinte), camp, heure du scan, puis des objets : numéro, prix courant, prix le plus bas, quantité.
-- Rien d'autre : ni or, ni sacs, ni ventes. Chaque message se suffit : en perdre un ne gêne pas les autres.
local PREFIX, VERSION = "PixelHubHV", "1"
local BASE, FIRST = 89, 35      -- caractères de « # » à « { », donc sans la barre « | », réservée aux liens du jeu
local PACK, HEAD = 17, 10       -- objets par message (250 caractères au plus, le jeu en accepte 255), taille de l'en-tête
local PACE = 1.5                -- secondes entre deux messages : le jeu en redonne un par seconde
local LIMIT = 3000              -- objets envoyés au plus, soit 5 minutes environ ; les plus échangés d'abord
local QUIET = 30 * 60           -- un seul envoi par demi-heure pour toute la guilde
local DAY = 86400
local SIDES = { A = "Alliance", H = "Horde" }
local outbox

local function Code(n, size)
	local out = {}
	for i = size, 1, -1 do
		out[i] = string.char(FIRST + n % BASE)
		n = math.floor(n / BASE)
	end
	return table.concat(out)
end

local function Decode(text, from, size)
	local n = 0
	for i = from, from + size - 1 do
		local b = text:byte(i)
		if not b or b < FIRST or b >= FIRST + BASE then return end
		n = n * BASE + b - FIRST
	end
	return n
end

local function Realm()
	local n = 0
	for i = 1, #(GetRealmName() or "") do n = (n * 31 + GetRealmName():byte(i)) % BASE ^ 3 end
	return n
end

local function Sharing() return ns.Active(KEY) and ns.Opt(KEY, "guild") and IsInGuild() or false end

function M.Listen()
	if ns.Opt(KEY, "guild") then C_ChatInfo.RegisterAddonMessagePrefix(PREFIX) else outbox = nil end
end

local function Push()
	local box = outbox
	if not box then return end
	-- Option coupée, guilde quittée ou envoi trop vieux : on arrête.
	if not Sharing() or time() - box.t > QUIET then outbox = nil return end
	local wait = PACE
	if InCombatLockdown() or C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() then
		wait = 10
	else
		local R = Enum.SendAddonMessageResult
		local result = C_ChatInfo.SendAddonMessage(PREFIX, box[box.i], "GUILD")
		if result == R.Success then
			box.i = box.i + 1
			if box.i > #box then
				outbox = nil
				return ns.Print((L["%d prix partagés avec ta guilde."]):format(box.count))
			end
		elseif result == R.AddonMessageThrottle or result == R.ChannelThrottle or result == R.AddOnMessageLockdown then
			wait = 15
		else
			M.Log(L["partage arrêté, réponse du jeu : "] .. tostring(result))
			outbox = nil
			return
		end
	end
	C_Timer.After(wait, function() if outbox == box then Push() end end)
end

-- found : { { objet, le plus bas, prix courant, quantité } }
function M.Share(found, t)
	-- Fenêtre fermée pendant la lecture : on ne sait plus à coup sûr de quel hôtel des ventes il s'agit.
	if not Sharing() or M.neutral ~= M.scanned or not M.open then return end
	local _, market = Items()
	local camp = M.neutral and "N" or UnitFactionGroup("player") == "Alliance" and "A" or "H"
	local function Quiet() return t - math.max(market.guild or 0, market.shared or 0) < QUIET end
	if Quiet() then return end
	-- Attente au hasard : si deux membres scannent en même temps, un seul envoie.
	C_Timer.After(math.random(5, 20), function()
		if not Sharing() or Quiet() then return end
		market.shared = t
		table.sort(found, function(a, b) return a[3] * a[4] > b[3] * b[4] end)
		local box, part, most = { t = t, i = 1, count = 0 }, {}, BASE ^ 4
		local head = VERSION .. Code(Realm(), 3) .. camp .. Code(t, 5)
		for _, f in ipairs(found) do
			local low, ref = math.floor(f[2] + 0.5), math.floor(f[3] + 0.5)
			if box.count >= LIMIT then break end
			if f[1] < BASE ^ 4 and low > 0 and ref < most then
				table.insert(part, Code(f[1], 4) .. Code(ref, 4) .. Code(low, 4) .. Code(math.min(f[4], BASE ^ 2 - 1), 2))
				box.count = box.count + 1
				if #part == PACK then
					table.insert(box, head .. table.concat(part))
					part = {}
				end
			end
		end
		if #part > 0 then table.insert(box, head .. table.concat(part)) end
		if #box == 0 then return end
		outbox = box
		Push()
	end)
end

local fresh = 0
ns.On("CHAT_MSG_ADDON", function(prefix, text, channel)
	if ns.Readable(prefix) ~= PREFIX or not Sharing() or ns.Readable(channel) ~= "GUILD" then return end
	text = ns.Readable(text)
	if not text or text:sub(1, 1) ~= VERSION or Decode(text, 2, 3) ~= Realm() then return end
	local camp, t, now = text:sub(5, 5), Decode(text, 6, 5), time()
	if camp ~= "N" and not SIDES[camp] or not t or t > now + 300 or t < now - DAY then return end
	local key = (GetRealmName() or "") .. "-" .. (SIDES[camp] or L["Neutre"])
	local items, market = Items(key)
	-- Nos propres messages reviennent aussi. Et un scan à nous, aussi récent, vaut mieux que celui d'un autre.
	if t < (market.scan or 0) + COOLDOWN then return end
	market.guild = math.max(market.guild or 0, t)
	for i = HEAD + 1, #text - 13, 14 do
		local id, ref, low, count = Decode(text, i, 4), Decode(text, i + 4, 4), Decode(text, i + 8, 4), Decode(text, i + 12, 2)
		if id and ref and low and count and count > 0 and low > 0 and low <= ref and C_Item.GetItemInfoInstant(id) then
			local r = items[id]
			local value, days = Median(r)
			-- Un prix sans rapport avec ce qu'on connaît est une erreur ou une blague.
			local odd = value and days >= 3 and (ref > value * 5 or ref < value / 5)
			if not odd and (not r or not r.t or t > r.t) then
				Record(id, low, ref, count, t, key, true)
				if value and days >= 2 then Mark(items[id], ref / value * 100, t) end
			end
		end
	end
	-- Les listes ne sont refaites qu'une fois, quand les messages s'arrêtent.
	fresh = fresh + 1
	local mine = fresh
	C_Timer.After(10, function() if mine == fresh then M.Changed() end end)
end)

---------------------------------------------------------------- or gagné par heure
-- Une séance compte l'or ramassé (créatures, coffres, quêtes) et les objets pillés, à leur prix de revente.
-- Ventes, courrier et échanges sont laissés de côté : l'objet vendu a déjà été compté en le ramassant.
local IDLE = 15 * 60            -- rien gagné depuis un quart d'heure : la séance se met en pause
local ENOUGH = 10 * 60          -- temps passé dans une zone avant de la classer
local wallet, busy, leftAt, ticker, last = nil, nil, -10, nil, 0

-- Par personnage : { now = séance, zones = { [zone] = { t = secondes, gold = cuivre } } }
local function Hunts()
	local db = Store()
	db.hunts = db.hunts or {}
	local me = ns.Readable(UnitGUID("player")) or "?"
	db.hunts[me] = db.hunts[me] or { zones = {} }
	return db.hunts[me]
end
function M.Hunt() return Hunts().now end

-- Une carte du monde, ou le nom du donjon.
local function Place()
	local name, kind = GetInstanceInfo()
	name = ns.Readable(name)
	if kind and kind ~= "none" and name then return name end
	return ns.PlayerZone() or 0
end

local function PlaceName(zone)
	if type(zone) == "string" then return zone end
	local info = zone > 0 and C_Map.GetMapInfo(zone)
	return info and info.name or L["Zone inconnue"]
end

local function Here(s)
	local zone = Place()
	s.zones[zone] = s.zones[zone] or { t = 0, coins = 0, items = {} }
	return s.zones[zone]
end

-- Ce qu'un objet pillé rapporte : marchand s'il est lié, sinon le mieux des deux, commission déduite.
function M.Gain(id)
	local vendor = M.VendorSell(id)
	local bind = select(14, C_Item.GetItemInfo(id))
	if bind == Enum.ItemBind.OnAcquire or bind == Enum.ItemBind.Quest then return vendor end
	local _, days = M.Usual(id)
	-- Une pièce d'équipement a des bonus variables : sans recul, son prix ne veut rien dire.
	if GEAR[select(6, C_Item.GetItemInfoInstant(id)) or 0] and days < 3 then return vendor end
	return math.max(vendor, (Worth(id) or 0) * (1 - M.Cut()))
end

local function Value(items)
	local sum = 0
	for id, n in pairs(items) do sum = sum + M.Gain(id) * n end
	return sum
end

-- Durée, or ramassé, valeur des objets, gain par heure.
function M.HuntTotal()
	local s = M.Hunt()
	if not s then return 0, 0, 0, 0 end
	local worth = Value(s.items)
	return s.t, s.coins, worth, s.t >= 60 and (s.coins + worth) / s.t * 3600 or 0
end

local function Told() if M.OnHunt then M.OnHunt() end end

local function Tick()
	local s, now = M.Hunt(), GetTime()
	local passed = math.min(60, now - last)
	last = now
	if not s or not s.run then return end
	if not ns.Readable(UnitIsAFK("player")) then
		s.t = s.t + passed
		local z = Here(s)
		z.t = z.t + passed
		if s.t - s.seen > IDLE then
			ns.Print(L["rien de gagné depuis un quart d'heure : séance en pause."])
			return M.HuntRun(false)
		end
	end
	Told()
end

function M.HuntRun(on)
	local h = Hunts()
	if ticker then
		ticker:Cancel()
		ticker = nil
	end
	if on then
		h.now = h.now or { at = time(), t = 0, coins = 0, items = {}, zones = {} }
		h.now.seen, h.now.run = h.now.t, true
		wallet, last = ns.Readable(GetMoney()), GetTime()
		ticker = C_Timer.NewTicker(5, Tick)
	elseif h.now and h.now.run then
		h.now.run = false
	end
	Told()
end

-- Met la séance de côté : ses zones rejoignent les moyennes du personnage.
function M.HuntStop()
	local h = Hunts()
	local s = h.now
	if not s then return end
	if not PixelHubResources then C_AddOns.LoadAddOn("PixelHub_Resources") end
	M.HuntRun(false)
	local t, coins, worth, rate = M.HuntTotal()
	for zone, z in pairs(s.zones) do
		if z.t >= 60 then
			local all = h.zones[zone] or { t = 0, gold = 0 }
			-- Au-delà de deux heures, le passé compte moitié moins : ton niveau et les prix changent.
			if all.t > 7200 then all.t, all.gold = all.t / 2, all.gold / 2 end
			all.t, all.gold = all.t + z.t, all.gold + z.coins + Value(z.items)
			h.zones[zone] = all
		end
	end
	h.now = nil
	if t >= 60 then ns.Print((L["séance finie : %s en %s, soit %s par heure."]):format(M.Coins(coins + worth), M.Clock(t), M.Coins(rate))) end
	Told()
end

-- Les zones qui rapportent le plus, séance en cours comprise.
function M.HuntZones()
	local h, all, list = Hunts(), {}, {}
	for zone, z in pairs(h.zones) do all[zone] = { t = z.t, gold = z.gold } end
	for zone, z in pairs(h.now and h.now.zones or {}) do
		local a = all[zone] or { t = 0, gold = 0 }
		a.t, a.gold = a.t + z.t, a.gold + z.coins + Value(z.items)
		all[zone] = a
	end
	for zone, a in pairs(all) do
		if a.t >= ENOUGH then table.insert(list, { name = PlaceName(zone), t = a.t, rate = a.gold / a.t * 3600 }) end
	end
	table.sort(list, function(a, b) return a.rate > b.rate end)
	return list
end

-- « 1 h 05 » ou « 12 min »
function M.Clock(t)
	local minutes = math.floor(t / 60)
	if minutes < 60 then return (L["%d min"]):format(minutes) end
	return (L["%d h %02d"]):format(math.floor(minutes / 60), minutes % 60)
end

for event, key in pairs({ MERCHANT_SHOW = "merchant", AUCTION_HOUSE_SHOW = "auction", MAIL_SHOW = "mail", TRADE_SHOW = "trade" }) do
	ns.On(event, function() busy = key end)
end
for event, key in pairs({ MERCHANT_CLOSED = "merchant", AUCTION_HOUSE_CLOSED = "auction", MAIL_CLOSED = "mail", TRADE_CLOSED = "trade" }) do
	-- L'or arrive parfois juste après la fermeture.
	ns.On(event, function() if busy == key then busy, leftAt = nil, GetTime() end end)
end

ns.On("PLAYER_MONEY", function()
	local now = ns.Readable(GetMoney())
	local won = now and wallet and now - wallet or 0
	wallet = now or wallet
	local s = won > 0 and ns.Active(KEY) and M.Hunt()
	if not s or not s.run or busy or GetTime() - leftAt < 2 then return end
	local z = Here(s)
	s.coins, z.coins, s.seen = s.coins + won, z.coins + won, s.t
end)

-- « Vous recevez le butin : ... », dans la langue du jeu. Achats, courrier et fabrications ont d'autres phrases.
local looted
ns.On("CHAT_MSG_LOOT", function(text)
	local s = ns.Active(KEY) and M.Hunt()
	text = s and s.run and ns.Readable(text)
	if not text then return end
	if not looted then
		looted = {}
		for _, phrase in ipairs({ LOOT_ITEM_SELF or "", LOOT_ITEM_BONUS_ROLL_SELF or "" }) do
			local start = phrase:match("^(.-)%%s")
			if start and start ~= "" then table.insert(looted, start) end
		end
	end
	for _, start in ipairs(looted) do
		if text:sub(1, #start) == start then
			local id = tonumber(text:match("|Hitem:(%d+)"))
			if not id then return end
			local n, z = tonumber(text:match("|h|r%s*x(%d+)")) or 1, Here(s)
			s.items[id], z.items[id], s.seen = (s.items[id] or 0) + n, (z.items[id] or 0) + n, s.t
			return
		end
	end
end)

ns.On("PLAYER_ENTERING_WORLD", function(login, reload)
	local s = M.Hunt()
	if not s or not s.run then return end
	-- Après un /reload la séance continue ; après une vraie connexion elle attend le joueur.
	if login or not ns.Active(KEY) then M.HuntRun(false) elseif reload then M.HuntRun(true) end
end)

---------------------------------------------------------------- ouverture, reprise des anciens prix
ns.On("AUCTION_HOUSE_SHOW", function()
	M.open = true
	M.neutral = NEUTRAL[ns.Readable(C_Map.GetBestMapForUnit("player")) or 0] or false
	wipe(usual)
	wipe(gold)
end)
ns.On("AUCTION_HOUSE_CLOSED", function()
	M.open, M.checking, M.neutral = false, nil, false
	wipe(usual)
	wipe(gold)
	wipe(queue)
	wipe(waiting)
	wipe(order)
	if M.state == "waiting" then Status("idle") end
end)

ns.On("PLAYER_LOGIN", function()
	local db = Store()
	local old = type(SuperMarketDB) == "table" and SuperMarketDB.markets
	if not old or db.imported then return end
	local count = 0
	for key, market in pairs(old) do
		for id, r in pairs(market.items or {}) do
			local obs = r.obs or {}
			for i = 1, #obs, 2 do Record(id, obs[i + 1], obs[i + 1], r.qty or 1, obs[i], key) end
			count = count + 1
		end
	end
	db.imported = true
	if count > 0 then ns.Print((L["%d prix de Super Market repris."]):format(count)) end
end)

---------------------------------------------------------------- infobulles
function M.Ago(t)
	local s = math.max(0, time() - t)
	if s < 90 then return L["à l'instant"] end
	if s < 5400 then return (L["il y a %d min"]):format(s / 60 + 0.5) end
	if s < 129600 then return (L["il y a %d h"]):format(s / 3600 + 0.5) end
	return (L["il y a %d j"]):format(s / 86400 + 0.5)
end

-- « entre 18 h et 21 h »
function M.When(slot)
	return (L["entre %d h et %d h"]):format((slot - 1) * PART, slot * PART)
end

function M.Coins(c)
	if c < 0 then return "-" .. C_CurrencyInfo.GetCoinTextureString(math.floor(-c + 0.5)) end
	return C_CurrencyInfo.GetCoinTextureString(math.floor(c + 0.5))
end

ns.On("PLAYER_LOGIN", function()
	TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
		local id = data and ns.Readable(data.id)
		if not id or tooltip ~= GameTooltip or not ns.Active(KEY) or not ns.Opt(KEY, "tip") then return end
		local price, seen = M.Price(id)
		if not price then return end
		tooltip:AddDoubleLine(L["Hôtel des ventes |cff8c8779("] .. (M.FromGuild(id) and L["guilde, "] or "") .. M.Ago(seen) .. ")|r", M.Coins(price), 1, 0.82, 0.36, 1, 1, 1)
		local value, days = M.Usual(id)
		if value and days > 1 then tooltip:AddDoubleLine(L["Prix habituel"], M.Coins(value), 0.7, 0.7, 0.7, 1, 1, 1) end
		if IsShiftKeyDown() then
			local cost = M.CraftCost(id)
			if cost then tooltip:AddDoubleLine(L["Coût de fabrication"], M.Coins(cost), 0.7, 0.7, 0.7, 1, 1, 1) end
			local size = select(8, C_Item.GetItemInfo(id)) or 1
			if size > 1 then tooltip:AddDoubleLine(L["La pile de "] .. size, M.Coins(price * size), 0.7, 0.7, 0.7, 1, 1, 1) end
			local hours = M.Hours(id)
			if hours.best then tooltip:AddDoubleLine(L["Se vend plus cher"], M.When(hours.best) .. (" (+%d %%)"):format(hours.gain * 100 + 0.5), 0.7, 0.7, 0.7, 1, 1, 1) end
		end
	end)
end)
