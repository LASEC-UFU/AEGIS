# A6: pré-registro (AEGIS-SS nos testes oficiais, com braço de dados completos)

Data: 2026-12-02. Decisão do usuário: "pode fazer o A6 com o braço de dados completos" (`docs/paper/ESTRATEGIA_ARTIGO_AEGIS_SS.md` §5).

**Ficam congelados no commit deste arquivo:**
- este arquivo;
- `experiments/a6/run_a6.sh`;
- `tool/experiments/a6_analysis.dart`;
- os binários `aegis_a5.exe` (e5559095…) e `aegis_evaluate_models.exe` (`cpp/build_a1`). Nenhum binário é recompilado.

O `run_a6.sh` recusa rodar se algum desses arquivos estiver fora do git ou modificado. A análise roda **uma vez**, depois do commit do manifesto. Resultados desfavoráveis são reportados.

## 1. Pergunta

Nos testes oficiais dos benchmarks:
1. O AEGIS-SS (método S5 do A5, sem mudança) mantém a vantagem sobre o A1?
2. Onde ele fica em relação aos números publicados?
3. Quanto muda ao treinar com o conjunto de estimação completo, que é a condição da literatura?

## 2. O que cada teste já viu

| Teste | Linhas | Visto por | Uso aqui |
|---|---|---|---|
| WH `test.csv` | 78 800 | A1 (NARX). **Nenhuma execução do AEGIS-SS** | **confirmatório** |
| SB `test_arrow.csv` (inclui extrapolação de amplitude) | 40 475 | A1. **Nenhuma execução do AEGIS-SS** | **confirmatório** |
| SB `test_multisine.csv` | 21 688 | A1 e desenvolvimento do A4 (escolha da margem c do SB) | **só descritivo** |
| CT `test.csv` | 1 024 | todos | **só descritivo** |

**[limitação]** O WH `test.csv` já tinha sido aberto pelo projeto (A1). A decisão de trocar NARX por espaço de estados foi tomada conhecendo o erro do NARX nesse teste. Nenhum parâmetro, estrutura ou critério do AEGIS-SS foi escolhido nele.

## 3. Método (sem mudança)

S5 = `aegis_a5.exe` com `--rho-select 0.999 --u-clip 1 --fallback-dense 1`. Valem as configurações do A4 e do A5 por sistema:

| Sistema | nx | nz | grau | n-arx | hank | n-sub | margem c |
|---|---|---|---|---|---|---|---|
| WH | 8 | 2 | 5 | 30 | 40 | 4000 | 0 |
| SB | 4 | 2 | 7 | 10 | 20 | 4000 | 0,1 |
| CT (descritivo) | 3 | 2 | 3 | 6 | 10 | 819 | 0 (relatado sem limitação também) |

Também valem para todos os sistemas: `--iters-lin 300 --iters-nl 1000 --iters-ref 300 --top 3 --ga-pop 16 --ga-gens 12 --short-iters 15`, com sementes 1–30.

**Avaliação no teste** (igual ao A4 e ao A5):
- x0 estimado por LM nas 50 primeiras amostras do teste;
- RMSE de simulação livre a partir da amostra 50, em unidades originais;
- medida secundária: a partir da amostra 1000;
- normalização com as estatísticas do treino;
- divergência ou falta de modelo conta como +∞.

## 4. Braços

| Braço | Dados de estimação | treino / validação | Teste |
|---|---|---|---|
| **WH-std** | `wiener_hammerstein/est.csv` [5200, 25200) | 16 000 / 4 000 | WH `test.csv` |
| **SB-std-arrow** | `silverbox/est.csv` [40650, 60650) | 16 000 / 4 000 | `test_arrow` |
| **WH-full** | `wiener_hammerstein/est_full.csv` [5200, 105200), todo o treino oficial | 80 000 / 20 000 | WH `test.csv` |
| **SB-full-arrow** | `silverbox/est_full.csv` = `est.csv` + `holdout_a4.csv` = multisine [40650, 105712), gerado pelo `run_a6.sh` com conferência de linhas | 52 050 / 13 012 | `test_arrow` |
| SB-std-ms, SB-full-ms | como acima | | `test_multisine` (descritivo) |
| CT-std | `cascaded_tanks/est.csv` | 819 / 205 | CT `test.csv` (descritivo) |
| **A1** | os 30 modelos A1 (sementes 1–10 do A1, 11–30 do A4), reavaliados sem reajuste pelo `aegis_evaluate_models` com as configurações do A4 (transitório 50 e 1000) | | WH `test.csv`, `test_arrow`, `test_multisine` |

Observações:
- **Os braços "full" mudam só o tamanho dos dados.** A divisão é a mesma, 80/20 temporal. A estrutura, os parâmetros e a busca simbólica (n-sub = 4000 primeiras linhas) continuam iguais.
- **O treino é determinístico.** Cada braço SB roda o treino duas vezes, porque o programa aceita um só teste por execução. A igualdade de V_B entre essas duas execuções é conferida.
- **O WH-std e o SB-std-ms reproduzem o treino do desenvolvimento do A5 e do lacre 2.** A conferência é a igualdade de V_B com `results_a5/dev` e `results_a5/confirm/s5`.

## 5. Medidas

- **Principal:** mediana das 30 sementes no teste, com a limitação pré-registrada.
- **Modelo único escolhido pela validação:** a semente com o menor RMSE de validação do modelo final (`symbolicA4.val`; empate → a menor semente), com o seu erro de teste. No A1, o critério é o menor `metrics.validation.rmseFreeRunOrig`. É o número comparável ao "melhor modelo" da literatura, sem usar o teste.
- **Secundárias, descritivas:**
  - mínimo, máximo e divergências;
  - erro a partir de 1000;
  - erro sem limitação;
  - DENSE;
  - recuos e resgates;
  - full contra std por semente (Wilcoxon descritivo);
  - tempo de treino.

## 6. Critério (fixado antes de rodar)

**Família confirmatória** (2 testes, com correção de Holm):
- **P1 (WH, `test.csv`):** mediana WH-std / mediana A1 ≤ 0,50 **e** Mann–Whitney exato unilateral (WH-std < A1), p Holm < 0,05.
- **P2 (SB, `test_arrow`):** mediana SB-std-arrow / mediana A1 ≤ 0,90 **e** Mann–Whitney exato unilateral, p Holm < 0,05.

Decisão por sistema: CONFIRMADO ou NÃO CONFIRMADO.

**Sem critério** (descritivo):
- os braços "full";
- o multisine;
- o CT;
- a posição em relação à literatura.

A tabela de literatura abaixo é fixada **agora**, antes de rodar, a partir de `docs/architecture/02_LITERATURA.md`. Ela compara contra o modelo escolhido pela validação e contra a mediana.

| Teste | Referências (RMSE de simulação, mV) |
|---|---|
| WH `test.csv` | SUBNET 0,241 [C]; NL-LFR 0,30 [S]; PNLSS 0,42 [S]; LSTM (DCE 2026) 1,54 [C]; GP-NARX 12,8 [C]; TAG-GP 23,5 [C]; pNARX 30,5 [C] |
| SB arrow completo | PNLSS 0,26 [S]; GP-NARX (DCE) 0,772 [C]; SUBNET 1,4 [C]; pNARX (DCE) 1,41 [C] |
| SB multisine | SUBNET 0,36 [C]; GP-NARX (DCE) 0,418 [C]; pNARX (DCE) 0,505 [C] |
| CT (V) | LTI SS (DCE) 0,600 [C]; pNARX (DCE) 0,417 [C]; CT-SUBNET 0,22 melhor / 0,30 média [C] |

**[limitação] da comparação:**
- os protocolos de transitório e estado inicial variam entre artigos;
- vários números são "melhor de N";
- [S] = citado por terceiros, sem conferência na fonte.
- A posição em relação à literatura é **indicativa**, não um teste.

## 7. Execução

`experiments/a6/run_a6.sh`. É retomável, com até 6 processos em BelowNormal. Ordem:
1. geração e conferência do SB `est_full.csv`;
2. manifesto com os hashes;
3. braços confirmatórios (WH-std, SB-std-arrow);
4. braços full (WH-full, SB-full-arrow);
5. descritivos (SB-std-ms, SB-full-ms, CT-std);
6. A1 nos três testes.

Custo estimado: cerca de 4 h, a maior parte no WH-full (cerca de 30 min por semente) [E].

Ninguém lê métrica de teste antes de: as execuções terminarem, o manifesto final ser enviado ao git e só então o `a6_analysis.dart` rodar uma vez.

**Ensaios antes deste registro:** só um ensaio a seco da análise, com dados de desenvolvimento já abertos (`results_a5/dev`, A1 no segmento do A4), para testar o código. Nenhum teste oficial foi lido pelo AEGIS-SS.
