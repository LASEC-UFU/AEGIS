# Estratégia do artigo centrada no AEGIS-SS

Data: 2026-12-02.
- **Decisão do usuário:** "faça o passo 3, estratégia do artigo centrada no AEGIS-SS" (A4_REPORT §4; A5_REPORT §4).
- **Este documento substitui** as seções 1–3 e 7 de `IFAC_JSC_PREPARACAO.md`, que tratavam do NARX supervisionado por agentes. As seções 0, 9 e 10 daquele arquivo (periódico, material suplementar, referências dos benchmarks) continuam válidas.
- **Origem dos números:**
  - [M] medido por nós, com o arquivo de origem;
  - [C] conferido na fonte primária;
  - [R] lido de resumo, sem conferência;
  - [P] pendente, depende de um experimento ainda não feito.

## 0. Recomendação em uma frase

O artigo apresenta o **AEGIS-SS** como método: uma busca memética que evolui uma não linearidade **simbólica** g dentro de um modelo NL-LFR de espaço de estados, com base linear inicializada pela BLA. A evidência é um **protocolo pré-registrado com dados lacrados**.

As duas comparações centrais são:
- contra o próprio NARX evolutivo, que mostra o teto da representação;
- contra o NL-LFR denso (polinomial), que isola o efeito da parte simbólica.

A comparação com a literatura só entra depois de um experimento ainda não feito nos testes oficiais (A6, §5). Esse experimento depende de decisão sua.

## 1. Tese e contribuições

**Tese.** Na identificação não linear de blocos com dinâmica linear dominante, o gargalo da busca evolutiva de estruturas é a **representação**, não o otimizador.
- Trocar o NARX entrada–saída por um NL-LFR de espaço de estados, e evoluir só a não linearidade estática de baixa dimensão, reduz o erro de simulação em uma ordem de grandeza no Wiener–Hammerstein.
- Em comparação com o NL-LFR denso, o g simbólico é mais preciso no WH e mais robusto fora da faixa do treino.

**Contribuições que os dados atuais sustentam:**

| # | Contribuição | Evidência | Estado |
|---|---|---|---|
| K1 | **Método:** NL-LFR com g simbólica (produtos de z e u com expoentes reais, `tanh`, denominador racional), busca memética (LM curto por simulação + BIC), regra de iterado por validação, recuo para o denso, estabilidade certificada de A (cota de Gelfand) e limitação de z e u | `ss_core.hpp`, `ss_sym.hpp`, `ss2_ident.cpp`; testes `ss_tests`, `ss2_tests` | pronto |
| K2 | **Ganho sobre o NARX evolutivo**, confirmado em dados lacrados | A4: WH 0,612 contra 9,807 mV (razão 0,062); SB 0,202 contra 0,307 mV (0,660); p Holm 4,8×10⁻¹³ [M, `A4_RESULTS.md`]. A5: SB, registro separado, 0,282 contra 0,443 mV (0,635), p 3,2×10⁻¹⁵ [M, `A5_RESULTS.md`] | pronto |
| K3 | **Simbólico contra denso na mesma topologia** | A4, WH: 0,612 contra 1,341 mV, 20/4 sementes melhores/piores. A4, SB: 0,202 contra 0,207 mV, 27/2. A5, Schroeder: 0,282 contra 0,371 mV, com pior caso de 0,41 contra 3,3 mV. Sem limitação, no WH, o denso diverge em 15/30 e o simbólico em 7/30 [M] | pronto |
| K4 | **Custo** | Cerca de 6 min por semente no WH, contra cerca de 40 min do A1, ambos numa thread (WH semente 1: linear 38 s, denso 162 s, simbólico 159 s) [M, `results_a5/dev`] | pronto, precisa de tabela |
| K5 | **Protocolo:** pré-registro com commit antes de abrir cada lacre; análise congelada rodada uma vez; resultados desfavoráveis, interrupções e desvios publicados | `HOLDOUT_SEAL.md`, `*_PREREG.md`, manifestos, `DIARIO_PESQUISA.md` | pronto |
| K6 | **Comparação com a literatura nos testes oficiais** | WH `test.csv` e SB `test_arrow` nunca foram vistos pelo AEGIS-SS | **[P] A6** |

**O lugar inédito (doc 17, §2):** a busca de 2026-11-30 não encontrou programação genética ou busca simbólica evolutiva sobre a não linearidade de um NL-LFR ou PNLSS. Os vizinhos mais próximos são:
- o PNLSS (monômios densos);
- o NL-LFR (polinômio ou rede);
- o GRS (ajuste estático do latente inferido);
- o SS-KAN (interpretável, 11,4 mV no WH [R]);
- o TAG-GP (NARX evolutivo, 23,5 mV [C]).

Antes da submissão, refazer essa busca, incluindo SINDy com controle e regressão simbólica em espaço de estados. **[a verificar]**

## 2. O que o artigo NÃO pode afirmar (até o A6)

1. **Que o AEGIS-SS alcança ou supera o estado da arte.**
   - Os lacres saíram de registros de estimação, não dos testes oficiais.
   - O treino usa 16 mil amostras, não o conjunto completo.
   - Os números de lacre (WH 0,612 mV) **não são comparáveis** aos de teste da literatura (SUBNET 0,24; NL-LFR 0,30; PNLSS 0,42 mV).
2. **Que o modelo é "interpretável" em sentido físico.**
   - A g tem cerca de 8 termos [M], mas a gramática gera fatores repetidos (`z1^1.5*z1^3`) e potências de `tanh`.
   - A afirmação possível é **"forma fechada compacta"**, com o número de termos e parâmetros. Não é "recupera a física".
3. **Que o método funciona em geral.**
   - O CT falhou em todas as formas: a base linear reprovou no portão 0, e no portão 2 o simbólico ficou em 0,737 contra 0,541 V do denso [M].
   - Dois sistemas físicos não sustentam generalidade.
4. **Que a estabilidade certificada melhora o método em dados novos.**
   - No SB ela não ativa; no WH o efeito é só de desenvolvimento (A5).
   - Ela entra como **garantia de projeto**, não como ganho medido.
5. **Que supervisão por agentes ou o CAC ajudam.** Não ajudaram de forma confirmada (A2, A3, T5–T9).
6. **Que a margem de limitação de z é uma regra geral.**
   - Foi escolhida por sistema, em desenvolvimento: WH c = 0, SB c = 0,1.
   - No Schroeder, ela custa 5% (A5 §3.1).

## 3. Estrutura do manuscrito

| Seção | Conteúdo | Fonte |
|---|---|---|
| 1 Introdução | O teto do NARX evolutivo: WH 9–30 mV na literatura (TAG-GP, GP-NARX, pNARX [C]) e 9,3 mV no nosso A1. A família de estados com base BLA chega a menos de 0,5 mV. Pergunta: uma g simbólica evoluída nessa família mantém a precisão e ganha compacidade e robustez? | doc 17 §1–§2 |
| 2 Trabalhos relacionados | PNLSS, NL-LFR, GRS, SUBNET/DS3M, SS-KAN, NARX evolutivo; regressão simbólica em identificação **[a verificar]** | doc 17 §2; `02_LITERATURA.md` |
| 3 Modelo | x⁺ = Ax + B[u,1] + Ew; y = Cx + D[u,1] + Fw; z = C_z x + D_z[u,1]; w = g(z,u); gramática de g; estabilidade certificada (cota de Gelfand) e limitação de z e u; proposição de limitação do estado, com hipóteses (ρ < 1, z e u limitados, \|1+D\| ≥ 0,1) | `ss_core.hpp`, `ss_sym.hpp`, A5_PREREG §2 |
| 4 Algoritmo | ARX → Ho–Kalman → OE por LM (base linear); NL-LFR denso por LM com sensibilidades exatas; busca memética sobre g; regra de iterado; recuo; resgate | ESS e ESS2 PREREG; A5_PREREG |
| 5 Protocolo | Benchmarks; divisão temporal; lacres (o que, quando e com qual hash); pré-registro; medidas; testes (Mann–Whitney/Wilcoxon exatos, Holm); n = 30 | `HOLDOUT_SEAL.md`, PREREGs |
| 6 Resultados | 6.1 Portões em validação (linear, denso, simbólico). 6.2 **A4: confirmação no lacre 1.** 6.3 **A5: registro separado + estabilidade.** 6.4 **[P] A6: testes oficiais e literatura.** 6.5 Custo. 6.6 Estruturas encontradas (frequência de `tanh`, expoentes não inteiros, denominador; exemplos de g). 6.7 **CT: resultado negativo** | ESS/ESS2/A4/A5 RESULTS |
| 7 Discussão | Por que o simbólico é mais robusto fora da faixa (tanh e expoentes < grau 5); o papel da limitação de z; quando o método falha (CT: estado inicial, saturação dura, 1024 amostras) | relatórios |
| 8 Limitações | §2 deste documento + lista do §6 | |
| 9 Conclusão | | |
| Apêndice / suplemento | A1–A3 e CAC em 1 página ("ajustar a busca NARX rendeu ≤ 8%"); variantes do A5 que falharam; defeito da análise dos portões 0 e 1 e sua correção; diário completo | `DIARIO_PESQUISA.md` |

**Tabelas e figuras:**

| Item | Conteúdo | Estado |
|---|---|---|
| T1 | Benchmarks, divisões, lacres (com hash) | dados prontos |
| T2 | Medianas [min, max] e divergências por braço: lacre 1 (WH, SB), lacre 2 (SB) | pronto |
| T3 | **[P]** Teste oficial: AEGIS-SS (mediana de 30 e semente escolhida pela validação) contra A1 e literatura [C] | A6 |
| T4 | Custo por estágio e por semente | pronto, a montar |
| T5 | Frequência dos componentes da gramática e número de termos | pronto (ESS2) |
| F1 | Diagrama do NL-LFR e do laço de busca | a desenhar |
| F2 | Distribuição por semente (SYMB, DENSE, A1) nos lacres | a gerar dos JSON |
| F3 | g(z) simbólica contra polinômio denso, dentro e fora da faixa do treino: mostra a extrapolação | a gerar (C++ ou Dart; sem dado novo) |
| F4 | Saída medida contra simulada (WH) | **[P]** A6 |

## 4. Periódico

| Opção | A favor | Contra |
|---|---|---|
| **IFAC Journal of Systems and Control** (recomendado) | Artigo longo, cabem o protocolo e os resultados negativos; acesso aberto; modelo `elsarticle` já em `paper/manuscript.tex` | Menor visibilidade na comunidade de benchmarks que a IEEE L-CSS |
| IEEE Control Systems Letters (6 páginas, opção de apresentação no CDC) | Onde saíram NL-LFR (Floren 2025), GRS (2026) e SS-KAN (2025) [R]; leitores certos | 6 páginas não comportam o protocolo; exige número competitivo no teste oficial (A6) |
| Automatica (brief paper) | Prestígio | Pede contribuição teórica que não temos |

**Recomendação:**
- **IFAC-JSC** se o A6 deixar o WH oficial acima de cerca de 0,5 mV, porque aí a contribuição é o método mais o protocolo.
- **L-CSS** se o A6 ficar no nível do PNLSS ou do NL-LFR (≤ 0,45 mV), porque aí há um número curto e forte para mostrar.
- Nos dois casos, o material completo vai num repositório com DOI.
- O Guide for Authors continua a ser conferido à mão (`IFAC_JSC_PREPARACAO.md` §0).

## 5. Experimento que falta: A6, avaliação nos testes oficiais (proposta, não iniciado)

**Por que é preciso:** sem o A6, o artigo não se compara com nenhum número publicado (K6).

**O que cada teste oficial já viu [M]:**

| Teste | Visto por | Pode ser usado como |
|---|---|---|
| WH `test.csv` | A1 (NARX). **Nunca por uma execução do AEGIS-SS** | confirmatório para o AEGIS-SS, com a ressalva de que o projeto conhecia o número do NARX ao mudar de representação |
| SB `test_arrow` (inclui extrapolação de amplitude) | A1. **Nunca pelo AEGIS-SS** | confirmatório; também testa a margem c = 0,1 sob extrapolação |
| SB `test_multisine` | A1 e o **desenvolvimento do A4** (escolha de c) | só descritivo |
| CT `test` | todos | só descritivo (resultado negativo) |

**Desenho proposto (a pré-registrar antes de rodar):**
- **S5 congelado** (`aegis_a5.exe` e5559095…, as mesmas opções do A5), sementes 1–30, treino em `est.csv` (igual ao A4 e ao A5). O treino é retreinado de forma determinística; a reprodução já foi verificada 30/30.
- **Medidas:**
  - (a) mediana de 30;
  - (b) a semente com o menor V_A (escolha só pela validação), com o número reportado no teste. É o número comparável ao "melhor modelo" da literatura.
- **Critério (proposta):**
  - WH: S5/A1 ≤ 0,5 e Mann–Whitney p < 0,05;
  - SB arrow: S5/A1 ≤ 0,90.
  - A posição em relação à literatura é **descritiva**, sem critério.
- **Braço exploratório opcional:** S5 treinado com todo o conjunto de estimação oficial (WH 100 mil; SB cerca de 65 mil).
  - É a condição da literatura.
  - Muda só o tamanho dos dados, não a estrutura nem os parâmetros.
  - Custo estimado: cerca de 30 min por semente no WH. Com 6 processos, cerca de 3 h [E].
- **Custo do braço principal:** cerca de 1–1,5 h com 6 processos [E].
- **Risco a declarar:**
  - o WH `test.csv` é de uso único para o AEGIS-SS;
  - um resultado ruim precisa entrar no artigo do jeito que vier.

## 6. Limitações a declarar (lista para a seção 8)

1. Dois sistemas físicos (WH, SB); o CT falha.
2. Os lacres 1 e 2 vêm dos mesmos experimentos físicos que o treino. O lacre 2 é uma medição separada; o lacre 1 é um trecho do mesmo registro.
3. Treino com 16 mil amostras (WH, SB), não o conjunto completo.
4. A margem de limitação de z foi escolhida por sistema, em desenvolvimento. Ela custa 5% sob extrapolação de amplitude (Schroeder). O A1 não tem salvaguarda equivalente.
5. Recuo para o denso em 6/30 (WH, A4): parte dos "modelos simbólicos" do WH é o denso.
6. O ganho no WH depende da limitação de z (sem ela, 7/30 divergências no simbólico e 15/30 no denso).
7. A garantia de estabilidade é condicional, e o seu efeito em dados novos não foi medido.
8. O desenvolvimento do A5 teve 4 variantes, 3 delas descartadas.
9. Defeito da análise dos portões 0 e 1 (zeros na divergência), corrigido antes da decisão e publicado.
10. Configuração (nx, nz, grau) escolhida em validação, por sistema.
11. Parte dos números da literatura é [R]; conferir linha a linha antes de citar.

## 7. Título e resumo provisórios (em inglês, para o manuscrito)

Títulos possíveis:
1. *Evolving symbolic nonlinearities in nonlinear LFR state-space models: a pre-registered study on the Wiener–Hammerstein and Silverbox benchmarks*
2. *From NARX to state space: memetic symbolic search of the static nonlinearity in NL-LFR system identification*

Resumo (números do A6 pendentes):

> Evolutionary structure search for NARX models stalls an order of magnitude
> above state-space methods on benchmarks whose dynamics are dominated by
> linear blocks. We move the search into a nonlinear linear-fractional
> (NL-LFR) state-space model: a dense linear part initialised from the best
> linear approximation, and a static nonlinearity g whose closed form, built
> from products of real powers, tanh and rational terms, is evolved by a
> memetic search with simulation-error Levenberg–Marquardt refinement. A
> certified bound on the spectral radius and bounded nonlinearity inputs
> guarantee a bounded state. All evaluations were pre-registered and run
> once on sealed data. On a sealed Wiener–Hammerstein segment the symbolic
> model reaches a median free-run error of 0.61 mV over 30 seeds, against 9.8 mV
> for an evolutionary NARX method and 1.34 mV for a dense polynomial NL-LFR;
> on two sealed Silverbox records it reduces the NARX error by 34–37%. On the
> official test sets it reaches [A6]. Identification takes minutes per seed.
> The method fails on the Cascaded Tanks benchmark, and we report this together
> with all negative results.

## 8. Decisões que são suas

1. **Rodar o A6** (abre o WH `test.csv` e o SB `test_arrow` para o AEGIS-SS, uso único), com ou sem o braço de dados completos.
2. **Periódico:** IFAC-JSC ou L-CSS. Recomendo decidir depois do A6.
3. **O que fazer com o material NARX, agentes e CAC:**
   - recomendado: um apêndice de 1 página neste artigo;
   - alternativa: uma nota separada de resultados negativos.
4. **Autoria, financiamento e declaração de uso de IA generativa:** a Elsevier e a IEEE exigem a declaração.
5. **Licença dos dados e do código** no repositório público.

## 9. Atualização depois do A6 (2026-12-03)

Fonte: `experiments/a6/A6_REPORT.md`.

**O K6 está feito.** No teste oficial do WH, que o AEGIS-SS nunca tinha visto:
- mediana de 30: 0,505 mV (16 mil) e 0,345 mV (dados completos);
- modelo escolhido pela validação: 0,388 e **0,247 mV**. Este último é simbólico, com g de 6 termos;
- A1: 9,72 mV. **P1 CONFIRMADO.**

**O §2.1 muda.** Agora o artigo pode dizer que, no WH e com os dados completos, o AEGIS-SS fica no nível dos melhores resultados publicados:
- SUBNET 0,241 [C], NL-LFR 0,30 [S], PNLSS 0,42 [S];
- com uma não linearidade em forma fechada.

Deve dizer isso com as ressalvas de protocolo (x0 nas 50 primeiras amostras; números [S] por conferir). Continua vetado dizer "supera o estado da arte".

**Resultado negativo novo e obrigatório no artigo:**
- no SB `test_arrow`, com extrapolação de amplitude, a limitação pré-registrada (c = 0,1) leva o S5 a 0,885 mV, contra 0,477 do A1. **P2 NÃO CONFIRMADO.**
- A varredura posterior (0,244 mV com c ≥ 0,25) só entra como diagnóstico, nunca como resultado.

**Periódico:** o WH ficou em ≤ 0,45 mV, então vale a regra do §4: a **IEEE L-CSS** fica viável. Mesmo assim, o resultado negativo do arrow e o protocolo pedem espaço. Ou a L-CSS com material suplementar extenso, ou o IFAC-JSC. A escolha é do usuário.

**O CT deixa de ser só negativo.** No teste, a mediana é 0,436 V e o escolhido é 0,313 V, contra 0,600 V do LTI SS e 0,417 V do pNARX. Continua descritivo, porque todos os métodos já viram esse teste.
