-- ShopSystem: compra de itens na lojinha.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(script.Parent.PlayerData)
local Remotes = require(script.Parent.Remotes)

local ShopSystem = {}

local lastPurchase = {} -- [player] = os.clock(), evita cliques repetidos rápidos demais

local function buyItem(player, itemId)
	if type(itemId) ~= "string" then
		return false, "Pedido inválido."
	end
	local item = Config.SHOP_ITEMS[itemId]
	if not item then
		return false, "Item não existe."
	end
	local now = os.clock()
	if lastPurchase[player] and now - lastPurchase[player] < 0.2 then
		return false, "Calma!"
	end
	lastPurchase[player] = now

	if not PlayerData.CanAfford(player, item.Cost) then
		return false, "Recursos insuficientes."
	end
	PlayerData.Spend(player, item.Cost)
	local count = PlayerData.AddItem(player, itemId, 1)
	return true, count
end

function ShopSystem.Init()
	Remotes.BuyItem.OnServerInvoke = buyItem
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		lastPurchase[player] = nil
	end)
end

return ShopSystem
