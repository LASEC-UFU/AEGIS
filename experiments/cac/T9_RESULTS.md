# CAC T8: CAC v5 (mapa medido do conjunto completo) contra o pacote A1 (validação)

d = log(RMSE agente / RMSE referência), pareado por semente; negativo = melhor. Principal: validação final reportada. Secundária: campeão no fim da busca.

| sistema | comparação | n | mediana d fim | melhores / piores | sign p | mediana d final | melhores / piores (final) | ações aceitas (mediana) |
|---|---|---|---|---|---|---|---|---|
| wiener_hammerstein | cac5 vs none | 10 | -0.099 | 9 / 1 | 0.021 | -0.087 | 10 / 0 | 1 |
| wiener_hammerstein | STATIC_pop25 vs none | 10 | -0.065 | 7 / 3 | 0.344 | -0.058 | 6 / 4 | 0 |
| silverbox | cac5 vs none | 10 | -0.145 | 9 / 1 | 0.021 | -0.102 | 9 / 1 | 1 |
| silverbox | STATIC_pop25 vs none | 10 | -0.079 | 6 / 4 | 0.754 | -0.025 | 6 / 4 | 0 |
