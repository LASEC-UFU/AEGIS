# A8: pré-registro (AEGIS-SS no benchmark WH com ruído de processo, lacre 3)


Data: 2026-12-03. Decisões do usuário:
- "pode baixar o WH-PN e fazer o lacre 3";
- "pode concatenar as realizações e seguir com o pré-registro".

As escolhas vindas do desenvolvimento A7 (só dados já abertos) estão em `experiments/a7/A7_DEV.md`.

## 1. Pergunta

Num sistema **nunca visto pelo projeto**, o AEGIS-SS simbólico supera o NL-LFR denso, com a mesma base, no erro de simulação dos dois testes oficiais? E a extensão linear limitada de g, fixada no A7, se sustenta fora dos dados de desenvolvimento?

O sistema é o circuito WH com ruído de processo antes da não linearidade. Os testes oficiais são medidos sem ruído de processo: multisine e varredura senoidal.

## 2. Dados (lacre 3, `experiments/sealed/HOLDOUT_SEAL.md`)

- **Estimação:** `WH_EstimationExample.csv`, 10 realizações de multisine, cada uma com 2 períodos de 4096 pontos, fs = 78 125 Hz.
  - O `est.csv` concatena as realizações 1–10 na ordem do arquivo (81 920 linhas, SHA-256 `62f868d74e206facabc72db248956abfa607038a7417fa99923cd148c3816745`), gerado por `a8_prepare.dart estimation`.
  - Treino: realizações 1–8 (linhas 0–65 535). Validação: realizações 9–10 (65 536–81 919). A ordem temporal é preservada.
  - O sinal r é ignorado. A defasagem de 1 amostra citada no README não é compensada.
  - **[limitação]** Há transitório nas junções entre realizações: o estado do modelo passa de uma realização à seguinte sem reinício.
  - As demais medições do pacote (varredura, senos, triângulos) **não** são usadas.
- **Teste (lacrado):** `WH_TestDataset.csv`, extraído **pelo `run_a8.sh`, depois deste commit**, por `a8_prepare.dart extract`. O script confere o hash e identifica as colunas só pelo cabeçalho.
  - Gera `test_multisine.csv` e `test_sweep.csv`.
  - Se o cabeçalho não permitir identificar as colunas sem ambiguidade, o script para sem imprimir dados. A correção do script é registrada como desvio, sem olhar os valores.

## 3. Método

Configuração **por regra, sem ajuste no WH-PN**: a mesma do WH do A4 ao A6, mais as duas opções do A7.
- nx = 8, nz = 2, grau 5, n-arx = 30, hank = 40; margem c = 0;
- `--iters-lin 300 --iters-nl 1000 --iters-ref 300 --top 3 --ga-pop 16 --ga-gens 12 --short-iters 15 --fallback-dense 1 --rho-select 0.999 --u-clip 1`;
- **`--rho-max 0.999`** (desvio da configuração do WH, ver §3.1);
- A7: `--n-sub 4000 --n-sub-frac 0.2` (busca simbólica sobre 13 107 linhas) e `--extrap lin --extrap-cap 0.1`;
- sementes 1–30, 4 processos em paralelo (memória), prioridade baixa;
- binário `aegis_a7.exe` (`cpp/build_a7`), SHA-256 `668dfcfa289d072a8b73040f6a96054476c3b3f3c9b085581f45a84436833756`, conferido pelo `run_a8.sh`.

Cada semente treina um modelo; o mesmo modelo é avaliado nos dois testes, sem reajuste. A validação (realizações 9–10) é a única usada para escolher entre candidatos.

### 3.1 Desvio fixado no desenvolvimento (só dados de estimação; teste lacrado)

Três execuções de teste com a configuração do WH (`results_a8/smoke`) degeneraram para o modelo linear: checkpoint 0 do DENSE e recuo com g = 0.
- O diagnóstico por checkpoint (`aegis_a8 --diag-ck 1`, `results_a8/dev`) mostrou a causa: a partir do 1º checkpoint, o LM deixa A instável (ρ ≈ 1,0015, contra 0,9986 do modelo linear). A simulação livre diverge cerca de 500 amostras depois do fim do treino.
- Pontuar a validação com g limitada (`--score-bounded 1`) não mudou nada.
- Com a certificação de estabilidade **durante** o LM (`--rho-max 0.999`, opção do A5, já no `aegis_a7`), as sementes 1 e 2: sem divergência, A certificada, sem recuo para o DENSE. O V_B do DENSE foi 0,0926 e 0,0923, contra 0,0934 do linear.
- O limite 0,999 é o mesmo da certificação já registrada; 0,9999 também foi testado e não foi escolhido.
- [limitação] A validação é dominada pelo ruído de processo (cerca de 12 mV): o ganho não linear visível nela é de cerca de 1 %, e a escolha por validação tem pouco poder.

**Avaliação:**
- x0 estimado por LM nas 50 primeiras amostras do teste;
- RMSE de simulação livre a partir da amostra 50, em mV;
- divergência ou falta de modelo conta como +∞.

## 4. Braços (todos do mesmo treino)

| Braço | O quê |
|---|---|
| **SYMB-lin** (principal) | AEGIS-SS simbólico (com recuo para o DENSE quando a validação manda), extensão linear limitada, M = 0,1 |
| SYMB-trava | o mesmo modelo, com a trava (S5 do A5/A6) |
| **DENSE-trava** (comparador) | NL-LFR polinomial denso, na mesma base, com a trava: a regra mais forte do DENSE no desenvolvimento |
| DENSE-lin | o mesmo DENSE, com a extensão limitada (descritivo) |

O A1 (NARX) não entra: cerca de 40 min por semente, e o ganho do AEGIS-SS sobre ele já foi confirmado no A4 e no A6.

## 5. Critério (análise congelada: `tool/experiments/a8_analysis.dart`)

- **Q1:** em cada teste, mediana do SYMB-lin ≤ mediana do DENSE-trava, **e** Wilcoxon pareado unilateral sobre log(SYMB-lin / DENSE-trava) com p Holm < 0,05 (família de 2 testes).
  - Divergências entram como no A6: as duas infinitas = empate; uma só infinita = diferença grande no sentido dela.
  - Q1 é confirmado só se valer nos dois testes.
- **Q2:** SYMB-lin com no máximo 2/30 divergências em cada teste.
- **Descritivos (sem veredito):**
  - SYMB-lin contra SYMB-trava;
  - DENSE-lin;
  - SYMB sem limitação, com a métrica oficial sobre todas as amostras recomposta como √((50·w² + (N−50)·r²)/N);
  - o modelo escolhido pela validação;
  - RMSE a partir da amostra 1000;
  - recuos para o DENSE e tempo de treino.
- **Literatura [R]:**
  - SMC temperado (Svensson et al., MSSP 2018): 0,014 na varredura e 0,015 no multisine (unidade não declarada; provavelmente V);
  - Deep SSM VAE-RNN (Gedon et al. 2020): 0,050 e 0,059.
  - Indicativa: protocolos e métricas não são idênticos.

## 6. Ordem de execução

1. Commit deste arquivo (sem a linha de rascunho), do `run_a8.sh`, do `a8_prepare.dart` e do `a8_analysis.dart`.
2. `run_a8.sh`: confere os hashes, extrai o teste, grava o manifesto, roda as 30 sementes.
3. Commit do manifesto (`MANIFEST_A8.txt`).
4. `a8_analysis.dart`, uma vez, para `A8_RESULTS.md`; depois o relatório.
5. Falhas, sementes refeitas e qualquer desvio entram no diário e no relatório.

## 7. Emenda (2026-12-03), antes de qualquer treino e sem leitura de valores do teste

A extração parou duas vezes, nas proteções previstas no §2. Nada foi impresso além do cabeçalho e do número de linhas preenchidas por coluna.
1. O cabeçalho é `r,,u,,y,,fs,`: duas colunas sem nome por sinal, como no arquivo de estimação.
2. A regra estrutural seguinte (a varredura teria 64 161 linhas, um período segundo o README) falhou: as quatro colunas de u e y têm 16 384 linhas. Isso é coerente com a varredura rápida do teste (DC–15 kHz a 4,29 MHz/min, cerca de 0,21 s).
3. A ordem das colunas não está no README, na descrição oficial (PDF), na página do 4TU nem no loader público `nonlinear_benchmarks` (que trata cada coluna como um conjunto, sem rótulo).

**Regra posicional:**
- teste 1 = (u coluna 2, y coluna 4);
- teste 2 = (u coluna 3, y coluna 5).

Q1 e Q2 exigem o resultado **nos dois testes**, então o veredito não depende de qual coluna é qual. Só a comparação com a literatura (descritiva) perde o rótulo; ela será apresentada como "teste 1 / teste 2, correspondência desconhecida".

Os nomes dos arquivos, as chaves do manifesto e os rótulos da análise foram trocados (`test_multisine` / `test_sweep` → `test_1` / `test_2`). Nenhum critério, configuração ou braço mudou.
