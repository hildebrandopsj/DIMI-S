import 'package:flutter/material.dart';
import '../services/secao_storage_service.dart';
import '../state/projeto_controller.dart';
import '../tabs/instrucoes_tab.dart';
import '../tabs/materiais_tab.dart';
import '../tabs/secao_tab.dart';
import '../tabs/flexao_tab.dart';
import '../tabs/cortante_tab.dart';
import '../tabs/torcao_tab.dart';
import '../tabs/arranjo_tab.dart';
import '../tabs/alojamento_tab.dart';
import '../tabs/armaduras_tab.dart';
import '../tabs/fissuracao_tab.dart';
import '../tabs/deformacao_tab.dart';
import '../tabs/fadiga_tab.dart';
import '../tabs/detalhamento_tab.dart';
import '../tabs/sobre_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final _controller = ProjetoController();
  late final TabController _tabController;
  int _versaoProjeto = 0;
  String? _nomeArquivoAtual;
  bool _alteracoesNaoSalvas = false;
  bool _suprimindoMarcacaoDirty = false;

  static const List<String> _nomesAbas = [
    'Instruções',
    'Materiais',
    'Seção',
    'Flexão',
    'Cortante',
    'Torção',
    'Arranjo',
    'Alojamento',
    'Armaduras',
    'Fissuração',
    'Deformação',
    'Fadiga',
    'Detalhamento',
    'Sobre',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _nomesAbas.length, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _controller.addListener(_onControllerChanged);
  }

  void _onControllerChanged() {
    if (_suprimindoMarcacaoDirty || !mounted) return;
    if (!_alteracoesNaoSalvas) {
      setState(() => _alteracoesNaoSalvas = true);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _tabController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _abaAnterior() {
    if (_tabController.index > 0) {
      _tabController.animateTo(_tabController.index - 1);
    }
  }

  void _proximaAba() {
    if (_tabController.index < _nomesAbas.length - 1) {
      _tabController.animateTo(_tabController.index + 1);
    }
  }

  String _extrairNomeArquivo(String caminho) {
    final partes = caminho.split(RegExp(r'[/\\]'));
    return partes.isNotEmpty ? partes.last : caminho;
  }

  Future<void> _abrirSecao() async {
    try {
      _suprimindoMarcacaoDirty = true;
      final caminho = await SecaoStorageService.abrirSecao(_controller);
      _suprimindoMarcacaoDirty = false;
      if (!mounted || caminho == null) return;
      setState(() {
        _nomeArquivoAtual = _extrairNomeArquivo(caminho);
        _alteracoesNaoSalvas = false;
        _versaoProjeto++;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Seção carregada: $caminho')),
      );
    } catch (e) {
      _suprimindoMarcacaoDirty = false;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao abrir seção: $e')),
      );
    }
  }

  Future<void> _salvarSecao() async {
    try {
      final caminho = await SecaoStorageService.salvarSecao(_controller);
      if (!mounted || caminho == null) return;
      setState(() {
        _nomeArquivoAtual = _extrairNomeArquivo(caminho);
        _alteracoesNaoSalvas = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Seção salva em: $caminho')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao salvar seção: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool podeVoltar = _tabController.index > 0;
    final bool podeAvancar = _tabController.index < _nomesAbas.length - 1;
    final tema = Theme.of(context);
    final sufixoSuja = _alteracoesNaoSalvas ? '*' : '';
    final textoArquivo = _nomeArquivoAtual != null
        ? '— $_nomeArquivoAtual$sufixoSuja'
        : (_alteracoesNaoSalvas ? '— Nova seção*' : null);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Flexible(
              child: Text(
                'DIMensIonamento de Seções',
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (textoArquivo != null) ...[
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  textoArquivo,
                  overflow: TextOverflow.ellipsis,
                  style: tema.textTheme.titleSmall?.copyWith(
                    color: tema.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.normal,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          IconButton(
            tooltip: _alteracoesNaoSalvas
                ? 'Abrir seção (há alterações não salvas)'
                : 'Abrir seção',
            icon: const Icon(Icons.folder_open),
            onPressed: _abrirSecao,
          ),
          IconButton(
            tooltip: _alteracoesNaoSalvas
                ? 'Salvar seção (alterações pendentes)'
                : 'Salvar seção',
            icon: const Icon(Icons.save),
            onPressed: _salvarSecao,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(kTextTabBarHeight),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Aba anterior',
                icon: const Icon(Icons.chevron_left),
                onPressed: podeVoltar ? _abaAnterior : null,
              ),
              Expanded(
                child: TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  tabs: _nomesAbas.map((nome) => Tab(text: nome)).toList(),
                ),
              ),
              IconButton(
                tooltip: 'Próxima aba',
                icon: const Icon(Icons.chevron_right),
                onPressed: podeAvancar ? _proximaAba : null,
              ),
            ],
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          return TabBarView(
            controller: _tabController,
            children: _nomesAbas.map((nome) => _construirAba(nome)).toList(),
          );
        },
      ),
    );
  }

  Widget _construirAba(String nome) {
    final chave = ValueKey('$nome-$_versaoProjeto');
    switch (nome) {
      case 'Instruções':
        return InstrucoesTab(key: chave, controller: _controller);
      case 'Materiais':
        return MateriaisTab(key: chave, controller: _controller);
      case 'Seção':
        return SecaoTab(key: chave, controller: _controller);
      case 'Flexão':
        return FlexaoTab(key: chave, controller: _controller);
      case 'Cortante':
        return CortanteTab(key: chave, controller: _controller);
      case 'Torção':
        return TorcaoTab(key: chave, controller: _controller);
      case 'Arranjo':
        return ArranjoTab(key: chave, controller: _controller);
      case 'Alojamento':
        return AlojamentoTab(key: chave, controller: _controller);
      case 'Armaduras':
        return ArmadurasTab(key: chave, controller: _controller);
      case 'Fissuração':
        return FissuracaoTab(key: chave, controller: _controller);
      case 'Deformação':
        return DeformacaoTab(key: chave, controller: _controller);
      case 'Fadiga':
        return FadigaTab(key: chave, controller: _controller);
      case 'Detalhamento':
        return DetalhamentoTab(key: chave, controller: _controller);
      case 'Sobre':
        return SobreTab(key: chave, controller: _controller);
      default:
        return Center(
          key: chave,
          child: Text(
            'Módulo: $nome\n(fck = ${_controller.fck} MPa | Seção = ${_controller.bw} x ${_controller.h} cm)',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16),
          ),
        );
    }
  }
}