# Módulo Flexão (`FlexaoService`)

O módulo **Flexão** (`lib/services/flexao_service.dart`) resolve o dimensionamento à flexão normal simples ou composta (com ou sem força normal) no estado limite último, determinando a zona de equilíbrio, a posição da linha neutra por bisseção, o domínio de deformação, as armaduras longitudinais (`as1`, `as2`), a armadura mínima/máxima e a armadura de pele conforme a **ABNT NBR 6118**.

No **DIMIS**, ele recebe parâmetros de `MateriaisService` e `SecaoService` e alimenta `CortanteService`, `TorcaoService` e `ArmadurasService`.

---

## Fluxograma de processamento

```mermaid
flowchart TD
    A["Entradas: delta, nsdKN, msdKNm, considerarArmMinPilar, Materiais, Seção"] --> B["Limite de ductilidade: betaLimDuct (fck <= 50 vs > 50, delta < 0,75)"]
    B --> C["Esforços e geometria efetiva: momentoNegativo, isMesaComprimida, acFcn, ycgEfetivo"]
    C --> D["Adimensionais: nu, mu, betaF, betaW, betaE1, betaE2, delta1, delta2"]
    D --> E["Limites: betaXLim, betaYLim (arred. 3 casas), yLimCm, beta23, beta34"]
    E --> F["Funções beta(y) e beta'(y) + fronteiras muAB, muBC, muCD, muB, muDE, muBO"]
    F --> G{"Classificação da zona (A, B, C, D, E ou O)"}

    G -- "A" --> H1["yCm = hCm"]
    G -- "B" --> H2["Bisseção em [yLimCm, hCm]"]
    G -- "C" --> H3["yCm = yLimCm (travamento)"]
    G -- "D" --> H4["Bisseção em [0, yLimCm]"]
    G -- "E / O" --> H5["yCm = 0,0"]

    H1 & H2 & H3 & H4 & H5 --> I["xCm = yCm / lambda, betaX, betaY"]
    I --> J["Deformações epsS1d, epsS2d e erroDeformacao por zona/domínio"]
    J --> K["Tensões sigmaS1d, sigmaS2d (limitadas a +-fyd) e taxas rho1, rho2"]
    K --> L["Armaduras: as1, as2, tipoArmacao (Simples / Dupla)"]
    L --> M["Momento mínimo (msdMinKNm), asMin (com opção pilar), asMax, asPele"]
    M --> N["Domínio (1, 2, 3, 4, 4a, 5, Zona O, Erro) e verificacao"]
    N --> O["ResultadosFlexao"]

```

---

## Entradas e premissas de geometria

| Grupo | Parâmetros principais | Observações de modelagem |
| --- | --- | --- |
| **Esforços** | `delta`, `nsdKN`, `msdKNm`, `considerarArmMinPilar` | `momentoNegativo = msdKNm < 0`; `eCm = nsdKN == 0 ? 0 : (msdAbs * 100) / nsdKN` |
| **Materiais** | `fck`, `fcdMPa`, `fctkSupMPa`, `fydMPa`, `esMPa`, `alphaC`, `etaC`, `lambda`, `epsC2PorMil`, `epsCuPorMil`, `epsYdPorMil`, `rhoMinPorCento` | Conversão de `MPa` para `kN/cm²` dividindo por `10`; deformações em `‰` divididas por `1000` |
| **Seção** | `tipoElemento`, `geo`, `bwCm`, `bfCm`, `hCm`, `hfCm`, `dCm`, `dLinhaCm`, `acCm2`, `acRCm2`, `ycgCm`, `ycgRCm`, `w0SupCm3`, `w0InfCm3` | Mesa comprimida ativa em `Seção I`, `Seção Tê` com `msdKNm >= 0` e `Seção Tê Invertido` com `msdKNm < 0` |

* **Classificação `sc`:** distingue `Seção I`, `Seção Tê`, `Seção Tê Invertido`, `Seção Retangular (mesa tracionada)` (quando `Seção Tê` tem momento negativo ou `Seção Tê Invertido` tem momento positivo) e `Seção Retangular`.

---

## Memória de cálculo e regras principais

### 1. Limite de ductilidade e linha neutra limite

* Para $\text{fck} \le 50\text{ MPa}$: $\beta_{\text{lim}} = 0{,}25$ se $\delta < 0{,}75$; senão $0{,}8\delta - 0{,}35$.
* Para $\text{fck} > 50\text{ MPa}$: $\beta_{\text{lim}} = 0{,}15$ se $\delta < 0{,}75$; senão $0{,}8\delta - 0{,}45$.
* $\beta_{x,\text{lim}} = \beta_{\text{lim}} \cdot (d / h)$, $\beta_{y,\text{lim}} = \text{round}(\beta_{x,\text{lim}} \cdot \lambda, 3)$ e $y_{\text{lim}} = \beta_{y,\text{lim}} \cdot h$.

### 2. Zonas, bisseção e armadura dupla

* O método `_bissecao` (60 iterações) resolve $y_{\text{cm}}$ nas zonas `B` e `D` e auxilia no cálculo de $y_{\text{BO}}$ para os limites `muBO` / `muDO`.
* **Travamento na zona `C`:** quando o esforço leva a seção para a zona `C`, $y_{\text{cm}}$ é fixado em $y_{\text{lim}}$, permitindo o cálculo de `as2` (armadura de compressão). Se `as2 > 1e-4`, `tipoArmacao` passa a `'Armadura Dupla'`; caso contrário, `'Armadura Simples'`.
* **Deformações e tensões:** `_calcularSigmaS` satura em $\pm f_{yd}$ mantendo o sinal. Em tração extrema nos domínios `D`/`E`, o piso é `-0.01` (`-10‰`).

### 3. Mínimos, máximos e armadura de pele

* **Momento mínimo:** $M_{sd,\min} = \frac{0{,}8 \cdot W_0 \cdot f_{ctk,\text{sup}}}{100}$ (em $\text{kN}\cdot\text{m}$), usando `w0SupCm3` para momento negativo e `w0InfCm3` para momento positivo.
* **Armadura mínima (`asMin`):** maior valor entre o critério por momento mínimo (`rSdMin / fydKNcm2`), o piso `0.0015 * acCm2` e `rhoMinPorCento` (ou, quando `considerarArmMinPilar` está ativo com `nsdKN > 0`, o maior entre `0.004 * acCm2` e `0.15 * nsdKN / fydKNcm2`).
* **Armadura máxima (`asMax`):** `0.04 * acCm2`.
* **Armadura de pele (`asPele`):** calculada apenas para `Viga` com `hCm > 60.0`, como $\min(0{,}001 \cdot A_{c,R},\; 5{,}0 \cdot h / 100)$ em $\text{cm}^2$.

---

## Pontos de atenção na manutenção

* **Verificação de ductilidade vs. zona `C`:** `verificacao` compara `(xCm / dCm) > (xLim / dCm)`. Como a zona `C` trava `yCm` em `yLimCm`, o cenário de momento elevado em zona `C` tende a retornar `'Ductilidade atendida'` com `tipoArmacao == 'Armadura Dupla'`.
* **Assimetria em `asMin` e `asMax`:** `asMin` e `asMax` usam `acCm2` como base, enquanto `as1` e `as2` multiplicam `rho1`/`rho2` por `acFcn` (que alterna entre `acCm2` e `acRCm2` conforme `isMesaComprimida`).
* **Campos de erro:** `erroDeformacao` sinaliza faixas fora do previsto nas zonas `B` e `D`; `dominio` pode assumir `'Erro'` se nenhuma condição anterior for satisfeita.