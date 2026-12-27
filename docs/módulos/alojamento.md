# Módulo Alojamento (`AlojamentoService`)

O módulo **Alojamento** (`lib/services/alojamento_service.dart`) verifica o arranjo de armaduras em até 7 camadas (inferiores e superiores) frente aos espaçamentos mínimos da **ABNT NBR 6118** e à passagem do vibrador, calculando baricentros reais (`ycgPCm`, `ycgNCm`), áreas totais de aço (`as1RealCm2`, `as2RealCm2`) e áreas de envolvimento (`acrCm2`) por camada.

No **DIMIS**, ele recebe dados de `ArranjoService`, da seção e dos estribos, e alimenta `ArmadurasService` e `FissuracaoService`.

---

## Fluxograma de processamento

```mermaid
flowchart TD
    A["Entradas: vibradorMm, brita, camadasSel, phiP/qtdP, phiN/qtdN, bwCm, hCm, cCm, phiTMm, numRamos"] --> B["phiMaxGlobal = max(phiMaxAtivo inf, phiMaxAtivo sup)"]
    B --> C["Espaçamentos mínimos (mm): svMm, shMm, shVibMm = vibradorMm + 20"]
    C --> D["_calcularGrupo inferior (isSuperior = false)"]
    C --> E["_calcularGrupo superior (isSuperior = true)"]

    D --> D1["Loop 7 camadas: área, yInternoCm, xCm, shCamMm, acrCm2, yCm"]
    E --> E1["Loop 7 camadas: área, yInternoCm, xCm, shCamMm, acrCm2, yCm = h - yInternoCm"]

    D1 --> F{"camadasInfAtivas não vazia?"}
    F -- "Sim" --> F1["Seleciona camadaInfSelecionada (fallback: 1ª ativa)<br/>verifInf: shMm > shInfCamMm ? insuficiente : adequado"]
    F -- "Não" --> F2["shInfCamMm = 0; verifInf = '-'"]

    E1 --> G{"camadasSupAtivas não vazia?"}
    G -- "Sim" --> G1["Seleciona camadaSupSelecionada (fallback: 1ª ativa)<br/>verifSupVib: shSupCamMm < shVibMm ? insuficiente : adequado"]
    G -- "Não" --> G2["shSupCamMm = 0; verifSupVib = '-'"]

    F1 & F2 & G1 & G2 --> H["ResultadosAlojamento"]

```

---

## Entradas e catálogos

| Parâmetro / Constante | Tipo | Unidade / Valores | Observação |
| --- | --- | --- | --- |
| `vibradorMm` | `double` | `mm` | `opcoesVibradorMm`: 25 a 75 mm |
| `brita` | `Brita` | `dagMm` (`mm`) | `opcoesBrita`: 0 (9,5), 1 (19,0), 2 (25,0), 3 (50,0) |
| `camadaInfSelecionada`, `camadaSupSelecionada` | `int?` | `1..7` | Fallback para a primeira camada ativa se `null` ou ausente |
| `phiP`, `phiN` | `List<double>` | `mm` | Diâmetros das 7 camadas (inferiores e superiores) |
| `qtdP`, `qtdN` | `List<int>` | unidades | Quantidade de barras por camada |
| `bwCm`, `hCm`, `cCm`, `phiTMm`, `numRamos` | `cm` / `mm` / `int` | — | `phiTMm` padrão `6.3`; `numRamos` padrão `2` |

---

## Memória de cálculo e regras principais

### 1. Espaçamentos mínimos

* $s_v = \max(0{,}5 \cdot d_{ag},\; \max(\phi_{\max,\text{global}}, 20{,}0))$ em mm.
* $s_h = \max(1{,}2 \cdot d_{ag},\; \max(\phi_{\max,\text{global}}, 20{,}0))$ em mm.
* $s_{h,\text{vib}} = \text{vibrador} + 20{,}0$ em mm.

### 2. Cálculo por grupo (`_calcularGrupo`)

* **Área e baricentro:** $A_{s,i} = q_i \cdot \frac{\pi \phi_{\text{cm},i}^2}{4}$; `ycgCm = sTotalCm3 / asTotalCm2` (ou `0.0` se vazio).
* **Coordenada `y`:** camadas vazias (`q == 0`) ignoram o empilhamento e mantêm `yInternoCm = 0.0`. A primeira camada ativa fica em $c + \phi_t + 0{,}5\phi$; as seguintes somam $0{,}5\phi_{\text{ant}} + 0{,}5\phi + s_v$. Para o grupo superior, `yCm` na tabela é `hCm - yInternoCm`.
* **Espaçamento horizontal na camada (`shCamMm`):** para `q == 1`, assume `bwCm`; para `q > 1`, divide `(bw - 2*phiT - 2*c - phi*q - max(0, nr - 2)*phiT)` por `q - 1`.
* **Área de envolvimento (`acrCm2`):** produto de `bCamCm` (limitada a `bwCm`) por `hCamCm` (limitada a `hCm`), com faixas distintas para camada única, camadas intermediárias e borda (`i == 6`).

### 3. Verificações das camadas selecionadas

* **Inferior:** compara `shMm` com `shInfCamMm` da camada ativa selecionada (`'Espaçamento insuficiente'` se `shMm > shInfCamMm`).
* **Superior (vibrador):** compara `shSupCamMm` com `shVibMm` (`'Espaçamento insuficiente'` se `shSupCamMm < shVibMm`).

---

## Pontos de atenção na manutenção

* **Fallback de seleção:** `firstWhere(..., orElse: () => ativas.first)` mascara índices inválidos ou camadas sem barras ativas sem emitir aviso.
* **Empilhamento com lacunas:** `temAnteriorAtiva` só avança em camadas com `q > 0`, evitando que uma camada vazia zere a cota das camadas seguintes.
* **Comparação de `shCamMm` para `q == 1`:** atribuir `bwCm` quando há apenas 1 barra evita divisão por zero, mas não representa espaçamento livre entre barras.