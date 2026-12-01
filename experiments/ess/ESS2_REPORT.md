# E-SS, portão 2: relatório

Data: 2026-12-01. Pré-registro: `ESS2_PREREG.md` (commit b2bd8e0). Resultados
brutos: `ESS2_RESULTS.md`, gerado uma vez pela análise congelada. Execução
completa: 30/30 sementes por sistema, sem interrupções. Manifesto:
`experiments/results_ess2/MANIFEST.jsonl`. Só `est.csv`: teste e segmentos
lacrados não foram lidos.

## 1. Decisão pré-registrada

**ATINGIDO no WH e no SB.** O AEGIS-SS simbólico é o candidato para a
confirmação A4 no teste lacrado, que terá pré-registro próprio.

| | DENSE V_B (mediana) | SYMB V_B (mediana) | razão | termos (DENSE → SYMB) | melhores/piores | divergências SYMB |
|---|---|---|---|---|---|---|
| WH | 0,867 mV | **0,351 mV** | 0,40 | 8 → 7 | 23 / 7 | 6 |
| SB | 0,190 mV | **0,186 mV** | 0,98 | 12 → 8 | 26 / 4 | 1 |
| CT (exploratório) | 0,541 V | 0,737 V | 1,36 | 4 → 7 | 15 / 15 | 4 |

Referência descritiva (validação completa, mediana): A1 WH 8,55 mV, SB 0,309 mV, CT 0,431 V.

## 2. Leitura

- **WH:** o simbólico reduziu o erro mediano em 2,5× com menos termos.
  - Melhor semente: 0,236 mV, na faixa de SUBNET/NL-LFR da literatura
    (0,24 a 0,30 mV, que são números de teste; este é de validação, então
    não é diretamente comparável).
  - Contra o A1, a mediana é 24× menor.
- **SB:** ganho pequeno (2%), mas muito consistente (26/30, p = 0,0001
  descritivo), com um terço a menos de termos.
- **Primitivas que a busca escolheu:**
  - `tanh` em 23 de 24 (WH) e 26 de 29 (SB);
  - expoente não inteiro em 21/24 e 23/29;
  - denominador em 14/24 e 16/29.
  - A gramática nova é usada, e não por acaso.
- **CT:** o simbólico piorou e ficou instável. Treino 0,09 V contra
  validação 0,6 V, sobreajuste claro. A base linear do CT já falhava no
  portão 0. O CT continua fora do escopo do AEGIS-SS nesta forma.

## 3. Resultados desfavoráveis e limitações [limitação]

1. **Divergências do SYMB: 6/30 no WH, 1/30 no SB, 4/30 no CT.** Em todas,
   os 3 candidatos têm `diverged_at_start`.
   - A estrutura e o θ vêm da busca memética nas primeiras 4000 linhas de
     treino (n_sub).
   - Simulados no treino inteiro, explodem antes de qualquer iteração.
   - Termos de potência alta ou racionais sem limite extrapolam para fora da
     faixa vista no subconjunto.
   - O DENSE da mesma semente não divergiu em nenhum desses casos.
   - Pela regra pré-registrada, contam como +∞. Isso derruba o Wilcoxon do
     WH para p = 0,105, apesar de 23/30 melhores. O critério (medianas)
     passou mesmo assim.
2. **Sem recuo para o denso.** O protocolo não previa voltar ao DENSE quando
   todos os candidatos simbólicos divergem. Essa regra é óbvia e barata, mas
   é decidida **depois** de ver estes dados. Só entra no A4 se for
   pré-registrada, e o portão 2 não é reavaliado com ela.
3. **Gramática redundante.** Aparecem fatores repetidos do mesmo sinal, como
   `z2^1.5*z2^2.5` (equivale a uma só potência híbrida). Isso infla a
   contagem de termos e a interpretabilidade sem ganho; é uma limpeza de
   leitura para o A4.
4. **Validação, não teste.**
   - V_A escolheu o iterado e o candidato; V_B é limpa, mas vem da mesma
     série de estimação.
   - A afirmação de desempenho depende do A4 no segmento lacrado.
5. **Custo:** mediana de 536 s por semente no WH (DENSE + SYMB), 118 s no
   SB e 12 s no CT.

## 4. Próximo passo (A4, a pré-registrar antes de abrir o lacre)

Proposta, sujeita à decisão do usuário porque o segmento lacrado só pode
ser usado uma vez:

- **Braços:** SYMB (com o recuo para o DENSE quando todos os candidatos
  divergem), DENSE e A1. n = 30 sementes.
- **Dados e métrica:**
  - WH: segmento lacrado [65200, 105200);
  - SB: multisseno [60650, 105712);
  - métrica: RMSE em simulação livre.
- **Critério:** o SYMB melhor que o A1 e não pior que o DENSE (Wilcoxon
  pareado, Holm entre WH e SB).
- **Fora do A4:** o CT, que precisa de trabalho separado na base linear e
  na saturação.
