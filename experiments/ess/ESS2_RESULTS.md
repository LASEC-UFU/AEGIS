# E-SS, portão 2: resultados (validação)

Gerado por `tool/experiments/ess2_analysis.dart` (ESS2_PREREG.md §4–§5). Só `est.csv`; teste e segmentos lacrados não lidos. Medida principal: V_B (segunda metade da validação); divergência = +∞.

## wiener_hammerstein (unidade: mV; n = 30; A1 validação completa mediana 8.549)

| braço | mediana V_B | mediana V_A | mediana validação | mediana treino | melhor V_B | divergências | mediana termos de g |
|---|---|---|---|---|---|---|---|
| DENSE | 0.8673 | 0.9095 | 0.9311 | 0.8194 | 0.3974 | 0 | 8.0 |
| SYMB | 0.3505 | 0.3795 | 0.3685 | 0.3724 | 0.2355 | 6 | 7.0 |

SYMB/DENSE: razão das medianas de V_B 0.404; melhores / piores 23 / 7; Wilcoxon unilateral (descritivo) p = 0.1053.
Critério (≤ 1,05 × DENSE e termos ≤ 8): **ATINGIDO**.
Estruturas escolhidas (n = 24): com tanh 23, com expoente não inteiro 21, com denominador 14.

Melhor semente SYMB (seed 9, V_B 0.2355):

```
w1 = (0.0464028*z1^2 + 0.00286148*z1^3 + 7.32932e-05*u^1.5*tanh(u)^0.5) / (1 + -0.87888*tanh(z1)^2); w2 = (-0.234202*z2^5) / (1 + 0.582233*z2^3 + 0.624121*tanh(z2)^4 + 0.507209*z2^1.5*z2^2.5)
```

Tempo mediano por semente: 536 s.

## silverbox (unidade: mV; n = 30; A1 validação completa mediana 0.3092)

| braço | mediana V_B | mediana V_A | mediana validação | mediana treino | melhor V_B | divergências | mediana termos de g |
|---|---|---|---|---|---|---|---|
| DENSE | 0.1903 | 0.1944 | 0.1923 | 0.1852 | 0.1881 | 0 | 12.0 |
| SYMB | 0.1863 | 0.1911 | 0.1888 | 0.1819 | 0.1829 | 1 | 8.0 |

SYMB/DENSE: razão das medianas de V_B 0.979; melhores / piores 26 / 4; Wilcoxon unilateral (descritivo) p = 0.0001.
Critério (≤ 1,05 × DENSE e termos ≤ 12): **ATINGIDO**.
Estruturas escolhidas (n = 29): com tanh 26, com expoente não inteiro 23, com denominador 16.

Melhor semente SYMB (seed 13, V_B 0.1829):

```
w1 = (0.0743581*tanh(z1)^3 + 3.16531e-05*z1^4 + 0.00998555*z1^2.5) / (1 + 0.000113106*z1^6); w2 = (0.0330374*z2^3)
```

Tempo mediano por semente: 118 s.

## cascaded_tanks (unidade: V; n = 30; A1 validação completa mediana 0.4312)

| braço | mediana V_B | mediana V_A | mediana validação | mediana treino | melhor V_B | divergências | mediana termos de g |
|---|---|---|---|---|---|---|---|
| DENSE | 0.5410 | 0.3375 | 0.5302 | 0.1013 | 0.2999 | 0 | 4.0 |
| SYMB | 0.7370 | 0.4347 | 0.6162 | 0.09246 | 0.3019 | 4 | 7.0 |

SYMB/DENSE: razão das medianas de V_B 1.362; melhores / piores 15 / 15; Wilcoxon unilateral (descritivo) p = 0.6557.
Estruturas escolhidas (n = 26): com tanh 22, com expoente não inteiro 23, com denominador 10.

Melhor semente SYMB (seed 8, V_B 0.3019):

```
w1 = (-86.6186*z1^3 + 139.381*z1^2*z2); w2 = (-45.0527*z2^4*u^4 + -343.247*z2^4)
```

Tempo mediano por semente: 12 s.

## Decisão do portão 2 (ESS2_PREREG.md §4)

**ATINGIDO: AEGIS-SS simbólico é o candidato para a confirmação (A4).**
