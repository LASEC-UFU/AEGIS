# A8: resultados (AEGIS-SS no WH com ruído de processo, lacre 3)

Gerado por `tool/experiments/a8_analysis.dart` (A8_PREREG.md §5), uma vez, depois do commit do manifesto. RMSE de simulação livre a partir da amostra 50, em mV; divergência ou ausência de modelo = +∞. "lin" = extensão linear limitada de g (M = 0,1); "trava" = limitação à faixa do treino (c = 0). "Escolhido" = semente com o menor erro de validação, com o seu erro de teste.

Execuções: 30/30 (`experiments/results_a8/symb`).
Limite M registrado nos JSON: 0.1.
Recuos para o DENSE: 4/30; linhas da busca simbólica: 13107; treino mediano 23.6 min.


## Teste 1 (1ª coluna) (`test_1.csv`)

| braço | mediana | melhor | pior | divergências | mediana (a partir de 1000) | escolhido pela validação |
|---|---|---|---|---|---|---|
| **SYMB-lin** | 36.77 | 33.08 | 1871 | 0 | 36.75 | 33.75 |
| SYMB-trava | 36.77 | 33.07 | 1303 | 0 | 36.74 | 33.75 |
| **DENSE-trava** | 37.65 | 33.69 | 104.5 | 0 | 37.62 | 104.5 |
| DENSE-lin | 37.39 | 33.69 | 39.14 | 0 | 37.40 | 34.69 |
| SYMB sem limitação | 36.77 | 33.11 | div | 1 | 36.75 | 33.75 |

- SYMB-lin contra DENSE-trava por semente: melhores / iguais / piores 16 / 1 / 13; razão das medianas 0.977; Wilcoxon unilateral p = 1.521e-1 (sem correção).
- SYMB-lin contra SYMB-trava (descritivo): melhores / iguais / piores 12 / 7 / 11; Wilcoxon unilateral p = 0.6675.
- Métrica oficial sobre todas as amostras (SYMB sem limitação, recomposta): mediana 36.71, divergências 1.

## Teste 2 (2ª coluna) (`test_2.csv`)

| braço | mediana | melhor | pior | divergências | mediana (a partir de 1000) | escolhido pela validação |
|---|---|---|---|---|---|---|
| **SYMB-lin** | 28.20 | 16.99 | 1940 | 0 | 17.47 | 28.42 |
| SYMB-trava | 27.54 | 16.99 | 1351 | 0 | 17.44 | 28.48 |
| **DENSE-trava** | 24.79 | 15.96 | 1747 | 0 | 14.41 | 188.5 |
| DENSE-lin | 24.79 | 14.21 | 5656 | 0 | 15.28 | 268.6 |
| SYMB sem limitação | 28.81 | 16.99 | div | 10 | 20.04 | 27.96 |

- SYMB-lin contra DENSE-trava por semente: melhores / iguais / piores 12 / 1 / 17; razão das medianas 1.138; Wilcoxon unilateral p = 6.728e-1 (sem correção).
- SYMB-lin contra SYMB-trava (descritivo): melhores / iguais / piores 10 / 6 / 14; Wilcoxon unilateral p = 0.9580.
- Métrica oficial sobre todas as amostras (SYMB sem limitação, recomposta): mediana 28.76, divergências 10.

## Critério (A8_PREREG.md §5)

| condição | teste 1 | teste 2 | resultado |
|---|---|---|---|
| Q1: mediana SYMB-lin ≤ DENSE-trava e p Holm < 0,05 | razão 0.977, p 3.042e-1 | razão 1.138, p 6.728e-1 | NÃO CONFIRMADO |
| Q2: SYMB-lin com ≤ 2/30 divergências | 0 | 0 | CONFIRMADO |

## Literatura (fixada no pré-registro; indicativa, não é teste)

Não está documentado qual coluna do arquivo de teste é o multisine e qual é a varredura (A8_PREREG §7). A correspondência entre os testes 1 e 2 e as colunas abaixo é desconhecida.

| método | varredura | multisine |
|---|---|---|
| SMC temperado (Svensson et al., MSSP 2018) [R] | 0,014 (unidade não declarada; provavelmente V, ou seja 14 mV) | 0,015 |
| Deep SSM VAE-RNN (Gedon et al. 2020) [R] | 0,050 | 0,059 |
