# A5: relatório (estabilidade certificada de A e limitação de u)

Data: 2026-12-02.
- Pré-registro: `A5_PREREG.md` (commit 6207bbc).
- Lacre 2: `experiments/sealed/HOLDOUT_SEAL.md` (172b566).
- Manifesto: `MANIFEST_A5.txt` (15199a0), enviado antes da análise.
- Resultados brutos: `A5_RESULTS.md`, gerado uma vez.
- Nenhum desvio na execução.

## 1. Decisões pré-registradas

| | Resultado |
|---|---|
| Mudança (S5 contra S4, C1–C3) | **CONFIRMADA**: nenhuma divergência; mediana igual (razão 1,000); casos ruins 0 contra 0 |
| Replicação contra o A1 num registro novo (R1–R2) | **REPLICADA**: S5 0,282 mV contra A1 0,443 mV (razão 0,635), Mann–Whitney p = 3,2×10⁻¹⁵ |

Medianas no lacre 2 (SB, registro `Schroeder80mV`, 131 072 amostras, a
partir da amostra 50; n = 30 por braço):

| S5 | S4 (A4) | DENSE | A1 |
|---|---|---|---|
| **0,282 mV** | 0,282 | 0,371 | 0,443 |

## 2. Leitura honesta

1. **No SB, a mudança não teve efeito, só não fez mal.**
   - A restrição de estabilidade nunca ativa: ρ(A) fica entre 0,966 e
     0,970 nas 30 sementes, e não houve resgate.
   - A limitação de u muda o erro em **menos de 0,01%** em qualquer semente.
     As contagens "13 melhores / 4 piores" do Wilcoxon descritivo são
     diferenças numéricas desse tamanho.
   - Os critérios C1–C3 eram de não inferioridade e robustez. Foram
     atingidos porque S5 ≈ S4, não porque o S5 tenha corrigido algo no SB.
2. **A evidência de que a mudança corrige casos ruins está só no WH, e é de
   desenvolvimento** (segmento do A4, já aberto; variantes escolhidas
   nele):
   - a semente 18, que divergia, foi resgatada (0,59 mV);
   - a 29 foi de 0,89 para 0,58 mV;
   - mediana 0,584 contra 0,612 mV;
   - nenhuma falha, contra 1 no A4.
   - **[limitação]** Não há dado lacrado do WH para confirmar.
3. **O resultado forte do A5 é a replicação do A4 num registro de medição
   separado:**
   - o AEGIS-SS simbólico tem erro 36% menor que o A1 (0,282 contra 0,443
     mV);
   - e 24% menor que o NL-LFR denso (0,371).
   - O denso tem um pior caso de 3,3 mV, e o A1 de 1,32 mV; o SYMB fica
     abaixo de 0,41 mV em todas as sementes.
   - A medida a partir de 1000 dá o mesmo resultado (razão 0,643).
4. **O pior caso do A4 no SB (semente 3, 0,85 mV no segmento do A4) dá 0,249
   mV no Schroeder.** O caso ruim era específico daquele segmento.
5. **Reprodução:**
   - o treino do S4 repete o A4 (V_B idêntico, 30/30);
   - o treino do S5 repete o desenvolvimento (30/30).

## 3. Resultados desfavoráveis e limitações [limitação]

1. **A limitação de z custa erro no Schroeder.**
   - Sem limitação nenhuma, a mediana do SYMB é 0,2685 mV; com a margem
     pré-registrada (c = 0,1), é 0,2815 mV (+5%).
   - A margem foi escolhida no `test_multisine`, cujo z fica dentro da
     faixa do treino. O Schroeder tem amplitude maior, e a limitação corta
     sinal útil.
   - Em troca, sem limitação, **1 semente diverge** (17).
   - É um compromisso entre robustez e precisão sob extrapolação de
     amplitude, ainda não resolvido. Uma margem adaptativa, ou nenhuma
     limitação quando ρ(A) é certificado, ficaria para um estudo futuro com
     um lacre novo.
2. **O passo 1 não foi testado onde importa.** No SB as salvaguardas não
   ativam, e o WH não tem lacre.
3. **O desenvolvimento teve 4 variantes.** As 3 primeiras falharam ou ficaram
   incompletas no WH (rejeitar passos do LM trava a otimização). A variante
   registrada foi desenhada olhando o segmento do A4.
4. **A garantia de não divergência é condicional:**
   - ρ(A) < 0,999 é certificado;
   - z e u são limitados;
   - o denominador não degenera (|1 + D| ≥ 0,1, que continua sendo regra
     de divergência).
5. **Assimetria de condições iniciais:**
   - o A1 parte das defasagens do fim do `est.csv`, porque o registro não é
     contíguo;
   - o AEGIS-SS estima x0 com 50 amostras;
   - a medida a partir de 1000 mostra que isso não muda a conclusão.
6. **Escopo:** é o mesmo sistema físico, numa medição separada. Não é um
   teste da literatura. O CT continua fora.

## 4. O que isto muda

- O **AEGIS-SS com estabilidade certificada (variante 4)** pode ser o método
  padrão: não custa nada onde não ativa (SB) e elimina a divergência
  observada no WH (desenvolvimento).
- **A afirmação central fica mais forte:** o AEGIS-SS simbólico supera o A1
  e o NL-LFR denso no SB em **dois** trechos nunca vistos, o segmento do A4
  e um registro separado.
- **Pendências (decisão do usuário):**
  - a margem de limitação sob extrapolação de amplitude (§3.1);
  - o CT, com benchmark novo (licença);
  - a estratégia do artigo.
