-- Remotes: cria os canais de comunicação entre cliente e servidor.
-- O cliente só PEDE; o servidor sempre confere se o pedido é válido.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}

local folder = Instance.new("Folder")
folder.Name = "Remotes"

local function newFunction(name)
	local remote = Instance.new("RemoteFunction")
	remote.Name = name
	remote.Parent = folder
	return remote
end

Remotes.BuyItem = newFunction("BuyItem")
Remotes.PlaceItem = newFunction("PlaceItem")
Remotes.IncubateEgg = newFunction("IncubateEgg")

folder.Parent = ReplicatedStorage

return Remotes
