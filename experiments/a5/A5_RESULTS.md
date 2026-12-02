# A5: resultados (estabilidade certificada de A e limitação de u)

Gerado por `tool/experiments/a5_analysis.dart` (A5_PREREG.md §5–§6), uma vez, depois do commit do manifesto. Medida principal: RMSE de simulação livre a partir da amostra 50, em mV, com a limitação pré-registrada (z no S4; z e u no S5); divergência ou ausência de modelo = +∞.

## Silverbox, lacre 2 (Schroeder80mV), confirmatório

S5 n = 30; S4 n = 30; A1 n = 30.

| braço | mediana (a partir de 50) | melhor | pior | divergências | mediana (a partir de 1000) |
|---|---|---|---|---|---|
| S5 (A5: SYMB, estável certificado, z e u limitados) | 0.2815 | 0.2383 | 0.4064 | 0 | 0.2818 |
| S4 (A4: SYMB com recuo, z limitado) | 0.2815 | 0.2383 | 0.4064 | 0 | 0.2818 |
| DENSE do S5 | 0.3714 | 0.2611 | 3.302 | 0 | 0.3722 |
| A1 | 0.4433 | 0.3713 | 1.320 | 0 | 0.4382 |

- S5/S4 por semente: melhores / iguais / piores 13 / 13 / 4; Wilcoxon unilateral (descritivo) p = 0.0153.
- Sem limitação nenhuma (descritivo): S5 mediana 0.2685, divergências 1; S4 mediana 0.2685, divergências 1.
- S5/A1: razão das medianas 0.635; Mann–Whitney exato unilateral p = 3.154e-15 (a partir de 1000: razão 0.643, p = 2.295e-14).
- S5/DENSE do S5: razão das medianas 0.758.
- S5: recuos para o DENSE 1/30; sem modelo admissível 0/30.
- Reprodução do treino (V_B idêntico): S4 = A4 30/30; S5 = desenvolvimento 30/30.

### Critério (A5_PREREG.md §6)

| condição | valor | atingida |
|---|---|---|
| C1: nenhuma divergência no S5 | 0 divergências | ✓ |
| C2: mediana S5 ≤ 1,05 × mediana S4 | 1.000 | ✓ |
| C3: casos ruins (> 2 × mediana S4 ou divergência) S5 ≤ S4 | 0 contra 0 | ✓ |
| R1: mediana S5 / A1 ≤ 0,90 | 0.635 | ✓ |
| R2: Mann–Whitney S5 < A1, p < 0,05 | 3.154e-15 | ✓ |

**Decisão sobre a mudança (C1–C3): CONFIRMADA.** **Replicação do A4 contra o A1 num registro novo (R1–R2): REPLICADA.**

## WH, segmento do A4 (já aberto): descritivo, é o próprio desenvolvimento

| braço | mediana (a partir de 50) | melhor | pior | divergências | mediana (a partir de 1000) |
|---|---|---|---|---|---|
| S5 (variante 4) | 0.5835 | 0.3119 | 5.431 | 0 | 0.5873 |
| S4 (A4) | 0.6118 | 0.3119 | div | 1 | 0.6156 |

- Casos ruins (> 2 × mediana S4 ou divergência): S5 5, S4 6.
