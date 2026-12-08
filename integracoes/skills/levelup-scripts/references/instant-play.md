# Instant Play: conta, modo On-line/Offline e cadastro dentro do jogo

O **Level Up Instant Play** abre o jogo por um link em outro site (`levelup.app.br/l/<código>`), sem instalar nada e sem cadastro obrigatório. O criador liga isso em **Configurações da experiência → Distribuição externa**.

A mesma partida pode acontecer de três jeitos:

| Quem joga | Modo | Onde o DataStore guarda |
|---|---|---|
| Pessoa com conta e internet | `Online` | Na nuvem da Level Up (como sempre) |
| Visitante (sem conta), com ou sem internet | `Offline` | Só neste aparelho (separado por jogo e por visitante) |
| Pessoa com conta, mas sem internet | `Offline` | Só neste aparelho, num espaço **separado** da conta |

O script **não precisa** de código diferente para cada modo: `GetAsync`, `SetAsync`, `UpdateAsync`, `IncrementAsync` e `RemoveAsync` funcionam igual nos dois. O que muda é onde o dado fica.

## Funções do jogador (`Player`)

| Função | Devolve | Quando é `true` |
|---|---|---|
| `player:IsAuthenticated()` | `boolean` | A pessoa entrou com uma conta de jogador da Level Up. |
| `player:IsGuest()` | `boolean` | É visitante (sem conta). Sempre o contrário de `IsAuthenticated()`. |
| `player:IsOnline()` | `boolean` | A partida está no modo On-line **e** a conta foi conferida pelo servidor. Não basta ter internet: visitante com internet continua `false`. |
| `player:GetPlayMode()` | `"Online"` ou `"Offline"` | O mesmo que `IsOnline()`, em texto. |

Eventos do jogador:

| Evento | Recebe | Quando dispara |
|---|---|---|
| `player.AuthenticationChanged` | `autenticado: boolean` | A pessoa criou a conta ou entrou nela no meio da partida. |
| `player.OnlineChanged` | `online: boolean` | Mudou entre On-line e Offline (por exemplo, a internet caiu e a pessoa escolheu "Continuar offline"). |
| `player.PlayModeChanged` | `modo: "Online"|"Offline"` | Junto com `OnlineChanged`, em texto. |

Os eventos só disparam quando o valor muda de verdade. Funcionam em Script e em LocalScript.

## AccountService (cadastro dentro do jogo)

```lua
local AccountService = game:GetService("AccountService")
```

| Função / evento | O que faz |
|---|---|
| `AccountService:IsRegistered(player)` | `true` se o jogador já tem conta (o mesmo que `player:IsAuthenticated()`). |
| `AccountService:PromptSignUp(player)` | Abre a janela da Level Up para criar a conta ou entrar. A janela é da Level Up, fora do alcance dos scripts: o script nunca vê senha nem dados da pessoa. |
| `AccountService.PromptSignUpFinished` | `(player, cadastrou: boolean)`: dispara quando a janela fecha. `true` = a pessoa entrou ou criou a conta, e a partida **já passou para o On-line**, sem recomeçar. |

Regras:

- Num **LocalScript**, `PromptSignUp` só abre para o próprio jogador (`Players.LocalPlayer`).
- Num **Script** (servidor), `PromptSignUp(player)` pede para o aparelho daquele jogador abrir a janela.
- Quem já tem conta não vê janela nenhuma: `PromptSignUpFinished` chega logo com `true`.
- Só funciona em jogos publicados. No teste do Studio a conta é simulada.

### Exemplo: botão "Salvar meu progresso na nuvem"

```lua
-- LocalScript dentro do botão
local Players = game:GetService("Players")
local AccountService = game:GetService("AccountService")
local player = Players.LocalPlayer
local botao = script.Parent

botao.Visible = player:IsGuest()

botao.Activated:Connect(function()
	AccountService:PromptSignUp(player)
end)

AccountService.PromptSignUpFinished:Connect(function(quem, cadastrou)
	if quem == player and cadastrou then
		botao.Visible = false
	end
end)
```

### Exemplo: avisar o modo da partida

```lua
-- Script no ServerScriptService
local Players = game:GetService("Players")

Players.PlayerAdded:Connect(function(player)
	local function avisar()
		if player:IsOnline() then
			print(player.Name .. " joga On-line: o progresso vai para a nuvem.")
		else
			print(player.Name .. " joga Offline: o progresso fica no aparelho.")
		end
	end
	avisar()
	player.PlayModeChanged:Connect(avisar)
end)
```

## DataStore nos dois modos

Continua valendo tudo de [DataStore](datastore.md). No modo Offline:

- O dado fica **só neste aparelho** (no navegador), separado por jogo, por perfil, por DataStore e por chave. Nunca vai para a nuvem sozinho.
- Os limites são os mesmos da nuvem (valor até 8192 caracteres, 2 MB por jogo). Se o aparelho ficar sem espaço, a chamada dá erro com a mensagem "O aparelho está sem espaço…".
- O que depende de outras pessoas ou do servidor **dá erro claro** no Offline: placar global (`GetOrderedDataStore`, `GetSortedAsync`) e compras de passe (`PromptGamePassPurchase`). `UserOwnsGamePassAsync` devolve `false` para o próprio jogador.

Por isso, continue usando `pcall` em toda chamada:

```lua
local ok, erro = pcall(function()
	placar:SetAsync(tostring(player.UserId), pontos)
end)
if not ok then
	warn("Placar só funciona On-line: " .. tostring(erro))
end
```

## Levar o progresso do visitante para a conta (migração)

Em **Distribuição externa**, o criador pode ligar "Levar o progresso offline para a conta" e escolher **quais DataStores** podem ser levados. Quando o visitante cria a conta dentro do jogo:

1. Antes de a partida virar On-line, o aparelho manda uma cópia só desses DataStores.
2. O servidor confere tudo e grava **só as chaves que a conta ainda não tem** (nunca sobrescreve).
3. Isso acontece **uma vez por conta e por jogo**. Repetir não duplica nada.
4. Nunca cria Lups nem passes: o dado do aparelho não é confiável, então dinheiro e compras ficam sempre no servidor.
5. Placares (`GetOrderedDataStore`) nunca são levados.

Depois do `PromptSignUpFinished` com `true`, um `GetAsync` já lê o que foi levado.

## O que não existe (de propósito)

- Não há como o script saber o e-mail, a idade ou o apelido verdadeiro da pessoa.
- Não há "servidor dedicado": no multijogador, um dos aparelhos faz o papel de servidor (o anfitrião). Por isso o multijogador do Instant Play só liga para quem está On-line com conta.
- O modo Offline não troca de volta para On-line sozinho no meio da partida. Na próxima vez que abrir com internet, a partida começa On-line.
