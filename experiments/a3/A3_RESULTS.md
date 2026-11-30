# A3: resultados (teste lido uma vez)

Gerado por `tool/experiments/a3_analysis.dart` (A3_PREREG.md §5–§6). Limitação: o teste do WH e do SB já havia sido aberto no A1 (A3_PREREG.md §2).

## cac5 contra none (ambos A1 + postProcessGuard)

| benchmark | pares | mediana teste cac5 | mediana teste none | razão | melhores / piores (teste) | p (Wilcoxon, unilateral) | divergências teste cac5 / none | mediana validação cac5 / none | p validação (unilateral) | K mediano cac5 / none | ações aceitas (mediana) | wall mediano s cac5 / none |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| wiener_hammerstein | 30 | 0.008950 | 0.009722 | 0.921 | 19 / 11 | 0.0236 | 0 / 0 | 0.008924 / 0.009272 | 0.0524 | 37.0 / 33.5 | 1.0 | 1917 / 1770 |
| silverbox | 30 | 0.0003320 | 0.0003379 | 0.983 | 15 / 15 | 0.6272 | 0 / 0 | 0.0002935 / 0.0002982 | 0.3500 | 33.5 / 30.0 | 1.0 | 1793 / 1714 |
| cascaded_tanks | 30 | 0.6086 | 0.6849 | 0.889 | 19 / 10 | 0.0299 | 1 / 5 | 0.4521 / 0.4172 | 0.8375 | 11.5 / 24.5 | 3.5 | 54 / 115 |

## Critério principal (WH e SB; razão < 1 e p Holm < 0,05)

- wiener_hammerstein: razão 0.921, p Holm 0.0473 → atingido
- silverbox: razão 0.983, p Holm 0.6272 → não atingido

**Critério principal: NÃO ATINGIDO.**

## Secundário: CT (não-dano descritivo: razão ≤ 1,02)

- cascaded_tanks: razão 0.889, p 0.0299
