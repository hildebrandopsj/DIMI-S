# Módulo Seção (`SecaoService`)

O módulo **Seção** (`lib/services/secao_service.dart`) calcula as propriedades geométricas brutas no Estádio I da seção transversal do elemento estrutural — área, perímetro externo, posição do centro de gravidade, momentos de inércia e módulos resistentes superior e inferior — com saneamento de entradas não positivas e *fallback* para seção retangular quando os parâmetros de mesa não satisfazem a geometria escolhida.

No **DIMIS**, ele é o segundo pilar da cadeia do `ProjetoController` (ao lado de `MateriaisService`), alimentando `FlexaoService`, `CortanteService`, `FissuracaoService` e `DeformacaoService`.

---

## Fluxograma de processamento

```mermaid
flowchart TD
    A["Entradas: geometria, bw, h, bf, hf (cm)"] --> B["Saneamento: bwSafe, hSafe, bfSafe, hfSafe = max(0, v); h09 = 0,9 * hSafe"]

    B --> C{"geometria == secaoT E bf > bw E 0 < hf < h?"}
    C -- "Sim" --> D1["Mesa superior (yMesa = hAlma + hf/2) + alma (yAlma = hAlma/2)<br/>ac, ycg, Steiner i0, u = 2*(bf + h), w0Sup, w0Inf"]

    C -- "Não" --> E{"geometria == secaoTInvertido E bf > bw E 0 < hf < h?"}
    E -- "Sim" --> D2["Mesa inferior (yMesa = hf/2) + alma (yAlma = hf + hAlma/2)<br/>ac, ycg, Steiner i0, u = 2*(bf + h), w0Sup, w0Inf"]

    E -- "Não" --> F{"geometria == secaoI E bf > bw E hf > 0 E 2*hf < h?"}
    F -- "Sim" --> D3["Simétrica: hAlma = h - 2*hf, ycg = h/2<br/>ac, i0 por diferença, u = 2*(2*bf - bw + h), w0Sup = w0Inf"]

    F -- "Não" --> D4["Fallback Seção Retangular: ac = bw*h, u = 2*(bw+h)<br/>ycg = h/2, i0 = bw*h^3/12, w0Sup = w0Inf"]

    D1 & D2 & D3 & D4 --> G["ResultadosSecao"]

```

---

## Entradas e enums

| Parâmetro / Tipo | Unidade / Valores | Observação |
| --- | --- | --- |
| `geometria` | `TipoGeometria` | `retangular`, `secaoT`, `secaoTInvertido`, `secaoI` |
| `bw` | `cm` | Largura da alma; valores `<= 0` viram `0.0` |
| `h` | `cm` | Altura total; valores `<= 0` viram `0.0` |
| `bf` | `cm` | Largura da mesa; valores `<= 0` viram `0.0` |
| `hf` | `cm` | Espessura da mesa; valores `<= 0` viram `0.0` |

* `TipoElemento` (`viga`, `laje`) também é definido neste arquivo como enum auxiliar de domínio, embora não seja parâmetro de `SecaoService.calcular`.

---

## Memória de cálculo e premissas

* **Altura útil de referência geométrica:** $h_{0{,}9} = 0{,}9 \cdot h_{\text{safe}}$.
* **Seção Tê (`secaoT`) e Seção Tê Invertido (`secaoTInvertido`)** — quando `bfSafe > bwSafe`, `hfSafe > 0` e `hfSafe < hSafe`:
* $h_{\text{alma}} = h_{\text{safe}} - h_{f,\text{safe}}$, $A_{\text{mesa}} = b_{f,\text{safe}} \cdot h_{f,\text{safe}}$, $A_{\text{alma}} = b_{w,\text{safe}} \cdot h_{\text{alma}}$, $A_c = A_{\text{mesa}} + A_{\text{alma}}$.
* Posição do CG medida a partir da face inferior:
* **Tê:** $y_{\text{mesa}} = h_{\text{alma}} + h_{f,\text{safe}}/2$, $y_{\text{alma}} = h_{\text{alma}}/2$.
* **Tê Invertido:** $y_{\text{mesa}} = h_{f,\text{safe}}/2$, $y_{\text{alma}} = h_{f,\text{safe}} + h_{\text{alma}}/2$.


* $y_{\text{cg}} = (A_{\text{mesa}} \cdot y_{\text{mesa}} + A_{\text{alma}} \cdot y_{\text{alma}}) / A_c$ (se $A_c > 0$).
* Inércia por Steiner: $I_0 = \left(\frac{b_{f,\text{safe}} h_{f,\text{safe}}^3}{12} + A_{\text{mesa}}(y_{\text{mesa}} - y_{\text{cg}})^2\right) + \left(\frac{b_{w,\text{safe}} h_{\text{alma}}^3}{12} + A_{\text{alma}}(y_{\text{alma}} - y_{\text{cg}})^2\right)$.
* Perímetro externo: $u = 2(b_{f,\text{safe}} + h_{\text{safe}})$.
* Módulos resistentes: $W_{0,\text{sup}} = I_0 / (h_{\text{safe}} - y_{\text{cg}})$ e $W_{0,\text{inf}} = I_0 / y_{\text{cg}}$ (quando os respectivos denominadores são `> 0`).


* **Seção I (`secaoI`)** — quando `bfSafe > bwSafe`, `hfSafe > 0` e `2 * hfSafe < hSafe`:
* $h_{\text{alma}} = h_{\text{safe}} - 2 h_{f,\text{safe}}$, $A_c = 2 b_{f,\text{safe}} h_{f,\text{safe}} + b_{w,\text{safe}} h_{\text{alma}}$, $y_{\text{cg}} = h_{\text{safe}} / 2$.
* $I_0 = \frac{b_{f,\text{safe}} h_{\text{safe}}^3 - (b_{f,\text{safe}} - b_{w,\text{safe}}) h_{\text{alma}}^3}{12}$.
* Perímetro externo: $u = 2(2 b_{f,\text{safe}} - b_{w,\text{safe}} + h_{\text{safe}})$.
* $W_{0,\text{sup}} = W_{0,\text{inf}} = I_0 / y_{\text{cg}}$ (se $y_{\text{cg}} > 0$).


* **Seção Retangular (`retangular` ou fallback):**
* $A_c = b_{w,\text{safe}} h_{\text{safe}}$, $u = 2(b_{w,\text{safe}} + h_{\text{safe}})$, $y_{\text{cg}} = h_{\text{safe}} / 2$, $I_0 = \frac{b_{w,\text{safe}} h_{\text{safe}}^3}{12}$, $W_{0,\text{sup}} = W_{0,\text{inf}} = I_0 / y_{\text{cg}}$.



---

## Pontos de atenção na manutenção

* **Degradação silenciosa para retangular:** se `bf <= bw`, `hf <= 0` ou a mesa ocupar toda/mais que a altura da seção (`hf >= h` em Tê/Tê Invertido, ou `2*hf >= h` em I), o serviço retorna propriedades de seção retangular sem emitir aviso.
* **Perímetro de Tê/Tê Invertido:** usa `2 * (bf + h)` como aproximação geométrica do contorno externo, diferente da fórmula do Seção I (`2 * (2*bf - bw + h)`).
* **Integração com `ProjetoController`:** ao alternar para `TipoGeometria.retangular`, o controlador zera `bf` e `hf` antes de chamar o serviço.