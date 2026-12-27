# Módulo Arranjo (`ArranjoService`)

O módulo **Arranjo** (`lib/services/arranjo_service.dart`) consolida a distribuição de armaduras longitudinais em até 7 camadas (inferiores e superiores), calculando áreas totais de aço, diâmetros máximos ativos e a bitola longitudinal de referência (`phiL`) para os demais módulos do **DIMIS**.

No `ProjetoController`, ele recebe listas copiadas defensivamente (evitando mutações externas acidentais) e alimenta `TorcaoService` (via `phiL`) e `AlojamentoService`.

---

## Fluxograma de processamento

```mermaid
flowchart TD
    A["Entradas: phiP, qtdP, phiN, qtdN (7 camadas)"] --> B["Validação de tamanho: n = min(phi.length, qtd.length)"]

    B --> C["Camadas inferiores (phiP, qtdP)"]
    B --> D["Camadas superiores (phiN, qtdN)"]

    C --> C1["_primeiraBitolaAtiva -> phiL"]
    C --> C2["_phiMaxAtivo -> phiMaxP"]
    C --> C3["_areaBarrasCm2 -> asInfCm2"]

    D --> D1["_phiMaxAtivo -> phiMaxN"]
    D --> D2["_areaBarrasCm2 -> asSupCm2"]

    C1 & C2 & C3 & D1 & D2 --> E["Empacotamento com List.unmodifiable"]
    E --> F["ResultadosArranjo"]

```

---

## Entradas e saídas

| Campo / Parâmetro | Tipo | Unidade / Escopo | Observação |
| --- | --- | --- | --- |
| `phiP`, `phiN` | `List<double>` | `mm` | Diâmetros por camada (valores `< 0` tratados como `0.0`) |
| `qtdP`, `qtdN` | `List<int>` | unidades | Quantidade de barras por camada (valores `< 0` tratados como `0`) |
| `phiL` | `double` | `mm` | Bitola da primeira camada inferior ativa (`qtd > 0` e `phi > 0`) |
| `phiMaxP`, `phiMaxN` | `double` | `mm` | Maior diâmetro entre camadas ativas (`qtd > 0`) |
| `asInfCm2`, `asSupCm2` | `double` | `cm²` | Soma das áreas geométricas das barras inferiores e superiores |

---

## Memória de cálculo e regras principais

### 1. Área total por face (`_areaBarrasCm2`)

* Para cada índice `i` até `min(phiMm.length, qtd.length)`:
* $q_i = \max(0, \text{qtd}[i])$
* $d_{\text{cm},i} = \max(0{,}0, \text{phiMm}[i]) / 10{,}0$
* $A_s = \sum q_i \cdot \frac{\pi \cdot d_{\text{cm},i}^2}{4}$



### 2. Bitolas de referência

* **`_primeiraBitolaAtiva` (`phiL`):** varre do índice `0` em diante e retorna o primeiro `phiMm[i]` com `qtd[i] > 0` e `phiMm[i] > 0`; se nenhuma camada atender, retorna `0.0`.
* **`_phiMaxAtivo` (`phiMaxP`, `phiMaxN`):** retorna o maior `phiMm[i]` entre camadas com `qtd[i] > 0` (se todas tiverem `phiMm[i] <= 0`, retorna `0.0`).

### 3. Imutabilidade dos resultados

* As listas em `ResultadosArranjo` são envolvidas em `List.unmodifiable`, impedindo alterações diretas no objeto de resultado após o cálculo.

---

## Pontos de atenção na manutenção

* **Bitola zero em camada com `qtd > 0`:** `_phiMaxAtivo` exige apenas `qtd[i] > 0`, enquanto `_primeiraBitolaAtiva` exige `qtd[i] > 0 && phiMm[i] > 0`. Se uma camada ativa tiver `phi == 0.0`, `phiL` pode pular para a próxima camada ativa.
* **Comprimento das listas:** o loop usa `min(phiMm.length, qtd.length)` sem lançar exceção, mas o domínio espera 7 camadas.
* **Sem verificação normativa:** o serviço não valida espaçamento mínimo nem cobrimento; essa responsabilidade pertence a `AlojamentoService`.