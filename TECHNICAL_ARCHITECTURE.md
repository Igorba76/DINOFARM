# Technical Architecture

> Arquitetura inicial proposta para Roblox Studio / Luau. A implementação será definida por etapas.

## Princípios

- Sistemas modulares, evitando um único script responsável por todo o jogo.
- Servidor autoritativo para ações que alteram dados e estado do mundo.
- Validação de permissões e parâmetros em todas as operações remotas.
- Salvamento seguro e tratamento de falhas.
- Interface adaptável a PC, celular e gamepad.

## Sistemas principais

- PlayerData
- PlotManager
- PermissionSystem
- CleaningSystem
- InventorySystem
- NestSystem / EggSystem
- DinosaurSystem
- FoodSystem
- EconomySystem
- BuildingSystem
- ShopSystem
- MultiplayerSystem
- MonetizationSystem

## Estrutura de pastas

O código é sincronizado com o Roblox Studio pelo [Rojo](https://rojo.space), configurado em `default.project.json`.

| Pasta no repositório | Onde aparece no Studio | Para quê |
| --- | --- | --- |
| `src/server` | ServerScriptService > Server | Scripts que rodam só no servidor |
| `src/client` | StarterPlayer > StarterPlayerScripts > Client | Scripts que rodam no computador do jogador |
| `src/shared` | ReplicatedStorage > Shared | Módulos usados pelos dois lados |

Nomes de arquivo: `.server.luau` vira Script, `.client.luau` vira LocalScript e `.luau` vira ModuleScript.

Modelos 3D, mapa e terreno ficam no arquivo do place no Studio, não no repositório.

## DataStore e persistência

## RemoteEvents e validação

## Segurança e prevenção de exploits

## Desempenho e testes
