# E-SS, portões 0 e 1: pré-registro

Data: 2026-11-30. Proposta: `docs/architecture/17_PROPOSTA_ESPACO_DE_ESTADOS.md`
(§4.3). O usuário autorizou seguir ("pode prosseguir", 2026-11-30).

**Este arquivo, `experiments/ess/run_ess.sh`, `tool/experiments/ess_analysis.dart`
e o código `cpp/tools/ss_core.hpp` e `ss_ident.cpp`, no commit em que forem
enviados ao git, congelam o desenho.** Nenhuma execução do portão acontece
antes desse commit. Resultados desfavoráveis são reportados.

## 1. Pergunta

Uma topologia de espaço de estados com base linear e não linearidade
polinomial densa em canal estreito (NL-LFR), ajustada por erro de simulação
com Levenberg–Marquardt, supera o NARX evolutivo atual (A1) na
**validação**, na nossa implementação?

- **Portão 0** confere a base linear.
- **Portão 1** decide a topologia, antes de investir na busca simbólica
  (portão 2, que terá pré-registro próprio).

## 2. Implementação (congelada)

- **Código:** `cpp/tools/ss_core.hpp` + `ss_ident.cpp` → `aegis_ss`.
  - Build próprio `cpp/build_ss` (g++ ucrt64, Release, Ninja).
  - **Desvio das regras de build:** o trabalho novo de núcleo iria para
    `cpp/build_sig`. Mas os binários do `build_sig` têm hash registrado nos
    manifestos do A2 e do A3, e recompilar ali os sobrescreveria. Por isso
    o build é separado. Não altera nenhum alvo existente.
- **Testes:** `ss_tests`.
  - SVD;
  - sensibilidades exatas contra diferenças finitas (erro relativo 9×10⁻¹¹);
  - recuperação exata de um sistema linear de 2ª ordem;
  - recuperação de um NL-LFR cúbico (erro relativo de validação 5,7×10⁻¹⁶,
    contra 0,50 do linear).
  - Todos passam.
- **Modelo:**
  - `z = Cz x + Dz [u, 1]`;
  - `w_i = Σ_{d=2..deg} β_{i,d} z_i^d` (polinômio separável por canal);
  - `x+ = A x + B [u, 1] + E w`;
  - `y = C x + D [u, 1] + F w`;
  - `x0` também é parâmetro.
- **Base linear:**
  - ARX(n_arx, n_arx) com intercepto, por mínimos quadrados;
  - resposta ao impulso;
  - realização de Ho–Kalman (SVD da Hankel h × h, divisão balanceada);
  - erro de saída por LM (até 300 iterações).
- **Não linear:**
  - parte da base linear, com β = 0;
  - `Cz`, `Dz(u)` ~ N(0,1), reescalados para z de desvio 1 no treino;
  - `E`, `F` ~ N(0, 0,1²), com semente;
  - LM sobre todos os parâmetros (até 1000 iterações).
- **Dados:** só `est.csv`. Normalização z-score com estatísticas do treino.
  - O modelo é simulado de x0 por treino e validação **sem
    reinicialização**: a validação parte do estado simulado, em simulação
    livre pura.
  - RMSE em unidades originais.

**Ensaio de tempo feito antes deste registro.** Uma única execução no WH,
nx = 6, nz = 1, grau 5, com treino = linhas [0, 4000) e "validação" =
linhas [4000, 4100). Todas são linhas de treino do portão, e nenhuma linha
de validação do portão foi usada. Resultado: 0,9 s; base linear 44,9 mV;
NL-LFR 4,1 mV. Serviu só para dimensionar a grade.

## 3. Grade, divisões e sementes

| | CT | WH | SB |
|---|---|---|---|
| Treino / validação (linhas de `est.csv`) | [0, 819) / [819, 1024) | [0, 16000) / [16000, 20000) | [0, 16000) / [16000, 20000) |
| n_arx / h | 6 / 10 | 30 / 40 | 10 / 20 |
| nx | {2, 3, 4} | {4, 6, 8} | {2, 3, 4} |
| nz | {1, 2} | {1, 2} | {1, 2} |
| grau | {3, 5, 7} | {3, 5, 7} | {3, 5, 7} |
| Sementes de inicialização não linear | 1–10 | 1–10 | 1–10 |

São 18 configurações × 10 sementes = 180 execuções por sistema. As divisões
são as mesmas do A1.

## 4. Seleção e medidas

- A validação é dividida em V_A (primeira metade) e V_B (segunda metade).
- **Portão 0:** a base linear é determinística por nx. O nx é escolhido
  pelo menor RMSE em V_A, e reporta-se a validação completa.
- **Portão 1:** a configuração (nx, nz, grau) é escolhida pela **mediana de
  V_A entre as 10 sementes**. Divergência conta como +∞. Reporta-se a
  **mediana da validação completa** dessa configuração.
  - O viés de seleção é pequeno: escolhe-se só 1 entre 18, e por V_A. Ainda
    assim é declarado.
- **Referência:** mediana da validação do A1 (`report.metrics.validation.
  rmseFreeRunOrig`, sementes 1–10), lida dos JSON do A1 pela análise.
  - Valores esperados: WH 8,549 mV; SB 0,3092 mV; CT 0,4312 V.
  - Diferença de convenção: o A1 simula a validação a partir do contexto
    medido do treino, enquanto o E-SS simula desde x0. A convenção do E-SS
    é **mais exigente**.

## 5. Critérios

**Portão 0 (sanidade da implementação):** validação da base linear ≤ 60 mV
no WH, ≤ 14 mV no SB e ≤ 0,9 V no CT. São valores da ordem da BLA e do LTI
publicados. Se falhar, é defeito a corrigir, não motivo para abandonar.

**Portão 1:**

| Resultado (mediana da validação, configuração escolhida) | Decisão |
|---|---|
| WH ≤ 4,3 mV (metade do A1) **e** SB ≤ 0,325 mV (A1 + 5%) | **Avançar** para o portão 2 (busca simbólica) |
| WH ≥ 8,55 mV (não melhor que o A1) | **Abandonar a S-1.** Volta para as opções I-1 (todos os dados) e I-3 (regressores filtrados) do doc 17 |
| Qualquer outro caso | **Ajustar** (multiple shooting, mais dados, inicialização por latente inferido), com novo registro |

O CT é exploratório: reportado contra o A1, sem critério.

## 6. Também reportado

- Melhor semente da configuração escolhida.
- Número de parâmetros.
- Divergências.
- Tempo de ajuste.
- RMSE de treino.
- Tabela completa por configuração.
- Os β do NL-LFR (forma da não linearidade).

## 7. Fora deste registro

Os testes oficiais (já abertos) e os segmentos lacrados
(`experiments/sealed/HOLDOUT_SEAL.md`) não são lidos.
