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
Config.PLOT_SIZE = 100 -- largura e comprimento de cada terreno (studs)
Config.PLOT_GAP = 30 -- espaço entre terrenos
Config.PLOT_CLEAR_RADIUS = 18 -- área livre no centro (onde o jogador nasce)

-- Obstáculos ----------------------------------------------------------------
Config.OBSTACLE_COUNT = 18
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
		Color = Color3.fromRGB(110, 75, 45),
		Material = Enum.Material.Wood,
	},
}
Config.OBSTACLE_TYPE_ORDER = { "Rock", "Bush", "Log" }

return Config
