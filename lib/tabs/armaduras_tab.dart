import 'package:flutter/material.dart';
import '../services/materiais_service.dart';
import '../state/projeto_controller.dart';
import '../utils/unidades.dart';

class ArmadurasTab extends StatefulWidget {
  final ProjetoController controller;

  const ArmadurasTab({
    super.key,
    required this.controller,
  });

  @override
  State<ArmadurasTab> createState() => _ArmadurasTabState();
}

class _ArmadurasTabState extends State<ArmadurasTab>
    with AutomaticKeepAliveClientMixin {
  static const List<Bitola> _bitolasEstribo = [
    Bitola('5 mm', 5.0),
    Bitola('6,3 mm', 6.3),
    Bitola('8 mm', 8.0),
    Bitola('10 mm', 10.0),
    Bitola('12,5 mm', 12.5),
    Bitola('16 mm', 16.0),
    Bitola('20 mm', 20.0),
    Bitola('25 mm', 25.0),
    Bitola('32 mm', 32.0),
  ];

  late final TextEditingController _numRamosCtrl;
  late final TextEditingController _espacamentoCtrl;
  late final TextEditingController _qtdPeleCtrl;

  UnidadeComprimento _unidEsp = UnidadeComprimento.cm;
  UnidadeComprimento _unidEspMax = UnidadeComprimento.cm;
  UnidadeComprimento _unidYcg = UnidadeComprimento.cm;
  UnidadeComprimento _unidD1 = UnidadeComprimento.cm;
  UnidadeComprimento _unidD2 = UnidadeComprimento.cm;
  final Map<String, UnidadeArea> _unidArea = {};

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final ctrl = widget.controller;
    _numRamosCtrl = TextEditingController(text: '${ctrl.numRamos}');
    _espacamentoCtrl = TextEditingController(
      text: ctrl.espacamentoCm.toStringAsFixed(2),
    );
    _qtdPeleCtrl = TextEditingController(text: '${ctrl.qtdPele}');
  }

  @override
  void dispose() {
    _numRamosCtrl.dispose();
    _espacamentoCtrl.dispose();
    _qtdPeleCtrl.dispose();
    super.dispose();
  }

  double _parse(TextEditingController c, double padrao) =>
      double.tryParse(c.text.replaceAll(',', '.')) ?? padrao;

  int _parseInt(TextEditingController c, int padrao) =>
      int.tryParse(c.text.trim()) ?? padrao;

  UnidadeArea _getUnidArea(String chave) =>
      _unidArea[chave] ?? UnidadeArea.cm2;

  void _sincronizarArmaduras() {
    widget.controller.atualizarArmaduras(
      novoNumRamos: _parseInt(_numRamosCtrl, 4),
      novoEspacamentoCm:
          _unidEsp.converterParaCm(_parse(_espacamentoCtrl, 15.0)),
      novoQtdPele: _parseInt(_qtdPeleCtrl, 3),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final ctrl = widget.controller;
    final res = ctrl.armaduras;
    final double sMaxCm = ctrl.cortante.sMax;

    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        _secao('Armadura transversal', [
          _linhaDropdown<double>(
            'φt =',
            ctrl.phiTMm,
            _bitolasEstribo
                .map(
                  (b) => DropdownMenuItem<double>(
                    value: b.diametroMm,
                    child: Text(b.rotulo),
                  ),
                )
                .toList(),
            (v) => ctrl.atualizarArmaduras(novoPhiTMm: v ?? 10.0),
          ),
          _linhaDigitavel('Número de ramos:', _numRamosCtrl, inteiro: true),
          _linhaEntradaUnid<UnidadeComprimento>(
            'Espaçamento:',
            _espacamentoCtrl,
            _unidEsp,
            UnidadeComprimento.values,
            (u) => u.rotulo,
            (nova) {
              final valCm =
                  _unidEsp.converterParaCm(_parse(_espacamentoCtrl, 15.0));
              setState(() {
                _unidEsp = nova!;
                _espacamentoCtrl.text =
                    _unidEsp.converterDeCm(valCm).toStringAsFixed(2);
              });
            },
          ),
          _linhaCalcUnid<UnidadeComprimento>(
            'Espaçamento máximo:',
            _unidEspMax.converterDeCm(sMaxCm).toStringAsFixed(0),
            _unidEspMax,
            UnidadeComprimento.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidEspMax = v!),
          ),
          _linhaCalculada(
            'Asw =',
            '${res.asdTCm2PorM.toStringAsFixed(2)} (cm²)/m',
          ),
          _linhaCalculada(
            'Asw Necessário:',
            '${res.aswNecCm2PorM.toStringAsFixed(2)} (cm²)/m',
          ),
          _linhaCalculada(
            'A90 =',
            '${res.asRamoCm2PorM.toStringAsFixed(2)} (cm²)/m',
          ),
          _linhaCalculada(
            'A90 necessário:',
            '${res.a90NecCm2PorM.toStringAsFixed(2)} (cm²)/m',
          ),
          _linhaStatus('Verificação:', res.verifTransversal),
        ]),
        _secao('Armadura longitudinal tracionada', [
          _linhaCalculada('Posição:', res.posTracionada),
          _linhaCalcUnid<UnidadeComprimento>(
            'ycg =',
            _unidYcg.converterDeCm(res.ycgCm).toStringAsFixed(2),
            _unidYcg,
            UnidadeComprimento.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidYcg = v!),
          ),
          _linhaCalcUnid<UnidadeComprimento>(
            'd1 =',
            _unidD1.converterDeCm(res.d1Cm).toStringAsFixed(2),
            _unidD1,
            UnidadeComprimento.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidD1 = v!),
          ),
          _linhaArea('As1 =', 'as1', res.as1EfetivoCm2, 2),
          _linhaArea('As necessário:', 'as1Nec', res.as1NecCm2, 2),
          _linhaCalculada(
            'As Calc. / As Efet. =',
            '${res.razaoAsCalcEfetPercent.toStringAsFixed(2)} %',
          ),
          _linhaStatus('Verificação:', res.verifTracionada),
        ]),
        _secao('Armadura longitudinal comprimida', [
          _linhaCalculada('Posição:', res.posComprimida),
          _linhaCalcUnid<UnidadeComprimento>(
            'd2 =',
            _unidD2.converterDeCm(res.d2Cm).toStringAsFixed(2),
            _unidD2,
            UnidadeComprimento.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidD2 = v!),
          ),
          _linhaArea('As2 =', 'as2', res.as2EfetivoCm2, 2),
          _linhaArea('As necessário:', 'as2Nec', res.as2NecCm2, 2),
          _linhaStatus('Verificação:', res.verifComprimida),
        ]),
        _secao('Armadura lateral', [
          _linhaDropdown<double>(
            'Bitola:',
            ctrl.phiPeleMm,
            _bitolasEstribo
                .map(
                  (b) => DropdownMenuItem<double>(
                    value: b.diametroMm,
                    child: Text(b.rotulo),
                  ),
                )
                .toList(),
            (v) => ctrl.atualizarArmaduras(novoPhiPeleMm: v ?? 5.0),
          ),
          _linhaDigitavel('Número de barras:', _qtdPeleCtrl, inteiro: true),
          _linhaArea('As =', 'asLat', res.asLateralCm2, 2),
          _linhaArea('Asl necessário:', 'aslNec', res.aslNecCm2, 2),
          _linhaArea('As pele necessário:', 'asPeleNec', res.asPeleNecCm2, 2),
          _linhaStatus('Verificação:', res.verifLateral),
        ]),
      ],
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

  Widget _linhaDigitavel(
    String rotulo,
    TextEditingController ctrl, {
    bool inteiro = false,
  }) {
    return _linhaBase(
      rotulo,
      TextField(
        controller: ctrl,
        keyboardType: inteiro
            ? TextInputType.number
            : const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          border: OutlineInputBorder(),
        ),
        onChanged: (_) => _sincronizarArmaduras(),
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
        onChanged: (_) => _sincronizarArmaduras(),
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
    final bool aprovado = texto == 'Aprovada';
    final bool alerta = texto.contains('Verificar');
    final Color corFundo = aprovado
        ? Colors.green.shade50
        : (alerta ? Colors.orange.shade50 : Colors.red.shade50);
    final Color corBorda = aprovado
        ? Colors.green.shade400
        : (alerta ? Colors.orange.shade400 : Colors.red.shade400);
    final Color corTexto = aprovado
        ? Colors.green.shade800
        : (alerta ? Colors.orange.shade900 : Colors.red.shade800);

    return _linhaBase(
      rotulo,
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: corFundo,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: corBorda),
        ),
        child: Text(
          texto,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
            color: corTexto,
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