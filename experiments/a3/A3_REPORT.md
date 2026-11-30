# A3: relatório

Pré-registro: `A3_PREREG.md`, congelado no commit `9552c99`. Execuções: 180
de 180, sem falhas (2026-11-29 15:36 a 2026-11-30 04:05). Manifesto:
`MANIFEST_A3.txt`, commit `1dab601`, enviado antes da análise. A análise
rodou uma vez; a saída está em `A3_RESULTS.md`.

## Resultado principal (cac5 contra none, teste, 30 sementes)

| sistema | razão mediana | melhores / piores | p (Wilcoxon) | p Holm | critério |
|---|---|---|---|---|---|
| WH | 0,921 | 19 / 11 | 0,024 | 0,047 | atingido |
| SB | 0,983 | 15 / 15 | 0,627 | 0,627 | não atingido |

**Critério principal: NÃO ATINGIDO.** O critério exigia WH e SB.
- **WH:** ganho de cerca de 8% no erro de teste mediano, significativo após
  Holm.
- **SB:** sem efeito detectável.
- Pela regra pré-registrada, o CAC v5 fica como resultado de validação, sem
  confirmação no teste nos dois sistemas.

## Secundários

- **Validação (30 sementes):**
  - WH: 0,00892 contra 0,00927, p 0,052;
  - SB: 0,000294 contra 0,000298, p 0,35.
  - No SB, a vantagem do T9 (9/10 na validação) **não se repete** com 30
    sementes nem na validação. O efeito do T9 no SB provavelmente era
    menor do que n = 10 sugeria.
- **CT (fora do critério; não-dano descritivo):**
  - razão 0,889, 19 melhores contra 10 piores, p 0,030;
  - divergências no teste: 1 com cac5 contra 5 sem agente;
  - K mediano menor (11,5 contra 24,5);
  - na validação, um pouco pior (0,452 contra 0,417, p 0,84).
  - Não-dano atendido. A melhora no teste é exploratória: fora do critério
    e na direção oposta à da validação.
- **Ações:** mediana de 1 ação aceita no WH e no SB, 3,5 no CT.
- **Custo:** tempo de parede parecido no WH e no SB (+8% e +5%), menor no
  CT.

## Leitura

- [artigo] Com 30 sementes, o CAC v5 melhora o WH no teste (p Holm 0,047)
  e não muda o SB.
- [artigo] A evidência de validação do T8 e do T9 no SB, com n = 10,
  superestimou o efeito. Para dimensionar estudos futuros, n = 10 não
  basta para efeitos da ordem de 5%.
- [artigo] No CT, o CAC (que lá ajusta β e α, porque o portão de
  sobreajuste está aberto) reduz o tamanho dos modelos e as divergências
  no teste. É um achado exploratório, para pré-registrar à parte.
- [limitação] O teste do WH e do SB já tinha sido aberto no A1 e no A2. A
  comparação é confirmatória só no sentido fraco.
