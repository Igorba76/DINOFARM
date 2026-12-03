-- BuildingSystem: coloca e guarda itens comprados (cercas, muros, tochas) no terreno.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Models = require(ReplicatedStorage.Shared.Models)
local PlayerData = require(script.Parent.PlayerData)
local PlotManager = require(script.Parent.PlotManager)
local Remotes = require(script.Parent.Remotes)
local NestSystem = require(script.Parent.NestSystem)

local BuildingSystem = {}

local VALID_ROTATIONS = { [0] = true, [90] = true, [180] = true, [270] = true }

local function isFiniteNumber(value)
	return type(value) == "number" and value == value and math.abs(value) < 1e6
end

local function pickUp(player, plot, model, entry)
	if PlotManager.GetOwner(plot) ~= player or model.Parent == nil then
		return
	end
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	local index = table.find(data.Placed, entry)
	if not index or entry.Egg then
		return -- ninho com ovo não pode ser guardado
	end
	table.remove(data.Placed, index)
	PlayerData.AddItem(player, entry.Item, 1)
	model:Destroy()
end

local function createBuilding(player, plot, entry)
	local model = Models.BuildItem(entry.Item)
	model:PivotTo(Models.GetPlacementCFrame(plot.Ground, entry.X, entry.Z, entry.R))
	model:SetAttribute("ItemId", entry.Item)

	local boxCFrame, boxSize = model:GetBoundingBox()
	local hitbox = Instance.new("Part")
	hitbox.Name = "Hitbox"
	hitbox.Anchored = true
	hitbox.CanCollide = false
	hitbox.CanTouch = false
	hitbox.CanQuery = false
	hitbox.Transparency = 1
	hitbox.CFrame = boxCFrame
	hitbox.Size = boxSize
	hitbox.Parent = model

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PickUpPrompt"
	prompt.ActionText = "Guardar"
	prompt.ObjectText = Config.SHOP_ITEMS[entry.Item].DisplayName
	prompt.HoldDuration = 0.6
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	prompt.Parent = hitbox
	prompt.Triggered:Connect(function(whoTriggered)
		if whoTriggered == player then
			pickUp(player, plot, model, entry)
		end
	end)

	model.Parent = plot.Buildings
	if Config.SHOP_ITEMS[entry.Item].Kind == "Nest" then
		NestSystem.Setup(player, plot, model, entry)
	end
	return model
end

local function placeItem(player, itemId, x, z, rotation)
	if type(itemId) ~= "string" or not Config.SHOP_ITEMS[itemId] or Config.SHOP_ITEMS[itemId].Kind == "Egg" then
		return false, "Item inválido."
	end
	if not isFiniteNumber(x) or not isFiniteNumber(z) or not VALID_ROTATIONS[rotation] then
		return false, "Posição inválida."
	end
	local plot = PlotManager.GetPlot(player)
	local data = PlayerData.Get(player)
	if not plot or not data then
		return false, "Terreno não encontrado."
	end
	if (data.Inventory[itemId] or 0) < 1 then
		return false, "Você não tem esse item."
	end
	if #data.Placed >= Config.MAX_PLACED_ITEMS then
		return false, "Limite de itens no terreno."
	end

	x, z = Models.SnapToGrid(x, z)
	local shopOffset = PlotManager.GetShopOffset()
	if Vector2.new(x - shopOffset.X, z - shopOffset.Z).Magnitude < 9 then
		return false, "Muito perto da lojinha."
	end

	local entry = { Uid = HttpService:GenerateGUID(false), Item = itemId, X = x, Z = z, R = rotation }
	table.insert(data.Placed, entry)
	local remaining = PlayerData.AddItem(player, itemId, -1)
	createBuilding(player, plot, entry)
	return true, remaining
end

-- Recria no terreno tudo o que o jogador já tinha colocado.
function BuildingSystem.SpawnPlaced(player, plot)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	plot.Buildings:ClearAllChildren()
	for _, entry in data.Placed do
		entry.Uid = entry.Uid or HttpService:GenerateGUID(false)
		if Config.SHOP_ITEMS[entry.Item] then
			createBuilding(player, plot, entry)
		end
	end
end

function BuildingSystem.Init()
	Remotes.PlaceItem.OnServerInvoke = placeItem
end

return BuildingSystem
