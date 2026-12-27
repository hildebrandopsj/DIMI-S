# Módulo Materiais (`MateriaisService`)

O módulo **Materiais** (`lib/services/materiais_service.dart`) centraliza a derivação das propriedades mecânicas, de deformação e de dimensionamento do concreto e do aço conforme a **ABNT NBR 6118**, além de fornecer os catálogos de bitolas comerciais usados pelas demais etapas do **DIMIS**.

Ele é o primeiro elo da cadeia de cálculo do `ProjetoController`, alimentando `FlexaoService`, `CortanteService`, `TorcaoService`, `FissuracaoService`, `DeformacaoService`, `FadigaService` e `DetalhamentoService`.

---

## Fluxograma de processamento

```mermaid
flowchart TD
    A["Entradas: gammaS, gammaC, fck, agregado, acoFyk, acoFywk"] --> B["Validação de coeficientes: gS > 0 (padrão 1,15) e gC > 0 (padrão 1,4)"]
    B --> C{"fck <= 50 MPa?"}

    C -- "Sim (Grupos I)" --> D1["fctm = 0,3 * fck^(2/3)"]
    C -- "Não (Grupo II: 55-90 MPa)" --> D2["fctm = 2,12 * ln(1 + 0,1*(fck + 8))"]

    C -- "Sim" --> E1["eci = alphaE * 5600 * sqrt(fck)"]
    C -- "Não" --> E2["eci = 21500 * alphaE * (fck/10 + 1,25)^(1/3)"]

    C -- "Sim" --> F1["lambda = 0,80 | alphaC = 0,85 | epsC2 = 2,0‰ | epsCu = 3,5‰"]
    C -- "Não" --> F2["lambda, alphaC, epsC2 e epsCu interpolados por fck"]

    B --> G["Resistências do concreto: fcd, alphaV2, fcd1..3, fctkInf, fctkSup, fctd"]
    D1 --> G
    D2 --> G

    E1 --> H["Deformabilidade: alphaI, ecs, gc = ecs/2,4"]
    E2 --> H

    B --> I{"fck <= 40 MPa?"}
    I -- "Sim" --> I1["etaC = 1,0"]
    I -- "Não" --> I2["etaC = (40 / fck)^(1/3)"]

    B --> J["Aço: fyd = fyk/gS, fywd = fywk/gS, Es = 210000 MPa, epsYd"]
    A --> K["Tabela rhoMin por fck (fallback 0,15%)"]
    A --> L{"acoFyk == CA60 (600 MPa)?"}
    L -- "Sim" --> L1["bitolas = _bitolasCA60"]
    L -- "Não" --> L2["bitolas = _bitolasPadrao"]

    G & H & I1 & I2 & F1 & F2 & J & K & L1 & L2 --> M["ResultadosMateriais"]

```

---

## Entradas e catálogos

| Parâmetro / Constante | Tipo | Unidade / Escopo | Observação |
| --- | --- | --- | --- |
| `gammaS` | `double` | adimensional | Fallback para `1.15` se `<= 0` |
| `gammaC` | `double` | adimensional | Fallback para `1.4` se `<= 0` |
| `fck` | `int` | MPa | `opcoesFck` vai de `20` a `90` (passo de 5) |
| `agregado` | `TipoAgregado` | enum | `basalto` (1,2), `granito` (1,0), `calcario` (0,9), `arenito` (0,7) |
| `acoFyk` | `ClasseAco` | MPa | `ca25` (250), `ca50` (500), `ca60` (600) |
| `acoFywk` | `ClasseAco` | MPa | Mesmas classes de `ClasseAco` |

* **Bitolas longitudinais (`bitolas`):** seleciona `_bitolasCA60` (3,4 mm a 10 mm + `Nenhuma`) quando `acoFyk.valorMPa == 600.0`; caso contrário, `_bitolasPadrao` (5 mm a 32 mm + `Nenhuma`).
* **Bitolas de estribo (`bitolasEstribo`):** sempre usa `_bitolasPadrao`.

---

## Memória de cálculo e premissas

### 1. Concreto — resistências e cisalhamento

* $\text{fcd} = \text{fck} / \gamma_c$
* $\alpha_{v2} = 1 - \text{fck} / 250$
* Reduções auxiliares de resistência de cálculo: `fcd1 = fcd * alphaV2 * 0.85`, `fcd2 = fcd * alphaV2 * 0.6`, `fcd3 = fcd * alphaV2 * 0.72`.
* Tração:
* Se $\text{fck} \le 50\text{ MPa}$: $f_{ctm} = 0{,}3 \cdot \text{fck}^{2/3}$.
* Se $\text{fck} > 50\text{ MPa}$: $f_{ctm} = 2{,}12 \cdot \ln(1 + 0{,}1 \cdot (\text{fck} + 8))$.
* $f_{ctk,\text{inf}} = 0{,}7 \cdot f_{ctm}$, $f_{ctk,\text{sup}} = 1{,}3 \cdot f_{ctm}$ e $f_{ctd} = f_{ctk,\text{inf}} / \gamma_c$.



### 2. Concreto — módulo, deformações e diagrama retangular

* $\alpha_i = 0{,}8 + 0{,}2 \cdot (\text{fck} / 80)$.
* Módulo inicial $E_{ci}$:
* $\text{fck} \le 50\text{ MPa}$: $\alpha_E \cdot 5600 \cdot \sqrt{\text{fck}}$.
* $\text{fck} > 50\text{ MPa}$: $21500 \cdot \alpha_E \cdot (\text{fck}/10 + 1{,}25)^{1/3}$.


* Módulo secante $E_{cs} = \alpha_i \cdot E_{ci}$ e grandeza auxiliar `gc = ecs / 2.4`.
* $\eta_c = 1{,}0$ para $\text{fck} \le 40\text{ MPa}$; caso contrário, $(40 / \text{fck})^{1/3}$.
* Parâmetros do diagrama retangular simplificado:
* $\text{fck} \le 50\text{ MPa}$: $\lambda = 0{,}8$, $\alpha_c = 0{,}85$, $\varepsilon_{c2} = 2{,}0\text{‰}$, $\varepsilon_{cu} = 3{,}5\text{‰}$.
* $\text{fck} > 50\text{ MPa}$: $\lambda = 0{,}8 - (\text{fck} - 50)/400$, $\alpha_c = 0{,}85 \cdot (1 - (\text{fck} - 50)/200)$, $\varepsilon_{c2} = 2{,}6 + 0{,}085 \cdot (\text{fck} - 50)^{0{,}53}$, $\varepsilon_{cu} = 2{,}6 + 35 \cdot ((90 - \text{fck})/100)^4$.



### 3. Aço e taxa mínima

* $f_{yd} = f_{yk} / \gamma_s$ e $f_{ywd} = f_{ywk} / \gamma_s$.
* $E_s = 210000\text{ MPa}$ (constante) e $\varepsilon_{yd} = (-f_{yd} / E_s) \cdot 1000\text{‰}$.
* $\rho_{\min}$ (`%`) é consultada na tabela interna por `fck` (ex.: `0.15` para 25–30 MPa, `0.164` para 35 MPa, `0.208` para 50 MPa, até `0.256` para 90 MPa), com retorno padrão `0.15` caso o `fck` não conste no mapa (como `20`).

---

## Pontos de atenção na manutenção

* **Coerência de `fyk` com o controlador:** o `ProjetoController` deriva `fyk` para `TorcaoService` a partir de `fyd * gammaS`, enquanto `MateriaisService` calcula `fyd` a partir de `acoFyk.valorMPa / gS`.
* **Valores fora da tabela de `rhoMin`:** `fck = 20` está em `opcoesFck`, mas não aparece na tabela `_calcularRhoMin`, caindo no fallback `0.15`.
* **Unidades em `ResultadosMateriais`:** tensões e módulos estão em **MPa**; `epsC2`, `epsCu` e `epsYd` estão em **‰**; `rhoMin` está em **%**; diâmetros das bitolas estão em **mm**.