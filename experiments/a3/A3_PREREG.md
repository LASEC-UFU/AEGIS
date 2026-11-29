# A3: pré-registro

Data: 2026-11-29. Decisão do usuário (2026-11-29): "faça o A3 com o CAC v5 e
mais sementes".

**Este arquivo, `experiments/a3/run_a3.sh` e
`tool/experiments/a3_analysis.dart`, no commit em que forem enviados ao git,
congelam o desenho do A3.** Nenhuma execução do A3 acontece antes desse
commit. Mudanças posteriores viram nova versão, com motivo. Resultados
desfavoráveis são reportados.

## 1. Pergunta e motivo

O controlador CAC v5 melhora o erro de **simulação livre no teste** do pacote
A1 no WH e no SB?

Evidência prévia, só de validação e com sementes diferentes das usadas aqui:
- T8 (6×10⁴): WH 8/10 sementes melhores, SB 9/10;
- T9 (1,5×10⁵): WH 10/10, SB 9/10;
- CT sem dano no T8.

Detalhes no doc 16, §9 a §12. O A2 (população 25 + teto 79, fixos) teve
direção favorável, mas foi inconclusivo com n = 10. Por isso o A3 usa 30
sementes.

## 2. Limitações declaradas antes de rodar

1. **O teste do WH e do SB já foi aberto no A1 (2026-11-26) e lido de novo
   no A2.**
   - O CAC v5 foi construído só com validação (T7 a T9), mas por
     pesquisadores que conheciam esses resultados de teste.
   - Não há teste reservado novo. A comparação é confirmatória só no
     sentido fraco.
2. O v5 foi desenhado com o mapa do T7 (orçamento 6×10⁴) e confirmado no T9
   com 1,5×10⁵, que é o orçamento do A3 no WH e no SB.
3. O CT só tem evidência de não-dano (T8, validação). Ele fica fora do
   critério.
4. As sementes 1–10 são as mesmas do A1 e do A2. No A3 elas rodam de novo,
   no braço de controle próprio, com `postProcessGuard`.

## 3. Braços

Os dois braços usam a mesma configuração, a do T8 e do T9: pacote A1 +
`postProcessGuard` = true, `validationContext` desligado (CTX = 0).

| Braço | Agente | Código |
|---|---|---|
| **none** | sem agente | executor Dart `tool/experiments/run_agent_experiment.dart` + `cpp/build_sig/aegis_core.dll` (SHA-256 `c5c23171…`) |
| **cac5** | CAC v5 (`version` 5, `measuredOnly`, `allRegulators`; commit `3a648df`) | idem |

Configuração do pacote A1: `aegis_full.json` + `maxRegressors` = 39,
`complexityPenalty` = `exponentPenalty` = `denominatorPenalty` = `alpha` =
0, `gammaAnnealStart` = `gammaAnnealEnd` = 0, `errorMode` = `simulation`,
`freeRunHorizon` = 0, `fitMethod` = `normal`, `admissibilityVeto` = true
(`vetoTopK` = 5, que também é o padrão usado no T8 e no T9),
`finalRefine` = `simulation`.

**Por que o controle não é o A1 histórico.** O CAC v5 foi validado sobre
A1 + `postProcessGuard`, rodando pelo executor Dart. Um controle próprio,
com o mesmo executor e a mesma guarda, isola o efeito do controlador.

## 4. Dados, sementes e orçamento

| Benchmark | Estimação | Teste | Orçamento | Sementes |
|---|---|---|---|---|
| CT | `cascaded_tanks/est.csv` | `cascaded_tanks/test.csv` | 3×10⁵ | 1–30 |
| WH | `wiener_hammerstein/est.csv` | `wiener_hammerstein/test.csv` | 1,5×10⁵ | 1–30 |
| SB | `silverbox/est.csv` | `silverbox/test_multisine.csv` | 1,5×10⁵ | 1–30 |

- Divisão igual à do A1: treino = 80% do `est.csv`, validação = o restante;
  teste = arquivo anexado (`--data-test`).
- Execução: `experiments/a3/run_a3.sh <benchmark>`, na ordem CT, WH, SB.
  São 5 processos (limite de memória das VMs Dart), BelowNormal, e o
  script pode ser retomado.
- Tempo esperado: cerca de 15 h (180 execuções).
- **Cegamento:** as métricas de teste são gravadas, mas **ninguém as lê**
  antes de as 180 execuções terminarem e o manifesto ser enviado ao git.
  Então `a3_analysis.dart` roda **uma vez**.

## 5. Desfecho principal e critério

- **Medida:** RMSE de simulação livre no teste, em unidades originais
  (`report.metrics.test.rmseFreeRunOrig`).
- **Comparação:** cac5 contra none, pareada por semente (1–30).
- **Teste:** Wilcoxon dos postos sinalizados, exato, unilateral (cac5 <
  none), sobre as diferenças de log RMSE.
  - A distribuição nula é calculada por programação dinâmica, equivalente
    à enumeração do A1 e do A2 e conferida contra ela em 200 casos com
    empates (`--selftest`).
  - Divergência no teste conta como RMSE infinito (pior posto).
- **Critério:** no **WH e no SB**, mediana da razão cac5/none < 1 **e** p
  de Holm (2 comparações) < 0,05 em ambos.
- **Se não atingir:** o CAC v5 fica como resultado de validação, sem
  confirmação no teste.

## 6. Desfechos secundários (reportados sempre, sem critério)

1. CT: mesma medida e teste. Não-dano descritivo: razão ≤ 1,02.
2. Divergências no teste por braço.
3. RMSE de validação, cac5 contra none.
4. Sementes melhores e piores no teste, K, ações aceitas e tempo de parede.

## 7. O que não muda depois de ver resultados

Configuração, sementes, orçamento, métrica, teste estatístico, critério e
script de análise. Qualquer falha de execução é reportada e repetida com a
mesma semente, registrando o motivo.
