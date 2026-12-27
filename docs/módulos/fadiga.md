# Módulo Fadiga (`FadigaService`)

O módulo **Fadiga** (`lib/services/fadiga_service.dart`) avalia a variação de tensões cíclicas nas armaduras longitudinais e transversais no Estádio II conforme a **ABNT NBR 6118**, calculando a linha neutra fissurada (`x2Cm`), braço de alavanca (`z2Cm`), inércia (`i2Cm4`), ângulo corrigido da treliça (`thetaCorrGraus`) e as verificações de fadiga frente aos limites $\Delta f_{sd,\text{fad}}$.

No **DIMIS**, ele recebe dados de `MateriaisService`, `CortanteService` e `ArmadurasService` por meio do `ProjetoController`.

---

## Fluxograma de processamento

```mermaid
flowchart TD
    A["Entradas: mFadMaxKNm, mFadMinKNm, alphaE, vFadMaxKN, vFadMinKN, fydMPa, Seção, Cortante, Armaduras"] --> B{"isMesaComprimida E bfCm > 0?"}

    B -- "Sim" --> B1["Estádio II com mesa (Tê Falsa ou Tê Verdadeira se x2 > hf)"]
    B -- "Não" --> B2["Estádio II retangular (alma bwCm)"]

    B1 & B2 --> C["Tensões longitudinais: sigmaSMaxLongMPa, sigmaSMinLongMPa (limitadas a fydMPa)"]
    C --> C1{"|deltaSigmaSLong| < deltaFsdFadLong?"}
    C1 -- "Sim" --> C2["verificacaoLong = 'OK'"]
    C1 -- "Não" --> C3["verificacaoLong = 'Reprovada'"]

    A --> D["vcFadKN = 0,5 * vc1KN; thetaCorrGraus (mod. 1: theta; mod. 2: atan(sqrt(tan(theta))))"]
    D --> E["vswMaxKN, vswMinKN (limitados >= 0 após descontar vcFadKN)"]
    E --> F["Tensões transversais: sigmaSMaxTransMPa, sigmaSMinTransMPa, deltaSigmaSTransMPa"]
    F --> F1{"|deltaSigmaSTrans| < deltaFsdFadTrans?"}
    F1 -- "Sim" --> F2["verificacaoTrans = 'OK'"]
    F1 -- "Não" --> F3["verificacaoTrans = 'Reprovada'"]

    C2 & C3 & F2 & F3 --> G["ResultadosFadiga"]

```

---

## Entradas e limites padrão

| Grupo | Parâmetros principais | Observações de modelagem |
| --- | --- | --- |
| **Esforços cíclicos** | `mFadMaxKNm`, `mFadMinKNm`, `vFadMaxKN`, `vFadMinKN`, `alphaE` | Usa valores absolutos nos esforços para tensões e parcelas de cisalhamento |
| **Materiais / Seção** | `fydMPa`, `geo`, `bwCm`, `bfCm`, `hfCm`, `dCm` | `isMesaComprimida` considera `Seção Tê` (`mFadMax > 0`), `Seção Tê Invertido` (`mFadMax < 0`) e `Seção I` (`mFadMax != 0`) |
| **Cortante / Armaduras** | `modeloCalculo`, `thetaGraus`, `vc1KN`, `asTracionadaCm2`, `aswTransCm2PorM` | Limites padrão `deltaFsdFadLongMPa = 85.0` e `deltaFsdFadTransMPa = 85.0` (MPa) |

---

## Memória de cálculo e regras principais

### 1. Propriedades no Estádio II e armadura longitudinal

* Resolve a parábola de equilíbrio para `x2Cm`, `i2Cm4` e `z2Cm`, distinguindo `Seção Retangular`, `Seção Tê Falsa` e `Seção Tê Verdadeira` (quando `x2Cm > hfCm` e `bwCm > 0`).
* Tensões máximas e mínimas: $\sigma_{s,\text{calc}} = \frac{\vert{}M_{\text{fad}}\vert{} \cdot 1000}{z_2 \cdot A_s}$ (em MPa), limitadas a `fydMPa`.
* `deltaSigmaSLongMPa = sigmaSMaxLongMPa - sigmaSMinLongMPa`; aprova (`'OK'`) se `|deltaSigmaSLongMPa| < deltaFsdFadLongMPa`.

### 2. Armadura transversal e correção angular

* Parcela de concreto em fadiga: $V_{c,\text{fad}} = 0{,}5 \cdot V_{c1}$.
* Ângulo corrigido: no Modelo 1, $\theta_{\text{corr}} = \theta$; no Modelo 2, $\theta_{\text{corr}} = \arctan\left(\sqrt{\max(0, \tan\theta)}\right)$.
* Forças resistidas pelos estribos: $V_{sw,\max} = \max(0, \vert{}V_{\text{fad},\max}\vert{} - V_{c,\text{fad}})$ e $V_{sw,\min} = \max(0, \vert{}V_{\text{fad},\min}\vert{} - V_{c,\text{fad}})$.
* Tensões transversais: $\sigma_{s,\text{trans}} = \frac{V_{sw} \cdot 1000}{0{,}9 \cdot d \cdot A_{sw,\text{trans}} \cdot \cot\theta_{\text{corr}}}$, verificadas por `|deltaSigmaSTransMPa| < deltaFsdFadTransMPa`.

---

## Pontos de atenção na manutenção

* **Saturação em `fydMPa`:** limitar `sigmaSMaxLongMPa` e `sigmaSMinLongMPa` a `fydMPa` pode comprimir artificialmente `deltaSigmaSLongMPa` em cenários de solicitação muito alta.
* **Desconto de `vcFadKN` nos testes:** quando `|vFadMaxKN| <= 0.5 * vc1KN`, `vswMaxKN` fica em `0.0` (como ocorreu no teste de integração do `ProjetoController`).
* **Uso de `aswTransCm2PorM`:** no controlador, esse parâmetro recebe `armaduras.asdTCm2PorM` (armadura transversal efetiva).