# A2: resultados (teste lido uma vez)

Gerado por `tool/experiments/a2_analysis.dart` (A2_PREREG.md §5–§6). Limitação: o teste do WH e do SB já havia sido aberto no A1 (A2_PREREG.md §2).

## A2 contra A1

| benchmark | pares | mediana teste A2 | mediana teste A1 | razão | p (Wilcoxon, unilateral) | divergências teste A2 / A1 | mediana validação A2 / A1 | p validação (unilateral) | K mediano A2 / A1 | refino aplicado A2 | wall mediano s A2 / A1 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| wiener_hammerstein | 10 | 0.008181 | 0.009320 | 0.878 | 0.0420 | 0 / 0 | 0.007805 / 0.008549 | 0.0098 | 61.5 / 34.0 | 6/10 | 4820 / 2294 |
| silverbox | 10 | 0.0003177 | 0.0003486 | 0.911 | 0.1162 | 0 / 0 | 0.0002747 / 0.0003092 | 0.1611 | 53.5 / 28.5 | 9/10 | 4795 / 2136 |
| cascaded_tanks | 10 | 1.023 | 0.7124 | 1.436 | 0.6660 | 3 / 3 | 0.4174 / 0.4312 | 0.6875 | 23.0 / 28.0 | 5/10 | 172 / 127 |

## A2 contra 1.1.0

| benchmark | pares | mediana teste A2 | mediana teste 1.1.0 | razão | p (Wilcoxon, unilateral) | divergências teste A2 / 1.1.0 | mediana validação A2 / 1.1.0 | p validação (unilateral) | K mediano A2 / 1.1.0 | refino aplicado A2 | wall mediano s A2 / 1.1.0 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| wiener_hammerstein | 10 | 0.008181 | 0.04610 | 0.177 | 0.0010 | 0 / 0 | 0.007805 / 0.05077 | 0.0010 | 61.5 / 6.0 | 6/10 | 4820 / 502 |
| silverbox | 10 | 0.0003177 | 0.003775 | 0.084 | 0.0010 | 0 / 0 | 0.0002747 / 0.003335 | 0.0010 | 53.5 / 7.0 | 9/10 | 4795 / 502 |
| cascaded_tanks | 10 | 1.023 | 0.6606 | 1.548 | 0.9951 | 3 / 0 | 0.4174 / 0.8341 | 0.0068 | 23.0 / 4.0 | 5/10 | 172 / 29 |

## Critério principal: A2 contra A1 (WH e SB; razão < 1 e p Holm < 0,05)

- wiener_hammerstein: razão 0.878, p Holm 0.0840 → não atingido
- silverbox: razão 0.911, p Holm 0.1162 → não atingido

**Critério principal: NÃO ATINGIDO.**

## Secundário: A2 contra 1.1.0 com o gate do A1 (razão ≤ 0,90 e p Holm < 0,05)

- wiener_hammerstein: razão 0.177, p Holm 0.0020 → atingido
- silverbox: razão 0.084, p Holm 0.0020 → atingido
