# Módulo Cortante (`CortanteService`)

O módulo **Cortante** (`lib/services/cortante_service.dart`) calcula o dimensionamento e as verificações ao esforço cortante no estado limite último conforme a **ABNT NBR 6118** (com ramificação específica de dispensa por $V_{Rd1}$ / Eurocode 2 para lajes espessas), cobrindo resistência das bielas ($V_{Rd2}$), contribuição do concreto ($V_{c0}$, $V_{c1}$), taxa de armadura transversal ($A_{sw}$, $A_{sw,\min}$), espaçamentos máximos e decalagem ($a_l$).

No **DIMIS**, ele recebe dados de `MateriaisService`, `SecaoService` e `FlexaoService`, e alimenta `TorcaoService`, `ArmadurasService` e `FadigaService`.

---

## Fluxograma de processamento

```mermaid
flowchart TD
    A["Entradas: vsdKN, ncpKN, modeloCalculo, thetaGraus, alphaGraus, considerarVc, tipoArmadura, Materiais, Seção, Flexão"] --> B["Normalização: vsd = |vsdKN|, ncp = max(0, ncpKN)<br/>thetaUsado (45° no mod. 1; clamp [30°,45°] no mod. 2), alphaUsado (clamp [45°,90°])"]

    B --> C{"tipoElemento == 'Laje'?"}
    C -- "Sim" --> C1{"hCm > 60 cm?"}
    C1 -- "Sim" --> C2["VRd1 via Eurocode 2 (VRdc)"]
    C1 -- "Não" --> C3["VRd1 via NBR 6118 (tauRd)"]
    C -- "Não" --> C4["vrd1 = null (apenas lajes)"]

    B --> D["VRd2, vsdVrd2Percent e condicaoSecao (Aprovada / Reprovada)"]
    D --> E["vc0 (zera se dominio == '1' ou !considerarVc) e vc1 (modelo 1 vs 2)"]
    E --> F["fywkEfetivoMPa (regra de laje até 35 cm; senão 500 MPa) e fywdMPa"]
    F --> G["vsw = max(0, vsd - vc1), asw, aswMin e vsdMin"]
    G --> H["Espaçamentos máximos: sMax e sRamosMax (vsd/vrd2)"]
    H --> I["Decalagem al (laje 1,5*d; mod. 1 interpolado; mod. 2 com cotTheta - cotAlpha)"]
    I --> J["ResultadosCortante"]

```

---

## Entradas e limites normativos

| Grupo | Parâmetros | Observações de modelagem |
| --- | --- | --- |
| **Esforços e ângulos** | `vsdKN`, `ncpKN`, `modeloCalculo`, `thetaGraus`, `alphaGraus`, `considerarVc`, `tipoArmadura` | `modeloCalculo == 1` força $\theta = 45^\circ$; `modeloCalculo == 2` aplica `clamp(30.0, 45.0)`; $\alpha$ em `[45°, 90°]` |
| **Materiais** | `gammaC`, `gammaS`, `fck`, `fcdMPa`, `fctmMPa`, `fctdMPa`, `alphaV2` | Tensões convertidas de `MPa` para `kN/cm²` dividindo por `10` |
| **Seção / Flexão** | `tipoElemento`, `dominio`, `bwCm`, `hCm`, `dCm`, `acCm2`, `as1Cm2` | `dominio == '1'` zera `vc0`; `tipoElemento == 'Laje'` ativa cálculo de `vrd1` |

---

## Memória de cálculo e regras principais

### 1. Dispensa de armadura transversal (`VRd1` — apenas `Laje`)

* Calcula $\rho_1 = \min(A_{s1}/(b_w d), 0{,}02)$ e $\sigma_{cp} = \vert{}N_{cp}\vert{} / A_c$.
* **Para `hCm <= 60.0` (NBR 6118):** usa $k = \max(1{,}0; 1{,}6 - d_{\text{m}})$ e $\tau_{Rd}$ (com teto em `fck == 60.0` na expressão para `fck > 60.0`).
* **Para `hCm > 60.0` (Eurocode 2):** avalia `v1` e `v2` com `cRdc = 0.18 / gammaC`, `kEc` limitado a `2.0` e `sigmaCpEcKNcm2` limitado a `0.2 * fcdKNcm2`, tomando o maior entre eles.
* `dispensaText` retorna `'Sim'` quando `vsd / vrd1 <= 1.0` e `'Não'` caso contrário.

### 2. Bielas, concreto e armadura transversal

* $V_{Rd2} = 0{,}54 \cdot \alpha_{v2} \cdot f_{cd} \cdot b_w \cdot d \cdot \sin^2\theta \cdot (\cot\alpha + \cot\theta)$.
* $V_{c0} = 0{,}6 \cdot f_{ctd} \cdot b_w \cdot d$ (zerado se `dominio == '1'` ou `considerarVc == false`).
* No **Modelo 1**, $V_{c1} = V_{c0}$. No **Modelo 2**, $V_{c1}$ decai linearmente de $V_{c0}$ (para $V_{sd} \le V_{c0}$) até `0.0` (quando $V_{sd} \to V_{Rd2}$).
* **Tensão efetiva em lajes:** para `tipoElemento == 'Laje'`, `fywkEfetivoMPa` interpola de `fMax` (`345.0 MPa` para `'Conectores'` ou `287.5 MPa` caso contrário, até `h = 15 cm`) para `500.0 MPa` em `h = 35 cm`; fora de lajes, fixa `500.0 MPa`.
* $A_{sw}$ e $A_{sw,\min}$ são retornados em **$\text{cm}^2/\text{m}$**.

### 3. Espaçamentos máximos e decalagem

* **`sMax`:** `min(0.6 * d, 30 cm)` se $V_{sd} \le 0{,}67 V_{Rd2}$; senão `min(0.3 * d, 20 cm)`.
* **`sRamosMax`:** `min(d, 80 cm)` se $V_{sd} \le 0{,}20 V_{Rd2}$; senão `min(0.6 * d, 35 cm)`.
* **Decalagem (`al`):** `1.5 * d` para lajes; no Modelo 1, interpolada e limitada a `[alMin, d]`; no Modelo 2, $\max(0{,}5 \cdot d \cdot (\cot\theta - \cot\alpha),\; a_{l,\min})$, com $a_{l,\min} = 0{,}2 d$ para $\alpha = 45^\circ$ e $0{,}5 d$ nos demais casos.

---

## Pontos de atenção na manutenção

* **Origem de `fywkEfetivoMPa`:** o serviço não usa `acoFywk` diretamente; em vigas ele fixa `500.0 MPa` e em lajes aplica a interpolação própria, o que pode divergir da classe selecionada na aba Materiais.
* **Diferença de escopo em `vrd1`:** a transição entre NBR 6118 e Eurocode 2 ocorre em `hCm > 60.0`, e o ramo de `fck > 60.0` avalia a expressão usando `60.0`.
* **Comparação exata em `vc1`:** o guarda `(vsd - vrd2).abs() < 1e-9` evita divisão por zero quando $V_{sd}$ se aproxima de $V_{Rd2}$.