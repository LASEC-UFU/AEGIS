# A2: pré-registro

Data: 2026-11-29. Decisão do usuário (2026-11-29): "faça o A2 e coloque a
população em 25 e o teto em 79 regressores".

**Este arquivo, o script de análise `tool/experiments/a2_analysis.dart` e o
script de execução `experiments/a2/run_a2.sh`, no commit em que forem
enviados ao git, congelam o desenho do A2.** Nenhuma execução do A2 acontece
antes desse commit. Mudanças posteriores viram nova versão, com motivo.
Resultados desfavoráveis são reportados.

## 1. Motivo da mudança (por que existe um A2)

O A1 (`experiments/a1/A1_PREREG.md`) é mantido como está. O A2 é uma versão
nova, declarada, com duas mudanças de configuração. Cada uma veio de
experimentos **só de validação**, com sementes diferentes das sementes 1–10
do teste:

| Mudança | A1 | A2 | Evidência (validação) |
|---|---|---|---|
| `populationSize` | 50 | **25** | T7 (doc 16 §8): pop −25 melhorou WH 5/5 e SB 4/5; T8 (§10), dose fixa: WH −0,214 (9/10), SB −0,125 (6/10); T9 (§12), orçamento 1,5×10⁵: WH −0,058 (6/10), SB −0,025 (6/10) |
| `maxRegressors` | 39 | **79** | T7 (doc 16 §8): teto 79 desde o início melhorou a validação final, WH 4/5 e SB 4/5 |

Todo o resto da configuração é idêntico ao A1. O controlador CAC **não** entra.

## 2. Limitações declaradas antes de rodar

1. **O teste do WH e do SB já foi aberto no A1 (2026-11-26).** As mudanças
   do A2 foram escolhidas só com validação, mas por pesquisadores que já
   conheciam o resultado de teste do A1. Não há outro conjunto de teste
   reservado para esses sistemas. A comparação A2 × A1 no teste é, portanto,
   **confirmatória só no sentido fraco** e deve ser reportada assim.
2. **A combinação nunca foi medida.** População 25 e teto 79 foram medidos
   separadamente. Uma interação desfavorável (por exemplo, população menor
   com modelos maiores) é possível.
3. O efeito da população 25 fixa caiu de T8 (6×10⁴) para T9 (1,5×10⁵), que
   é o orçamento do A2. O teto 79 foi medido só com 6×10⁴ e n = 5.
4. CT: o E1 e o T7 mostraram que mais capacidade pode piorar o CT. O CT
   continua fora do critério.

## 3. Braços

| Braço | Configuração | Código |
|---|---|---|
| **A2** | configuração do A1 + `populationSize` = 25 + `maxRegressors` = 79 | `cpp/build_sig/aegis_batch.exe` (ver §3.1) |
| **A1** | execuções já feitas (`experiments/results_a1/<b>/`) | `cpp/build_a1/aegis_batch.exe` (congelado) |
| **1.1.0** | execuções já feitas (`experiments/results/<b>/aegis_full/`) | binário congelado |

Configuração do A1, repetida: `aegis_full.json` + `complexityPenalty` =
`exponentPenalty` = `denominatorPenalty` = `alpha` = 0, `gammaAnnealStart` =
`gammaAnnealEnd` = 0, `errorMode` = `simulation`, `freeRunHorizon` = 0,
`fitMethod` = `normal`, `admissibilityVeto` = true (`vetoTopK` = 5),
`finalRefine` = `simulation`.

### 3.1 Binário

O binário do A1 (`cpp/build_a1`, SHA-256 `3418c962…`) limita `maxRegressors`
a 40: com 79 pedido, ele grava e usa 40 (verificado em 2026-11-29, CT, 3×10³
avaliações, sem arquivo de teste). O limite subiu para 200 no commit
`81a75a1`; o T7 mediu o teto 79 com esse binário posterior.

O A2 usa `cpp/build_sig/aegis_batch.exe` (SHA-256
`f788898a45e3b52c1e1dcb25ee8d0b9d4f535efea7f85ee9b26940d95129e756`):
- com a configuração do A1, reproduz o `build_a1` bit a bit. Verificado no
  CT, semente 7, 3×10⁴ avaliações: saída idêntica, exceto relógio e
  caminhos; validação 0,06101001726 nos dois;
- com o pedido do A2, grava e usa `maxRegressors` = 79 e `populationSize` =
  25;
- `validationContext` e `postProcessGuard` ficam desligados (padrão).

Assim, a diferença entre A2 e A1 é só a configuração.

## 4. Dados, sementes e orçamento (iguais ao A1)

| Benchmark | Estimação | Teste | Orçamento | Sementes |
|---|---|---|---|---|
| CT | `cascaded_tanks/est.csv` | `cascaded_tanks/test.csv` | 3×10⁵ | 1–10 |
| WH | `wiener_hammerstein/est.csv` | `wiener_hammerstein/test.csv` | 1,5×10⁵ | 1–10 |
| SB | `silverbox/est.csv` | `silverbox/test_multisine.csv` | 1,5×10⁵ | 1–10 |

- Mesma divisão do A1 (`trainRatio` = 0,8; validação = restante do
  `est.csv`).
- Execução: `experiments/a2/run_a2.sh`, até 6 processos, BelowNormal.
- **Cegamento:** as métricas de teste são gravadas nos `run_*.json`, mas
  **ninguém as lê** antes de as 30 execuções terminarem e o manifesto do A2
  ser enviado ao git. Então `a2_analysis.dart` roda **uma vez**.

## 5. Desfecho principal e critério

- **Medida:** RMSE de simulação livre no teste, em unidades originais
  (`report.metrics.test.rmseFreeRunOrig`).
- **Comparação principal:** A2 contra A1, pareada por semente (1–10).
- **Teste:** Wilcoxon dos postos sinalizados, exato, unilateral (A2 < A1),
  sobre as diferenças de log RMSE. Divergência no teste conta como RMSE
  infinito (pior posto).
- **Critério:** no **WH e no SB**, mediana da razão A2/A1 < 1 **e** p de
  Holm (2 comparações) < 0,05 em ambos.
- **Se não atingir:** o A1 continua como pacote de referência; o A2 é
  reportado como tentativa desfavorável ou inconclusiva.

## 6. Desfechos secundários (reportados sempre, sem critério)

1. A2 contra 1.1.0, com o gate do A1 (razão ≤ 0,90 e Holm < 0,05 no WH e no
   SB).
2. CT: A2 contra A1 e contra 1.1.0, mesma medida e teste.
3. Divergências no teste por braço.
4. RMSE de validação (simulação livre), A2 contra A1. É a medida que motivou
   as mudanças; se a validação melhorar e o teste não, isso é reportado.
5. K (`numParameters`), refino final aplicado, tempo de parede.

## 7. O que não muda depois de ver resultados

Configuração, sementes, orçamento, métrica, teste estatístico, critério e
script de análise. Qualquer falha de execução é reportada e repetida com a
mesma semente, registrando o motivo.
