# Módulo Deformação (`DeformacaoService`)

O módulo **Deformação** (`lib/services/deformacao_service.dart`) avalia o Estado Limite de Serviço de deformações excessivas (ELS-DEF) conforme a **ABNT NBR 6118**, calculando o momento de fissuração, a inércia equivalente de Branson ($I_{eq}$), a fluência diferida ($\Delta\xi$, $\alpha_f$), as flechas imediata e diferida e a verificação frente ao limite admissível $L / \text{limiteL}$.

No **DIMIS**, ele recebe dados de `MateriaisService`, `SecaoService` e `ArmadurasService` por meio do `ProjetoController`.

---

## Fluxograma de processamento

```mermaid
flowchart TD
    A["Entradas: mskKNm, lCm, limiteL, flechaElastCm, analiseComo, tFinalMeses, tInicialMeses, Materiais, Seção, Armaduras"] --> B["alphaE = esMPa / ecsMPa; alphaMr; mrKNm"]
    B --> C{"fissurada? (|msk| / mr > 1)"}

    C -- "Não" --> D1["Estádio I: x2Cm = ycgCm, i2Cm4 = i0Cm4, ieqCm4 = i0Cm4"]
    C -- "Sim" --> D2["Estádio II (Retangular ou Tê verdadeira/falsa)"]
    D2 --> E["Branson: n = 3 ('Peça') ou 4 ('Seção'); ieqCm4 = min(i0, calcIeq)"]

    D1 & E --> F["ieqSobreI0 = ieqCm4 / i0Cm4"]
    F --> G["rhoLinha = max(0, asComprimida) / (bw*d); deltaXi = max(0, xi(tf) - xi(ti)); alphaF"]
    G --> H["flechaImediataCm = flechaElastCm / ieqSobreI0; flechaDiferidaCm = flechaImediataCm * (1 + alphaF)"]
    H --> I{"|flechaDiferidaCm| <= lCm / limiteL?"}
    I -- "Sim" --> I1["verificacao = 'Aprovada'"]
    I -- "Não" --> I2["verificacao = 'Reprovada'"]

    I1 & I2 --> J["ResultadosDeformacao"]

```

---

## Entradas e premissas

| Grupo | Parâmetros principais | Observações de modelagem |
| --- | --- | --- |
| **Solicitação e tempo** | `mskKNm`, `lCm`, `limiteL`, `flechaElastCm`, `analiseComo`, `tFinalMeses`, `tInicialMeses` | `analiseComo`: `'Peça'` ($n = 3$) ou `'Seção'` ($n = 4$); tempo limitado a `[0, 70]` meses em `_xi` |
| **Materiais** | `fctmMPa`, `esMPa`, `ecsMPa` | `alphaE = esMPa / ecsMPa` (se `ecsMPa > 0`); `fctm` convertido para `kN/cm²` dividindo por `10` |
| **Seção / Armaduras** | `geo`, `bwCm`, `bfCm`, `hfCm`, `dCm`, `i0Cm4`, `ycgCm`, `w0SupCm3`, `w0InfCm3`, `asTracionadaCm2`, `asComprimidaCm2` | Mesa comprimida ativa em `Seção I`, `Seção Tê` com `mskKNm > 0` e `Seção Tê Invertido` com `mskKNm < 0` |

---

## Memória de cálculo e regras principais

### 1. Condição de fissuração e Estádio II

* $\alpha_{mr}$ vale `1.2` para `Seção Tê` com `mskKNm > 0` ou `Seção I`, `1.3` para `Seção Tê Invertido` e `1.5` nos demais casos.
* $M_r = \frac{\alpha_{mr} \cdot f_{ctm} \cdot W_{\text{ref}}}{100}$ ($\text{kN}\cdot\text{m}$), usando `w0InfCm3` para `mskKNm >= 0` e `w0SupCm3` para `mskKNm < 0`.
* Quando `fissurada` é verdadeira, resolve a linha neutra no Estádio II (`x2Cm`, `i2Cm4`, `z2Cm`, `classificacaoSecao`), distinguindo `Seção Tê Falsa` e `Seção Tê Verdadeira` se `x2Cm > hfCm`.

### 2. Inércia equivalente de Branson

* Para `fissurada` e `|mskKNm| > 0`, calcula `razao = mrKNm / |mskKNm|` e `ieqCm4 = min(i0Cm4, razao^n * i0Cm4 + (1 - razao^n) * i2Cm4)`.
* `ieqSobreI0 = ieqCm4 / i0Cm4` (ou `1.0` se `i0Cm4 <= 0`).

### 3. Fluência e flechas

* Coeficiente de fluência: $\xi(t) = 0{,}68 \cdot 0{,}996^t \cdot t^{0{,}32}$ para $t \in (0, 70]$ meses (`0.0` se `t <= 0`).
* $\Delta\xi = \max(0, \xi(t_f) - \xi(t_i))$ e $\alpha_f = \frac{\Delta\xi}{1 + 50 \rho'}$, com $\rho' = \max(0, A_{s}') / (b_w d)$.
* `flechaImediataCm = flechaElastCm / ieqSobreI0` e `flechaDiferidaCm = flechaImediataCm * (1 + alphaF)`.
* Aprova se `|flechaDiferidaCm| <= lCm / limiteL`.

---

## Pontos de atenção na manutenção

* **Teto de fluência em 70 meses:** `_xi` faz `clamp(0.0, 70.0)` em `tMeses`, truncando horizontes maiores que 70 meses.
* **Relação com `flechaElastCm`:** o serviço não calcula a flecha elástica inicial; ele a amplifica pela razão `ieqSobreI0` e pelo fator `1 + alphaF`.
* **Diferença de sinal em `Seção Tê`:** a verificação de mesa comprimida usa `mskKNm > 0` (estrito), enquanto `wRefCm3` usa `mskKNm >= 0`.