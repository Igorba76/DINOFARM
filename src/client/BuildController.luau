-- BuildController: botão "Construir", inventário e modo de colocar itens no terreno.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Models = require(ReplicatedStorage.Shared.Models)
local PromptFilter = require(script.Parent.PromptFilter)
local UI = require(script.Parent.UI)

local BuildController = {}

local localPlayer = Players.LocalPlayer

local inventoryFrame = nil
local inventoryList = nil
local placingBar = nil
local hintLabel = nil

-- Estado do modo de construção
local placingItem = nil
local preview = nil
local rotation = 0
local targetX, targetZ = nil, nil
local pointerPosition = nil -- posição na tela (celular: último toque)
local renderConnection = nil
local busy = false

local function getCount(itemId)
	return localPlayer:GetAttribute("Inv_" .. itemId) or 0
end

local function setHint(text, color)
	hintLabel.Text = text
	hintLabel.TextColor3 = color or UI.COLORS.Text
end

local function makeGhost(model)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Transparency = math.max(descendant.Transparency, 0.45)
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
			descendant.CastShadow = false
		elseif descendant:IsA("Light") then
			descendant.Enabled = false
		end
	end
	local highlight = Instance.new("Highlight")
	highlight.FillTransparency = 1
	highlight.OutlineColor = UI.COLORS.Gold
	highlight.Parent = model
end

local stopPlacing -- declarado antes para ser usado abaixo

local function updatePreview()
	local plot = PromptFilter.GetMyPlot()
	if not plot or not preview then
		return
	end
	local ground = plot.Ground
	local camera = workspace.CurrentCamera
	local screenPosition = pointerPosition
	if UserInputService.MouseEnabled and UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch then
		screenPosition = UserInputService:GetMouseLocation()
	end
	screenPosition = screenPosition or camera.ViewportSize / 2

	local ray = camera:ViewportPointToRay(screenPosition.X, screenPosition.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { ground }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 500, params)
	if hit then
		local offset = hit.Position - ground.Position
		targetX, targetZ = Models.SnapToGrid(offset.X, offset.Z)
		preview:PivotTo(Models.GetPlacementCFrame(ground, targetX, targetZ, rotation))
	end
end

local function confirmPlacement()
	if not placingItem or busy or not targetX then
		return
	end
	busy = true
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("PlaceItem")
	local ok, success, result = pcall(function()
		return remote:InvokeServer(placingItem, targetX, targetZ, rotation)
	end)
	busy = false
	if ok and success then
		if result <= 0 then
			stopPlacing()
		else
			setHint(("Colocado! Restam %d."):format(result), UI.COLORS.Gold)
		end
	else
		setHint(ok and tostring(result) or "Erro de conexão.", UI.COLORS.Danger)
	end
end

local function rotate()
	rotation = (rotation + 90) % 360
end

stopPlacing = function()
	placingItem = nil
	targetX, targetZ = nil, nil
	if preview then
		preview:Destroy()
		preview = nil
	end
	if renderConnection then
		renderConnection:Disconnect()
		renderConnection = nil
	end
	ContextActionService:UnbindAction("DinoFarmRotate")
	ContextActionService:UnbindAction("DinoFarmCancel")
	placingBar.Visible = false
end

local function startPlacing(itemId)
	stopPlacing()
	if getCount(itemId) <= 0 then
		return
	end
	if not PromptFilter.GetMyPlot() then
		return
	end
	inventoryFrame.Visible = false
	placingItem = itemId
	rotation = 0
	pointerPosition = nil
	preview = Models.BuildItem(itemId)
	makeGhost(preview)
	preview.Parent = workspace
	placingBar.Visible = true
	if UserInputService.TouchEnabled then
		setHint("Toque no chão para escolher o lugar e aperte Colocar.")
	else
		setHint("Clique para colocar · R gira · Q sai")
	end

	ContextActionService:BindAction("DinoFarmRotate", function(_, state)
		if state == Enum.UserInputState.Begin then
			rotate()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.R, Enum.KeyCode.ButtonX)
	ContextActionService:BindAction("DinoFarmCancel", function(_, state)
		if state == Enum.UserInputState.Begin then
			stopPlacing()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.Q, Enum.KeyCode.ButtonB)

	renderConnection = RunService.RenderStepped:Connect(updatePreview)
end

local function refreshInventory()
	for _, child in inventoryList:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local any = false
	for index, itemId in Config.SHOP_ITEM_ORDER do
		local count = getCount(itemId)
		if count > 0 and Config.SHOP_ITEMS[itemId].Kind ~= "Egg" then
			any = true
			local button = UI.Button(inventoryList, ("%s  (x%d)"):format(Config.SHOP_ITEMS[itemId].DisplayName, count), UI.COLORS.Row, {
				LayoutOrder = index,
				Size = UDim2.new(1, 0, 0, 40),
			})
			button.Activated:Connect(function()
				startPlacing(itemId)
			end)
		end
	end
	if not any then
		UI.Label(inventoryList, {
			Text = "Inventário vazio. Compre itens na Lojinha, no fundo do seu terreno.",
			TextSize = 14,
			TextColor3 = UI.COLORS.Muted,
			Size = UDim2.new(1, 0, 0, 44),
		})
	end
end

local function build()
	local gui = UI.ScreenGui("BuildGui")

	local buildButton = UI.Button(gui, "Construir", UI.COLORS.Accent, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(150, 44),
		TextSize = 18,
	})

	inventoryFrame = Instance.new("Frame")
	inventoryFrame.AnchorPoint = Vector2.new(0.5, 1)
	inventoryFrame.Position = UDim2.new(0.5, 0, 1, -70)
	inventoryFrame.Size = UDim2.fromOffset(300, 220)
	inventoryFrame.BackgroundColor3 = UI.COLORS.Panel
	inventoryFrame.Visible = false
	inventoryFrame.Parent = gui
	UI.Corner(inventoryFrame, 12)
	UI.Label(inventoryFrame, {
		Text = "Seus itens",
		Font = Enum.Font.GothamBold,
		TextSize = 18,
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -24, 0, 26),
	})
	inventoryList = Instance.new("ScrollingFrame")
	inventoryList.Position = UDim2.fromOffset(12, 40)
	inventoryList.Size = UDim2.new(1, -24, 1, -50)
	inventoryList.BackgroundTransparency = 1
	inventoryList.BorderSizePixel = 0
	inventoryList.ScrollBarThickness = 6
	inventoryList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	inventoryList.CanvasSize = UDim2.new()
	inventoryList.Parent = inventoryFrame
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = inventoryList

	buildButton.Activated:Connect(function()
		if placingItem then
			stopPlacing()
			return
		end
		inventoryFrame.Visible = not inventoryFrame.Visible
		if inventoryFrame.Visible then
			refreshInventory()
		end
	end)

	-- Barra que aparece enquanto o jogador está colocando um item.
	placingBar = Instance.new("Frame")
	placingBar.AnchorPoint = Vector2.new(0.5, 1)
	placingBar.Position = UDim2.new(0.5, 0, 1, -70)
	placingBar.Size = UDim2.fromOffset(360, 96)
	placingBar.BackgroundColor3 = UI.COLORS.Panel
	placingBar.Visible = false
	placingBar.Parent = gui
	UI.Corner(placingBar, 12)

	hintLabel = UI.Label(placingBar, {
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(10, 6),
		Size = UDim2.new(1, -20, 0, 34),
	})
	local place = UI.Button(placingBar, "Colocar", UI.COLORS.Accent, {
		Position = UDim2.fromOffset(10, 46),
		Size = UDim2.new(1 / 3, -14, 0, 40),
	})
	local turn = UI.Button(placingBar, "Girar", UI.COLORS.Row, {
		Position = UDim2.new(1 / 3, 4, 0, 46),
		Size = UDim2.new(1 / 3, -8, 0, 40),
	})
	local cancel = UI.Button(placingBar, "Sair", UI.COLORS.Danger, {
		Position = UDim2.new(2 / 3, 4, 0, 46),
		Size = UDim2.new(1 / 3, -14, 0, 40),
	})
	place.Activated:Connect(confirmPlacement)
	turn.Activated:Connect(rotate)
	cancel.Activated:Connect(stopPlacing)
end

function BuildController.Init()
	build()

	-- Computador: clicar no mundo coloca o item.
	UserInputService.InputBegan:Connect(function(input, processedByGui)
		if processedByGui or not placingItem then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			confirmPlacement()
		end
	end)
	-- Celular: tocar no chão escolhe o lugar; o botão Colocar confirma.
	UserInputService.TouchTapInWorld:Connect(function(position, processedByGui)
		if placingItem and not processedByGui then
			pointerPosition = position
		end
	end)
	-- Atualiza a lista quando o inventário muda.
	localPlayer.AttributeChanged:Connect(function(name)
		if string.sub(name, 1, 4) == "Inv_" and inventoryFrame.Visible and not placingItem then
			refreshInventory()
		end
	end)
	localPlayer.CharacterRemoving:Connect(stopPlacing)
end

return BuildController
