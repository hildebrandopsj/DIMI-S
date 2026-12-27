import 'package:flutter/material.dart';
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
  }

  @override
  void dispose() {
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

  @override
  Widget build(BuildContext context) {
    final bool podeVoltar = _tabController.index > 0;
    final bool podeAvancar = _tabController.index < _nomesAbas.length - 1;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dimensionamento de Concreto Armado'),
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
    switch (nome) {
      case 'Instruções':
        return InstrucoesTab(controller: _controller);
      case 'Materiais':
        return MateriaisTab(controller: _controller);
      case 'Seção':
        return SecaoTab(controller: _controller);
      case 'Flexão':
        return FlexaoTab(controller: _controller);
      case 'Cortante':
        return CortanteTab(controller: _controller);
      case 'Torção':
        return TorcaoTab(controller: _controller);
      case 'Arranjo':
        return ArranjoTab(controller: _controller);
      case 'Alojamento':
        return AlojamentoTab(controller: _controller);
      case 'Armaduras':
        return ArmadurasTab(controller: _controller);
      case 'Fissuração':
        return FissuracaoTab(controller: _controller);
      case 'Deformação':
        return DeformacaoTab(controller: _controller);
      case 'Fadiga':
        return FadigaTab(controller: _controller);
      case 'Detalhamento':
        return DetalhamentoTab(controller: _controller);
      case 'Sobre':
        return SobreTab(controller: _controller);
      default:
        return Center(
          child: Text(
            'Módulo: $nome\n(fck = ${_controller.fck} MPa | Seção = ${_controller.bw} x ${_controller.h} cm)',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16),
          ),
        );
    }
  }
}