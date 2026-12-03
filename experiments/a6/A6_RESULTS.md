# A6: resultados (AEGIS-SS nos testes oficiais, com braço de dados completos)

Gerado por `tool/experiments/a6_analysis.dart` (A6_PREREG.md §5–§6), uma vez, depois do commit do manifesto. Medida principal: RMSE de simulação livre a partir da amostra 50, com a limitação pré-registrada (z e u; WH c = 0, SB c = 0,1); divergência ou ausência de modelo = +∞. "Escolhido" = semente com o menor erro de validação, com o seu erro de teste.

Execuções: wh_std_test 30/30; wh_full_test 30/30; sb_std_arrow 30/30; sb_full_arrow 30/30; sb_std_ms 30/30; sb_full_ms 30/30; ct_std_test 30/30.

## WH, `test.csv` (confirmatório) (mV)

| braço | mediana (a partir de 50) | melhor | pior | divergências | mediana (a partir de 1000) | escolhido pela validação |
|---|---|---|---|---|---|---|
| S5 std | 0.5053 | 0.2775 | 4.624 | 0 | 0.5004 | 0.3883 |
| DENSE std | 1.360 | 0.4093 | div | 4 | 1.357 | 0.7761 |
| S5 full | 0.3449 | 0.2458 | div | 1 | 0.3426 | 0.2470 |
| DENSE full | 0.6867 | 0.3767 | 11.99 | 0 | 0.6848 | 0.4579 |
| A1 | 9.722 | 8.365 | 13.52 | 0 | 9.658 | 8.509 |

- S5 std / A1: razão das medianas 0.052; Mann–Whitney exato unilateral p = 8.456e-18 (sem correção).
- Sem limitação (descritivo): S5 std mediana 0.5229, divergências 11; S5 full mediana 0.3458, divergências 5.
- S5 std: recuos para o DENSE 6/30; resgates 1; sem modelo 0; tempo de treino mediano 12.5 min.
- S5 full: recuos para o DENSE 12/30; resgates 0; sem modelo 0; tempo de treino mediano 42.7 min.
- Full contra std por semente (descritivo): melhores / iguais / piores 20 / 0 / 10; Wilcoxon unilateral p = 0.0502; razão das medianas 0.683.

## SB, `test_arrow` (confirmatório) (mV)

| braço | mediana (a partir de 50) | melhor | pior | divergências | mediana (a partir de 1000) | escolhido pela validação |
|---|---|---|---|---|---|---|
| S5 std | 0.8849 | 0.6890 | 1.168 | 0 | 0.8949 | 0.9256 |
| DENSE std | 0.9937 | 0.6227 | 19.15 | 0 | 1.005 | 0.9666 |
| S5 full | 0.7902 | 0.6221 | div | 2 | 0.7989 | 0.7823 |
| DENSE full | 0.7667 | 0.4829 | 1.464 | 0 | 0.7751 | 0.8069 |
| A1 | 0.4772 | 0.4258 | 1.118 | 0 | 0.4257 | 0.4390 |

- S5 std / A1: razão das medianas 1.855; Mann–Whitney exato unilateral p = 1.000e+0 (sem correção).
- Sem limitação (descritivo): S5 std mediana 0.2462, divergências 4; S5 full mediana 0.2475, divergências 6.
- S5 std: recuos para o DENSE 1/30; resgates 0; sem modelo 0; tempo de treino mediano 2.4 min.
- S5 full: recuos para o DENSE 2/30; resgates 0; sem modelo 0; tempo de treino mediano 5.0 min.
- Full contra std por semente (descritivo): melhores / iguais / piores 20 / 0 / 10; Wilcoxon unilateral p = 0.0211; razão das medianas 0.893.

## SB, `test_multisine` (descritivo: usado no desenvolvimento do A4) (mV)

| braço | mediana (a partir de 50) | melhor | pior | divergências | mediana (a partir de 1000) | escolhido pela validação |
|---|---|---|---|---|---|---|
| S5 std | 0.2018 | 0.1990 | 0.2084 | 0 | 0.2021 | 0.1998 |
| DENSE std | 0.2052 | 0.2027 | 0.2103 | 0 | 0.2053 | 0.2054 |
| S5 full | 0.1987 | 0.1954 | 0.2030 | 0 | 0.1994 | 0.1954 |
| DENSE full | 0.2018 | 0.2007 | 0.2076 | 0 | 0.2025 | 0.2017 |
| A1 | 0.3379 | 0.3105 | 0.6354 | 0 | 0.3097 | 0.3113 |

- S5 std / A1: razão das medianas 0.597; Mann–Whitney exato unilateral p = 8.456e-18 (sem correção).
- Sem limitação (descritivo): S5 std mediana 0.2018, divergências 0; S5 full mediana 0.1987, divergências 0.
- S5 std: recuos para o DENSE 1/30; resgates 0; sem modelo 0; tempo de treino mediano 2.6 min.
- S5 full: recuos para o DENSE 2/30; resgates 0; sem modelo 0; tempo de treino mediano 5.3 min.
- Full contra std por semente (descritivo): melhores / iguais / piores 26 / 0 / 4; Wilcoxon unilateral p = 0.0000; razão das medianas 0.984.

## CT, `test.csv` (descritivo) (V)

| braço | mediana (a partir de 50) | melhor | pior | divergências | mediana (a partir de 1000) | escolhido pela validação |
|---|---|---|---|---|---|---|
| S5 std | 0.4362 | 0.3130 | 2.337 | 0 | 0.5151 | 0.3130 |
| DENSE std | 0.4083 | 0.3185 | 2.846 | 0 | 0.5577 | 2.846 |
- Sem limitação (descritivo): S5 std mediana 0.4209, divergências 2.
- S5 std: recuos para o DENSE 4/30; resgates 0; sem modelo 0; tempo de treino mediano 0.2 min.

## Reprodução do treino (V_B idêntico)

- WH std = desenvolvimento do A5: 30/30.
- SB std (arrow) = S5 do lacre 2: 30/30.
- SB std multisine = SB std arrow: 30/30; SB full multisine = SB full arrow: 30/30.

## Critério (A6_PREREG.md §6)

| condição | razão das medianas | p Holm | resultado |
|---|---|---|---|
| P1: WH std / A1 ≤ 0,50, p Holm < 0,05 | 0.052 | 1.691e-17 | CONFIRMADO |
| P2: SB arrow std / A1 ≤ 0,90, p Holm < 0,05 | 1.855 | 1.000e+0 | NÃO CONFIRMADO |

## Literatura (fixada no pré-registro, §6; indicativa, não é teste)

| teste | referências |
|---|---|
| WH `test.csv` (mV) | SUBNET 0,241 [C]; NL-LFR 0,30 [S]; PNLSS 0,42 [S]; LSTM (DCE) 1,54 [C]; GP-NARX 12,8 [C]; TAG-GP 23,5 [C]; pNARX 30,5 [C] |
| SB arrow completo (mV) | PNLSS 0,26 [S]; GP-NARX (DCE) 0,772 [C]; SUBNET 1,4 [C]; pNARX (DCE) 1,41 [C] |
| SB multisine (mV) | SUBNET 0,36 [C]; GP-NARX (DCE) 0,418 [C]; pNARX (DCE) 0,505 [C] |
| CT (V) | LTI SS (DCE) 0,600 [C]; pNARX (DCE) 0,417 [C]; CT-SUBNET 0,22 melhor / 0,30 média [C] |
