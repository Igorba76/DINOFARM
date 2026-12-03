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

-- Define o pivô do modelo. Quando o modelo tem PrimaryPart, o Roblox usa o
-- pivô da PrimaryPart e ignora WorldPivot, então ajustamos o PivotOffset dela.
function Models.SetPivot(model, target)
	local primary = model.PrimaryPart
	if primary then
		primary.PivotOffset = primary.CFrame:Inverse() * target
	else
		model.WorldPivot = target
	end
end

-- Coloca o pivô no centro da base do modelo.
local function setPivotToBottom(model)
	local boxCFrame, boxSize = model:GetBoundingBox()
	Models.SetPivot(model, CFrame.new(boxCFrame.Position - Vector3.new(0, boxSize.Y / 2, 0)))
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
	Models.SetPivot(model, CFrame.new(0, 0, 0))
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

function PLACEHOLDER_BUILDERS.Nest(model)
	local straw = Color3.fromRGB(200, 165, 90)
	newPart(model, {
		Name = "Base",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.8, 7, 7),
		CFrame = CFrame.new(0, 0.4, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = straw,
		Material = Enum.Material.Fabric,
	})
	-- Borda feita de galhos em volta.
	for i = 0, 9 do
		local angle = math.rad(i * 36)
		newPart(model, {
			Name = "Twig",
			Size = Vector3.new(0.6, 0.6, 2.4),
			CFrame = CFrame.new(math.cos(angle) * 3.1, 1, math.sin(angle) * 3.1) * CFrame.Angles(0, -angle, 0),
			Color = Color3.fromRGB(120, 85, 50),
			Material = Enum.Material.Wood,
		})
	end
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
	Models.SetPivot(model, CFrame.new(0, 0, 0))
	return model
end

-- Ovo provisório (aparece dentro do ninho enquanto choca).
function Models.BuildEgg(species)
	local def = Config.SPECIES[species]
	local model = Instance.new("Model")
	model.Name = "Egg"
	local egg = newPart(model, {
		Name = "Shell",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(2.2, 3, 2.2),
		CFrame = CFrame.new(0, 1.5, 0),
		Color = def and def.Color:Lerp(Color3.new(1, 1, 1), 0.55) or Color3.new(1, 1, 1),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
	})
	-- Bola esticada para parecer um ovo.
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = egg
	model.PrimaryPart = egg
	Models.SetPivot(model, CFrame.new(0, 0, 0))
	return model
end

-- Dinossauro provisório feito de blocos, virado para -Z (frente).
local function buildPlaceholderDino(species)
	local def = Config.SPECIES[species]
	local model = Instance.new("Model")
	model.Name = species
	local s = def.Height / 5
	local skin = def.Color
	local belly = def.Color:Lerp(Color3.new(1, 1, 1), 0.3)
	local function block(name, size, x, y, z, color)
		return newPart(model, {
			Name = name,
			Size = size * s,
			CFrame = CFrame.new(x * s, y * s, z * s),
			Color = color or skin,
			Material = Enum.Material.SmoothPlastic,
		})
	end
	local body
	if def.Biped then
		body = block("Body", Vector3.new(2.4, 2.4, 4.6), 0, 3.6, 0)
		block("Head", Vector3.new(1.8, 1.8, 2.6), 0, 4.8, -3.2)
		block("Jaw", Vector3.new(1.6, 0.5, 2.2), 0, 3.8, -3.1, belly)
		block("Tail", Vector3.new(1.2, 1.2, 4.2), 0, 3.6, 4.2)
		for _, x in { -0.8, 0.8 } do
			block("Leg", Vector3.new(0.9, 2.6, 1.1), x, 1.3, 0.6)
			block("Arm", Vector3.new(0.4, 0.4, 1), x * 1.2, 3.2, -2.4)
		end
	else
		body = block("Body", Vector3.new(2.8, 2.6, 5.6), 0, 2.9, 0)
		block("Belly", Vector3.new(2.4, 0.6, 4.6), 0, 1.6, 0, belly)
		block("Head", Vector3.new(1.9, 1.8, 2.2), 0, 3.1, -3.8)
		block("Tail", Vector3.new(1, 1, 3.6), 0, 2.8, 4.4)
		for _, x in { -1, 1 } do
			for _, z in { -1.9, 1.9 } do
				block("Leg", Vector3.new(0.9, 1.7, 0.9), x, 0.85, z)
			end
		end
		if species == "Triceratops" then
			block("Frill", Vector3.new(3, 2.2, 0.4), 0, 3.9, -2.8, belly)
			for _, x in { -0.6, 0.6 } do
				block("Horn", Vector3.new(0.3, 0.3, 1.4), x, 3.8, -5.3, Color3.fromRGB(235, 225, 200))
			end
		elseif species == "Stegosaurus" then
			for i = -2, 2 do
				block("Plate", Vector3.new(0.3, 1.4, 1), 0, 4.8 - math.abs(i) * 0.25, i * 1.1, Color3.fromRGB(200, 90, 60))
			end
		end
	end
	for _, eye in { -1, 1 } do
		local head = model:FindFirstChild("Head")
		newPart(model, {
			Name = "Eye",
			Size = Vector3.new(0.3, 0.3, 0.3) * s,
			CFrame = head.CFrame * CFrame.new(eye * head.Size.X / 2, head.Size.Y * 0.2, -head.Size.Z * 0.25),
			Color = Color3.new(0.05, 0.05, 0.05),
			Material = Enum.Material.SmoothPlastic,
		})
	end
	model.PrimaryPart = body
	Models.SetPivot(model, CFrame.new(0, 0, 0))
	return model
end

function Models.BuildDino(species)
	local variants = Models.GetVariants("Dinosaurs", species)
	if #variants == 0 then
		return buildPlaceholderDino(species)
	end
	local model = Models.CloneTemplate(variants[1])
	model.Name = species
	Models.FitToHeight(model, Config.SPECIES[species].Height)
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
