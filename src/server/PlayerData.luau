-- PlayerData: carrega, guarda e salva os dados de cada jogador.
-- Outros sistemas pedem e alteram os dados só por aqui.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local PlayerData = {}

-- [player] = { Data = tabela, CanSave = boolean }
local profiles = {}

local store = nil
local storeOk, storeErr = pcall(function()
	store = DataStoreService:GetDataStore(Config.DATASTORE_NAME)
end)
if not storeOk then
	warn("[PlayerData] DataStore indisponível, o progresso não será salvo:", storeErr)
end

local function deepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for k, v in value do
		copy[k] = deepCopy(v)
	end
	return copy
end

-- Preenche campos que faltam (ex.: quando adicionamos um recurso novo ao jogo).
local function reconcile(data, template)
	for k, v in template do
		if data[k] == nil then
			data[k] = deepCopy(v)
		end
	end
end

local function keyFor(player)
	return "Player_" .. player.UserId
end

local function createLeaderstats(player, data)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	for _, resource in Config.RESOURCE_ORDER do
		local value = Instance.new("IntValue")
		value.Name = Config.RESOURCE_DISPLAY_NAMES[resource]
		value.Value = data[resource] or 0
		value.Parent = leaderstats
	end
	leaderstats.Parent = player
end

-- Carrega os dados. Devolve a tabela de dados, ou nil se o jogador saiu durante o carregamento.
function PlayerData.Load(player)
	local data = nil
	local loaded = false

	if store then
		for attempt = 1, 3 do
			local ok, result = pcall(function()
				return store:GetAsync(keyFor(player))
			end)
			if ok then
				data = result
				loaded = true
				break
			end
			warn(("[PlayerData] Falha ao carregar %s (tentativa %d): %s"):format(player.Name, attempt, tostring(result)))
			task.wait(attempt)
		end
	end

	if player.Parent == nil then
		return nil
	end

	if data == nil then
		data = deepCopy(Config.STARTING_DATA)
	end
	reconcile(data, Config.STARTING_DATA)

	-- Se não deu para carregar, não salvamos por cima dos dados verdadeiros.
	profiles[player] = { Data = data, CanSave = loaded }
	if not loaded then
		warn("[PlayerData] Dados de " .. player.Name .. " não carregaram. Esta sessão não será salva.")
	end

	createLeaderstats(player, data)
	for itemId, count in data.Inventory do
		player:SetAttribute("Inv_" .. itemId, count)
	end
	return data
end

function PlayerData.Get(player)
	local profile = profiles[player]
	return profile and profile.Data
end

-- Soma (ou subtrai, com número negativo) um recurso e atualiza o placar.
function PlayerData.AddResource(player, resource, amount)
	local data = PlayerData.Get(player)
	if not data or type(data[resource]) ~= "number" then
		return false
	end
	data[resource] += amount

	local leaderstats = player:FindFirstChild("leaderstats")
	local stat = leaderstats and leaderstats:FindFirstChild(Config.RESOURCE_DISPLAY_NAMES[resource])
	if stat then
		stat.Value = data[resource]
	end
	return true
end

-- Confere se o jogador tem todos os recursos de um custo, ex.: { Coins = 5, Wood = 2 }.
function PlayerData.CanAfford(player, cost)
	local data = PlayerData.Get(player)
	if not data then
		return false
	end
	for resource, amount in cost do
		if type(data[resource]) ~= "number" or data[resource] < amount then
			return false
		end
	end
	return true
end

-- Desconta um custo. Só chame depois de CanAfford.
function PlayerData.Spend(player, cost)
	for resource, amount in cost do
		PlayerData.AddResource(player, resource, -amount)
	end
end

-- Soma itens ao inventário e avisa o cliente pelo atributo "Inv_<item>".
function PlayerData.AddItem(player, itemId, amount)
	local data = PlayerData.Get(player)
	if not data then
		return 0
	end
	local count = math.max((data.Inventory[itemId] or 0) + amount, 0)
	data.Inventory[itemId] = count > 0 and count or nil
	player:SetAttribute("Inv_" .. itemId, count)
	return count
end

function PlayerData.Save(player)
	local profile = profiles[player]
	if not profile or not profile.CanSave or not store then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync(keyFor(player), profile.Data, { player.UserId })
	end)
	if not ok then
		warn("[PlayerData] Falha ao salvar " .. player.Name .. ": " .. tostring(err))
	end
end

-- Salva e esquece o jogador (chamar quando ele sai).
function PlayerData.Release(player)
	PlayerData.Save(player)
	profiles[player] = nil
end

function PlayerData.SaveAll()
	local pending = 0
	for player in profiles do
		pending += 1
		task.spawn(function()
			PlayerData.Save(player)
			pending -= 1
		end)
	end
	local started = os.clock()
	while pending > 0 and os.clock() - started < 25 do
		task.wait(0.1)
	end
end

function PlayerData.StartAutosave()
	task.spawn(function()
		while true do
			task.wait(Config.AUTOSAVE_INTERVAL)
			for _, player in Players:GetPlayers() do
				task.spawn(PlayerData.Save, player)
			end
		end
	end)
end

return PlayerData
