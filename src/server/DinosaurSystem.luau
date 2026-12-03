-- DinosaurSystem: dinossauros que andam pelo terreno e produzem moedas.
-- A produção é calculada pelo tempo desde a última coleta, então continua offline.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Models = require(ReplicatedStorage.Shared.Models)
local PlayerData = require(script.Parent.PlayerData)
local PlotManager = require(script.Parent.PlotManager)

local DinosaurSystem = {}

-- [uid] = { Player, Plot, Model, Entry, Label, Width, Length, State, Tween, CarryPrompt }
-- State: "Wander" (passeando) ou "Carried" (seguindo o jogador)
local dinos = {}
local carrying = {} -- [player] = dino que ele está levando

local setWalking, getStepOffset -- definidas mais abaixo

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

-- Lista do que bloqueia o caminho dos dinos no terreno.
local function getBlockers(plot)
	local blockers = { plot.Obstacles, plot.Buildings }
	local stall = plot:FindFirstChild("ShopStall")
	if stall then
		table.insert(blockers, stall)
	end
	return blockers
end

-- Confere se o dino cabe no destino e se o caminho em linha reta está livre.
local function isPathClear(dino, fromPosition, toPosition)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = getBlockers(dino.Plot)

	local lift = Vector3.new(0, 1.5, 0)
	local size = Vector3.new(dino.Width, 2, dino.Width)
	local direction = toPosition - fromPosition
	if direction.Magnitude < 0.1 then
		return false
	end
	local extra = direction.Unit * (dino.Length / 2)
	local castFrom = CFrame.lookAt(fromPosition + lift, toPosition + lift)
	if workspace:Blockcast(castFrom, size, direction + extra, params) then
		return false
	end

	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = params.FilterDescendantsInstances
	local footprint = Vector3.new(dino.Width, 2, dino.Length)
	local destination = CFrame.lookAt(toPosition + lift, toPosition + lift + direction)
	return #workspace:GetPartBoundsInBox(destination, footprint, overlap) == 0
end

-- Animação -------------------------------------------------------------------
-- Modelos com esqueleto podem ter animações reais: no modelo em
-- ReplicatedStorage.Assets.Dinosaurs, coloque os atributos WalkAnimationId e
-- IdleAnimationId (ex.: "rbxassetid://123"). Sem isso, o dino ganha um
-- balanço de passos feito por código.

local function setupAnimations(dino)
	local model = dino.Model
	local walkId = model:GetAttribute("WalkAnimationId")
	local idleId = model:GetAttribute("IdleAnimationId")
	if not walkId and not idleId then
		return
	end
	local animator = model:FindFirstChildWhichIsA("Animator", true)
	if not animator then
		local controller = model:FindFirstChildWhichIsA("AnimationController", true)
			or model:FindFirstChildWhichIsA("Humanoid", true)
		if not controller then
			controller = Instance.new("AnimationController")
			controller.Parent = model
		end
		animator = Instance.new("Animator")
		animator.Parent = controller
	end
	local function load(id)
		if type(id) ~= "string" or id == "" then
			return nil
		end
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local ok, track = pcall(function()
			return animator:LoadAnimation(animation)
		end)
		if ok then
			track.Looped = true
			return track
		end
		warn("[DinosaurSystem] Não consegui carregar a animação " .. id .. ": " .. tostring(track))
		return nil
	end
	dino.WalkTrack = load(walkId)
	dino.IdleTrack = load(idleId)
	if dino.IdleTrack then
		dino.IdleTrack:Play()
	end
end

function setWalking(dino, walking)
	dino.Walking = walking
	dino.StepStart = os.clock()
	if dino.WalkTrack then
		if walking then
			dino.WalkTrack:Play(0.2)
			if dino.IdleTrack then
				dino.IdleTrack:Stop(0.2)
			end
		else
			dino.WalkTrack:Stop(0.2)
			if dino.IdleTrack then
				dino.IdleTrack:Play(0.2)
			end
		end
	end
end

-- Balanço de passos: sobe e desce a cada passo e inclina de leve para os lados.
function getStepOffset(dino)
	if not dino.Walking or dino.WalkTrack then
		return CFrame.identity
	end
	local def = Config.SPECIES[dino.Entry.Species]
	local t = (os.clock() - dino.StepStart) * Config.DINO_STEP_SPEED
	local bob = math.abs(math.sin(t)) * def.Height * Config.DINO_STEP_BOB
	local sway = math.sin(t) * math.rad(Config.DINO_STEP_SWAY_DEGREES)
	return CFrame.new(0, bob, 0) * CFrame.Angles(0, 0, sway)
end

-- Faz o dinossauro passear em volta da casa dele, desviando do que estiver no caminho.
local function wander(dino)
	local ground = dino.Plot.Ground
	local cframeValue = Instance.new("CFrameValue")
	cframeValue.Value = dino.Model:GetPivot()
	cframeValue.Changed:Connect(function(value)
		if dino.Model.Parent and dino.State == "Wander" then
			dino.Model:PivotTo(value * getStepOffset(dino))
		end
	end)
	local rng = Random.new()
	while dino.Model.Parent do
		task.wait(rng:NextNumber(3, 8))
		if not dino.Model.Parent then
			break
		end
		if dino.State ~= "Wander" then
			continue
		end
		local start = dino.Model:GetPivot()
		local radius = Config.DINO_WANDER_RADIUS
		-- Tenta alguns destinos até achar um com caminho livre.
		local targetPosition = nil
		for _ = 1, 10 do
			local x, z = Models.SnapToGrid(
				dino.Entry.X + rng:NextNumber(-radius, radius),
				dino.Entry.Z + rng:NextNumber(-radius, radius)
			)
			-- Desconta metade do corpo para a cabeça e a cauda não saírem do terreno.
			local edge = Config.PLOT_SIZE / 2 - dino.Reach
			x = math.clamp(x, -edge, edge)
			z = math.clamp(z, -edge, edge)
			local candidate = Models.GetPlacementCFrame(ground, x, z, 0).Position
			if isPathClear(dino, start.Position, candidate) then
				targetPosition = candidate
				break
			end
		end
		if targetPosition then
			local distance = (targetPosition - start.Position).Magnitude
			local facing = CFrame.lookAt(start.Position, Vector3.new(targetPosition.X, start.Position.Y, targetPosition.Z))
			cframeValue.Value = facing
			local tween = TweenService:Create(
				cframeValue,
				TweenInfo.new(distance / Config.DINO_WALK_SPEED, Enum.EasingStyle.Linear),
				{ Value = facing.Rotation + targetPosition }
			)
			dino.Tween = tween
			setWalking(dino, true)
			tween:Play()
			tween.Completed:Wait()
			setWalking(dino, false)
			dino.Tween = nil
			if dino.State == "Wander" and dino.Model.Parent then
				dino.Model:PivotTo(cframeValue.Value) -- termina sem o balanço do passo
			end
		end
	end
	cframeValue:Destroy()
end

-- Levar e soltar ------------------------------------------------------------

local function drop(dino)
	local player = dino.Player
	if carrying[player] == dino then
		carrying[player] = nil
	end
	if dino.CarryConnection then
		dino.CarryConnection:Disconnect()
		dino.CarryConnection = nil
	end
	if not dino.Model.Parent then
		return
	end
	-- O lugar onde foi solto vira a nova "casa" do dino (salva).
	local ground = dino.Plot.Ground
	local offset = dino.Model:GetPivot().Position - ground.Position
	local x, z = Models.SnapToGrid(offset.X, offset.Z)
	dino.Entry.X = x
	dino.Entry.Z = z
	local rotation = dino.Model:GetPivot().Rotation
	dino.Model:PivotTo(rotation + Models.GetPlacementCFrame(ground, x, z, 0).Position)
	dino.State = "Wander"
	dino.CarryPrompt.ActionText = "Levar"
end

local function pickUp(player, dino)
	if PlotManager.GetOwner(dino.Plot) ~= player or carrying[player] then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	dino.State = "Carried"
	if dino.Tween then
		dino.Tween:Cancel()
	end
	carrying[player] = dino
	dino.CarryPrompt.ActionText = "Soltar aqui"

	-- O dino segue o jogador, logo atrás dele, sem sair do terreno.
	local ground = dino.Plot.Ground
	local limit = Config.PLOT_SIZE / 2 - dino.Reach
	dino.CarryConnection = RunService.Heartbeat:Connect(function(deltaTime)
		local currentRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not currentRoot or not dino.Model.Parent then
			drop(dino)
			return
		end
		local behind = currentRoot.CFrame * CFrame.new(0, 0, 3 + dino.Length / 2)
		local offset = behind.Position - ground.Position
		local x = math.clamp(offset.X, -limit, limit)
		local z = math.clamp(offset.Z, -limit, limit)
		local targetPosition = Models.GetPlacementCFrame(ground, x, z, 0).Position
		local look = currentRoot.CFrame.LookVector
		local target = CFrame.lookAt(targetPosition, targetPosition + Vector3.new(look.X, 0, look.Z))
		local alpha = math.clamp(deltaTime * 8, 0, 1)
		dino.Model:PivotTo(dino.Model:GetPivot():Lerp(target, alpha))
	end)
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
	billboard.Name = "InfoLabel" -- o cliente esconde quando o jogador chega perto
	billboard.Size = UDim2.fromOffset(120, 30)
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
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = hitbox

	local carryPrompt = Instance.new("ProximityPrompt")
	carryPrompt.ActionText = "Levar"
	carryPrompt.ObjectText = def.DisplayName
	carryPrompt.MaxActivationDistance = 8
	carryPrompt.RequiresLineOfSight = false
	carryPrompt.HoldDuration = 0.3
	carryPrompt.KeyboardKeyCode = Enum.KeyCode.G
	carryPrompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	carryPrompt.Parent = hitbox

	-- A caixa invisível acompanha o dinossauro, porque está dentro do modelo.
	model.Parent = plot.Dinos

	local dino = {
		Player = player,
		Plot = plot,
		Model = model,
		Entry = entry,
		Label = label,
		Width = math.max(boxSize.X * 0.8, 1),
		Length = math.max(boxSize.Z * 0.8, 1),
		Reach = math.max(boxSize.X, boxSize.Z) / 2 + 1, -- distância do centro até a ponta do corpo, com folga
		State = "Wander",
		CarryPrompt = carryPrompt,
	}
	dinos[entry.Uid] = dino
	carryPrompt.Triggered:Connect(function(whoTriggered)
		if whoTriggered ~= player then
			return
		end
		if dino.State == "Carried" then
			drop(dino)
		else
			pickUp(player, dino)
		end
	end)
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
	setupAnimations(dino)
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
		if carrying[player] then
			drop(carrying[player])
		end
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
