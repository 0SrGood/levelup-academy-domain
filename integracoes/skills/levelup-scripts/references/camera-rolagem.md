# Câmera e painéis com rolagem

Nos fluxos MCP e gratuito, consultar propertyDefinitions reais. Camera já existe em Workspace: atualizar seu ID, não criar outra. No painel, CFrame e Focus têm Position e Orientation (graus). Focus é o alvo de foco; não substitui CFrame para posicionar/girar. CameraSubject aceita Part ou Humanoid. CameraType Custom segue o personagem/alvo; Scriptable usa CFrame e permite TweenService; Fixed mantém a pose configurada.

```lua
-- LocalScript em StarterPlayerScripts
local camera = workspace.CurrentCamera
camera.CameraType = Enum.CameraType.Scriptable
camera.CFrame = CFrame.lookAt(Vector3.new(0, 8, 16), Vector3.new(0, 3, 0))
camera.Focus = CFrame.new(0, 3, 0)
camera.FieldOfView = 60
-- Ao encerrar a cena: camera.CameraType = Enum.CameraType.Custom
```

FieldOfView vai de 1 a 120 graus. FieldOfViewMode Vertical/Diagonal/MaxAxis determina o eixo preservado ao redimensionar. ViewportSize/NearPlaneZ são somente leitura. Este motor não implementa VR nem projeção ortográfica; não inventar dropdowns/API para esses modos. WorldToViewportPoint e ViewportPointToRay usam a câmera do cliente. Script servidor não controla a tela individual: usar LocalScript. Cada jogador recebe sua câmera.

ScrollingFrame herda posição/tamanho/aparência de Frame. CanvasSize é UDim2 [xScale,xOffset,yScale,yOffset]; CanvasPosition é Vector2 em pixels. AutomaticCanvasSize None/X/Y/XY amplia o conteúdo. No eixo automático, preferir filhos e espaçamento em Offset para não criar dependência circular entre tamanho do canvas e porcentagem do filho. UIListLayout vertical/horizontal ordena os filhos. A barra é nativa, sem imagens Top/Mid/Bottom customizadas; métodos de velocidade/insets não estão implementados.

```lua
local screen = Instance.new("ScreenGui")
screen.Parent = game.Players.LocalPlayer.PlayerGui
local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(0, 260, 0, 300)
list.CanvasSize = UDim2.new(0, 0, 0, 0)
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.ScrollingDirection = Enum.ScrollingDirection.Y
list.ScrollBarThickness = 6
list.Parent = screen
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 8)
layout.Parent = list
for n = 1, 12 do
 local button = Instance.new("TextButton")
 button.Size = UDim2.new(1, -12, 0, 48)
 button.Text = "Opção " .. n
 button.LayoutOrder = n
 button.Parent = list
end
list.CanvasPosition = Vector2.new(0, 80)
```

Frames, textos e imagens decorativos deixam passar gestos de câmera no jogo. Botões mantêm seus cliques; ScrollingFrame recebe a rolagem em seu retângulo. Visible=false não captura toques. Não criar um botão invisível de tela inteira para servir de fundo. Validar no toque, mouse e após renascimento; não prometer teste físico em iOS com emulação.

Referências: [Camera](https://create.roblox.com/docs/reference/engine/classes/Camera), [ScrollingFrame](https://create.roblox.com/docs/reference/engine/classes/ScrollingFrame), [guia de painéis](https://create.roblox.com/docs/ui/scrolling-frames).
