
# DIMIS

Aplicativo Flutter para dimensionamento e verificação de elementos de concreto armado segundo a **ABNT NBR 6118**, com arquitetura reativa centralizada em `ProjetoController` (`ChangeNotifier`) e serviços de cálculo sem estado (`*Service`).

> **Aviso legal:** o DIMIS é uma ferramenta de apoio ao cálculo estrutural e não substitui a análise, conferência e responsabilidade técnica de um engenheiro habilitado. Este aplicativo deve ser utilizado com cuidado; o autor não assume responsabilidade por qualquer dano resultante de seu uso ou mau uso.

---

## Arquitetura e documentação

* [Arquitetura completa (`docs/arquitetura.md`)](docs/arquitetura.md)

### Módulos (`docs/modulos/`)

| Módulo | Serviço | Documento |
| :--- | :--- | :--- |
| Materiais | `MateriaisService` | [docs/modulos/materiais.md](docs/modulos/materiais.md) |
| Seção | `SecaoService` | [docs/modulos/secao.md](docs/modulos/secao.md) |
| Flexão | `FlexaoService` | [docs/modulos/flexao.md](docs/modulos/flexao.md) |
| Cortante | `CortanteService` | [docs/modulos/cortante.md](docs/modulos/cortante.md) |
| Torção | `TorcaoService` | [docs/modulos/torcao.md](docs/modulos/torcao.md) |
| Arranjo | `ArranjoService` | [docs/modulos/arranjo.md](docs/modulos/arranjo.md) |
| Alojamento | `AlojamentoService` | [docs/modulos/alojamento.md](docs/modulos/alojamento.md) |
| Armaduras | `ArmadurasService` | [docs/modulos/armaduras.md](docs/modulos/armaduras.md) |
| Fissuração | `FissuracaoService` | [docs/modulos/fissuracao.md](docs/modulos/fissuracao.md) |
| Deformação | `DeformacaoService` | [docs/modulos/deformacao.md](docs/modulos/deformacao.md) |
| Fadiga | `FadigaService` | [docs/modulos/fadiga.md](docs/modulos/fadiga.md) |
| Detalhamento | `DetalhamentoService` | [docs/modulos/detalhamento.md](docs/modulos/detalhamento.md) |

---

## Estrutura do projeto

```text
DIMIS/
├── LICENSE
├── README.md
├── pubspec.yaml
├── assets/
│   └── icon/
├── docs/
│   ├── arquitetura.md
│   └── modulos/
├── lib/
│   └── services/
└── test/
    ├── services/
    └── state/

