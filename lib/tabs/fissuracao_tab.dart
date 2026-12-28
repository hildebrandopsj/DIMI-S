import 'package:flutter/material.dart';
import '../services/secao_service.dart';
import '../state/projeto_controller.dart';
import '../utils/unidades.dart';

class FissuracaoTab extends StatefulWidget {
  final ProjetoController controller;

  const FissuracaoTab({
    super.key,
    required this.controller,
  });

  @override
  State<FissuracaoTab> createState() => _FissuracaoTabState();
}

class _FissuracaoTabState extends State<FissuracaoTab>
    with AutomaticKeepAliveClientMixin {
  late final TextEditingController _nskCtrl;
  late final TextEditingController _mskCtrl;
  late final TextEditingController _alphaECtrl;
  late final TextEditingController _wkLimCtrl;

  UnidadeForca _unidNsk = UnidadeForca.kn;
  UnidadeMomento _unidMsk = UnidadeMomento.knm;
  UnidadeMomento _unidMr = UnidadeMomento.knm;
  UnidadeComprimento _unidDEmUso = UnidadeComprimento.cm;
  UnidadeComprimento _unidX = UnidadeComprimento.cm;
  UnidadeComprimento _unidPhi = UnidadeComprimento.mm;
  UnidadeComprimento _unidWkLim = UnidadeComprimento.mm;
  UnidadeComprimento _unidWk1 = UnidadeComprimento.mm;
  UnidadeComprimento _unidWk2 = UnidadeComprimento.mm;
  final Map<String, UnidadeArea> _unidArea = {};

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final ctrl = widget.controller;
    _nskCtrl = TextEditingController(text: ctrl.nsk.toString());
    _mskCtrl = TextEditingController(text: ctrl.msk.toString());
    _alphaECtrl = TextEditingController(text: ctrl.alphaEFiss.toString());
    _wkLimCtrl = TextEditingController(text: ctrl.wkLimMm.toStringAsFixed(2));
  }

  @override
  void dispose() {
    _nskCtrl.dispose();
    _mskCtrl.dispose();
    _alphaECtrl.dispose();
    _wkLimCtrl.dispose();
    super.dispose();
  }

  double _parse(TextEditingController c, double padrao) =>
      double.tryParse(c.text.replaceAll(',', '.')) ?? padrao;

  UnidadeArea _getUnidArea(String chave) =>
      _unidArea[chave] ?? UnidadeArea.cm2;

  void _sincronizarFissuracao() {
    widget.controller.atualizarFissuracao(
      novoNsk: _unidNsk.converterParaKN(_parse(_nskCtrl, 10.0)),
      novoMsk: _unidMsk.converterParaKNm(_parse(_mskCtrl, 10.0)),
      novoAlphaE: _parse(_alphaECtrl, 15.0),
      novoWkLimMm: _unidWkLim.converterParaCm(_parse(_wkLimCtrl, 0.30)) * 10.0,
    );
  }

  void _aplicarWkMm(double wkMm) {
    final wkCm = wkMm / 10.0;
    setState(() {
      _wkLimCtrl.text = _unidWkLim.converterDeCm(wkCm).toStringAsFixed(2);
    });
    widget.controller.atualizarFissuracao(novoWkLimMm: wkMm);
  }

  void _abrirTabelaCobrimento() {
    const linhas = [
      ('I', 'Fraca', 'Rural / Submersa', 0.40, 20.0, 25.0, 30.0),
      ('II', 'Moderada', 'Urbana', 0.30, 25.0, 30.0, 30.0),
      ('III', 'Forte', 'Marinha / Industrial', 0.30, 35.0, 40.0, 40.0),
      (
        'IV',
        'Muito Forte',
        'Industrial / Respingos de Maré',
        0.20,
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
            'Classe de Agressividade Ambiental (CAA) - CA',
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
                    'Toque numa linha para aplicar wk (${isLaje ? 'Laje' : 'Viga'}).',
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
                              wkMm,
                              caLaje,
                              caViga,
                              caSolo,
                            ) = row;
                            return DataRow(
                              cells: [
                                DataCell(Text(caa)),
                                DataCell(Text(classe)),
                                DataCell(Text(wkMm.toStringAsFixed(2))),
                                DataCell(Text(caLaje.toStringAsFixed(1))),
                                DataCell(Text(caViga.toStringAsFixed(1))),
                                DataCell(Text(caSolo.toStringAsFixed(1))),
                              ],
                              onSelectChanged: (_) {
                                _aplicarWkMm(wkMm);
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

    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final res = ctrl.fissuracao;
        final isInf = ctrl.armaduras.posTracionada == 'Inferior';
        final camadasAtivas = isInf
            ? ctrl.alojamento.camadasInfAtivas
            : ctrl.alojamento.camadasSupAtivas;

        final int? camadaAtual =
            camadasAtivas.any((c) => c.camada == ctrl.camadaFissSel)
                ? ctrl.camadaFissSel
                : (camadasAtivas.isNotEmpty
                    ? camadasAtivas.first.camada
                    : null);

        final bool travarCamada = ctrl.tipoVerifFiss == 'Conjunto';
        final double dAtivoCm =
            ctrl.usarDEfetivoFissuracao ? ctrl.dEfetivo : ctrl.d;

        return ListView(
          padding: const EdgeInsets.all(10),
          children: [
            _secao('Esforços solicitantes', [
              _linhaEntradaUnid<UnidadeForca>(
                'Nsk (+ Compr.) =',
                _nskCtrl,
                _unidNsk,
                UnidadeForca.values,
                (u) => u.rotulo,
                (nova) {
                  final valKN =
                      _unidNsk.converterParaKN(_parse(_nskCtrl, 0.0));
                  setState(() {
                    _unidNsk = nova!;
                    _nskCtrl.text =
                        _unidNsk.converterDeKN(valKN).toStringAsFixed(2);
                  });
                },
              ),
              _linhaEntradaUnid<UnidadeMomento>(
                'Msk (positivo) =',
                _mskCtrl,
                _unidMsk,
                UnidadeMomento.values,
                (u) => u.rotulo,
                (nova) {
                  final valKNm =
                      _unidMsk.converterParaKNm(_parse(_mskCtrl, 0.0));
                  setState(() {
                    _unidMsk = nova!;
                    _mskCtrl.text =
                        _unidMsk.converterDeKNm(valKNm).toStringAsFixed(2);
                  });
                },
              ),
            ]),
            _secao('Condição da seção', [
              _linhaCalculada('α =', res.alphaMr.toStringAsFixed(1)),
              _linhaCalcUnid<UnidadeMomento>(
                'Mr =',
                _unidMr.converterDeKNm(res.mrKNm).toStringAsFixed(2),
                _unidMr,
                UnidadeMomento.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidMr = v!),
              ),
              _linhaCalculada(
                'σr =',
                '${res.sigmaRMPa.toStringAsFixed(2)} MPa',
              ),
              _linhaCalculada(
                'σcf =',
                '${res.sigmaCfMPa.toStringAsFixed(2)} MPa',
              ),
              _linhaStatus('Estado da seção:', res.estadoSecao),
            ]),
            _secao('Propriedades da seção', [
              _linhaDropdown<bool>(
                'Altura útil (d):',
                ctrl.usarDEfetivoFissuracao,
                const [
                  DropdownMenuItem(value: false, child: Text('d da seção')),
                  DropdownMenuItem(value: true, child: Text('d efetivo')),
                ],
                (v) => ctrl.atualizarFissuracao(novoUsarDEfetivo: v ?? true),
              ),
              _linhaCalcUnid<UnidadeComprimento>(
                'd em uso =',
                _unidDEmUso.converterDeCm(dAtivoCm).toStringAsFixed(2),
                _unidDEmUso,
                UnidadeComprimento.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidDEmUso = v!),
              ),
              _linhaDigitavel('αe =', _alphaECtrl),
              _linhaCalcUnid<UnidadeComprimento>(
                'x =',
                _unidX.converterDeCm(res.x2Cm).toStringAsFixed(2),
                _unidX,
                UnidadeComprimento.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidX = v!),
              ),
              _linhaCalculada('Classificação:', res.classificacaoSecao),
            ]),
            _secao('Propriedades do conjunto', [
              _linhaCalculada(
                'σc =',
                '${res.sigmaCMPa.toStringAsFixed(2)} MPa',
              ),
              _linhaCalculada('σs2 =', res.sigmaS2Text),
              _linhaCalculada(
                'σs1 =',
                '${res.sigmaS1MPa.toStringAsFixed(2)} MPa',
              ),
            ]),
            _secao('Propriedades da camada', [
              _linhaDropdown<String>(
                'Tipo de verificação:',
                ctrl.tipoVerifFiss,
                const [
                  DropdownMenuItem(value: 'Conjunto', child: Text('Conjunto')),
                  DropdownMenuItem(value: 'Camada', child: Text('Camada')),
                ],
                (v) => ctrl.atualizarFissuracao(novoTipoVerif: v ?? 'Conjunto'),
              ),
              _linhaDropdown<int?>(
                'Camada:',
                camadaAtual,
                camadasAtivas.isEmpty
                    ? const [
                        DropdownMenuItem<int?>(value: null, child: Text('-')),
                      ]
                    : camadasAtivas
                        .map(
                          (c) => DropdownMenuItem<int?>(
                            value: c.camada,
                            child: Text('${c.camada}'),
                          ),
                        )
                        .toList(),
                (v) => ctrl.atualizarFissuracao(novaCamadaSel: v),
                enabled: !travarCamada,
              ),
              _linhaCalcUnid<UnidadeComprimento>(
                'φ =',
                _unidPhi.converterDeCm(res.phiWkMm / 10.0).toStringAsFixed(1),
                _unidPhi,
                UnidadeComprimento.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidPhi = v!),
              ),
              _linhaArea('As =', 'asI', res.asICm2, 2),
              _linhaArea('Acr =', 'acrI', res.acrICm2, 0),
              _linhaCalculada(
                'ρr =',
                '${res.rhoRiPercent.toStringAsFixed(2)} %',
              ),
              _linhaCalculada(
                'σs =',
                '${res.sigmaSiMPa.toStringAsFixed(2)} MPa',
              ),
            ]),
            _secao('Verificação da abertura de fissuras', [
              _linhaEntradaUnid<UnidadeComprimento>(
                'Limite de fissuração:',
                _wkLimCtrl,
                _unidWkLim,
                UnidadeComprimento.values,
                (u) => u.rotulo,
                (nova) {
                  final valCm =
                      _unidWkLim.converterParaCm(_parse(_wkLimCtrl, 0.30));
                  setState(() {
                    _unidWkLim = nova!;
                    _wkLimCtrl.text =
                        _unidWkLim.converterDeCm(valCm).toStringAsFixed(2);
                  });
                },
                extra: Tooltip(
                  message: 'Consultar tabela CAA (wk)',
                  child: IconButton(
                    onPressed: _abrirTabelaCobrimento,
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints.tightFor(width: 32, height: 32),
                    icon: const Icon(Icons.table_chart_outlined, size: 20),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ),
              _linhaCalcUnid<UnidadeComprimento>(
                'Wk1 =',
                _unidWk1.converterDeCm(res.wk1Mm / 10.0).toStringAsFixed(3),
                _unidWk1,
                UnidadeComprimento.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidWk1 = v!),
              ),
              _linhaCalcUnid<UnidadeComprimento>(
                'Wk2 =',
                _unidWk2.converterDeCm(res.wk2Mm / 10.0).toStringAsFixed(3),
                _unidWk2,
                UnidadeComprimento.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidWk2 = v!),
              ),
              _linhaStatus('Conclusão:', res.conclusao),
            ]),
          ],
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

  Widget _linhaBase(String rotulo, Widget campo, [Widget? unidade]) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool estreito = constraints.maxWidth < 420;
        final double larguraRotulo = estreito
            ? (constraints.maxWidth * 0.34).clamp(86.0, 125.0)
            : 140.0;
        final double larguraUnidade = estreito ? 78.0 : 88.0;

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            children: [
              SizedBox(
                width: larguraRotulo,
                child: Text(
                  rotulo,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5),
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

  Widget _linhaDigitavel(String rotulo, TextEditingController ctrl) {
    return _linhaBase(
      rotulo,
      TextField(
        controller: ctrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          border: OutlineInputBorder(),
        ),
        onChanged: (_) => _sincronizarFissuracao(),
      ),
    );
  }

  Widget _linhaEntradaUnid<T>(
    String rotulo,
    TextEditingController ctrl,
    T unidadeAtual,
    List<T> opcoes,
    String Function(T) getRotulo,
    ValueChanged<T?> onChanged, {
    Widget? extra,
  }) {
    return _linhaBase(
      rotulo,
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: ctrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                isDense: true,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => _sincronizarFissuracao(),
            ),
          ),
          if (extra != null) ...[
            const SizedBox(width: 4),
            extra,
          ],
        ],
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

  Widget _linhaDropdown<T>(
    String rotulo,
    T valor,
    List<DropdownMenuItem<T>> itens,
    ValueChanged<T?> onChanged, {
    bool enabled = true,
  }) {
    return _linhaBase(
      rotulo,
      DropdownButtonFormField<T>(
        key: ValueKey(valor),
        initialValue: valor,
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
        items: itens,
        onChanged: enabled ? onChanged : null,
      ),
    );
  }

  Widget _linhaCalculada(String rotulo, String texto) {
    return _linhaBase(
      rotulo,
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Colors.grey.shade400),
        ),
        child: Text(
          texto,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12.5),
        ),
      ),
    );
  }

  Widget _linhaStatus(String rotulo, String texto) {
    final bool ok = texto == 'Limite de fissuração atendido' ||
        texto.contains('Não Fissurada') ||
        texto.contains('não fissurada');
    final bool reprov = texto == 'Limite de fissuração não atendido' ||
        texto == 'Seção Fissurada';
    return _linhaBase(
      rotulo,
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: reprov
              ? Colors.red.shade50
              : (ok ? Colors.green.shade50 : Colors.grey.shade200),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: reprov
                ? Colors.red.shade400
                : (ok ? Colors.green.shade400 : Colors.grey.shade400),
          ),
        ),
        child: Text(
          texto,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: (ok || reprov) ? FontWeight.bold : FontWeight.normal,
            color: reprov
                ? Colors.red.shade800
                : (ok ? Colors.green.shade800 : Colors.black87),
          ),
        ),
      ),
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
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Colors.grey.shade400),
        ),
        child: Text(
          textoValor,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12.5),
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

  Widget _linhaArea(String rotulo, String chave, double valorCm2, int casas) {
    final unid = _getUnidArea(chave);
    return _linhaCalcUnid<UnidadeArea>(
      rotulo,
      unid.converterDeCm2(valorCm2).toStringAsFixed(casas),
      unid,
      UnidadeArea.values,
      (u) => u.rotulo,
      (v) {
        if (v != null) setState(() => _unidArea[chave] = v);
      },
    );
  }
}