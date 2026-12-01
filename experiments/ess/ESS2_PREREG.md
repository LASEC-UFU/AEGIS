# E-SS, portão 2: pré-registro (busca simbólica em g)

Data: 2026-12-01. Sequência dos portões 0 e 1 (`ESS_REPORT.md`: decisão
AVANÇAR). Proposta: doc 17 §4.3. O usuário autorizou seguir ("continue",
2026-12-01).

**Este arquivo, `experiments/ess/run_ess2.sh`, `tool/experiments/ess2_analysis.dart`
e o código `cpp/tools/ss_sym.hpp` e `ss2_ident.cpp`, no commit em que forem
enviados ao git, congelam o desenho.** Nenhuma execução do portão 2 acontece
antes desse commit. Resultados desfavoráveis são reportados.

## 1. Pergunta

Sobre a mesma base linear de espaço de estados, a não linearidade
**simbólica evoluída** pelo AEGIS-SS iguala ou supera, na validação, o
polinômio denso do portão 1, com no máximo o mesmo número de termos em g?

A gramática simbólica tem:
- produtos de fatores sobre {z₁…z_nz, u};
- expoente real na base `hybrid`;
- `tanh` como primitiva de saturação;
- termos no denominador (forma racional).

## 2. Implementação (congelada)

- **Código:** `cpp/tools/ss_sym.hpp` + `ss2_ident.cpp` → `aegis_ss2` (build
  `cpp/build_ss`). O `ss_core.hpp` dos portões 0 e 1 foi reaproveitado sem
  mudança: o hash do `aegis_ss.exe` é igual antes e depois da compilação nova.
- **Testes `ss2_tests`, todos passam:**
  1. derivada exata da potência híbrida, inclusive perto de 0;
  2. sensibilidades de um modelo com expoente fracionário, `tanh`, produto
     com u e denominador, contra diferenças finitas (erro 5×10⁻¹⁰);
  3. o polinômio denso na representação simbólica é idêntico ao modelo do
     portão 1;
  4. a busca no nível 1 recupera `0,7 tanh(z) − 0,2 z^1.5`;
  5. num sistema sintético com saturação, a busca memética com refino
     chega a V_B 0,0031, contra 0,14 do polinômio denso de grau 3.
- **Mudanças em relação ao portão 1, nos dois braços:**
  - **Regra de iterado (estabilidade).** O LM guarda o iterado 0, um a cada
    5 aceitos e o último. O modelo final é o iterado de menor V_A entre os
    que não divergem, a regra do `sim_refiner`/P6.
  - **Defeito corrigido:** em divergência, todos os escores são nulos.
- **Braço DENSE:** a configuração do portão 1, com a regra de iterado.
- **Braço SYMB** (pareado com o DENSE da mesma semente):
  1. Traços latentes (z, u; w) do modelo DENSE nas linhas de treino.
  2. Busca memética sobre a estrutura conjunta de g:
     - população de 16, 12 gerações;
     - até 4 termos por canal e 2 fatores por termo;
     - expoentes {0,5; 1; 1,5; 2; 2,5; 3; 4; 5};
     - cada candidato recebe θ inicial por mínimos quadrados sobre o
       latente (com o truque racional), depois **LM curto de 15 iterações
       por erro de simulação** nas primeiras n_sub linhas de treino;
     - aptidão = n·ln(mse/var y) + 1·k·ln n, com k = número de termos de g;
     - população inicial: a estrutura densa, as 3 melhores do nível 1
       (busca sobre o latente) e estruturas aleatórias.
  3. As 3 melhores estruturas distintas recebem LM conjunto de até 300
     iterações no treino inteiro, com a regra de iterado.
  4. Fica o candidato de menor V_A.
- **Desvio de método, registrado antes de rodar.** A primeira versão
  pontuava as estruturas só pelo ajuste ao latente do modelo denso.
  - No teste 5 ela falhou: reproduzia o polinômio (0,14 contra 0,14),
    porque o latente já é a aproximação polinomial.
  - Foi trocada pela busca memética por simulação. O nível 1 ficou só para
    a população inicial.
  - Um defeito de índice (`n` de `ga_channel` com latente parcial) causou
    falha de segmentação num ensaio e foi corrigido antes deste registro.

## 3. Configurações, dados e sementes

| | CT | WH | SB |
|---|---|---|---|
| Treino / validação | [0, 819) / [819, 1024) | [0, 16000) / [16000, 20000) | [0, 16000) / [16000, 20000) |
| Configuração (a escolhida no portão 1) | nx 3, nz 2, grau 3 | nx 8, nz 2, grau 5 | nx 4, nz 2, grau 7 |
| n_arx / h | 6 / 10 | 30 / 40 | 10 / 20 |
| n_sub (LM curto) | 819 | 4000 | 4000 |
| Termos de g no DENSE | 4 | 8 | 12 |
| Sementes | 1–30 | 1–30 | 1–30 |

- Só `est.csv`. O teste oficial e os segmentos lacrados não são lidos.
- A validação é dividida em V_A (primeira metade) e V_B (segunda metade).
- Até 6 processos, BelowNormal.

## 4. Medidas e critério

- **Medida principal: V_B**, em unidades originais. V_A é usado na escolha
  do iterado e do candidato nos dois braços; V_B fica limpa.
- Divergência (nenhum iterado admissível) conta como V_B = +∞.
- **Comparação:** SYMB contra DENSE, pareada por semente. Razão das
  medianas e contagem de sementes melhores e piores. O Wilcoxon unilateral
  (SYMB < DENSE) é descritivo.
- **Critério do portão 2:** no **WH e no SB**, cada um:
  - mediana de V_B do SYMB ≤ 1,05 × mediana de V_B do DENSE, **e**
  - mediana de termos de g do SYMB ≤ número de termos do DENSE.
- **Se atingir:** o AEGIS-SS simbólico é o candidato para a confirmação
  (A4) no teste lacrado, que terá pré-registro próprio.
- **Se não atingir:** o candidato passa a ser o NL-LFR denso, com a forma
  simbólica só como leitura (opção C-1 do doc 17).
- **CT:** exploratório, sem critério. É onde a saturação (`tanh`) pode
  importar mais.

## 5. Também reportado

- Divergências por braço.
- V_A, validação completa e treino.
- Comparação descritiva com o A1 (validação completa).
- Equações simbólicas da melhor semente por sistema.
- Frequência de primitivas (`tanh`, expoente não inteiro, denominador) nas
  estruturas escolhidas.
- Tempo.

## 6. Ensaio de tempo antes deste registro

Uma execução no WH, nx 8, nz 2, grau 5, semente 1, só com linhas de
treino do portão:
- "treino" = [0, 8000), "validação" = [8000, 8200);
- nenhuma linha de validação do portão foi usada.

Resultado:
- 356 s no total: base linear 19 s, DENSE 106 s, SYMB 230 s;
- DENSE V_B 9,3 mV e SYMB 0,95 mV, com 6 termos contra 8.

Serviu só para dimensionar o tempo (cerca de 10 min por semente com o
treino completo).
