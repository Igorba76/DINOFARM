-- Models: cria a aparência de obstáculos e itens construíveis.
-- Se existir um modelo em ReplicatedStorage.Assets, ele é usado.
-- Se não existir, criamos um modelo provisório feito de blocos.
-- Todo modelo devolvido aqui tem o "pivô" no centro da base, encostando no chão.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(script.Parent.Config)

local Models = {}

local function getAssetFolder(category)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	return assets and assets:FindFirstChild(category)
end

-- Lista de variações de um modelo. Aceita um modelo único ou uma pasta com vários.
function Models.GetVariants(category, name)
	local folder = getAssetFolder(category)
	local entry = folder and folder:FindFirstChild(name)
	if not entry then
		return {}
	end
	if entry:IsA("Folder") then
		local variants = {}
		for _, child in entry:GetChildren() do
			if child:IsA("Model") or child:IsA("BasePart") then
				table.insert(variants, child)
			end
		end
		return variants
	end
	if entry:IsA("Model") or entry:IsA("BasePart") then
		return { entry }
	end
	return {}
end

-- Coloca o pivô no centro da base do modelo.
local function setPivotToBottom(model)
	local boxCFrame, boxSize = model:GetBoundingBox()
	model.WorldPivot = CFrame.new(boxCFrame.Position - Vector3.new(0, boxSize.Y / 2, 0))
end

-- Copia um modelo da pasta Assets: remove scripts (modelos grátis podem ter scripts
-- escondidos), ancora as peças e acerta o pivô.
function Models.CloneTemplate(template)
	local clone = template:Clone()
	local model = clone
	if clone:IsA("BasePart") then
		model = Instance.new("Model")
		model.Name = clone.Name
		clone.Parent = model
		model.PrimaryPart = clone
	end
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("LuaSourceContainer") then
			descendant:Destroy()
		elseif descendant:IsA("BasePart") then
			descendant.Anchored = true
		end
	end
	setPivotToBottom(model)
	return model
end

-- Muda o tamanho do modelo para que fique com a altura pedida.
function Models.FitToHeight(model, height)
	local _, size = model:GetBoundingBox()
	if size.Y > 0 then
		model:ScaleTo(model:GetScale() * height / size.Y)
		setPivotToBottom(model)
	end
end

local function newPart(model, props)
	local part = Instance.new("Part")
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		part[key] = value
	end
	part.Parent = model
	return part
end

-- Obstáculos ------------------------------------------------------------------

local function buildPlaceholderObstacle(typeName)
	local def = Config.OBSTACLE_TYPES[typeName]
	local model = Instance.new("Model")
	model.Name = typeName
	local part = newPart(model, {
		Name = "Body",
		Shape = def.Shape,
		Size = def.Size,
		Color = def.Color,
		Material = def.Material,
		CFrame = CFrame.new(0, def.Size.Y / 2, 0),
	})
	model.PrimaryPart = part
	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

-- variantSeed escolhe sempre a mesma variação para o mesmo obstáculo.
function Models.BuildObstacle(typeName, variantSeed)
	local variants = Models.GetVariants("Obstacles", typeName)
	if #variants == 0 then
		return buildPlaceholderObstacle(typeName)
	end
	local template = variants[(variantSeed % #variants) + 1]
	local model = Models.CloneTemplate(template)
	model.Name = typeName
	local def = Config.OBSTACLE_TYPES[typeName]
	if def.ModelHeight then
		Models.FitToHeight(model, def.ModelHeight)
	end
	return model
end

-- Itens construíveis -------------------------------------------------------------

local PLACEHOLDER_BUILDERS = {}

function PLACEHOLDER_BUILDERS.WoodFence(model)
	local wood = Color3.fromRGB(140, 95, 55)
	for _, x in { -3.75, 3.75 } do
		newPart(model, {
			Name = "Post",
			Size = Vector3.new(0.6, 4, 0.6),
			CFrame = CFrame.new(x, 2, 0),
			Color = wood,
			Material = Enum.Material.Wood,
		})
	end
	for _, y in { 1.4, 3 } do
		newPart(model, {
			Name = "Rail",
			Size = Vector3.new(8, 0.4, 0.3),
			CFrame = CFrame.new(0, y, 0),
			Color = wood,
			Material = Enum.Material.WoodPlanks,
		})
	end
end

function PLACEHOLDER_BUILDERS.StoneWall(model)
	newPart(model, {
		Name = "Wall",
		Size = Vector3.new(8, 3.5, 1.4),
		CFrame = CFrame.new(0, 1.75, 0),
		Color = Color3.fromRGB(150, 150, 150),
		Material = Enum.Material.Cobblestone,
	})
end

function PLACEHOLDER_BUILDERS.Torch(model)
	newPart(model, {
		Name = "Stick",
		Size = Vector3.new(0.5, 5, 0.5),
		CFrame = CFrame.new(0, 2.5, 0),
		Color = Color3.fromRGB(110, 75, 45),
		Material = Enum.Material.Wood,
	})
	local flame = newPart(model, {
		Name = "Flame",
		Size = Vector3.new(0.9, 0.9, 0.9),
		CFrame = CFrame.new(0, 5.4, 0),
		Color = Color3.fromRGB(255, 170, 60),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 190, 120)
	light.Range = 18
	light.Brightness = 1.5
	light.Parent = flame
end

function Models.BuildItem(itemId)
	local variants = Models.GetVariants("Buildables", itemId)
	if #variants > 0 then
		local model = Models.CloneTemplate(variants[1])
		model.Name = itemId
		return model
	end
	local model = Instance.new("Model")
	model.Name = itemId
	local builder = PLACEHOLDER_BUILDERS[itemId]
	if builder then
		builder(model)
	else
		newPart(model, { Size = Vector3.new(2, 2, 2), CFrame = CFrame.new(0, 1, 0) })
	end
	model.PrimaryPart = model:FindFirstChildWhichIsA("BasePart")
	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

-- Posição de um item no terreno: deslocamento (x, z) a partir do centro e rotação em graus.
function Models.GetPlacementCFrame(ground, x, z, rotation)
	local top = ground.Position + Vector3.new(x, ground.Size.Y / 2, z)
	return CFrame.new(top) * CFrame.Angles(0, math.rad(rotation), 0)
end

-- Arredonda para a grade e mantém dentro do terreno.
function Models.SnapToGrid(x, z)
	local grid = Config.BUILD_GRID
	local limit = Config.PLOT_SIZE / 2 - 2
	local function snap(v)
		return math.clamp(math.round(v / grid) * grid, -limit, limit)
	end
	return snap(x), snap(z)
end

return Models
