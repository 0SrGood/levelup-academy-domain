---
name: levelup-acessorios-otimizacao
description: Modelar acessórios do Studio Up com boa forma e bom desempenho. A engine otimiza os triângulos sozinha; aqui ficam as regras de peças, peças arredondadas, partes escondidas, escala e textura.
---

# Acessórios: forma boa sem se preocupar com triângulos

Use sempre que modelar, corrigir ou revisar um acessório (chapéu, cabelo, óculos, colar, mochila, asas...). Leia junto levelup-acessorios e levelup-acessorios-textura.

## Quem otimiza é a engine

Ao preparar a textura (operação `accessory_texture` ou Textura → Preparar textura), a engine:

- junta todas as peças numa malha só;
- junta os vértices repetidos;
- se passar de 10.000 triângulos, simplifica a malha sozinha.

Por isso, **não piore a forma para economizar triângulos** e não escreva avisos de triângulos no resumo. Use curvas e cantos arredondados quando eles deixam o item mais bonito.

| Item | Limite |
|---|---|
| Triângulos | 10.000 (conferir a forma após simplificar) |
| Peças antes de preparar a textura | 24 |
| Textura PNG (6 vistas) | Normal (célula 256); máximo 2048 px no lado maior |
| Caixa do item | dentro da caixa do ponto (a validação mostra) |

## Geometria editável

O menu de peças arredondadas foi removido. Não recomendar round_part para novas criações. Arquivos antigos continuam compatíveis. Use primitivas e CSG conforme levelup-detalhamento; para cabelo, leia o tutorial cabelos-modelados.md de levelup-acessorios. Para cabelo, usar hair_style e volumes contínuos; não repetir elipsoides como mechas. Ball de Part é esférica e Size desigual não vira elipsoide.

## Regras

1. **Silhueta primeiro**: volumes grandes que já lembram o objeto de longe; detalhes depois.
2. **Detalhe muito pequeno vai para a textura** (costuras, logos, listras finas).
3. **Nada escondido**: peça dentro de outra, ou encostada no corpo e que nunca aparece, deve ser apagada.
4. **Simetria**: modele um lado e espelhe.
5. **Handle**: se não faz parte do visual, deixe-o pequeno e com Transparency 1. Peças com Transparency 1 não entram na malha nem na textura.
6. **Cores planejadas**: uma cor base por peça; o degradê e a sombra vêm da textura (levelup-acessorios-textura).
7. **Escala certa**: o item deve caber na caixa do ponto de fixação.

## Ao terminar (escreva no resumo)

- Peças e grupos CSG usados e o que ficou para pintar.
- Que a textura é preparada ao aplicar (accessory_texture) e que o usuário pode pintar por cima.
- Próximos passos: conferir as 6 vistas → Validar → Testar andando → Publicar.
