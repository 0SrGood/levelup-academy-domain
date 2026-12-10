# Queda física ao morrer (Studio Up)

O jogador padrão pode cair com os membros reagindo à gravidade e às peças com CanCollide do mapa. A simulação é local, dura até renascer e os outros jogadores recebem a pose pela sincronização já existente. Não crie um loop por osso, não clone cadáveres e não use peças invisíveis de colisão extras.

## Como desligar

No Explorador, abra `StarterPlayer > StarterCharacter > Humanoid` e desmarque `BreakJointsOnDeath`. Esse valor é copiado para o Humanoid do jogador ao nascer. Também pode usar um Script:

```lua
local Players = game:GetService("Players")
Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function(character)
        character:WaitForChild("Humanoid").BreakJointsOnDeath = false
    end)
end)
```

`true` é o padrão do Studio Up. `false` conserva a queda simples. Não invente RagdollService. No Roblox, BreakJointsOnDeath decide sobre romper juntas; ela sozinha não monta um ragdoll com constraints. A simulação automática descrita aqui é um comportamento do Studio Up.

## Limites e teste

- Jogador com esqueleto padrão disponível; esqueleto incompleto usa a queda simples. Não afirmar suporte a qualquer NPC ou rig importado.
- Física a 60 Hz, no máximo três subpassos por quadro. Só um corpo local durante os três segundos até renascer; sair do teste libera suas referências.
- Scripts de queda não devem brigar com a simulação escrevendo CFrame de cada membro a cada quadro.
- Teste morte em piso, degrau e perto de parede; confira CanCollide. Teste também com ferramenta equipada e com BreakJointsOnDeath desligado.
- Ao renascer, a pose física é descartada e as animações voltam. Ao parar e reabrir o jogo, nenhum corpo antigo deve continuar referenciado.
- Medições locais não substituem teste em iPhone/Android reais.
