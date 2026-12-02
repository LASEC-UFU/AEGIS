# A4: resultados (confirmação no segmento lacrado)

Gerado por `tool/experiments/a4_analysis.dart` (A4_PREREG.md §5–§6), uma vez, depois do commit do manifesto. Medida principal: RMSE de simulação livre no segmento lacrado a partir da amostra 50, unidades originais (mV), AEGIS-SS com z limitado à faixa do treino mais a margem pré-registrada; divergência = +∞.

## wiener_hammerstein (SS n = 30; A1 n = 30)

| braço | mediana (a partir de 50) | melhor | pior | divergências | mediana (a partir de 1000) |
|---|---|---|---|---|---|
| SYMB (com recuo) | 0.6118 | 0.3119 | div | 1 | 0.6156 |
| DENSE | 1.341 | 0.4350 | 301.5 | 0 | 1.347 |
| A1 | 9.807 | 8.299 | 13.49 | 0 | 9.822 |

- SYMB/A1: razão das medianas 0.062; Mann–Whitney exato unilateral p = 2.421e-13 (a partir de 1000: razão 0.063, p = 2.421e-13).
- SYMB/DENSE (pareado por semente): razão das medianas 0.456; melhores / piores 20 / 4; Wilcoxon unilateral (descritivo) p = 0.0004.
- Recuo para o DENSE: 6/30 sementes. Reprodução do portão 2 (V_B idêntico nos dois braços): 30/30.
- Mediana de termos de g do SYMB (com recuo): 8.0.
- Margem de limitação de z (A4_PREREG.md §4): 0. Sem limitação (descritivo): SYMB mediana 0.5991, divergências 7; DENSE mediana div, divergências 15.

## silverbox (SS n = 30; A1 n = 30)

| braço | mediana (a partir de 50) | melhor | pior | divergências | mediana (a partir de 1000) |
|---|---|---|---|---|---|
| SYMB (com recuo) | 0.2024 | 0.2001 | 0.8455 | 0 | 0.2020 |
| DENSE | 0.2068 | 0.2045 | 0.2093 | 0 | 0.2062 |
| A1 | 0.3067 | 0.2849 | 0.6054 | 0 | 0.3060 |

- SYMB/A1: razão das medianas 0.660; Mann–Whitney exato unilateral p = 2.421e-13 (a partir de 1000: razão 0.660, p = 8.456e-18).
- SYMB/DENSE (pareado por semente): razão das medianas 0.979; melhores / piores 27 / 2; Wilcoxon unilateral (descritivo) p = 0.0000.
- Recuo para o DENSE: 1/30 sementes. Reprodução do portão 2 (V_B idêntico nos dois braços): 30/30.
- Mediana de termos de g do SYMB (com recuo): 8.0.
- Margem de limitação de z (A4_PREREG.md §4): 0.1. Sem limitação (descritivo): SYMB mediana 0.2024, divergências 0; DENSE mediana 0.2068, divergências 0.

## Critério (A4_PREREG.md §6)

| sistema | SYMB/A1 ≤ 0,90 | p Holm < 0,05 | SYMB ≤ 1,05 × DENSE | resultado |
|---|---|---|---|---|
| wiener_hammerstein | 0.062 ✓ | 4.842e-13 ✓ | 0.456 ✓ | atingido |
| silverbox | 0.660 ✓ | 4.842e-13 ✓ | 0.979 ✓ | atingido |

**Decisão: CONFIRMADO: o AEGIS-SS simbólico supera o A1 e não perde para o NL-LFR denso no segmento lacrado (WH e SB).**
