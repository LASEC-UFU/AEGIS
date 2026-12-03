# Benchmark novo para confirmar o AEGIS-SS (item 3 do A6_REPORT §4)

Data: 2026-12-03. Pedido do usuário: "o 3 olhar as licenças e apresentar um modelo que nos atenda".

Nenhum dado foi baixado. As fontes estão no fim, com o que foi lido em cada uma.

## 1. O que o benchmark precisa ter

1. **Licença clara** que permita usar os dados e publicar resultados.
2. **Dados reais, SISO.** O `aegis_a7` é SISO; um MIMO exige mudar o código.
3. **Nunca visto pelo projeto.** Silverbox, Wiener–Hammerstein e Cascaded Tanks já foram usados.
4. **Teste com excitação ou amplitude diferente da estimação**, para confirmar o item 1 (extrapolação linear de g).
5. **Testes oficiais e números publicados** para comparar.

## 2. Licenças levantadas

| Benchmark | Licença | Onde está escrito | Dados | SISO | Observação |
|---|---|---|---|---|---|
| **WH com ruído de processo** | **CC BY-SA 4.0** | data.4tu.nl/articles/_/12952124 | reais (circuito) | sim | 423 MB (zip) |
| **Bouc-Wen** | **CC BY-SA 4.0** | data.4tu.nl/articles/_/12967592 | **simulados** | sim | a estimação é gerada por script **MATLAB** |
| F-16 GVT | CC BY-SA 4.0 | data.4tu.nl/articles/_/12954911 | reais | **não** (várias saídas) | 148 MB; exige mudar o código |
| Cascaded Tanks | CC BY-SA 4.0 | data.4tu.nl/articles/_/12960104 | reais | sim | já usado |
| EMPS | **não declarada** | — (Google Drive) | reais, malha fechada | sim | sem licença, não usar sem consultar |
| Coupled Electric Drives | **não declarada** | DiVA não respondeu | reais | ? | idem |
| Industrial Robot | **não declarada** | DOI redireciona para outro servidor | reais | não (6 juntas) | idem |
| Silverbox, WH (2009) | não declarada no site | — | — | — | já usados |

**CC BY-SA 4.0 permite usar e publicar resultados, com duas condições:**
- **Atribuição:** citar o conjunto de dados e o artigo de referência.
- **Compartilhamento pela mesma licença:** se redistribuirmos os dados ou uma versão adaptada (por exemplo, os CSV processados), ela sai sob CC BY-SA 4.0.
  - Hoje os CSV processados ficam fora do git, e isso evita a questão.
  - Se o repositório público incluir os dados, eles precisam levar essa licença e a atribuição.

## 3. Recomendação: **Wiener–Hammerstein com ruído de processo** (WH-PN)

Fonte técnica: Schoukens & Noël, *Wiener-Hammerstein benchmark with process noise*, Workshop on Nonlinear System Identification Benchmarks, 2016 (descrição oficial, lida em PDF).

- **Sistema:** circuito eletrônico real, R(s) → f(x) → S(s).
  - R(s) é um filtro passa-baixa de terceira ordem.
  - f(x) é uma rede diodo-resistor (saturação).
  - S(s) é um Chebyshev inverso com **zero de transmissão** na banda excitada, difícil de inverter.
  - Amostragem de 78 125 Hz.
- **Ruído:** ruído de processo filtrado entra **antes da não linearidade** e domina. O ruído de medição é desprezível.
- **Teste oficial:** dois conjuntos, **medidos sem ruído de processo**:
  - multisine de fase aleatória;
  - **varredura senoidal** (DC–15 kHz, 4,29 MHz/min).
  - Os dois têm 0,71 V_rms e um período em regime.
- **Métrica oficial:** RMSE de simulação sobre todas as amostras do teste.

**Por que atende:**
1. A licença é explícita (CC BY-SA 4.0), os dados são reais e o sistema é SISO.
2. É a família em que o AEGIS-SS é mais forte (WH, 0,25–0,35 mV no teste oficial do A6). É uma confirmação justa e independente: outro circuito, outra medição, nunca visto.
3. **A varredura senoidal tem fator de crista diferente do multisine**, então o sinal interno z pode sair da faixa do treino. É onde a extrapolação linear (item 1) pode ser testada.
4. **O ruído de processo é um teste honesto do critério de erro de simulação.** O LM por erro de saída pode ficar enviesado, e o benchmark foi desenhado para expor isso.
5. Há números publicados (Svensson et al., MSSP 2018, SMC temperado; outros).

**Riscos:**
- O pacote traz um "conjunto de estimação de exemplo" mais os dados das campanhas. A amplitude da estimação em relação aos testes só se conhece ao abrir o pacote. Abriremos só a parte de estimação; os testes ficam lacrados com hash.
- Ruído de processo antes de f: o erro de simulação no treino fica dominado pelo ruído. O ganho do simbólico pode ser menor.
- Não mostra generalidade para outra **classe** de sistema (continua sendo WH).
- 423 MB a baixar. O disco tem cerca de 5 GB livres, então baixa, extrai só o necessário e compacta.

## 4. Segunda opção, para generalidade: **Bouc-Wen** (histerese)

- CC BY-SA 4.0, SISO, **simulado**.
- Testes oficiais:
  - multisine de 8192 amostras, mesma faixa (5–150 Hz) e amplitude da estimação (50 N_rms);
  - **varredura senoidal de 40 N_rms, 20–50 Hz**, concentrada perto da ressonância: deslocamento maior, ou seja, extrapolação de estado.
- **Não linearidade dinâmica** (histerese): testa se a g estática do NL-LFR basta, junto com os estados.
- **Problema:** os dados de estimação são **gerados por um script MATLAB** do pacote. Sem MATLAB, e sem Python pelas regras do projeto, seria preciso portar o simulador para C++ ou Dart e validar contra os testes. É trabalho extra e um risco de erro.

## 5. Proposta de uso (a pré-registrar quando você aprovar)

1. **Lacre 3 (WH-PN):** baixar o zip, conferir e registrar o SHA-256, extrair só a estimação e registrar o hash dos dois testes **sem ler o conteúdo**.
2. Configurar o AEGIS-SS por regra fixada antes, por exemplo nx = 6, nz = 2 e grau 5, como no WH. A seleção usa só a validação dentro da estimação.
3. **Comparação:**
   - S7 (extrapolação linear e, se aprovada no desenvolvimento, busca sobre uma fração do treino);
   - S5 (trava, método do A5/A6);
   - DENSE;
   - BLA linear.
   - O A1 (NARX) ficaria opcional, porque custa cerca de 40 min por semente.
4. **Critério:** a fixar no pré-registro; a medida principal é o RMSE de simulação nos dois testes oficiais.

## 6. Decisões suas

1. Aceitar os termos CC BY-SA 4.0 do WH-PN e baixar o pacote (423 MB).
2. Se os dados processados entram no repositório público, com a licença, ou ficam fora.
3. Bouc-Wen como segundo benchmark, com um simulador próprio em C++: sim ou não.

## Fontes lidas

- nonlinearbenchmark.org: página inicial e as páginas de Bouc-Wen, EMPS, Coupled Electric Drives, F-16 GVT, Industrial Robot, WH Process Noise, Cascaded Tanks, Silverbox, Wiener-Hammerstein e o aviso legal.
- data.4tu.nl/articles/_/12967592 (Bouc-Wen), …/12954911 (F-16), …/12952124 (WH-PN), …/12960104 (CT): seção "Licence".
- Descrição oficial do WH-PN, em PDF (4TU).
- M. Schoukens, *Improved Initialization of State-Space Artificial Neural Networks*, arXiv 2103.14516: dados do Bouc-Wen e do WH, em PDF.
- Svensson et al., arXiv 1702.01618: só o resumo (MSSP 104, 2018).
