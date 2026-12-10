# Imagens nas peças, materiais personalizados e foto do jogador

Recursos do Studio Up que funcionam como no Roblox (06/12/2026).

## Decal (imagem numa face)

- Fica **dentro de uma peça** (Part, MeshPart, União). `Face` escolhe a face: Front, Back, Top, Bottom, Left, Right.
- Propriedades: `Texture` (rbxassetid://, link https ou imagem enviada), `Color3` (tinge a imagem), `Transparency`, `ZIndex` (qual decal fica na frente quando dois estão na mesma face).
- A imagem fica presa à face: anda, gira e muda de tamanho junto com a peça, e o que estiver na frente (personagem, paredes) esconde o decal.

```lua
local placa = Instance.new("Decal")
placa.Texture = "rbxassetid://123456"
placa.Face = Enum.NormalId.Front
placa.Parent = workspace.Parede
```

## Texture (imagem repetida numa face)

- É um Decal que se repete (`texture:IsA("Decal")` é `true`).
- `StudsPerTileU` e `StudsPerTileV`: tamanho de cada repetição em studs (padrão 2). `OffsetStudsU`/`OffsetStudsV` deslizam a imagem (bom para esteiras e água andando).

```lua
local piso = Instance.new("Texture")
piso.Texture = "rbxassetid://654321"
piso.Face = Enum.NormalId.Top
piso.StudsPerTileU, piso.StudsPerTileV = 4, 4
piso.Parent = workspace.Chao
game:GetService("RunService").Heartbeat:Connect(function(dt) piso.OffsetStudsU += dt * 2 end)
```

Custo: cada imagem é enviada à placa de vídeo uma vez só e dividida por todas as peças; decals iguais dividem o mesmo material. Uma peça com decal não entra no lote estático (desenho juntado), então prefira poucos decals grandes a centenas de pequenos.

## MaterialService e MaterialVariant (material personalizado)

- `MaterialVariant` mora **dentro do MaterialService**. `BaseMaterial` diz em qual material ele vale; `ColorMap` é a imagem de cor e `RoughnessMap` a de aspereza (canal verde); `StudsPerTile` é o tamanho da repetição.
- A peça usa o material com `Material = BaseMaterial` e `MaterialVariant = "Nome"`.
- `MaterialService.<Material>Name` (ex.: `WoodName = "Carvalho"`) troca o visual de **todas** as peças daquele material.
- Métodos: `MaterialService:GetMaterialVariant(Enum.Material.Wood, "Carvalho")`, `GetBaseMaterialOverride(material)` e `SetBaseMaterialOverride(material, nome)`.
- Limites reais: `NormalMap` e `MetalnessMap` são guardados e exportados para o Roblox, mas ainda não mudam o desenho no Studio Up. No gráfico Leve os materiais personalizados aparecem só com a cor da peça (para manter o jogo liso em aparelhos fracos).

```lua
local MS = game:GetService("MaterialService")
local carvalho = Instance.new("MaterialVariant")
carvalho.Name = "Carvalho"
carvalho.BaseMaterial = Enum.Material.Wood
carvalho.ColorMap = "rbxassetid://111"
carvalho.StudsPerTile = 6
carvalho.Parent = MS
workspace.Mesa.Material = Enum.Material.Wood
workspace.Mesa.MaterialVariant = "Carvalho"
```

## Players:GetUserThumbnailAsync (foto do avatar)

`Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType, Enum.ThumbnailSize)` devolve dois valores: o link da imagem e `isReady` (true quando a foto ficou pronta).

- `ThumbnailType`: `HeadShot` (rosto), `AvatarBust` (por enquanto igual ao HeadShot) ou `AvatarThumbnail` (corpo inteiro).
- `ThumbnailSize`: `Size48x48`, `Size60x60`, `Size100x100`, `Size150x150`, `Size180x180`, `Size352x352`, `Size420x420`.
- A foto é a do personagem do jogador **da Level Up** (o `UserId` é o número do jogador). Ela é desenhada no aparelho de quem pediu, uma vez por jogador/tamanho; nada novo fica guardado no servidor.
- Use dentro de um script (a função espera). Fora do jogo, sem internet ou com número inválido, devolve `""` e `false`: confira `isReady`.

```lua
local Players = game:GetService("Players")
Players.PlayerAdded:Connect(function(plr)
  local url, pronta = Players:GetUserThumbnailAsync(plr.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
  if pronta then
    -- ex.: uma ImageLabel no placar
    print(plr.Name, "tem foto")
  end
end)
```

## Verificação

Rode `node scripts/test-imagens-materiais.mjs`: confere as classes, os métodos, o arquivo .rbxlx e o desenho das imagens nas faces.
