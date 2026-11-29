# A2: relatório

Pré-registro: `A2_PREREG.md`, congelado no commit `5e98fcb`. Execuções: 30
de 30, sem falhas (2026-11-29, 06:00–10:57). Manifesto: `MANIFEST_A2.txt`,
commit `548cda9`, enviado antes da análise. A análise rodou uma vez; a
saída está em `A2_RESULTS.md`.

## Resultado principal (A2 contra A1, teste)

| sistema | razão mediana A2/A1 | p (Wilcoxon) | p Holm | critério |
|---|---|---|---|---|
| WH | 0,878 | 0,042 | 0,084 | não atingido |
| SB | 0,911 | 0,116 | 0,116 | não atingido |

**Critério principal: NÃO ATINGIDO.**
- A direção é favorável nos dois sistemas: o erro de teste mediano caiu
  12% no WH e 9% no SB.
- A significância exigida, após a correção de Holm, não foi alcançada com
  n = 10.
- Pela regra pré-registrada, **o A1 continua como pacote de referência**. O
  A2 é reportado como **inconclusivo**: favorável, mas não significativo.

## Secundários

- **A2 contra 1.1.0:** o gate do A1 foi atingido.
  - WH: razão 0,177, Holm 0,002.
  - SB: razão 0,084, Holm 0,002.
  - O A2 é tão superior à 1.1.0 quanto o A1 (A1: 0,202 e 0,092).
- **Validação, A2 contra A1:**
  - WH: 0,00781 contra 0,00855, p 0,010;
  - SB: 0,000275 contra 0,000309, p 0,16.
  - O ganho medido na validação aparece no teste com tamanho parecido.
- **CT (fora do critério): pior.**
  - Teste mediano 1,023 contra 0,712 (razão 1,44, p 0,67).
  - 3 divergências no teste em cada braço.
  - Na validação, igual (0,417 contra 0,431).
  - Repete o padrão do E1 e do T7: mais capacidade não ajuda o CT.
- **Custo.**
  - Os modelos ficaram maiores: K mediano WH 61,5 contra 34; SB 53,5
    contra 28,5; CT 23 contra 28.
  - O tempo de parede mediano dobrou: WH 4820 s contra 2294 s; SB 4795 s
    contra 2136 s.

## Leitura

- [artigo] A mudança de capacidade e população é favorável em direção, mas
  não supera o A1 com a força pré-registrada. Custa o dobro do tempo e
  piora o CT.
- [limitação] O teste do WH e do SB já tinha sido aberto no A1. A
  comparação é confirmatória só no sentido fraco.
- [limitação] Com n = 10, um ganho real de cerca de 10% pode passar sem
  significância.
