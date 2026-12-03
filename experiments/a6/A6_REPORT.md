# A6: relatório (AEGIS-SS nos testes oficiais, com braço de dados completos)

Data: 2026-12-03.
- Pré-registro: `A6_PREREG.md` (commit 2d54f7a).
- Manifesto: `MANIFEST_A6.txt` (f48458e), enviado antes da análise.
- Resultados brutos: `A6_RESULTS.md`, gerados uma vez.

**Desvios:**
- WH-full, semente 24: o processo caiu por falta de memória (`std::bad_alloc`, 6 treinos de 100 mil amostras em paralelo). A semente foi refeita sozinha, sem mudança; o log da falha está preservado.
- Os resultados antigos fora do git foram compactados por falta de disco; não entram no A6.

## 1. Decisões pré-registradas

| | S5 std | A1 | razão | p Holm | Resultado |
|---|---|---|---|---|---|
| **P1: WH `test.csv`** | **0,505 mV** | 9,722 mV | 0,052 | 1,7×10⁻¹⁷ | **CONFIRMADO** |
| **P2: SB `test_arrow`** | **0,885 mV** | 0,477 mV | 1,855 | 1,0 | **NÃO CONFIRMADO** |

## 2. Leitura honesta

### 2.1 WH: o resultado forte

| Braço (n = 30) | mediana | melhor | escolhido pela validação | divergências |
|---|---|---|---|---|
| S5 std (16 mil amostras) | 0,505 | 0,278 | 0,388 | 0 |
| **S5 full (80 mil de treino)** | **0,345** | 0,246 | **0,247** | 1 |
| DENSE std / full | 1,360 / 0,687 | | 0,776 / 0,458 | 4 / 0 |
| A1 (NARX) | 9,722 | 8,365 | 8,509 | 0 |

Valores em mV.

- **O modelo escolhido pela validação**, com dados completos, é a semente 7. É **simbólico** (sem recuo), tem 6 termos, e dá **0,247 mV** no teste oficial.
  - Isso é o nível do SUBNET (0,241 [C]).
  - Fica abaixo do NL-LFR (0,30 [S]) e do PNLSS (0,42 [S]).
  - A não linearidade tem forma fechada:
    - `w1 = (0,598 z1² − 0,00317 z1⁵) / (1 + 0,0122 z1³ tanh(z1)^0,5)`;
    - `w2 = 0,110 z2² + 0,00322 z2³ + 0,0938 z2² tanh(z2)^0,5`.
- **A mediana de 30 sementes com dados completos (0,345 mV)** também fica abaixo do PNLSS e perto do NL-LFR.
- **O simbólico supera o denso** nos dois tamanhos de dados (0,505 contra 1,360; 0,345 contra 0,687).
- **Dados completos ajudam:** 20/10 sementes melhores/piores, razão 0,683, Wilcoxon descritivo p = 0,050.
- **[limitação]** A comparação com a literatura é indicativa:
  - nós excluímos as 50 primeiras amostras e estimamos x0 nelas;
  - os números [S] não foram conferidos na fonte;
  - o braço full é descritivo;
  - "escolhido pela validação" não usa o teste, mas é um modelo único. A mediana é a medida robusta.
- **[limitação]** Com dados completos:
  - o recuo para o denso sobe de 6/30 para 12/30, porque a busca simbólica continua nas 4000 primeiras linhas;
  - 1 semente diverge mesmo com a limitação (contra 0 no std);
  - sem a limitação, divergem 11/30 no std e 5/30 no full;
  - o treino leva cerca de 43 min por semente, contra 12,5 min no std (com 6 processos em paralelo).

### 2.2 SB arrow: o critério falhou, por causa da limitação

- O `test_arrow` tem entrada até **0,149**, contra 0,093 no treino: 60% acima da faixa a partir da amostra 28 035.
- **A limitação pré-registrada (z e u, c = 0,1) corta a extrapolação:** 0,885 mV, contra 0,477 mV do A1, que não tem limitação.
- **Erro por margem, descritivo e posterior** (calculado no próprio teste, **não pode ser usado para escolher**):

  | Margem c | 0 | **0,1 (registrada)** | 0,25 | 0,5 | 1 | sem limitação |
  |---|---|---|---|---|---|---|
  | S5 std, mediana (mV) | 2,82 | **0,885** | 0,244 | 0,244 | 0,246 | 0,246 |
  | divergências | 0 | 0 | 1 | 0 | 0 | 4 |

- Com margem larga ou sem limitação, o S5 ficaria em cerca de 0,245 mV: metade do A1 e no nível do PNLSS (0,26 [S]). Mas isso só se sabe olhando o teste. **O resultado confirmatório é NÃO CONFIRMADO, e fica assim.**
- **É a limitação do A5 §3.1 levada ao extremo.**
  - No Schroeder (u 20% acima da faixa), a limitação custou 5%.
  - No arrow (60% acima), custa 3,6×.
  - A margem c = 0,1 foi escolhida no `test_multisine`, que fica dentro da faixa.
  - **Não é possível separar** o efeito da limitação de u (nova no A5) do de z: a varredura aplica a mesma margem aos dois.
- **Com dados completos:** 0,790 mV, com 2 divergências. A faixa de u do treino sobe só para 0,101.

### 2.3 Descritivos

- **SB multisine** (usado no desenvolvimento do A4):
  - S5 0,202 mV (std) e 0,199 mV (full), contra A1 0,338;
  - abaixo do SUBNET (0,36 [C]) e do GP-NARX (0,418 [C]);
  - não é confirmatório.
- **CT** (todos os métodos já viram este teste):
  - S5 mediana 0,436 V;
  - escolhido pela validação 0,313 V (semente 8, simbólico, 4 termos);
  - DENSE 0,408 V;
  - o A1 deu 0,712 V;
  - o LTI SS do DCE dá 0,600 V e o pNARX 0,417 V.
  - O AEGIS-SS, que tinha ido mal na validação do portão 2, não fica pior que as referências no teste. **[limitação]** Sem confirmação; a cauda é longa (pior semente 2,34 V).
- **Reprodução:** WH std = desenvolvimento do A5 em 30/30; SB std = lacre 2 em 30/30; arrow = multisine em 30/30 nos dois tamanhos (V_B idêntico).

## 3. O que isto muda para o artigo

1. **O WH passa a ter número comparável com a literatura:**
   - mediana de 30, com dados completos: 0,345 mV;
   - modelo escolhido pela validação: 0,247 mV, com g de 6 termos em forma fechada;
   - no teste oficial, nunca visto pelo AEGIS-SS;
   - e o ganho sobre o A1 está confirmado (0,505 contra 9,72 mV no std).
   - Isso sustenta a **IEEE L-CSS** (estratégia §4: WH ≤ 0,45 mV) ou um artigo longo com número forte.
2. **A limitação de z e u sob extrapolação de amplitude é um defeito real do método,** demonstrado num teste confirmatório.
   - Tem de entrar no artigo como resultado negativo.
   - A correção (margem adaptativa, ou limitação só quando ρ(A) não é certificado) precisa de dados novos para ser confirmada. O SB não tem mais nenhum: o arrow agora foi visto.
3. **O SB fica com:**
   - dois lacres confirmatórios a favor (A4 e A5);
   - um teste oficial contra (arrow);
   - o multisine descritivo a favor.

## 4. Pendências (decisão do usuário)

- **Periódico:** com o WH em 0,25–0,35 mV, a L-CSS fica viável.
- **Corrigir a limitação sob extrapolação de amplitude:**
  - não resta dado de SB nem de WH nunca visto;
  - um estudo confirmatório exigiria outro benchmark (por exemplo, o EMPS ou outro do nonlinearbenchmark.org; licença a decidir).
- **Atualizar `ESTRATEGIA_ARTIGO_AEGIS_SS.md`** com estes números (feito neste mesmo commit, §2 e §5).
