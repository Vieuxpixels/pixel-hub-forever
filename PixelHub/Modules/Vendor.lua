-- Vendeur : réparation et vente des objets gris.
local _, ns = ...
local L = ns.L
local KEY = "vendor"

local function Repair()
	if not CanMerchantRepair() then return end
	local cost, needed = GetRepairAllCost()
	if not needed or cost == 0 then return end
	local price = C_CurrencyInfo.GetCoinTextureString(cost)
	if GetMoney() < cost then
		ns.Print(L["pas assez d'or pour réparer ("] .. price .. ").")
		return
	end
	RepairAllItems()
	ns.Print(L["réparé pour "] .. price .. ".")
end

local function SellJunk()
	if not C_MerchantFrame.IsSellAllJunkEnabled() then return end
	local count = C_MerchantFrame.GetNumJunkItems()
	if count > 0 then
		C_MerchantFrame.SellAllJunkItems()
		ns.Print((L["%d objet(s) gris vendu(s)."]):format(count))
	end
end

ns.On("MERCHANT_SHOW", function()
	if not ns.Active(KEY) or IsShiftKeyDown() then return end
	if ns.Opt(KEY, "repair") then Repair() end
	if ns.Opt(KEY, "junk") then SellJunk() end
end)

ns.NewModule({
	key = KEY,
	icon = "INV_Misc_Coin_01",
	art = "rogue-outlaw",
	group = L["Échanges"],
	name = L["Vendeur"],
	desc = L["S'occupe de tout à l'ouverture d'un marchand. Garde Maj enfoncée pour ne rien faire cette fois-là."],
	default = true,
	options = {
		{ key = "repair", name = L["Réparer automatiquement"], default = false },
		{ key = "junk", name = L["Vendre les objets gris"], default = false },
	},
})
