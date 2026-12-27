# Módulo Detalhamento (`DetalhamentoService`)

O módulo **Detalhamento** (`lib/services/detalhamento_service.dart`) calcula os parâmetros construtivos de ancoragem, dobras/ganchos e emendas por traspasse conforme a **ABNT NBR 6118**, a partir das propriedades dos materiais e das escolhas de detalhamento da barra.

No **DIMIS**, ele fecha a cadeia do `ProjetoController` consumindo `fyk`, `fyd` e `fctd` de `MateriaisService`.

---

## Fluxograma de processamento

```mermaid
flowchart TD
    A["Entradas: phiAncoMm, tipoAncoragem, condicaoConcretagem, pressaoTransversalMPa, beta, porcentagemEmendadas, fykMPa, fydMPa, fctdMPa"] --> B["Normalização: phiCm = phi/10; beta = clamp(0,1); pressao = max(0, p)"]
    B --> C["Coeficientes: alpha (0,7 gancho / 1,0 reta), alpha5 (clamp 0,7..1,0), eta1, eta2, eta3 = 1,0"]
    C --> D["Aderência e ancoragem: fbdMPa, lbCm, lbNecCm, lbMinCm, lbeCm, lbnCm, lbiCm"]
    B --> E["Ganchos 90°: raioDobramentoCm (2,5*phi ou 4*phi), gancho90Cm, descontoDobra90Cm, rMais55PhiCm"]
    C & D --> F["Traspasse: alpha0t, l0tCm, l0cCm, l0tMinCm, l0cMinCm"]
    E & F --> G["ResultadosDetalhamento"]

```

---

## Entradas e catálogos

| Parâmetro / Constante | Tipo | Valores / Unidade | Observação |
| --- | --- | --- | --- |
| `phiAncoMm` | `double` | `mm` | Diâmetro da barra ancorada; convertido para `cm` dividindo por `10` |
| `tipoAncoragem` | `String` | `opcoesTipoAncoragem` (`'Reta'`, `'Com gancho'`) | Define `alpha` (`1.0` ou `0.7`) |
| `condicaoConcretagem` | `String` | `opcoesCondicoesConcretagem` (`'Boa aderência'`, `'Má aderência'`) | Define `eta2` (`1.0` ou `0.7`) |
| `pressaoTransversalMPa` | `double` | `MPa` | Limitada a `>= 0.0` antes de calcular `alpha5` |
| `beta` | `double` | adimensional | Razão $A_{s,\text{calc}} / A_{s,\text{ef}}$; clamped em `[0.0, 1.0]` |
| `porcentagemEmendadas` | `String` | `opcoesPorcentagemEmendadas` (`'≤ 20'`, `'25'`, `'33'`, `'50'`, `'> 50'`) | Define `alpha0t` (`1.2` a `2.0`, fallback `1.2`) |
| `fykMPa`, `fydMPa`, `fctdMPa` | `double` | `MPa` | Herdadas de `MateriaisService` |

---

## Memória de cálculo e regras principais

### 1. Aderência e comprimentos de ancoragem

* **Coeficientes:** $\eta_1$ depende de `fykMPa` arredondado (`1.0` para 240/250 MPa; `1.8` para 320/400 MPa; `2.25` nos demais casos); $\eta_2$ é `1.0` (boa aderência) ou `0.7` (má aderência); $\eta_3$ é fixado em `1.0`.
* **Resistência de aderência:** $f_{bd} = \eta_1 \cdot \eta_2 \cdot \eta_3 \cdot f_{ctd}$ (em MPa).
* **Ancoragem básica:** $l_b = \frac{\phi \cdot f_{yd}}{4 \cdot f_{bd}}$ (em cm, com $\phi$ em cm e tensões em MPa).
* **Ancoragem necessária e limites:**
* `lbNecBaseCm = alpha * lbCm * betaValidado`
* `lbNecCm = lbNecBaseCm * alpha5`, com $\alpha_5 = \text{clamp}(1 - 0{,}04 p,\; 0{,}7;\; 1{,}0)$
* `lbMinCm = max(0.3 * lbCm, max(10.0 * phiCm, 10.0))`
* `lbeCm = max(25.0 * phiCm, max(lbMinCm, lbNecCm))`
* `lbnCm` usa aderência reduzida ($\eta_2 = 0{,}7$); `lbiCm = 10.0 * phiCm`.



### 2. Ganchos e dobras a 90°

* Raio de dobramento: `2.5 * phiCm` para $\phi \le 16\text{ mm}$ e `4.0 * phiCm` acima disso.
* `rMais55PhiCm = max(6.0, rCm + 5.5 * phiCm)`.
* Comprimento do gancho a 90°: `gancho90Cm = 9.0 * phiCm + rCm`.
* Desconto geométrico de dobra: `descontoDobra90Cm = (rCm + phiCm / 2.0) * (pi / 2.0) - 2.0 * (rCm - phiCm)`.

### 3. Emendas por traspasse

* Coeficiente `alpha0t`: `1.2` (`≤ 20`), `1.4` (`25`), `1.6` (`33`), `1.8` (`50`) e `2.0` (`> 50`).
* Comprimentos: `l0tCm = max(alpha0t * lbNecBaseCm, 0.0)` e `l0cCm = max(lbCm * betaValidado, 0.0)`.
* Mínimos: `l0tMinCm = max(0.3 * alpha0t * lbCm, max(15.0 * phiCm, 20.0))` e `l0cMinCm = max(0.6 * lbCm, max(15.0 * phiCm, 20.0))`.

---

## Pontos de atenção na manutenção

* **Base de `l0tCm` vs. `lbNecCm`:** `l0tCm` multiplica `alpha0t` por `lbNecBaseCm` (sem `alpha5`), enquanto `lbNecCm` já incorpora `alpha5`.
* **Comprimento `lbnCm`:** calcula a ancoragem sob condição de má aderência usando `0.7` no lugar de `eta2`, independentemente de `condicaoConcretagem`.
* **Fator `eta3`:** permanece constante em `1.0` na formulação atual, sem redução adicional por diâmetro.