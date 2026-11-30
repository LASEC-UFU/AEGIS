# Lacre de teste novo (holdout interno)

Data: 2026-11-30. Proposto no doc 17 §4.4. O usuário autorizou seguir a
proposta ("pode prosseguir", 2026-11-30).

**Motivo.** Os testes oficiais do WH, do SB e do CT já foram abertos (A1, A2
e A3). Para confirmar mudanças futuras sem viés de quem já viu o teste,
reservamos segmentos do **treino oficial** que nenhuma execução carregou até
esta data.

## Segmentos lacrados

| Sistema | Arquivo bruto (SHA-256 em `docs/BENCHMARKS.md`) | Segmento lacrado (índices do registro bruto) | Amostras | Situação até o lacre |
|---|---|---|---|---|
| WH | `WienerHammerBenchMark.mat` | [65200, 105200), equivalente às linhas [60000, 100000) de `processed/wiener_hammerstein/est_full.csv` | 40 000 | O `est_full.csv` foi gerado por `prepare_benchmarks.dart`, mas nenhum script, resultado ou análise o referencia (busca no repositório em 2026-11-30). Os experimentos usam só `est.csv` = [5200, 25200) |
| SB | `SNLS80mV.csv` | multisine [60650, 105712) | 45 062 | Nunca extraído: `est.csv` = [40650, 60650) e `test_multisine` = [105712, 127400) |

O CT não tem dado extra. Para confirmar no CT, é preciso um benchmark novo
(decisão de licença do usuário).

## Regras

1. Nenhuma ferramenta, script ou análise lê esses segmentos até uma
   confirmação pré-registrada que os cite explicitamente, com o pré-registro
   enviado ao git **antes** da extração.
2. Os segmentos [25200, 65200) do WH (40 mil) **não** são lacrados. Ficam
   livres para desenvolvimento com mais dados (opção I-1 do doc 17).
3. A extração, quando ocorrer, registra o SHA-256 do CSV gerado no
   manifesto da confirmação.
4. Limite: é o mesmo experimento físico do treino. Serve para comparação
   interna, não contra números de teste da literatura.
