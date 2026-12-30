-- Hôtel des ventes : acheter, vendre, suivre ses ventes et trouver quoi faire pour gagner de l'or.
-- Les prix et les calculs sont dans Market.lua. Rien n'est acheté ni vendu sans un clic du joueur.
local _, ns = ...
local L = ns.L
local C, M = ns.C, ns.Market
local AH = C_AuctionHouse
local KEY = "auction"
local WIDTH, HEIGHT = 924, 712
local LEFT, RIGHT = 548, 322      -- largeurs des deux colonnes
local ROWS, ROW = 12, 35
local LOTS = 6
local DURATIONS = { "12 h", "24 h", "48 h" }
local LINES = { [129] = L["Secourisme"], [164] = L["Forge"], [165] = L["Travail du cuir"], [171] = L["Alchimie"], [185] = L["Cuisine"],
	[186] = L["Minage"], [197] = L["Couture"], [202] = L["Ingénierie"], [333] = L["Enchantement"] }
local GREEN, RED, GREY = "|cff5ad973", "|cffff6a50", "|cff8c8779"

local window, grid, sheet
local listed = 0                  -- demandes d'annonces déjà envoyées
local tab, gain = "buy", "farm"
local offset, sorted, reverse = 0, nil, false
local category                    -- type d'objet choisi : { name, icon, filters }
local results, owned              -- réponses du jeu : recherche, ventes en cours
local pick                        -- objet de la fiche : { id, key, name, loc, own }
local lot                         -- annonce choisie (objets vendus à l'unité)
local step, quote                 -- achat ou vente en attente de confirmation
local typed = false               -- prix de vente choisi par le joueur : on n'y touche plus
local native = false              -- le joueur a demandé la fenêtre du jeu
local Refresh, Select, ShowSheet

---------------------------------------------------------------- outils
local Coins = M.Coins

local function Name(e)
	if e.name then return e.name end
	local info = e.key and AH.GetItemKeyInfo(e.key)
	e.name = info and info.itemName or M.Name(e.id)
	return e.name or L["Chargement..."]
end

local function Colored(e)
	local quality = select(3, C_Item.GetItemInfo(e.id))
	local color = quality and ITEM_QUALITY_COLORS[quality]
	return color and color.hex .. Name(e) .. "|r" or Name(e)
end

local function Say(text) if sheet then sheet.note:SetText(text or "") end end

local function Reset()
	if step == "wait" or step == "buy" and pick and M.live[pick.id] and M.live[pick.id].commodity then AH.CancelCommoditiesPurchase() end
	step, quote = nil, nil
end

-- Le jeu n'accepte pas toujours les pièces de cuivre.
local function Round(price)
	price = math.max(1, math.floor(price))
	if not AH.SupportsCopperValues() then price = math.max(100, math.floor(price / 100) * 100) end
	return price
end

---------------------------------------------------------------- liste d'achats
local function Wanted(id)
	for i, w in ipairs(M.Store().list) do if w.id == id then return w, i end end
end

-- Chez un marchand : ce que le joueur a demandé d'acheter pour fabriquer un objet (w.order) est pris dès que le marchand en vend.
-- Une demande ne sert qu'une fois : les autres lignes de la liste ne sont jamais achetées seules.
local counter, soon = false, false    -- marchand ouvert ; achat déjà prévu
local asked = {}                      -- achats envoyés, en attente dans les sacs : objet -> { count, cost, goal, at }

-- order.base : ce que le joueur avait à la première demande ; puis, par objet à fabriquer, ce qu'il faut en plus.
-- Deux objets qui veulent la même bobine en demandent donc deux ; redemander le même objet ne change rien.
local function Goal(order)
	local goal = order.base
	for key, more in pairs(order) do if key ~= "base" then goal = goal + more end end
	return goal
end

local function Shop()
	soon = false
	if not counter or not ns.Active(KEY) or not ns.Opt(KEY, "merchant") then return end
	local sold, money = {}, GetMoney()
	for i = 1, GetMerchantNumItems() do
		local info, id = C_MerchantFrame.GetItemInfo(i), GetMerchantItemID(i)
		-- Seulement contre de l'or.
		if info and id and (info.price or 0) > 0 and not info.hasExtendedCost and info.isPurchasable ~= false then sold[id] = { i, info } end
	end
	for _, w in ipairs(M.Store().list) do
		local s, sent = sold[w.id], asked[w.id]
		if w.order and s and not (sent and GetTime() - sent.at < 2) then
			local index, info = s[1], s[2]
			local have = C_Item.GetItemCount(w.id, true) or 0
			local pack = math.max(1, info.stackCount or 1)
			local packs = math.ceil((Goal(w.order) - have) / pack)
			if packs <= 0 then w.order = nil end
			if (info.numAvailable or -1) >= 0 then packs = math.min(packs, info.numAvailable) end
			local cost = packs * info.price
			if packs > 0 and cost > money then
				ns.Print((L["pas assez d'or pour acheter %d x %s (%s)."]):format(packs * pack, Name(w), Coins(cost)))
			elseif packs > 0 then
				money = money - cost
				asked[w.id] = { count = packs * pack, cost = cost, goal = have + packs * pack, at = GetTime() }
				local most = math.max(1, math.floor((GetMerchantItemMaxStack(index) or pack) / pack))
				while packs > 0 do
					BuyMerchantItem(index, math.min(packs, most) * pack)
					packs = packs - most
				end
			end
		end
	end
end

local function ShopSoon(delay)
	if soon or not counter then return end
	soon = true
	C_Timer.After(delay, Shop)
end

-- Un petit délai : la réparation et la vente du gris passent d'abord, l'or est alors à jour.
ns.On("MERCHANT_SHOW", function()
	counter = true
	if not IsShiftKeyDown() then ShopSoon(0.4) end
end)
ns.On("MERCHANT_CLOSED", function() counter = false end)

-- L'achat n'est annoncé, et la ligne retirée, qu'une fois l'objet dans les sacs.
ns.On("BAG_UPDATE_DELAYED", function()
	for id, a in pairs(asked) do
		local have = C_Item.GetItemCount(id, true) or 0
		if have >= a.goal then
			asked[id] = nil
			local w, i = Wanted(id)
			ns.Print((L["acheté : %d x %s pour %s."]):format(a.count, w and Name(w) or M.Name(id) or "?", Coins(a.cost)))
			if w and w.order and have >= Goal(w.order) then
				w.order = nil
				if have >= (w.need or 0) then table.remove(M.Store().list, i) end
			end
			if window then Refresh() end
		elseif GetTime() - a.at > 5 then asked[id] = nil end
	end
end)

-- À ajouter au message, quand aucun marchand n'est ouvert.
function ns.ShopHint()
	return not counter and ns.Active(KEY) and ns.Opt(KEY, "merchant") and " " .. L["Ce qu'un marchand vend sera acheté dès que tu lui parles."] or ""
end

-- count : le nombre à avoir en tout. order : l'objet à fabriquer, pour acheter aussi chez le premier marchand qui en vend.
function ns.AuctionNeed(id, count, name, order)
	if not ns.Active(KEY) then return ns.Print(L["active le module Hôtel des ventes."]) end
	local w = Wanted(id)
	if w then w.need = math.max(w.need or 0, count or 0) else
		w = { id = id, name = name or M.Name(id), need = count }
		table.insert(M.Store().list, w)
	end
	if order then
		w.order = w.order or { base = C_Item.GetItemCount(id, true) or 0 }
		w.order[order] = math.max(0, count - w.order.base)
		w.need = math.max(w.need, Goal(w.order))
		ShopSoon(0)
	end
	if window then Refresh() end
end

---------------------------------------------------------------- contenu des onglets
-- Chaque ligne : { id, key, name, sub, c = { texte, texte, texte }, s = { valeurs de tri } }
local HEADS = {
	buy = { L["En vente"], L["Le moins cher"], L["% habituel"] },
	wear = { L["Pour toi"], L["Le moins cher"], L["% habituel"] },
	list = { L["Il t'en faut"], L["Le moins cher"], L["% habituel"] },
	sell = { L["Nombre"], L["Prix HV"], L["Conseil"] },
	own = { L["Nombre"], L["Ton prix"], L["État"] },
	deals = { L["Coût"], "Profit", L["Quantité"] },
	farm = { "Chance", L["Prix"], L["Gain moyen"] },
	craft = { L["Coût"], L["Revente"], "Profit" },
	vendor = { L["Achat"], L["Prix HV"], "Profit" },
	hour = { L["Nombre"], L["Prix"], L["Valeur"] },
}

local function Against(price, value)
	if not value then return GREY .. "?|r", 0 end
	local part = math.min(99999, price / value * 100)
	return (part <= 80 and GREEN or part >= 130 and RED or "") .. (L["%d %%"]):format(part + 0.5) .. (part <= 80 and "|r" or part >= 130 and "|r" or ""), part
end

-- Le lien de la variante exacte, pour la noter comme le ferait l'infobulle.
local function VariantLink(id, key)
	if not key or (key.itemSuffix or 0) == 0 and (key.itemLevel or 0) == 0 then return "item:" .. id end
	local link = AH.GetItemKeySampleLink and AH.GetItemKeySampleLink(key)
	if link then return link end
	local tip = C_TooltipInfo.GetItemKey and C_TooltipInfo.GetItemKey(key.itemID, key.itemLevel or 0, key.itemSuffix or 0, AH.GetItemKeyRequiredLevel(key))
	return tip and ns.Readable(tip.hyperlink)
end

local Rows = {}

function Rows.buy()
	local list = {}
	if results then
		local wear = false
		for _, r in ipairs(results) do
			local id = r.itemKey.itemID
			local price = r.minPrice > 0 and r.minPrice or nil
			local text, part = Against(price or 0, price and M.Usual(id))
			local e = { id = id, key = not r.known and r.itemKey or nil, c = { r.totalQuantity, price and Coins(price) or GREY .. L["enchère|r"], text },
				s = { r.totalQuantity, price or math.huge, part } }
			-- Une arme ou une armure que tu peux porter : ce qu'elle t'apporterait.
			if ns.GearCan(id) then
				r.link = r.link or VariantLink(id, e.key)
				e.mine = ns.GearJudge(r.link)
			end
			wear = wear or e.mine ~= nil
			table.insert(list, e)
		end
		if wear then
			for _, e in ipairs(list) do
				local r = e.mine
				e.c[1] = not r and GREY .. "-|r" or r.empty and r.gain > 0 and not r.unfit and GREEN .. L["vide|r"] or math.abs(r.percent) < 1 and "=" or (r.percent > 0 and GREEN or RED) .. (L["%+d %%|r"]):format(math.max(-100, math.min(999, r.percent)))
				if e.s[1] > 1 then e.sub = e.s[1] .. L[" en vente"] end
				e.s[1] = r and r.gain or -math.huge
			end
		end
		return list, wear and "wear" or "buy", L["Aucune annonce pour cette recherche."], results[1] and results[1].known and (window.wait and L["Prix du dernier scan, annonces du moment en cours de lecture..."] or L["Prix du dernier scan"]) or nil
	end
	for _, w in ipairs(M.Store().list) do
		local price, seen = M.Price(w.id)
		local have = C_Item.GetItemCount(w.id, true) or 0
		local text, part = Against(price or 0, price and M.Usual(w.id))
		local need = w.need and w.need > 0
		table.insert(list, { id = w.id, name = w.name, listed = true, sub = seen and L["Prix vu "] .. M.Ago(seen) or L["Jamais vu à l'HV"],
			c = { need and (have >= w.need and GREEN or "") .. have .. " / " .. w.need .. (have >= w.need and "|r" or "") or have,
				price and Coins(price) or "-", text }, s = { w.need or 0, price or 0, part } })
	end
	return list, "list", L["Cherche un objet au-dessus. Ceux que tu ajoutes à ta liste d'achats restent affichés ici."]
end

-- Le conseil : hôtel des ventes ou marchand, commission et risque d'invendu compris.
local function Advice(id, price)
	local vendor = M.VendorSell(id)
	if not price then return vendor > 0 and GREY .. L["à scanner|r"] or GREY .. "?|r", 0 end
	local net = price * (1 - M.Cut())
	if net > vendor * 1.2 + 1 then return GREEN .. L["HV|r"], net - vendor end
	return vendor > 0 and L["Marchand"] or L["HV"], 0
end

function Rows.sell()
	local list, byItem, total = {}, {}, 0
	for bag = 0, 5 do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if info and not info.isBound and not info.isLocked then
				local loc = ItemLocation:CreateFromBagAndSlot(bag, slot)
				if AH.IsSellItemValid(loc, false) then
					local commodity = AH.GetItemCommodityStatus(loc) == Enum.ItemCommodityStatus.Commodity
					local mark = commodity and info.itemID or info.hyperlink
					local e = byItem[mark]
					if e then e.count = e.count + info.stackCount else
						e = { id = info.itemID, name = info.itemName, bag = bag, slot = slot, count = info.stackCount }
						byItem[mark] = e
						table.insert(list, e)
					end
				end
			end
		end
	end
	for _, e in ipairs(list) do
		local price = M.Price(e.id)
		local worth = M.Worth(e.id) or price
		local text, extra = Advice(e.id, worth)
		e.c = { e.count, price and Coins(price) or "-", text }
		e.s = { e.count, price or 0, extra * e.count }
		total = total + math.max(worth and worth * (1 - M.Cut()) or 0, M.VendorSell(e.id)) * e.count
	end
	if not sorted then table.sort(list, function(a, b)
		if a.s[3] ~= b.s[3] then return a.s[3] > b.s[3] end
		return Name(a) < Name(b)
	end) end
	local hours = M.Hours()
	return list, "sell", M.open and L["Rien à vendre dans tes sacs."] or L["Ouvre l'hôtel des ventes pour voir ce que tu peux vendre."],
		#list > 0 and L["Tes sacs valent environ "] .. Coins(total) .. (hours.best and (L["   -   prix plus hauts %s (+%d %%)"]):format(M.When(hours.best), hours.gain * 100 + 0.5) or "") or nil
end

function Rows.own()
	local list, total = {}, 0
	for _, o in ipairs(owned or {}) do
		local id, price = o.itemKey.itemID, o.buyoutAmount or o.bidAmount or 0
		local sold = o.status == Enum.AuctionStatus.Sold
		local low, seen = nil, M.live[id]
		for _, r in ipairs(seen and seen.rows or {}) do if not r[4] then low = r[1]; break end end
		if not seen then low = M.Price(id) end
		local text, rank = GREEN .. L["la moins chère|r"], 1
		if sold then text, rank = L["|cffffd15cvendu !|r"], 0
		elseif low and low < price then text, rank = RED .. L["dépassée|r"], 2 end
		if not sold then total = total + price * o.quantity * (1 - M.Cut()) end
		table.insert(list, { id = id, key = o.itemKey, own = o, sold = sold, late = rank == 2,
			c = { o.quantity, Coins(price), text }, s = { o.quantity, price, rank } })
	end
	return list, "own", M.open and L["Tu n'as rien en vente."] or L["Ouvre l'hôtel des ventes pour voir tes ventes."],
		total > 0 and L["Si tout se vend : "] .. Coins(total) or nil
end

local function Zone(map)
	local info = map and C_Map.GetMapInfo(map)
	return info and info.name or ""
end

local EMPTY = {
	deals = L["Pas de bonne affaire récente dans ton budget. Lance un scan à l'hôtel des ventes : elles restent affichées une heure."],
	farm = L["Rien pour l'instant. Il faut d'abord un scan de l'hôtel des ventes."],
	craft = L["Aucune fabrication rentable avec tes métiers aux prix connus."],
	vendor = L["Aucun objet de marchand à revendre avec profit aux prix connus."],
}

-- La séance en cours : ce que tu as ramassé, le plus rentable d'abord.
local function Loot()
	local list, s = {}, M.Hunt()
	for id, n in pairs(s and s.items or {}) do
		local each = M.Gain(id)
		table.insert(list, { id = id, c = { n, Coins(each), Coins(each * n) }, s = { n, each, each * n } })
	end
	if not sorted then table.sort(list, function(a, b)
		if a.s[3] ~= b.s[3] then return a.s[3] > b.s[3] end
		return a.id < b.id
	end) end
	return list, "hour", s and L["Rien de ramassé pour l'instant."] or L["Démarre une séance avant de partir : ton or et ton butin seront comptés, avec ce que tu gagnes par heure."],
		#list > 0 and L["Prix du dernier scan ou du marchand, commission déduite"] or nil
end

function Rows.gold()
	if gain == "hour" then return Loot() end
	local source = M.Gold(gain)
	if not source then return {}, gain, L["Calcul en cours..."] end
	local list = {}
	for _, g in ipairs(source) do
		local e = { id = g.id, gold = g }
		if gain == "deals" then
			e.sub = g.kind == "vendor" and L["À revendre au marchand, sans risque"] or L["À remettre à l'HV à "] .. Coins(M.Usual(g.id) or 0)
			e.c, e.s = { Coins(g.cost), GREEN .. "+|r " .. Coins(g.profit), g.count }, { g.cost, g.profit, g.count }
		elseif gain == "farm" then
			e.sub = g.source .. " - " .. Zone(g.zone)
			e.c, e.s = { (L["%d %%"]):format(g.chance * 100 + 0.5), Coins(g.price), Coins(g.gain) }, { g.chance, g.price, g.gain }
		elseif gain == "craft" then
			e.sub = (LINES[g.skill] or L["Métier"]) .. (g.known and "" or g.plan and L[" - plan à trouver"] or L[" - à apprendre si besoin"])
			e.c, e.s = { Coins(g.cost), Coins(g.price), GREEN .. "+|r " .. Coins(g.profit) }, { g.cost, g.price, g.profit }
		else
			e.sub = g.source and g.source .. " - " .. Zone(g.zone) or L["Vu chez un marchand"]
			e.c, e.s = { Coins(g.cost), Coins(g.price), GREEN .. "+|r " .. Coins(g.profit) }, { g.cost, g.price, g.profit }
		end
		table.insert(list, e)
	end
	return list, gain, EMPTY[gain], gain == "farm" and #list > 0 and L["Gain moyen par créature tuée ou par récolte, à ton niveau"] or nil
end

---------------------------------------------------------------- achat
-- Coût de n unités d'après les annonces, les moins chères d'abord et sans les tiennes.
local function Total(live, n)
	local cost, left = 0, n
	for _, r in ipairs(live.rows) do
		if not r[4] and left > 0 then
			local take = math.min(left, r[2])
			cost, left = cost + take * r[1], left - take
		end
	end
	return cost, n - left
end

local function Count() return math.max(1, tonumber(sheet.count:GetText()) or 1) end

local function BuyClick()
	local live = pick and M.live[pick.id]
	if not live or not M.open then return end
	if live.commodity then
		local n = Count()
		if step == "buy" and quote then
			AH.ConfirmCommoditiesPurchase(pick.id, quote.count)
			step = "sent"
			Say(L["Achat envoyé..."])
		elseif not step then
			local cost, found = Total(live, n)
			if found == 0 then return Say(L["Rien à acheter."]) end
			if cost > GetMoney() then return Say(RED .. L["Pas assez d'argent.|r"]) end
			step, quote = "wait", { count = found }
			AH.StartCommoditiesPurchase(pick.id, found)
			Say(L["Le jeu vérifie le prix..."])
		end
	elseif step ~= "sent" then
		local row = lot and live.rows[lot]
		if not row or row[4] then return Say(L["Choisis une annonce dans la liste."]) end
		if row[1] > GetMoney() then return Say(RED .. L["Pas assez d'argent.|r"]) end
		if step == "buy" and quote.auction == row[3] then
			AH.PlaceBid(row[3], row[1])
			step = "sent"
			Say(L["Achat envoyé..."])
		else
			step, quote = "buy", { auction = row[3], total = row[1], count = 1 }
			Say(L["Clique encore pour confirmer."])
		end
	end
	ShowSheet()
end

ns.On("COMMODITY_PRICE_UPDATED", function(_, total)
	if step ~= "wait" then return end
	step, quote.total = "buy", total
	Say(L["Clique encore pour confirmer."])
	ShowSheet()
end)

local function Failed(text)
	return function()
		if step ~= "wait" and step ~= "buy" and step ~= "sent" then return end
		step, quote = nil, nil
		Say(RED .. text .. "|r")
		ShowSheet()
	end
end
ns.On("COMMODITY_PRICE_UNAVAILABLE", Failed(L["Le prix a changé, réessaie."]))
ns.On("COMMODITY_PURCHASE_FAILED", Failed(L["L'achat a échoué."]))

local function Bought()
	if step ~= "sent" or not pick then return end
	local count = quote and quote.count or 1
	ns.Print((L["acheté : %d x %s pour %s."]):format(count, Name(pick), Coins(quote and quote.total or 0)))
	step, quote, lot = nil, nil, nil
	Say(GREEN .. L["Acheté ! C'est dans ton courrier.|r"])
	local w, i = Wanted(pick.id)
	if w and w.need and w.need > 0 then
		w.need = w.need - count
		if w.need <= (C_Item.GetItemCount(w.id, true) or 0) then table.remove(M.Store().list, i) end
	end
	M.Search(pick.id, pick.key)
	Refresh()
end
ns.On("COMMODITY_PURCHASE_SUCCEEDED", Bought)
ns.On("AUCTION_HOUSE_PURCHASE_COMPLETED", Bought)

ns.On("AUCTION_HOUSE_SHOW_ERROR", function()
	if not step then return end
	step, quote = nil, nil
	Say(RED .. L["Le jeu a refusé.|r"])
	ShowSheet()
end)

---------------------------------------------------------------- vente
local function Location()
	if not pick or not pick.bag then return end
	-- L'objet a pu bouger dans les sacs.
	local loc = ItemLocation:CreateFromBagAndSlot(pick.bag, pick.slot)
	if C_Item.DoesItemExist(loc) and C_Item.GetItemID(loc) == pick.id then return loc end
end

local function IsCommodity(loc) return AH.GetItemCommodityStatus(loc) == Enum.ItemCommodityStatus.Commodity end

local function Typed()
	local g, s, c = sheet.gold:GetText(), sheet.silver:GetText(), sheet.copper:GetText()
	return (tonumber(g) or 0) * 10000 + (tonumber(s) or 0) * 100 + (tonumber(c) or 0)
end

local function Type(price)
	sheet.gold:SetText(tostring(math.floor(price / 10000)))
	sheet.silver:SetText(tostring(math.floor(price / 100) % 100))
	sheet.copper:SetText(tostring(price % 100))
end

-- Prix conseillé : juste sous la concurrence, sans suivre une annonce bradée.
local function Suggest()
	local live, value = M.live[pick.id], (M.Usual(pick.id))
	local vendor = M.VendorSell(pick.id)
	local price, why
	local first = live and live.rows[1]
	if first and first[4] then
		price, why = first[1], L["Tu es déjà le moins cher."]
	elseif first then
		if value and first[1] < value * 0.5 then
			price, why = value * 0.95, L["Une annonce est bradée : prix habituel conseillé."]
		else
			-- Une pièce de cuivre de moins, ou le même prix si le jeu ne gère pas le cuivre.
			price = AH.SupportsCopperValues() and first[1] - 1 or first[1]
			why = L["Juste sous la moins chère."]
		end
	elseif value then
		price, why = value, L["Personne n'en vend : prix habituel."]
	else
		price, why = vendor > 0 and vendor * 5 or 10000, L["Aucun prix connu : à toi de juger."]
	end
	price = Round(price)
	if vendor > 0 and price * (1 - M.Cut()) <= vendor then why = RED .. L["Un marchand t'en donne autant : vends-le lui.|r"] end
	return price, why
end

local function SellClick()
	local loc = Location()
	if not loc or not M.open then return Say(RED .. L["Objet introuvable dans tes sacs.|r"]) end
	local price, count, duration = Typed(), Count(), ns.db.auction.duration or 2
	price = Round(price)
	count = math.min(count, AH.GetAvailablePostCount(loc))
	if count < 1 then return end
	if step == "post" then
		if IsCommodity(loc) then AH.ConfirmPostCommodity(loc, duration, count, price) else AH.ConfirmPostItem(loc, duration, count, nil, price) end
		step = "posted"
		return ShowSheet()
	end
	if step then return end
	-- Garde-fou contre la faute de frappe.
	local value = M.Usual(pick.id)
	if value and price < value * 0.4 and quote ~= price then
		quote = price
		return Say(RED .. L["Très en dessous du prix habituel. Clique encore si c'est voulu.|r"])
	end
	local confirm
	if IsCommodity(loc) then confirm = AH.PostCommodity(loc, duration, count, price) else confirm = AH.PostItem(loc, duration, count, nil, price) end
	step = confirm and "post" or "posted"
	quote = nil
	Say(confirm and L["Le jeu demande une confirmation : clique encore."] or L["Mise en vente..."])
	ShowSheet()
end

ns.On("AUCTION_HOUSE_AUCTION_CREATED", function()
	if step ~= "posted" then return end
	step = nil
	Say(GREEN .. L["En vente !|r"])
	ns.Sound("AUCTION_WINDOW_OPEN")
	-- Passe à l'objet suivant une fois les sacs à jour.
	C_Timer.After(0.5, function()
		if tab ~= "sell" or not window or not window:IsShown() or step then return end
		pick = nil
		Refresh()
		local nextOne = grid.list[1]
		if nextOne then Select(nextOne) else ShowSheet() end
	end)
end)

local function CancelClick()
	local o = pick and pick.own
	if not o or pick.sold or step == "leaving" or not AH.CanCancelAuction(o.auctionID) then return end
	if step == "cancel" then
		AH.CancelAuction(o.auctionID)
		step = "leaving"
		Say(L["Retrait envoyé..."])
	else
		step = "cancel"
		local cost = AH.GetCancelCost(o.auctionID)
		Say(L["Le dépôt est perdu"] .. (cost > 0 and L[", et le retrait coûte "] .. Coins(cost) or "") .. L[". Clique encore pour confirmer."])
	end
	ShowSheet()
end

local function AskOwned()
	M.Ask("owned", function() AH.QueryOwnedAuctions({ { sortOrder = Enum.AuctionHouseSortOrder.Name, reverseSort = false } }) end)
end

-- Le jeu prévient d'une vente où que tu sois.
ns.On("AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION", function(kind)
	if ns.Active("auction") and kind == Enum.AuctionHouseNotification.AuctionSold then ns.Play("sold") end
end)

ns.On("AUCTION_CANCELED", function()
	if pick and pick.own then pick, step = nil, nil end
	if M.open and ns.Active(KEY) then AskOwned() end
end)

ns.On("OWNED_AUCTIONS_UPDATED", function()
	if not ns.Active(KEY) then return end
	owned = {}
	for i = 1, AH.GetNumOwnedAuctions() do
		local o = AH.GetOwnedAuctionInfo(i)
		if o then table.insert(owned, o) end
	end
	if window and tab == "own" then Refresh() end
end)

---------------------------------------------------------------- recherche
-- Un objet appartient-il à la catégorie ? (recherche loin de l'hôtel des ventes)
local function Fits(id)
	if not category then return true end
	local _, _, _, _, _, class, sub = C_Item.GetItemInfoInstant(id)
	for _, f in ipairs(category.filters) do
		if f.classID == class and (not f.subClassID or f.subClassID == sub)
			and (not f.inventoryType or f.inventoryType == C_Item.GetItemInventoryTypeByID(id)) then return true end
	end
	return false
end

-- Ce que les derniers scans connaissent déjà.
local Level = M.Level

local function Known(words)
	if not PixelHubResources then C_AddOns.LoadAddOn("PixelHub_Resources") end
	local list, low, high = {}, M.Store().low or 0, M.Store().high or 999
	for id, r in pairs(M.Items()) do
		local name = M.Name(id)
		local level = (low > 0 or high < 999) and Level(id) or 0
		if (words == "" or name and ns.Plain(name):find(words, 1, true)) and (level == 0 or level >= low and level <= high) and Fits(id) then
			table.insert(list, { itemKey = { itemID = id }, known = true, minPrice = r.p, totalQuantity = r.q or 0 })
		end
	end
	table.sort(list, function(a, b)
		if a.minPrice ~= b.minPrice then return a.minPrice < b.minPrice end
		return a.itemKey.itemID < b.itemKey.itemID
	end)
	for i = #list, 501, -1 do list[i] = nil end
	return list
end

-- Envoie la recherche au jeu. Sans réponse, ou si la réponse est vide, on redemande une fois :
-- la fenêtre du jeu fait aussi ses propres demandes à l'ouverture, et sa réponse peut arriver à la place de la nôtre.
local asked, tries = 0, 0
local function Send()
	asked, tries = asked + 1, tries + 1
	local mine, text = asked, strtrim(window.search:GetText() or "")
	-- Comme la fenêtre du jeu : toutes les qualités cochées.
	local filters, F = {}, Enum.AuctionHouseFilter
	for _, quality in ipairs({ F.PoorQuality, F.CommonQuality, F.UncommonQuality, F.RareQuality, F.EpicQuality, F.LegendaryQuality, F.ArtifactQuality }) do
		table.insert(filters, quality)
	end
	local low, high
	if not window.goto then
		if M.Store().usable then table.insert(filters, F.UsableOnly) end
		low, high = M.Store().low, M.Store().high
	end
	local classes = category and category.filters or {}
	window.wait = true
	M.Ask("search", function()
		M.Log((L["recherche « %s », %d filtre(s) de type"]):format(text, #classes))
		AH.SendBrowseQuery({ searchString = text, sorts = M.SORT, minLevel = low, maxLevel = high, filters = filters, itemClassFilters = classes })
	end)
	C_Timer.After(6, function()
		if mine ~= asked or not window.wait or not M.open then return end
		if tries < 2 then return Send() end
		window.wait = false
		Refresh()
	end)
end

local function Browse()
	offset = 0
	-- Les prix connus s'affichent tout de suite, les annonces du moment les remplacent dès qu'elles arrivent.
	results = Known(ns.Plain(strtrim(window.search:GetText() or "")))
	if M.open then
		tries = 0
		Send()
	end
	Refresh()
end

-- Recherche lancée par le joueur : ses filtres comptent, même si une recherche ouverte pour un objet précis n'a rien donné.
local function Look()
	window.goto = nil
	Browse()
end

local function Browsed()
	if not M.open or not window or not results or asked == 0 then return end
	local found = AH.GetBrowseResults()
	M.Log(#found .. L[" résultat(s) reçu(s)"])
	if #found == 0 then
		if not window.wait then return end
		window.wait = false
		local mine = asked
		if tries < 2 then
			window.wait = true
			C_Timer.After(1, function() if mine == asked and M.open and results then Send() end end)
		end
		return Refresh()
	end
	results = found
	if #results < 200 and not AH.HasFullBrowseResults() then
		M.Ask("more", function() AH.RequestMoreBrowseResults() end)
	else
		window.wait = false
	end
	for _, r in ipairs(results) do
		if r.minPrice > 0 and not M.Price(r.itemKey.itemID) then
			M.Items()[r.itemKey.itemID] = { p = r.minPrice, t = time(), q = r.totalQuantity }
		end
	end
	if tab == "buy" then Refresh() end
	local wanted = window.goto
	window.goto = nil
	if wanted == true then
		if #results == 1 then Select(grid.list[1]) end
	elseif wanted and tab == "buy" then
		-- Une seule variante de l'objet demandé : on l'ouvre. Plusieurs : la meilleure pour toi est en haut, à toi de choisir.
		local match, many
		for _, e in ipairs(grid.list) do
			if e.id == wanted then match, many = match or e, match ~= nil end
		end
		if match and not many then Select(match) end
	end
end
ns.On("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", Browsed)
ns.On("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", Browsed)
ns.On("AUCTION_HOUSE_BROWSE_FAILURE", function()
	if window and window.wait and results and tries < 2 then C_Timer.After(1, function() if M.open and results then Send() end end) end
end)

-- Un nom d'objet qui manquait vient d'arriver.
local late
local function Late()
	if late or not window or not window:IsShown() then return end
	late = true
	C_Timer.After(0.3, function() late = false; if window:IsShown() then Refresh(); ShowSheet() end end)
end
ns.On("ITEM_KEY_ITEM_INFO_RECEIVED", Late)
ns.On("GET_ITEM_INFO_RECEIVED", Late)
ns.On("BAG_UPDATE_DELAYED", function() if tab == "sell" and not step then Late() end end)

-- L'infobulle de la variante exacte (« d'endurance », « de l'aigle »...), pas celle de l'objet de base.
local function ShowItem(e)
	local key = e.key
	if not key or (key.itemSuffix or 0) == 0 and (key.itemLevel or 0) == 0 then return GameTooltip:SetItemByID(e.id) end
	local link = AH.GetItemKeySampleLink and AH.GetItemKeySampleLink(key)
	if link then return GameTooltip:SetHyperlink(link) end
	GameTooltip:SetItemKey(key.itemID, key.itemLevel or 0, key.itemSuffix or 0, AH.GetItemKeyRequiredLevel(key))
end

---------------------------------------------------------------- liste de gauche
-- Clé, titre, image, icône, ligne d'explication.
local PAGES = {
	{ "buy", L["Acheter"], "auction", "INV_Misc_Bag_10", L["Chercher et comparer"] },
	{ "sell", L["Vendre"], "vendor", "INV_Misc_Coin_02", L["Vider tes sacs au bon prix"] },
	{ "own", L["Mes ventes"], "mail", "INV_Letter_15", L["Suivre tes annonces"] },
	{ "gold", L["Faire de l'or"], "loot", "INV_Misc_Coin_01", L["Des idées à ton niveau"] },
}
local GAINS = {
	{ "farm", L["À farmer"], "resources", "INV_Misc_Pelt_Wolf_01" },
	{ "deals", L["Affaires"], "undermine", "INV_Misc_Coin_03" },
	{ "craft", L["À fabriquer"], "forge", "Trade_BlackSmithing" },
	{ "vendor", L["Marchands"], "infobar", "INV_Misc_Bag_08" },
	{ "hour", L["Par heure"], "loot", "INV_Misc_PocketWatch_01" },
}
-- Le commissaire-priseur qui accueille : Thathung (Orgrimmar), Chilton (Hurlevent) ou Beardo, gobelin de Gadgetzan.
local function Host()
	if M.neutral then return 8661, L["Le temps, c'est de l'argent !"] end
	if ns.Alliance() then return 8670, L["Pour l'Alliance... et pour l'or !"] end
	return 8673, L["Lok'tar ! Parlons affaires."]
end

function Select(e)
	if not e then return end
	Reset()
	pick, lot, typed = e, nil, false
	Say("")
	-- La liste donne le total à avoir : on propose ce qui manque encore.
	local need = (Wanted(e.id) or {}).need
	sheet.count:SetText(tostring(e.count or need and math.max(1, need - (C_Item.GetItemCount(e.id, true) or 0)) or 1))
	if tab == "sell" then Type((Suggest())) end
	local class = select(6, C_Item.GetItemInfoInstant(e.id))
	if M.open then
		if not e.key and not e.bag and (class == 2 or class == 4) then
			-- Un équipement a plusieurs variantes : le jeu veut une recherche par nom.
			if Name(e) ~= L["Chargement..."] then
				tab = "buy"
				window.goto, category = true, nil
				window.search:SetText(Name(e))
				Browse()
			end
		else
			local loc = Location()
			if loc then e.key = AH.GetItemKeyFromItem(loc) end
			M.Search(e.id, e.key)
			-- Pas de réponse : on redemande une fois.
			listed = listed + 1
			local mine, id = listed, e.id
			M.live[id] = nil
			C_Timer.After(4, function()
				if mine == listed and M.open and pick and pick.id == id and not M.live[id] then M.Search(id, pick.key) end
			end)
		end
	end
	Refresh()
	ShowSheet()
end

local function FillRow(row, e)
	row.entry = e
	row.icon.art:SetTexture(C_Item.GetItemIconByID(e.id) or "Interface\\Icons\\INV_Misc_QuestionMark")
	row.name:SetText(Colored(e))
	row.name:ClearAllPoints()
	row.name:SetPoint("LEFT", 43, e.sub and 8 or 0)
	local quality = select(3, C_Item.GetItemInfo(e.id))
	local color = ITEM_QUALITY_COLORS[quality or 1]
	row.edge:SetColorTexture(color and color.r or 1, color and color.g or 1, color and color.b or 1, 0.9)
	row.sub:SetText(e.sub or "")
	for i = 1, 3 do row.cells[i]:SetText(tostring(e.c[i])) end
	local level = tab == "buy" and Level(e.id) or 0
	row.cells[4]:SetText(level > 1 and (level > UnitLevel("player") and RED or "") .. level .. (level > UnitLevel("player") and "|r" or "") or tab == "buy" and GREY .. "-|r" or "")
	row.name:SetWidth(tab == "buy" and 192 or 220)
	row.mark:SetShown(pick ~= nil and pick.id == e.id and (not e.own or pick.own and pick.own.auctionID == e.own.auctionID))
end

-- Colonnes 1 à 3 selon l'onglet, 4 = niveau requis, 5 = nom.
local function SortValue(e)
	if sorted == 4 then return Level(e.id) end
	if sorted == 5 then return ns.Plain(Name(e)) end
	return e.s[sorted]
end

function Refresh()
	if not window or not window:IsShown() then return end
	local list, head, empty, foot = Rows[tab]()
	if sorted then
		for _, e in ipairs(list) do e.k = SortValue(e) end
		table.sort(list, function(a, b)
			local x, y = a.k, b.k
			if x ~= y then if reverse then return x < y end return x > y end
			return a.id < b.id
		end)
	end
	grid.list = list
	offset = math.max(0, math.min(offset, #list - ROWS))
	for i, row in ipairs(grid.rows) do
		local e = list[offset + i]
		row:SetShown(e ~= nil)
		if e then FillRow(row, e) end
	end
	for i, h in ipairs(grid.heads) do
		local label = i == 4 and L["Niv."] or i == 5 and L["Objet"] or HEADS[head][i]
		h:SetShown(i ~= 4 or tab == "buy")
		h.Label((sorted == i and "|cffffffff" or "") .. label .. (sorted == i and "|r" or ""))
		h.arrow:SetShown(sorted == i)
		h.arrow:SetRotation(reverse and math.pi or 0)
	end
	grid.empty:SetText(#list == 0 and (window.wait and L["Recherche..."] or empty) or "")
	grid.scene:SetShown(#list == 0)
	for _, a in pairs(grid.scenes) do a:Hide() end
	if #list == 0 then grid.Scene(tab == "gold" and gain or tab) end
	grid.foot:SetText(foot or #list > ROWS and (L["%d objets - molette pour la suite"]):format(#list) or "")
	for _, p in ipairs(window.tabs) do p.On(p.key == tab) end
	for _, p in ipairs(window.gains) do
		p:SetShown(tab == "gold")
		p.On(p.key == gain)
	end
	window.search:SetShown(tab == "buy")
	window.kind:SetShown(tab == "buy" and AuctionCategories ~= nil)
	local low, high = M.Store().low, M.Store().high
	window.kind.name:SetText((category and category.name or L["Toutes catégories"]) .. ((low or high) and ("  %d-%d"):format(low or 1, high or 60) or ""))
	window.kind.icon.art:SetTexture("Interface\\Icons\\" .. (category and category.icon or "INV_Misc_Bag_08"))
	window.kind.On(category ~= nil)
	if tab ~= "buy" then window.menu:Hide() end
	window.go:SetShown(tab == "buy")
	local check = tab == "own" and owned and #owned > 0 or tab == "buy" and not results and #M.Store().list > 0
	window.check:SetShown(check and M.open or false)
	window.check.Label(M.Left() > 0 and (L["Encore %d..."]):format(M.Left()) or tab == "buy" and L["Vérifier"] or L["Vérifier les prix"])
	window.check:SetWidth(tab == "buy" and 84 or 130)
	window.back:SetShown(tab == "buy" and results ~= nil)
	window.purse:SetText(Coins(GetMoney()))
	window.Status()
end

local function Turn(key)
	Reset()
	tab, offset, sorted, reverse, pick = key, 0, nil, false, nil
	Say("")
	if key == "own" and M.open then AskOwned() end
	Refresh()
	ShowSheet()
end

---------------------------------------------------------------- fiche de droite
local function Chart(id)
	local days, top = M.History(id), 0
	for _, d in ipairs(days) do top = math.max(top, d.ref) end
	local today = math.floor(time() / 86400)
	for i, bar in ipairs(sheet.bars) do
		bar.day = nil
		bar.fill:SetHeight(1)
		bar.fill:SetAlpha(0.25)
	end
	for _, d in ipairs(days) do
		local bar = sheet.bars[#sheet.bars - (today - d.day)]
		if bar then
			bar.day = d
			bar.fill:SetHeight(math.max(2, d.ref / top * 52))
			bar.fill:SetAlpha(d.day == today and 1 or 0.65)
		end
	end
	sheet.chartText:SetText(#days < 2 and L["La courbe se remplira jour après jour."] or L["Prix sur 21 jours"])
	-- L'autre vue : une barre par tranche de trois heures, la moyenne à mi-hauteur.
	local byHour, hours = M.Store().byHour or false, M.Hours(id)
	for _, bar in ipairs(sheet.bars) do bar:SetShown(not byHour) end
	local sum = 0
	for _, percent in pairs(hours.parts) do sum = sum + percent end
	for i, bar in ipairs(sheet.slots) do
		local percent = hours.parts[i]
		bar:SetShown(byHour)
		bar.percent = percent and percent / (sum / hours.known) * 100
		-- 25 % d'écart remplissent la barre ou la vident.
		bar.fill:SetHeight(percent and math.max(2, math.min(52, 26 + (bar.percent - 100) * 1.04)) or 1)
		bar.fill:SetAlpha(not percent and 0.25 or hours.best == i and 1 or 0.55)
	end
	sheet.flip.Label(byHour and L["Par jour"] or L["Heures"])
	if byHour then
		sheet.chartText:SetText(hours.best and (L["Plus cher %s (+%d %%)"]):format(M.When(hours.best), hours.gain * 100 + 0.5)
			or hours.known >= 3 and L["Même prix à toute heure."] or L["Il faut des scans à d'autres heures."])
	end
end

-- La séance : ce que tu gagnes par heure, et les zones où tu gagnes le plus.
local function ShowHunt()
	local s, panel = M.Hunt(), sheet.hunt
	local t, coins, worth, rate = M.HuntTotal()
	panel.rate:SetText(rate > 0 and Coins(rate) or "-")
	panel.facts[1]:SetText(s and M.Clock(t) or "-")
	panel.facts[2]:SetText(s and Coins(coins + worth) or "-")
	panel.facts[3]:SetText(s and Coins(coins) or "-")
	panel.facts[4]:SetText(s and Coins(worth) or "-")
	panel.go.Label(not s and L["Démarrer une séance"] or s.run and L["Pause"] or L["Reprendre"])
	panel.stop:SetShown(s ~= nil)
	local zones = M.HuntZones()
	for i, row in ipairs(panel.zones) do
		local z = zones[i]
		row:SetShown(z ~= nil)
		if z then
			row.name:SetText(z.name)
			-- Sans le cuivre au-delà d'une pièce d'or : la place manque.
			row.rate:SetText(Coins(z.rate >= 10000 and math.floor(z.rate / 100) * 100 or z.rate) .. GREY .. "  " .. M.Clock(z.t) .. "|r")
		end
	end
	panel.none:SetShown(#zones == 0)
end

function ShowSheet()
	if not sheet then return end
	local on = pick ~= nil
	sheet.body:SetShown(on)
	local hour = not on and tab == "gold" and gain == "hour"
	sheet.hello:SetShown(not on and not hour)
	sheet.hunt:SetShown(hour)
	if hour then ShowHunt() end
	if not on then return end
	local id, live = pick.id, M.live[pick.id]
	sheet.icon.art:SetTexture(C_Item.GetItemIconByID(id) or "Interface\\Icons\\INV_Misc_QuestionMark")
	sheet.name:SetText(Colored(pick))
	local price, seen, count = M.Price(id)
	local value, days = M.Usual(id)
	sheet.facts[1]:SetText(price and Coins(price) or "-")
	sheet.facts[2]:SetText(value and Coins(value) .. (days < 3 and GREY .. " ?|r" or "") or "-")
	sheet.facts[3]:SetText(count and count .. GREY .. "  " .. M.Ago(seen) .. "|r" or "-")
	local vendor = M.VendorSell(id)
	sheet.facts[4]:SetText(vendor > 0 and Coins(vendor) or "-")
	Chart(id)

	local rows = live and live.rows or {}
	for i, row in ipairs(sheet.lots) do
		local r = rows[i]
		row:SetShown(r ~= nil)
		if r then
			row.index = i
			row.price:SetText(Coins(r[1]))
			row.count:SetText("x " .. r[2] .. (r[4] and L["  |cffffd15c(toi)|r"] or ""))
			row.mark:SetShown(lot == i and not live.commodity)
		end
	end
	sheet.lotText:SetText(#rows > 0 and "" or not M.open and L["Annonces visibles à l'hôtel des ventes."] or live and L["Aucune annonce."] or L["Lecture des annonces..."])

	local mode = pick.own and "own" or pick.bag and "sell" or "buy"
	for _, f in ipairs(sheet.selling) do f:SetShown(mode == "sell") end
	sheet.count:SetShown(mode == "sell" or mode == "buy" and (not live or live.commodity))
	sheet.countText:SetShown(sheet.count:IsShown())
	sheet.act:SetShown(M.open and not pick.sold or false)
	sheet.list:SetShown(mode == "buy")
	sheet.list.Label(Wanted(id) and L["Retirer de la liste"] or L["Ajouter à la liste"])
	sheet.where:SetShown(mode == "buy")
	local g = pick.gold
	sheet.where.Label(g and gain == "farm" and L["Y aller"] or L["Où le trouver"])

	if mode == "buy" then
		local n = Count()
		local cost, found = 0, 0
		if live and live.commodity then cost, found = Total(live, n)
		elseif live and lot and rows[lot] then cost, found = rows[lot][1], 1 end
		if step == "buy" and quote.total then
			sheet.act.Label(L["Confirmer : "] .. Coins(quote.total))
			cost, found = quote.total, quote.count
		else
			sheet.act.Label(step and L["Patiente..."] or cost > 0 and L["Acheter : "] .. Coins(cost) or L["Acheter"])
		end
		local dear = value and found > 0 and cost / found > value * 1.5
		sheet.total:SetText(dear and RED .. (L["Attention : %d %% du prix habituel|r"]):format(cost / found / value * 100 + 0.5)
			or live and live.commodity and found > 0 and found < n and (L["Seulement %d en vente"]):format(found) or "")
	elseif mode == "sell" then
		local unit, n = Typed(), Count()
		local loc = Location()
		local duration = M.Store().duration or 2
		for i, b in ipairs(sheet.durations) do b.Label((i == duration and "|cffffffff" or "|cff8c8779") .. DURATIONS[i] .. "|r") end
		local deposit = 0
		if loc and M.open and n > 0 then
			deposit = (IsCommodity(loc) and AH.CalculateCommodityDeposit(id, duration, n) or AH.CalculateItemDeposit(loc, duration, n)) or 0
		end
		sheet.total:SetText((L["Tu toucheras %s   %sdépôt %s|r"]):format(Coins(unit * n * (1 - M.Cut())), GREY, Coins(deposit)))
		sheet.act.Label(step == "post" and L["Confirmer la vente"] or step and L["Patiente..."] or L["Mettre en vente"])
	else
		sheet.total:SetText(pick.sold and GREEN .. L["Vendu : l'or arrive par courrier.|r"] or pick.late and RED .. L["Quelqu'un vend moins cher que toi.|r"] or "")
		sheet.act.Label(step == "cancel" and L["Confirmer le retrait"] or L["Retirer de la vente"])
	end
end

M.OnListings = function(id)
	if not window or not window:IsShown() then return end
	if pick and pick.id == id and not step then
		local live = M.live[id]
		if not live.commodity and not lot then
			for i, r in ipairs(live.rows) do if not r[4] then lot = i; break end end
		end
		if pick.bag and not typed then
			local price, why = Suggest()
			Type(price)
			Say(why)
		end
		ShowSheet()
	end
	Refresh()
end
M.OnChange = function() Refresh() end
M.OnHunt = function()
	if not window or not window:IsShown() or tab ~= "gold" or gain ~= "hour" then return end
	Refresh()
	ShowSheet()
end

---------------------------------------------------------------- fenêtre
local function BuildHunt()
	local panel = CreateFrame("Frame", nil, sheet)
	panel:SetAllPoints()
	panel:Hide()
	sheet.hunt = panel
	local head = ns.Banner(panel, "loot", RIGHT - 4, 66, 0.35, 0.95)
	head:SetPoint("TOP", 0, -2)
	ns.Icon(head, 44, "INV_Misc_PocketWatch_01"):SetPoint("LEFT", 12, 0)
	local title = ns.Title(head, 18)
	title:SetPoint("LEFT", 66, 0)
	title:SetText(L["Or gagné par heure"])
	panel.rate = ns.Title(panel, 24, nil, "CENTER")
	panel.rate:SetPoint("TOP", 0, -84)
	panel.facts = {}
	for i, label in ipairs({ L["Durée"], L["Gagné en tout"], L["Or ramassé"], L["Objets"] }) do
		local x, y = (i - 1) % 2 * 150 + 14, -126 - math.floor((i - 1) / 2) * 36
		local t = ns.Text(panel, 11, C.dim)
		t:SetPoint("TOPLEFT", x, y)
		t:SetText(label)
		panel.facts[i] = ns.Text(panel, 13)
		panel.facts[i]:SetPoint("TOPLEFT", x, y - 14)
	end
	panel.go = ns.MainButton(panel, L["Démarrer une séance"], RIGHT - 28, function()
		local s = M.Hunt()
		M.HuntRun(not (s and s.run))
	end)
	panel.go:SetPoint("TOPLEFT", 14, -206)
	panel.stop = ns.Button(panel, L["Terminer la séance"], RIGHT - 28, M.HuntStop)
	panel.stop:SetPoint("TOPLEFT", 14, -246)
	ns.Rule(panel, RIGHT - 28, true):SetPoint("TOP", 0, -290)
	local best = ns.Title(panel, 15)
	best:SetPoint("TOPLEFT", 14, -302)
	best:SetText(L["Tes meilleures zones, par heure"])
	panel.zones = {}
	for i = 1, 6 do
		local row = CreateFrame("Frame", nil, panel)
		row:SetSize(RIGHT - 28, 20)
		row:SetPoint("TOPLEFT", 14, -326 - (i - 1) * 21)
		local back = row:CreateTexture(nil, "BACKGROUND")
		back:SetAllPoints()
		back:SetColorTexture(1, 1, 1, i % 2 == 0 and 0.05 or 0.02)
		row.name = ns.Text(row, 12)
		row.name:SetPoint("LEFT", 6, 0)
		row.name:SetWidth(126)
		row.name:SetWordWrap(false)
		row.rate = ns.Text(row, 12, nil, "RIGHT")
		row.rate:SetPoint("RIGHT", -6, 0)
		panel.zones[i] = row
	end
	panel.none = ns.Text(panel, 12, C.dim)
	panel.none:SetPoint("TOPLEFT", 14, -330)
	panel.none:SetWidth(RIGHT - 28)
	panel.none:SetText(L["Une zone apparaît ici après dix minutes de séance."])
	local note = ns.Text(panel, 11, C.dim)
	note:SetPoint("BOTTOMLEFT", 14, 12)
	note:SetWidth(RIGHT - 28)
	note:SetText(L["Compte l'or des créatures, des coffres et des quêtes, et les objets pillés. Les ventes et le courrier n'y sont pas : ces objets ont déjà été comptés. En pause quand tu es absent."])
end

local function BuildSheet()
	sheet = CreateFrame("Frame", nil, window)
	sheet:SetSize(RIGHT, HEIGHT - 176)
	sheet:SetPoint("TOPRIGHT", -20, -156)
	ns.Skin(sheet, false, 0.72)
	-- Rien de choisi : un commissaire-priseur de ta faction accueille le client.
	sheet.hello = CreateFrame("Frame", nil, sheet)
	sheet.hello:SetAllPoints()
	local room = ns.Banner(sheet.hello, ns.Alliance() and "alliance" or "horde", RIGHT - 4, HEIGHT - 180, 0.5, 0.75)
	room:SetPoint("CENTER")
	sheet.model = CreateFrame("PlayerModel", nil, sheet.hello)
	sheet.model:SetPoint("TOPLEFT", 10, -10)
	sheet.model:SetPoint("BOTTOMRIGHT", -10, 130)
	sheet.model:SetFrameLevel(room:GetFrameLevel() + 2)
	local words = CreateFrame("Frame", nil, sheet.hello)
	words:SetSize(RIGHT - 28, 104)
	words:SetPoint("BOTTOM", 0, 16)
	words:SetFrameLevel(room:GetFrameLevel() + 3)
	ns.Skin(words, false, 0.85)
	sheet.hi = ns.Title(words, 18, nil, "CENTER")
	sheet.hi:SetPoint("TOP", 0, -14)
	local how = ns.Text(words, 13, C.dim, "CENTER")
	how:SetPoint("TOP", 0, -42)
	how:SetWidth(RIGHT - 64)
	how:SetText(L["Choisis un objet dans la liste pour voir son prix et ses annonces, l'acheter ou le vendre."])
	BuildHunt()
	local body = CreateFrame("Frame", nil, sheet)
	body:SetAllPoints()
	sheet.body = body
	local head = ns.Banner(body, "auction", RIGHT - 4, 66, 0.35, 0.95)
	head:SetPoint("TOP", 0, -2)
	sheet.icon = ns.Icon(head, 44, "INV_Misc_QuestionMark")
	sheet.icon:SetPoint("LEFT", 12, 0)
	sheet.icon:EnableMouse(true)
	sheet.icon:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		ShowItem(pick)
		GameTooltip:Show()
	end)
	sheet.icon:SetScript("OnLeave", function() GameTooltip:Hide() end)
	sheet.name = ns.Text(head, 16)
	sheet.name:SetPoint("LEFT", sheet.icon, "RIGHT", 10, 0)
	sheet.name:SetWidth(RIGHT - 80)

	sheet.facts = {}
	for i, label in ipairs({ L["Le moins cher"], L["Prix habituel"], L["En vente"], L["Au marchand"] }) do
		local x, y = (i - 1) % 2 * 150 + 14, -80 - math.floor((i - 1) / 2) * 36
		local t = ns.Text(body, 11, C.dim)
		t:SetPoint("TOPLEFT", x, y)
		t:SetText(label)
		sheet.facts[i] = ns.Text(body, 13)
		sheet.facts[i]:SetPoint("TOPLEFT", x, y - 14)
	end

	-- Courbe des prix : une barre par jour.
	sheet.bars = {}
	for i = 1, 21 do
		local bar = CreateFrame("Frame", nil, body)
		bar:SetSize(12, 54)
		bar:SetPoint("BOTTOMLEFT", body, "TOPLEFT", 14 + (i - 1) * 14, -216)
		bar.fill = bar:CreateTexture(nil, "ARTWORK")
		bar.fill:SetPoint("BOTTOM")
		bar.fill:SetWidth(11)
		bar.fill:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 1)
		bar:EnableMouse(true)
		bar:SetScript("OnEnter", function(self)
			if not self.day then return end
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(M.Ago(self.day.day * 86400 + 43200))
			GameTooltip:AddDoubleLine(L["Prix courant"], Coins(self.day.ref), 1, 1, 1, 1, 1, 1)
			GameTooltip:AddDoubleLine(L["Le plus bas"], Coins(self.day.low), 1, 1, 1, 1, 1, 1)
			GameTooltip:AddDoubleLine(L["En vente"], tostring(self.day.count), 1, 1, 1, 1, 1, 1)
			GameTooltip:Show()
		end)
		bar:SetScript("OnLeave", function() GameTooltip:Hide() end)
		sheet.bars[i] = bar
	end
	-- Meilleures heures : une barre par tranche de trois heures, à la place de la courbe.
	sheet.slots = {}
	for i = 1, 24 / M.PART do
		local bar = CreateFrame("Frame", nil, body)
		bar:SetSize(34, 54)
		bar:SetPoint("BOTTOMLEFT", body, "TOPLEFT", 14 + (i - 1) * 37, -216)
		bar.fill = bar:CreateTexture(nil, "ARTWORK")
		bar.fill:SetPoint("BOTTOM")
		bar.fill:SetWidth(34)
		bar.fill:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 1)
		local hour = ns.Text(bar, 10)
		hour:SetPoint("BOTTOM", 0, 2)
		hour:SetText((L["%d h"]):format((i - 1) * M.PART))
		bar:EnableMouse(true)
		bar:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(M.When(i))
			GameTooltip:AddLine(self.percent and (L["%d %% du prix moyen"]):format(self.percent + 0.5) or L["Pas encore assez de scans à ces heures."], 1, 1, 1)
			GameTooltip:Show()
		end)
		bar:SetScript("OnLeave", function() GameTooltip:Hide() end)
		bar:Hide()
		sheet.slots[i] = bar
	end
	sheet.flip = ns.Button(body, L["Heures"], 66, function()
		M.Store().byHour = not M.Store().byHour or nil
		ShowSheet()
	end)
	sheet.flip:SetHeight(20)
	sheet.flip:SetPoint("TOPRIGHT", -14, -218)
	sheet.chartText = ns.Text(body, 11, C.dim)
	sheet.chartText:SetPoint("TOPLEFT", 14, -222)
	sheet.chartText:SetWidth(RIGHT - 100)
	sheet.chartText:SetWordWrap(false)
	ns.Rule(body, RIGHT - 28, true):SetPoint("TOP", 0, -242)

	sheet.lots = {}
	for i = 1, LOTS do
		local row = CreateFrame("Button", nil, body)
		row:SetSize(RIGHT - 28, 19)
		row:SetPoint("TOPLEFT", 14, -252 - (i - 1) * 20)
		local back = row:CreateTexture(nil, "BACKGROUND")
		back:SetAllPoints()
		back:SetColorTexture(1, 1, 1, i % 2 == 0 and 0.05 or 0.02)
		row.mark = row:CreateTexture(nil, "BORDER")
		row.mark:SetAllPoints()
		row.mark:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 0.22)
		row.price = ns.Text(row, 12)
		row.price:SetPoint("LEFT", 8, 0)
		row.count = ns.Text(row, 12, C.dim, "RIGHT")
		row.count:SetPoint("RIGHT", -8, 0)
		row:SetScript("OnClick", function(self)
			local live = pick and M.live[pick.id]
			if not live then return end
			Reset()
			local r = live.rows[self.index]
			if pick.bag then
				-- Vente : s'aligner sur cette annonce.
				Type(Round(r[1]))
			typed = true
			elseif live.commodity then
				-- Achat : tout prendre jusqu'à cette ligne.
				local n = 0
				for k = 1, self.index do if not live.rows[k][4] then n = n + live.rows[k][2] end end
				sheet.count:SetText(tostring(math.max(1, n)))
			else
				lot = self.index
			end
			ShowSheet()
		end)
		sheet.lots[i] = row
	end
	sheet.lotText = ns.Text(body, 12, C.dim)
	sheet.lotText:SetPoint("TOPLEFT", 14, -256)

	-- Saisie : prix (vente) et quantité.
	sheet.selling = {}
	local function Box(width, x, y, unit)
		local box = ns.Input(body, width, "0")
		box:SetPoint("TOPLEFT", x, y)
		box:SetNumeric(true)
		box:HookScript("OnTextChanged", function(_, user)
			if user then Reset(); ShowSheet() end
		end)
		local t = ns.Text(body, 12, C.dim)
		t:SetPoint("LEFT", box, "RIGHT", 4, 0)
		t:SetText(unit)
		return box, t
	end
	local function Sale(...) for _, f in ipairs({ ... }) do table.insert(sheet.selling, f) end end
	local t
	sheet.count, sheet.countText = Box(58, 14, -382, L["unité(s)"])
	sheet.gold, t = Box(46, 14, -414, "po"); Sale(sheet.gold, t)
	sheet.silver, t = Box(36, 88, -414, "pa"); Sale(sheet.silver, t)
	sheet.copper, t = Box(36, 152, -414, "pc"); Sale(sheet.copper, t)
	for _, box in ipairs({ sheet.gold, sheet.silver, sheet.copper }) do
		box:HookScript("OnTextChanged", function(_, user) if user then typed = true end end)
	end
	t = ns.Text(body, 11, C.dim); t:SetPoint("TOPLEFT", 216, -421); t:SetText(L["l'unité"]); Sale(t)
	sheet.durations = {}
	for i, label in ipairs(DURATIONS) do
		local b = ns.Button(body, label, 46, function() M.Store().duration = i; ShowSheet() end)
		b:SetPoint("TOPLEFT", 161 + (i - 1) * 49, -381)
		sheet.durations[i] = b
		Sale(b)
	end
	sheet.total = ns.Text(body, 12)
	sheet.total:SetPoint("TOPLEFT", 14, -448)
	sheet.act = ns.MainButton(body, L["Acheter"], RIGHT - 28, function()
		if not pick then return end
		if pick.own then CancelClick() elseif pick.bag then SellClick() else BuyClick() end
	end)
	sheet.act:SetPoint("TOPLEFT", 14, -468)
	sheet.list = ns.Button(body, L["Ajouter à la liste"], 142, function()
		local _, i = Wanted(pick.id)
		if i then table.remove(M.Store().list, i) else ns.AuctionNeed(pick.id, nil, Name(pick)) end
		Refresh()
		ShowSheet()
	end)
	sheet.list:SetPoint("TOPLEFT", 14, -414)
	sheet.where = ns.Button(body, L["Où le trouver"], 142, function()
		if pick.gold and gain == "farm" and ns.ResourceGuide(pick.id, pick.gold.zone) then return end
		ns.ResourceShow(pick.id)
	end)
	sheet.where:SetPoint("TOPLEFT", 166, -414)
	sheet.note = ns.Text(body, 12)
	sheet.note:SetPoint("TOPLEFT", 14, -507)
	sheet.note:SetWidth(RIGHT - 28)
end

local function BuildGrid()
	grid = CreateFrame("Frame", nil, window)
	grid:SetSize(LEFT, HEIGHT - 212)
	grid:SetPoint("TOPLEFT", 20, -196)
	grid.list, grid.rows, grid.heads = {}, {}, {}
	-- Les en-têtes trient : un clic, puis un second pour inverser. La flèche montre le sens.
	local RIGHTS, WIDTHS = { 202, 104, 8, 268 }, { 64, 96, 94, 40, 90 }
	for i = 1, 5 do
		local h = CreateFrame("Button", nil, grid)
		h:SetSize(WIDTHS[i], 18)
		if i == 5 then h:SetPoint("TOPLEFT", 40, 0) else h:SetPoint("TOPRIGHT", -RIGHTS[i], 0) end
		local t = ns.Text(h, 11, C.dim, i == 5 and "LEFT" or "RIGHT")
		t:SetPoint(i == 5 and "LEFT" or "RIGHT")
		h.arrow = h:CreateTexture(nil, "OVERLAY")
		h.arrow:SetAtlas("auctionhouse-ui-sortarrow")
		h.arrow:SetSize(9, 8)
		h.arrow:SetPoint(i == 5 and "LEFT" or "RIGHT", t, i == 5 and "RIGHT" or "LEFT", i == 5 and 4 or -4, 0)
		h.arrow:Hide()
		local lit = h:CreateTexture(nil, "HIGHLIGHT")
		lit:SetAllPoints()
		lit:SetColorTexture(1, 1, 1, 0.10)
		h.Label = function(v) t:SetText(v) end
		h:SetScript("OnClick", function()
			if sorted == i then reverse = not reverse else
				-- Niveau, nom et prix commencent par le plus petit.
				sorted, reverse = i, i >= 4 or i == 2 and tab == "buy"
			end
			offset = 0
			Refresh()
		end)
		grid.heads[i] = h
	end
	for i = 1, ROWS do
		local row = CreateFrame("Button", nil, grid)
		row:SetSize(LEFT, ROW - 2)
		row:SetPoint("TOPLEFT", 0, -20 - (i - 1) * ROW)
		row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		local back = row:CreateTexture(nil, "BACKGROUND")
		back:SetAllPoints()
		back:SetColorTexture(0, 0, 0, i % 2 == 0 and 0.42 or 0.28)
		row.mark = row:CreateTexture(nil, "BORDER")
		row.mark:SetAllPoints()
		row.mark:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 0.18)
		local hover = row:CreateTexture(nil, "HIGHLIGHT")
		hover:SetAllPoints()
		hover:SetColorTexture(1, 1, 1, 0.07)
		-- Liseré à la couleur de la qualité de l'objet.
		row.edge = row:CreateTexture(nil, "ARTWORK")
		row.edge:SetPoint("TOPLEFT")
		row.edge:SetPoint("BOTTOMLEFT")
		row.edge:SetWidth(3)
		row.icon = ns.Icon(row, 28, "INV_Misc_QuestionMark")
		row.icon:SetPoint("LEFT", 7, 0)
		row.name = ns.Text(row, 13)
		row.name:SetWordWrap(false)
		row.sub = ns.Text(row, 10, C.dim)
		row.sub:SetPoint("LEFT", 43, -8)
		row.sub:SetWidth(200)
		row.sub:SetWordWrap(false)
		row.cells = {}
		for n = 1, 4 do
			row.cells[n] = ns.Text(row, 12, nil, "RIGHT")
			row.cells[n]:SetPoint("RIGHT", -RIGHTS[n], 0)
		end
		row:SetScript("OnClick", function(self, button)
			local e = self.entry
			if button == "RightButton" and e.listed then
				local _, n = Wanted(e.id)
				if n then table.remove(M.Store().list, n) end
				return Refresh()
			end
			local link = select(2, C_Item.GetItemInfo(e.id))
			if link and IsModifiedClick() and HandleModifiedItemClick(link) then return end
			Select(e)
		end)
		row:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_LEFT")
			ShowItem(self.entry)
			if self.entry.listed then GameTooltip:AddLine(L["Clic droit : retirer de la liste"], 0.45, 0.85, 0.45) end
			GameTooltip:Show()
		end)
		row:SetScript("OnLeave", function() GameTooltip:Hide() end)
		grid.rows[i] = row
	end
	grid:EnableMouseWheel(true)
	grid:SetScript("OnMouseWheel", function(_, delta) offset = offset - delta * 3
		-- Arrivé en bas : la suite des annonces.
		if delta < 0 and tab == "buy" and results and M.open and not window.wait and not (results[1] and results[1].known) and offset + ROWS >= #results and not AH.HasFullBrowseResults() then
			window.wait = true
			M.Ask("more", function() AH.RequestMoreBrowseResults() end)
		end
		Refresh()
	end)
	-- Liste vide : une illustration plutôt qu'un trou.
	grid.scene = CreateFrame("Frame", nil, grid)
	grid.scene:SetSize(LEFT, ROWS * ROW - 2)
	grid.scene:SetPoint("TOPLEFT", 0, -20)
	grid.scenes = {}
	function grid.Scene(key)
		if not grid.scenes[key] then
			local p
			for _, list in ipairs({ PAGES, GAINS }) do for _, one in ipairs(list) do if one[1] == key then p = one end end end
			local b = ns.Banner(grid.scene, p[3], LEFT, ROWS * ROW - 2, 0.5, 0.8)
			b:SetPoint("CENTER")
			-- Icône et texte dans un cadre sombre, pour ne pas se mêler à la peinture.
			local box = CreateFrame("Frame", nil, b)
			box:SetSize(LEFT - 90, 156)
			box:SetPoint("CENTER", 0, 14)
			ns.Skin(box, false, 0.88)
			local i = ns.Icon(box, 60, p[4])
			i:SetPoint("CENTER", 0, 32)
			grid.scenes[key] = b
		end
		grid.scenes[key]:Show()
	end
	local over = CreateFrame("Frame", nil, grid.scene)
	over:SetAllPoints()
	over:SetFrameLevel(grid.scene:GetFrameLevel() + 6)
	grid.empty = ns.Text(over, 14, nil, "CENTER")
	grid.empty:SetPoint("CENTER", 0, -22)
	grid.empty:SetWidth(LEFT - 140)
	grid.foot = ns.Text(grid, 12, C.dim)
	grid.foot:SetPoint("TOPLEFT", 4, -26 - ROWS * ROW)
end

-- La fenêtre du jeu doit rester ouverte pour que l'hôtel des ventes réponde : on la rend minuscule et invisible.
local function Tuck(hide)
	if not AuctionHouseFrame then return end
	AuctionHouseFrame:SetAlpha(hide and 0 or 1)
	AuctionHouseFrame:SetScale(hide and 0.01 or 1)
end

-- Menu des catégories : celles du jeu, en colonnes. Survoler ouvre la suite, cliquer lance la recherche.
local FAMILIES = { "INV_Sword_04", "INV_Chest_Chain", "INV_Misc_Bag_10", "INV_Potion_51", "INV_Fabric_Linen_01",
	"INV_Ammo_Arrow_02", "INV_Scroll_03", "INV_Misc_Book_08", "INV_Misc_Gear_01" }
local COLUMN, LINE, MOST = 186, 27, 17

local function BuildMenu()
	-- Un clic à côté referme le menu.
	local catch = CreateFrame("Button", nil, window)
	catch:SetAllPoints()
	catch:SetFrameLevel(window:GetFrameLevel() + 40)
	catch:Hide()
	local menu = CreateFrame("Frame", nil, window)
	window.menu = menu
	menu:SetPoint("TOPLEFT", 20, -192)
	menu:SetFrameLevel(window:GetFrameLevel() + 50)
	menu:EnableMouse(true)
	menu:Hide()
	ns.Skin(menu, true)
	catch:SetScript("OnClick", function() menu:Hide() end)
	menu:SetScript("OnShow", function() catch:Show() end)
	menu:SetScript("OnHide", function() catch:Hide() end)

	local function Choose(entry)
		menu:Hide()
		ns.Sound("IG_MAINMENU_OPTION_CHECKBOX_ON")
		category = entry
		Look()
	end

	local columns = {}
	local function Fill(level, node, icon)
		for i = level, 3 do for _, line in ipairs(columns[i]) do line:Hide() end end
		local list = {}
		if level == 1 then
			table.insert(list, { name = L["Toutes catégories"], icon = "INV_Misc_Bag_08" })
			for i, c in ipairs(AuctionCategories) do
				-- Le jeton WoW n'a pas de filtre : ce n'est pas un objet qu'on cherche ici.
				if c.filters then table.insert(list, { name = c.name, icon = FAMILIES[i] or "INV_Misc_Bag_08", node = c }) end
			end
		elseif node and node.subCategories then
			table.insert(list, { name = L["Tout : "] .. node.name, label = node.name, icon = icon, node = node, all = true })
			for _, c in ipairs(node.subCategories) do
				if c.filters then table.insert(list, { name = c.name, icon = icon, node = c }) end
			end
		end
		for i, e in ipairs(list) do
			local line = columns[level][i]
			if line then
				line.entry = e
				line.icon:SetShown(level == 1)
				if level == 1 then line.icon.art:SetTexture("Interface\\Icons\\" .. e.icon) end
				line.name:SetText(e.name)
				line.name:SetTextColor(unpack((level == 1 or e.all) and C.gold or C.text))
				line.more:SetShown(e.node ~= nil and not e.all and e.node.subCategories ~= nil)
				line.lit:Hide()
				line:Show()
			end
		end
		-- Deux colonnes au moins : la case du bas a besoin de cette largeur.
		local deep = math.max(2, #list > 0 and level or level - 1)
		menu:SetWidth(deep * (COLUMN + 6) + 22)
		menu.tall = level == 1 and #list or math.max(menu.tall or 0, #list)
		menu:SetHeight(math.min(MOST, menu.tall) * LINE + 96)
	end

	for level = 1, 3 do
		columns[level] = {}
		for i = 1, MOST do
			local line = CreateFrame("Button", nil, menu)
			line:SetSize(COLUMN, LINE - 2)
			line:SetPoint("TOPLEFT", 14 + (level - 1) * (COLUMN + 6), -14 - (i - 1) * LINE)
			local back = line:CreateTexture(nil, "BACKGROUND")
			back:SetAllPoints()
			back:SetColorTexture(0, 0, 0, 0.45)
			line.lit = line:CreateTexture(nil, "BORDER")
			line.lit:SetAllPoints()
			line.lit:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 0.28)
			line.lit:Hide()
			line.icon = ns.Icon(line, 20, "INV_Misc_Bag_08")
			line.icon:SetPoint("LEFT", 4, 0)
			line.name = ns.Text(line, 13)
			line.name:SetPoint("LEFT", level == 1 and 31 or 10, 0)
			line.name:SetWidth(COLUMN - (level == 1 and 50 or 28))
			line.name:SetWordWrap(false)
			line.more = line:CreateTexture(nil, "ARTWORK")
			line.more:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
			line.more:SetSize(12, 12)
			line.more:SetPoint("RIGHT", -5, 0)
			line:SetScript("OnEnter", function(self)
				for _, other in ipairs(columns[level]) do other.lit:SetShown(other == self) end
				if level < 3 then Fill(level + 1, not self.entry.all and self.entry.node or nil, self.entry.icon) end
			end)
			line:SetScript("OnClick", function(self)
				local e = self.entry
				Choose(e.node and { name = e.label or e.name, icon = e.icon, filters = e.node.filters } or nil)
			end)
			line:Hide()
			columns[level][i] = line
		end
	end
	menu.lines = columns
	local usable = ns.Check(menu, L["Seulement ce que je peux utiliser"], function() return M.Store().usable or false end, function(on)
		M.Store().usable = on or nil
		if results or category then Look() end
	end)
	usable:SetSize(360, 28)
	usable:SetPoint("BOTTOMLEFT", 16, 14)
	menu.usable = usable
	-- Tranche de niveau requis.
	local label = ns.Text(menu, 13, C.dim)
	label:SetPoint("BOTTOMLEFT", 62, 53)
	label:SetText(L["Niveau de"])
	local function Bound(key, x)
		local box = ns.Input(menu, 44, key == "low" and "1" or "60")
		box:SetPoint("BOTTOMLEFT", x, 48)
		box:SetNumeric(true)
		box:SetMaxLetters(2)
		if M.Store()[key] then box:SetText(tostring(M.Store()[key])) end
		box:HookScript("OnTextChanged", function(self, user)
			if not user then return end
			local n = tonumber(self:GetText())
			M.Store()[key] = n and n > 0 and n or nil
		end)
		box:HookScript("OnEnterPressed", function() menu:Hide(); Look() end)
		return box
	end
	menu.low, menu.high = Bound("low", 136), Bound("high", 212)
	local to = ns.Text(menu, 13, C.dim)
	to:SetPoint("BOTTOMLEFT", 192, 53)
	to:SetText(L["à"])

	window.kind = ns.PictureTab(window, 170, 28, "auction", "INV_Misc_Bag_08", L["Toutes catégories"], function()
		if menu:IsShown() then return menu:Hide() end
		menu.tall = 0
		Fill(1)
		usable.Update()
		menu:Show()
	end)
	window.kind:SetPoint("TOPLEFT", 20, -158)
	window.kind.name:SetWidth(112)
	window.kind.name:SetWordWrap(false)
	local arrow = window.kind.icon:CreateTexture(nil, "OVERLAY")
	arrow:SetTexture("Interface\\Buttons\\Arrow-Down-Up")
	arrow:SetSize(14, 14)
	arrow:SetPoint("RIGHT", window.kind, "RIGHT", -6, -3)
end

local toNative
local function Build()
	window = CreateFrame("Frame", "PixelHubAuctionFrame", UIParent)
	window:Hide()
	window:SetSize(WIDTH, HEIGHT)
	window:SetFrameStrata("HIGH")
	window:SetToplevel(true)
	ns.Movable(window, "auction", "CENTER", 0, 10)
	ns.Skin(window, true)
	table.insert(UISpecialFrames, "PixelHubAuctionFrame")
	ns.Cover(window, "auction", 73)
	local coin = ns.Icon(window, 46, "INV_Misc_Coin_02")
	coin:SetPoint("TOPLEFT", 20, -18)
	local title = ns.Title(window, 26)
	title:SetPoint("TOPLEFT", 76, -18)
	title:SetText(L["Hôtel des ventes"])
	ns.Emblem(window, 46):SetPoint("TOPLEFT", 506, -18)
	window.sub = ns.Text(window, 12, C.dim)
	window.sub:SetPoint("TOPLEFT", 76, -48)
	window.sub:SetWordWrap(false)
	ns.Button(window, "X", 28, function() window:Hide() end):SetPoint("TOPRIGHT", -16, -16)
	window.toGame = ns.Button(window, L["Fenêtre du jeu"], 118, function()
		native = true
		toNative = true
		window:Hide()
		toNative = false
		Tuck(false)
	end)
	window.toGame:SetPoint("TOPRIGHT", -50, -16)
	window.scan = ns.Button(window, L["Scanner"], 190, M.Scan)
	window.scan:SetPoint("TOPRIGHT", -174, -16)
	window.purse = ns.Text(window, 14, nil, "RIGHT")
	window.purse:SetPoint("TOPRIGHT", -20, -54)

	window.tabs = {}
	for i, p in ipairs(PAGES) do
		local b = ns.PictureTab(window, 215, 56, p[3], p[4], p[2], function() ns.Sound("IG_ABILITY_PAGE_TURN"); Turn(p[1]) end)
		b:SetPoint("TOPLEFT", 20 + (i - 1) * 223, -90)
		b.Sub(p[5])
		b.key = p[1]
		window.tabs[i] = b
	end
	window.gains = {}
	for i, p in ipairs(GAINS) do
		local b = ns.PictureTab(window, 104, 32, p[3], p[4], p[2], function() Reset(); gain, offset, sorted, pick = p[1], 0, nil, nil; Say(""); Refresh(); ShowSheet() end)
		b:SetPoint("TOPLEFT", 20 + (i - 1) * 111, -156)
		b.key = p[1]
		window.gains[i] = b
	end
	BuildMenu()
	window.search = ns.Input(window, 186, L["Chercher un objet..."])
	window.search:SetPoint("TOPLEFT", 198, -159)
	window.search:HookScript("OnEnterPressed", Look)
	window.search:HookScript("OnEscapePressed", function() results, category = nil, nil; Refresh() end)
	window.go = ns.Button(window, L["Chercher"], 84, Look)
	window.go:SetPoint("TOPLEFT", 392, -158)
	window.back = ns.Button(window, L["Ma liste"], 84, function() results, category = nil, nil; window.wait = false; window.search:SetText(""); Refresh() end)
	window.back:SetPoint("TOPLEFT", 484, -158)
	window.check = ns.Button(window, L["Vérifier les prix"], 130, function()
		local list, seen = {}, {}
		for _, e in ipairs(grid.list) do
			if not seen[e.id] and not e.sold then seen[e.id] = true; table.insert(list, { id = e.id, key = e.key }) end
		end
		M.Check(list)
	end)
	window.check:SetPoint("TOPRIGHT", window, "TOPLEFT", 568, -158)

	function window.Status()
		local items, market = M.Items()
		local count = 0
		if not window.counted or window.counted ~= market.scan then
			for _ in pairs(items) do count = count + 1 end
			window.counted, window.known = market.scan, count
		end
		window.sub:SetText((L["%s   -   %d prix connus%s"]):format(M.neutral and L["Hôtel neutre (commission 15 %)"] or ns.Alliance() and "Alliance" or "Horde",
			window.known or 0, (market.scan and L["   -   scan "] .. M.Ago(market.scan) or "") .. (market.guild and L["   -   guilde "] .. M.Ago(market.guild) or "")))
		ns.Fit(window.sub, 420) -- l'emblème commence là
		window.scan:SetShown(M.open or false)
		window.toGame:SetShown(M.open or false)
		local wait = M.Wait()
		window.scan.Label(M.state == "waiting" and L["Le jeu prépare la liste..."] or M.state == "reading" and (L["Lecture %d %%"]):format((M.part or 0) * 100)
			or wait > 0 and (L["Prochain scan : %d min"]):format(math.ceil(wait / 60)) or L["Scanner les prix"])
	end
	BuildGrid()
	BuildSheet()
	window:SetScript("OnShow", function()
		Refresh()
		ShowSheet()
		-- Un modèle ne se charge que dans une fenêtre visible.
		local host, line = Host()
		sheet.model:SetCreature(host)
		sheet.hi:SetText(line)
		sheet.model:SetFacing(-0.25)
	end)
	window:SetScript("OnHide", function()
		Reset()
		GameTooltip:Hide()
		-- Fermer notre fenêtre ferme l'hôtel des ventes, sauf si le joueur passe à celle du jeu.
		if M.open and not toNative then AH.CloseAuctionHouse() end
	end)
	M.OnStatus = function() if window:IsShown() then window.Status() end end
	C_Timer.NewTicker(20, function() if window:IsShown() then window.Status() end end)
end

local toHub
local function Open()
	if not window then Build() end
	window:Show()
end

ns.On("AUCTION_HOUSE_SHOW", function()
	if not ns.Active(KEY) then return end
	results, owned, pick, native, category = nil, nil, nil, false, nil
	-- La fenêtre du jeu se charge juste après cet événement.
	C_Timer.After(0, function()
		if not M.open then return end
		if AuctionHouseFrame and not toHub then
			toHub = ns.Button(AuctionHouseFrame, "Pixel-Hub", 100, function() native = false; Tuck(true); Open() end)
			toHub:SetPoint("BOTTOMRIGHT", AuctionHouseFrame, "TOPRIGHT", -30, 2)
		end
		if ns.Opt(KEY, "replace") then
			Tuck(true)
			Open()
			Turn(tab == "own" and "own" or tab)
		end
		if ns.Opt(KEY, "auto") then C_Timer.After(1.5, M.Scan) end
	end)
end)

ns.On("AUCTION_HOUSE_CLOSED", function()
	step, quote = nil, nil
	-- Une recherche coupée par la fermeture n'aura plus de réponse.
	if window then window.wait, window.goto = false, nil end
	Tuck(false)
	if window and window:IsShown() then window:Hide() end
end)

ns.On("PLAYER_MONEY", function() if window and window:IsShown() then window.purse:SetText(Coins(GetMoney())) end end)

function ns.AuctionCommand(words)
	if not ns.Active(KEY) then return ns.Print(L["le module Hôtel des ventes n'est pas actif."]) end
	if not PixelHubResources then C_AddOns.LoadAddOn("PixelHub_Resources") end
	words = strtrim(words or "")
	if window and window:IsShown() and words == "" then return window:Hide() end
	Open()
	local word = ns.Plain(words)
	if word == "seance" or word == "session" then
		Turn("gold")
		gain = "hour"
		Refresh()
		ShowSheet()
	elseif words ~= "" then
		Turn("buy")
		window.search:SetText(words)
		Look()
	end
end

-- Depuis « Mes prochains objets » : cherche cette arme ou cette armure, la meilleure variante d'abord.
function ns.AuctionFind(id, name)
	if not ns.Active(KEY) then return ns.Print(L["le module Hôtel des ventes n'est pas actif."]) end
	if not name then return ns.Print(L["le jeu n'a pas encore le nom de cet objet, réessaie."]) end
	if not PixelHubResources then C_AddOns.LoadAddOn("PixelHub_Resources") end
	Open()
	window:Raise()
	Turn("buy")
	category, sorted, window.goto = nil, 1, id
	window.search:SetText(name)
	Browse()
end

ns.NewModule({
	key = KEY,
	icon = "INV_Misc_Coin_02",
	art = "rogue-outlaw",
	group = L["Échanges"],
	name = L["Hôtel des ventes"],
	desc = L["Acheter, vendre et suivre tes ventes, avec un scan des prix, leur courbe sur 21 jours et des idées pour gagner de l'or à ton niveau. S'ouvre à l'hôtel des ventes, ou partout avec |cffffd15c/ph hv|r."],
	default = true,
	conflicts = { "supermarket", "auctionator", "xbigold" },
	options = {
		{ key = "replace", name = L["Remplacer la fenêtre du jeu"], default = true },
		{ key = "auto", name = L["Scanner à l'ouverture (une fois par quart d'heure)"], default = false },
		{ key = "tip", name = L["Prix dans les infobulles (Maj : pile et fabrication)"], default = true },
		{ key = "merchant", name = L["Acheter chez le marchand les composants demandés (Maj : non)"], default = true },
		{ key = "guild", name = L["Partager les prix avec ma guilde"], default = false },
	},
	Enable = function() M.Listen() end,
	Changed = function() M.Listen() end,
	Disable = function()
		M.HuntRun(false)
		Tuck(false)
		if window and window:IsShown() then toNative = true; window:Hide(); toNative = false end
	end,
	BuildPage = function(page, anchor, width)
		local why = ns.Text(page, 12, C.dim)
		why:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -4)
		why:SetWidth(width)
		why:SetText(L["Partage : après un scan complet, envoie à ta guilde le numéro, les prix et la quantité de chaque objet, avec l'heure du scan. Ni ton or, ni tes sacs, ni tes ventes. Seuls les membres qui ont coché la même case les reçoivent, et ils voient ton nom de personnage comme pour tout message. Tu reçois leurs prix en retour."])
		local open = ns.Button(page, L["Ouvrir"], 160, function() ns.AuctionCommand() end)
		open:SetPoint("TOPLEFT", why, "BOTTOMLEFT", 0, -12)
		ns.Button(page, L["Or par heure"], 160, function() ns.AuctionCommand("session") end):SetPoint("LEFT", open, "RIGHT", 10, 0)
	end,
})
