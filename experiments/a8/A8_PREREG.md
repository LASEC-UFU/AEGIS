# A8: pré-registro (AEGIS-SS no benchmark WH com ruído de processo, lacre 3)

**RASCUNHO, ainda não congelado.** Os itens marcados [A7] dependem do desenvolvimento A7 (`experiments/a7/dev_a7.sh`, só dados já abertos), que está rodando. Este arquivo só vale como pré-registro depois do commit que retira esta linha. O teste continua lacrado até lá.

Data: 2026-12-03. Decisões do usuário:
- "pode baixar o WH-PN e fazer o lacre 3";
- "pode concatenar as realizações e seguir com o pré-registro".

## 1. Pergunta

Num sistema **nunca visto pelo projeto**, o AEGIS-SS simbólico supera o NL-LFR denso, com a mesma base, no erro de simulação dos dois testes oficiais? E a extrapolação linear de g, em vez da trava, melhora a robustez?

O sistema é o circuito WH com ruído de processo antes da não linearidade. O teste oficial é sem ruído: multisine e varredura senoidal.

## 2. Dados (lacre 3, `experiments/sealed/HOLDOUT_SEAL.md`)

- **Estimação:** `WH_EstimationExample.csv`, 10 realizações de multisine, cada uma com 2 períodos de 4096 pontos, fs = 78 125 Hz.
  - O `est.csv` concatena as realizações 1–10 na ordem do arquivo (81 920 linhas, SHA-256 `62f868d7…`), gerado por `a8_prepare.dart estimation`.
  - Treino: realizações 1–8 (65 536 linhas). Validação: realizações 9–10 (16 384 linhas).
  - A sinal r é ignorado. A defasagem de 1 amostra citada no README não é compensada.
  - **[limitação]** Há transitório nas junções entre realizações: o estado do modelo passa de uma realização à seguinte sem reinício.
  - As demais medições do pacote (varredura, senos, triângulos) **não** são usadas.
- **Teste (lacrado):** `WH_TestDataset.csv`, extraído **depois** deste commit por `a8_prepare.dart extract`, que confere o hash e identifica as colunas só pelo cabeçalho.
  - Gera `test_multisine.csv` e `test_sweep.csv`.
  - Se o cabeçalho não permitir identificar as colunas sem ambiguidade, o script para sem imprimir dados. A correção do script é registrada como desvio.

## 3. Método

Configuração **por regra, sem ajuste no WH-PN**: a mesma do WH do A4 ao A6.
- nx = 8, nz = 2, grau 5, n-arx = 30, hank = 40;
- margem c = 0;
- `--iters-lin 300 --iters-nl 1000 --iters-ref 300 --top 3 --ga-pop 16 --ga-gens 12 --short-iters 15 --fallback-dense 1 --rho-select 0.999 --u-clip 1 --extrap lin`;
- busca simbólica: `--n-sub 4000` [A7: ou `--n-sub-frac 0.2`, conforme o desenvolvimento];
- sementes 1–30.
- Binário: `aegis_a7.exe` (`cpp/build_a7`, hash no manifesto).

Cada execução treina um modelo e o avalia nos dois testes, com as duas regras fora da faixa:
- **trava** (método S5 do A5/A6);
- **linear** (extensão pela tangente, A7).

**Avaliação:**
- x0 estimado por LM nas 50 primeiras amostras do teste;
- RMSE de simulação livre a partir da amostra 50, em mV;
- secundária: a métrica oficial sobre todas as amostras, recomposta como √((50·w² + (N−50)·r²)/N), onde w é o RMSE das 50 primeiras amostras e r o RMSE a partir da amostra 50;
- divergência ou falta de modelo conta como +∞.

## 4. Braços

| Braço | O quê |
|---|---|
| **SYMB-lin** | AEGIS-SS simbólico com extrapolação linear [A7: braço principal se o desenvolvimento confirmar] |
| SYMB-trava | o mesmo modelo, com a trava |
| **DENSE** | NL-LFR polinomial denso, na mesma base e na mesma regra de extrapolação |

O A1 (NARX) não entra: cerca de 40 min por semente, e o ganho do AEGIS-SS sobre ele já foi confirmado no A4 e no A6.

## 5. Critério [a fixar com o A7]

Proposta:
- **Q1:** mediana do SYMB ≤ mediana do DENSE nos dois testes, com Wilcoxon pareado unilateral, p Holm < 0,05 (família de 2).
- **Q2:** SYMB-lin sem divergência em ≥ 28/30 sementes nos dois testes.
- **Descritivos:**
  - SYMB-lin contra SYMB-trava;
  - o modelo escolhido pela validação;
  - a posição em relação à literatura: SMC temperado (Svensson et al., MSSP 2018) 0,014 na varredura e 0,015 no multisine [R, unidade não declarada; provavelmente V]; Deep SSM VAE-RNN (Gedon et al. 2020) 0,050 e 0,059 [R].
