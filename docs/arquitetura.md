# Arquitetura do DIMIS (`docs/arquitetura.md`)

O **DIMIS** adota uma arquitetura em camadas com **estado centralizado reativo** (`ProjetoController` estendendo `ChangeNotifier`) e **serviços de cálculo sem estado** (`*Service` com métodos estáticos puros) orientados à **ABNT NBR 6118**. Em vez de armazenar resultados intermediários em cache mutável, o controlador expõe *getters* calculados sob demanda em cadeia, garantindo consistência após cada chamada a `notifyListeners()`.

---

## Cadeia completa de dependências

```mermaid
flowchart TD
    UI["Camada de UI / Telas Flutter"] -->|"chama atualizar*()"| CTRL["ProjetoController (ChangeNotifier)"]
    CTRL -.->|"notifyListeners()"| UI

    subgraph Base["1. Base (Materiais e Geometria)"]
        MAT["MateriaisService"]
        SEC["SecaoService"]
        ARR["ArranjoService (cópia defensiva)"]
    end

    subgraph ELU["2. Estado Limite Último (ELU)"]
        FLX["FlexaoService"]
        CRT["CortanteService"]
        TOR["TorcaoService"]
        ALO["AlojamentoService"]
        ARM["ArmadurasService"]
    end

    subgraph ELS_DET["3. ELS, Fadiga e Detalhamento"]
        FIS["FissuracaoService"]
        DEF["DeformacaoService"]
        FAD["FadigaService"]
        DET["DetalhamentoService"]
    end

    CTRL --> MAT
    CTRL --> SEC
    CTRL --> ARR

    MAT --> FLX
    SEC --> FLX
    MAT --> CRT
    SEC --> CRT
    FLX --> CRT

    ARR --> TOR
    MAT --> TOR
    FLX --> TOR
    CRT --> TOR

    ARR --> ALO
    CRT -->|"phiTMm, numRamos (via estado)"| ALO

    FLX --> ARM
    CRT --> ARM
    TOR --> ARM
    ALO --> ARM

    MAT --> FIS
    SEC --> FIS
    ALO --> FIS
    ARM --> FIS

    MAT --> DEF
    SEC --> DEF
    ARM --> DEF

    MAT --> FAD
    CRT --> FAD
    ARM --> FAD

    MAT --> DET

```

---

## Ordem de avaliação dos getters no `ProjetoController`

| Ordem | Getter / Propriedade | Serviço / Origem | Principais dependências |
| --- | --- | --- | --- |
| 1 | `materiais` | `MateriaisService.calcular` | `gammaS`, `gammaC`, `fck`, `agregado`, `acoFyk`, `acoFywk` |
| 2 | `secao` + `acR`, `uR`, `ycgR` | `SecaoService.calcular` + auxiliares | `geometria`, `bw`, `h`, `bf`, `hf` |
| 3 | `flexao` | `FlexaoService.calcular` | `materiais`, `secao`, esforços de flexão |
| 4 | `cortante` | `CortanteService.calcular` | `materiais`, `secao`, `flexao` (`dominio`, `as1`) |
| 5 | `arranjo` | `ArranjoService.calcular` | `phiP`, `qtdP`, `phiN`, `qtdN` (7 camadas) |
| 6 | `torcao` | `TorcaoService.calcular` | `materiais`, `flexao` (`asPele`), `cortante` (`fywdMPa`, `vsdVrd2Percent`, `asw`), `arranjo` (`phiL`) |
| 7 | `alojamento` | `AlojamentoService.calcular` | `vibradorMm`, `brita`, camadas sel., `phiP/qtdP/phiN/qtdN`, geometria e estribos |
| 8 | `armaduras` | `ArmadurasService.calcular` | `flexao`, `cortante`, `torcao`, `alojamento` |
| 9 | `fissuracao` | `FissuracaoService.calcular` | `materiais`, `secao`, `alojamento`, `armaduras` |
| 10 | `deformacao` | `DeformacaoService.calcular` | `materiais`, `secao`, `armaduras` (via `asComprimidaCm2`) |
| 11 | `fadiga` | `FadigaService.calcular` | `materiais`, `cortante` (`vc1`), `armaduras` (`d1Cm`, `as1EfetivoCm2`, `asdTCm2PorM`) |
| 12 | `detalhamento` | `DetalhamentoService.calcular` | `materiais` (`fyk`, `fyd`, `fctd`) + parâmetros de ancoragem/emenda |

---

## Regras de propagação e invariantes no controlador

* **Cópia defensiva em arranjos:** `atualizarArranjo` usa `List.of(...)` para evitar que mutações externas alterem `phiP`, `qtdP`, `phiN` ou `qtdN` sem notificação.
* **Limpeza geométrica:** `atualizarSecao` zera `bf` e `hf` sempre que `geometria == TipoGeometria.retangular`.
* **Travamento de armadura transversal em vigas:** tanto `atualizarSecao` (ao mudar para `TipoElemento.viga`) quanto `atualizarCortante` forçam `tipoArmadura = 'Estribos'`.
* **Alinhamento de ângulo $\theta$:** quando `modeloCalculo == 1`, `atualizarCortante` fixa `theta = 45.0` e os getters `torcao` e `fadiga` reproduzem `thetaEfetivo = 45.0`; no Modelo 2, `theta` é limitado a `[30.0, 45.0]` e `alpha` a `[45.0, 90.0]`.
* **Posição tracionada derivada:** `posTracionada` é calculada por `msd >= 0 ? 'Inferior' : 'Superior'`, e o parâmetro `novaPosTracionada` em `atualizarArmaduras` está marcado como `@Deprecated`.
* **Seleção de camada em fissuração:** `fissuracao` escolhe `aloj.camadasInfAtivas` quando `arm.posTracionada == 'Inferior'` e `aloj.camadasSupAtivas` caso contrário, repassando `camadaFissSel`.

---

## Trade-offs e pontos de manutenção

* **Reavaliação completa por leitura:** getters encadeados simplificam a consistência, mas cada leitura de `fadiga` ou `fissuracao` recalcula os serviços anteriores; em telas muito frequentes, vale observar rebuilds com `Selector`.
* **Divergências pontuais de contrato:** o controlador deriva `fyk` para `TorcaoService` via `fyd * gammaS`, enquanto `CortanteService` aplica regra própria de `fywkEfetivoMPa` para lajes.
* **Cobertura de testes:** a validação de integração concentra-se em `test/state/projeto_controller_test.dart`, complementada pelos testes unitários em `test/services/`.