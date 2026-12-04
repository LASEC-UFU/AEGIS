# A9: desenvolvimento do modelo de ruído (dados de estimação do WH-PN; testes já abertos, só descritivos)

## Variante v1_gq

| semente | braço | NLL val EO → ML | sim val EO → ML | ρ(A) ML | expoentes reais | iterações / estado | teste 1 EO → ML | teste 2 EO → ML |
|---|---|---|---|---|---|---|---|---|
| 2 | DENSE | -0.8420 → -9.4171 | 87.67 → div | 0.9925 | 0 | 40 / max_iter | 34.56 → div | 31.06 → div |
| 2 | SYMB | -0.8440 → -8.5817 | 87.58 → 90.37 | 1.0020 | 3 | 30 / converged | 34.63 → 32.15 | 25.67 → 103.4 |

| braço | teste 1: mediana EO → ML | teste 2: mediana EO → ML | n |
|---|---|---|---|
| dense | 34.56 → div | 31.06 → div | 1 |
| symbolic | 34.63 → 32.15 | 25.67 → 103.4 | 1 |

## Variante v2

| semente | braço | NLL val EO → ML | sim val EO → ML | ρ(A) ML | expoentes reais | iterações / estado | teste 1 EO → ML | teste 2 EO → ML |
|---|---|---|---|---|---|---|---|---|
| 1 | DENSE | -0.8378 → -1.2731 | 87.85 → 91.46 | 0.9992 | 0 | 40 / max_iter | 39.14 → 22.81 | 14.21 → 25.25 |
| 1 | SYMB | -0.8262 → -1.3590 | 88.36 → 88.36 | 0.9995 | 4 | 4 / lambda_max | 39.62 → 39.62 | 23.76 → 23.76 |
| 2 | DENSE | -0.8420 → -1.4887 | 87.67 → 88.47 | 0.9998 | 0 | 14 / lambda_max | 34.56 → 38.03 | 31.06 → 36.72 |
| 2 | SYMB | -0.8440 → -5.9840 | 87.58 → div | 1.0079 | 3 | 25 / converged | 34.63 → div | 25.67 → div |
| 3 | DENSE | -0.8418 → -1.4642 | 87.68 → div | 0.9991 | 0 | 19 / lambda_max | 33.69 → div | 642.3 → div |
| 3 | SYMB | -0.8457 → -3.1668 | 87.51 → 87.80 | 0.9978 | 2 | 5 / lambda_max | 34.05 → 40.27 | 17.16 → 31.10 |
| 4 | DENSE | -0.8304 → -6.7724 | 88.18 → div | 1.0022 | 0 | 40 / max_iter | 34.70 → div | 50.06 → div |
| 4 | SYMB | -0.8442 → -2.9146 | 87.57 → 88.85 | 0.9980 | 1 | 26 / lambda_max | 35.89 → 42.63 | 54.04 → 20.76 |

| braço | teste 1: mediana EO → ML | teste 2: mediana EO → ML | n |
|---|---|---|---|
| dense | 34.63 → div | 40.56 → div | 4 |
| symbolic | 35.26 → 41.45 | 24.71 → 27.43 | 4 |

## Variante v3

| semente | braço | NLL val EO → ML | sim val EO → ML | ρ(A) ML | expoentes reais | iterações / estado | teste 1 EO → ML | teste 2 EO → ML |
|---|---|---|---|---|---|---|---|---|
| 1 | DENSE | -0.8378 → 0.6204 | 87.85 → 87.85 | 0.9995 | 0 | 40 / max_iter | 39.14 → 39.14 | 14.21 → 14.21 |
| 1 | SYMB | -0.8262 → 0.6208 | 88.36 → 88.36 | 0.9995 | 4 | 1 / lambda_max | 39.62 → 39.62 | 23.76 → 23.76 |
| 2 | DENSE | -0.8420 → 0.6198 | 87.67 → 87.61 | 0.9992 | 0 | 10 / converged | 34.56 → 34.45 | 31.06 → 29.73 |
| 2 | SYMB | -0.8440 → 0.6177 | 87.58 → 87.58 | 0.9997 | 3 | 17 / converged | 34.63 → 34.63 | 25.67 → 25.67 |
| 3 | DENSE | -0.8418 → 0.6201 | 87.68 → 87.68 | 0.9979 | 0 | 15 / lambda_max | 33.69 → 33.69 | 642.3 → 642.3 |
| 3 | SYMB | -0.8457 → 0.6192 | 87.51 → 87.51 | 0.9973 | 2 | 4 / lambda_max | 34.05 → 34.05 | 17.16 → 17.16 |
| 4 | DENSE | -0.8304 → 0.6209 | 88.18 → 88.18 | 0.9993 | 0 | 40 / max_iter | 34.70 → 34.70 | 50.06 → 50.06 |
| 4 | SYMB | -0.8442 → 0.6196 | 87.57 → 87.57 | 0.9998 | 1 | 5 / lambda_max | 35.89 → 35.89 | 54.04 → 54.04 |

| braço | teste 1: mediana EO → ML | teste 2: mediana EO → ML | n |
|---|---|---|---|
| dense | 34.63 → 34.58 | 40.56 → 39.90 | 4 |
| symbolic | 35.26 → 35.26 | 24.71 → 24.71 | 4 |

## Variantes

- **v1:** ruído de posto 1 direto nos estados (x⁺ += Gq·e). A NLL melhora muito (−0,84 → −9,4), mas o filtro vira um preditor de um passo. O modelo sem ruído diverge (DENSE) ou fica instável (SYMB, ρ ≈ 1,002). Descartada.
- **v2:** ruído colorido de ordem 2 somado a z, antes de g (estrutura do benchmark). A NLL de validação melhora sempre, mas a simulação sem ruído piora ou diverge em 4 dos 8 casos. Nos testes (descritivo), a mediana do SYMB vai de 35,3 para 41,5 mV no teste 1 e de 24,7 para 27,4 no teste 2. A escala inicial do ruído para na borda da grade (10).
- **v3:** v2 + critério híbrido (resíduos de simulação empilhados, peso 1) + grade até 100 + checkpoint escolhido pela simulação na validação. A escolha volta quase sempre ao checkpoint 0: na prática, o modelo por erro de saída, com testes iguais aos do A8.

## Leitura

- O modelo de ruído com expoentes reais refinados funciona como estimador (a NLL de validação cai em todas as sementes). Mas, nestes dados, **a validação é ruidosa e não mede a qualidade da simulação sem ruído**, que é o que os testes exigem.
- Pela NLL, o modelo escolhido piora a simulação. Pela simulação ruidosa, o critério não separa os modelos e fica no modelo por erro de saída.
- O gargalo agora é **ter um dado de validação quase sem ruído**, não a forma do modelo de ruído.
- Candidato, decisão do usuário: o pacote traz uma varredura senoidal de 100 períodos. A média sobre os períodos reduz o ruído de processo cerca de 10 vezes, o que daria uma validação quase limpa.
