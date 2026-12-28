import 'package:flutter/material.dart';
import '../state/projeto_controller.dart';
import '../utils/unidades.dart';

class FadigaTab extends StatefulWidget {
  final ProjetoController controller;

  const FadigaTab({
    super.key,
    required this.controller,
  });

  @override
  State<FadigaTab> createState() => _FadigaTabState();
}

class _FadigaTabState extends State<FadigaTab>
    with AutomaticKeepAliveClientMixin {
  late final TextEditingController _mMaxCtrl;
  late final TextEditingController _mMinCtrl;
  late final TextEditingController _alphaECtrl;
  late final TextEditingController _vMaxCtrl;
  late final TextEditingController _vMinCtrl;

  UnidadeMomento _unidMMax = UnidadeMomento.knm;
  UnidadeMomento _unidMMin = UnidadeMomento.knm;
  UnidadeComprimento _unidDEmUso = UnidadeComprimento.cm;
  UnidadeComprimento _unidX = UnidadeComprimento.cm;
  UnidadeComprimento _unidZ = UnidadeComprimento.cm;
  UnidadeInercia _unidI = UnidadeInercia.cm4;
  UnidadeTensao _unidSigMaxL = UnidadeTensao.mpa;
  UnidadeTensao _unidSigMinL = UnidadeTensao.mpa;
  UnidadeTensao _unidDeltaSigL = UnidadeTensao.mpa;
  UnidadeTensao _unidDeltaFsdL = UnidadeTensao.mpa;
  UnidadeForca _unidVMax = UnidadeForca.kn;
  UnidadeForca _unidVMin = UnidadeForca.kn;
  UnidadeForca _unidVcFad = UnidadeForca.kn;
  UnidadeForca _unidVswMax = UnidadeForca.kn;
  UnidadeForca _unidVswMin = UnidadeForca.kn;
  UnidadeTensao _unidSigMaxT = UnidadeTensao.mpa;
  UnidadeTensao _unidSigMinT = UnidadeTensao.mpa;
  UnidadeTensao _unidDeltaSigT = UnidadeTensao.mpa;
  UnidadeTensao _unidDeltaFsdT = UnidadeTensao.mpa;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final ctrl = widget.controller;
    _mMaxCtrl = TextEditingController(text: ctrl.mFadMax.toStringAsFixed(0));
    _mMinCtrl = TextEditingController(text: ctrl.mFadMin.toStringAsFixed(0));
    _alphaECtrl = TextEditingController(text: ctrl.alphaEFad.toStringAsFixed(0));
    _vMaxCtrl = TextEditingController(text: ctrl.vFadMax.toStringAsFixed(2));
    _vMinCtrl = TextEditingController(text: ctrl.vFadMin.toStringAsFixed(2));
  }

  @override
  void dispose() {
    _mMaxCtrl.dispose();
    _mMinCtrl.dispose();
    _alphaECtrl.dispose();
    _vMaxCtrl.dispose();
    _vMinCtrl.dispose();
    super.dispose();
  }

  double _parse(TextEditingController c, double padrao) =>
      double.tryParse(c.text.replaceAll(',', '.')) ?? padrao;

  void _sincronizar() {
    widget.controller.atualizarFadiga(
      novoMFadMax: _unidMMax.converterParaKNm(_parse(_mMaxCtrl, 0.0)),
      novoMFadMin: _unidMMin.converterParaKNm(_parse(_mMinCtrl, 0.0)),
      novoAlphaEFad: _parse(_alphaECtrl, 10.0),
      novoVFadMax: _unidVMax.converterParaKN(_parse(_vMaxCtrl, 0.0)),
      novoVFadMin: _unidVMin.converterParaKN(_parse(_vMinCtrl, 0.0)),
    );
  }

  void _abrirTabelaFadiga() {
    const bitolas = ['10', '12,5', '16', '20', '22', '25', '32', '40'];

    const linhasCa50 = [
      (
        'Barras retas ou dobradas com D ≥ 25φ',
        ['190', '190', '190', '185', '180', '175', '165', '150'],
        'T1',
      ),
      (
        'Dobradas/estribos (D < 25φ): Dmín = 8φ (φ ≥ 20 mm)',
        ['105', '105', '105', '105', '100', '95', '90', '85'],
        'T1',
      ),
      (
        'Dobradas/estribos (D < 25φ): Dmín = 5φ (φ < 20 mm)',
        ['90', '90', '90', '–', '–', '–', '–', '–'],
        'T1',
      ),
      (
        'Dobradas/estribos (D < 25φ): Dmín = 3φ (φ ≤ 10 mm)',
        ['85', '–', '–', '–', '–', '–', '–', '–'],
        'T1',
      ),
      (
        'Ambiente marinho – Classe IV',
        ['110', '110', '110', '110', '110', '110', '110', '110'],
        'T4',
      ),
      (
        'Barras soldadas e conectores mecânicos',
        ['85', '85', '85', '85', '85', '85', '85', '85'],
        'T4',
      ),
    ];

    const linhasAtiva = [
      ('Pré-tração (fios ou cordoalhas retas)', '150 MPa', 'T1'),
      ('Pós-tração aderente: cabos em bainhas plásticas', '140 MPa', 'T7'),
      ('Pós-tração aderente: cabos em bainhas metálicas', '110 MPa', 'T6'),
      ('Pós-tração aderente: dispositivos de emenda', '70 MPa', 'T5'),
    ];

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
            'Tabela 23.2 – Curvas S-N (Δfsd,fad,mín – 2×10⁶ ciclos)',
            style: TextStyle(color: Colors.black87, fontSize: 15),
          ),
          content: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 880,
              maxHeight: size.height * 0.72,
            ),
            child: SizedBox(
              width: size.width,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Armadura passiva – aço CA-50 (MPa)',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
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
                          fontSize: 12,
                        ),
                        dataRowColor: WidgetStateProperty.all(Colors.white),
                        dataTextStyle: const TextStyle(
                          color: Colors.black87,
                          fontSize: 12,
                        ),
                        columns: [
                          const DataColumn(label: Text('Caso')),
                          ...bitolas.map(
                            (b) => DataColumn(label: Text('φ $b')),
                          ),
                          const DataColumn(label: Text('Tipo')),
                        ],
                        rows: linhasCa50.map((item) {
                          final (caso, valores, tipo) = item;
                          return DataRow(
                            cells: [
                              DataCell(Text(caso)),
                              ...valores.map((v) => DataCell(Text(v))),
                              DataCell(Text(tipo)),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Armadura ativa – aços CP-190 RB e CP-210 RB',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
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
                          fontSize: 12,
                        ),
                        dataRowColor: WidgetStateProperty.all(Colors.white),
                        dataTextStyle: const TextStyle(
                          color: Colors.black87,
                          fontSize: 12,
                        ),
                        columns: const [
                          DataColumn(label: Text('Caso')),
                          DataColumn(label: Text('Δfsd,fad,mín')),
                          DataColumn(label: Text('Tipo')),
                        ],
                        rows: linhasAtiva.map((item) {
                          final (caso, delta, tipo) = item;
                          return DataRow(
                            cells: [
                              DataCell(Text(caso)),
                              DataCell(Text(delta)),
                              DataCell(Text(tipo)),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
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
        final res = ctrl.fadiga;
        final double dAtivoCm =
            ctrl.usarDEfetivoFadiga ? ctrl.dEfetivo : ctrl.d;

        return ListView(
          padding: const EdgeInsets.all(10),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed: _abrirTabelaFadiga,
                  icon: const Icon(Icons.table_chart_outlined),
                  label: const Text('Tabela S-N (Δfsd,fad)'),
                ),
              ),
            ),
            _secao('Esforços solicitantes normais', [
              _linhaEntradaUnid<UnidadeMomento>(
                'M.Max =',
                _mMaxCtrl,
                _unidMMax,
                UnidadeMomento.values,
                (u) => u.rotulo,
                (nova) {
                  final valKNm =
                      _unidMMax.converterParaKNm(_parse(_mMaxCtrl, 0.0));
                  setState(() {
                    _unidMMax = nova!;
                    _mMaxCtrl.text =
                        _unidMMax.converterDeKNm(valKNm).toStringAsFixed(2);
                  });
                },
              ),
              _linhaEntradaUnid<UnidadeMomento>(
                'M.Min =',
                _mMinCtrl,
                _unidMMin,
                UnidadeMomento.values,
                (u) => u.rotulo,
                (nova) {
                  final valKNm =
                      _unidMMin.converterParaKNm(_parse(_mMinCtrl, 0.0));
                  setState(() {
                    _unidMMin = nova!;
                    _mMinCtrl.text =
                        _unidMMin.converterDeKNm(valKNm).toStringAsFixed(2);
                  });
                },
              ),
            ]),
            _secao('Propriedades da seção', [
              _linhaDropdown<bool>(
                'Altura útil (d):',
                ctrl.usarDEfetivoFadiga,
                const [
                  DropdownMenuItem(value: false, child: Text('d da seção')),
                  DropdownMenuItem(value: true, child: Text('d efetivo')),
                ],
                (v) => ctrl.atualizarFadiga(novoUsarDEfetivo: v ?? true),
              ),
              _linhaCalcUnid<UnidadeComprimento>(
                'd em uso =',
                _unidDEmUso.converterDeCm(dAtivoCm).toStringAsFixed(2),
                _unidDEmUso,
                UnidadeComprimento.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidDEmUso = v!),
              ),
              _linhaEntrada('αe =', _alphaECtrl),
              _linhaCalcUnid<UnidadeComprimento>(
                'x =',
                _unidX.converterDeCm(res.x2Cm).toStringAsFixed(2),
                _unidX,
                UnidadeComprimento.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidX = v!),
              ),
              _linhaCalcUnid<UnidadeComprimento>(
                'z =',
                _unidZ.converterDeCm(res.z2Cm).toStringAsFixed(2),
                _unidZ,
                UnidadeComprimento.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidZ = v!),
              ),
              _linhaCalcUnid<UnidadeInercia>(
                'I =',
                _unidI.converterDeCm4(res.i2Cm4).toStringAsFixed(2),
                _unidI,
                UnidadeInercia.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidI = v!),
              ),
              _linhaCalculada('Classificação da seção:', res.classificacaoSecao),
            ]),
            _secao('Tensões normais nas armaduras longitudinais', [
              _linhaCalcUnid<UnidadeTensao>(
                'σs.max =',
                _unidSigMaxL
                    .converterDeMPa(res.sigmaSMaxLongMPa)
                    .toStringAsFixed(2),
                _unidSigMaxL,
                UnidadeTensao.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidSigMaxL = v!),
              ),
              _linhaCalcUnid<UnidadeTensao>(
                'σs.min =',
                _unidSigMinL
                    .converterDeMPa(res.sigmaSMinLongMPa)
                    .toStringAsFixed(2),
                _unidSigMinL,
                UnidadeTensao.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidSigMinL = v!),
              ),
              _linhaCalcUnid<UnidadeTensao>(
                'Δσs =',
                _unidDeltaSigL
                    .converterDeMPa(res.deltaSigmaSLongMPa)
                    .toStringAsFixed(2),
                _unidDeltaSigL,
                UnidadeTensao.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidDeltaSigL = v!),
              ),
              _linhaCalcUnid<UnidadeTensao>(
                'Δfsd.fad =',
                _unidDeltaFsdL
                    .converterDeMPa(res.deltaFsdFadLongMPa)
                    .toStringAsFixed(0),
                _unidDeltaFsdL,
                UnidadeTensao.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidDeltaFsdL = v!),
              ),
              _linhaStatus('Verificação:', res.verificacaoLong),
            ]),
            _secao('Esforços solicitantes tangenciais', [
              _linhaEntradaUnid<UnidadeForca>(
                'V.max =',
                _vMaxCtrl,
                _unidVMax,
                UnidadeForca.values,
                (u) => u.rotulo,
                (nova) {
                  final valKN =
                      _unidVMax.converterParaKN(_parse(_vMaxCtrl, 0.0));
                  setState(() {
                    _unidVMax = nova!;
                    _vMaxCtrl.text =
                        _unidVMax.converterDeKN(valKN).toStringAsFixed(2);
                  });
                },
              ),
              _linhaEntradaUnid<UnidadeForca>(
                'V.min =',
                _vMinCtrl,
                _unidVMin,
                UnidadeForca.values,
                (u) => u.rotulo,
                (nova) {
                  final valKN =
                      _unidVMin.converterParaKN(_parse(_vMinCtrl, 0.0));
                  setState(() {
                    _unidVMin = nova!;
                    _vMinCtrl.text =
                        _unidVMin.converterDeKN(valKN).toStringAsFixed(2);
                  });
                },
              ),
            ]),
            _secao('Tensões nas armaduras transversais', [
              _linhaCalcUnid<UnidadeForca>(
                'Vc fad =',
                _unidVcFad.converterDeKN(res.vcFadKN).toStringAsFixed(2),
                _unidVcFad,
                UnidadeForca.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidVcFad = v!),
              ),
              _linhaCalculada(
                'θ corrigido =',
                res.thetaCorrGraus.toStringAsFixed(2),
                unidadeTexto: '°',
              ),
              _linhaCalcUnid<UnidadeForca>(
                'Vsw.max =',
                _unidVswMax.converterDeKN(res.vswMaxKN).toStringAsFixed(2),
                _unidVswMax,
                UnidadeForca.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidVswMax = v!),
              ),
              _linhaCalcUnid<UnidadeForca>(
                'Vsw.min =',
                _unidVswMin.converterDeKN(res.vswMinKN).toStringAsFixed(2),
                _unidVswMin,
                UnidadeForca.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidVswMin = v!),
              ),
              _linhaCalcUnid<UnidadeTensao>(
                'σs.max =',
                _unidSigMaxT
                    .converterDeMPa(res.sigmaSMaxTransMPa)
                    .toStringAsFixed(2),
                _unidSigMaxT,
                UnidadeTensao.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidSigMaxT = v!),
              ),
              _linhaCalcUnid<UnidadeTensao>(
                'σs.min =',
                _unidSigMinT
                    .converterDeMPa(res.sigmaSMinTransMPa)
                    .toStringAsFixed(2),
                _unidSigMinT,
                UnidadeTensao.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidSigMinT = v!),
              ),
              _linhaCalcUnid<UnidadeTensao>(
                'Δσs =',
                _unidDeltaSigT
                    .converterDeMPa(res.deltaSigmaSTransMPa)
                    .toStringAsFixed(2),
                _unidDeltaSigT,
                UnidadeTensao.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidDeltaSigT = v!),
              ),
              _linhaCalcUnid<UnidadeTensao>(
                'Δfsd.fad =',
                _unidDeltaFsdT
                    .converterDeMPa(res.deltaFsdFadTransMPa)
                    .toStringAsFixed(0),
                _unidDeltaFsdT,
                UnidadeTensao.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidDeltaFsdT = v!),
              ),
              _linhaStatus('Verificação:', res.verificacaoTrans),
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
        final double larguraUnidade = estreito ? 78.0 : 96.0;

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

  Widget _linhaEntrada(String rotulo, TextEditingController ctrl) {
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
        onChanged: (_) => _sincronizar(),
      ),
    );
  }

  Widget _linhaEntradaUnid<T>(
    String rotulo,
    TextEditingController ctrl,
    T unidadeAtual,
    List<T> opcoes,
    String Function(T) getRotulo,
    ValueChanged<T?> onChanged,
  ) {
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
        onChanged: (_) => _sincronizar(),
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

  Widget _linhaCalculada(String rotulo, String texto, {String? unidadeTexto}) {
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
          style: const TextStyle(fontSize: 12.5),
          overflow: TextOverflow.ellipsis,
        ),
      ),
      unidadeTexto != null
          ? Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Text(
                unidadeTexto,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5),
              ),
            )
          : null,
    );
  }

  Widget _linhaStatus(String rotulo, String texto) {
    final aprovado = texto == 'OK';
    return _linhaBase(
      rotulo,
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: aprovado ? Colors.green.shade50 : Colors.red.shade50,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: aprovado ? Colors.green.shade400 : Colors.red.shade400,
          ),
        ),
        child: Text(
          texto,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            color: aprovado ? Colors.green.shade800 : Colors.red.shade800,
            fontWeight: FontWeight.bold,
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
          style: const TextStyle(fontSize: 12.5),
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