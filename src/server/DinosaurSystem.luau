-- DinosaurSystem: dinossauros que andam pelo terreno e produzem moedas.
-- A produção é calculada pelo tempo desde a última coleta, então continua offline.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Models = require(ReplicatedStorage.Shared.Models)
local PlayerData = require(script.Parent.PlayerData)
local PlotManager = require(script.Parent.PlotManager)

local DinosaurSystem = {}

-- [uid] = { Player, Plot, Model, Entry, Label }
local dinos = {}

local function getPending(entry)
	local def = Config.SPECIES[entry.Species]
	local minutes = math.min((os.time() - entry.LastCollect) / 60, Config.DINO_PRODUCTION_CAP_MINUTES)
	return math.floor(minutes * def.CoinsPerMinute)
end

local function refresh(dino)
	local def = Config.SPECIES[dino.Entry.Species]
	local pending = getPending(dino.Entry)
	dino.Label.Text = ("%s\n%d moedas"):format(def.DisplayName, pending)
end

local function collect(player, dino)
	if PlotManager.GetOwner(dino.Plot) ~= player then
		return
	end
	local amount = getPending(dino.Entry)
	if amount < 1 then
		return
	end
	PlayerData.AddResource(player, "Coins", amount)
	dino.Entry.LastCollect = os.time()
	refresh(dino)
end

-- Faz o dinossauro passear em volta da casa dele, sem sair do terreno.
local function wander(dino)
	local ground = dino.Plot.Ground
	local cframeValue = Instance.new("CFrameValue")
	cframeValue.Value = dino.Model:GetPivot()
	cframeValue.Changed:Connect(function(value)
		if dino.Model.Parent then
			dino.Model:PivotTo(value)
		end
	end)
	local rng = Random.new()
	while dino.Model.Parent do
		task.wait(rng:NextNumber(3, 8))
		if not dino.Model.Parent then
			break
		end
		local radius = Config.DINO_WANDER_RADIUS
		local x, z = Models.SnapToGrid(
			dino.Entry.X + rng:NextNumber(-radius, radius),
			dino.Entry.Z + rng:NextNumber(-radius, radius)
		)
		local start = dino.Model:GetPivot()
		local targetPosition = Models.GetPlacementCFrame(ground, x, z, 0).Position
		local distance = (targetPosition - start.Position).Magnitude
		if distance > 1 then
			local facing = CFrame.lookAt(start.Position, Vector3.new(targetPosition.X, start.Position.Y, targetPosition.Z))
			cframeValue.Value = facing
			local tween = TweenService:Create(
				cframeValue,
				TweenInfo.new(distance / Config.DINO_WALK_SPEED, Enum.EasingStyle.Linear),
				{ Value = facing.Rotation + targetPosition }
			)
			tween:Play()
			tween.Completed:Wait()
		end
	end
	cframeValue:Destroy()
end

local function spawnDino(player, plot, entry)
	local def = Config.SPECIES[entry.Species]
	local model = Models.BuildDino(entry.Species)
	model.Name = entry.Uid
	model:SetAttribute("Species", entry.Species)
	model:PivotTo(Models.GetPlacementCFrame(plot.Ground, entry.X, entry.Z, math.random(0, 3) * 90))

	local boxCFrame, boxSize = model:GetBoundingBox()
	local hitbox = Instance.new("Part")
	hitbox.Name = "Hitbox"
	hitbox.CanCollide = false
	hitbox.CanTouch = false
	hitbox.CanQuery = false
	hitbox.Transparency = 1
	hitbox.Anchored = true
	hitbox.CFrame = boxCFrame
	hitbox.Size = boxSize
	hitbox.Parent = model

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(180, 44)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, boxSize.Y / 2 + 2, 0)
	billboard.MaxDistance = 70
	billboard.Adornee = hitbox
	billboard.Parent = model
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = Config.RARITY_COLORS[def.Rarity] or Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Parent = billboard

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Coletar moedas"
	prompt.ObjectText = def.DisplayName
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = hitbox

	-- A caixa invisível acompanha o dinossauro, porque está dentro do modelo.
	model.Parent = plot.Dinos

	local dino = { Player = player, Plot = plot, Model = model, Entry = entry, Label = label }
	dinos[entry.Uid] = dino
	prompt.Triggered:Connect(function(whoTriggered)
		if whoTriggered == player then
			collect(player, dino)
		end
	end)
	model.Destroying:Connect(function()
		if dinos[entry.Uid] == dino then
			dinos[entry.Uid] = nil
		end
	end)
	refresh(dino)
	task.spawn(wander, dino)
end

-- Cria um dinossauro novo (quando um ovo choca) e salva nos dados do jogador.
function DinosaurSystem.Add(player, plot, species, x, z)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	local entry = {
		Uid = HttpService:GenerateGUID(false),
		Species = species,
		X = x,
		Z = z,
		LastCollect = os.time(),
	}
	table.insert(data.Dinos, entry)
	spawnDino(player, plot, entry)
end

function DinosaurSystem.SpawnAll(player, plot)
	local data = PlayerData.Get(player)
	if not data then
		return
	end
	plot.Dinos:ClearAllChildren()
	for _, entry in data.Dinos do
		if Config.SPECIES[entry.Species] then
			spawnDino(player, plot, entry)
		end
	end
end

function DinosaurSystem.Init()
	Players.PlayerRemoving:Connect(function(player)
		for uid, dino in dinos do
			if dino.Player == player then
				dinos[uid] = nil
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(2)
			for _, dino in dinos do
				if dino.Model.Parent then
					refresh(dino)
				end
			end
		end
	end)
end

return DinosaurSystem
