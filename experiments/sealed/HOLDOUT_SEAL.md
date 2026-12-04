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

## Lacre 2 (2026-12-02), para o A5

O lacre acima foi usado no A4 (`experiments/a4/A4_REPORT.md`) e não serve
mais para confirmação.

| Sistema | Arquivo bruto | Segmento lacrado | Amostras | Situação até o lacre |
|---|---|---|---|---|
| SB | `SilverboxFiles.zip` → `Schroeder80mV.csv` (SHA-256 do zip em `docs/BENCHMARKS.md`) | registro inteiro (V1 entrada, V2 saída, sem pré-processamento, como o `SNLS80mV`) | 131 072 | Nenhum script, resultado ou análise o referencia (busca no repositório em 2026-12-02). Antes do lacre, lido **só o perfil de amplitude da entrada V1** (blocos de 4096): multisseno de valor eficaz 0,027 a 0,028 e picos até ±0,11, contra 0,023 e ±0,09 no `est.csv`. Ou seja, há extrapolação leve de amplitude. A saída V2 não foi lida. |
| WH | — | nenhum | — | Os trechos nunca usados do registro ([0, 5200) e [184000, 188000)) têm entrada em repouso (perfil só de u, `a5_prepare.dart profile`). O WH não tem mais dado lacrado. |

Regras: as mesmas 1 a 4 acima. O registro Schroeder é uma medição separada
do mesmo sistema, com os mesmos ajustes de medição (README do pacote). Ainda
assim é o mesmo sistema físico e não é um teste da literatura.

## Lacre 3 (2026-12-03): Wiener–Hammerstein com ruído de processo (WH-PN)

Decisão do usuário: "pode baixar o WH-PN e fazer o lacre 3". A escolha do benchmark e a licença estão em `docs/architecture/18_BENCHMARK_CONFIRMACAO.md`.

- **Licença:** CC BY-SA 4.0 (4TU.ResearchData, doi:10.4121/12952124).
- **Citação:**
  - M. Schoukens e J.P. Noël, *Wiener-Hammerstein benchmark with process noise*, 4TU.ResearchData;
  - *Three Benchmarks Addressing Open Challenges in Nonlinear System Identification*, IFAC World Congress 2017, doi:10.1016/j.ifacol.2017.08.071.
- **Pacote:** `experiments/data/raw/wh_process_noise/WienerHammersteinFiles.zip`, baixado em 2026-12-03 de `https://data.4tu.nl/file/1f194001-affa-4459-870a-ad9e9d9146f9/2dbbc046-1ac2-43b2-bf4e-53b5a4be8b96`.
  - 423 134 764 bytes, igual ao tamanho publicado no 4TU.
  - **SHA-256:** `8f3aa4d96784567cbd62598c5456d52263899e392d0cfd54a4e37abe369fbf25`.
  - Fora do git (`experiments/data/raw/` é ignorado).

| Membro do zip | Papel | CRC32 (zip) | SHA-256 | Situação |
|---|---|---|---|---|
| `WH_TestDataset.csv` | **teste oficial, lacrado** (multisine e varredura senoidal, sem ruído de processo; o README diz "not to be used during the model estimation") | a29e5fb0 | `18bc1f2836dba5768c7d079dd213ac10e6c3e7a11306652e072f45ebd6a86963` | **não extraído nem aberto**; o hash foi calculado em fluxo (`unzip -p \| sha256sum`) |
| `WH_TestDataset.mat` | mesmo teste, em .mat | 1f5c802b | `9d28e9ea38bc49420cd85036f1097bcfd8bf4988c2e1189ce2276c1045ac4d99` | idem |
| `WH_EstimationExample.csv` | estimação de exemplo: 10 realizações de multisine × 2 períodos × 4096 pontos; colunas r(10), u(10), y(10), fs | e27ff716 | `eb382a7a6cdbe95464f9717a732cc932b0d0ce2748908a59201131d225345fbd` | extraído; lidos só o cabeçalho e a primeira linha |
| demais medições (varredura, senos, triângulos, multisine combinado, multisine com fade-out, entrada zero) | dados de estimação adicionais permitidos pelo benchmark | — | — | ficam no zip, não extraídos |

O que se sabe do teste **antes de abri-lo** (só pela documentação oficial):
- multisine de fase aleatória e varredura senoidal, ambos com 0,71 V_rms, DC–15 kHz;
- um período em regime;
- medidos sem ruído de processo;
- a métrica é o RMSE de simulação sobre todas as amostras do teste.

**Regras:**
1. Valem as regras 1 a 4 do lacre original.
2. O teste só é extraído por um script de preparação **depois** do commit do pré-registro do estudo que o usa.
3. O script confere o SHA-256 do zip e do membro.
4. Toda escolha de estrutura, parâmetros, margem e critério de parada usa só dados de estimação: o exemplo e, se o pré-registro disser, as medições adicionais.
5. Se o lacre for violado (o teste aberto antes do pré-registro), isso é registrado e o teste perde o valor confirmatório.

## Lacre 4 (2026-12-04): medições adicionais do WH-PN

Decisão do usuário (2026-12-04): "sim, siga com a média dos períodos da varredura". Ou seja, o A9 passa a usar a varredura senoidal média como validação quase sem ruído no desenvolvimento. Os testes oficiais do WH-PN já foram abertos no A8 e não servem para confirmar o A9. Por isso, **antes de extrair a varredura**, lacrei todas as outras medições adicionais do pacote. Assim, um registro não usado fica reservado para a confirmação do A9. O que exatamente vai para a confirmação será decidido no pré-registro do estudo que a fizer.

Os hashes foram calculados em fluxo (`unzip -p | sha256sum`), sem extrair e sem ler os valores.

| Membro do zip | Papel | CRC32 (zip) | SHA-256 |
|---|---|---|---|
| `WH_SineSweepInput_meas.csv` | **liberado para desenvolvimento** (validação do A9: média dos períodos 2–100) | 2880e6de | `956b457620abcd7bd9cfc526aebfc9956846498e644304a331989bae00b1f727` |
| `WH_CombinedZeroMultisineSinesweep.csv` / `.mat` | **lacrado** | 3192db7b | `899ac172fe4a207c166cf87365de6f5daec71571484449fcdbbc9c3485636136` / `e0e26134086a20f593a76bd7714bd71879d838bec3281e7df5306aea9c9d3337` |
| `WH_MultisineFadeOut.csv` / `.mat` | **lacrado** | 5e92765f | `4bae39408fa85cb422c83285b5fcca516d3820faa8a1120ab34ee05e0151c620` / `ae97baac751139ccb0876a8df60a57c5b4cf26dd7404368da09bbd20ef3176a6` |
| `WH_SineInput_meas.csv` / `.mat` | **lacrado** | 29d8bccf | `930129bae60ee5a0e7a4e1e033ea0f57e81b952455f0aebe727cea68a3f5ed85` / `09056e3b3c35a76d380a02810867da63f93204951daa456fa569ac92bdc89ec6` |
| `WH_Triangle_meas.csv` / `.mat` | **lacrado** | 2ca36c68 | `f13df56b4ac500c592fefd58b819c8b1e746776dd2da7cbd24e09d6c117b9827` / `7d8ccc56ac0c33d84050cbcdbd65c88736b4f23c0b16f45564c84fd5f8701dcb` |
| `WH_Triangle2_meas.csv` / `.mat` | **lacrado** | ce8cbb9d | `be5f27a1ff3040dae330c828d4fc58a22d4d106cba3dc7e918f95672cd39b364` / `7f34d853ed80f984acf32e36f19552a00a3e75c70df2bb505c41e8f074e1d04f` |
| `WH_ZeroMeas.csv` / `.mat` | **lacrado** | 4cd2a1f6 | `bcf3e13e72fb1287a11da7b3137a3f95328154aceae396e5ccbbb1f556b29e0d` / `4cb8886b3fc1436da082dc7ba85cf852ea9a471cf23290bed777a73218640ea3` |

Da varredura, antes da regra abaixo, foram lidos só o cabeçalho, as contagens e fs:
- 302 colunas: r, u e y com 100 colunas cada, mais fs;
- 64 161 linhas de dados;
- fs = 78 125 Hz, igual ao da estimação.

**Regra da validação, fixada antes de ler os valores:** coluna p = período p, para u e para y.
- O período 1 é descartado como transitório.
- `sweep_avg.csv` tem u e y médios dos períodos 2–100 (99 períodos), nas 64 161 linhas.
- O deslocamento de 1 amostra mencionado no README não é compensado, como na estimação.
- O desvio-padrão de y entre os períodos, dividido por √99, é registrado como estimativa do ruído que sobra na média.
- A pontuação usa a mesma métrica dos testes: simulação a partir da amostra 50, extensão linear limitada a M = 0,1.

Regras do lacre 4: as mesmas 1 a 5 do lacre 3. Os membros lacrados só são extraídos por um script chamado depois do commit do pré-registro que os cite.
