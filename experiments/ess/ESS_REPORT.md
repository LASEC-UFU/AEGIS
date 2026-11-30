# E-SS, portões 0 e 1: relatório

Pré-registro: `ESS_PREREG.md`, congelado no commit `280cc52`. Execuções:
540 de 540 (180 por sistema), sem falhas de execução (2026-11-30, 14:0x a
15:08). Só `est.csv`; o teste e os segmentos lacrados não foram lidos.

## Defeito na análise e correção (antes de qualquer interpretação)

**O defeito.**
- Quando a simulação diverge, o `aegis_ss` grava `val: null`, mas deixa
  `train`, `va` e `vb` = 0.
- A análise congelada leu esses zeros como erros perfeitos. Com isso,
  configurações com muitas divergências ganharam a seleção pela mediana de
  V_A.
- No WH, foi escolhida `nx8_nz2_d7` (5 de 10 sementes divergentes), e a
  decisão saiu **"ABANDONAR"**. Essa saída está preservada em
  `ESS_RESULTS_v0_defeito.md`.

**A correção.**
- O pré-registro (§4) diz que **divergência conta como +∞**.
- A análise foi corrigida só para aplicar essa regra: `val` nulo leva
  `train`, `va` e `vb` a +∞. Função `divergedAsInfinity` em
  `tool/experiments/ess_analysis.dart`.
- Dados, grade, regra de seleção e critérios não mudaram. A saída corrigida
  está em `ESS_RESULTS.md`.
- A correção **inverte a decisão** para "AVANÇAR". Por isso este relatório
  mostra as duas saídas.
- O defeito do `aegis_ss` (zeros na divergência) será corrigido no código
  do portão 2, com novo registro. O binário dos portões 0 e 1 fica como
  está.

## Resultados (validação, mediana de 10 sementes)

| Sistema | Portão 0: base linear | Portão 1: configuração escolhida | Mediana NL-LFR | Melhor semente | A1 (validação) | Razão |
|---|---|---|---|---|---|---|
| WH | 48,2 mV (≤ 60: aprovado) | nx 8, nz 2, grau 5 | **1,23 mV** | 0,43 mV | 8,55 mV | **0,144** |
| SB | 5,77 mV (≤ 14: aprovado) | nx 4, nz 2, grau 7 | **0,192 mV** | 0,191 mV | 0,309 mV | **0,619** |
| CT | 0,965 V (≤ 0,9: **reprovado**) | nx 3, nz 2, grau 3 | 0,910 V | 0,440 V | 0,431 V | 2,11 |

**Decisão pré-registrada (análise corrigida): AVANÇAR para o portão 2.**
O WH ficou em 1,23 mV (limite 4,3) e o SB em 0,192 mV (limite 0,325).

## Leitura

- [artigo] **A topologia ataca o gargalo do WH, como previsto no doc 17.**
  - Mediana 7× menor que a do A1 na validação.
  - Fora da regra de seleção, há configurações sem divergência e com
    mediana parecida: `nx6_nz2_d7`, 1,57 mV, 0 divergências.
  - A melhor semente de `nx8_nz2_d7` chega a **0,33 mV**, na faixa dos
    melhores publicados (0,24–0,42 mV no teste).
  - Ressalvas: aqui é validação, não teste, e treinamos com 16 mil
    amostras, não 100 mil.
- [artigo] **SB:** 0,19 mV, 38% abaixo do A1. Os melhores publicados ficam
  em 0,23–0,36 mV no teste.
- **Custo:** de segundos a 4 minutos por ajuste, contra cerca de 40 minutos
  por execução do A1.
- [limitação] **Estabilidade é o problema aberto.**
  - Várias configurações grandes divergem na validação, apesar de bom
    ajuste no treino (WH `nx8_nz2_d7`: 5/10; CT: até 4/10).
  - O portão 2 precisa do veto de admissibilidade (ou de um critério de
    estabilidade) dentro do LM.
- [limitação] **CT: a proposta falha nesta forma.**
  - A base linear reprova o portão 0: 0,96 V na validação, simulada desde
    x0.
  - O NL-LFR (0,91 V) fica pior que o A1 (0,43 V).
  - Hipóteses: o transbordamento, uma saturação dura, não é polinomial; o
    registro é curto (819 amostras) e há deriva do estado inicial. É o
    caso para as primitivas físicas (C-2 do doc 17).
- O viés de seleção (1 entre 18 configurações, por V_A) é pequeno diante de
  uma razão de 0,144.

## Próximo passo

- Portão 2: busca simbólica evoluída sobre g, com pré-registro próprio.
- Itens que entram no desenho do portão 2:
  - estabilidade ou veto no LM;
  - correção dos zeros na divergência;
  - primitivas físicas para o CT.
