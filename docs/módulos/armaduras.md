# Módulo Armaduras (`ArmadurasService`)

O módulo **Armaduras** (`lib/services/armaduras_service.dart`) consolida e verifica as armaduras efetivas fornecidas pelo arranjo/alojamento contra as demandas combinadas de **Flexão**, **Cortante** e **Torção** conforme a **ABNT NBR 6118**, cobrindo armadura transversal (estribos e ramos de torção), armaduras longitudinais tracionada e comprimida (incluindo verificação de escoamento) e armadura lateral/pele.

No **DIMIS**, ele é o hub de verificação de armaduras que alimenta `FissuracaoService`, `DeformacaoService` e `FadigaService`.

---

## Fluxograma de processamento

```mermaid
flowchart TD
    A["Entradas: phiTMm, numRamos, espacamentoCm, phiPeleMm, qtdPele, Seção, Flexão, Cortante, Torção, Alojamento"] --> B["Transversal: asdTCm2PorM, aswNecCm2PorM, asRamoCm2PorM, a90NecCm2PorM"]
    B --> B1{"Atende Asw, A90 e s <= sMax?"}
    B1 -- "Não" --> B2["verifTransversal: Reprovada / acima de s,máx"]
    B1 -- "Sim" --> B3["verifTransversal: Aprovada"]

    A --> C{"msdKNm >= 0?"}
    C -- "Sim" --> C1["Tracionada = Inferior | Comprimida = Superior"]
    C -- "Não" --> C2["Tracionada = Superior | Comprimida = Inferior"]

    C1 & C2 --> D["Tracionada: as1NecCm2 (flexão + mín + parcela torção), d1Cm, razaoAsCalcEfetPercent"]
    C1 & C2 --> E["Comprimida: as2NecCm2 (diferença flexão/torção vs mín), d2Cm"]

    D --> D1["_verificarEscoamento -> verifTracionada"]
    E --> E1["_verificarEscoamento -> verifComprimida"]

    A --> F["Lateral: asLateralCm2, aslNecCm2 (se h > 60 cm), asPeleNecCm2"]
    F --> F1{"asLateral >= aslNec E asLateral >= asPele?"}
    F1 -- "Sim" --> F2["verifLateral: Aprovada"]
    F1 -- "Não" --> F3["verifLateral: Reprovada"]

    B2 & B3 & D1 & E1 & F2 & F3 --> G["ResultadosArmaduras"]

```

---

## Entradas e vínculos

| Origem | Parâmetros principais | Papel no cálculo |
| --- | --- | --- |
| **Aba Armaduras** | `phiTMm`, `numRamos`, `espacamentoCm`, `phiPeleMm`, `qtdPele` | Define armaduras efetivas transversais e laterais; `posTracionadaSel` é mantida apenas por compatibilidade |
| **Seção / Flexão** | `geo`, `hCm`, `msdKNm`, `as1FCm2`, `as2FCm2`, `asMinCm2`, `asPeleCm2` | Define face tracionada pelo sinal de `msdKNm` e bases de flexão/mínimo/pele |
| **Cortante** | `sMaxCm`, `aswCm2PorM`, `aswMinCm2PorM` | Limite de espaçamento e demandas de cisalhamento |
| **Torção** | `a90Cm2PorM`, `a90MinCm2PorM`, `aslCm2PorM`, `aslMinCm2PorM`, `bsCm`, `hsCm`, `ueCm` | Parcelas adicionais transversais e longitudinais de torção |
| **Alojamento** | `as1RealCm2`, `as2RealCm2`, `ycgPCm`, `ycgNCm`, `ypMinCm..ynMaxCm` | Áreas reais, baricentros e cotas extremas para escoamento |

---

## Memória de cálculo e regras principais

### 1. Armadura transversal

* Área efetiva por metro: `asdTCm2PorM = ((asdCm2 * nr) / sCm) * 100.0`, com `nr = max(1, numRamos)` e `sCm = espacamentoCm > 0 ? espacamentoCm : 1.0`.
* Demandas: `aswNecCm2PorM = max(aswCm2PorM, aswMinCm2PorM)` e `a90NecCm2PorM = max((aswCm2PorM / nr) + a90Cm2PorM, max(aswMinCm2PorM / nr, a90MinCm2PorM))`.
* Reprova se `asdTCm2PorM < aswNecCm2PorM`, `asRamoCm2PorM < a90NecCm2PorM` ou `sCm > sMaxCm` (quando `sMaxCm > 0`).

### 2. Armaduras longitudinais e verificação de escoamento

* A face tracionada segue o sinal de `msdKNm` (`>= 0` → `'Inferior'`; `< 0` → `'Superior'`), expondo apenas essa posição em `opcoesPosicao`.
* **Tracionada (`as1NecCm2`):** $\max(\max(A_{s1,F}, A_{s,\min}) + \text{parcelaTorção},\; \text{parcelaTorção}_{\min})$, onde a parcela de torção usa `bsM * asl` para `hCm > 60.0` e `0.5 * ueM * asl` caso contrário.
* **Comprimida (`as2NecCm2`):** $\max(\vert{}A_{s2,F} - \text{parcelaTorção}\vert{},\; \text{parcelaTorção}_{\min})$.
* **`_verificarEscoamento`:** retorna `'Reprovada'` se `asEfetivo < asNec`; `'Verificar o escoamento das armaduras'` se `(ycg - yMin > 0.1 * hCm)` ou `(yMax - ycg > 0.1 * hCm)`; senão `'Aprovada'`.

### 3. Armadura lateral

* `asLateralCm2` soma a área das `qtdPele` barras de diâmetro `phiPeleMm`.
* `aslNecCm2` vale $\max(h_{s,\text{m}} \cdot A_{sl},\; h_{s,\text{m}} \cdot A_{sl,\min})$ apenas quando `hCm > 60.0` (senão `0.0`).
* Aprova se `asLateralCm2 >= aslNecCm2` e `asLateralCm2 >= asPeleCm2`.

---

## Pontos de atenção na manutenção

* **Soma de `Asw/nr + A90`:** `a90NecCm2PorM` combina a parcela de cortante por ramo com `a90Cm2PorM` e compara contra os mínimos por ramo; revise essa composição se houver mudança na interpretação da sobreposição normativa.
* **Diferença de sinal em `as2NecCm2`:** o uso de `.abs()` na diferença entre `as2FCm2` e a parcela de torção evita valores negativos, mas pode mascarar o sentido do alívio de compressão.
* **Compatibilidade de `posTracionadaSel`:** o parâmetro é aceito na assinatura, porém ignorado em favor do sinal de `msdKNm`.