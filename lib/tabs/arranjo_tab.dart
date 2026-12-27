import 'package:flutter/material.dart';
import '../services/materiais_service.dart';
import '../state/projeto_controller.dart';

class ArranjoTab extends StatefulWidget {
  final ProjetoController controller;

  const ArranjoTab({
    super.key,
    required this.controller,
  });

  @override
  State<ArranjoTab> createState() => _ArranjoTabState();
}

class _ArranjoTabState extends State<ArranjoTab>
    with AutomaticKeepAliveClientMixin {
  static const int _numCamadas = 7;

  static const List<Bitola> _bitolasPadrao = [
    Bitola('5 mm', 5.0),
    Bitola('6,3 mm', 6.3),
    Bitola('8 mm', 8.0),
    Bitola('10 mm', 10.0),
    Bitola('12,5 mm', 12.5),
    Bitola('16 mm', 16.0),
    Bitola('20 mm', 20.0),
    Bitola('25 mm', 25.0),
    Bitola('32 mm', 32.0),
    Bitola('Nenhuma', 0.0),
  ];

  // Controladores de quantidades (7 camadas cada)
  late final List<TextEditingController> _qtdPCtrls;
  late final List<TextEditingController> _qtdNCtrls;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final ctrl = widget.controller;
    _qtdPCtrls = List.generate(
      _numCamadas,
      (i) => TextEditingController(text: '${ctrl.qtdP[i]}'),
    );
    _qtdNCtrls = List.generate(
      _numCamadas,
      (i) => TextEditingController(text: '${ctrl.qtdN[i]}'),
    );
  }

  @override
  void dispose() {
    for (final c in _qtdPCtrls) {
      c.dispose();
    }
    for (final c in _qtdNCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  int _parseInt(TextEditingController c) => int.tryParse(c.text.trim()) ?? 0;

  void _sincronizarQtd() {
    widget.controller.atualizarArranjo(
      novoQtdP: _qtdPCtrls.map(_parseInt).toList(),
      novoQtdN: _qtdNCtrls.map(_parseInt).toList(),
    );
  }

  void _atualizarBitolaP(int index, double? novaBitola) {
    if (novaBitola == null) return;
    final novaLista = List<double>.of(widget.controller.phiP);
    novaLista[index] = novaBitola;
    widget.controller.atualizarArranjo(novoPhiP: novaLista);
  }

  void _atualizarBitolaN(int index, double? novaBitola) {
    if (novaBitola == null) return;
    final novaLista = List<double>.of(widget.controller.phiN);
    novaLista[index] = novaBitola;
    widget.controller.atualizarArranjo(novoPhiN: novaLista);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final ctrl = widget.controller;

    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        _secao(
          'Armadura longitudinal inferior',
          [
            _cabecalhoCamadas(),
            ...List.generate(
              _numCamadas,
              (i) => _linhaCamada(
                'Camada ${i + 1}:',
                _qtdPCtrls[i],
                ctrl.phiP[i],
                (v) => _atualizarBitolaP(i, v),
              ),
            ),
          ],
        ),
        _secao(
          'Armadura longitudinal superior',
          [
            _cabecalhoCamadas(),
            ...List.generate(
              _numCamadas,
              (i) => _linhaCamada(
                'Camada ${i + 1}:',
                _qtdNCtrls[i],
                ctrl.phiN[i],
                (v) => _atualizarBitolaN(i, v),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _cabecalhoCamadas() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool estreito = constraints.maxWidth < 380;
        final double larguraRotulo = estreito ? 68.0 : 82.0;
        final double larguraQtd = estreito ? 54.0 : 68.0;
        final double larguraX = estreito ? 14.0 : 18.0;

        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            children: [
              SizedBox(width: larguraRotulo),
              SizedBox(
                width: larguraQtd,
                child: const Text(
                  'Qtd.',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
              ),
              SizedBox(width: larguraX),
              const Expanded(
                child: Text(
                  'Bitola (φ)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _linhaCamada(
    String rotulo,
    TextEditingController qtdCtrl,
    double bitolaAtual,
    ValueChanged<double?> onBitolaChanged,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool estreito = constraints.maxWidth < 380;
        final double larguraRotulo = estreito ? 68.0 : 82.0;
        final double larguraQtd = estreito ? 54.0 : 68.0;
        final double larguraX = estreito ? 14.0 : 18.0;

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            children: [
              SizedBox(
                width: larguraRotulo,
                child: Text(
                  rotulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5),
                ),
              ),
              SizedBox(
                width: larguraQtd,
                child: TextField(
                  controller: qtdCtrl,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => _sincronizarQtd(),
                ),
              ),
              SizedBox(
                width: larguraX,
                child: const Center(
                  child: Text(
                    '×',
                    style: TextStyle(fontSize: 13, color: Colors.black54),
                  ),
                ),
              ),
              Expanded(
                child: DropdownButtonFormField<double>(
                  key: ValueKey(bitolaAtual),
                  initialValue: bitolaAtual,
                  isDense: true,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    border: OutlineInputBorder(),
                  ),
                  items: _bitolasPadrao
                      .map(
                        (b) => DropdownMenuItem<double>(
                          value: b.diametroMm,
                          child: Text(
                            b.rotulo,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: onBitolaChanged,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _secao(String titulo, List<Widget> filhos) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const Divider(height: 14),
            ...filhos,
          ],
        ),
      ),
    );
  }
}