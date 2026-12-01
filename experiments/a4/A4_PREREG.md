# A4: pré-registro (confirmação do AEGIS-SS no segmento lacrado)

Data: 2026-12-01. Decisão do usuário: "pode fazer o A4" (2026-12-01), depois
do portão 2 (`experiments/ess/ESS2_REPORT.md`: critério atingido no WH e no
SB).

**Este arquivo, `experiments/a4/run_a4.sh`, `tool/experiments/a4_analysis.dart`,
`tool/experiments/a4_prepare.dart`, as configurações `experiments/a4/a1_config_*.json`
e o código `cpp/tools/ss2_ident.cpp`, no commit em que forem enviados ao git,
congelam o desenho.**
- Os segmentos lacrados (`experiments/sealed/HOLDOUT_SEAL.md`) só são
  extraídos **depois** desse commit, pelo próprio `run_a4.sh`. O script
  recusa rodar se algum desses arquivos estiver fora do git ou modificado.
- A análise roda **uma vez**, depois do commit do manifesto.
- Resultados desfavoráveis são reportados.

## 1. Pergunta

Num segmento que nenhum método viu, o AEGIS-SS simbólico (portão 2) tem
erro de simulação livre menor que o A1 (NARX racional, o melhor pacote até
aqui) e não maior que o NL-LFR denso, no WH e no SB?

## 2. Dados

| | WH | SB |
|---|---|---|
| Estimação (igual ao portão 2 e ao A1) | `est.csv`: treino [0, 16000), validação [16000, 20000) | idem |
| Segmento lacrado | `est_full.csv` linhas [60000, 100000) = bruto [65200, 105200), 40 000 amostras | `SNLS80mV.csv` multisseno [60650, 105712), 45 062 amostras |
| Contíguo ao fim do `est.csv`? | não (há 40 000 amostras livres no meio) | sim |

- **Extração:** `a4_prepare.dart extract`. Antes de escrever, confere o
  alinhamento dos índices nos dados já abertos:
  - WH: as 20 000 linhas do `est.csv` iguais às primeiras do `est_full.csv`;
  - SB: `est.csv` igual ao bruto em [40650, 60650) e início do
    `test_multisine` igual ao bruto em 105712.
  - Se alguma conferência falhar, aborta.
- O SHA-256 dos CSVs gerados vai para o manifesto
  (`experiments/results_a4/MANIFEST.jsonl`).
- O CT fica fora: não tem segmento lacrado.

## 3. Braços

| Braço | O quê | Sementes | Código |
|---|---|---|---|
| **SYMB** | AEGIS-SS do portão 2 (mesma configuração, `ESS2_PREREG.md` §2–§3), mais o **recuo pré-registrado**: se nenhum candidato simbólico tiver iterado admissível, o modelo final é o DENSE da mesma semente (marcado `fallback`) | 1–30 | `aegis_a4` (`cpp/build_ss`) |
| **DENSE** | NL-LFR denso do portão 2, com a regra de iterado | 1–30 (mesma execução do SYMB) | idem |
| **A1** | Pacote A1 (`experiments/a1/A1_PREREG.md` §2), modelos reavaliados **sem reajuste** | 1–10 já existentes + 11–30 novas, com o mesmo protocolo de `run_a1.sh` | `cpp/build_a1` (congelado) |

- **`aegis_a4`:**
  - é o mesmo `ss2_ident.cpp` do portão 2 com opções novas, todas
    desligadas por padrão: `--fallback-dense`, `--holdout`, `--warmup`,
    `--late` e `--clip-margin`; a avaliação no segmento usa uma simulação
    própria, com as mesmas equações e regras de divergência, que reproduz o
    `ssimulate` (mesmo RMSE no CT);
  - `ss_sym.hpp` e `ss_core.hpp` não mudaram;
  - verificado antes deste registro: no CT, sementes 1 e 5, o
    `aegis_a4` reproduz bit a bit os escores do portão 2 nos dois braços;
  - o binário do portão 2 (`aegis_ss2.exe`) não foi recompilado.
- **A1 nas sementes 11–30:** o `est.csv` e o teste oficial são anexados
  como no A1 original. O teste oficial já foi aberto e não entra em
  nenhuma escolha.

## 4. Protocolo de avaliação no segmento lacrado

- **AEGIS-SS (DENSE e SYMB):**
  - modelo fixo, normalização com a média e o desvio do treino;
  - só o estado inicial x0 é estimado, por LM sobre o erro de simulação
    livre nas **primeiras 50 amostras** do segmento, partindo de x0 = 0;
  - RMSE em unidades originais sobre [50, N).
- **Limitação de z (componente do método, fixado no desenvolvimento, §8.1):**
  - na simulação, cada sinal latente z_i entra em g limitado ao
    intervalo [lo_i − c·(hi_i − lo_i), hi_i + c·(hi_i − lo_i)];
  - [lo_i, hi_i] é a faixa de z_i do próprio modelo nas linhas de treino;
  - c = **0 no WH** e **0,1 no SB**;
  - regra que escolheu c: em cada sistema, a menor margem de {0; 0,1;
    0,25; 0,5; 1} que minimiza a mediana do SYMB no desenvolvimento;
  - vale igual para o DENSE e o SYMB;
  - a medida **sem limitação** também é reportada (descritiva).
- **A1:**
  - `aegis_evaluate_models` com a configuração do próprio A1
    (`a1_config_<b>.json` = `report.config` da execução 1);
  - `testTransient` = 50, como no teste oficial: a simulação livre parte
    das defasagens medidas no fim do `est.csv` e o erro conta a partir da
    amostra 50 do segmento.
  - Verificado antes deste registro: com o teste oficial, o avaliador
    reproduz exatamente o `rmseFreeRunOrig` de teste das 20 execuções do
    A1 (WH e SB, sementes 1–10).
- **Assimetria conhecida [limitação]:**
  - no WH o segmento não é contíguo ao `est.csv`, então as condições
    iniciais do A1 são as do fim do `est.csv`, não as do segmento;
  - o AEGIS-SS estima x0 com 50 amostras medidas;
  - para mostrar que o transiente não decide o resultado, a **medida
    secundária** conta o erro a partir da amostra 1000 nos dois braços
    (`testTransient` = 1000 no A1, `rmseLate` no AEGIS-SS).
  - No SB o segmento é contíguo, e as defasagens do A1 são as medidas
    verdadeiras.
- **Divergência** (simulação não finita ou `freeRunDiverged`) conta como
  RMSE = +∞.

## 5. Medidas

- **Principal:** RMSE de simulação livre no segmento lacrado a partir da
  amostra 50 (mV), com a limitação de z do §4 no AEGIS-SS.
- **Secundárias (sem critério):**
  - RMSE a partir da amostra 1000 (com a limitação);
  - RMSE sem a limitação de z (AEGIS-SS);
  - divergências por braço;
  - número de recuos;
  - termos de g;
  - reprodução do portão 2 (V_B idêntico por semente nos dois braços);
  - tempo.

## 6. Critério (fixado antes de extrair os dados)

No **WH e no SB**, cada um:
1. mediana SYMB / mediana A1 ≤ 0,90, **e**
2. Mann–Whitney exato unilateral (SYMB < A1), corrigido por Holm entre
   os 2 sistemas, p < 0,05. Usa amostras independentes, porque a semente
   do A1 e a do AEGIS-SS não compartilham nada, **e**
3. mediana SYMB ≤ 1,05 × mediana DENSE (não inferioridade).

- **Atingido nos dois:** CONFIRMADO. O AEGIS-SS simbólico passa a ser o
  método principal da proposta.
- **Atingido só em 1 e 2:** o AEGIS-SS (denso ou simbólico) supera o A1,
  mas a forma simbólica não se sustenta fora da validação. Nesse caso
  vale a opção C-1 do doc 17.
- **Qualquer outro resultado:** reportado como está.

Descritivo, sem critério: SYMB × DENSE pareado por semente (Wilcoxon
unilateral).

## 7. Execução

- `experiments/a4/run_a4.sh`, nesta ordem:
  1. extração;
  2. manifesto;
  3. AEGIS-SS (SB, depois WH; 6 processos);
  4. A1 sementes 11–30 (WH e SB em paralelo, 3 linhas cada);
  5. avaliação do A1 no segmento.
- Até 6 processos, BelowNormal. Retomável.
- Tempo estimado: cerca de 1 h para o AEGIS-SS e cerca de 4,5 h para o
  A1, que leva uns 35 min por execução.
- Ninguém lê métrica do segmento lacrado antes de: todas as execuções
  terminarem, o manifesto e os resultados brutos serem listados, e o
  manifesto ser enviado ao git. Só então `a4_analysis.dart` roda uma vez.

## 8. Ensaios antes deste registro (nenhum toca o segmento lacrado)

- **Reprodução bit a bit do portão 2 e recuo:** no CT, sementes 1 e 5,
  com o próprio `est.csv` como "segmento". A semente 5, que divergiu no
  portão 2, recuou para o DENSE.
- **Reprodução do avaliador do A1** no teste oficial: 20/20 exatos.
- **Desenvolvimento:**
  - WH: segmento livre [25200, 65200) (linhas [20000, 60000) do
    `est_full.csv`, livre pelo `HOLDOUT_SEAL.md` regra 2), sementes 1–12;
  - SB: `test_multisine`, já aberto no A1 e usado aqui só como
    desenvolvimento, sementes 1–6.
  - Resultado: §8.1.

### 8.1 Resultado do desenvolvimento e mudança de desenho (antes de abrir o lacre)

- **Primeira versão (sem limitação de z).** No WH, a semente 1 divergiu nos
  dois braços. O SYMB recuou para o DENSE, e o DENSE diverge na amostra
  10 049 do trecho livre.
- **Varredura nas 12 sementes do WH:**
  - o **NL-LFR denso diverge ou explode em 8/12** (semente 4: 12,8 V);
  - o z sai da faixa do treino (até 10⁸ em módulo); o polinômio de grau 5
    realimenta;
  - o **SYMB que não recuou é estável em 7/8** sementes (0,26 a 0,96 mV);
  - as 4 sementes que recuaram herdam a divergência do DENSE.
- **SB:** nenhuma divergência. O z do `test_multisine` passa 5 a 8% da
  faixa do treino.

Mediana do SYMB no desenvolvimento, por margem c:

| c | WH (12): mediana | WH: casos ruins | SB (6): mediana |
|---|---|---|---|
| sem limitação | 0,74 mV | 5 divergências | 0,201 mV |
| **0** | **0,63 mV** | nenhum | 0,24 mV |
| 0,1 | 0,74 mV | 4 com > 7 mV | **0,201 mV** |
| 0,25 | 1,0 mV | 3 com > 0,7 V | 0,201 mV |
| 0,5 e 1 | pior | vários | 0,201 mV |

- Com c = 0, nenhuma das 24 simulações do WH divergiu. Mediana do DENSE:
  1,5 mV.
- **Decisão (pela regra do §4):** c = 0 no WH e c = 0,1 no SB.
- **[limitação]** A margem foi escolhida por sistema, com dados de
  desenvolvimento. Ela é parte do método e não é reajustada no segmento
  lacrado. O A1 não recebe salvaguarda equivalente: é avaliado como
  publicado, com veto de admissibilidade próprio.
- **Reprodução do portão 2 com o binário final:** CT, sementes 1 e 5,
  idêntica bit a bit nos dois braços.
