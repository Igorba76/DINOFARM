-- ShopController: janela da lojinha.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.Parent.UI)

local ShopController = {}

local localPlayer = Players.LocalPlayer
local frame = nil
local statusLabel = nil

local function setStatus(text, color)
	statusLabel.Text = text
	statusLabel.TextColor3 = color or UI.COLORS.Muted
end

local function buy(itemId)
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BuyItem")
	local ok, success, result = pcall(function()
		return remote:InvokeServer(itemId)
	end)
	local item = Config.SHOP_ITEMS[itemId]
	if ok and success then
		local tip = item.Kind == "Egg" and "Coloque no ninho." or "Use o botão Construir."
		setStatus(("Comprou %s! Você tem %d. %s"):format(item.DisplayName, result, tip), UI.COLORS.Gold)
	else
		setStatus(ok and tostring(result) or "Erro de conexão. Tente de novo.", UI.COLORS.Danger)
	end
end

local function build()
	local gui = UI.ScreenGui("ShopGui")

	frame = Instance.new("Frame")
	frame.Name = "Shop"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.new(0, 420, 0, 360)
	frame.BackgroundColor3 = UI.COLORS.Panel
	frame.Visible = false
	frame.Parent = gui
	UI.Corner(frame, 14)

	local sizeLimit = Instance.new("UISizeConstraint")
	sizeLimit.MaxSize = Vector2.new(420, 360)
	sizeLimit.Parent = frame
	-- Em telas pequenas (celular), a janela encolhe.
	local scale = Instance.new("UIScale")
	scale.Parent = frame
	local function updateScale()
		local viewport = workspace.CurrentCamera.ViewportSize
		scale.Scale = math.min(1, (viewport.X - 20) / 420, (viewport.Y - 20) / 360)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
	updateScale()

	UI.Label(frame, {
		Text = "Lojinha",
		Font = Enum.Font.GothamBold,
		TextSize = 24,
		Position = UDim2.fromOffset(16, 10),
		Size = UDim2.new(1, -70, 0, 34),
	})

	local close = UI.Button(frame, "X", UI.COLORS.Danger, {
		Position = UDim2.new(1, -46, 0, 10),
		Size = UDim2.fromOffset(34, 34),
	})
	close.Activated:Connect(function()
		frame.Visible = false
	end)

	local list = Instance.new("ScrollingFrame")
	list.Position = UDim2.fromOffset(12, 54)
	list.Size = UDim2.new(1, -24, 1, -100)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.Parent = frame
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	for index, itemId in Config.SHOP_ITEM_ORDER do
		local item = Config.SHOP_ITEMS[itemId]
		local row = Instance.new("Frame")
		row.LayoutOrder = index
		row.Size = UDim2.new(1, -8, 0, 72)
		row.BackgroundColor3 = UI.COLORS.Row
		row.Parent = list
		UI.Corner(row, 10)

		UI.Label(row, {
			Text = item.DisplayName,
			Font = Enum.Font.GothamBold,
			TextSize = 17,
			Position = UDim2.fromOffset(12, 6),
			Size = UDim2.new(1, -130, 0, 22),
		})
		UI.Label(row, {
			Text = item.Description,
			TextSize = 13,
			TextColor3 = UI.COLORS.Muted,
			Position = UDim2.fromOffset(12, 28),
			Size = UDim2.new(1, -130, 0, 18),
		})
		UI.Label(row, {
			Text = UI.FormatCost(item.Cost, Config),
			TextSize = 13,
			TextColor3 = UI.COLORS.Gold,
			Position = UDim2.fromOffset(12, 48),
			Size = UDim2.new(1, -130, 0, 18),
		})
		local buyButton = UI.Button(row, "Comprar", UI.COLORS.Accent, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.fromOffset(100, 40),
		})
		buyButton.Activated:Connect(function()
			buy(itemId)
		end)
	end

	statusLabel = UI.Label(frame, {
		Text = "",
		TextSize = 14,
		Position = UDim2.new(0, 16, 1, -40),
		Size = UDim2.new(1, -32, 0, 30),
	})
end

function ShopController.Open()
	setStatus("Clique em Comprar. Os itens vão para o seu inventário.")
	frame.Visible = true
end

function ShopController.Close()
	frame.Visible = false
end

function ShopController.Init()
	build()
	ProximityPromptService.PromptTriggered:Connect(function(prompt, player)
		if player == localPlayer and prompt:GetAttribute("OpenShop") then
			ShopController.Open()
		end
	end)
	-- Fecha a loja se o jogador se afastar.
	task.spawn(function()
		while true do
			task.wait(0.5)
			if frame.Visible then
				local character = localPlayer.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				local plots = workspace:FindFirstChild("Plots")
				local near = false
				if root and plots then
					for _, plot in plots:GetChildren() do
						local promptPart = plot:FindFirstChild("ShopPrompt", true)
						if promptPart and (promptPart.Position - root.Position).Magnitude < 20 then
							near = true
						end
					end
				end
				if not near then
					frame.Visible = false
				end
			end
		end
	end)
end

return ShopController
