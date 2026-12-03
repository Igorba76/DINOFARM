-- EggController: quando o jogador usa um ninho vazio, mostra os ovos que ele tem.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.UI)

local EggController = {}

local localPlayer = Players.LocalPlayer
local frame = nil
local list = nil
local statusLabel = nil
local currentNestUid = nil
local currentNestModel = nil

local function close()
	frame.Visible = false
	currentNestUid = nil
	currentNestModel = nil
end

local function incubate(itemId)
	if not currentNestUid then
		return
	end
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("IncubateEgg")
	local ok, success, result = pcall(function()
		return remote:InvokeServer(currentNestUid, itemId)
	end)
	if ok and success then
		close()
	else
		statusLabel.Text = ok and tostring(result) or "Erro de conexão."
	end
end

local function refresh()
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local any = false
	for index, itemId in Config.SHOP_ITEM_ORDER do
		local item = Config.SHOP_ITEMS[itemId]
		local count = localPlayer:GetAttribute("Inv_" .. itemId) or 0
		if item.Kind == "Egg" and count > 0 then
			any = true
			local species = Config.SPECIES[item.Species]
			local button = UI.Button(list, ("%s  (x%d) · %ds"):format(item.DisplayName, count, species.HatchSeconds), UI.COLORS.Row, {
				LayoutOrder = index,
				Size = UDim2.new(1, 0, 0, 40),
				TextColor3 = Config.RARITY_COLORS[species.Rarity] or Color3.new(1, 1, 1),
			})
			button.Activated:Connect(function()
				incubate(itemId)
			end)
		end
	end
	statusLabel.Text = any and "Escolha um ovo para chocar." or "Você não tem ovos. Compre na Lojinha."
end

local function build()
	local gui = UI.ScreenGui("EggGui")
	frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromOffset(320, 260)
	frame.BackgroundColor3 = UI.COLORS.Panel
	frame.Visible = false
	frame.Parent = gui
	UI.Corner(frame, 14)

	UI.Label(frame, {
		Text = "Ninho",
		Font = Enum.Font.GothamBold,
		TextSize = 22,
		Position = UDim2.fromOffset(14, 10),
		Size = UDim2.new(1, -70, 0, 30),
	})
	local closeButton = UI.Button(frame, "X", UI.COLORS.Danger, {
		Position = UDim2.new(1, -44, 0, 10),
		Size = UDim2.fromOffset(32, 32),
	})
	closeButton.Activated:Connect(close)

	statusLabel = UI.Label(frame, {
		TextSize = 14,
		TextColor3 = UI.COLORS.Muted,
		Position = UDim2.fromOffset(14, 44),
		Size = UDim2.new(1, -28, 0, 22),
	})

	list = Instance.new("ScrollingFrame")
	list.Position = UDim2.fromOffset(12, 72)
	list.Size = UDim2.new(1, -24, 1, -84)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = frame
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
end

function EggController.Init()
	build()
	ProximityPromptService.PromptTriggered:Connect(function(prompt, player)
		local nestUid = prompt:GetAttribute("NestUid")
		if player ~= localPlayer or not nestUid then
			return
		end
		local model = prompt:FindFirstAncestorWhichIsA("Model")
		if model and model:GetAttribute("NestState") == "Empty" then
			currentNestUid = nestUid
			currentNestModel = model
			refresh()
			frame.Visible = true
		end
	end)
	localPlayer.AttributeChanged:Connect(function(name)
		if frame.Visible and string.sub(name, 1, 8) == "Inv_Egg_" then
			refresh()
		end
	end)
	-- Fecha se o jogador se afastar do ninho.
	task.spawn(function()
		while true do
			task.wait(0.5)
			if frame.Visible and currentNestModel then
				local character = localPlayer.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				if not root or not currentNestModel.Parent
					or (currentNestModel:GetPivot().Position - root.Position).Magnitude > 20 then
					close()
				end
			end
		end
	end)
end

return EggController
