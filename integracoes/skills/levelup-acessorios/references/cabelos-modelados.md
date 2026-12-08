# Cabelo com massa conectada e mechas contínuas

Leia integralmente nos fluxos gratuito, enxuto e MCP. A receita anterior de elipsoides em sequência foi retirada: repetida na cabeça inteira, produzia gotas, folhas ou grãos separados. Não usar essa técnica para simular mechas lisas. Não usar round_part.

## O que faz a forma parecer cabelo

Uma massa capilar cobre o crânio, com raízes conectadas e direção de crescimento. As mechas são faixas de volume contínuo: largas na raiz, curvas no corpo, afiladas só na terminação. Elas se sobrepõem, não deixam a pele aparecer entre raízes, e só se separam deliberadamente na franja, têmporas e pontas. Uma calota lisa com objetos colados também não resolve: nuca e laterais precisam ter fluxo e borda irregular.

Reprovar: pele vazando pelo topo; cápsulas/ovais repetidos; fios grossos pendurados como folhas; mechas com raiz e ponta igualmente arredondadas; placas retangulares; riscos desenhados sobre um capacete. Uma boa textura não conserta uma silhueta errada.

## Receita executável: hair_style

O contexto atual oferece a operação real `hair_style`. Ela mede a superfície da Head real (a malha R15 padrão, ou a MeshData da própria cabeça) e faz cada mecha caminhar sobre essa pele, com folga em camadas: as de cima passam por fora das de baixo. Por isso o cabelo veste a cabeça em vez de virar capacete. A franja para antes dos olhos e o cabelo longo cai na frente ou atrás dos ombros. A operação acompanha sua orientação, gera MeshParts com geometria contínua, cria as soldas no Handle existente e agrupa as seções num Model editável. Não cria scripts de geração futura nem exige Blender, API paga ou malha inventada no JSON.

1. Leia currentAccessory.hairHead (ou Head real do rig), accessoryId, Handle e HairAttachment. Acessório deve ser Hair. A cabeça é referência protegida; não mudar suas dimensões, posição ou roupa. O Handle permanece filho direto da Accessory.
2. Escolha um estilo: `messy` (curto bagunçado, com redemoinho no topo, franja desfiada e fios soltos), `spiky` (espetado, com pontas largas saindo da cabeça em camadas), `side-swept` (risca do lado e franja varrida na diagonal), `curtain` (risca no meio e franja que emoldura o rosto) ou `long` (risca no meio, liso até o peito, caindo na frente e atrás dos ombros). São cinco bases construídas e verificadas, não uma promessa de gerar qualquer penteado com um nome inventado. Adapte acabamento e distribuição usando as seções editáveis. Escolha pela referência: bagunçado/wolf cut/emo → messy; anime espetado → spiky; franja de lado → side-swept; repartido curto → curtain; comprido → long. Não converter um pedido de cabelo afro/cacheado/trançado em uma dessas bases sem explicar a diferença; os demais estilos exigem modelagem específica e revisão visual.
3. Se estiver corrigindo cabelo antigo, identifique no state os volumes realmente substituídos. Use delete nesses IDs ou no Model antigo. Preserve Handle, Attachment, rig, peças fora do pedido e alterações recentes do aluno. Não deletar a Accessory inteira. hair_style acrescenta o grupo novo; não remove silenciosamente partes antigas.
4. Use os IDs atuais, não nomes/IDs de exemplo. `parent` é a Accessory existente; `head` é o ID da Head real. `ref` é um apelido novo para o Model gerado. Cor é RGB [0..255]. Vetores de JSON usam ponto decimal. A geometria é posicionada e escalada a partir do corpo real, sem assumir que R6 e R15 têm a mesma cabeça.
5. A operação cria a base do couro cabeludo (mais escura, preenche os vãos), franja, laterais, nuca e, conforme o estilo, fios do topo. Cada região vem em até três tons da mesma cor (normal, sombra e brilho), o que separa visualmente uma mecha da outra: de 11 a 16 seções de MeshPart e no máximo 9.500 triângulos, além do Handle existente. Não acrescentar dezenas de esferas sobre essa base. As seções podem ser selecionadas, movidas, giradas, escaladas e recoloridas; MeshParts não entram em CSG. Para alterar sua topologia, substituir a seção ou regenerar o grupo com contexto atual. Não afirmar que os vértices ficam editáveis pelo painel de Parts.
6. Finalize com accessory_texture depois da modelagem. Isso prepara a malha e o PNG na aplicação; o catálogo ainda exige a revisão/publicação do aluno. Uma cor base homogênea, luz suave e sombra discreta nos sulcos mantêm a leitura. Não desenhar círculos/pontos pretos para fingir fios. Riscos finos seguem o sentido das mechas; não são necessários vários cilindros por fio.

Exemplo de commands (use o envelope, versão e baseFingerprint fornecidos no contexto). Substitua ACESSORIO_REAL e HEAD_REAL pelos IDs reais antes de responder. Havendo partes antigas, seus deletes devem vir antes destes comandos:

```json
[
 {"op":"hair_style","ref":"cabeloNovo","parent":"ACESSORIO_REAL","head":"HEAD_REAL","style":"side-swept","color":[138,83,41],"name":"Cabelo lateral em mechas"},
 {"op":"accessory_texture","style":"gradiente","size":256}
]
```

Para outro estilo, troque somente style (messy, spiky, side-swept, curtain ou long). Não combine duas bases completas nem repita hair_style para criar cada fio. O resultado já contém as seções e soldas. Para mover o conjunto, selecionar seu Model; não reorientar todas as peças como se estivessem no mesmo centro.

## Revisão obrigatória

- Frente: testa/olhos legíveis, direção ou risca reconhecível; raízes não parecem grãos separados.
- Perfil: cabelo acompanha o crânio; sem pele vazando pelo topo, pontas soltas flutuando ou cortes quadrados enormes.
- Costas: fluxo até a nuca e terminação em camadas, sem uma calota uniforme escondendo mechas internas.
- Três quartos: raízes sobrepostas e pontas afiladas. Avaliar primeiro sem textura; só preparar o PNG depois que a forma fizer sentido.
- Encaixe: orbitar 360°, vestir e mover a cabeça. Dimensões de peça >=0.05. Peças finais sem Anchored/colisão e ligadas ao Handle.
- Limites: 24 peças finais e 10.000 triângulos no acessório, conforme o contexto. A base ocupa parte desse orçamento; medir alterações e conferir a silhueta após simplificação. Não prometer FPS ou equivalência a uma malha de artista sem medição.
- MCP: observar o resultado em três vistas e corrigir. Gratuito: entregar a operação real e instruir a conferência antes do catálogo. Não dizer que uma IA viu o modelo só porque seu JSON validou.

## Referências visuais e o que estudar

Consulta em 28/11/2026. Links são referências de linguagem visual, não autorização para copiar malhas, texturas ou prometer popularidade atual. O catálogo não forneceu vendas verificáveis nesta consulta; não inventar ranking de “mais vendidos”.

- [Beautiful Hair for Beautiful People](https://www.roblox.com/catalog/16630147/Beautiful-Hair-for-Beautiful-People): cabelo clássico de pontas; estudar a distribuição radial e a franja com direções distintas.
- [Brown Messy Anime Hair](https://www.roblox.com/catalog/6564201367/Brown-Messy-Anime-Hair): franja lateral e massas grandes que se afilam; não placas retangulares sobre uma tigela.
- [Black Layered Wolf Cut](https://www.roblox.com/catalog/13131021818/Black-Layered-Wolf-Cut): repartição, camadas e pontas quebradas nas laterais/nuca.
- [White Layered Wolf Cut](https://www.roblox.com/catalog/13131213425/White-Layered-Wolf-Cut): ler espaços entre mechas mesmo sem contraste de cor.
- [Mermaid Wolfcut Messy Layered Hair Black](https://www.roblox.com/catalog/14314063446/Mermaid-Wolfcut-Messy-Layered-Hair-Black): comparar a franja curta com as mechas longas que enquadram o rosto.
- [Black Curly Afro](https://www.roblox.com/catalog/16052493267/Black-Curly-Afro): volume externo irregular em grupos de cachos; evitar uma esfera lisa ou dezenas de bolinhas idênticas.
- [Criação de acessórios — documentação](https://create.roblox.com/docs/art/accessories/creating): conferir proporção/encaixe. APIs de Blender não são comandos disponíveis neste editor.

