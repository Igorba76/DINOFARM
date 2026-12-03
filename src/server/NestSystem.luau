-- NestSystem: ninhos que chocam ovos. O tempo é guardado como horário (os.time),
-- então o ovo continua chocando mesmo com o jogador fora do jogo.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Models = require(ReplicatedStorage.Shared.Models)
local PlayerData = require(script.Parent.PlayerData)
local PlotManager = require(script.Parent.PlotManager)
local Remotes = require(script.Parent.Remotes)
local DinosaurSystem = require(script.Parent.DinosaurSystem)

local NestSystem = {}

-- [uid] = { Player, Plot, Model, Entry, Label, Prompt }
local nests = {}

local function getState(entry)
	if not entry.Egg then
		return "Empty"
	elseif os.time() >= entry.Egg.HatchAt then
		return "Ready"
	end
	return "Incubating"
end

local function formatTime(seconds)
	seconds = math.max(0, math.floor(seconds))
	return ("%d:%02d"):format(seconds // 60, seconds % 60)
end

local function refresh(nest)
	local entry = nest.Entry
	local state = getState(entry)
	nest.Model:SetAttribute("NestState", state)

	-- Mostra ou esconde o ovo dentro do ninho.
	local eggModel = nest.Model:FindFirstChild("Egg")
	if entry.Egg and not eggModel then
		eggModel = Models.BuildEgg(entry.Egg.Species)
		eggModel:PivotTo(nest.Model:GetPivot() * CFrame.new(0, 0.6, 0))
		eggModel.Parent = nest.Model
	elseif not entry.Egg and eggModel then
		eggModel:Destroy()
	end

	-- Ninho com ovo não pode ser guardado: esconde o botão Guardar (F).
	local pickUpPrompt = nest.Model:FindFirstChild("PickUpPrompt", true)
	if pickUpPrompt then
		pickUpPrompt.MaxActivationDistance = entry.Egg and 0 or 8
	end

	if state == "Empty" then
		nest.Label.Text = "Ninho vazio"
		nest.Prompt.ActionText = "Colocar ovo"
	elseif state == "Incubating" then
		local species = Config.SPECIES[entry.Egg.Species]
		nest.Label.Text = ("%s · %s"):format(species.DisplayName, formatTime(entry.Egg.HatchAt - os.time()))
		nest.Prompt.ActionText = "Chocando..."
	else
		nest.Label.Text = "Pronto para chocar!"
		nest.Prompt.ActionText = "Chocar!"
	end
end

local function hatch(player, nest)
	if PlotManager.GetOwner(nest.Plot) ~= player or getState(nest.Entry) ~= "Ready" then
		return
	end
	local species = nest.Entry.Egg.Species
	nest.Entry.Egg = nil
	-- O filhote nasce ao lado do ninho.
	local angle = math.random() * math.pi * 2
	local x, z = Models.SnapToGrid(nest.Entry.X + math.cos(angle) * 7, nest.Entry.Z + math.sin(angle) * 7)
	DinosaurSystem.Add(player, nest.Plot, species, x, z)
	refresh(nest)
end

local function incubate(player, nestUid, eggItemId)
	if type(nestUid) ~= "string" or type(eggItemId) ~= "string" then
		return false, "Pedido inválido."
	end
	local nest = nests[nestUid]
	local item = Config.SHOP_ITEMS[eggItemId]
	if not nest or nest.Player ~= player or PlotManager.GetOwner(nest.Plot) ~= player then
		return false, "Esse ninho não é seu."
	end
	if not item or item.Kind ~= "Egg" then
		return false, "Isso não é um ovo."
	end
	if getState(nest.Entry) ~= "Empty" then
		return false, "O ninho já tem um ovo."
	end
	local data = PlayerData.Get(player)
	if not data or (data.Inventory[eggItemId] or 0) < 1 then
		return false, "Você não tem esse ovo."
	end
	PlayerData.AddItem(player, eggItemId, -1)
	nest.Entry.Egg = {
		Species = item.Species,
		HatchAt = os.time() + Config.SPECIES[item.Species].HatchSeconds,
	}
	refresh(nest)
	return true
end

-- Chamado pelo BuildingSystem sempre que um ninho aparece no terreno.
function NestSystem.Setup(player, plot, model, entry)
	model:SetAttribute("NestUid", entry.Uid)

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "InfoLabel"
	billboard.Size = UDim2.fromOffset(150, 28)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 6, 0)
	billboard.MaxDistance = 80
	billboard.Adornee = model:FindFirstChild("Hitbox") or model.PrimaryPart
	billboard.Parent = model
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Parent = billboard

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "NestPrompt"
	prompt.ObjectText = "Ninho"
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("NestUid", entry.Uid)
	prompt.Parent = model:FindFirstChild("Hitbox") or model.PrimaryPart
	prompt.Triggered:Connect(function(whoTriggered)
		local nest = nests[entry.Uid]
		if nest and whoTriggered == player then
			hatch(player, nest)
		end
	end)

	local nest = { Player = player, Plot = plot, Model = model, Entry = entry, Label = label, Prompt = prompt }
	nests[entry.Uid] = nest
	model.Destroying:Connect(function()
		if nests[entry.Uid] == nest then
			nests[entry.Uid] = nil
		end
	end)
	refresh(nest)
end

function NestSystem.Init()
	Remotes.IncubateEgg.OnServerInvoke = incubate
	Players.PlayerRemoving:Connect(function(player)
		for uid, nest in nests do
			if nest.Player == player then
				nests[uid] = nil
			end
		end
	end)
	-- Atualiza os contadores uma vez por segundo.
	task.spawn(function()
		while true do
			task.wait(1)
			for _, nest in nests do
				if nest.Model.Parent then
					refresh(nest)
				end
			end
		end
	end)
end

return NestSystem
