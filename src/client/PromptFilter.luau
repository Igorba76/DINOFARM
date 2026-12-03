-- PromptFilter: esconde os botões (Limpar, Guardar, Abrir loja) dos terrenos
-- que não são seus. O servidor já bloqueia; isto só deixa a tela mais limpa.
local Players = game:GetService("Players")

local PromptFilter = {}

local localPlayer = Players.LocalPlayer

local function getPlot(instance)
	local plots = workspace:FindFirstChild("Plots")
	local current = instance
	while current and current.Parent ~= plots do
		current = current.Parent
	end
	return current
end

local function updatePrompt(prompt)
	local plot = getPlot(prompt)
	if plot then
		prompt.Enabled = plot:GetAttribute("OwnerUserId") == localPlayer.UserId
	end
end

local function watchPlot(plot)
	local function refresh()
		for _, descendant in plot:GetDescendants() do
			if descendant:IsA("ProximityPrompt") then
				updatePrompt(descendant)
			end
		end
	end
	plot:GetAttributeChangedSignal("OwnerUserId"):Connect(refresh)
	plot.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("ProximityPrompt") then
			updatePrompt(descendant)
		end
	end)
	refresh()
end

function PromptFilter.Init()
	local plots = workspace:WaitForChild("Plots")
	for _, plot in plots:GetChildren() do
		watchPlot(plot)
	end
	plots.ChildAdded:Connect(watchPlot)
end

-- Devolve o terreno do jogador local (ou nil).
function PromptFilter.GetMyPlot()
	local plots = workspace:FindFirstChild("Plots")
	if not plots then
		return nil
	end
	for _, plot in plots:GetChildren() do
		if plot:GetAttribute("OwnerUserId") == localPlayer.UserId then
			return plot
		end
	end
	return nil
end

return PromptFilter
