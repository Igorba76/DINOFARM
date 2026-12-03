-- Configurações compartilhadas entre servidor e cliente.
-- Mude os números aqui para ajustar o jogo sem mexer na lógica.
local Config = {}

Config.GAME_NAME = "DinoFarm"

-- Salvamento --------------------------------------------------------------
Config.DATASTORE_NAME = "DinoFarm_PlayerData_v1"
Config.AUTOSAVE_INTERVAL = 120 -- segundos entre salvamentos automáticos

-- Dados com que cada jogador novo começa.
Config.STARTING_DATA = {
	Coins = 50,
	Wood = 0,
	Stone = 0,
	Fiber = 0,
	ClearedObstacles = {}, -- ids dos obstáculos já limpos, ex.: { O3 = true }
	Inventory = { Nest = 1 }, -- itens comprados e ainda não colocados; todo jogador começa com 1 ninho
	Dinos = {}, -- dinossauros: { { Uid = "...", Species = "Triceratops", X = 0, Z = 0, LastCollect = os.time() } }
	Placed = {}, -- itens colocados: { { Uid = "...", Item = "WoodFence", X = 4, Z = -10, R = 90, Egg = nil } }
}

-- Nome mostrado no placar (canto superior direito) para cada recurso.
Config.RESOURCE_DISPLAY_NAMES = {
	Coins = "Moedas",
	Wood = "Madeira",
	Stone = "Pedra",
	Fiber = "Fibra",
}
Config.RESOURCE_ORDER = { "Coins", "Wood", "Stone", "Fiber" }

-- Terrenos -----------------------------------------------------------------
Config.PLOT_COUNT = 6 -- um terreno por jogador; deixe igual ao máximo de jogadores
Config.PLOT_COLUMNS = 3
Config.PLOT_SIZE = 160 -- largura e comprimento de cada terreno (studs)
Config.PLOT_GAP = 30 -- espaço entre terrenos
Config.PLOT_CLEAR_RADIUS = 22 -- área livre no centro (onde o jogador nasce)
Config.SHOP_EDGE_DISTANCE = 10 -- distância da lojinha até a borda do fundo do terreno
Config.SHOP_CLEAR_RADIUS = 18 -- área livre em volta da lojinha

-- Obstáculos ----------------------------------------------------------------
Config.OBSTACLE_COUNT = 30
Config.OBSTACLE_SEED = 2026 -- mesma semente = mesmas posições em todo terreno

-- Cada tipo de obstáculo: aparência provisória e recompensa ao limpar.
Config.OBSTACLE_TYPES = {
	Rock = {
		DisplayName = "Pedra",
		Resource = "Stone",
		Amount = 3,
		Coins = 2,
		HoldDuration = 1.5,
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(6, 6, 6),
		ModelHeight = 5, -- altura usada quando existe um modelo em ReplicatedStorage.Assets.Obstacles.Rock
		Color = Color3.fromRGB(125, 125, 130),
		Material = Enum.Material.Slate,
	},
	Bush = {
		DisplayName = "Arbusto",
		Resource = "Fiber",
		Amount = 2,
		Coins = 1,
		HoldDuration = 0.8,
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(5, 5, 5),
		ModelHeight = 5,
		Color = Color3.fromRGB(60, 140, 60),
		Material = Enum.Material.Grass,
	},
	Log = {
		DisplayName = "Tronco",
		Resource = "Wood",
		Amount = 3,
		Coins = 2,
		HoldDuration = 1.2,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(10, 3, 3),
		ModelHeight = 3,
		Color = Color3.fromRGB(110, 75, 45),
		Material = Enum.Material.Wood,
	},
}
Config.OBSTACLE_TYPE_ORDER = { "Rock", "Bush", "Log" }

-- Lojinha e construção -----------------------------------------------------
Config.BUILD_GRID = 2 -- os itens se encaixam numa grade deste tamanho (studs)
Config.MAX_PLACED_ITEMS = 300

-- Itens à venda. Cost usa os mesmos nomes de recurso de STARTING_DATA.
-- Para trocar a aparência, coloque um modelo com o mesmo nome do item em
-- ReplicatedStorage.Assets.Buildables (ex.: Buildables.WoodFence).
-- Kind: "Build" = item para colocar no terreno, "Nest" = ninho, "Egg" = ovo (vai no ninho).
Config.SHOP_ITEMS = {
	Nest = {
		Kind = "Nest",
		DisplayName = "Ninho",
		Description = "Choca um ovo por vez.",
		Cost = { Coins = 25, Wood = 4, Fiber = 4 },
	},
	WoodFence = {
		DisplayName = "Cerca de madeira",
		Kind = "Build",
		Description = "Um trecho de cerca de 8 studs.",
		Cost = { Coins = 5, Wood = 2 },
	},
	StoneWall = {
		DisplayName = "Muro de pedra",
		Kind = "Build",
		Description = "Mais resistente e bonito.",
		Cost = { Coins = 8, Stone = 3 },
	},
	Torch = {
		DisplayName = "Tocha",
		Kind = "Build",
		Description = "Ilumina a fazenda à noite.",
		Cost = { Coins = 10, Wood = 1, Fiber = 2 },
	},
}

-- Dinossauros -----------------------------------------------------------------
-- HatchSeconds: tempo no ninho. CoinsPerMinute: produção. O ovo de cada espécie
-- vira um item "Egg_<espécie>" na loja automaticamente (veja o fim do arquivo).
-- Para trocar a aparência, coloque um modelo em ReplicatedStorage.Assets.Dinosaurs.<espécie>.
Config.DINO_PRODUCTION_CAP_MINUTES = 120 -- a produção acumulada para depois disso
Config.DINO_WANDER_RADIUS = 18
Config.DINO_WALK_SPEED = 6

Config.SPECIES = {
	Triceratops = {
		DisplayName = "Tricerátops",
		Rarity = "Comum",
		EggCost = { Coins = 30 },
		HatchSeconds = 60,
		CoinsPerMinute = 2,
		Height = 5,
		Color = Color3.fromRGB(95, 140, 110),
		Biped = false,
	},
	Stegosaurus = {
		DisplayName = "Estegossauro",
		Rarity = "Comum",
		EggCost = { Coins = 40, Stone = 3 },
		HatchSeconds = 90,
		CoinsPerMinute = 3,
		Height = 6,
		Color = Color3.fromRGB(170, 120, 70),
		Biped = false,
	},
	Velociraptor = {
		DisplayName = "Velociraptor",
		Rarity = "Incomum",
		EggCost = { Coins = 80, Wood = 5 },
		HatchSeconds = 180,
		CoinsPerMinute = 5,
		Height = 4,
		Color = Color3.fromRGB(120, 110, 90),
		Biped = true,
	},
	Allosaurus = {
		DisplayName = "Alossauro",
		Rarity = "Incomum",
		EggCost = { Coins = 120, Stone = 8 },
		HatchSeconds = 240,
		CoinsPerMinute = 7,
		Height = 7,
		Color = Color3.fromRGB(150, 90, 60),
		Biped = true,
	},
	TRex = {
		DisplayName = "Tiranossauro Rex",
		Rarity = "Lendário",
		EggCost = { Coins = 400, Wood = 20, Stone = 20 },
		HatchSeconds = 600,
		CoinsPerMinute = 20,
		Height = 10,
		Color = Color3.fromRGB(110, 70, 55),
		Biped = true,
	},
}
Config.SPECIES_ORDER = { "Triceratops", "Stegosaurus", "Velociraptor", "Allosaurus", "TRex" }

Config.RARITY_COLORS = {
	["Comum"] = Color3.fromRGB(200, 200, 200),
	["Incomum"] = Color3.fromRGB(110, 200, 110),
	["Raro"] = Color3.fromRGB(90, 150, 255),
	["Épico"] = Color3.fromRGB(190, 110, 255),
	["Lendário"] = Color3.fromRGB(255, 190, 60),
}

-- Ordem dos itens na loja. Os ovos entram no começo, criados a partir de SPECIES.
Config.SHOP_ITEM_ORDER = { "Nest", "WoodFence", "StoneWall", "Torch" }
for index, species in Config.SPECIES_ORDER do
	local def = Config.SPECIES[species]
	local itemId = "Egg_" .. species
	Config.SHOP_ITEMS[itemId] = {
		Kind = "Egg",
		Species = species,
		DisplayName = "Ovo de " .. def.DisplayName,
		Description = ("%s · choca em %ds · %d moedas/min"):format(def.Rarity, def.HatchSeconds, def.CoinsPerMinute),
		Cost = def.EggCost,
	}
	table.insert(Config.SHOP_ITEM_ORDER, index, itemId)
end

return Config
