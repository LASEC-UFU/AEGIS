# A5: pré-registro (estabilidade certificada de A e limitação de u)

Data: 2026-12-02. Decisão do usuário: "faça o passo 1 com estabilidade
garantida e limitação de u" (A4_REPORT.md §4, item 1).

**Ficam congelados no commit deste arquivo:**
- este arquivo;
- `experiments/a5/run_a5.sh`;
- `tool/experiments/a5_analysis.dart` e `a5_prepare.dart`;
- `cpp/tools/ss2_ident.cpp`, `ss_core.hpp` e `ss_sym.hpp`.

O lacre 2 (`experiments/sealed/HOLDOUT_SEAL.md`, commit 172b566) só é
extraído **depois** desse commit, pelo `run_a5.sh`. O script recusa rodar se
algum desses arquivos estiver fora do git ou modificado. A análise roda
**uma vez**, depois do commit do manifesto. Resultados desfavoráveis são
reportados.

## 1. Pergunta

As duas salvaguardas novas (A estável certificado e u limitado em g)
eliminam os casos ruins sem piorar o erro típico? E o ganho do A4 sobre o
A1 se repete num registro de medição que nenhum método viu?

## 2. Método S5 (`aegis_a5`, `cpp/build_ss`)

É o AEGIS-SS do A4 (`A4_PREREG.md` §3–§4) com as opções `--rho-select 0.999`
e `--u-clip 1`. É a **variante 4**, resultado do desenvolvimento (§8).

- **Estabilidade como admissibilidade:**
  - um iterado só é admissível se ρ(A) < 0,999 for **certificado**: a norma
    de Frobenius de (A/0,999)^(2^t) fica abaixo de 1 para algum t ≤ 20
    (cota de Gelfand);
  - vale para os iterados de cada candidato simbólico e para o DENSE
    reportado e de recuo;
  - a otimização é livre;
  - a base da busca simbólica é a mesma do A4.
- **Resgate:** se nenhum candidato simbólico nem iterado DENSE for
  admissível, a busca simbólica é refeita **uma vez** a partir do último
  iterado DENSE.
- **Recuo e falha:** a ordem é SYMB estável → DENSE estável → nenhum
  modelo. Nenhum modelo conta como +∞.
- **Limitação de u:** o u que entra em g é limitado à faixa do treino ±
  c·faixa, com a mesma margem c do z (SB: c = 0,1, fixada no A4). O u da
  parte linear não é limitado.
- **Garantia:**
  - o modelo final tem ρ(A) < 1;
  - com z e u limitados, w = g(z, u) é limitado, desde que |1 + D| ≥ 0,1,
    que continua sendo regra de divergência;
  - logo o estado é limitado: a simulação não diverge por realimentação.
- **ρmax = 0,999:** é a mesma constante da estabilização da inicialização
  linear, que já existia. Não foi ajustada.
- **Opções desligadas:** o `aegis_a5` reproduz o `aegis_a4` bit a bit (CT,
  sementes 1 e 5, verificado em cada variante).

## 3. Dados

- **Estimação:** SB `est.csv`, igual ao A4 (treino [0, 16000), validação
  [16000, 20000)).
- **Lacre 2:** registro `Schroeder80mV.csv` inteiro, 131 072 amostras.
  - V1 é a entrada e V2 a saída, brutas como o `SNLS80mV`.
  - Extração por `a5_prepare.dart extract`, que confere o hash do zip, o
    cabeçalho e o número de linhas.
  - O SHA-256 do CSV gerado vai para o manifesto.
- **Diferenças em relação ao treino:**
  - é uma medição separada do mesmo sistema: as condições iniciais e a
    deriva são desconhecidas;
  - a amplitude da entrada é um pouco maior (picos ±0,11 contra ±0,09).
    Por isso é o caso em que a limitação de u pode importar.
- **WH:** não tem dado lacrado. Só entra como descrição do desenvolvimento
  (§8), sem critério.

## 4. Braços (SB, sementes 1–30)

| Braço | O quê | Código |
|---|---|---|
| **S5** | método do §2 | `aegis_a5` |
| **S4** | método do A4, sem mudança (SYMB com recuo, z limitado, c = 0,1) | `aegis_a4` (congelado, d4073a7b…) |
| **A1** | os 30 modelos A1 do SB (sementes 1–10 do A1 e 11–30 do A4), reavaliados sem reajuste | `aegis_evaluate_models` (`cpp/build_a1`) |

- Avaliação no lacre: a mesma do A4 (`A4_PREREG.md` §4).
  - AEGIS-SS: x0 estimado nas 50 primeiras amostras.
  - A1: `testTransient` = 50, com as defasagens do fim do `est.csv` (o
    registro não é contíguo).
  - Medida secundária: erro a partir da amostra 1000, nos dois.
- Divergência ou ausência de modelo conta como +∞.

## 5. Medidas

- **Principal:** RMSE de simulação livre no lacre 2, a partir da amostra 50,
  em mV, com a limitação do método (z no S4; z e u no S5).
- **Secundárias, sem critério:**
  - erro a partir da amostra 1000;
  - erro sem limitação nenhuma;
  - DENSE do S5;
  - recuos, resgates e falta de modelo;
  - reprodução do treino (V_B do S4 = A4; V_B do S5 = desenvolvimento);
  - S5 × S4 por semente (Wilcoxon descritivo);
  - WH descritivo.

## 6. Critério (fixado antes de extrair o lacre 2)

**Mudança (S5 contra S4):**
- **C1:** nenhuma divergência nem falta de modelo no S5 (30/30 finitos);
- **C2:** mediana do S5 ≤ 1,05 × mediana do S4;
- **C3:** número de casos ruins do S5 ≤ do S4. Caso ruim = RMSE > 2 × mediana
  do S4, ou divergência.

C1, C2 e C3 atingidos: **CONFIRMADA**. O S5 passa a ser o método AEGIS-SS.
Caso contrário: NÃO CONFIRMADA, e o resultado é reportado como está.

**Replicação do A4 num registro novo (S5 contra A1), decisão separada:**
- **R1:** mediana do S5 / mediana do A1 ≤ 0,90;
- **R2:** Mann–Whitney exato unilateral (S5 < A1), p < 0,05. Um sistema
  só, sem correção.

Ambos atingidos: REPLICADA.

## 7. Execução

- `experiments/a5/run_a5.sh`:
  1. extração;
  2. manifesto;
  3. S5 e depois S4, 6 processos em BelowNormal;
  4. A1 no lacre (principal e tardio).
- Retomável. Cerca de 1,2 h.
- Ninguém lê métrica do lacre 2 antes de: as execuções terminarem, o
  manifesto ser enviado ao git e só então o `a5_analysis.dart` rodar uma vez.

## 8. Desenvolvimento antes deste registro

Feito só nos segmentos do A4, já abertos (WH e SB, 30 sementes, configuração
do A4). Detalhes no diário de pesquisa, de 2026-12-02.

| Variante | Mecanismo | WH no segmento do A4 | SB |
|---|---|---|---|
| 1 (`--rho-max`) | o LM rejeita passos com A não certificado | **falha**: o LM linear trava num modelo ruim; DENSE 41,9 mV em todas as sementes, SYMB com mediana de cerca de 15 mV | ρ ≈ 0,97, nunca ativa |
| 2 (`--rho-base 1`) | estabilidade também na base da busca simbólica | semente 18 corrigida (0,59 mV); **sementes 4 e 21 sem modelo** | igual ao A4 |
| 3 (`--rho-rescue 0`) | estabilidade só nos modelos finais | igual ao A4, exceto: 29 melhora (0,89 → 0,58) e 22 (5,00 → 4,91); **18 sem modelo** | igual ao A4 |
| **4 (registrada)** | variante 3 + resgate | 3 + semente 18 resgatada (0,59 mV, ρ ≈ 0,92). Mediana 0,584 contra 0,612 mV do A4; nenhuma falha (A4: 1 divergência); casos ruins 5 contra 6 | **idêntico ao A4 nas 30 sementes**, nenhum resgate |

**[limitação]**
- **WH:** as variantes foram escolhidas olhando o próprio segmento do A4. O
  ganho no WH é de desenvolvimento e não é confirmatório.
  - O resgate foi desenhado depois de ver a semente 18.
- **SB:**
  - a restrição de estabilidade **não ativa** (ρ ≈ 0,97);
  - no segmento do A4, a limitação de u não muda nada, porque o u está na
    faixa do treino;
  - a semente 3 (0,85 mV), o pior caso do A4, **não é corrigida** pelo
    passo 1, porque não é causada por extrapolação de u nem por
    instabilidade.
- Por isso, no lacre 2, o S5 só difere do S4 onde o u do Schroeder sai da
  faixa do treino ou onde algum modelo fica instável. C2 e C3 medem
  exatamente isso.
