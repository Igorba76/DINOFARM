-- UI: pequenas funções para criar botões e textos com o mesmo visual.
local UI = {}

UI.COLORS = {
	Panel = Color3.fromRGB(35, 40, 50),
	Row = Color3.fromRGB(50, 57, 70),
	Text = Color3.fromRGB(240, 240, 240),
	Muted = Color3.fromRGB(170, 178, 190),
	Accent = Color3.fromRGB(90, 170, 80),
	Danger = Color3.fromRGB(190, 70, 60),
	Gold = Color3.fromRGB(255, 220, 110),
}

function UI.Corner(parent, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or 10)
	corner.Parent = parent
	return corner
end

function UI.Label(parent, props)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Gotham
	label.TextColor3 = UI.COLORS.Text
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextWrapped = true
	for key, value in props do
		label[key] = value
	end
	label.Parent = parent
	return label
end

function UI.Button(parent, text, color, props)
	local button = Instance.new("TextButton")
	button.Text = text
	button.Font = Enum.Font.GothamBold
	button.TextSize = 16
	button.TextColor3 = Color3.new(1, 1, 1)
	button.BackgroundColor3 = color or UI.COLORS.Accent
	button.AutoButtonColor = true
	for key, value in props or {} do
		button[key] = value
	end
	UI.Corner(button, 8)
	button.Parent = parent
	return button
end

function UI.ScreenGui(name)
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	return gui
end

-- Texto do custo, ex.: "5 Moedas · 2 Madeira".
function UI.FormatCost(cost, config)
	local parts = {}
	for _, resource in config.RESOURCE_ORDER do
		if cost[resource] then
			table.insert(parts, cost[resource] .. " " .. config.RESOURCE_DISPLAY_NAMES[resource])
		end
	end
	return table.concat(parts, " · ")
end

return UI
