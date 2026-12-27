# Módulo Torção (`TorcaoService`)

O módulo **Torção** (`lib/services/torcao_service.dart`) dimensiona e verifica elementos estruturais à torção pura ou combinada com flexão e cortante no estado limite último conforme a **ABNT NBR 6118**, calculando a parede equivalente ($h_e$), a seção vazada efetiva ($A_e$, $u_e$), a resistência das bielas ($T_{Rd2}$), a interação cortante + torção, as armaduras transversais ($A_{90}$) e longitudinais ($A_{sl}$) e suas distribuições horizontal e vertical.

No **DIMIS**, ele recebe dados de `MateriaisService`, `CortanteService`, `FlexaoService` e `ArranjoService`, e alimenta `ArmadurasService`.

---

## Fluxograma de processamento

```mermaid
flowchart TD
    A["Entradas: tsdKNm, indiceHe, bwCm, hCm, acRCm2, uCm, cCm, phiTMm, phiLMm, Materiais, Cortante, Flexão"] --> B["Normalização: tsdAbs = |tsdKNm|, tsdKNcm = tsdAbs * 100<br/>c1Cm = c + phiT/10 + 0,5*(phiL/10), doisC1Cm = 2*c1Cm, aSobreUCm = acR/u"]

    B --> C{"aSobreUCm < doisC1Cm?"}
    C -- "Sim" --> C1["opcoesHe com 1 item: Ac/u ou Ac/u <= bw-2*c1"]
    C -- "Não" --> C2["opcoesHe: [Ac/u, 2*c1]"]

    C1 & C2 --> D["idx = clamp(indiceHe, 0, len-1); heCm = opcoesHe[idx].valorCm"]
    D --> E["Seção vazada: bsCm, hsCm (protegidos >= 0), aeCm2, ueCm"]
    E --> F["thetaUsado = clamp(thetaGraus, 30°, 45°); trd2KNm, tsdTrd2Percent, somaInteracaoPercent, condicaoSecao"]
    F --> G["Transversais: a90PorRamo, a90MinPorRamo (0 se Tsd=0), a90MaisAswPorRamo"]
    G --> H["Longitudinais: asl, aslMin (0 se Tsd=0)"]
    H --> I{"hCm > 60 cm?"}
    I -- "Sim" --> I1["aslHoriz = (bs/100)*asl; aslVert = (hs/100)*asl"]
    I -- "Não" --> I2["aslHoriz = 0,5*(ue/100)*asl; aslVert = 0,0"]
    I1 & I2 --> J["ResultadosTorcao"]

```

---

## Entradas e opções de parede equivalente

| Parâmetro | Unidade / Tipo | Observações de modelagem |
| --- | --- | --- |
| `tsdKNm` | `kN·m` | Usa valor absoluto (`tsdAbsKNm`) |
| `indiceHe` | `int` | Índice em `opcoesHe`, clamped em `[0, opcoesHe.length - 1]` |
| `bwCm`, `hCm`, `acRCm2`, `uCm`, `cCm` | `cm`, `cm²` | Geometria bruta de referência (`acR = bw*h`, `u = 2*(bw+h)`) |
| `phiTMm`, `phiLMm` | `mm` | Padrões `6.3` e `12.5`; entram no cálculo de `c1Cm` |
| `alphaV2`, `fcdMPa`, `fctmMPa`, `fykMPa`, `fydMPa`, `fywdMPa` | `MPa` / adim. | Convertidos para `kN/cm²` dividindo por `10` |
| `thetaGraus`, `vsdVrd2Percent`, `aswCm2PorM`, `numRamos`, `asPeleCm2` | `°`, `%`, `cm²/m`, `cm²` | `thetaGraus` limitado a `[30°, 45°]`; `nr` fallback para `2` se `<= 0` |

---

## Memória de cálculo e regras principais

### 1. Parede equivalente e seção vazada

* $c_1 = c + \frac{\phi_t}{10} + 0{,}5 \cdot \frac{\phi_l}{10}$ (em cm), $2c_1 = 2c_1$ e $A_c/u = A_{c,R}/u$.
* Quando $A_c/u < 2c_1$, `opcoesHe` possui apenas uma opção (`Ac/u` se $A_c/u \le b_w - 2c_1$, ou `Ac/u ≤ bw-2*c1` com $\min(A_c/u, \max(0, b_w - 2c_1))$). Quando $A_c/u \ge 2c_1$, expõe `Ac/u` e `2*c1`.
* `bsCm` e `hsCm` usam `bwCm - doisC1Cm` / `hCm - doisC1Cm` quando `aSobreUCm < doisC1Cm`, e `bwCm - heCm` / `hCm - heCm` caso contrário; `aeCm2` e `ueCm` são calculados com os lados efetivos limitados a `>= 0.0`.

### 2. Verificação resistente e interação

* $T_{Rd2} = \frac{0{,}50 \cdot \alpha_{v2} \cdot f_{cd} \cdot A_e \cdot h_e \cdot \sin(2\theta)}{100}$ (em $\text{kN}\cdot\text{m}$).
* `somaInteracaoPercent = vsdVrd2Percent + tsdTrd2Percent`; `condicaoSecao` é `'Aprovada'` se `<= 100.0` e `'Reprovada'` caso contrário.

### 3. Armaduras transversais, longitudinais e distribuições

* **Transversal (cm²/m):** `a90PorRamo` por equilíbrio geral; `a90MinPorRamo` zerado quando `tsdAbsKNm == 0`; `a90MaisAswPorRamo = a90PorRamo + (aswCm2PorM / nr)`.
* **Longitudinal (cm²/m):** `asl` por equilíbrio geral; `aslMin` zerado quando `tsdAbsKNm == 0`.
* **Distribuição (cm²):** para `hCm > 60.0`, `aslHoriz` e `aslVert` seguem `(bs/100)*asl` e `(hs/100)*asl`; para `hCm <= 60.0`, `aslHoriz` vale `0.5*(ue/100)*asl` e `aslVert` vale `0.0`. O campo `asPele` repassa `asPeleCm2`.

---

## Pontos de atenção na manutenção

* **Consistência de `c1Cm` nos testes:** com `c = 3.0 cm`, `phiT = 6.3 mm` e `phiL = 12.5 mm`, `c1Cm` é `4.255 cm` (`doisC1Cm = 8.51 cm`); o fator `0.5 * (phiLMm / 10.0)` vale `0.625 cm`.
* **Origem de `fykMPa` no controlador:** `ProjetoController.torcao` passa `fyd * gammaS` como `fykMPa` para `TorcaoService.calcular`.
* **Mínimos com `Tsd == 0`:** `a90MinPorRamo`, `aslMin`, `aslHorizMin` e `aslVertMin` são forçados a `0.0` quando `tsdAbsKNm == 0`.