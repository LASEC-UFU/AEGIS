# A7: desenvolvimento (dados já abertos; descritivo)

## Rodada dev2: extensão sem limite e busca sobre 20 % do treino

Gerado por `tool/experiments/a7_dev_summary.dart`. RMSE de simulação livre a partir da amostra 50, em mV; divergência = +∞. "trava" = limitação de z e u à faixa do treino ± c (A5/A6); "linear" = extensão de g pela tangente na borda (A7, `--extrap lin`), com a mesma margem.

### sb_std (n = 30)

- Recuos para o DENSE: 1/30; linhas da busca simbólica: 4000; treino mediano 6.0 min.
- Candidatos divergentes no início do refinamento: 4/90.

| registro | braço | sem limitação | trava (c registrado) | linear (c registrado) | trava: melhor c | linear: c = 0 / 0,1 / 0,25 / 0,5 / 1 | linear limitado, M = 0,1 / 0,25 / 0,5 / 1 / 2 |
|---|---|---|---|---|---|---|---|
| test_arrow.csv | SYMB | 0.2462 (4 div) | 0.8849 (0 div) | 0.2656 (0 div) | c = 0,5: 0.2439 | 0.5791/0 · 0.2656/0 · 0.2426/0 · 0.2462/3 · 0.2462/4 | div/30 · div/30 · div/30 · div/30 · div/30 |
| test_arrow.csv | DENSE | 1.135 (8 div) | 0.9937 (0 div) | 0.5867 (6 div) | c = 0,25: 0.8853 | 0.6552/1 · 0.5867/6 · 1.068/8 · 1.135/8 · 1.135/8 | div/30 · div/30 · div/30 · div/30 · div/30 |
| holdout_a5.csv | SYMB | 0.2685 (1 div) | 0.2815 (0 div) | 0.2688 (0 div) | c = 0,25: 0.2685 | 0.4929/0 · 0.2688/0 · 0.2685/1 · 0.2685/1 · 0.2685/1 | div/30 · div/30 · div/30 · div/30 · div/30 |
| holdout_a5.csv | DENSE | 0.4045 (4 div) | 0.3714 (0 div) | 0.4040 (2 div) | c = 0,1: 0.3714 | 0.5389/0 · 0.4040/2 · 0.4045/4 · 0.4045/4 · 0.4045/4 | div/30 · div/30 · div/30 · div/30 · div/30 |
| test_multisine.csv | SYMB | 0.2018 (0 div) | 0.2018 (0 div) | 0.2018 (0 div) | c = 0,1: 0.2018 | 0.2016/0 · 0.2018/0 · 0.2018/0 · 0.2018/0 · 0.2018/0 | div/30 · div/30 · div/30 · div/30 · div/30 |
| test_multisine.csv | DENSE | 0.2052 (0 div) | 0.2052 (0 div) | 0.2052 (0 div) | c = 0,1: 0.2052 | 0.2050/0 · 0.2052/0 · 0.2052/0 · 0.2052/0 · 0.2052/0 | div/30 · div/30 · div/30 · div/30 · div/30 |
| holdout_a4.csv | SYMB | 0.2024 (0 div) | 0.2024 (0 div) | 0.2024 (0 div) | c = 0,1: 0.2024 | 0.2024/0 · 0.2024/0 · 0.2024/0 · 0.2024/0 · 0.2024/0 | div/30 · div/30 · div/30 · div/30 · div/30 |
| holdout_a4.csv | DENSE | 0.2068 (0 div) | 0.2068 (0 div) | 0.2068 (0 div) | c = 0,1: 0.2068 | 0.2067/0 · 0.2068/0 · 0.2068/0 · 0.2068/0 · 0.2068/0 | div/30 · div/30 · div/30 · div/30 · div/30 |

### wh_std (n = 30)

- Recuos para o DENSE: 6/30; linhas da busca simbólica: 4000; treino mediano 11.5 min.
- Candidatos divergentes no início do refinamento: 37/90.

| registro | braço | sem limitação | trava (c registrado) | linear (c registrado) | trava: melhor c | linear: c = 0 / 0,1 / 0,25 / 0,5 / 1 | linear limitado, M = 0,1 / 0,25 / 0,5 / 1 / 2 |
|---|---|---|---|---|---|---|---|
| test.csv | SYMB | 0.5229 (11 div) | 0.5053 (0 div) | 0.4851 (7 div) | c = 0: 0.5053 | 0.4851/7 · 0.5229/10 · 0.5229/11 · 0.5229/11 · 0.5229/11 | div/30 · div/30 · div/30 · div/30 · div/30 |
| test.csv | DENSE | div (19 div) | 1.360 (4 div) | 5.017 (14 div) | c = 0: 1.360 | 5.017/14 · div/19 · div/19 · div/19 · div/19 | div/30 · div/30 · div/30 · div/30 · div/30 |
| holdout_a4.csv | SYMB | 0.5552 (6 div) | 0.5835 (0 div) | 0.5127 (4 div) | c = 0,1: 0.5552 | 0.5127/4 · 0.5552/5 · 0.5552/6 · 0.5552/6 · 0.5552/6 | div/30 · div/30 · div/30 · div/30 · div/30 |
| holdout_a4.csv | DENSE | div (16 div) | 1.341 (4 div) | 4.187 (14 div) | c = 0: 1.341 | 4.187/14 · div/16 · div/16 · div/16 · div/16 | div/30 · div/30 · div/30 · div/30 · div/30 |

### sb_full (n = 30)

- Recuos para o DENSE: 0/30; linhas da busca simbólica: 10410; treino mediano 6.8 min.
- Candidatos divergentes no início do refinamento: 1/90.

| registro | braço | sem limitação | trava (c registrado) | linear (c registrado) | trava: melhor c | linear: c = 0 / 0,1 / 0,25 / 0,5 / 1 | linear limitado, M = 0,1 / 0,25 / 0,5 / 1 / 2 |
|---|---|---|---|---|---|---|---|
| test_arrow.csv | SYMB | 0.2573 (5 div) | 0.7197 (3 div) | 0.2306 (3 div) | c = 0,5: 0.2573 | 0.4758/1 · 0.2306/3 · 0.2573/5 · 0.2573/5 · 0.2573/4 | div/30 · div/30 · div/30 · div/30 · div/30 |
| test_arrow.csv | DENSE | div (15 div) | 0.7667 (0 div) | 0.5862 (3 div) | c = 0,1: 0.7667 | 0.4953/1 · 0.5862/3 · div/15 · div/15 · div/15 | div/30 · div/30 · div/30 · div/30 · div/30 |
| holdout_a5.csv | SYMB | 0.2883 (3 div) | 0.2819 (3 div) | 0.2881 (3 div) | c = 0,1: 0.2819 | 0.3298/1 · 0.2881/3 · 0.2883/3 · 0.2883/3 · 0.2883/3 | div/30 · div/30 · div/30 · div/30 · div/30 |
| holdout_a5.csv | DENSE | 0.3937 (2 div) | 0.3935 (0 div) | 0.3936 (2 div) | c = 0,1: 0.3935 | 0.3636/1 · 0.3936/2 · 0.3937/2 · 0.3937/2 · 0.3937/2 | div/30 · div/30 · div/30 · div/30 · div/30 |
| test_multisine.csv | SYMB | 0.1983 (1 div) | 0.1983 (1 div) | 0.1983 (1 div) | c = 0,1: 0.1983 | 0.1981/1 · 0.1983/1 · 0.1983/1 · 0.1983/1 · 0.1983/1 | div/30 · div/30 · div/30 · div/30 · div/30 |
| test_multisine.csv | DENSE | 0.2018 (0 div) | 0.2018 (0 div) | 0.2018 (0 div) | c = 0,1: 0.2018 | 0.2011/0 · 0.2018/0 · 0.2018/0 · 0.2018/0 · 0.2018/0 | div/30 · div/30 · div/30 · div/30 · div/30 |

### wh_full (n = 12)

- Recuos para o DENSE: 1/12; linhas da busca simbólica: 16000; treino mediano 37.9 min.
- Candidatos divergentes no início do refinamento: 5/36.

| registro | braço | sem limitação | trava (c registrado) | linear (c registrado) | trava: melhor c | linear: c = 0 / 0,1 / 0,25 / 0,5 / 1 | linear limitado, M = 0,1 / 0,25 / 0,5 / 1 / 2 |
|---|---|---|---|---|---|---|---|
| test.csv | SYMB | 0.2877 (0 div) | 0.2873 (0 div) | 0.2876 (0 div) | c = 0: 0.2873 | 0.2876/0 · 0.2877/0 · 0.2877/0 · 0.2877/0 · 0.2877/0 | div/12 · div/12 · div/12 · div/12 · div/12 |
| test.csv | DENSE | 0.6740 (1 div) | 0.6294 (0 div) | 0.6725 (1 div) | c = 0: 0.6294 | 0.6725/1 · 0.6740/1 · 0.6740/1 · 0.6740/1 · 0.6740/1 | div/12 · div/12 · div/12 · div/12 · div/12 |
| holdout_a4.csv | SYMB | 0.2865 (0 div) | 0.2865 (0 div) | 0.2865 (0 div) | c = 0,1: 0.2865 | 0.2865/0 · 0.2865/0 · 0.2865/0 · 0.2865/0 · 0.2865/0 | div/12 · div/12 · div/12 · div/12 · div/12 |
| holdout_a4.csv | DENSE | 0.6432 (0 div) | 0.6432 (0 div) | 0.6432 (0 div) | c = 0: 0.6432 | 0.6432/0 · 0.6432/0 · 0.6432/0 · 0.6432/0 · 0.6432/0 | div/12 · div/12 · div/12 · div/12 · div/12 |

## Rodada dev3: extensão linear limitada (`--extrap-cap`), braços padrão

### sb_std (n = 30)

- Recuos para o DENSE: 1/30; linhas da busca simbólica: 4000; treino mediano 2.3 min.
- Candidatos divergentes no início do refinamento: 4/90.

| registro | braço | sem limitação | trava (c registrado) | linear (c registrado) | trava: melhor c | linear: c = 0 / 0,1 / 0,25 / 0,5 / 1 | linear limitado, M = 0,1 / 0,25 / 0,5 / 1 / 2 |
|---|---|---|---|---|---|---|---|
| test_arrow.csv | SYMB | 0.2462 (4 div) | 0.8849 (0 div) | 0.2656 (0 div) | c = 0,5: 0.2439 | 0.5791/0 · 0.2656/0 · 0.2426/0 · 0.2462/3 · 0.2462/4 | 0.2641/0 · 0.2651/0 · 0.2655/0 · 0.2656/0 · 0.2656/0 |
| test_arrow.csv | DENSE | 1.135 (8 div) | 0.9937 (0 div) | 0.5867 (6 div) | c = 0,25: 0.8853 | 0.6552/1 · 0.5867/6 · 1.068/8 · 1.135/8 · 1.135/8 | 0.4911/0 · 0.5461/0 · 0.5867/0 · 0.5867/0 · 0.5867/0 |
| holdout_a5.csv | SYMB | 0.2685 (1 div) | 0.2815 (0 div) | 0.2688 (0 div) | c = 0,25: 0.2685 | 0.4929/0 · 0.2688/0 · 0.2685/1 · 0.2685/1 · 0.2685/1 | 0.2688/0 · 0.2688/0 · 0.2688/0 · 0.2688/0 · 0.2688/0 |
| holdout_a5.csv | DENSE | 0.4045 (4 div) | 0.3714 (0 div) | 0.4040 (2 div) | c = 0,1: 0.3714 | 0.5389/0 · 0.4040/2 · 0.4045/4 · 0.4045/4 · 0.4045/4 | 0.4040/0 · 0.4040/0 · 0.4040/0 · 0.4040/0 · 0.4040/0 |
| test_multisine.csv | SYMB | 0.2018 (0 div) | 0.2018 (0 div) | 0.2018 (0 div) | c = 0,1: 0.2018 | 0.2016/0 · 0.2018/0 · 0.2018/0 · 0.2018/0 · 0.2018/0 | 0.2018/0 · 0.2018/0 · 0.2018/0 · 0.2018/0 · 0.2018/0 |
| test_multisine.csv | DENSE | 0.2052 (0 div) | 0.2052 (0 div) | 0.2052 (0 div) | c = 0,1: 0.2052 | 0.2050/0 · 0.2052/0 · 0.2052/0 · 0.2052/0 · 0.2052/0 | 0.2052/0 · 0.2052/0 · 0.2052/0 · 0.2052/0 · 0.2052/0 |
| holdout_a4.csv | SYMB | 0.2024 (0 div) | 0.2024 (0 div) | 0.2024 (0 div) | c = 0,1: 0.2024 | 0.2024/0 · 0.2024/0 · 0.2024/0 · 0.2024/0 · 0.2024/0 | 0.2024/0 · 0.2024/0 · 0.2024/0 · 0.2024/0 · 0.2024/0 |
| holdout_a4.csv | DENSE | 0.2068 (0 div) | 0.2068 (0 div) | 0.2068 (0 div) | c = 0,1: 0.2068 | 0.2067/0 · 0.2068/0 · 0.2068/0 · 0.2068/0 · 0.2068/0 | 0.2068/0 · 0.2068/0 · 0.2068/0 · 0.2068/0 · 0.2068/0 |

### wh_std (n = 30)

- Recuos para o DENSE: 6/30; linhas da busca simbólica: 4000; treino mediano 12.1 min.
- Candidatos divergentes no início do refinamento: 37/90.

| registro | braço | sem limitação | trava (c registrado) | linear (c registrado) | trava: melhor c | linear: c = 0 / 0,1 / 0,25 / 0,5 / 1 | linear limitado, M = 0,1 / 0,25 / 0,5 / 1 / 2 |
|---|---|---|---|---|---|---|---|
| test.csv | SYMB | 0.5229 (11 div) | 0.5053 (0 div) | 0.4851 (7 div) | c = 0: 0.5053 | 0.4851/7 · 0.5229/10 · 0.5229/11 · 0.5229/11 · 0.5229/11 | 0.4851/0 · 0.4851/0 · 0.4851/0 · 0.4851/0 · 0.4851/0 |
| test.csv | DENSE | div (19 div) | 1.360 (4 div) | 5.017 (14 div) | c = 0: 1.360 | 5.017/14 · div/19 · div/19 · div/19 · div/19 | 2.312/4 · 3.318/4 · 3.925/4 · 4.493/4 · 4.274/4 |
| holdout_a4.csv | SYMB | 0.5552 (6 div) | 0.5835 (0 div) | 0.5127 (4 div) | c = 0,1: 0.5552 | 0.5127/4 · 0.5552/5 · 0.5552/6 · 0.5552/6 · 0.5552/6 | 0.5127/0 · 0.5128/0 · 0.5128/0 · 0.5128/0 · 0.5127/0 |
| holdout_a4.csv | DENSE | div (16 div) | 1.341 (4 div) | 4.187 (14 div) | c = 0: 1.341 | 4.187/14 · div/16 · div/16 · div/16 · div/16 | 1.552/4 · 2.448/4 · 4.095/4 · 4.183/4 · 4.187/4 |

## Decisões para o A8 (por regra, só com dados abertos)

**Item 2, busca simbólica sobre 20 % do treino (`--n-sub-frac 0.2`): adotada.**
- No WH com todos os dados, sementes 1–12: mediana 0,287 mV contra 0,340 no A6, recuos para o DENSE 1/12 contra 6/12, pior semente 0,62 contra 3,72 mV.
- Por semente, porém, 6 melhoram e 6 pioram. O ganho é na robustez, não um deslocamento uniforme.
- No A8 (65 536 linhas de treino): n_sub = 13 107.

**Item 1, extensão linear de g fora da faixa: adotada com limite, M = 0,1 (`--extrap lin --extrap-cap 0.1`).**
- A regra fixada antes da rodada dev3 tinha duas condições: (a) SYMB sem divergência no teste do WH padrão; (b) manter o ganho no SB arrow.
- Sem limite, a regra falha: 7/30 divergências no WH.
- Todos os M ∈ {0,1; 0,25; 0,5; 1; 2} cumprem a regra: WH 0,4851 mV com 0 divergências; SB arrow 0,264–0,266 mV com 0 divergências, contra 0,885 com a trava.
- Desempate: o menor M, que fica mais perto da trava e é o melhor para o DENSE em todos os registros. Daí M = 0,1.

**Comparador do DENSE no A8: a trava.**
- No WH, o DENSE com trava (1,36 mV, 4 div) é melhor que com a extensão limitada (2,31 mV, 4 div).
- Comparar o SYMB-lin contra o DENSE na regra mais forte do DENSE é a escolha conservadora.

**Limitações:**
- [limitação] O SB arrow e o teste do WH já tinham sido abertos (A4–A6). Escolher M neles tira desses registros qualquer valor confirmatório para a extensão linear.
- A confirmação da extensão fica para o A8, num sistema nunca visto.
- [limitação] Nos braços padrão do WH, 37/90 candidatos simbólicos divergem no início do refinamento e 6/30 sementes recuam para o DENSE.
