-- Prix de l'hôtel des ventes : scan complet, historique, et ce qui rapporte à ton niveau. L'interface est dans Auction.lua.
local _, ns = ...
local L = ns.L
local KEY = "auction"
local AH = C_AuctionHouse
local M = { state = "idle", live = {} }
ns.Market = M

local KEEP = 21               -- jours d'historique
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
local function Record(id, low, ref, count, t, key)
	local items = Items(key)
	low = math.floor(low + 0.5)
	if low <= 0 then return end
	local r = items[id]
	if not r then r = {}; items[id] = r end
	if not r.t or t >= r.t then r.p, r.t, r.q = low, t, count end
	usual[id] = nil
	if not ref then return end
	ref = math.floor(ref + 0.5)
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

-- Prix habituel : médiane des jours connus. Renvoie aussi le nombre de jours.
function M.Usual(id)
	local u = usual[id]
	if not u then
		local refs = {}
		for _, d in ipairs(M.History(id)) do table.insert(refs, d.ref) end
		table.sort(refs)
		local n = #refs
		local value = n > 0 and (refs[math.floor((n + 1) / 2)] + refs[math.ceil((n + 1) / 2)]) / 2 or nil
		u = { value, n }
		usual[id] = u
	end
	return u[1], u[2]
end

function M.Price(id)
	local r = Items()[id]
	if r then return r.p, r.t, r.q end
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
local function Deals(id, rows, into)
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
	local value, days = M.Usual(id)
	-- Une pièce d'équipement a des bonus variables : il faut plusieurs jours de recul pour s'y fier.
	if value and (days >= 3 or not GEAR[class] and #rows >= 4) then
		Add("flip", value * 0.7, value * (1 - M.Cut()))
	end
end

local function Finish(lots)
	local ids, now, deals = {}, time(), {}
	for id in pairs(lots) do table.insert(ids, id) end
	local i = 0
	local function Step()
		local stop = debugprofilestop() + BUDGET
		while i < #ids do
			i = i + 1
			local id = ids[i]
			local low, ref, total = Summary(lots[id])
			Record(id, low, ref, total, now)
			Deals(id, lots[id], deals)
			if debugprofilestop() > stop then
				Status("reading", 0.7 + 0.3 * i / #ids)
				return C_Timer.After(0, Step)
			end
		end
		table.sort(deals, function(a, b) return a.profit > b.profit end)
		for n = #deals, 201, -1 do deals[n] = nil end
		local _, market = Items()
		market.deals, market.scan, market.count = deals, now, #ids
		M.Changed()
		Status("idle")
		ns.Print((L["hôtel des ventes scanné : %d objets, %d bonne(s) affaire(s)."]):format(#ids, #deals))
	end
	Step()
end

function M.Scan()
	if not M.open or M.state ~= "idle" or M.Wait() > 0 then return end
	if not PixelHubResources then C_AddOns.LoadAddOn("PixelHub_Resources") end
	Status("waiting", 0)
	M.Log(L["scan demandé"])
	Store().lastFull = time()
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
	local db = Store()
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
		Finish(lots)
	end
	Step()
end)

---------------------------------------------------------------- faire de l'or
local function Skills()
	local list = {}
	for _, index in pairs({ GetProfessions() }) do
		local _, _, rank, _, _, _, line = GetProfessionInfo(index)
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
		tooltip:AddDoubleLine(L["Hôtel des ventes |cff8c8779("] .. M.Ago(seen) .. ")|r", M.Coins(price), 1, 0.82, 0.36, 1, 1, 1)
		local value, days = M.Usual(id)
		if value and days > 1 then tooltip:AddDoubleLine(L["Prix habituel"], M.Coins(value), 0.7, 0.7, 0.7, 1, 1, 1) end
		if IsShiftKeyDown() then
			local cost = M.CraftCost(id)
			if cost then tooltip:AddDoubleLine(L["Coût de fabrication"], M.Coins(cost), 0.7, 0.7, 0.7, 1, 1, 1) end
			local size = select(8, C_Item.GetItemInfo(id)) or 1
			if size > 1 then tooltip:AddDoubleLine(L["La pile de "] .. size, M.Coins(price * size), 0.7, 0.7, 0.7, 1, 1, 1) end
		end
	end)
end)
