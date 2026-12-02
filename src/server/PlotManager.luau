-- PlotManager: cria os terrenos e entrega um para cada jogador.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Models = require(ReplicatedStorage.Shared.Models)

local PlotManager = {}

local plotsFolder = nil
local plotOwners = {} -- [plot] = player
local layout = nil

local function setSignText(plot, text)
	local billboard = plot.Sign.Billboard
	billboard.Label.Text = text
	-- Terreno sem dono não mostra placa, para não poluir a visão do vizinho.
	billboard.Enabled = text ~= "Terreno livre"
end

local function createPlot(index, position)
	local plot = Instance.new("Model")
	plot.Name = "Plot_" .. index

	local ground = Instance.new("Part")
	ground.Name = "Ground"
	ground.Anchored = true
	ground.Size = Vector3.new(Config.PLOT_SIZE, 1, Config.PLOT_SIZE)
	ground.Position = position
	ground.Color = Color3.fromRGB(106, 168, 79)
	ground.Material = Enum.Material.Grass
	ground.TopSurface = Enum.SurfaceType.Smooth
	ground.Parent = plot

	-- Placa provisória com o nome do dono.
	local sign = Instance.new("Part")
	sign.Name = "Sign"
	sign.Anchored = true
	sign.CanCollide = false
	sign.Transparency = 1
	sign.Size = Vector3.new(1, 1, 1)
	sign.Position = position + Vector3.new(0, 14, 0)
	sign.Parent = plot

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "Billboard"
	billboard.Size = UDim2.fromOffset(240, 50)
	billboard.MaxDistance = 90
	billboard.Parent = sign

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Parent = billboard

	local obstacles = Instance.new("Folder")
	obstacles.Name = "Obstacles"
	obstacles.Parent = plot

	local buildings = Instance.new("Folder")
	buildings.Name = "Buildings"
	buildings.Parent = plot

	local dinos = Instance.new("Folder")
	dinos.Name = "Dinos"
	dinos.Parent = plot

	PlotManager.CreateShopStall(plot, ground)

	plot.PrimaryPart = ground
	plot:SetAttribute("OwnerUserId", 0)
	plot.Parent = plotsFolder
	setSignText(plot, "Terreno livre")
	return plot
end

-- Posição da lojinha (deslocamento a partir do centro do terreno).
function PlotManager.GetShopOffset()
	return Vector3.new(0, 0, Config.PLOT_SIZE / 2 - Config.SHOP_EDGE_DISTANCE)
end

-- Barraquinha provisória no fundo do terreno, virada para o centro.
-- Para trocar a aparência, coloque um modelo em ReplicatedStorage.Assets.Buildables.ShopStall.
function PlotManager.CreateShopStall(plot, ground)
	local stall
	local variants = Models.GetVariants("Buildables", "ShopStall")
	if #variants > 0 then
		stall = Models.CloneTemplate(variants[1])
	else
		stall = Instance.new("Model")
		local wood = Color3.fromRGB(150, 105, 60)
		local function part(name, size, cframe, color, material)
			local p = Instance.new("Part")
			p.Name = name
			p.Anchored = true
			p.Size = size
			p.CFrame = cframe
			p.Color = color
			p.Material = material
			p.TopSurface = Enum.SurfaceType.Smooth
			p.Parent = stall
			return p
		end
		part("Counter", Vector3.new(12, 3.5, 3), CFrame.new(0, 1.75, 0), wood, Enum.Material.WoodPlanks)
		for _, x in { -5.5, 5.5 } do
			part("Pole", Vector3.new(0.8, 9, 0.8), CFrame.new(x, 4.5, 1.5), wood, Enum.Material.Wood)
		end
		part("Roof", Vector3.new(14, 0.6, 6), CFrame.new(0, 9.2, 0.5) * CFrame.Angles(math.rad(-12), 0, 0),
			Color3.fromRGB(200, 70, 60), Enum.Material.Fabric)
		stall.PrimaryPart = stall.Counter
		Models.SetPivot(stall, CFrame.new(0, 0, 0))
	end
	stall.Name = "ShopStall"

	-- Coloca a barraca no fundo do terreno, com a frente virada para o centro.
	local offset = PlotManager.GetShopOffset()
	local position = ground.Position + Vector3.new(offset.X, ground.Size.Y / 2, offset.Z)
	stall:PivotTo(CFrame.lookAt(position, Vector3.new(ground.Position.X, position.Y, ground.Position.Z)))

	local signPart = Instance.new("Part")
	signPart.Name = "ShopSign"
	signPart.Anchored = true
	signPart.CanCollide = false
	signPart.Transparency = 1
	signPart.Size = Vector3.new(1, 1, 1)
	signPart.Position = position + Vector3.new(0, 12, 0)
	signPart.Parent = stall

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(160, 40)
	billboard.MaxDistance = 50
	billboard.Parent = signPart
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Text = "Lojinha"
	label.TextColor3 = Color3.fromRGB(255, 230, 120)
	label.TextStrokeTransparency = 0.3
	label.Parent = billboard

	-- Ponto invisível na frente do balcão, onde aparece o botão "Abrir loja".
	local promptPart = Instance.new("Part")
	promptPart.Name = "ShopPrompt"
	promptPart.Anchored = true
	promptPart.CanCollide = false
	promptPart.Transparency = 1
	promptPart.Size = Vector3.new(1, 1, 1)
	promptPart.CFrame = stall:GetPivot() * CFrame.new(0, 3, -3)
	promptPart.Parent = stall

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Abrir loja"
	prompt.ObjectText = "Lojinha"
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("OpenShop", true)
	prompt.Parent = promptPart

	stall.Parent = plot
end

function PlotManager.CreatePlots()
	plotsFolder = Instance.new("Folder")
	plotsFolder.Name = "Plots"
	plotsFolder.Parent = workspace

	local step = Config.PLOT_SIZE + Config.PLOT_GAP
	local rows = math.ceil(Config.PLOT_COUNT / Config.PLOT_COLUMNS)
	local offsetX = (Config.PLOT_COLUMNS - 1) * step / 2
	local offsetZ = (rows - 1) * step / 2

	for i = 1, Config.PLOT_COUNT do
		local column = (i - 1) % Config.PLOT_COLUMNS
		local row = math.floor((i - 1) / Config.PLOT_COLUMNS)
		local position = Vector3.new(column * step - offsetX, 0.5, row * step - offsetZ)
		createPlot(i, position)
	end
end

-- Posições dos obstáculos, iguais em todos os terrenos (relativas ao centro).
-- Como são sempre as mesmas, dá para salvar só quais ids já foram limpos.
function PlotManager.GetLayout()
	if layout then
		return layout
	end
	layout = {}
	local rng = Random.new(Config.OBSTACLE_SEED)
	local half = Config.PLOT_SIZE / 2 - 6
	local id = 0
	while id < Config.OBSTACLE_COUNT do
		local x = rng:NextNumber(-half, half)
		local z = rng:NextNumber(-half, half)
		local shopOffset = PlotManager.GetShopOffset()
		local farFromCenter = Vector2.new(x, z).Magnitude > Config.PLOT_CLEAR_RADIUS
		local farFromShop = Vector2.new(x - shopOffset.X, z - shopOffset.Z).Magnitude > Config.SHOP_CLEAR_RADIUS
		if farFromCenter and farFromShop then
			id += 1
			local typeName = Config.OBSTACLE_TYPE_ORDER[rng:NextInteger(1, #Config.OBSTACLE_TYPE_ORDER)]
			table.insert(layout, {
				Id = "O" .. id,
				Type = typeName,
				Offset = Vector3.new(x, 0, z),
				Rotation = rng:NextNumber(0, 360),
			})
		end
	end
	return layout
end

function PlotManager.AssignPlot(player)
	for _, plot in plotsFolder:GetChildren() do
		if plotOwners[plot] == nil then
			plotOwners[plot] = player
			plot:SetAttribute("OwnerUserId", player.UserId)
			setSignText(plot, "Fazenda de " .. player.DisplayName)
			return plot
		end
	end
	return nil
end

function PlotManager.GetPlot(player)
	for plot, owner in plotOwners do
		if owner == player then
			return plot
		end
	end
	return nil
end

function PlotManager.GetOwner(plot)
	return plotOwners[plot]
end

function PlotManager.ReleasePlot(player)
	local plot = PlotManager.GetPlot(player)
	if not plot then
		return
	end
	plotOwners[plot] = nil
	plot:SetAttribute("OwnerUserId", 0)
	plot.Obstacles:ClearAllChildren()
	plot.Buildings:ClearAllChildren()
	plot.Dinos:ClearAllChildren()
	setSignText(plot, "Terreno livre")
end

function PlotManager.GetSpawnCFrame(plot)
	return plot.Ground.CFrame + Vector3.new(0, 5, 0)
end

return PlotManager
