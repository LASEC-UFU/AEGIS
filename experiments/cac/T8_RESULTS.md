# CAC T8: CAC v5 (mapa medido do conjunto completo) contra o pacote A1 (validação)

d = log(RMSE agente / RMSE referência), pareado por semente; negativo = melhor. Principal: validação final reportada. Secundária: campeão no fim da busca.

| sistema | comparação | n | mediana d fim | melhores / piores | sign p | mediana d final | melhores / piores (final) | ações aceitas (mediana) |
|---|---|---|---|---|---|---|---|---|
| cascaded_tanks | cac5 vs none | 10 | -0.118 | 6 / 4 | 0.754 | -0.033 | 6 / 4 | 4 |
| cascaded_tanks | STATIC_pop25 vs none | 0 | — | 0 / 0 | 1.000 | — | 0 / 0 | — |
| wiener_hammerstein | cac5 vs none | 10 | -0.027 | 9 / 1 | 0.021 | -0.072 | 8 / 2 | 1 |
| wiener_hammerstein | STATIC_pop25 vs none | 10 | -0.183 | 8 / 2 | 0.109 | -0.214 | 9 / 1 | 0 |
| silverbox | cac5 vs none | 10 | -0.251 | 8 / 2 | 0.109 | -0.141 | 9 / 1 | 1 |
| silverbox | STATIC_pop25 vs none | 10 | -0.226 | 6 / 4 | 0.754 | -0.125 | 6 / 4 | 0 |
