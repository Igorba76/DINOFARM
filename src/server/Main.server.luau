-- Script principal do servidor: liga os sistemas na ordem certa.
local Players = game:GetService("Players")

local PlayerData = require(script.Parent.PlayerData)
local PlotManager = require(script.Parent.PlotManager)
local CleaningSystem = require(script.Parent.CleaningSystem)

PlotManager.CreatePlots()

local function onPlayerAdded(player)
	local data = PlayerData.Load(player)
	if not data then
		return -- saiu enquanto carregava
	end

	local plot = PlotManager.AssignPlot(player)
	if not plot then
		player:Kick("Este servidor está cheio. Tente outro servidor.")
		return
	end

	CleaningSystem.SpawnObstacles(player, plot)

	-- Sempre que o personagem nascer, leva ele para o centro do terreno.
	local function onCharacterAdded(character)
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if root then
			character:PivotTo(PlotManager.GetSpawnCFrame(plot))
		end
	end
	player.CharacterAdded:Connect(onCharacterAdded)
	if player.Character then
		task.spawn(onCharacterAdded, player.Character)
	end
end

local function onPlayerRemoving(player)
	PlotManager.ReleasePlot(player)
	PlayerData.Release(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

game:BindToClose(PlayerData.SaveAll)
PlayerData.StartAutosave()

print("DinoFarm: servidor iniciado!")
