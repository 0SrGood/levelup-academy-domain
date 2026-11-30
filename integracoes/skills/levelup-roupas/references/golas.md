# Gola: recorte real, não uma elipse sobre o peito

Leia junto com mapa-template.md. Coordenadas em pixels no PNG 585 x 559; números decimais com ponto. A face de cima é torso.up (231,8,128,64); a frente é torso.front (231,74,128,128). O centro horizontal da frente é x=295. O centro das costas é x=491: não reutilize x=295 nas costas.

## Por que a gola fica errada

Uma elipse fechada inteiramente dentro do peito vira uma mancha ou um buraco isolado. Um arco no topo do tronco não continua automaticamente na frente. O intervalo y=72..74 do molde não aparece no corpo. Não desenhe um círculo único atravessando esse vão esperando que duas faces tenham a mesma perspectiva.

A borracha (`erase:true`) usa destination-out SOMENTE na camada atual. Recorte DEPOIS do tecido, na MESMA camada que o tecido. Se sombra, imagem ou textura de outra camada cobrir o pescoço, recorte essa camada também. Alfa zero com source-over não apaga; pintar bege também não é um recorte (a pele de BodyColors pode ter outra cor).

## Receita inicial: camiseta de gola redonda discreta

É um ponto de partida para o rig padrão, não uma garantia de encaixe em qualquer corpo personalizado. Pinte todas as faces do torso na camada Base. Na mesma camada, por último, acrescente:

```json
[
 {"type":"ellipse","x":273,"y":24,"w":44,"h":32,"color":"#000000","erase":true},
 {"type":"ellipse","x":273,"y":65,"w":44,"h":20,"color":"#000000","erase":true},
 {"type":"ellipse","x":469,"y":66,"w":44,"h":12,"color":"#000000","erase":true}
]
```

Primeiro recorte: abertura vista de cima. Segundo: decote aberto na BORDA SUPERIOR da frente (a parte acima de y=74 fica fora dessa face). Terceiro: abertura rasa das costas, aberta na borda y=74. O topo não precisa ter um recorte enorme até os ombros: o pescoço ocupa o centro e o restante é tecido. A cabeça e o pescoço reais escondem parte dessa abertura na prévia.

Para uma borda de ribana fina na frente, acrescente na mesma camada, ANTES do segundo recorte, uma elipse da cor da ribana em x=270,y=63,w=50,h=25. O recorte menor apaga o centro e deixa uma borda de cerca de 3 px. Nas costas, use a mesma técnica, com abertura menos profunda. Não use stroke fechado com espessura de 10–20 px: parece uma argola grossa.

Para gola V: um polígono de recorte com pontos [[275,73],[295,94],[315,73]], na mesma camada Base. Abertura frontal, nunca um triângulo isolado abaixo do pescoço. Faça as duas linhas da ribana acompanharem os lados do V; não feche uma linha horizontal atravessando a abertura.

## Critérios de revisão antes de responder

- Frente: o decote encosta no topo do peito, fica centralizado e não desce à barriga.
- Topo: abertura central sob o pescoço; ombros cobertos, sem arco gigante atravessando a face inteira.
- Costas: abertura rasa, central em x=491, sem uma segunda gola no peito.
- Transparência: recortes estão na camada do tecido; nenhuma camada posterior volta a preencher a abertura.
- Giro 3D no R15 e R6: conferir de frente, cima e costas. Ajuste a receita para o corpo real exportado; não declare que testou sem ver a prévia.
- Dryfit: textura sutil no tecido, não na pele; não tente corrigir um recorte errado com sombras ou linhas decorativas.
