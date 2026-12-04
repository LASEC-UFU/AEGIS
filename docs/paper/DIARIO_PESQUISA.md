# Diário de pesquisa do AEGIS (base para o artigo)

**Finalidade:** registro cronológico de tudo o que foi feito, decidido,
medido, falhou ou desviou do plano, para servir de base à escrita do artigo
(`docs/paper/IFAC_JSC_PREPARACAO.md`). Pedido do usuário em 2026-11-26:
"vá registrando todas estas ações para servir depois de base para a escrita
do artigo".

**Como ler:**
- cada entrada traz a data, o que foi feito, o resultado com números e a
  fonte (commit e documento);
- **[artigo]** marca o que provavelmente entra no texto;
- **[limitação]** marca ressalvas que o texto precisa declarar.

**Regras de integridade, válidas em todas as entradas:**
- nenhum dado de teste é usado para escolher estrutura, parâmetro ou
  critério;
- WH e SB têm o teste fechado até o congelamento do A1;
- resultados desfavoráveis, falhas e desvios são registrados.

Registro técnico detalhado (em inglês): `experiments/EXPERIMENT_LOG.md`.

---

## 2026-11-21 — Continuação numa segunda máquina e fim do protocolo 1.1.0

- **Máquina:** Ryzen 5 PRO 5650G, 6 núcleos e 12 threads, 7,4 GB, Windows
  11. Binários congelados transferidos com SHA-256 conferido.
- **Reprodução entre máquinas:** CT `aegis_full`, semente 1: modelo,
  avaliações e validação idênticos bit a bit (RMSE livre de validação
  0,8320657852 V nas duas). **[artigo]** reprodutibilidade bit a bit entre
  máquinas.
- **Protocolo 1.1.0 completo:** WH e SB `legacy_head` terminados nesta
  máquina (10/10 cada). CT 14 condições, WH 10, SB 8; todas 10/10.
  - Falhas registradas: dois travamentos da máquina original (hardware), com
    reexecução.
  - Fontes: `37d6333`, `973b3b3`, `3f5d926`.

## 2026-11-21 a 23 — Fase 0, E3: triagem só por configuração

- **Desenho (pré-registrado):** 8 células = `maxRegressors` {8, 39} ×
  penalidades {padrão, zero} × `errorMode` {one_step, simulation}, sementes
  21–30, 240 execuções, só validação.
- **Critério:** zero+39 / padrão+8 ≤ 0,90 em ≥ 2 de 3 benchmarks.
- **Resultado:** atingido nos dois modos.

| Modo | CT | WH | SB |
|---|---|---|---|
| `one_step` | 1,22 ✗ | 0,56 ✓ | 0,12 ✓ |
| `simulation` | 0,52 ✓ | 0,28 ✓ | 0,13 ✓ |

- **Leituras [artigo]:**
  - com as penalidades padrão, o teto de regressores não é a restrição
    ativa (K de 4 a 7);
  - sem penalidades, o próprio AEGIS chega a 22–33 coeficientes e supera as
    estruturas fixas ajustadas por QR do E1 no WH (10,7 contra 26,5 mV) e no
    SB (0,34 contra 0,60 mV);
  - otimizar pela simulação livre foi melhor em 11 de 12 pares de células;
  - sem pressão, a busca usa extensivamente os expoentes reais (32–50 % dos
    fatores não inteiros) e a forma racional.
- **[limitação]** "penalidades zeradas" é um pacote, sem atribuição
  causal; uma divisão por benchmark; o CT tem 205 amostras de validação.
- **Custo:** as células grandes levaram cerca de 7 h por execução no WH.
- Fontes: `experiments/phase0/PHASE0_REPORT.md` §7; `e36aa9c`.

## 2026-11-23 — Propostas de arquitetura por estados (TDF-II) e auditorias

- **Diretriz do usuário:**
  - o objetivo é ganho de **velocidade e de arquitetura** mantendo os
    **expoentes reais** (a identidade do AEGIS);
  - embarcar código não é o objetivo.
- **Documentos:**
  - 08 (realização em estilo TDF-II, ponto fixo);
  - 09 (outro agente: estados transpostos);
  - 10 (auditoria do 09; proposta de ajuste por estatísticas deslocáveis);
  - 11 (outro agente: realização transposta adaptativa);
  - 12 (auditoria do 11).
- **Revisão externa da §10 do documento 10:**
  - acertou dois pontos: colunas do denominador (−y·φ) não são deslocáveis,
    porque N·D e D·D dependem de dois atrasos;
  - e o cache precisa ser medido antes de se prometer O(N·K).
- **Decisões:**
  - ordem P0 (medir) → P1 (exato) → P2′ (ajuste rápido) → P6 (refino por
    simulação);
  - a "Passada A" do 11 (gradiente em fluxo) foi descartada, porque perde
    para a solução exata em colunas mal condicionadas.
- Fontes: `3f84d2c`, `32e0369`, `adc1ee9`, `b783087`.

## 2026-11-24 — P0: onde o tempo é gasto (medido)

- Build instrumentado, idêntico bit a bit ao congelado (custo de 2 %).
- **Modelos grandes:**

| Parte da avaliação | Fração do tempo |
|---|---|
| Ajuste por QR | 26–35 % |
| ERR completo, que não entra no fitness | 25–27 % |
| ERR por grupo | 21–23 % |
| Montagem de Ψ | 15–19 % |
| Simulação livre | ≤ 2 % |
| Fora da avaliação | 0,5–3 % |

- **Cache de estatísticas deslocáveis (P2′b):** acerto simulado de 50–60 %,
  com 7,8–72 milhões de chaves. Inviável; **descartado com dados**.
- **[artigo]** a realização em estados para a simulação não acelera,
  porque o custo está no ajuste e no ERR.
- Fontes: `docs/architecture/13_P0_PROFILING.md`; `ba24dc3`.

## 2026-11-25 — P1: otimizações exatas

- **Mudanças:**
  - ERR completo só no avaliador canônico;
  - cache de séries de potência, com Ψ montada por linhas;
  - QR de Householder percorrendo a matriz por linhas.
- **Resultado:** idêntico bit a bit ao binário congelado em 7 de 7
  comparações (CT, WH, SB e modos `signed`/`legacy`); **1,8–2,6× mais
  rápido**.
- Fontes: `experiments/perf/PERF_REPORT.md`; `0af456d`.

## 2026-11-25 — P2′a: ajuste pelo Gram centrado (pré-registrado)

- **Mudança:** Gram centrado + Cholesky com descarte de colunas na ordem do
  QR, ERR por grupo no espaço K×K e *fallback* para Householder. Usado só
  nas ilhas; o campeão é sempre certificado pelo QR.
- **Auditoria por candidato:**
  - caminho rápido em 100 % dos candidatos (2 *fallbacks* em 60 015);
  - descarte de colunas idêntico ao do QR;
  - p99 de |ΔSSE|/SSE ≤ 4,7e−9.
- **Qualidade com sementes pareadas contra o E3 (critério de equivalência
  atingido):**

| | Razão do RMSE de validação | Campeões idênticos | Ganho de tempo |
|---|---|---|---|
| CT | 1,000 | 10 de 10 | 6,5× |
| WH | 1,010 | 5 de 10 | 14,5× |
| SB | 0,965 | 4 de 10 | 17,3× |

- **[artigo]** uma execução grande no WH cai de cerca de 7 h para cerca
  de 30 min, sem mudar a qualidade.
- **[limitação]** o paralelismo diferiu entre o E3 e o P2′a; os tempos
  são ordem de grandeza.
- **Desvio:** WH e SB foram reiniciados com paralelismo 3 minutos depois de
  começar, sem resultados.
- Fontes: `experiments/perf/P2A_PREREG.md` (`dba3e22`), `PERF_REPORT.md`.

## 2026-11-25 — P6: refino do campeão por erro de simulação (pré-registrado)

- **Método:** LM sobre o erro de simulação livre no treino, com
  sensibilidades exatas para modelos **racionais**, veto de admissibilidade
  e escolha da iteração na primeira metade da validação (V_A). A medida é a
  segunda metade (V_B).
- **Critério atingido em 2 de 3** (célula `mr39_zero_simulation`):

| | Mediana de V_B (refinado / original) | Antes → depois |
|---|---|---|
| WH | 0,873 | 11,0 → 9,5 mV |
| SB | 0,841 | 0,36 → 0,29 mV |
| CT | 1,000 | sem ganho |

- No WH e no SB, o refino melhorou 15 de 16 células e não piorou nenhuma.
- **Achado de estabilidade [artigo]:** 3 de 10 campeões da melhor célula do
  E3 no CT divergem em simulação livre **no treino**, embora sejam estáveis
  na validação. Motivou o veto checando também o treino.
- **Desvio:** um defeito da ferramenta (fator de entrada com expoente 0,5 em
  x = 0 marcado como não diferenciável) foi corrigido antes de ver
  resultados de refino; a execução foi refeita do zero.
- Fontes: `experiments/p6/P6_PREREG.md` (`01d62e6`), `P6_REPORT.md`
  (`26ed134`).

## 2026-11-26 — Núcleo: P1 e P2′a aplicados; veto (M9) e refino final

- **P1 e P2′a no código-fonte** (`0af456d`). Opções novas, todas desligadas
  por padrão, com a saída padrão idêntica ao 1.1.0:
  - `fitMethod`;
  - `admissibilityVeto` + `vetoTopK`: admissível = sem divergência no treino
    e na validação inteiros e |D| ≥ 1e−12; na promoção do campeão, os 5
    melhores de cada ilha concorrem, e um admissível sempre vence um
    inadmissível;
  - `finalRefine` = `simulation` (o P6 no núcleo).
- **Testes:** `core_tests` 96/0. Fumaça no CT: os campeões das sementes 23 e
  26, que divergiam no treino no E3, foram trocados por admissíveis.
- Fontes: `f2d6bf7`.
- **[limitação]** os binários de `cpp/build` correspondem ao código de
  `adc1ee9`; o build novo fica em `cpp/build_a1`.

## 2026-11-26 — Agentes atualizados e cataclismo

- **Agentes:** os três (UCB1, fuzzy, LLM) passam a ver a configuração da
  busca e a admissibilidade do campeão.
  - Fuzzy `expert-v2`: regra nova "sem campeão admissível → η" e a regra de
    θ desligada no modo `simulation`, onde θ não tem efeito.
  - Não há agente de rede neural no código.
  - Fonte: `ca765b6`.
- **Cataclismo:** `triggerRestart` passa a aceitar fração até 1,0. A elite
  e o campeão são sempre preservados (CHC, Eshelman 1991).
  - **Terminologia [artigo]:**
    - convergência prematura = colapso por perda de diversidade (deriva);
    - estagnação = população diversa que não progride (Lampinen e Zelinka,
      2000).

## 2026-11-26 — A1: pré-registro e congelamento

- **Decisão do usuário:** usar o melhor pacote do E3 e só abrir os testes do
  WH e do SB depois de congelar o desenho.
- **Braço A1:** pacote E3 (penalidades zero, teto 39, `simulation`) +
  `fitMethod` = `normal` + veto + refino final. Comparação com o
  `aegis_full` do 1.1.0, mesmos dados, sementes 1–10 e orçamentos.
- **Gate primário:** no WH e no SB, mediana da razão de teste ≤ 0,90, com
  Wilcoxon pareado exato, unilateral, e Holm < 0,05.
- **Congelado em `f51b8a7`**, antes de qualquer execução. O script de
  análise foi conferido com dados sintéticos. A primeira tentativa falhou
  sem rodar nada (diretório inexistente) e foi relançada às 07:41.
- Fontes: `experiments/a1/A1_PREREG.md`.

## 2026-11-26 — CAC: controlador adaptativo de convergência (desenvolvimento)

- **Pedido do usuário:**
  - um controlador que, a cada bloco de iterações, ajuste os parâmetros para
    extrair o máximo da convergência;
  - que **estime quando agir de novo**;
  - e que atue em **todos** os parâmetros do sistema.
- **Desenho (doc 14):**
  - braços lidos do esquema de ações do núcleo (16 parâmetros, ± passo e
    "não agir");
  - modelo de convergência por Theil–Sen sobre o log RMSE de validação do
    campeão;
  - horizonte h até a próxima decisão, com eventos que antecipam;
  - recompensa = ganho além do previsto;
  - Thompson sampling com prior das regras fuzzy.
- **v1 (desfavorável):** pior que sem agente nas 3 sementes do CT (validação
  0,72 / 0,85 / 0,64 contra 0,59 / 0,66 / 0,49 V); campeões encolheram para
  K = 5.
- **v2 (desfavorável)**, mecanismo identificado:
  - a regra fuzzy R6 subiu γ de 0 para 0,06 num único passo;
  - a seleção eliminou os modelos grandes de toda a população, de forma
    **irreversível** (voltar γ a 0 não recupera nada);
  - a tabela treinada entre execuções não ajudou, porque a recompensa é
    míope.
- **v3:**
  - pesos andam em décimos do passo máximo;
  - custo de afastamento do pacote;
  - prior fuzzy só para os operadores do DE.
  - **Primeiro resultado favorável:** o campeão no fim da busca é melhor
    que sem agente nas 3 sementes (RMSE normalizado 0,082 / 0,098 / 0,060
    contra 0,109 / 0,105 / 0,082), com K = 24–30.
  - Mais 7 sementes (24–30) em execução.
- **Achado sobre o A1:** num caso do CT, o refino final escolheu por V_A e
  V_B explodiu (RMSE de validação reportado 2,82 V). É o risco do P6 com a
  validação curta. **[limitação]** para o CT no A1; correção candidata:
  exigir que nenhuma das duas metades piore.
- Fontes: `5587fea`, `f480a71`, `f70923b`.

## 2026-11-26 — Plano empírico de treino do CAC

- **Pedido do usuário:** testes para o CAC aprender empiricamente o que cada
  um dos 16 parâmetros faz e quando agir.
- **Desenho (doc 15):** **ramificação determinística**. A mesma semente é
  idêntica até a geração g; num ramo se aplica uma ação, o outro segue sem
  mudança. Usam-se placebos (parâmetros inertes no pacote A1) para medir o
  ruído caótico.
- **Estágios:**
  - T1: mapa de impacto (≈ 1 440 ramos no CT);
  - T2: dose e momento;
  - T3: transferência para WH e SB;
  - T4: modelo de impacto e CAC v4;
  - T5: validação.
- **T0 executado:** a ação marcada para depois do fim reproduz o controle bit
  a bit; o ramo em g = 150 diverge exatamente na geração 151. **[artigo]**
  medição causal do efeito de cada hiperparâmetro.
- Fontes: `docs/architecture/15_PLANO_TREINO_CAC.md`; `2408df0`.

---

## 2026-11-26 — CAC v3: sementes 24–30 (CT, validação)

- **Fim da busca** (RMSE normalizado de validação do campeão, o objetivo da
  busca): CAC v3 melhor que sem agente em 5 de 7. Somando 21–23: **8
  melhores, 1 empate e 1 pior em 10 sementes.**
- **Valor final reportado** (depois da poda e do refino P6): misto. Nas
  sementes 24–30, 2 melhores, 4 piores e 1 empate.
- **Depois da poda e antes do refino:** 5 melhores, 3 piores e 2 empates em
  10.
- **Leitura:** o pós-processamento no CT (poda e refino P6) tem variância
  grande e pode inverter o ganho da busca. Exemplo: semente 27 do CAC, 0,0625
  no fim da busca e 0,221 depois da poda. Com 205 amostras de validação, o CT
  não decide se o CAC ajuda.
- **[limitação]** o efeito do CAC precisa ser medido no WH e no SB (T3/T5) e
  com o pós-processamento controlado. A poda e o refino no CT passam a ser
  uma fonte de variância a investigar à parte.
- Fonte: `experiments/results_perf/cac_v3b/` (fora do git).

## 2026-11-26 — Causa da variância do pós-processamento e proteção `postProcessGuard`

- **Causa encontrada [artigo]:** a poda aceita remoções quando o fitness
  não piora, mas o fitness mede a validação simulando dentro do bloco de
  validação, com os primeiros ≈ 40 pontos medidos. O valor reportado simula
  desde 40 amostras antes e pontua a validação inteira, transitório incluído.
  No CT (lento, 205 amostras) as duas medidas divergem, e a poda pode
  piorar o valor reportado. O refino P6 escolhe por uma metade só.
- **Proteção** (`postProcessGuard`, desligada por padrão; o A1 congelado não
  muda): poda, refino de um passo e refino P6 só são aceitos se a validação
  na convenção reportada não piorar.
- **Ablação** (CT, validação, sementes 21–30; a busca é idêntica com e sem
  proteção, conferido):
  - sem agente, mediana final 0,464 → **0,424 V**: 6 melhores, 4 iguais,
    nenhuma pior;
  - CAC v3, 0,432 → **0,405 V**: 6 melhores, 2 piores, 2 iguais; o caso
    catastrófico da semente 23 (2,82 V) cai para 0,50 V;
  - as 2 pioras vêm de a proteção ser gulosa passo a passo: bloquear a poda
    muda o modelo que o refino recebe.
- **CAC v3 contra sem agente, ambos com proteção:** 5 melhores, 4 piores e 1
  empate; mediana 0,405 contra 0,424 V. **Inconclusivo no CT.**
- **[limitação] Achado de desenho:** a busca otimiza uma validação com
  convenção de início diferente da reportada. Alinhar as duas é uma mudança
  candidata para depois do A1.
- **Desvio:** a recompilação de `cpp/build_a1` durante o A1 falhou no link
  (executável em uso). O executável do A1 foi conferido pelo hash e está
  intacto. O desenvolvimento passou a usar `cpp/build_dev`.
- Fontes: `586a3b7`; `experiments/perf/guard_ablation.sh`.

## 2026-11-26 — A1: resultado (teste aberto uma vez) e abertura do protocolo 1.1.0

- 30/30 execuções completas; manifesto com hashes no git (`5d1c5b8`) antes
  da análise; script e pré-registro inalterados desde `f51b8a7`.
- **Gate primário atingido [artigo]:**

| | A1 | 1.1.0 | Razão | p Holm |
|---|---|---|---|---|
| WH (teste) | 9,32 mV | 46,1 mV | 0,20 | 0,002 |
| SB multisine (teste) | 0,349 mV | 3,78 mV | 0,09 | 0,002 |
| SB arrow (extrapolação) | 0,507 mV | 7,56 mV | 0,07 | — |
| CT (teste, secundário) | 0,712 V | 0,661 V | 1,08 | — |

- No WH e no SB, o A1 vence nas **10 sementes**, sem divergências.
- **CT [limitação]:** a validação melhora (0,83 → 0,43 V), mas o teste piora
  8 %, com 3 divergências. É sobreajuste à validação curta, coerente com o
  E1 e com a investigação do pós-processamento.
- **Contexto na literatura (descritivo):**
  - no WH, o A1 fica abaixo dos NARX (pNARX 30,5, GP-NARX 12,8 mV) e da
    programação genética com gramática (23,5 mV), mas atrás das redes
    recorrentes e dos modelos em espaço de estados;
  - no SB, fica no nível dos melhores NARX e do SUBNET.
- **Protocolo 1.1.0 aberto** (`analyze.dart` em WH e SB): no WH, o melhor do
  1.1.0 foi o `aegis_sim` (37,6 mV) e a linha de base FROLS 12,5 mV; no SB,
  FROLS 2,10, `legacy_head` 2,89 e `aegis_full` 3,78 mV. Agentes no WH:
  UCB1 37,9 e fuzzy 53,8 mV (sem ganho).
- Fontes: `experiments/a1/A1_REPORT.md`, `A1_RESULTS.md`;
  `experiments/results/{wiener_hammerstein,silverbox}/analysis/SUMMARY.md`.

## 2026-11-26 — CAC T1: mapa causal de impacto dos 16 parâmetros (CT)

- 1 450 execuções com ramificação determinística (10 sementes × 4 momentos ×
  36 braços + controles), só validação.
- **[artigo]** Medição causal do efeito de cada hiperparâmetro sobre o
  campeão (fim da busca):
  - **γ ↑ é prejudicial sempre**, proporcional à dose (até +60 % log no RMSE;
    K −25);
  - **β ↑ é o efeito benéfico mais consistente no CT** (−7 a −20 %, 7–9 de 10
    sementes, também depois do pós-processamento);
  - δ ↑ e α ↑ ajudam no fim da busca, mas δ piora o valor reportado;
  - os operadores do DE, o reinício/cataclismo, η e `stagnationLimit` ficam
    dentro do ruído;
  - ζ é **inerte** (pisos do currículo acima dos valores testados): o T1
    achou um parâmetro sem efeito sem que ninguém precisasse dizer.
- **Ruído caótico** (placebos): −21 % a +57 % no RMSE final.
- **[limitação]** o CT sobreajusta a validação, e por isso a parcimônia ajuda
  aqui; no WH e no SB foi o contrário (A1). O mapa depende do sistema; o T3
  (WH/SB) é necessário. Sem correção para múltiplas comparações.
- **Desvio:** 10 execuções falharam por travamento da VM do Dart (memória) e
  foram refeitas.
- Fonte: `docs/architecture/15_PLANO_TREINO_CAC.md` §8;
  `experiments/cac/T1_RESULTS.md` (`2e87dd4`).

## 2026-11-26 — CAC T2+T3 iniciado

- Pedido do usuário: "pode continuar".
- Desenho registrado antes de rodar (doc 15 §9, `5c8754f`): dose e momento
  de β, α e δ, mais γ em doses mínimas e um placebo, no CT (10 sementes,
  orçamento completo), WH e SB (5 sementes, 3×10⁴ avaliações). Só validação.
- A análise do T1 foi generalizada para descobrir as sementes, e reproduz o
  resultado do T1 idêntico.
- **Correção deste diário:** um `sed` com `\&` na entrada do A1 apagou o
  cabeçalho de pendências, e com isso a entrada do T1 não foi inserida. Ambos
  foram restaurados à mão nesta data.

---

## 2026-11-27 — CAC T2+T3: resultado (dose e momento dos pesos, CT, WH e SB)

- 820 de 820 execuções completas, sem travamentos com 5 processos. Só
  validação.
- [artigo] **O efeito dos pesos de penalidade depende do sistema:**
  - no WH e no SB (20 000 amostras), subir δ ou γ, mesmo na menor dose
    (+0,02 e +0,002), piora o campeão em 5/5 sementes e em todos os
    momentos, com log da razão de +0,4 a +1,7;
  - β também piora, com efeito menor;
  - no CT (819 amostras), os mesmos braços ficam dentro do ruído ou ajudam;
  - na métrica final do CT, α e β tardio ajudam, e δ e γ pioram.
- [artigo] Coerente com o E3: penalidades zero foram o melhor pacote no WH e
  no SB.
- [artigo] Transiente no CT: β e δ pioram nas primeiras 25–50 gerações e só
  depois melhoram. O horizonte para julgar uma ação de peso deve ser de
  ≈ 200 gerações.
- Consequência para o CAC v4: subir β, δ ou γ exige um sinal medido de
  sobreajuste; sem ele, o CAC mantém os pesos. α fica permitido com passo
  pequeno.
- [limitação]
  - 5 sementes e orçamento de 3×10⁴ no WH e no SB;
  - sem correção para comparações múltiplas;
  - a faixa de ruído do CT é larga (−0,41 a +0,25).
- Ajuste de ferramenta: o título da análise passou a usar o nome do
  benchmark. A análise segue reproduzindo o T1 idêntico.
- Fonte: doc 15 §10; `experiments/cac/T2_*.md`.

---

## 2026-11-27 — CAC T4: modelo de impacto, CAC v4 e desenho do T5

- Pedido do usuário: "pode seguir para o T4 e montar o CAC v4".
- [artigo] **Sinal de sobreajuste.** gapOS = log(validação / treino, um
  passo) separa os sistemas em que subir penalidade ajuda (CT, mediana
  0,40) dos sistemas em que prejudica (WH 0,02, SB −0,05).
  - Na validação cruzada deixando o WH ou o SB de fora, o limiar escolhido
    nos outros dois não autoriza nenhuma subida no sistema deixado de fora.
  - O gap em simulação livre falha: autorizaria 77 de 140 ramos do WH, com
    perda.
  - Limiar conservador: 0,15. Fonte: `experiments/cac/T4_FEATURES.md`.
- [artigo] **CAC v4.** O mapa medido substitui o prior fuzzy:
  - β ↑ só com o portão aberto;
  - α ↑ permitido;
  - δ ↑ e γ ↑ bloqueados;
  - ζ, θ e o horizonte livre mascarados;
  - operadores do DE e reinícios com prior levemente negativo (ruído
    medido);
  - horizonte mínimo de 200 gerações após ação de peso.
  - Todos os parâmetros continuam no espaço de ações. O v3 segue disponível.
  - Testes: 43 de 43.
- [limitação] Só três sistemas: o portão separa grupos, não estima um
  limiar fino. Deixando o CT de fora, a regra "quando subir" não pode ser
  aprendida.
- T5 registrado antes de rodar (doc 15 §11.3): v4 contra o A1 sem agente e
  contra o v3, no CT (sementes 21–30) e no WH e no SB (31–35, orçamento
  completo); só validação; critério de não-dano no WH e no SB.

---

## 2026-11-27 — CAC T5: resultado (v4 contra o A1 sem agente e contra o v3)

- 60 de 60 execuções completas; só validação. Análise congelada antes:
  `experiments/cac/T5_RESULTS.md`.
- [artigo] **Critério registrado: não atingido.**
  - CT, fim da busca: v4 −0,151 (8/10 melhores), mas pior que o v3
    (−0,216).
  - WH: dano, +0,205 com 4 de 5 sementes piores.
  - SB: +0,007, com 3 de 5 piores (o limite era 2).
- [artigo] **O portão funcionou como desenhado.** No WH e no SB ele nunca
  abriu (gap entre −0,04 e +0,04) e nenhum peso foi mexido. O dano no WH
  veio de 2 a 8 ações em operadores do DE, medidos como "ruído" só no CT. Um
  efeito médio nulo não quer dizer inofensivo: perturbar a trajetória
  caótica no WH, onde os campeões sem agente são muito parecidos entre
  sementes, quase só pode piorar. (Análise exploratória, não prevista no
  registro.)
- [artigo] **CT:** o campeão da busca melhora em 8 de 10 sementes, mas a
  validação final reportada piora em 8 de 10. É a variância do
  pós-processamento; o A1 roda sem `postProcessGuard`.
- [limitação] 5 sementes no WH e no SB; as conclusões sobre a causa do dano
  são exploratórias.
- Próximos passos possíveis (decisão do usuário), em sementes novas:
  - v4.1, que só age onde há ganho medido;
  - CT com `postProcessGuard`.
- Fonte: doc 15 §12.

---

## 2026-11-27 — CAC v4.1 e desenho do T6 (com `postProcessGuard`)

- Pedido do usuário: "pode seguir com o v4.1 e o postProcessGuard no T6".
- **v4.1** (`measuredOnly`): só oferece braços com ganho medido (β ↑ e α ↑
  com o portão aberto, e o retorno à âncora). Os demais braços precisam de
  evidência positiva na tabela do próprio controlador.
  - Consequência: com o portão fechado, ele não age.
  - Testes: 45 de 45.
- **T6 registrado antes de rodar** (doc 15 §13):
  - sementes novas: CT 71–80, WH e SB 36–40;
  - `cac41_guard` vs `none_guard`, e, no CT, também `none`;
  - no CT, a medida principal passa a ser a validação final reportada;
  - no WH e no SB, o critério é de não-dano.
- Escolha registrada: o v4.1 foi desenhado depois de ver o T5. Por isso ele
  é testado só em sementes que ainda não tinham sido usadas.

---

## 2026-11-27 — Hipótese do usuário: faltam reguladores ou o sinal está errado

- Comentário do usuário: "ou estamos fornecendo os parâmetros errados para
  fazer a análise ou falta reguladores para atuar mas pra mim é nítido que
  uma inteligência ajudando na convergência é ponto positivo e precisamos
  encontrar o que está faltando ou errado".
- Diagnóstico só com dados existentes (T5, braço sem agente, validação):
  - [artigo] **WH limitado pela capacidade.** O campeão atinge ou encosta no
    teto de 39 regressores nas 5 sementes (máximo na história: 39, 39, 39,
    39, 38; K final: 32–39), e o gap ≈ 0 indica que não há sobreajuste. No
    SB, 4 de 5 sementes chegam a 39.
  - Os 16 parâmetros que o controlador pode mudar são todos de dinâmica da
    busca ou pesos de penalidade. Os de **capacidade e classe de modelo**
    (`maxRegressors`, `maxDelay`, `pmax`, `maxTermsPerReg`,
    `denominatorProbability`, `populationSize`) são fixos na configuração.
  - Outros pontos fracos do sinal:
    - cada execução começa com a tabela vazia, e com ≈ 20 decisões por
      execução o controlador não tem como aprender dentro dela;
    - a recompensa vem de uma única trajetória caótica;
    - a validação da busca usa outra convenção de início que a reportada
      (tema do A2).
- Próximo passo proposto: medir a folga de capacidade com teto estático
  maior no WH e no SB (só validação, sementes novas). Se houver ganho,
  tornar a capacidade um regulador do controlador, acionado pelo portão
  (gap ≈ 0 e K no teto → crescer; gap alto → podar).

---

## 2026-11-27 — Reguladores completos: o controlador alcança toda a configuração

- Pedidos do usuário:
  - "isto é um erro o regulador tem que poder ter acesso a tudo o tipo de
    configuração que a ferramenta dispõe … maxRegressors, maxDelay, pmax,
    maxTermsPerReg, denominatorProbability, tamanho da população";
  - "e todas as outras que tiver e se precisar criar mais também, quanto
    mais melhor".
- Desenho: `docs/architecture/16_REGULADORES_COMPLETOS.md`.
- **O controlador passa de 16 para 45 reguladores.** São 29 novos:
  - **capacidade:** `maxRegressors`, `maxTermsPerReg`, `maxDelay`, `pmax`,
    `pmin`, `exponentStep` (só grade igual ou mais fina que 0,5),
    `denominatorProbability`;
  - **busca:** população, elite, mutação de variável, JADE c e p,
    intervalo de imigrantes, hipermutação, estratégia, método de ajuste,
    veto e top-k;
  - **objetivo e currículo:** modo de erro, contribuição mínima da entrada,
    limite de estagnação de fase, papéis das ilhas;
  - **pós-processamento:** podador, refinador, P6, guard;
  - **eventos:** avançar fase, semear a partir do campeão, podar o campeão.
- [artigo] **Ficam fora, com motivo:**
  - divisão dos dados, coluna de saída, normalização (vazamento ou
    comparação inválida);
  - semente, threads;
  - orçamento;
  - `exponentStep` acima de 0,5 e `powerMode` (removeriam os expoentes
    reais).
- [artigo] **O teto de 40 regressores era uma trava de sanidade do núcleo,
  sem estrutura de dados dependente.** O teto de 39 do E3 estava encostado
  nela, então modelos maiores nunca foram testados. A trava agora é 200.
- O atraso máximo configurado passa a ser o teto de lançamento, porque fixa
  a linha comum de pontuação. A nova chave `maxDelayStart` dá o valor
  inicial do regulador.
- **Evento descartado:** `refineChampion` (refino P6 durante a busca) não
  funciona neste núcleo. Ao injetar o modelo refinado, o avaliador reajusta
  os coeficientes por mínimos quadrados e desfaz o refino.
- [limitação] **Defeito encontrado no lado Dart.** O registro de parâmetros
  do serviço usa valores padrão próprios, que não refletem a configuração
  real da execução (por exemplo, γ = 0,01 no registro contra 0 no pacote
  A1).
  - O CAC lê o valor atual primeiro desse registro.
  - Nos T1–T6, isso só afetou braços de descida de γ (rejeitados pelo núcleo
    como "sem mudança") e braços mascarados.
  - Para os reguladores novos, o valor passará a vir do snapshot do núcleo.
- Testes do núcleo no build novo (`cpp/build_cap`): core 96/96, API 92/92
  (26 checagens novas dos reguladores), phase0 11/11.
- **Bit-identidade sem ações contra o `build_dev`:** idêntico no CT
  (3×10⁵ avaliações) e no WH (2×10⁴), pacote A1 com guard, semente 7
  (ignorados só os campos de tempo).
- Cuidado de protocolo:
  - o T6 continua no `build_dev`, intacto;
  - as mudanças em Dart esperam o T6 terminar, porque cada execução roda
    `dart run` a partir do código-fonte.

---

### 2026-11-27 — Resultado do T6 (CAC v4.1 + postProcessGuard)

- **Execução.** T6 concluído sem erros: CT 30, WH 10 e SB 10 execuções,
  sementes novas, só validação. Análise congelada:
  `experiments/cac/T6_RESULTS.md`; doc 15 §14.
- [artigo] **Critério pré-registrado NÃO atendido.**
  - CT, `cac41_guard` vs `none_guard`:
    - fim da busca −0,184 (8/10 melhores);
    - validação final reportada +0,604 (7/10 piores).
  - WH e SB: o portão de sobreajuste nunca abriu e houve 0 ações; as
    execuções ficaram idênticas ao controle (não-dano atendido).
- [artigo] **O `postProcessGuard` sozinho** melhora a validação final do CT
  em 4/10 e nunca piora.
- [limitação] **Diagnóstico exploratório, feito depois da análise
  congelada.**
  - O v4.1 agiu com β↑ e α↑ e produziu campeões menores (K 5–22 contra
    24–34).
  - Esses campeões vencem na convenção de validação da busca (simulação a
    partir do atraso do próprio modelo), mas perdem na convenção reportada
    (simulação a partir de trainEnd − maxDelay).
  - O guard descarta que a causa seja o pós-processamento.
  - O controlador otimiza um sinal que, no CT, discorda da métrica
    reportada: confirma a hipótese do usuário de "sinal errado".
  - Correção candidata, ainda não testada: dar ao controlador, e à escolha
    do campeão, a validação na convenção reportada.

### 2026-11-27 — Controlador em Dart com acesso aos 45 reguladores; correção do doc 16

- **Opção nova `allRegulators` no CAC** (agentes `cac-all`, `cac4-all`,
  `cac41-all`). Com a opção ligada:
  - o controlador oferece todos os reguladores do esquema, menos os de
    pós-processamento, que não têm efeito online;
  - lê o valor atual do snapshot do núcleo, o que corrige o defeito do
    registro com padrões velhos;
  - trata os 3 eventos novos como braços de um disparo.
- **Padrão desligado:** v3, v4 e v4.1 ficam idênticos ao T1–T6.
- **Agente LLM:** a lista de parâmetros e o prompt incluem os reguladores
  novos.
- **Testes:** Flutter 48/48.
- [limitação] **Correção de documentação.** O doc 16 §3.5 listava um evento
  `refineChampion` que nunca foi implementado no núcleo. A linha foi
  removida; são 3 eventos novos e a contagem de 29 reguladores novos está
  certa.
- **Mapa de impacto.** Os reguladores novos continuam sem mapa de impacto.
  O CAC v4.1 não os usa até o T7 medir o efeito.

### 2026-11-27 — Autorização do usuário para continuar sem supervisão

- **Pedido do usuário:** "quando terminar já vou estar dormindo então já
  deixo registrado que você pode continuar já para a próxima etapa e ter
  como meta só parar quando tudo já estiver analisado e implementado
  conforme nossas conversas".
- **Plano:**
  - analisar o T7;
  - montar as regras do CAC v5 a partir do mapa medido;
  - corrigir o sinal de validação (convenção reportada, achado do T6);
  - pré-registrar e rodar a validação (T8);
  - registrar tudo.
- **Restrições que continuam valendo:**
  - sem chamadas pagas;
  - sem uso do teste;
  - builds congelados intactos;
  - commits só em `audit/aegis-1.1.0-wip`.
- **Decisões reservadas ao usuário** (artigo, A2, licenças, LLM pago):
  continuam pendentes.

### 2026-11-27 — Correção do sinal de validação (`validationContext`) e desenho do T6b

- **Achado do T6.** A busca simula o bloco de validação sozinho; o
  relatório simula a partir da cauda do treino e pontua a validação
  inteira.
- **Correção:** nova chave `validationContext` no núcleo (build novo
  `cpp/build_sig`, ignorado pelo git; o `build_cap` do T7 ficou intacto).
  Com ela ligada, a busca e o controlador medem a validação na convenção
  reportada.
- **Verificação:**
  - desligada: bit-idêntica ao `build_cap` no CT (só o relógio difere);
  - ligada e sem pós-processamento: fim da busca = validação reportada
    (0,1332333753 nos dois);
  - testes core, API (com um teste novo) e phase0 passam.
- **T6b**, registrado antes de rodar (doc 15 §15):
  - CT com sementes 91–100, em 1 processo ao lado do T7;
  - WH e SB (sementes 41–45) depois do T7;
  - braços `none_guard`, `none_guard_ctx` e `cac41_guard_ctx`;
  - medida principal: validação final reportada.

- [limitação] **Desvio no T6b, antes de qualquer execução.** Com o T7
  rodando, a memória livre era de 0,7 GB de 7,4 GB, e um sexto processo
  Dart arriscaria derrubar o T7. O T6b passa a rodar depois do T7, com 5
  processos, encadeado automaticamente. Desenho e critérios sem mudança.

### 2026-11-28 — Resultado do T7 (mapa de impacto dos reguladores novos)

- **Execução.** T7 concluído sem falhas: CT 490, WH 130 e SB 130
  execuções, só validação. Doc 16 §8; `experiments/cac/T7_*.md`.
- [artigo] **Capacidade.** O teto de 39 regressores do A1 limita o WH e o
  SB. Teto 79 desde o início, na validação final:
  - WH: −0,215, 4/1 melhores;
  - SB: −0,246, 4/1 melhores;
  - CT: misto.
- [artigo] **População, nos sistemas sem sobreajuste.**
  - −25 melhora: WH 5/0 e SB 4/1 na validação final;
  - +50 piora: WH 0/5 e SB 1/4.
  - rand/1 piora o WH (0/5) e `pmax` −1 piora o SB (0/5).
- [limitação] **Subir o teto durante a busca quase não aumenta o modelo.**
  A inicialização sorteia até o teto, e o crescimento durante a busca é
  lento. Conferido no código, não é defeito.
- [limitação] **CT.** A faixa do placebo é larga (mediana |d| 0,20) e há
  divergências na métrica reportada: nada robusto.
- [limitação] **Inertes.** Elitismo e hipermutação ficaram inertes.
- **Pendente com o usuário (A2).** Mudar o teto do pacote fica como
  recomendação. O teste não foi aberto.

### 2026-11-28 — CAC v5 e desenho do T8 (registrado antes de rodar)

- **CAC v5** (agente `cac5`): v4.1 mais o mapa medido do T7.
  - Com o portão confirmado fechado (sistemas sem sobreajuste), a partir da
    geração 50, oferece uma única redução de população, de 50 para 25: WH
    5/0 e SB 4/1 no T7.
  - Bloqueia população +, rand/1 e `pmax` −.
  - Mascara elitismo e hipermutação.
  - Testes: Flutter, 4 testes novos.
  - Código feito em `.wt/v5`, porque o T6b usa o `lib/` principal. Entra no
    diretório principal antes do T8.
- **T8** (doc 16 §9):
  - sementes novas: CT 101–110, WH e SB 71–80;
  - braços `none` e `cac5`, mais `STATIC_pop25` no WH e no SB;
  - `validationContext` ligado se e somente se o T6b atender o critério 1;
  - critério: WH e SB com mediana < 0 e pelo menos 7/10 melhores; CT sem
    dano.

### 2026-11-28 — T6b concluído: correção de sinal não atende critérios [artigo]

- O T6b completou todas as execuções (CT 30; WH 15; SB 15), sem falhas. Rodei a análise congelada; a saída está em `experiments/cac/T6B_RESULTS.md`.
- **Critério 1 (`validationContext` no pacote): não atendido.**
  - CT: d final mediano +0,039 (4 melhores / 6 piores).
  - SB: 3 de 5 piores; o máximo permitido era 2.
  - WH: −0,005 (3 / 2).
- **Critério 2 (CAC v4.1 com contexto): não atendido.**
  - CT: −0,004 (5 / 5), abaixo do mínimo de 6 sementes melhores.
  - WH e SB: zero ações.
- [artigo] Corrigir a convenção eliminou o dano do CAC no CT (T6: +0,604; T6b: −0,004). O dano do T6 vinha, portanto, do sinal de validação errado. Mas não há ganho detectável.
- [limitação] O CT tem n = 10 e faixa placebo larga.
- **Decisão pela regra registrada antes:** o T8 roda com CTX=0. `validationContext` fica como opção desligada por padrão.

### 2026-11-28 — CAC v5 no diretório principal; T8 iniciado [artigo]

- Apliquei no diretório principal o código do v5 que estava na cópia `.wt/v5`. Commit `3a648df`.
  - flutter test: 52/52 passam. dart analyze: sem problemas.
  - Removi a cópia `.wt/v5`.
- Iniciei o T8 com CTX=0, conforme a regra pré-registrada, porque o critério 1 do T6b não foi atendido.
  - Ordem: CT, WH, SB; 5 processos; `build_sig`.
  - Log: `experiments/results_cac/t8_run.log`.

### 2026-11-28 — T8: critério do CAC v5 ATENDIDO; T9 registrado [artigo]

- O T8 completou todas as execuções (CT 20; WH 30; SB 30), sem falhas. Conferi que o orçamento foi cumprido; o CT é rápido porque a série é curta.
- **CAC v5 vs A1, validação final** (análise congelada, `experiments/cac/T8_RESULTS.md`):
  - WH: −0,072 (8 melhores / 2 piores);
  - SB: −0,141 (9 / 1);
  - CT: −0,033 (6 / 4).
- **O critério pré-registrado foi atendido.** É o primeiro critério de ganho do CAC atendido em sementes novas.
- **Secundário, `STATIC_pop25` vs `none`:**
  - WH: −0,214 (9 / 1);
  - SB: −0,125 (6 / 4).
  - A dose fixa tem efeito parecido. A decisão online não é claramente superior; o valor do controlador está em aplicar a dose só quando o portão confirma que não há sobreajuste.
- [limitação] O mapa e o teste usaram o mesmo orçamento (6×10⁴), com n = 10. O conjunto de teste continua fechado.
- Registrei o T9 antes de rodar (doc 16 §11): WH e SB com orçamento 1,5×10⁵ e sementes 81–90; critério igual ao do T8.
- **Decisão do usuário (A2):** mudar a população ou o teto de regressores do pacote, porque isso altera o pacote A1.

### 2026-11-28 — T9: o ganho do CAC v5 generaliza para orçamento 1,5×10⁵ [artigo]

- O T9 completou todas as execuções (WH 30; SB 30), sem falhas. Saída da análise congelada: `experiments/cac/T9_RESULTS.md`.
- **cac5 vs none, validação final:**
  - WH: −0,087 (10 melhores / 0 piores; teste do sinal p ≈ 0,002);
  - SB: −0,102 (9 / 1; p ≈ 0,02).
  - **O critério pré-registrado foi atendido.**
- **Secundário, `STATIC_pop25` vs `none`:**
  - WH: −0,058 (6 / 4);
  - SB: −0,025 (6 / 4).
  - Com orçamento maior, a decisão online supera a dose fixa.
- [artigo] Juntando T8 e T9: o v5 melhora a validação final em 36 de 40 pares no WH e no SB, com sementes novas e critérios fixados antes, e o CT não piora.
- [limitação] Só validação; n = 10 por condição; o conjunto de teste está fechado.
- Fim do plano autorizado para execução sem supervisão. O que resta depende do usuário:
  - adotar o v5 ou mudar o pacote (A2);
  - estratégia do artigo;
  - quando abrir o teste.

### 2026-11-29 — A2 pré-registrado (decisão do usuário: população 25, teto 79) [artigo]

- **Decisão do usuário (2026-11-29):** "faça o A2 e coloque a população em 25 e o teto em 79 regressores".
- **Pré-registro:** `experiments/a2/A2_PREREG.md`, junto com `run_a2.sh` e `tool/experiments/a2_analysis.dart`.
  - Configuração: a do A1 com `populationSize` = 25 e `maxRegressors` = 79. Sem CAC.
  - Dados, sementes (1–10) e orçamentos iguais aos do A1.
  - Critério principal: A2 contra A1 no teste, no WH e no SB, com razão mediana < 1 e Holm < 0,05 (Wilcoxon exato, unilateral).
  - Secundário: A2 contra 1.1.0, com o gate do A1.
- **Desvio encontrado antes de rodar.** O binário congelado do A1 (`build_a1`) limita `maxRegressors` a 40.
  - Com ele, o A2 rodaria com teto 40, não 79.
  - O A2 usa o `build_sig`. Com a configuração do A1 ele é bit-idêntico ao `build_a1` (CT, semente 7, 3×10⁴; validação 0,06101001726 nos dois) e respeita o teto 79.
  - Registrado no pré-registro (§3.1).
- [limitação] **O teste do WH e do SB já tinha sido aberto no A1.**
  - As mudanças vieram só de validação (T7 a T9), mas escolhidas por quem já conhecia o teste do A1.
  - Não há teste reservado novo. A comparação é confirmatória só no sentido fraco.
- [limitação] A combinação população 25 + teto 79 nunca foi medida.
- **Cegamento:** as métricas de teste ficam sem leitura até as 30 execuções terminarem e o manifesto ser enviado ao git.

### 2026-11-29 — A2: critério principal NÃO atingido (direção favorável; inconclusivo) [artigo]

- O A2 completou as 30 execuções, sem falhas (06:00–10:57).
  - Enviei o manifesto (`548cda9`) antes da análise.
  - A análise congelada rodou uma vez. Saídas: `experiments/a2/A2_RESULTS.md` e `A2_REPORT.md`.
- **A2 contra A1, teste:**
  - WH: razão 0,878 (p 0,042; Holm 0,084);
  - SB: razão 0,911 (p 0,116; Holm 0,116).
  - **Critério não atingido.** O A1 continua como referência; o A2 fica reportado como inconclusivo, com direção favorável.
- **Secundários:**
  - A2 contra 1.1.0: gate atingido (WH 0,177; SB 0,084).
  - Validação, A2 contra A1: WH p 0,010; SB p 0,16.
  - CT pior no teste (razão 1,44; 3 divergências em cada braço).
  - K cerca de 1,8 vez maior e tempo de parede cerca de 2,1 vezes maior no WH e no SB.
- [limitação] O teste já estava aberto desde o A1, e n = 10.
- **Correção de registro.** O filtro do prefixo "Running build hooks" (sed) apagou a linha de título nas saídas de T6b, T8, T9 e A2. Restaurei o título exatamente como os scripts o imprimem; números e tabelas não foram tocados.
  - O título do T9 diz "T8" porque o T9 usa o mesmo script de análise, apontado para outra pasta.

### 2026-11-29 — A3 pré-registrado (decisão do usuário: CAC v5, mais sementes) [artigo]

- **Decisão do usuário:** "faça o A3 com o CAC v5 e mais sementes".
- **Pré-registro:** `experiments/a3/A3_PREREG.md`, junto com `run_a3.sh` e `tool/experiments/a3_analysis.dart`.
  - Braços `none` e `cac5`, ambos no A1 com `postProcessGuard`, CTX=0 (a configuração do T8 e do T9).
  - Executor Dart com a DLL do `build_sig`.
  - Sementes 1–30, três sistemas, orçamentos do A1. São 180 execuções, cerca de 15 h.
- **Critério:** cac5 contra none no teste, no WH e no SB, com razão mediana < 1 e Holm < 0,05.
- **Wilcoxon exato com n = 30:** calculado por programação dinâmica. Conferi contra a enumeração do A1 e do A2 em 200 casos com empates.
- **Verificação prévia:** o executor grava `report.metrics.test`. Conferi com o próprio `est.csv` como teste falso, sem ler o teste real.
- [limitação] O teste do WH e do SB já foi aberto no A1 e no A2. A comparação é confirmatória só no sentido fraco.

### 2026-11-30 — A3: critério principal NÃO atingido (WH sim, SB não) [artigo]

- O A3 completou as 180 execuções, sem falhas (29/11 15:36 a 30/11 04:05).
  - Enviei o manifesto (`1dab601`) antes da análise.
  - A análise congelada rodou uma vez. Saídas: `experiments/a3/A3_RESULTS.md` e `A3_REPORT.md`.
- **cac5 contra none, teste, n = 30:**
  - WH: razão 0,921 (19 melhores / 11 piores; p 0,024; Holm 0,047) → atingido;
  - SB: razão 0,983 (15 / 15; p 0,63) → não atingido.
  - **Critério não atingido**, porque exigia os dois sistemas.
- **Secundários:**
  - Validação: WH p 0,052; SB p 0,35. O efeito do T9 no SB não se repete com 30 sementes.
  - CT: razão 0,889 (19 / 10; p 0,030); divergências 1 contra 5; K 11,5 contra 24,5. Não-dano atendido; a melhora é exploratória.
- [limitação] O teste já estava aberto (A1 e A2).
- [artigo] Com n = 10, a validação superestimou o efeito no SB.

### 2026-11-30 — Análise e proposta: AEGIS-SS, busca simbólica em espaço de estados (doc 17) [artigo]

- **Pedido do usuário:** análise profunda, pesquisa na literatura e proposta embasada, mesmo que disruptiva.
- **Síntese interna, no teste:**
  - WH 9,3 mV contra o melhor publicado 0,24 mV, uma distância de 35–40×;
  - SB 0,33–0,35 mV, já no nível da literatura;
  - CT 0,61–0,71 V, pior que o modelo linear de espaço de estados (0,60).
  - O A2 e o CAC (até −8%) mostram retorno decrescente dentro do NARX.
- **Literatura (fontes no doc 17):** no WH, tudo abaixo de 0,5 mV vem de espaço de estados com base linear inicializada pela BLA e erro de simulação.
  - Exemplos: SUBNET/DS3M 0,24; NL-LFR 0,30; PNLSS 0,42.
  - Os NARX ficam entre 9 e 30 mV (GP-NARX 12,8; TAG-GP 23,5; pNARX 30,5).
  - Não encontrei busca simbólica evolutiva sobre essa topologia.
- **Recomendação:** S-1, AEGIS-SS.
  - Base linear densa de estados (BLA → OE por LM).
  - Não linearidade simbólica evoluída sobre estados e o canal z.
  - LM por erro de simulação.
- **Menor experimento (a pré-registrar):**
  - Portão 0: base linear.
  - Portão 1: NL-LFR/PNLSS denso contra o A1 na validação. Avança se WH ≤ 4,3 mV; abandona se ≥ 8,55 mV.
  - Portão 2: evolução simbólica com 30 sementes.
- **Proposta de teste lacrado novo** a partir de segmentos de treino oficial nunca carregados (WH [65200, 105200); SB [60650, 105712)). Decisão do usuário.
- [limitação] Parte dos números da literatura vem de resumos ([R] no doc 17), não conferidos linha a linha.

### 2026-11-30 — E-SS portões 0 e 1: lacre, implementação e pré-registro (doc 17) [artigo]

- O usuário autorizou seguir com a proposta do doc 17.
- **Lacre de teste novo:** `experiments/sealed/HOLDOUT_SEAL.md`.
  - WH [65200, 105200) e SB multisine [60650, 105712), nunca carregados.
  - O `est_full.csv` do WH existe, mas nenhuma execução o usou.
- **Implementação:** `cpp/tools/ss_core.hpp` + `ss_ident.cpp` (`aegis_ss`) e `ss_tests`, num build novo `cpp/build_ss`.
  - **Desvio das regras de build, com motivo:** não usei o `build_sig` porque os binários dele têm hash nos manifestos do A2 e do A3.
  - Conteúdo: espaço de estados com entradas [u, 1]; base linear por ARX → Ho–Kalman → LM por erro de saída; NL-LFR com polinômio separável em nz canais; LM com sensibilidades exatas.
- **Testes:** todos passam.
  - Sensibilidades contra diferenças finitas: erro 9×10⁻¹¹.
  - Linear de 2ª ordem: recuperação exata.
  - NL-LFR cúbico: 5,7×10⁻¹⁶, contra 0,50 do linear.
- **Ensaio de tempo, só com linhas de treino** (WH [0, 4000) e [4000, 4100)): 0,9 s; linear 44,9 mV; NL-LFR 4,1 mV. Serviu só para dimensionar a grade.
- **Pré-registro:** `experiments/ess/ESS_PREREG.md`, junto com `run_ess.sh` e `ess_analysis.dart`.
  - 18 configurações × 10 sementes por sistema.
  - Seleção pela mediana de V_A.
  - Avança se WH ≤ 4,3 mV e SB ≤ 0,325 mV; abandona se WH ≥ 8,55 mV.

### 2026-11-30 — E-SS portões 0 e 1: AVANÇAR (após corrigir um defeito da análise) [artigo]

- Os portões completaram as 540 execuções. Saídas em `experiments/ess/`.
- **Defeito encontrado ao ler a saída:**
  - o `aegis_ss` grava `train`, `va` e `vb` = 0 quando a simulação diverge (só `val` fica nulo);
  - a análise congelada escolheu no WH uma configuração com 5/10 divergências e decidiu "ABANDONAR" (saída preservada em `ESS_RESULTS_v0_defeito.md`).
- **Correção:** a análise passou a aplicar a regra escrita no pré-registro (§4: divergência = +∞). Nada mais mudou. A decisão se inverte para **AVANÇAR**.
- **Resultados, mediana de 10 sementes:**
  - WH: 1,23 mV contra 8,55 do A1 (razão 0,144); melhor semente 0,33–0,43 mV.
  - SB: 0,192 mV contra 0,309 (razão 0,619).
  - CT: reprovado no portão 0 (base linear 0,96 V); NL-LFR 0,91 V contra 0,43 do A1.
- [limitação] Divergência na validação em configurações grandes; o CT falha nesta forma.
- [artigo] Ajuste de segundos a minutos, contra cerca de 40 minutos do A1.
- **Próximo passo:** portão 2 (busca simbólica), com estabilidade, a correção do `aegis_ss` e primitivas físicas.

### 2026-12-01 — E-SS portão 2: implementação, testes e pré-registro [artigo]

- O usuário pediu para continuar.
- **Implementação:** `cpp/tools/ss_sym.hpp` + `ss2_ident.cpp` (`aegis_ss2`) e `ss2_tests`, no build `cpp/build_ss`. O hash do `aegis_ss.exe` dos portões 0 e 1 não mudou.
  - g simbólica: produtos de fatores sobre z e u; expoente real na base `hybrid`, suavizada perto de 0; `tanh`; denominador.
  - Regra de iterado (P6) nos dois braços; medida principal V_B.
  - Defeito dos zeros na divergência corrigido.
- **Desvio de método antes de rodar.** A busca só sobre o latente do modelo denso reproduzia o polinômio (teste sintético: 0,14 contra 0,14).
  - Foi trocada por busca memética: LM curto por simulação + BIC.
  - Agora o teste sintético dá 0,0031 contra 0,14.
- **Defeito de índice:** falha de segmentação num ensaio, corrigida antes do registro.
- **Testes:** os 5 passam (sensibilidades 5×10⁻¹⁰; equivalência com o portão 1; recuperação de `tanh` e de `z^1.5`).
- **Pré-registro:** `experiments/ess/ESS2_PREREG.md`.
  - Configurações do portão 1, sementes 1–30.
  - Critério: no WH e no SB, SYMB V_B ≤ 1,05 × DENSE, com termos ≤ DENSE.
- Ensaio de tempo só com linhas de treino: 6 min por semente.

### 2026-12-01 — E-SS portão 2: resultados (busca simbólica em g)

- Execução completa (90/90: CT, SB, WH × 30 sementes), sem interrupções. Análise congelada rodada uma vez → `experiments/ess/ESS2_RESULTS.md`; relatório `ESS2_REPORT.md`.
- [artigo] **Critério ATINGIDO no WH e no SB.** Mediana V_B:
  - WH: SYMB 0,351 mV contra DENSE 0,867 mV, com 7 termos contra 8 (23/30 melhores);
  - SB: 0,186 contra 0,190 mV, com 8 termos contra 12 (26/30 melhores; Wilcoxon descritivo p = 0,0001).
  - Melhor semente WH: 0,236 mV (validação).
  - A1 (validação): WH 8,55 mV, SB 0,309 mV.
- [artigo] As estruturas escolhidas usam a gramática nova:
  - `tanh` em 23/24 (WH) e 26/29 (SB);
  - expoente não inteiro em 21/24 e 23/29;
  - denominador em 14/24 e 16/29.
- [limitação] Divergência do SYMB em 6/30 (WH), 1/30 (SB) e 4/30 (CT). Todos os candidatos estavam com `diverged_at_start`: a estrutura vem da busca nas 4000 primeiras linhas e extrapola mal no treino inteiro. Contadas como +∞, pelo pré-registro; o Wilcoxon do WH fica em p = 0,105.
- [limitação] Recuo para o DENSE quando todos os candidatos divergem: ideia posterior aos dados. Não reavalia o portão 2; só entra no A4 se for pré-registrado.
- [limitação] CT: o SYMB piorou (0,737 contra 0,541 V) e sobreajusta (treino 0,09 V). O CT segue fora do escopo nesta forma.
- [limitação] Fatores repetidos do mesmo sinal na gramática (por exemplo `z2^1.5*z2^2.5`): limpeza para o A4.
- Próximo passo: pré-registro do A4 (SYMB com recuo, DENSE e A1; WH e SB lacrados; n = 30). Aguarda o usuário confirmar antes de abrir o lacre, que é de uso único.


### 2026-12-01 — A4: desenho, desenvolvimento e pré-registro (antes de abrir o lacre)

- Usuário: "pode fazer o A4". Desenho em `experiments/a4/A4_PREREG.md`:
  - braços: SYMB com recuo pré-registrado, DENSE e A1 (sementes 1–30; 11–30 novas no A1);
  - dados: segmentos lacrados do WH e do SB;
  - critério: SYMB/A1 ≤ 0,90 com Mann–Whitney/Holm < 0,05, e SYMB ≤ 1,05 × DENSE.
- Binário `aegis_a4`: mesmo `ss2_ident.cpp` com opções desligadas por padrão. Reproduz bit a bit o portão 2 (CT, sementes 1 e 5).
- O avaliador do A1 reproduz exatamente o teste oficial: 20/20.
- [artigo] [limitação] **Achado de desenvolvimento** (WH, trecho livre [25200, 65200), 12 sementes):
  - sem salvaguarda, o NL-LFR denso diverge ou explode em 8/12 num trecho longo novo, porque o z sai da faixa do treino e o polinômio de grau 5 realimenta;
  - o SYMB que não recuou é estável em 7/8.
  - A validação de 4000 amostras não revelava isso.
- Mudança de desenho, antes do lacre:
  - limitação de z à faixa do treino mais uma margem c, escolhida por regra no desenvolvimento: c = 0 no WH e c = 0,1 no SB;
  - no SB, c = 0 piorava 0,20 → 0,24 mV;
  - a medida sem limitação fica como descritiva.
- [limitação] A margem é por sistema, escolhida em dados de desenvolvimento. O A1 não tem salvaguarda equivalente.
- Correção minha antes do registro: SYMB × A1 passa a usar Mann–Whitney (amostras independentes), porque as sementes de métodos diferentes não compartilham nada.


### 2026-12-01 — A4: interrupção por reinício da máquina (desvio registrado)

- O computador reiniciou durante o passo 3 do `run_a4.sh` (A1, sementes 11–30).
- Estado conferido em 2026-12-01 22:00:
  - extração feita, com as conferências de alinhamento aprovadas;
  - manifesto com 1 linha;
  - AEGIS-SS completo: SB 30/30 (18:16) e WH 30/30 (19:01);
  - A1: sementes 11–19 completas nos dois sistemas, 20–30 ausentes;
  - nenhum arquivo truncado.
- Nenhuma métrica do segmento lacrado foi lida.
- Retomada: `experiments/a4/resume_a1.sh` roda só as sementes 20–30, com os mesmos argumentos. Depois, o `run_a4.sh` roda de novo, sem mudança, para o passo 4 (avaliação do A1); ele acrescenta uma segunda linha ao manifesto.


### 2026-12-02 — A4: resultados (confirmação no segmento lacrado)

- Execução completa:
  - AEGIS-SS 30/30 por sistema;
  - A1 com sementes 1–30 (11–30 novas; retomada após o reinício);
  - manifesto enviado antes da análise (adf87f6);
  - análise congelada rodada uma vez → `experiments/a4/A4_RESULTS.md`; relatório em `A4_REPORT.md`.
- [artigo] **CONFIRMADO no WH e no SB.** Medianas no segmento lacrado (n = 30 por braço):

  | | SYMB | DENSE | A1 | SYMB/A1 | p Holm |
  |---|---|---|---|---|---|
  | WH | 0,612 mV | 1,341 mV | 9,807 mV | 0,062 | 4,8×10⁻¹³ |
  | SB | 0,202 mV | 0,207 mV | 0,307 mV | 0,660 | 4,8×10⁻¹³ |

  - A medida a partir da amostra 1000 é igual.
  - SYMB contra DENSE: WH 20/4 sementes melhores/piores; SB 27/2.
  - Portão 2 reproduzido bit a bit: 60/60.
- [limitação] Sem a limitação de z, o DENSE diverge em 15/30 e o SYMB em 7/30 no WH: o ganho no WH depende da salvaguarda fixada no desenvolvimento.
- [limitação] Casos ruins do SYMB:
  - WH semente 18 diverge mesmo com a limitação; hipótese: parte linear instável;
  - SB semente 3 dá 0,85 mV, com `u^7` sem limitação.
- [limitação] O segmento é do mesmo experimento físico; os números não são comparáveis aos de teste da literatura. O CT continua sem confirmação.
- Próximos passos sugeridos (usuário decide):
  - estabilidade garantida de A e limitação de u, que exigem um novo lacre;
  - CT com outra base e um benchmark novo (licença);
  - estratégia do artigo centrada no AEGIS-SS.


## 2026-12-02: A5, passo 1 (estabilidade garantida de A e limitação de u)

Decisão do usuário: "faça o passo 1 com estabilidade garantida e limitação de u" (A4_REPORT.md §4, item 1).

- **Implementação** (`cpp/tools/ss_core.hpp`, `ss_sym.hpp`, `ss2_ident.cpp`; alvo novo `aegis_a5` em `cpp/build_ss`; `aegis_ss2` e `aegis_a4` não recompilados, hashes conferidos):
  - `certify_rho(A, r)`: certificado de ρ(A) < r pela cota de Gelfand ‖(A/r)^(2^t)‖_F < 1 para algum t ≤ 20, por quadrados normalizados. É suficiente; para A muito não normal, é conservador.
  - Com `--rho-max r`, os dois LMs (linear e NL-LFR, inclusive a busca memética) só aceitam um passo se A for certificado. O A inicial do Ho–Kalman é encolhido (×0,995) até ser certificado. Assim todo modelo final tem ρ(A) < r.
  - Com `--u-clip 1`, o u que entra em g também é limitado à faixa do treino ± a mesma margem de z. Só na avaliação, como a limitação de z do A4. No treino, a limitação é a identidade.
  - O JSON passa a guardar os parâmetros dos modelos finais e ρ(A) (A4_REPORT §3.2: faltavam para diagnosticar).
  - Opções desligadas: o `aegis_a5` reproduz o `aegis_a4` bit a bit (CT, sementes 1 e 5).
  - Garantia [artigo]: com ρ(A) < 1 e w limitado, o estado é limitado. w fica limitado quando z e u estão limitados e o denominador não degenera (|1 + D| ≥ 0,1 continua sendo regra de divergência). Ou seja, a simulação não diverge por realimentação.
- **Lacre 2** (`experiments/sealed/HOLDOUT_SEAL.md`, commit 172b566, antes de qualquer ensaio):
  - SB: o registro `Schroeder80mV.csv` do pacote do Silverbox, nunca usado (131 072 amostras). Antes do lacre, foi lido só o perfil de amplitude da entrada; há extrapolação leve (picos ±0,11 contra ±0,09).
  - WH: não sobra dado. Os trechos não usados do registro estão em repouso (perfil só de u). [limitação] O WH só terá desenvolvimento e avaliação descritiva.
- **Desenvolvimento** (`experiments/a5/dev_a5.sh`): `aegis_a5 --rho-max 0.999 --u-clip 1` nas 30 sementes dos segmentos do A4, já abertos (WH e SB), com a configuração do A4. ρmax = 0,999 é a mesma constante que a inicialização linear já usava; não foi ajustada.


### A5, desenvolvimento, variante 1 (`--rho-max`, rejeição de passos do LM): falhou no WH [limitação]

- **Resultado nos segmentos do A4** (30 sementes, já abertos; `experiments/results_a5/dev_v1_rhomax`):
  - **WH: piora forte.**
    - O V_B do SYMB foi de 0,24 a 2,5 mV no A4 para 0,7 a 47 mV.
    - O DENSE fica com V_B ≈ 47 mV em todas as sementes. No segmento, o DENSE dá 41,9 mV em todas, e o SYMB tem mediana em torno de 15 mV.
    - O LM linear "converge" (222 iterações) num modelo ruim.
  - **SB: ρ ≈ 0,97, a restrição nunca ativa.** As diferenças vêm só da limitação de u.
    - A semente 3 continua em 0,845 mV: a limitação de u **não** corrige esse caso, porque o u do segmento do A4 está na faixa do treino.
- **Diagnóstico** (WH sementes 1 e 18 sem restrição, `aegis_a5` com as opções desligadas):
  - semente 1: modelo final estável (ρ ≈ 0,913);
  - semente 18: modelo final **instável** (ρ estimado 1,025; o DENSE 1,010). Confirma a hipótese do A4_REPORT §3.2.
  - O caminho da otimização no WH passa por iterados com ρ(A) > 0,999. Rejeitar esses passos trava o LM num mínimo ruim.
- **Mudança de desenho (antes de qualquer pré-registro):**
  - variante 2, `--rho-select 0.999`: a otimização fica livre, e a estabilidade certificada vira **condição de admissibilidade** na regra do iterado (como a não divergência), para o DENSE e para cada candidato simbólico;
  - o binário da variante 1 foi guardado (`aegis_a5_v1.exe`, 326bbd0a…). O código atual reproduz a variante 1 com `--rho-max`;
  - com as opções desligadas, o código continua idêntico bit a bit ao A4 (CT, sementes 1 e 5).


### A5, desenvolvimento, variante 2 (`--rho-select`, estabilidade também na base da busca): troca um caso ruim por dois [limitação]

- **Resultado no segmento do A4, WH:**
  - a semente 18 passou de divergente (A4) para **0,59 mV**;
  - a 22 foi de 5,0 para 0,48 mV, a 29 de 0,89 para 0,58 e a 5 de 0,71 para 0,46;
  - a 17 piorou (1,12 → 1,45 mV). As demais ficaram iguais ou quase iguais.
- **Novo defeito:** as sementes 4 e 21 ficaram **sem modelo**.
  - O DENSE não tem nenhum iterado certificado: inclusive o iterado 0, que é o modelo linear, comum a todas as sementes, não é certificado a 0,999.
  - A busca simbólica partiu então do último iterado, que diverge, e todos os candidatos dão `diverged_at_start`.
  - No A4, essas sementes davam 0,59 e 0,90 mV.
- **SB:** igual ao A4 em 29/30 sementes (ρ ≈ 0,97). A semente 22 recuou para o DENSE (0,207 mV, igual à do A4). A semente 3 continua em 0,845 mV.
- **Diagnóstico** (sementes 4 e 21 sem restrição): o DENSE final é instável (ρ estimado 1,009 e 1,012), mas o **SYMB final é estável** (0,914 e 0,923). A estabilidade só precisa decidir os modelos finais.
- **Mudança para a variante 3** (padrão com `--rho-select`; `--rho-base 1` reproduz a variante 2; binário guardado em `aegis_a5_v2.exe`, b960d49f…):
  - a base da busca simbólica é o iterado DENSE do A4 (sem a condição);
  - a condição de estabilidade vale para os iterados dos candidatos simbólicos e para o DENSE reportado e de recuo;
  - com as opções desligadas, continua idêntico bit a bit ao A4 (CT, sementes 1 e 5).


### A5, desenvolvimento, variantes 3 e 4, e pré-registro

- **Variante 3** (estabilidade só nos modelos finais; base da busca = A4):
  - WH igual ao A4 em 27/30 sementes;
  - a 29 melhora (0,89 → 0,58 mV) e a 22 um pouco (5,00 → 4,91);
  - a **18 fica sem modelo**: todos os candidatos a partir da base do A4 são instáveis, e o DENSE também;
  - SB idêntico ao A4 nas 30 sementes.
- **Variante 4** = 3 + resgate. Se não sobrar modelo final estável, a busca simbólica é refeita uma vez a partir do último iterado DENSE.
  - Só a semente 18 do WH foi resgatada: 0,590 mV, ρ ≈ 0,916.
  - Na semente 4, a variante 4 é idêntica à 3. Com as opções desligadas, continua idêntica bit a bit ao A4 (CT 1 e 5).
  - WH no segmento do A4: mediana 0,584 contra 0,612 mV; nenhuma falha (A4: 1 divergência); casos ruins (> 2× a mediana) 5 contra 6.
  - Binários guardados: `aegis_a5_v1/v2/v3.exe`. Variante 4: `aegis_a5.exe` e5559095….
- **[limitação]**
  - No WH, as variantes foram escolhidas no próprio segmento do A4, e o resgate foi desenhado depois de ver a semente 18. O ganho no WH é de desenvolvimento.
  - No SB, a restrição não ativa (ρ ≈ 0,97). A semente 3 (0,85 mV) **não** é corrigida pelo passo 1: não vem de u fora da faixa nem de instabilidade.
- **Pré-registro** `experiments/a5/A5_PREREG.md`. A confirmação é no lacre 2 (SB Schroeder), com três braços:
  - **S5:** a variante 4;
  - **S4:** o A4 congelado;
  - **A1:** os 30 modelos do SB.
  - Critério da mudança, todos exigidos:
    - **C1:** S5 sem divergência;
    - **C2:** mediana do S5 ≤ 1,05 × a do S4;
    - **C3:** casos ruins do S5 ≤ os do S4.
  - Replicação contra o A1, separada: razão ≤ 0,90 e Mann–Whitney p < 0,05.
  - Análise (`a5_analysis.dart`) testada a seco só com dados de desenvolvimento.


### A5, resultados (lacre 2, SB Schroeder80mV): mudança CONFIRMADA (sem efeito no SB), replicação contra o A1 REPLICADA

- Execução sem desvio. Manifesto 15199a0. Análise rodada uma vez (`experiments/a5/A5_RESULTS.md`).
- **Medianas no lacre 2** (n = 30): S5 0,282 mV; S4 (A4) 0,282; DENSE 0,371; A1 0,443.
  - S5/A1 = 0,635, Mann–Whitney p = 3,2×10⁻¹⁵. [artigo] Segundo trecho nunca visto em que o AEGIS-SS supera o A1 e o denso no SB.
  - Pior caso: SYMB 0,41 mV; DENSE 3,3 mV; A1 1,32 mV.
- **C1–C3 atingidos, mas o S5 é praticamente igual ao S4:**
  - ρ(A) entre 0,966 e 0,970, a restrição nunca ativa e não houve resgate;
  - a limitação de u muda o erro em menos de 0,01%.
  - [limitação] O passo 1 só tem evidência no WH, que é de desenvolvimento.
- **A semente 3**, pior caso do SB no A4, dá 0,249 mV no Schroeder.
- **[limitação] A limitação de z custa 5% no Schroeder:** mediana 0,2685 sem limitação contra 0,2815 mV com c = 0,1. Mas, sem limitação, 1 semente (17) diverge. O compromisso sob extrapolação de amplitude continua em aberto.
- Relatório: `experiments/a5/A5_REPORT.md`.


## 2026-12-02: passo 3, estratégia do artigo centrada no AEGIS-SS [artigo]

- Usuário: "faça o passo 3, estratégia do artigo centrada no AEGIS-SS". Documento: `docs/paper/ESTRATEGIA_ARTIGO_AEGIS_SS.md`. Ele substitui as seções 1–3 e 7 de `IFAC_JSC_PREPARACAO.md`.
- **Tese:** o gargalo do NARX evolutivo era a representação. Evoluir só a g simbólica dentro de um NL-LFR com base BLA reduz o erro em uma ordem de grandeza no WH e é mais robusto que o NL-LFR denso.
- **Contribuições sustentadas:** K1 método; K2 ganho sobre o A1 nos lacres 1 e 2; K3 simbólico contra denso; K4 custo (cerca de 6 min contra cerca de 40 min por semente); K5 protocolo pré-registrado.
- **Pendente:** K6, comparação com a literatura nos testes oficiais.
- [limitação] **Levantamento do que cada teste oficial já viu:**
  - o WH `test.csv` e o SB `test_arrow` nunca foram usados por uma execução do AEGIS-SS (só pelo A1);
  - o SB `test_multisine` foi usado no desenvolvimento do A4 (escolha de c) e só pode ser descritivo;
  - o CT já foi visto por todos.
- **Proposta A6, não iniciada, depende do usuário:** S5 congelado nos testes oficiais (mediana de 30 e semente escolhida pela validação), com um braço exploratório opcional de dados completos.
- **Afirmações vetadas até o A6:**
  - estado da arte;
  - interpretabilidade física (só "forma fechada compacta");
  - generalidade (o CT falha);
  - ganho medido da estabilidade certificada.
- **Periódico:** IFAC-JSC (recomendado se o WH oficial ficar acima de cerca de 0,5 mV) ou L-CSS (se ficar ≤ 0,45 mV). Decidir depois do A6.


### 2026-12-02 — A6: pré-registro (testes oficiais, com braço de dados completos) [artigo]

- Usuário: "pode fazer o A6 com o braço de dados completos".
- Desenho em `experiments/a6/A6_PREREG.md`:
  - S5 congelado (`aegis_a5.exe` e5559095…, as mesmas opções do A5), sementes 1–30;
  - braços confirmatórios: WH `test.csv` e SB `test_arrow`, que nenhuma execução do AEGIS-SS tinha visto;
  - descritivos: SB `test_multisine` (usado no desenvolvimento do A4) e CT;
  - A1 reavaliado nos três testes, sem reajuste.
- **Braço de dados completos:**
  - WH `est_full.csv` (100 mil, 80/20);
  - SB `est.csv` + `holdout_a4.csv` = multisine [40650, 105712) (65 062, 80/20), gerado pelo `run_a6.sh` com conferência de linhas.
  - Só muda o tamanho dos dados.
- **Critério:**
  - P1: WH std/A1 ≤ 0,50;
  - P2: SB arrow std/A1 ≤ 0,90;
  - os dois com Mann–Whitney exato e Holm sobre 2 testes, p < 0,05.
  - Os braços full, o multisine, o CT e a literatura são descritivos.
  - A tabela de literatura foi fixada no pré-registro.
- **Modelo único:** a semente com o menor erro de validação, com o seu erro de teste.
- **Ensaio a seco da análise:** só com dados já abertos (`results_a5/dev`, A1 no segmento do A4). Funciona, e a reprodução do V_B dá 30/30 nos mocks.
- [limitação] O WH `test.csv` já tinha sido aberto pelo projeto (A1). A mudança para espaço de estados foi decidida conhecendo o erro do NARX nesse teste, mas nada do AEGIS-SS foi ajustado nele.


### 2026-12-03 — A6: execução concluída, com 2 desvios registrados

- Todos os braços estão completos, 30/30. Manifesto: `experiments/a6/MANIFEST_A6.txt` (linhas do `MANIFEST.jsonl` + SHA-256 de cada resultado). Ele foi enviado antes da análise.
- **Desvio 1 (WH-full, semente 24):**
  - na primeira passagem (2026-12-02 23:14), o processo caiu com `std::bad_alloc`: faltou memória com 6 treinos de 100 mil amostras em paralelo;
  - no mesmo intervalo, o `xargs` do cygwin registrou uma falha de `fork`;
  - o log foi preservado em `log_24_badalloc_first.txt`;
  - a semente foi refeita sozinha pelo `run_a6.sh`, que é retomável, sem mudança de argumentos (2026-12-03 06:38, 1353 s);
  - o treino é determinístico; a falha foi de recurso, não do método;
  - nenhuma métrica de teste foi lida antes.
- **Desvio 2 (fora do protocolo):** com o disco cheio (99%), os resultados antigos fora do git foram compactados a pedido do usuário em `experiments/archives/*.tar.gz`, com conferência do número de arquivos:
  - `results_cac`, `results_perf`, `results`, `results_a3` e `results_archive`;
  - esses dados não entram no A6.


### 2026-12-03 — A6: resultados (testes oficiais): WH CONFIRMADO, SB arrow NÃO CONFIRMADO [artigo]

- Análise congelada rodada uma vez → `experiments/a6/A6_RESULTS.md`; relatório em `A6_REPORT.md`.
- [artigo] **P1, WH `test.csv`: CONFIRMADO.** S5 std 0,505 mV contra A1 9,72 mV (razão 0,052, p Holm 1,7×10⁻¹⁷).
  - Com dados completos (descritivo), a mediana é 0,345 mV.
  - O modelo escolhido pela validação (semente 7, simbólico, 6 termos) dá **0,247 mV**, no nível do SUBNET 0,241 [C].
  - Denso: 1,36 / 0,69 mV.
- [artigo] [limitação] **P2, SB `test_arrow`: NÃO CONFIRMADO.** S5 0,885 mV contra A1 0,477 mV.
  - Causa: a limitação de z e u com c = 0,1. A entrada do arrow vai até 0,149, contra 0,093 no treino.
  - Varredura posterior, só diagnóstica: c = 0 dá 2,82 mV; c ≥ 0,25 dá 0,244 mV; sem limitação, 0,246 mV com 4 divergências.
  - Não dá para separar o efeito da limitação de u do de z.
- **Descritivos:**
  - SB multisine: S5 0,202 / 0,199 mV, contra A1 0,338;
  - CT: S5 mediana 0,436 V, escolhido 0,313 V, contra LTI SS 0,600 e pNARX 0,417 (teste já visto por todos).
- [limitação] Com dados completos, no WH, o recuo sobe para 12/30 e há 1 divergência mesmo com a limitação. O treino leva cerca de 43 min por semente.
- **Estratégia atualizada** (`ESTRATEGIA_ARTIGO_AEGIS_SS.md` §9):
  - o WH ganha número comparável com a literatura;
  - o arrow entra como resultado negativo obrigatório;
  - a L-CSS fica viável;
  - corrigir a limitação exige outro benchmark, porque o SB e o WH não têm mais dado nunca visto.


### 2026-12-03 — A7: itens 1 e 2 (desenvolvimento) e item 3 (licenças) [artigo]

- Usuário: "pode fazer os itens 1 e 2 e o 3 olhar as licenças e apresentar um modelo que nos atenda".
- **Item 1, extrapolação linear de g** (`--extrap lin`): fora da faixa do treino, w = g(s_c) + ∇g(s_c)·(s − s_c), em vez de g constante (trava).
  - A derivada é exata: `term_eval` já calcula o gradiente, e o denominador entra pela regra do quociente.
  - A trava continua a ser reportada ao lado, e há uma varredura de margens nas duas formas.
- **Item 2** (`--n-sub-frac f`): a busca simbólica usa max(4000, f·treino) linhas.
  - Motivo: com dados completos, 50 de 90 candidatos do WH divergiam já no início do refinamento, contra 37 de 90 com 16 mil amostras.
- `--holdouts`: vários conjuntos de avaliação sem retreinar.
- [limitação] **Desvio de ambiente:** a pasta `C:\SourceCode\MSYS2`, com o compilador de todos os builds anteriores, não existe mais (provavelmente removida na limpeza do disco).
  - O `aegis_a7` foi compilado em `cpp/build_a7` com o GCC 16.1.0 do WinLibs (mesma versão, outra distribuição).
  - Com as opções novas desligadas, ele reproduz exatamente o `aegis_a5`: JSON idêntico ao do A6 no SB semente 1 (arrow) e no CT semente 5.
  - Nenhum binário congelado foi recompilado.
- **Desenvolvimento** (`experiments/a7/dev_a7.sh`), só em dados já abertos:
  - SB e WH com 16 mil amostras, sementes 1–30, com extrapolação linear;
  - SB com dados completos (sementes 1–30) e WH com dados completos (sementes 1–12), com a busca sobre 20% do treino.


### 2026-12-03 — Lacre 3: WH com ruído de processo (WH-PN)

- Usuário: "pode baixar o WH-PN e fazer o lacre 3".
- Baixei o `WienerHammersteinFiles.zip` do 4TU (CC BY-SA 4.0). O tamanho confere com o publicado. SHA-256 em `experiments/sealed/HOLDOUT_SEAL.md`, seção "Lacre 3".
- **Teste oficial (`WH_TestDataset.csv` e `.mat`) lacrado:** não foi extraído nem aberto; o hash foi calculado em fluxo.
- Extraí só a estimação de exemplo, o README e os PDFs de descrição.
- **Achado para o desenho:** a estimação de exemplo tem 10 realizações separadas (2 períodos de 4096 cada), não um registro contínuo.
  - O AEGIS-SS hoje treina num registro único com x0 estimado.
  - É preciso ou concatenar as realizações (com transitório nas junções) ou ajustar com várias realizações (mudança de código).
  - A decisão vai para o pré-registro, usando só dados de estimação.
- Há mais medições de estimação no pacote (varredura, senos, triângulos, multisine combinado); ficam no zip.
- [limitação] O README avisa que as colunas podem ter defasagem de 1 amostra entre si.


### 2026-12-03 — A8: preparação do WH-PN e rascunho do pré-registro

- Usuário: "pode concatenar as realizações e seguir com o pré-registro".
- `tool/experiments/a8_prepare.dart estimation`: as 10 realizações concatenadas em `processed/wh_process_noise/est.csv` (81 920 linhas, SHA-256 62f868d7…).
  - Regra fixada antes de qualquer ajuste: treino = realizações 1–8, validação = 9–10.
  - O RMS da entrada é igual nas 10 realizações (0,758 V).
- O `extract` do teste só roda depois do commit do pré-registro final, pelo `run_a8.sh`. Ele identifica as colunas só pelo cabeçalho.
- `experiments/a8/A8_PREREG.md` em **rascunho**: a configuração é a do WH, sem ajuste. Ficam pendentes do desenvolvimento A7 a escolha entre trava e extrapolação linear como braço principal e o uso de `--n-sub-frac`.
- **Desvio operacional no A7-dev:**
  - o primeiro lançamento não foi encerrado por completo e rodou junto com o segundo (12 processos, acima do teto de 6);
  - os dois foram encerrados com `taskkill`;
  - o desenvolvimento recomeçou numa execução única, em `results_a7/dev2`;
  - `results_a7/dev` (parcial, inválido) ficou no disco: a remoção foi bloqueada pela verificação de segurança e fica para o usuário.
- Literatura do WH-PN [R]: SMC temperado 0,014 (varredura) e 0,015 (multisine); Deep SSM 0,050 e 0,059. Unidade não declarada nos resumos.


### 2026-12-03 — A7: extensão linear limitada (`--extrap-cap`), desvios e limpeza de disco

- **Resultado desfavorável do A7 (dev2), extensão linear sem limite:** no WH padrão (teste oficial), c = 0 dá mediana 0,485 mV mas **7/30 divergências**, contra 0,505 mV e 0 divergências com a trava. No SB arrow a linear ganha (0,891 → 0,265 mV, 0 div). [artigo][limitação]
- **Mudança de desenvolvimento (só dados abertos):** `--extrap-cap M` limita o deslocamento da tangente a M × (faixa do treino) além da borda; w fica limitado. A varredura M ∈ {0,1; 0,25; 0,5; 1; 2} é emitida como `sweepCap` em cada registro. Binário `aegis_a7` reconstruído em `cpp/build_a7` (SHA-256 668dfcfa…); com as opções desligadas é idêntico ao `aegis_a5` (SB semente 1 conferida).
- Rodada `experiments/a7/dev_a7b.sh` → `results_a7/dev3` (sb_std e wh_std, 30 sementes cada). A escolha de M será por regra nos dados abertos: nenhuma divergência no WH padrão e manter o ganho no SB arrow.
- **Desvios registrados:** 7 sementes sb_std do dev2 (7, 14, 20, 22, 23, 27, 30) falharam com `std::bad_alloc` com o disco cheio; logs renomeados `log_N_badalloc.txt` e reexecutadas sem mudança (30/30). A pasta `results_a7/dev` (parcial inválida, lançamentos sobrepostos) não foi apagada pelo agente; cabe ao usuário removê-la.
- **Limpeza de disco (autorizada pelo usuário):** conteúdo de `AppData\Local\Temp` apagado, exceto a pasta `claude` (em uso) e 15 itens travados (0,17 GB); conteúdo de `C:\Temp` apagado (4,39 GB). Espaço livre: 10,56 GB.

### 2026-12-03 — A7 concluído: escolhas para o A8 (só dados abertos)

- Rodada dev3 (sb_std e wh_std, 30/30 cada, sem falhas). Com a extensão linear **limitada**, o SYMB não diverge em nenhum M: WH padrão 0,4851 mV com 0 div (sem limite: 7/30 div; trava 0,5053 com 0 div); SB arrow 0,264–0,266 mV com 0 div (trava 0,885). [artigo]
- **Escolha por regra:** M = 0,1. Todos os M cumprem a regra (sem divergência no WH, ganho mantido no SB arrow); o desempate pelo menor M fica mais perto da trava e é o melhor para o DENSE. `--n-sub-frac 0.2` adotado (item 2, dev2).
- O DENSE fica pior com a extensão (WH 2,31 contra 1,36 mV com a trava); no A8 o comparador será o DENSE com trava, a regra mais forte dele. [artigo]
- [limitação] O SB arrow e o teste do WH já estavam abertos; escolher M neles tira desses registros o valor confirmatório para a extensão. A confirmação fica para o A8.
- Ensaio da análise do A8 (`a8_analysis.dart --dry`) nos dados do dev3: roda e produz as tabelas e o critério sem veredito. Relatório em `experiments/a7/A7_DEV.md`.
- Semente de teste do pipeline A8 só nos dados de estimação do WH-PN (sem teste, `results_a8/smoke`), para conferir que o treino roda antes de congelar.

### 2026-12-03 — A8 suspenso antes do congelamento: o pipeline degenera para o modelo linear no WH-PN (só estimação; teste lacrado)

Três execuções de teste do pipeline, só com os dados de estimação (`results_a8/smoke`, treino nas realizações 1–8, validação nas 9–10). Escala de y: 0,1336 V.

| execução | checkpoint do DENSE | V_B do DENSE | V_B do SYMB | resultado |
|---|---|---|---|---|
| semente 1, configuração do rascunho | 0 de 53 | 0,0934 | — | os 3 candidatos divergem; recuo para o DENSE com g = 0 (modelo linear) |
| semente 2, idem | 0 de 53 | 0,0934 | — | idem |
| semente 1, `--rho-select 0` (sem certificação) | 1 de 53 | 0,0922 | 0,0924 | g simbólica não trivial; melhora de cerca de 1 % sobre o linear |

- V_B = 0,0934 (cerca de 12,5 mV) é o modelo linear: igual nas duas sementes.
- **Leitura:** o refinamento não linear por erro de saída diverge na simulação livre da validação a partir do 2º checkpoint (último iterado: V_B nulo).
  - O único checkpoint não linear admissível (o 1) não passa na certificação ρ < 0,999.
  - A validação tem ruído de processo, que domina o erro: o ganho possível de um modelo não linear sobre ela é pequeno, e a escolha por validação perde poder.
- **Consequência:** rodar o A8 com a configuração do rascunho compararia, na prática, modelos lineares. O congelamento foi suspenso e a decisão foi levada ao usuário. [limitação][artigo]

### 2026-12-03 — Desenvolvimento do A8 (só estimação do WH-PN) e congelamento do pré-registro

Decisão do usuário: "Desenvolver antes".
- **Pontuação limitada da validação** (`aegis_a8 --score-bounded 1`, binário só de desenvolvimento em `cpp/build_a7`, SHA-256 a0d34095…; desligada, idêntica ao `aegis_a7`: SB semente 1 igual byte a byte, salvo os tempos). **Sem efeito**: os mesmos checkpoints e V_B. Resultado negativo registrado.
- **Diagnóstico por checkpoint** (`--diag-ck 1`): a partir do 1º checkpoint, ρ(A) ≈ 1,0015 (o linear tem 0,9986); a simulação livre diverge cerca de 500 amostras depois do fim do treino. A causa é a instabilidade de A, não g.
- **`--rho-max 0.999`** (certificação durante o LM, opção do A5): sementes 1 e 2 sem divergência, A certificada, sem recuo. V_B do DENSE 0,0926 e 0,0923, contra 0,0934 do linear; SYMB 0,0935 e 0,0924. Também foi testado 0,9999 (V_B semelhantes), não escolhido: 0,999 é o limite já registrado.
- [limitação] Na validação com ruído de processo, o ganho não linear visível é de cerca de 1 %.
- **Pré-registro A8 congelado** com `--rho-max 0.999` como desvio documentado (§3.1). Binário do A8: o `aegis_a7` (668dfcfa…), sem mudança. O código-fonte agora também contém as opções de desenvolvimento do `aegis_a8`, desligadas por padrão.

### 2026-12-03 — A8: 1ª execução parada na extração (desvio do §2, sem dados lidos)

- O `run_a8.sh` parou na proteção prevista: o cabeçalho do teste é `r,,u,,y,,fs,` (duas colunas sem nome por sinal), e os nomes não separam multisine e varredura. Nada foi impresso além do cabeçalho. O manifesto não foi gravado e nenhum treino rodou.
- O README e a descrição oficial (PDF) não dão a ordem das colunas.
- **Correção (desvio registrado, fixada sem olhar valores):** dentro do par u (colunas 2–3) e do par y (4–5), a varredura é a coluna com exatamente 64 161 linhas preenchidas (um período, item 4 do README); a outra é o multisine. Qualquer outro caso para. O script imprime só os tamanhos das colunas.

### 2026-12-03 — A8: 2ª parada na extração e emenda posicional (§7 do pré-registro)

- A regra estrutural (varredura = 64 161 linhas) falhou: as quatro colunas têm 16 384 linhas. Foi impresso só o número de linhas.
- Busca na documentação pública (README, PDF oficial, página do 4TU, loader `nonlinear_benchmarks`): nenhuma fonte dá a ordem das colunas.
- **Emenda §7:** teste 1 = colunas (2, 4), teste 2 = (3, 5). Q1 e Q2 são simétricos nos dois testes; só o rótulo da comparação descritiva com a literatura se perde. [limitação]
- Nenhum critério, configuração ou braço mudou.

### 2026-12-04 — A8 concluído: Q1 NÃO CONFIRMADO, Q2 CONFIRMADO

- 30/30 sementes, sem falhas (`results_a8/symb`, manifesto `aa2402c`). A análise congelada rodou uma vez → `A8_RESULTS.md`; relatório em `A8_REPORT.md`.
- **Q1 (SYMB-lin < DENSE-trava nos dois testes): não confirmado.** [artigo]
  - Teste 1: 36,8 contra 37,7 mV (razão 0,977, p Holm 0,30).
  - Teste 2: 28,2 contra 24,8 mV (razão 1,138; o DENSE é melhor).
- **Q2 (≤ 2/30 divergências): confirmado**, 0/30 nos dois testes. Sem limitação: 1/30 e 10/30. [artigo]
- A extensão linear não se confirmou: igual à trava no teste 1, ligeiramente pior no teste 2. [artigo][limitação]
- **Literatura:** o AEGIS-SS fica entre o SMC temperado (14–15, supondo V) e o Deep SSM (50–59). [limitação]
  - O ruído de processo domina; o AEGIS-SS não tem modelo de ruído.
  - Transitório: no teste 2, 17,5 mV a partir da amostra 1000.
- A tese do artigo precisa ser restringida aos sistemas sem ruído de processo. Decisão do usuário.

### 2026-12-04 — A9: modelo de ruído (opção 2, com expoentes reais), desenvolvimento

Pedido do usuário: "Faça o 2 mas com os termos com expoentes reais que é o nosso diferencial".
- **Implementação:**
  - `cpp/tools/ss_ekf.hpp` e binário `aegis_a9` (`cpp/build_a7`), com a opção `--noise-ml 1`. Desligada, o resultado é idêntico ao do `aegis_a7` (SB semente 1, salvo os tempos).
  - EKF no estado aumentado, verossimilhança concentrada na escala, LM com Jacobiana por diferenças finitas em threads.
  - Parâmetros refinados juntos: o modelo inteiro, o ruído e **os expoentes não inteiros**, cada um no intervalo entre seus inteiros.
- **Resultados** (sementes 1–4, só estimação; testes do WH-PN já abertos, só descritivos; `experiments/a9/A9_DEV.md`): **desfavoráveis**.
  - v1 (ruído nos estados): o modelo sem ruído diverge.
  - v2 (ruído colorido em z): a NLL melhora, mas a simulação piora (mediana do SYMB no teste 1: 35,3 → 41,5 mV).
  - v3 (híbrido + escolha pela simulação na validação): volta ao modelo por erro de saída, sem mudança. [limitação][artigo]
- **Leitura:** o gargalo é a validação ruidosa, que não mede a simulação sem ruído. Proposta ao usuário: validação pela média dos 100 períodos da varredura senoidal do pacote.
- **Desvio de regra (registrado):** um comando chamou `python3 -` por engano. O processo ficou esperando entrada, não executou código nenhum e foi encerrado (TaskStop).

### 2026-12-04 — A9: varredura média como validação quase sem ruído (lacre 4)

- Decisão do usuário: "sim, siga com a média dos períodos da varredura".
- **Lacre 4** (commit `b0cb900`, antes de qualquer extração): todas as outras medições adicionais do WH-PN ficaram lacradas para a confirmação do A9, com hashes calculados em fluxo e valores não lidos. São elas: combinado, fade-out, senos, triângulos 1 e 2, entrada zero. A varredura `WH_SineSweepInput_meas.csv` foi liberada para desenvolvimento. [artigo]
- Extração (`tool/experiments/a9_prepare.dart`), pela regra fixada no lacre: períodos 2–100, média de u e y, 64 161 linhas, sem compensar o deslocamento de 1 amostra. SHA-256 de `sweep_avg.csv`: `c26b85ba…`.
- **Falha registrada:** a 1ª versão lia o membro por `Process.start('unzip')` dentro do Dart e travou por 10 min sem consumir CPU. Encerrei o processo, extraí o membro para o diretório temporário da sessão, conferi o SHA-256 e passei a ler o arquivo. Com isso a extração levou 5 s.
- Ruído: por período, 42,6 mV; o que sobra na média é estimado em **4,3 mV**. O desvio de cada período em relação à média fica estável entre 41,3 e 43,4 mV nos períodos 1 a 100, sem deriva.
- **[limitação] Regime de amplitude diferente.**
  - Entrada da varredura: valor eficaz 2,44 V, picos de −3,53 a 3,58 V, amplitude quase constante.
  - Estimação: 0,76 V eficaz, picos de −2,99 a 3,31 V.
  - A saída da varredura (−0,363 a 0,373) passa cerca de 12% da faixa da estimação (−0,313 a 0,332).
  - A varredura do teste oficial tem 0,71 V eficaz (documentação).
  - Ou seja, a validação nova mede simulação sem ruído, mas **com extrapolação**. Ela favorece modelos que extrapolam bem e pode não representar o regime do teste.
- `aegis_a9` ganhou a opção `--ml-select-file F`: o checkpoint do ajuste com modelo de ruído é escolhido pelo RMSE de simulação em F, com a métrica dos testes (rmseLin). O checkpoint 0 é o modelo EO, e a pontuação de cada checkpoint fica no JSON (`selTrace`). Desligada, nada muda. Binário recompilado: `366dc79f…`.
- Nota: o `aegis_a8.exe` foi recompilado em 03/12 às 21:48, durante a checagem de equivalência do A9. O A8 não depende dele: usou o `aegis_a7` (668dfcfa, intacto).
- Rodada v4 (sementes 1–4): trajetória da v2 (só NLL) com o checkpoint escolhido pela varredura média; a varredura também entra como holdout descritivo.

### 2026-12-04 — A9 v4: resultado (desfavorável)

- Na varredura média, **todos** os modelos (EO e ML, DENSE e SYMB) saem do domínio do treino: as latentes z chegam a 10²–10⁷, contra cerca de ±5 a ±30 no treino. O RMSE fica entre 250 e 1335 mV, pior que prever zero (a saída tem 211 mV eficazes). A simulação sem limitação diverge em 6 de 8 casos.
- A escolha pela varredura fica no checkpoint 0 (o modelo EO) em 7 de 8 casos; no outro, empata. Os testes (já abertos, só descritivo) não mudam.
- Conclusão: a varredura de 2,44 V eficaz mede só extrapolação e não serve para decidir o modelo de ruído. O modelo de ruído com expoentes reais segue sem evidência a favor. [artigo] [limitação]
- **Defeito de relatório corrigido:** com uma escolha externa (v3 por simulação, v4 pela varredura), o campo `nllVal` do ML recebia a pontuação da escolha em vez da NLL. As conclusões da v3 não usaram essa coluna. Corrigido em `ss_ekf.hpp`; `aegis_a9` agora tem sha `0269492d…`.
- Próximo passo possível, que depende do usuário: liberar `WH_SineInput_meas` do lacre 4 (senos periódicos em 5 amplitudes, com média por período e amplitudes dentro da faixa do treino) como validação quase sem ruído no regime certo. O resto do lacre 4 continua reservado para a confirmação.

## Pendências e decisões do usuário (atualizado em 2026-11-27)

- ~~Resultado do A1 e abertura dos testes do WH e do SB~~ feitos em 2026-11-26.
- ~~Estratégia do artigo~~: centrada no AEGIS-SS (2026-12-02, `ESTRATEGIA_ARTIGO_AEGIS_SS.md`). Pendentes: A6 (testes oficiais), periódico, destino do material NARX/CAC.
- CAC: T5 e T6 concluídos (critério não atingido em ambos; T6: sinal de validação da busca discorda da métrica reportada no CT). Dart com acesso aos 45 reguladores feito. T7 (mapa de impacto dos reguladores novos) em execução desde 2026-11-27 14:04, build_cap, 5 processos.
- A2 candidato: alinhar a validação da busca com a reportada e proteger o
  pós-processamento (problema do CT).
- Licenças dos dados WH/SB, agente LLM pago.
