# Placas e imagens no mundo

SurfaceGui em uma peça recebe iluminação com `LightInfluence=1` (padrão do Studio Up). Use esse valor para placas de escola, cartazes, pinturas e textos que devem escurecer junto com a parede. Decal e Texture também recebem iluminação. Não tente corrigir uma sala escura aumentando a emissão de todas as placas: ajuste as luzes do ambiente.

- `LightInfluence`: número de 0 a 1. Em 1, a cor depende das luzes e sombras. Em 0, a imagem permanece luminosa. Valores intermediários misturam as duas parcelas.
- `Brightness`: número de 0 a 1000, padrão 1. Multiplica somente a parcela luminosa. Não tem efeito com LightInfluence=1.
- `AlwaysOnTop=true`: desenha por cima da cena, sem iluminação, e ignora Brightness. Reserve para indicações que realmente precisam aparecer sobre outros objetos.
- ScreenGui é interface da tela e não escurece junto com o mundo.

Exemplo para uma SurfaceGui já existente numa placa:

```lua
local gui = workspace.Placa.SurfaceGui
gui.AlwaysOnTop = false
gui.LightInfluence = 1
gui.Brightness = 1
```

Para um painel intencionalmente luminoso, use LightInfluence=0 e comece com Brightness=1. Evite intensidades altas sem necessidade.

Teste em Jogar: confira a placa de dia e num interior escuro, acenda uma luz próxima, passe para a qualidade Leve e volte. A imagem deve permanecer alinhada na mesma face. Não recrie a textura nem use um laço por placa para acompanhar as luzes: o renderizador já faz isso. Preserve valores intencionalmente luminosos de objetos existentes.

Referência de propriedades: https://create.roblox.com/docs/reference/engine/classes/SurfaceGui
