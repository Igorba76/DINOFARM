-- Script do cliente: roda no computador de cada jogador que entra no jogo.
local PromptFilter = require(script.Parent.PromptFilter)
local ShopController = require(script.Parent.ShopController)
local BuildController = require(script.Parent.BuildController)
local EggController = require(script.Parent.EggController)

ShopController.Init()
BuildController.Init()
EggController.Init()
PromptFilter.Init() -- espera os terrenos existirem, por isso fica por último

print("DinoFarm: cliente iniciado!")
