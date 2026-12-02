# Art Guidelines

> Direção visual inicial: estilo Roblox estilizado, bem acabado e otimizado, sem buscar realismo excessivo ou efeitos exagerados.

## Direção visual

## Modelagem dos dinossauros

## Ovos e ninhos

Ovos com formato oval natural, pequenas variações por espécie e padrões próprios. Rachaduras discretas podem aparecer conforme a incubação se aproxima do fim. Ninhos padronizados de galhos e palha.

## Rigging e animações

## Materiais e texturas

## Escala, colisões e otimização

## Organização dos assets

## Como colocar modelos no jogo

O código procura modelos em `ReplicatedStorage > Assets` dentro do Studio. Se não achar, usa um modelo provisório feito de blocos.

| Pasta no Studio | O que trocar | Observação |
| --- | --- | --- |
| `Assets > Obstacles > Rock` | Pedras | Pode ser uma pasta com vários modelos; cada obstáculo escolhe um. |
| `Assets > Obstacles > Bush` | Arbustos | Idem. |
| `Assets > Obstacles > Log` | Troncos | Idem. |
| `Assets > Buildables > WoodFence`, `StoneWall`, `Torch` | Itens da lojinha | O nome precisa ser igual ao id do item em `Config.SHOP_ITEMS`. |
| `Assets > Buildables > ShopStall` | Barraca da lojinha | |

- Os obstáculos são redimensionados para a altura `ModelHeight` definida em `Config.luau`.
- Scripts dentro de modelos importados são apagados quando o jogo começa, por segurança.
- O Rojo não mexe na pasta `Assets`. Ela fica salva no arquivo do place, então salve o place depois de adicionar modelos.
