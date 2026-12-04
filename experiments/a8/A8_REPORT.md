# A8: relatório (AEGIS-SS no WH com ruído de processo, lacre 3)

Tabelas completas: `A8_RESULTS.md` (gerado uma vez pela análise congelada, depois do commit do manifesto `aa2402c`). Pré-registro: `A8_PREREG.md` (congelado em `8ab86c3`, emenda §7 em `37d1fb5`). 30/30 sementes, sem falhas nem reexecuções.

## 1. Veredito

| | Resultado |
|---|---|
| **Q1**: SYMB-lin melhor que DENSE-trava nos dois testes | **NÃO CONFIRMADO**. Teste 1: razão das medianas 0,977, p Holm 0,30. Teste 2: razão 1,138 (o DENSE é melhor), p 0,67. |
| **Q2**: SYMB-lin com ≤ 2/30 divergências | **CONFIRMADO**: 0/30 nos dois testes. Sem limitação, o SYMB diverge em 1/30 e 10/30. |

**Num sistema nunca visto, com ruído de processo, a g simbólica não trouxe ganho sobre a polinomial densa.** O ganho do AEGIS-SS confirmado no A4–A6 (WH e SB sem ruído de processo) não se generalizou para este benchmark. [artigo]

A robustez se generalizou: a limitação de g fora da faixa evitou todas as divergências. [artigo]

## 2. Números (RMSE de simulação a partir da amostra 50, mV; mediana de 30 sementes)

| | teste 1 | teste 2 |
|---|---|---|
| SYMB-lin (principal) | 36,8 | 28,2 |
| SYMB-trava | 36,8 | 27,5 |
| DENSE-trava (comparador) | 37,7 | 24,8 |
| melhor semente, SYMB-lin | 33,1 | 17,0 |
| SYMB-lin a partir da amostra 1000 | 36,8 | 17,5 |
| SYMB-lin escolhido pela validação | 33,8 | 28,4 |

- **Literatura [R], correspondência das colunas desconhecida:**
  - SMC temperado: 14–15 (supondo V);
  - Deep SSM: 50–59.
  - O AEGIS-SS fica entre os dois, mais de 2× pior que o SMC temperado. Os protocolos não são idênticos.
- **Extensão linear contra trava** (a parte do A7 que este experimento confirmaria):
  - sem diferença no teste 1 (12 melhores / 7 iguais / 11 piores);
  - ligeiramente pior no teste 2 (10 / 6 / 14; mediana 28,2 contra 27,5).
  - **A extensão linear não se confirmou fora dos dados de desenvolvimento.** [artigo][limitação]

## 3. Leitura

1. **O ruído de processo domina o ajuste.** Na validação, o ganho de qualquer modelo não linear sobre o linear foi de cerca de 1 % (§3.1 do pré-registro).
   - O critério de erro de saída com ruído antes da não linearidade é enviesado, e o benchmark foi desenhado para expor isso.
   - Métodos que modelam o ruído (SMC) ficam bem à frente.
   - O AEGIS-SS não tem modelo de ruído: é uma limitação estrutural, não de ajuste. [limitação]
2. **Transitório no teste 2:** a mediana cai de 28,2 para 17,5 mV quando se descartam as primeiras 1000 amostras.
   - Estimar x0 com 50 amostras não basta para a dinâmica lenta deste sistema (ρ(A) ≈ 0,9995 a 78 kHz).
   - A métrica oficial usa todas as amostras; o transitório pesa nela. [limitação]
3. **A escolha pela validação tem pouco poder:** o DENSE escolhido pela validação é o pior do teste 1 (104,5 mV). A validação ruidosa não separa os modelos.
4. **Recuos para o DENSE:** 4/30.

## 4. Desvios (todos antes de qualquer treino, registrados no diário)

1. `--rho-max 0.999`, por causa da instabilidade de A achada no desenvolvimento com a estimação (§3.1 do pré-registro).
2. Identificação das colunas do teste: o cabeçalho tinha colunas sem nome e a regra pelo tamanho falhou. Foi usada a regra posicional (§7). Os critérios são simétricos nos dois testes.
3. O binário `aegis_a8` (pontuação limitada) foi testado no desenvolvimento, não teve efeito e não foi usado.

## 5. Consequências para o artigo

- **A tese do artigo (ESTRATEGIA_ARTIGO_AEGIS_SS.md) deve ser restringida.**
  - O ganho do simbólico sobre o denso vale nos benchmarks sem ruído de processo (WH 2009, SB).
  - Num terceiro sistema, com ruído de processo, ele não se confirmou.
  - A robustez (certificação de estabilidade + limitação de g) se confirmou.
  - A decisão sobre a estratégia é do usuário.
- **Não afirmar** que a extensão linear melhora a generalização: ela só ajudou no SB arrow, que era dado de desenvolvimento.
