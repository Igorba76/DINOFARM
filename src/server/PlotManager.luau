-- PlotManager: cria os terrenos e entrega um para cada jogador.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local PlotManager = {}

local plotsFolder = nil
local plotOwners = {} -- [plot] = player
local layout = nil

local function setSignText(plot, text)
	local label = plot.Sign.Billboard.Label
	label.Text = text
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
	billboard.MaxDistance = 200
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

	plot.PrimaryPart = ground
	plot:SetAttribute("OwnerUserId", 0)
	plot.Parent = plotsFolder
	setSignText(plot, "Terreno livre")
	return plot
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
		if Vector2.new(x, z).Magnitude > Config.PLOT_CLEAR_RADIUS then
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
	setSignText(plot, "Terreno livre")
end

function PlotManager.GetSpawnCFrame(plot)
	return plot.Ground.CFrame + Vector3.new(0, 5, 0)
end

return PlotManager
