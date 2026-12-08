# Salvar progresso com DataStoreService

O Studio Level Up tem `DataStoreService` de verdade. Os dados ficam guardados no servidor da Level Up, separados por jogo. Use para salvar moedas, fase alcançada (checkpoint), itens comprados e configurações de cada jogador.

## Quando funciona

- Só em **Script** (servidor). Em LocalScript dá erro; peça ao servidor com RemoteEvent/RemoteFunction.
- O jogo precisa estar **publicado** e com **Acesso à API ligado** (Arquivo → Configurações da experiência → Segurança).
- O jogador precisa estar com a **conta de jogador** conectada. Visitante (UserId -1) não salva na nuvem; no [Instant Play](instant-play.md) salva no aparelho.
- No Studio, quem criou o jogo pode testar em Jogar depois de publicar. Sem publicar, as chamadas dão erro com o motivo. Por isso, **toda chamada vai dentro de `pcall`** e o jogo continua sem salvar.

## O que existe

| Função | O que faz |
|---|---|
| `DataStoreService:GetDataStore(nome, escopo?)` | Abre um "cofre" pelo nome (1 a 50 letras). |
| `ds:GetAsync(chave)` | Lê o valor (ou `nil`). |
| `ds:SetAsync(chave, valor)` | Grava o valor. `nil` não é aceito: use `RemoveAsync`. |
| `ds:UpdateAsync(chave, function(antigo) return novo end)` | Lê e grava sem perder mudanças feitas ao mesmo tempo. Devolver `nil` cancela. |
| `ds:IncrementAsync(chave, n)` | Soma `n` a um número guardado. |
| `ds:RemoveAsync(chave)` | Apaga e devolve o valor antigo. |

Não existem aqui: `GetRequestBudgetForRequestType`, `ListKeysAsync`, versões (`ListVersionsAsync`), `MemoryStoreService` e `game:BindToClose`. Não use essas funções.

## Tabela global (placar de todos os jogadores)

`DataStoreService:GetOrderedDataStore(nome)` guarda **só números inteiros** e lê em ordem, como um placar global (os mais ricos, os que chegaram mais longe):

| Função | O que faz |
|---|---|
| `ods:SetAsync(chave, numero)` / `IncrementAsync` / `UpdateAsync` / `GetAsync` / `RemoveAsync` | Igual ao DataStore, mas o valor é sempre um número inteiro. |
| `ods:GetSortedAsync(crescente, tamanho, minimo?, maximo?)` | Devolve páginas em ordem (`false` = do maior para o menor). Tamanho de 1 a 100; lê até a posição 1000. |
| `paginas:GetCurrentPage()` | Lista de `{key = chave, value = numero}`. |
| `paginas.IsFinished` / `paginas:AdvanceToNextPageAsync()` | Se acabou / vai para a próxima página. |

A mesma página pedida de novo em 30 segundos volta guardada no aparelho. Atualize o placar no máximo a cada 60 segundos, nunca dentro de um laço rápido.

```lua
local Players = game:GetService("Players")
local placar = game:GetService("DataStoreService"):GetOrderedDataStore("MaisMoedas")
-- ao sair, grava as moedas de cada um (a chave é o UserId)
Players.PlayerRemoving:Connect(function(player)
	if player.UserId > 0 then pcall(function() placar:SetAsync(tostring(player.UserId), player.leaderstats.Moedas.Value) end) end
end)
-- a cada 60 s, lê os 10 primeiros
task.spawn(function()
	while true do
		local ok, paginas = pcall(function() return placar:GetSortedAsync(false, 10) end)
		if ok then
			for posicao, item in ipairs(paginas:GetCurrentPage()) do print(posicao, item.key, item.value) end
		end
		task.wait(60)
	end
end)
```

## Limites

- Chave: texto de 1 a 50 letras. Use `"jogador_" .. player.UserId`.
- Valor: texto, número, true/false ou tabela (chaves de texto ou lista 1, 2, 3…). Até 8192 caracteres depois de virar JSON. Nada de Instance, Vector3, Color3 ou CFrame: guarde números (`{x = p.X, y = p.Y, z = p.Z}`).
- Pedidos: até 40 por minuto e 3000 por dia por jogador. Nunca grave dentro de um laço ou a cada ponto ganho.

## Quando salvar

1. Carregar uma vez em `Players.PlayerAdded`.
2. Salvar em `Players.PlayerRemoving`. Quando quem hospeda a sala sai, o servidor ainda roda alguns segundos para isso.
3. Se quiser, salvar também a cada 60 segundos ou em momentos importantes (chegou num checkpoint novo). Grave só se o valor mudou.

## Receita: moedas e checkpoint no placar

```lua
-- Script em ServerScriptService
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local cofre = DataStoreService:GetDataStore("Progresso")

local salvos = {} -- último valor gravado de cada jogador

local function chave(player) return "jogador_" .. player.UserId end

local function dados(player)
	local ls = player:FindFirstChild("leaderstats")
	return { moedas = ls.Moedas.Value, fase = ls.Fase.Value }
end

local function salvar(player)
	if player.UserId <= 0 or not player:FindFirstChild("leaderstats") then return end
	local agora = dados(player)
	local antes = salvos[player]
	if antes and antes.moedas == agora.moedas and antes.fase == agora.fase then return end
	local ok, erro = pcall(function() cofre:SetAsync(chave(player), agora) end)
	if ok then salvos[player] = agora else warn("Não salvou: " .. tostring(erro)) end
end

Players.PlayerAdded:Connect(function(player)
	local ls = Instance.new("Folder") ls.Name = "leaderstats" ls.Parent = player
	local moedas = Instance.new("IntValue") moedas.Name = "Moedas" moedas.Parent = ls
	local fase = Instance.new("IntValue") fase.Name = "Fase" fase.Value = 1 fase.Parent = ls
	if player.UserId > 0 then
		local ok, guardado = pcall(function() return cofre:GetAsync(chave(player)) end)
		if ok and type(guardado) == "table" then
			moedas.Value = tonumber(guardado.moedas) or 0
			fase.Value = tonumber(guardado.fase) or 1
			salvos[player] = dados(player)
		elseif not ok then
			warn("Não carregou: " .. tostring(guardado))
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	salvar(player)
	salvos[player] = nil
end)

-- reserva: salva quem mudou a cada 60 s
task.spawn(function()
	while true do
		task.wait(60)
		for _, player in ipairs(Players:GetPlayers()) do salvar(player) end
	end
end)
```

## Checkpoint sem contar duas vezes

Ao tocar num checkpoint, só aumente a fase se ele for **o próximo**. Assim, tocar de novo no mesmo ou num anterior não muda nada:

```lua
checkpoint.Touched:Connect(function(parte)
	local player = Players:GetPlayerFromCharacter(parte.Parent)
	if not player then return end
	local fase = player.leaderstats.Fase
	local numero = checkpoint:GetAttribute("Numero")
	if numero == fase.Value + 1 then fase.Value = numero end
end)
```

## Ao entregar

Diga ao criador que, para salvar de verdade, ele precisa publicar o jogo e ligar o Acesso à API. Explique também que, sem conta de jogador, a partida funciona mas não salva. Não afirme que testou o salvamento se não testou em Jogar com o jogo publicado.
