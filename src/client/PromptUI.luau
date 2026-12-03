-- PromptUI: botões de interação (E, F, G...) pequenos e empilhados.
-- Substitui o visual padrão do Roblox, que é grande e deixa botões do mesmo
-- objeto um em cima do outro. Também esconde os textos de informação
-- (nome do dino, contador do ninho) quando o jogador chega bem perto.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local UI = require(script.Parent.UI)

local PromptUI = {}

local localPlayer = Players.LocalPlayer
local INFO_HIDE_DISTANCE = 12

-- [parte] = { Billboard, Rows = { [prompt] = row } }
local boards = {}

local GAMEPAD_NAMES = {
	ButtonA = "A",
	ButtonB = "B",
	ButtonX = "X",
	ButtonY = "Y",
}

local function keyText(prompt, inputType)
	if inputType == Enum.ProximityPromptInputType.Touch then
		return "Toque"
	elseif inputType == Enum.ProximityPromptInputType.Gamepad then
		local name = prompt.GamepadKeyCode.Name
		return GAMEPAD_NAMES[name] or name
	end
	return prompt.KeyboardKeyCode.Name
end

local function getBoard(part)
	local board = boards[part]
	if board then
		return board
	end
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "PromptBoard"
	billboard.Adornee = part
	billboard.AlwaysOnTop = true
	billboard.Size = UDim2.fromOffset(150, 80)
	billboard.SizeOffset = Vector2.new(0.75, 0) -- ao lado do objeto, não na frente
	billboard.LightInfluence = 0
	billboard.ResetOnSpawn = false
	billboard.Parent = localPlayer:WaitForChild("PlayerGui")
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = billboard
	board = { Billboard = billboard, Rows = {} }
	boards[part] = board
	return board
end

local function removeRow(prompt)
	for part, board in boards do
		local row = board.Rows[prompt]
		if row then
			row.Frame:Destroy()
			for _, connection in row.Connections do
				connection:Disconnect()
			end
			board.Rows[prompt] = nil
			if next(board.Rows) == nil then
				board.Billboard:Destroy()
				boards[part] = nil
			end
		end
	end
end

local function addRow(prompt, inputType)
	local part = prompt.Parent
	if not part or not part:IsA("BasePart") then
		return
	end
	removeRow(prompt)
	local board = getBoard(part)

	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 0, 26)
	frame.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
	frame.BackgroundTransparency = 0.25
	frame.LayoutOrder = prompt.KeyboardKeyCode.Value
	frame.Parent = board.Billboard
	UI.Corner(frame, 6)

	local key = Instance.new("TextLabel")
	key.Size = UDim2.fromOffset(inputType == Enum.ProximityPromptInputType.Touch and 40 or 22, 20)
	key.Position = UDim2.fromOffset(3, 3)
	key.BackgroundColor3 = Color3.fromRGB(240, 240, 240)
	key.TextColor3 = Color3.fromRGB(20, 22, 28)
	key.Font = Enum.Font.GothamBold
	key.TextSize = 12
	key.Text = keyText(prompt, inputType)
	key.Parent = frame
	UI.Corner(key, 4)

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(key.Size.X.Offset + 8, 0)
	label.Size = UDim2.new(1, -(key.Size.X.Offset + 10), 1, 0)
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 13
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Text = prompt.ActionText
	label.Parent = frame

	-- Barra que enche enquanto o botão está sendo segurado.
	local bar = Instance.new("Frame")
	bar.BorderSizePixel = 0
	bar.BackgroundColor3 = UI.COLORS.Gold
	bar.AnchorPoint = Vector2.new(0, 1)
	bar.Position = UDim2.fromScale(0, 1)
	bar.Size = UDim2.new(0, 0, 0, 3)
	bar.Parent = frame

	local connections = {}
	local tween = nil
	table.insert(connections, prompt:GetPropertyChangedSignal("ActionText"):Connect(function()
		label.Text = prompt.ActionText
	end))
	table.insert(connections, prompt.PromptButtonHoldBegan:Connect(function()
		bar.Size = UDim2.new(0, 0, 0, 3)
		tween = TweenService:Create(bar, TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear), {
			Size = UDim2.new(1, 0, 0, 3),
		})
		tween:Play()
	end))
	table.insert(connections, prompt.PromptButtonHoldEnded:Connect(function()
		if tween then
			tween:Cancel()
		end
		bar.Size = UDim2.new(0, 0, 0, 3)
	end))

	-- No celular, tocar na linha aciona o botão.
	if inputType == Enum.ProximityPromptInputType.Touch then
		local button = Instance.new("TextButton")
		button.BackgroundTransparency = 1
		button.Text = ""
		button.Size = UDim2.fromScale(1, 1)
		button.Parent = frame
		table.insert(connections, button.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				prompt:InputHoldBegin()
			end
		end))
		table.insert(connections, button.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				prompt:InputHoldEnd()
			end
		end))
		board.Billboard.Active = true
	end

	board.Rows[prompt] = { Frame = frame, Connections = connections }
end

local function useCustomStyle(instance)
	if instance:IsA("ProximityPrompt") then
		instance.Style = Enum.ProximityPromptStyle.Custom
	end
end

-- Esconde os textos de informação (InfoLabel) quando o jogador está perto.
local function updateInfoLabels()
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local plots = workspace:FindFirstChild("Plots")
	if not root or not plots then
		return
	end
	for _, billboard in plots:GetDescendants() do
		if billboard:IsA("BillboardGui") and billboard.Name == "InfoLabel" then
			local adornee = billboard.Adornee or billboard.Parent
			if adornee and adornee:IsA("BasePart") then
				billboard.Enabled = (adornee.Position - root.Position).Magnitude > INFO_HIDE_DISTANCE
			elseif adornee and adornee:IsA("Model") then
				billboard.Enabled = (adornee:GetPivot().Position - root.Position).Magnitude > INFO_HIDE_DISTANCE
			end
		end
	end
end

function PromptUI.Init()
	for _, descendant in workspace:GetDescendants() do
		useCustomStyle(descendant)
	end
	workspace.DescendantAdded:Connect(useCustomStyle)

	ProximityPromptService.PromptShown:Connect(function(prompt, inputType)
		if prompt.Style == Enum.ProximityPromptStyle.Custom then
			addRow(prompt, inputType)
		end
	end)
	ProximityPromptService.PromptHidden:Connect(removeRow)

	local elapsed = 0
	RunService.Heartbeat:Connect(function(deltaTime)
		elapsed += deltaTime
		if elapsed >= 0.25 then
			elapsed = 0
			updateInfoLabels()
		end
	end)
end

return PromptUI
