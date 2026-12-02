# A4: relatório (confirmação no segmento lacrado)

Data: 2026-12-02. Pré-registro: `A4_PREREG.md` (commit 70f62f5). Desvio:
reinício da máquina durante o A1, retomado só nas sementes faltantes
(f92f279). Manifesto com hashes: `MANIFEST_A4.txt` (adf87f6), enviado antes
da análise. Resultados brutos: `A4_RESULTS.md`, gerado uma vez.

## 1. Decisão pré-registrada

**CONFIRMADO no WH e no SB.** No segmento lacrado, o AEGIS-SS simbólico
supera o A1 e não perde para o NL-LFR denso.

| | SYMB | DENSE | A1 | SYMB/A1 | p Holm (SYMB < A1) | SYMB/DENSE |
|---|---|---|---|---|---|---|
| WH (mV, mediana) | **0,612** | 1,341 | 9,807 | 0,062 | 4,8×10⁻¹³ | 0,456 |
| SB (mV, mediana) | **0,202** | 0,207 | 0,307 | 0,660 | 4,8×10⁻¹³ | 0,979 |

- n = 30 em cada braço.
- Medida: RMSE de simulação livre a partir da amostra 50, com a limitação
  de z pré-registrada.
- A medida a partir da amostra 1000 dá as mesmas conclusões
  (WH 0,616 / 1,347 / 9,822; SB 0,202 / 0,206 / 0,306).

## 2. Leitura

- **WH:** erro 16× menor que o A1, que até aqui era o melhor NARX.
  - Todas as 29 sementes simbólicas que não divergiram ficam abaixo da
    melhor do A1 (8,30 mV). A pior delas fica abaixo de 8,3 mV.
  - Contra o denso, 20 sementes melhores e 4 piores. As outras 6 recuaram
    para o denso, então são iguais.
- **SB:** erro 34% menor que o A1.
  - Contra o denso, o ganho é pequeno (2%), mas muito consistente: 27
    sementes melhores e 2 piores.
- **Reprodução:** as 60 execuções do AEGIS-SS repetiram bit a bit o V_B
  do portão 2.
- **Ordem de grandeza (não comparável diretamente):**
  - WH: SUBNET/NL-LFR reportam 0,24 a 0,30 mV no **teste oficial**;
  - SB: a literatura fica entre 0,23 e 0,36 mV;
  - este segmento é do treino oficial (`HOLDOUT_SEAL.md` regra 4).

## 3. Resultados desfavoráveis e limitações [limitação]

1. **Sem a salvaguarda, o NL-LFR denso diverge em 15/30 sementes no WH.**
   O SYMB diverge em 7/30, inclusive as que recuaram para o denso.
   - O ganho no WH depende da limitação de z.
   - A limitação foi fixada antes do lacre, em dados de desenvolvimento
     (§8.1 do pré-registro).
   - Ainda assim, é um componente que o NL-LFR da literatura não usa
     desse modo.
2. **Uma divergência do SYMB no WH mesmo com a limitação** (semente 18,
   sem recuo).
   - Diverge em todas as margens, por volta da amostra 2000.
   - Com z limitado, g é limitado e o denominador é ≥ 1. Hipótese, não
     verificada porque os parâmetros não foram guardados: instabilidade da
     parte linear (A), que a limitação não impede.
   - Pela regra pré-registrada, conta como +∞.
3. **Pior caso do SB:** semente 3, 0,85 mV, contra 0,20 na mediana.
   - Estrutura com `u^7`, sem limitação, e dois denominadores.
   - O termo em u não é limitado. É candidato a restrição na gramática.
4. **A margem de limitação foi escolhida por sistema** (0 no WH, 0,1 no
   SB), no desenvolvimento.
5. **Assimetria de condições iniciais no WH:**
   - o A1 parte das defasagens do fim do `est.csv`, porque o segmento não é
     contíguo;
   - o AEGIS-SS estima x0 com 50 amostras;
   - a medida a partir de 1000 mostra que isso não muda nada (9,82 contra
     9,81 mV no A1).
6. **Escopo:**
   - o segmento é do mesmo experimento físico do treino;
   - o CT não foi confirmado: não há dado lacrado e o AEGIS-SS falhou nele
     no portão 0;
   - os testes oficiais do WH e do SB já tinham sido abertos no A1, por
     isso este segmento foi usado.
7. **Desvio:** reinício da máquina no meio do A1. Retomado sem perda e sem
   leitura de métricas (`resume_a1.sh`).

## 4. O que isto muda

- O programa passa a ter um método principal novo, o **AEGIS-SS**:
  base linear de espaço de estados, não linearidade simbólica evoluída
  (com `tanh`, expoentes reais e forma racional), recuo para o denso e
  limitação de z. Ele está confirmado num segmento nunca visto, nos dois
  sistemas.
- **Próximos passos sugeridos (decisão do usuário):**
  1. Estabilidade garantida da parte linear (restrição de raio espectral)
     e limitação também de u, para eliminar os casos 2 e 3. Exige novo
     desenvolvimento e um novo lacre, porque este já foi usado.
  2. CT: precisa de outra base (saturação ou física) e de um benchmark
     novo para confirmação (licença).
  3. Estratégia do artigo: o resultado central passa a ser o AEGIS-SS.
