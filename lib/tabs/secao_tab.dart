import 'package:flutter/material.dart';
import '../services/secao_service.dart';
import '../state/projeto_controller.dart';
import '../utils/unidades.dart';
import '../widgets/secao_painter.dart';

class SecaoTab extends StatefulWidget {
  final ProjetoController controller;

  const SecaoTab({
    super.key,
    required this.controller,
  });

  @override
  State<SecaoTab> createState() => _SecaoTabState();
}

class _SecaoTabState extends State<SecaoTab> with AutomaticKeepAliveClientMixin {
  static const List<TipoElemento> _elementosDisponiveis = [
    TipoElemento.viga,
    TipoElemento.laje,
  ];

  late final TextEditingController _bwCtrl;
  late final TextEditingController _hCtrl;
  late final TextEditingController _bfCtrl;
  late final TextEditingController _hfCtrl;
  late final TextEditingController _dCtrl;
  late final TextEditingController _dLinhaCtrl;
  late final TextEditingController _cCtrl;

  // Unidades selecionadas por campo
  final Map<String, UnidadeComprimento> _unidComp = {};
  UnidadeArea _unidAc = UnidadeArea.cm2;
  UnidadeModuloResistencia _unidW0Sup = UnidadeModuloResistencia.cm3;
  UnidadeModuloResistencia _unidW0Inf = UnidadeModuloResistencia.cm3;
  UnidadeInercia _unidI0 = UnidadeInercia.cm4;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final ctrl = widget.controller;
    final bool isRetangular = ctrl.geometria == TipoGeometria.retangular;

    _bwCtrl = TextEditingController(text: ctrl.bw.toString());
    _hCtrl = TextEditingController(text: ctrl.h.toString());
    _bfCtrl = TextEditingController(text: isRetangular ? '0' : ctrl.bf.toString());
    _hfCtrl = TextEditingController(text: isRetangular ? '0' : ctrl.hf.toString());
    _dCtrl = TextEditingController(text: ctrl.d.toString());
    _dLinhaCtrl = TextEditingController(text: ctrl.dLinha.toString());
    _cCtrl = TextEditingController(text: ctrl.c.toStringAsFixed(2));

    if (isRetangular && (ctrl.bf != 0.0 || ctrl.hf != 0.0)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ctrl.atualizarSecao(novoBf: 0.0, novoHf: 0.0);
      });
    }
  }

  @override
  void dispose() {
    _bwCtrl.dispose();
    _hCtrl.dispose();
    _bfCtrl.dispose();
    _hfCtrl.dispose();
    _dCtrl.dispose();
    _dLinhaCtrl.dispose();
    _cCtrl.dispose();
    super.dispose();
  }

  UnidadeComprimento _getUnidComp(String chave) =>
      _unidComp[chave] ?? UnidadeComprimento.cm;

  double _parse(TextEditingController c) =>
      double.tryParse(c.text.replaceAll(',', '.')) ?? 0.0;

  double _valorEmCm(String chave, TextEditingController c) =>
      _getUnidComp(chave).converterParaCm(_parse(c));

  void _sincronizarDimensoes() {
    final bool isRetangular =
        widget.controller.geometria == TipoGeometria.retangular;

    widget.controller.atualizarSecao(
      novoBw: _valorEmCm('bw', _bwCtrl),
      novoH: _valorEmCm('h', _hCtrl),
      novoBf: isRetangular ? 0.0 : _valorEmCm('bf', _bfCtrl),
      novoHf: isRetangular ? 0.0 : _valorEmCm('hf', _hfCtrl),
      novoD: _valorEmCm('d', _dCtrl),
      novoDLinha: _valorEmCm('dLinha', _dLinhaCtrl),
      novoC: _valorEmCm('c', _cCtrl),
    );
  }

  void _trocarUnidadeEntrada(
    String chave,
    TextEditingController ctrl,
    UnidadeComprimento novaUnid,
    int casas,
  ) {
    final valorCm = _valorEmCm(chave, ctrl);
    final novoValor = novaUnid.converterDeCm(valorCm);
    setState(() {
      _unidComp[chave] = novaUnid;
      ctrl.text = novoValor.toStringAsFixed(casas);
    });
  }

  void _aplicarCobrimentoMm(double cobMm) {
    final cobCm = cobMm / 10.0;
    final unidC = _getUnidComp('c');
    setState(() {
      _cCtrl.text = unidC.converterDeCm(cobCm).toStringAsFixed(2);
    });
    widget.controller.atualizarSecao(novoC: cobCm);
  }

  void _abrirTabelaCobrimento() {
    const linhas = [
      ('I', 'Fraca', 'Rural / Submersa', '0,40', 20.0, 25.0, 30.0),
      ('II', 'Moderada', 'Urbana', '0,30', 25.0, 30.0, 30.0),
      ('III', 'Forte', 'Marinha / Industrial', '0,30', 35.0, 40.0, 40.0),
      (
        'IV',
        'Muito Forte',
        'Industrial / Respingos de Maré',
        '0,20',
        45.0,
        50.0,
        50.0,
      ),
    ];

    final bool isLaje = widget.controller.tipoElemento == TipoElemento.laje;
    final size = MediaQuery.sizeOf(context);
    final bool mobile = size.width < 600;

    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: Colors.white,
          insetPadding: EdgeInsets.symmetric(
            horizontal: mobile ? 10 : 24,
            vertical: mobile ? 16 : 24,
          ),
          titlePadding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          contentPadding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          title: const Text(
            'Cobrimento nominal por CAA (mm) - CA',
            style: TextStyle(color: Colors.black87, fontSize: 15),
          ),
          content: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 720,
              maxHeight: size.height * 0.72,
            ),
            child: SizedBox(
              width: size.width,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Toque em uma linha para aplicar em c (${isLaje ? 'Laje' : 'Viga'}).',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Flexible(
                    child: SingleChildScrollView(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columnSpacing: mobile ? 12 : 20,
                          horizontalMargin: mobile ? 8 : 16,
                          headingRowHeight: mobile ? 36 : 46,
                          dataRowMinHeight: mobile ? 34 : 42,
                          dataRowMaxHeight: mobile ? 52 : 60,
                          border: TableBorder.all(color: Colors.grey.shade300),
                          headingRowColor: WidgetStateProperty.all(
                            const Color(0xFFF1F3F5),
                          ),
                          headingTextStyle: const TextStyle(
                            color: Colors.black87,
                            fontWeight: FontWeight.bold,
                            fontSize: 12.5,
                          ),
                          dataRowColor: WidgetStateProperty.all(
                            Colors.white,
                          ),
                          dataTextStyle: const TextStyle(
                            color: Colors.black87,
                            fontSize: 12.5,
                          ),
                          columns: const [
                            DataColumn(label: Text('CAA')),
                            DataColumn(label: Text('Classe')),
                            DataColumn(label: Text('wk (mm)')),
                            DataColumn(label: Text('CA Laje')),
                            DataColumn(label: Text('CA Viga')),
                            DataColumn(label: Text('CA Solo')),
                          ],
                          rows: linhas.map((row) {
                            final (
                              caa,
                              classe,
                              _,
                              wk,
                              caLaje,
                              caViga,
                              caSolo,
                            ) = row;
                            final cobMm = isLaje ? caLaje : caViga;
                            return DataRow(
                              cells: [
                                DataCell(Text(caa)),
                                DataCell(Text(classe)),
                                DataCell(Text(wk)),
                                DataCell(Text(caLaje.toStringAsFixed(1))),
                                DataCell(Text(caViga.toStringAsFixed(1))),
                                DataCell(Text(caSolo.toStringAsFixed(1))),
                              ],
                              onSelectChanged: (_) {
                                _aplicarCobrimentoMm(cobMm);
                                Navigator.of(ctx).pop();
                              },
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Fechar'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final ctrl = widget.controller;
    final res = ctrl.secao;
    final bool desabilitarMesa = ctrl.geometria == TipoGeometria.retangular;
    final TipoElemento elementoAtual =
        _elementosDisponiveis.contains(ctrl.tipoElemento)
            ? ctrl.tipoElemento
            : TipoElemento.viga;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _secao('Geometria', [
          _linhaDropdown<TipoElemento>(
            'Tipo de elemento:',
            elementoAtual,
            _elementosDisponiveis
                .map((e) => DropdownMenuItem(value: e, child: Text(e.rotulo)))
                .toList(),
            (v) => ctrl.atualizarSecao(novoTipoElemento: v),
          ),
          _linhaDropdown<TipoGeometria>(
            'Geometria:',
            ctrl.geometria,
            TipoGeometria.values
                .map((g) => DropdownMenuItem(value: g, child: Text(g.rotulo)))
                .toList(),
            (v) {
              if (v == null) return;
              if (v == TipoGeometria.retangular) {
                _bfCtrl.text = '0';
                _hfCtrl.text = '0';
                ctrl.atualizarSecao(
                  novaGeometria: v,
                  novoBf: 0.0,
                  novoHf: 0.0,
                );
              } else {
                ctrl.atualizarSecao(novaGeometria: v);
              }
            },
          ),
          _linhaEntradaComp('bw =', 'bw', _bwCtrl, 2),
          _linhaEntradaComp('h =', 'h', _hCtrl, 2),
          _linhaEntradaComp('bf =', 'bf', _bfCtrl, 2, enabled: !desabilitarMesa),
          _linhaEntradaComp('hf =', 'hf', _hfCtrl, 2, enabled: !desabilitarMesa),
          _linhaCalcComp('0.9 h =', 'h09', res.h09, 2),
          _linhaEntradaComp('d =', 'd', _dCtrl, 2),
          _linhaEntradaComp("d' =", 'dLinha', _dLinhaCtrl, 2),
          _linhaEntradaComp(
            'c =',
            'c',
            _cCtrl,
            2,
            extra: Tooltip(
              message: 'Consultar tabela CAA (cobrimento)',
              child: IconButton(
                onPressed: _abrirTabelaCobrimento,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(width: 32, height: 32),
                icon: const Icon(Icons.table_chart_outlined, size: 20),
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
        ]),
        _secao('Propriedades Geométricas', [
          _linhaCalcUnid<UnidadeArea>(
            'Ac =',
            _unidAc.converterDeCm2(res.ac).toStringAsFixed(2),
            _unidAc,
            UnidadeArea.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidAc = v!),
          ),
          _linhaCalcComp('u =', 'u', res.u, 2),
          _linhaCalcComp('ycg =', 'ycg', res.ycg, 2),
          _linhaCalcUnid<UnidadeModuloResistencia>(
            'W0 Superior =',
            _unidW0Sup.converterDeCm3(res.w0Sup).toStringAsFixed(2),
            _unidW0Sup,
            UnidadeModuloResistencia.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidW0Sup = v!),
          ),
          _linhaCalcUnid<UnidadeModuloResistencia>(
            'W0 Inferior =',
            _unidW0Inf.converterDeCm3(res.w0Inf).toStringAsFixed(2),
            _unidW0Inf,
            UnidadeModuloResistencia.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidW0Inf = v!),
          ),
          _linhaCalcUnid<UnidadeInercia>(
            'I0 =',
            _unidI0.converterDeCm4(res.i0).toStringAsFixed(2),
            _unidI0,
            UnidadeInercia.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidI0 = v!),
          ),
        ]),
        _secao('Seção transversal', [
          SizedBox(
            height: 320,
            width: double.infinity,
            child: CustomPaint(
              painter: SecaoPainter(
                geometria: ctrl.geometria,
                bwCm: ctrl.bw,
                hCm: ctrl.h,
                bfCm: ctrl.bf,
                hfCm: ctrl.hf,
              ),
            ),
          ),
        ]),
      ],
    );
  }

  Widget _secao(String titulo, List<Widget> filhos) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const Divider(height: 18),
            ...filhos,
          ],
        ),
      ),
    );
  }

  Widget _linhaBase(String rotulo, Widget campo, [Widget? unidade]) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool estreito = constraints.maxWidth < 420;
        final double larguraRotulo = estreito
            ? (constraints.maxWidth * 0.32).clamp(80.0, 120.0)
            : 120.0;
        final double larguraUnidade = estreito ? 78.0 : 95.0;

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              SizedBox(
                width: larguraRotulo,
                child: Text(
                  rotulo,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(child: campo),
              if (unidade != null) ...[
                const SizedBox(width: 6),
                SizedBox(width: larguraUnidade, child: unidade),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _linhaDropdown<T>(
    String rotulo,
    T valor,
    List<DropdownMenuItem<T>> itens,
    ValueChanged<T?> onChanged,
  ) {
    return _linhaBase(
      rotulo,
      DropdownButtonFormField<T>(
        key: ValueKey(valor),
        initialValue: valor,
        isDense: true,
        isExpanded: true,
        decoration: const InputDecoration(
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          border: OutlineInputBorder(),
        ),
        items: itens,
        onChanged: onChanged,
      ),
    );
  }

  Widget _linhaEntradaComp(
    String rotulo,
    String chave,
    TextEditingController ctrl,
    int casas, {
    bool enabled = true,
    Widget? extra,
  }) {
    final unid = _getUnidComp(chave);
    return _linhaBase(
      rotulo,
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: ctrl,
              enabled: enabled,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                isDense: true,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                filled: !enabled,
                fillColor: Colors.grey.shade200,
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) => _sincronizarDimensoes(),
            ),
          ),
          if (extra != null) ...[
            const SizedBox(width: 4),
            extra,
          ],
        ],
      ),
      DropdownButtonFormField<UnidadeComprimento>(
        initialValue: unid,
        isDense: true,
        isExpanded: true,
        decoration: InputDecoration(
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          filled: !enabled,
          fillColor: Colors.grey.shade200,
          border: const OutlineInputBorder(),
        ),
        items: UnidadeComprimento.values
            .map(
              (u) => DropdownMenuItem(
                value: u,
                child: Text(
                  u.rotulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5),
                ),
              ),
            )
            .toList(),
        onChanged: enabled
            ? (v) {
                if (v != null) _trocarUnidadeEntrada(chave, ctrl, v, casas);
              }
            : null,
      ),
    );
  }

  Widget _linhaCalcComp(String rotulo, String chave, double valorCm, int casas) {
    final unid = _getUnidComp(chave);
    return _linhaCalcUnid<UnidadeComprimento>(
      rotulo,
      unid.converterDeCm(valorCm).toStringAsFixed(casas),
      unid,
      UnidadeComprimento.values,
      (u) => u.rotulo,
      (v) {
        if (v != null) setState(() => _unidComp[chave] = v);
      },
    );
  }

  Widget _linhaCalcUnid<T>(
    String rotulo,
    String textoValor,
    T unidadeAtual,
    List<T> opcoes,
    String Function(T) getRotulo,
    ValueChanged<T?> onChanged,
  ) {
    return _linhaBase(
      rotulo,
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Colors.grey.shade400),
        ),
        child: Text(
          textoValor,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      DropdownButtonFormField<T>(
        initialValue: unidadeAtual,
        isDense: true,
        isExpanded: true,
        decoration: const InputDecoration(
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          border: OutlineInputBorder(),
        ),
        items: opcoes
            .map(
              (u) => DropdownMenuItem(
                value: u,
                child: Text(
                  getRotulo(u),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5),
                ),
              ),
            )
            .toList(),
        onChanged: onChanged,
      ),
    );
  }
}