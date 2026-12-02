-- CleaningSystem: coloca obstáculos no terreno e dá recursos quando o dono limpa.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Models = require(ReplicatedStorage.Shared.Models)
local PlayerData = require(script.Parent.PlayerData)
local PlotManager = require(script.Parent.PlotManager)

local CleaningSystem = {}

local function clearObstacle(player, plot, model, entry)
	-- Só o dono do terreno pode limpar, e cada obstáculo só uma vez.
	if PlotManager.GetOwner(plot) ~= player then
		return
	end
	if model.Parent == nil or model:GetAttribute("Clearing") then
		return
	end
	local data = PlayerData.Get(player)
	if not data or data.ClearedObstacles[entry.Id] then
		return
	end

	model:SetAttribute("Clearing", true)
	local typeDef = Config.OBSTACLE_TYPES[entry.Type]
	data.ClearedObstacles[entry.Id] = true
	PlayerData.AddResource(player, typeDef.Resource, typeDef.Amount)
	PlayerData.AddResource(player, "Coins", typeDef.Coins)
	model:Destroy()
end

local function createObstacle(player, plot, entry)
	local typeDef = Config.OBSTACLE_TYPES[entry.Type]
	local ground = plot.Ground

	local idNumber = tonumber(string.sub(entry.Id, 2)) or 0
	local model = Models.BuildObstacle(entry.Type, idNumber)
	model.Name = entry.Id
	model:SetAttribute("ObstacleType", entry.Type)
	model:PivotTo(Models.GetPlacementCFrame(ground, entry.Offset.X, entry.Offset.Z, entry.Rotation))

	-- Caixa invisível do tamanho do modelo, onde fica o botão "Limpar".
	local boxCFrame, boxSize = model:GetBoundingBox()
	local hitbox = Instance.new("Part")
	hitbox.Name = "Hitbox"
	hitbox.Anchored = true
	hitbox.CanCollide = false
	hitbox.CanTouch = false
	hitbox.Transparency = 1
	hitbox.CFrame = boxCFrame
	hitbox.Size = boxSize
	hitbox.Parent = model

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Limpar"
	prompt.ObjectText = typeDef.DisplayName
	prompt.HoldDuration = typeDef.HoldDuration
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = hitbox
	prompt.Triggered:Connect(function(whoTriggered)
		if whoTriggered == player then
			clearObstacle(player, plot, model, entry)
		end
	end)

	model.Parent = plot.Obstacles
end

-- Cria no terreno os obstáculos que o jogador ainda não limpou.
function CleaningSystem.SpawnObstacles(player, plot)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	plot.Obstacles:ClearAllChildren()
	for _, entry in PlotManager.GetLayout() do
		if not data.ClearedObstacles[entry.Id] then
			createObstacle(player, plot, entry)
		end
	end
end

return CleaningSystem
