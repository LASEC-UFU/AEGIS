# Proposta: AEGIS-SS — busca simbólica em espaço de estados com base linear

Data: 2026-11-30. Documento de proposta: **nada aqui foi executado**. Cada
número traz a origem:
- **[M]** medido por nós;
- **[C]** conferido na fonte primária;
- **[R]** lido de resumo de terceiros, sem conferência linha a linha;
- **[E]** estimativa;
- **[H]** hipótese.

## 0. Recomendação

**Trocar a topologia do modelo de NARX entrada–saída por espaço de
estados.**
- Uma **base linear densa** de espaço de estados é inicializada pela
  aproximação linear (BLA, *best linear approximation*) e ajustada por erro
  de simulação.
- A busca evolutiva simbólica do AEGIS passa a procurar **só o termo não
  linear**, escrito sobre os estados e a entrada, e não sobre atrasos.
- O ajuste final é Levenberg–Marquardt por erro de simulação, que já existe
  no núcleo.

A forma é a de um NL-LFR / PNLSS esparso:
- `x(k+1) = A x + B u + E w`
- `y = C x + D u + F w`
- `w = g(z, x, u)`, com g simbólica e evoluída, e `z = C_z x + D_z u`.

**Principal motivo.**
- No WH, todos os métodos publicados abaixo de 0,5 mV usam essa família de
  topologia [C/R]. Os NARX ficam presos entre 9 e 30 mV:
  - o nosso fica em 9,3 mV [M];
  - GP-NARX 12,8 mV [C];
  - pNARX 30,5 mV [C];
  - TAG-GP, o método mais parecido com o AEGIS, 23,5 mV [C].
- Os nossos próprios experimentos mostram que, dentro do NARX, os ganhos
  acabaram:
  - o A2 dobrou a capacidade e ganhou cerca de 10% [M];
  - o CAC, regulando a busca, ganhou de 0% a 8% [M].
- O gargalo é a **representação**, não o otimizador.

## 1. O que já aprendemos

### 1.1 Onde estamos (teste, unidades originais)

| | WH (mV) | SB multisine (mV) | CT (V) |
|---|---|---|---|
| 1.1.0 | 46,1 | 3,78 | 0,661 |
| A1 | 9,32 | 0,349 | 0,712 |
| A2 (população 25, teto 79) | 8,18 | 0,318 | 1,023 |
| A3, `none` / `cac5` (n = 30) | 9,72 / 8,95 | 0,338 / 0,332 | 0,685 / 0,609 |
| **Melhor publicado** | **0,24** (SUBNET; DS3M) [C] | **0,23–0,36** (DS3M 0,23 [R]; NL-LFR 0,33 ± 0,02 [R]; SUBNET 0,36 [C]) | **0,18–0,30** (grey-box 0,18–0,19 [C/S]; CT-SUBNET 0,22 melhor / 0,30 média [C]) |
| Distância ao melhor publicado | **35–40×** | **≈ 1–1,5×** | **2–3×** |

Fontes: [M] em `experiments/a1`, `a2` e `a3`; literatura em
`02_LITERATURA.md` e §2.

### 1.2 O que os resultados sustentam

1. **O maior salto veio de capacidade + critério de simulação** (1.1.0 → A1):
   5× no WH e 11× no SB, com K subindo de 4–7 para 28–34 [M].
   - Mais capacidade dentro do NARX rende pouco: o A2 ganhou de 9% a 12%,
     inconclusivo, custou o dobro do tempo e piorou o CT [M].
   - Isso é compatível com um **teto da representação** NARX esparsa
     [H, forte].
2. **Regular a busca rende pouco.** CAC v1–v5: o melhor efeito confirmado é
   −8% no WH (A3). No SB foi nulo com n = 30, apesar de 9/10 com n = 10 [M].
   - O ASIA chegou perto do estado da arte no CT trocando a **classe de
     modelo**, não hiperparâmetros [C].
3. **O SB já está no nível da literatura** (0,33–0,35 contra 0,23–0,36).
   - O SB é um oscilador de Duffing de segunda ordem. Ele tem
     representação NARX polinomial compacta e exata, e é onde o AEGIS
     funciona [M + física conhecida].
4. **O WH é onde perdemos por ordens de grandeza.**
   - O sistema é LTI → estático → LTI, com filtros de terceira ordem
     (6 estados).
   - Um NARX polinomial finito não representa de forma compacta uma
     não linearidade seguida de dinâmica linear. O campeão do A1 (WH,
     semente 1) mostra o sintoma: 34 termos com potências fracionárias
     espalhados por atrasos de 1 a 37, e só alguns atrasos lineares de y
     (k−1, k−8, k−11) [M].
   - O AEGIS gasta o orçamento **escolhendo atrasos um a um** para montar
     uma dinâmica linear de sexta ordem, que um ajuste denso resolve por
     mínimos quadrados [H, forte].
5. **O CT perde até para o modelo linear de espaço de estados**: 0,61–0,71 V
   contra 0,60 [M/C].
   - O CT tem estado inicial desconhecido, transbordamento (saturação dura)
     e só 1024 amostras.
   - A física é de 2 estados com termos √x (Torricelli). Isso está
     **dentro** da gramática do AEGIS (expoente 0,5), mas sobre **estados**,
     não sobre atrasos [H].
6. **A busca é cara:** cerca de 40 minutos por execução no WH, e o custo
   cresce com K² [M]. O espaço combinatório vem de (2 variáveis × 40
   atrasos × expoentes) por fator.
7. **Os dados também pesam.**
   - No WH usamos 16 mil amostras de treino das 100 mil oficiais; no SB,
     20 mil das cerca de 65 mil [M, `docs/BENCHMARKS.md`].
   - A literatura usa o conjunto completo.
   - É uma diferença de protocolo, e não explica, sozinha, um fator 35 [H].

### 1.3 Perguntas em aberto

- No NARX, o problema é a representação ou o ajuste? O §4 decide isso
  barato.
- Uma não linearidade **simbólica** sobre uma base de estados alcança o
  regime sub-mV no WH? O SS-KAN interpretável ficou em 11,4 mV [R], o que
  mostra que interpretabilidade não vem de graça (§2).
- A falta de dados (16 mil contra 100 mil) limita o WH a partir de que
  nível?

### 1.4 Métricas para decidir

1. **Principal:** RMSE de simulação livre na **validação**, no WH. É onde o
   ganho potencial é de uma ordem de grandeza.
2. **Não-dano:** SB (≤ A1 + 5%).
3. **Exploratória:** CT.
4. **Secundárias:**
   - número de parâmetros e de termos simbólicos (interpretabilidade);
   - tempo de parede;
   - divergências;
   - extrapolação (SB arrow).
5. **Confirmação:** só num **teste lacrado novo** (§4.4). Os testes do WH,
   do SB e do CT já foram abertos.

## 2. Topologias da literatura

| Topologia (fonte) | Quando funcionou | Comparada com | Resultado | Limitações relatadas | Aplicação ao AEGIS |
|---|---|---|---|---|---|
| **Encoder + espaço de estados neural (SUBNET)** — Beintema, Tóth, Schoukens, L4DC 2021, [arXiv 2012.07697](https://arxiv.org/abs/2012.07697); CT: [2204.09405](https://arxiv.org/abs/2204.09405) | WH, SB, CT; perda de simulação truncada (multiple shooting) com encoder do estado inicial | PNLSS, NL-LFR, LSTM | WH 0,241 mV; SB 0,36 / 1,4 / 0,32 mV; CT 0,22 melhor / 0,30 média de 17 [C] | Caixa-preta; treino longo (> 200 h no WH, segundo o DS3M) | Mostra o poder da topologia de estados com perda de simulação. Perde a interpretabilidade, que é a identidade do AEGIS |
| **DS3M** — Roschkowski & Gernandt, nov. 2026, [arXiv 2611.25274](https://arxiv.org/abs/2611.25274) | SUBNET em tempo contínuo, núcleos fundidos em GPU | SUBNET, PNLSS, NL-LFR, dynoNet | WH 0,24 mV em 1,5 h; SB 0,23 / 0,74 / 0,23; EMPS 1,8 mm [R] | Tamanho limitado pela memória do núcleo; o 2º trajeto do SB continua ruim | É o estado da arte atual; confirma o teto em ≈ 0,24 mV |
| **PNLSS** — Paduart et al., Automatica 2010, [ScienceDirect](https://www.sciencedirect.com/science/article/abs/pii/S000510981000021X) | Base linear pela BLA + monômios de grau 2–3 dos estados e da entrada; LM sobre erro de simulação | BLA, LS-SVM, redes | WH 0,42 mV; SB (arrow) 0,26 mV; CT 0,45 V (Relan) [S/C] | Número de monômios explode com a ordem; mínimos locais | **É o parente direto da proposta:** polinômios (que o AEGIS já gera) sobre estados. A busca evolutiva resolve a explosão de monômios escolhendo poucos |
| **NL-LFR** — Vanbeylen 2013; Schoukens & Tóth, [arXiv 2004.05040](https://arxiv.org/abs/2004.05040); Floren et al., CSL 2025, [arXiv 2503.14409](https://arxiv.org/abs/2503.14409) | LTI em realimentação com não linearidade estática de baixa dimensão (z → w); início pela BLA; LM | ParWH, PNLSS | WH 0,30 mV [S]; ParWH ≈ 2× melhor que o estado da arte anterior, melhor de 100 inícios [R] | Mínimos locais (100 inícios); dados periódicos | **A não linearidade é 1-D ou 2-D:** um espaço de busca pequeno, ideal para regressão simbólica, e interpretável |
| **Busca residual guiada (GRS)** — Floren & Swevers, CSL 2026, [arXiv 2602.22964](https://arxiv.org/abs/2602.22964) | Base linear (BLA) → inferência do resíduo latente → ajuste estático → multiple shooting | SUBNET, PNLSS | SB 0,33 ± 0,02 / 1,13 / 0,31 mV em 25 sementes [R] | Multiple shooting é o custo dominante; sensível a hiperparâmetros | **Mostra o truque de custo:** inferir o latente w e ajustar a parte estática por regressão. É exatamente onde entra o QR barato do AEGIS |
| **SS-NN com resíduo linear (gR-SS-NN)** — Schoukens, ECC 2021, [arXiv 2103.14516](https://arxiv.org/abs/2103.14516) | Base LTI em paralelo a uma rede tanh; LM com BPTT; início pela parte linear | Inicializações aleatórias | WH ≈ 0,34 mV, melhor modelo [R] | Sem conferência da tabela | Inicializar pela parte linear é decisivo |
| **Inicialização pela BLA + estado não linear estimado** — Marconato et al., IEEE TIM 2014, [arXiv 1804.08654](https://arxiv.org/abs/1804.08654) | WH com só 2500 amostras de estimação | Inicialização linear simples | WH 3,2–4,5 mV, melhor de 20; média 6,8 mV com início em MLP contra 44 mV com início linear+aleatório [R] | O otimizador "fica preso" sem boa inicialização | Com poucos dados e sem multiple shooting, já dá ≈ 2–3× melhor que o nosso A1 |
| **SS-KAN interpretável** — Cruz et al., CSL 2025, [arXiv 2506.16392](https://arxiv.org/abs/2506.16392) | Espaço de estados + KAN esparso, AdamW | Literatura (sem novo treino) | SB 3,9 mV; WH 11,4 mV [R] | Os autores declaram que trocam acurácia por interpretabilidade | **Alerta:** estados + não linearidade interpretável **sem** LM e sem boa inicialização ficam piores que o nosso A1. O ganho depende do ajuste, não só da topologia |
| **GGRNN** — De Carli et al., nov. 2026, [arXiv 2611.17173](https://arxiv.org/abs/2611.17173) | RNN com portas generalizadas, encoder | GRU, LSTM | WH 3,50 mV, melhor de 10 [R] | Melhor de 10 | Recorrentes genéricas ficam entre 1,5 e 4 mV |
| **Agente LLM que troca a classe de modelo (ASIA)** — Piga & Forgione, [arXiv 2605.10480](https://arxiv.org/abs/2605.10480) | CT, 15 configurações | Literatura | CT 0,298 V [C] | Vazamento implícito do teste | Mostra que a classe de modelo importa mais que hiperparâmetros |
| **Aprendizado em contexto (Transformers)** — Forgione et al., CSL 2023, [arXiv 2308.13380](https://arxiv.org/abs/2308.13380); [2410.03291](https://arxiv.org/abs/2410.03291) | Pré-treino sintético na classe WH | — | Sem número no benchmark WH | Exige pré-treino grande | Fora do nosso foco de acurácia |
| **Busca evolutiva de estrutura NARX (TAG-GP)** — Khandelwal, tese TU/e 2020 | WH, SB | — | WH 23,5 mV [C] | O autor reconhece ficar duas ordens atrás | **O mesmo teto que observamos** no NARX evolutivo |

**Leitura transversal:**
- Os resultados sub-mV no WH vêm todos de (i) espaço de estados, (ii) base
  linear inicializada pela BLA ou equivalente e (iii) erro de simulação
  otimizado por LM ou BPTT.
- Nenhuma fonte encontrada combina **busca simbólica evolutiva** com essa
  topologia. A busca em 2026-11-30 trouxe PNLSS, NL-LFR e GRS, mas nenhum
  trabalho de programação genética sobre estados.
- Esse é o espaço inédito do AEGIS.

## 3. Opções

| # | Opção | Mecanismo × gargalo | Evidência | Impacto esperado | Custo | Risco |
|---|---|---|---|---|---|---|
| I-1 | **Usar todos os dados de estimação** (WH 100 mil, SB cerca de 65 mil) | Mais dados para K ≈ 30–80 parâmetros | Protocolo da literatura | Pequeno a moderado no NARX [E: 0–20%] | Muito baixo; o tempo cresce de 3 a 5× | Baixo. **Os segmentos não usados servem melhor como teste lacrado novo (§4.4)** |
| I-2 | **Ensemble de sementes** (média das simulações de 5–10 campeões) | Reduz a variância entre sementes (o CT é muito disperso) | CT-SUBNET: 0,22 melhor contra 0,30 média [C]; ASIA usa ensemble [C] | 5–15% [E] | Muito baixo: reusa execuções | Perde um modelo único interpretável |
| I-3 | **Regressores filtrados (Laguerre/Kautz com polos da BLA)** no NARX | Memória longa com poucos regressores | Indireta: Volterra-Laguerre, GOBF (clássicos) | Moderado [E: 1,5–3× no WH] | Médio | Ainda é NARX; o teto da §1.2 continua [H] |
| I-4 | **Mais regulagem (CAC v6+)** | — | A3: ≤ 8% [M] | Baixo | Médio | Retorno decrescente medido |
| **S-1** | **AEGIS-SS: base linear de estados + não linearidade simbólica evoluída (NL-LFR/PNLSS esparso) + LM por simulação** | A dinâmica linear densa resolve a 6ª ordem do WH de uma vez. A evolução busca só g(z), que tem 1 a 3 entradas. O espaço de busca cai de cerca de 80 escolhas de fator para cerca de 3 a 7 sinais | Topologia: forte [C/R]. Versão simbólica evolutiva: inédita | WH: de 8–9 mV para 0,5–3 mV [E]. SB: igual ou melhor (0,26–0,33). CT: rumo a 0,3–0,45 V [E] | Médio: cerca de 1–2 mil linhas de C++ (simulação de estados, sensibilidades, LM, realização linear), reaproveitando o `sim_refiner` | Mínimos locais (exigem vários inícios); estabilidade; interpretabilidade muda de "equação de atrasos" para "dinâmica linear + mapa estático simbólico" |
| S-2 | **Espaço de estados neural (SUBNET/DS3M)** | Máxima flexibilidade | Forte: 0,24 mV [C] | WH ≈ 0,24–1 mV [E] | Alto: autodiferenciação ou GPU, e não temos ferramenta de redes em C++/Dart | Perde a identidade simbólica; vira uma reimplementação |
| C-1 | **Destilação: SS neural → regressão simbólica do mapa aprendido** | Acurácia da rede, leitura simbólica | SS-KAN: interpretável, mas 11,4 mV no WH [R] | Incerto | Alto | Duas máquinas para manter |
| C-2 | **Primitivas físicas na gramática** (saturação, \|·\|, tanh) dentro de g | Diodo do WH; transbordamento do CT | Grey-box do CT 0,18–0,19 com transbordamento explícito [C] | Alto no CT [H] | Baixo, depois da S-1 | Superajuste a primitivas |
| C-3 | **Avaliação em dois níveis**: latente inferido + QR (barato) para pontuar estruturas, simulação só para o topo | O truque da GRS somado ao QR do AEGIS | GRS [R]; o QR já é do AEGIS [M] | Busca 10× mais barata por avaliação [E] | Parte da S-1 | Pontuação barata desalinhada da simulação (o mesmo problema do T6, agora conhecido) |
| C-4 | **Agente LLM que propõe a classe de modelo** (estilo ASIA) | Troca de topologia, não de hiperparâmetros | ASIA [C] | Incerto | **Pago:** exige a sua confirmação de custo | Vazamento do teste (o ASIA admite) |

## 4. Posição e validação

### 4.1 Por que a S-1 primeiro

- Ataca o gargalo dominante (o WH, a 35×) **com a topologia que a
  literatura mostra funcionar**.
- Preserva o que é nosso:
  - a busca simbólica e interpretável;
  - expoentes reais e formas racionais;
  - o veto de admissibilidade;
  - o LM por simulação.
- O mecanismo de falha do NARX vira um problema linear denso e um problema
  não linear de **baixa dimensão**.
- **Por que não as outras:**
  - I-1 e I-2 são baratas, mas não mudam o teto;
  - S-2 é a aposta segura em acurácia, mas abandona a identidade do projeto
    e exige uma pilha de software que não temos;
  - C-2 e C-3 entram **dentro** da S-1.

### 4.2 Como a arquitetura funcionaria

```
dados → [L] base linear: ARX de ordem alta (QR) → realização (SVD de Hankel) → OE por LM (erro de simulação) → (A,B,C,D), x0
      → [N] busca evolutiva AEGIS sobre g: sinais = {z_1..z_nz, x_1..x_nx, u}; regressores = produtos com expoentes reais,
            formas racionais e primitivas físicas (C-2); fitness barato = QR de w* (latente inferido) sobre os regressores (C-3);
            topo-k → simulação completa com veto de admissibilidade
      → [J] LM conjunto (A,B,C,D,E,F,θ,x0) por erro de simulação (multiple shooting opcional) → seleção na validação
```

| Componente | Reaproveitamento |
|---|---|
| Biblioteca de regressores, canonicalização | Sim; as variáveis trocam de "atraso de u/y" para "sinal de estado" |
| QR, DE/JADE, ilhas, currículo | Sim |
| Veto de admissibilidade, `sim_refiner` (LM com sensibilidades exatas) | Generalizar de NARX para estados |
| CAC | Opcional depois: o portão de sobreajuste e o mapa de impacto se reaprendem |

### 4.2.1 Expoentes reais (pergunta do usuário, 2026-11-30)

**Continuam.**
- **Hoje:** os fatores com expoente real são atrasos de u e y.
- **No AEGIS-SS:** são os sinais de g, ou seja, estados, `z` e `u`. As
  formas racionais continuam.
- Só a base linear (A, B, C, D) não tem expoente.

**Domínio.** O modo `hybrid` (`cpp/include/aegis/safe_power.hpp`) já define
`sign(x)·|x|^p` para p fracionário e `x^p` exato para p inteiro. Estados que
trocam de sinal não exigem semântica nova.

**Sentido físico [H].**
- CT: `√nível` (Torricelli) sobre estado.
- WH: compressão `sign(z)|z|^p`, p < 1, para o diodo.
- SB: `x³` (Duffing).

**Cuidados.**
1. Fixar uma realização normalizada (balanceada) da base antes da busca. O
   estado não tem escala única, e `x^p` depende da escala.
2. Suavizar `|x|^p` perto de 0 para p < 1 nas sensibilidades do LM, porque
   a derivada é infinita em 0 e os estados cruzam o zero com frequência.
3. **Opção do portão 2 [H]:** com o espaço de busca pequeno, o LM pode
   refinar p contínuo além da grade de 0,5, com `∂/∂p = x^p·ln|x|`.

### 4.3 O menor experimento

**E-SS** (pré-registrar antes de rodar). Só validação. Mesmas divisões do
A1 (WH 16 mil / 4 mil; SB igual; CT 819 / 205).

| Etapa | O que roda | Para quê | Critério |
|---|---|---|---|
| **Portão 0: base linear** | OE-LM com n_x por validação (WH {4, 6, 8}; SB {2, 3, 4}; CT {2, 3}) | Conferir a implementação | WH ≈ BLA da literatura (56–60 mV); SB ≈ 13 mV; CT ≈ 0,6 V. Se ficar muito longe, é defeito: corrigir antes de seguir |
| **Portão 1: topologia, sem evolução** | NL-LFR polinomial denso (z escalar, grau ≤ 3–5) e PNLSS-lite (monômios de [x; u] de grau 2–3), por LM, 10 inícios | Decidir se a topologia vence o NARX **na nossa implementação** | **Avançar:** WH mediana da validação ≤ 4,3 mV (metade do A1, 8,55) e SB ≤ 0,325 mV (A1 0,309 + 5%). **Abandonar a S-1:** WH ≥ 8,55 mV. **Ajustar** no intervalo (multiple shooting, n_z, todos os dados) |
| **Portão 2: AEGIS-SS completo** | Evolução de g, com 30 sementes (lição do A3) | Mostrar que a busca simbólica vale contra o denso | WH: validação ≤ denso × 1,05 com ≤ 1/3 dos parâmetros, ou melhor que o denso. SB: não-dano. CT: exploratório |

Custo estimado [E]:
- portões 0 e 1: cerca de 1 a 2 semanas de implementação, poucas horas de
  máquina (cada ajuste LM leva minutos);
- portão 2: cerca de 1 dia de máquina.

### 4.4 Antes de migrar: teste lacrado novo

Os testes do WH, do SB e do CT já foram abertos. Proposta, sujeita à sua
decisão:
- **lacrar agora** segmentos de **treino oficial nunca carregados**:
  - WH: amostras [65200, 105200), 40 mil;
  - SB: multisine [60650, 105712), cerca de 45 mil;
- registrar os hashes e não ler esses segmentos até a confirmação (A4).

Limites:
- é o mesmo experimento físico, então vale para comparação interna, não
  contra a literatura;
- o CT não tem dado extra; a confirmação dele exige um benchmark novo da
  nonlinearbenchmark.org (decisão de licença sua).

**O que precisa estar provado antes de investir na migração completa:**
1. portão 1 aprovado (a topologia vence o NARX na nossa implementação);
2. portão 2 mostrando que a evolução simbólica não perde para o denso;
3. confirmação no teste lacrado novo, com n ≥ 30.

O NARX atual continua como modo do sistema até lá. Nenhum pacote congelado
(A1) é alterado.

## 5. Incerteza principal e o que me faria mudar de posição

- **Incerteza que mais pesa:** se o LM sobre estados **nesta implementação**
  sai dos mínimos locais e chega ao regime sub-mV no WH.
  - A literatura precisa de BLA, de muitos inícios (100 no NL-LFR) ou de
    multiple shooting.
  - O SS-KAN mostra que a mesma topologia mal ajustada fica em 11 mV, pior
    que o nosso NARX.
- **O que me faria mudar de posição:** o portão 1 dar WH com mediana de
  validação ≥ 8,55 mV, ou seja, um NL-LFR/PNLSS denso não melhor que o A1.
  - Isso indicaria que o gargalo está no ajuste ou nos dados, e não na
    topologia.
  - Eu passaria então a recomendar I-1 (todos os dados) + I-3 (regressores
    filtrados) dentro do NARX.
  - Inversamente, se o denso chegar perto de 0,5 mV e o simbólico não, a
    recomendação vira S-1 com g densa e a busca simbólica só para leitura
    (C-1).
