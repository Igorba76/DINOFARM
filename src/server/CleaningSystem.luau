-- CleaningSystem: coloca obstáculos no terreno e dá recursos quando o dono limpa.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(script.Parent.PlayerData)
local PlotManager = require(script.Parent.PlotManager)

local CleaningSystem = {}

local function clearObstacle(player, plot, part, entry)
	-- Só o dono do terreno pode limpar, e cada obstáculo só uma vez.
	if PlotManager.GetOwner(plot) ~= player then
		return
	end
	if part.Parent == nil or part:GetAttribute("Clearing") then
		return
	end
	local data = PlayerData.Get(player)
	if not data or data.ClearedObstacles[entry.Id] then
		return
	end

	part:SetAttribute("Clearing", true)
	local typeDef = Config.OBSTACLE_TYPES[entry.Type]
	data.ClearedObstacles[entry.Id] = true
	PlayerData.AddResource(player, typeDef.Resource, typeDef.Amount)
	PlayerData.AddResource(player, "Coins", typeDef.Coins)
	part:Destroy()
end

local function createObstacle(player, plot, entry)
	local typeDef = Config.OBSTACLE_TYPES[entry.Type]
	local ground = plot.Ground

	local part = Instance.new("Part")
	part.Name = entry.Id
	part.Anchored = true
	part.Shape = typeDef.Shape
	part.Size = typeDef.Size
	part.Color = typeDef.Color
	part.Material = typeDef.Material
	local height = ground.Size.Y / 2 + math.min(typeDef.Size.Y, typeDef.Size.Z) / 2
	part.CFrame = CFrame.new(ground.Position + entry.Offset + Vector3.new(0, height, 0))
		* CFrame.Angles(0, math.rad(entry.Rotation), 0)
	part:SetAttribute("ObstacleType", entry.Type)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Limpar"
	prompt.ObjectText = typeDef.DisplayName
	prompt.HoldDuration = typeDef.HoldDuration
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	prompt.Triggered:Connect(function(whoTriggered)
		if whoTriggered == player then
			clearObstacle(player, plot, part, entry)
		end
	end)

	part.Parent = plot.Obstacles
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
