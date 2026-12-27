# Módulo Fissuração (`FissuracaoService`)

O módulo **Fissuração** (`lib/services/fissuracao_service.dart`) avalia o Estado Limite de Serviço de abertura de fissuras (ELS-W) conforme a **ABNT NBR 6118**, determinando se a seção está fissurada, calculando tensões no Estádio II (em flexão simples, flexo-compressão ou flexo-tração) e estimando as aberturas características $w_{k1}$ e $w_{k2}$ por conjunto de armaduras ou por camada ativa.

No **DIMIS**, ele recebe dados de `MateriaisService`, `SecaoService`, `AlojamentoService` e `ArmadurasService` por meio do `ProjetoController`.

---

## Fluxograma de processamento

```mermaid
flowchart TD
    A["Entradas: nskKN, mskKNm, alphaE, tipoVerificacao, camadaSel, wkLimMm, Materiais, Seção, Armaduras, Alojamento"] --> B["Tipo de solicitação: Flexo Compressão, Flexo Tração ou Flexão Simples"]
    B --> C["Momento de fissuração mrKNm, sigmaRMPa, sigmaCfMPa e flag fissurada"]

    C --> D{"caso == Flexo Compressão?"}
    D -- "Sim" --> D1["ei vs eLim -> bissecção de x2Cm ou seção parcialmente comprimida"]
    D -- "Não" --> E{"caso == Flexo Tração?"}
    E -- "Sim" --> E1["ei vs eLim -> bissecção de x2Cm ou equilíbrio de armaduras"]
    E -- "Não" --> F{"fissurada?"}
    F -- "Sim" --> F1["Estádio II (Retangular ou Tê verdadeira/falsa)"]
    F -- "Não" --> F2["Estádio I (x2Cm = ycgCm, i2Cm4 = i0Cm4)"]

    D1 & E1 & F1 & F2 --> G["Seleção da camada ativa (camadaSel ou 1ª ativa) -> phiWkMm, asICm2, acrICm2, rhoRi, sigmaSiMPa"]
    G --> H{"fissurada E sigmaSiMPa > 0?"}
    H -- "Não" --> H1["wk1Mm = 0,0 | wk2Mm = 0,0 | conclusao = 'Seção não fissurada'"]
    H -- "Sim" --> H2["Calcula wk1Mm e wk2Mm; wkMm = min(wk1Mm, wk2Mm)"]
    H2 --> I{"wkMm > wkLimMm?"}
    I -- "Sim" --> I1["conclusao = 'Limite de fissuração não atendido'"]
    I -- "Não" --> I2["conclusao = 'Limite de fissuração atendido'"]

    H1 & I1 & I2 --> J["ResultadosFissuracao"]

```

---

## Entradas e premissas

| Grupo | Parâmetros principais | Observações de modelagem |
| --- | --- | --- |
| **Esforços e verificação** | `nskKN`, `mskKNm`, `alphaE`, `tipoVerificacao`, `camadaSel`, `wkLimMm` | `tipoVerificacao`: `'Conjunto'` ou `'Camada'`; `eta1` padrão `2.25` (aderência CA-50) |
| **Materiais** | `fctkInfMPa`, `fctmMPa`, `esMPa`, `fydMPa` | `fctkInf` convertido para `kN/cm²` dividindo por `10` |
| **Seção** | `geo`, `bwCm`, `bfCm`, `hCm`, `hfCm`, `dCm`, `dLinhaCm`, `acCm2`, `i0Cm4`, `ycgCm`, `w0SupCm3`, `w0InfCm3` | `Flexo Compressão` e `Flexo Tração` só são ativados para `Seção Retangular` com `nskKN != 0` |
| **Armaduras / Alojamento** | `posTracionada`, `as1Cm2`, `as2Cm2`, `acrTotalCm2`, `camadasTracionadasAtivas` | `camadaSel` é buscado em `camadasTracionadasAtivas` com fallback para a primeira camada |

---

## Memória de cálculo e regras principais

### 1. Condição de fissuração

* O fator $\alpha_{mr}$ vale `1.2` para `Seção Tê` com momento positivo ou `Seção I`, `1.3` para `Seção Tê Invertido` e `1.5` nos demais casos.
* $M_r = \frac{\alpha_{mr} \cdot W_0 \cdot f_{ctk,\text{inf}}}{100}$ ($\text{kN}\cdot\text{m}$), usando `w0InfCm3` para `mskKNm >= 0` e `w0SupCm3` para `mskKNm < 0`.
* A seção é marcada como `fissurada = true` quando `sigmaCfMPa / sigmaRMPa > 1.0` (com `sigmaRMPa > 0`).

### 2. Linha neutra e tensões no Estádio II

* **Flexo compressão e flexo tração:** comparam a excentricidade $e_i$ com $e_{\text{lim}}$; quando $e_i \ge e_{\text{lim}}$, resolvem $x_{2,\text{cm}}$ por `_bissecao` (até 80 iterações, com fallback em grade de 200 pontos se não houver troca de sinal).
* **Flexão simples fissurada:** resolve equação quadrática para `x2Cm`, tratando `Seção Tê Falsa` e `Seção Tê Verdadeira` quando há mesa comprimida (`bfCm > 0`). A tensão `sigmaS1MPa` é limitada a `fydMPa`.
* **Não fissurada:** mantém `i2Cm4 = i0Cm4` e `x2Cm = ycgCm`.

### 3. Camada e abertura de fissuras

* Em `'Conjunto'`, usa `as1Cm2`, `acrTotalCm2` e `sigmaSiMPa = sigmaS1MPa`; em `'Camada'`, usa `asCm2`, `acrCm2` e a tensão interpolada na posição `ycWkCm` da camada selecionada.
* Quando `fissurada` e `sigmaSiMPa > 0`, calcula:
* $w_{k1} = \frac{\phi_{wk}}{12{,}5 \cdot \eta_1} \cdot \frac{\sigma_{si}}{E_s} \cdot \frac{3 \sigma_{si}}{f_{ctm}}$
* $w_{k2} = \frac{\phi_{wk}}{12{,}5 \cdot \eta_1} \cdot \frac{\sigma_{si}}{E_s} \cdot \left(\frac{4}{\rho_{ri}} + 45\right)$ (se $\rho_{ri} > 0$)


* O valor de controle é $w_k = \min(w_{k1}, w_{k2})$, comparado a `wkLimMm`.

---

## Pontos de atenção na manutenção

* **Sinal de `nskKN` vs. `ncfCalcKN`:** em `Seção Retangular`, `ncfCalcKN` recebe `-nskKN`, o que inverte o sinal da força normal em relação à convenção de `sigmaCfKNcm2`.
* **Geometrias compostas em flexo-compressão/tração:** fora de `Seção Retangular`, o código força `caso = 'Flexão Simples'`, ignorando `nskKN` nessa ramificação.
* **Seleção de camada ausente:** se `camadaSel` não existir em `camadasTracionadasAtivas`, o `orElse` devolve a primeira camada ativa sem sinalizar divergência.