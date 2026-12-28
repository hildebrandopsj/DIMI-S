import 'package:flutter/material.dart';
import '../services/flexao_service.dart';
import '../state/projeto_controller.dart';
import '../utils/unidades.dart';

class FlexaoTab extends StatefulWidget {
  final ProjetoController controller;

  const FlexaoTab({
    super.key,
    required this.controller,
  });

  @override
  State<FlexaoTab> createState() => _FlexaoTabState();
}

class _FlexaoTabState extends State<FlexaoTab>
    with AutomaticKeepAliveClientMixin {
  late final TextEditingController _deltaCtrl;
  late final TextEditingController _nsdCtrl;
  late final TextEditingController _msdCtrl;

  UnidadeForca _unidNsd = UnidadeForca.kn;
  UnidadeMomento _unidMsd = UnidadeMomento.knm;
  UnidadeMomento _unidMsdMin = UnidadeMomento.knm;
  UnidadeComprimento _unidX = UnidadeComprimento.cm;
  final Map<String, UnidadeArea> _unidArea = {};

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final ctrl = widget.controller;
    _deltaCtrl = TextEditingController(text: ctrl.delta.toStringAsFixed(2));
    _nsdCtrl = TextEditingController(text: ctrl.nsd.toString());
    _msdCtrl = TextEditingController(text: ctrl.msd.toString());
  }

  @override
  void dispose() {
    _deltaCtrl.dispose();
    _nsdCtrl.dispose();
    _msdCtrl.dispose();
    super.dispose();
  }

  double _parse(TextEditingController c, double padrao) =>
      double.tryParse(c.text.replaceAll(',', '.')) ?? padrao;

  UnidadeArea _getUnidArea(String chave) =>
      _unidArea[chave] ?? UnidadeArea.cm2;

  void _sincronizarFlexao() {
    widget.controller.atualizarFlexao(
      novoDelta: _parse(_deltaCtrl, 1.0),
      novoNsd: _unidNsd.converterParaKN(_parse(_nsdCtrl, 0.0)),
      novoMsd: _unidMsd.converterParaKNm(_parse(_msdCtrl, 0.0)),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final ctrl = widget.controller;

    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final res = ctrl.flexao;
        final betaD = ctrl.d > 0 ? res.xCm / ctrl.d : 0.0;
        final asTotalEfetivo = res.as1Efetivo + res.as2Efetivo;

        return ListView(
          padding: const EdgeInsets.all(10),
          children: [
            if (res.alertaAsMax) _alertaAsMaxBanner(res, asTotalEfetivo),
            _secao('Esforços solicitantes', [
              _linhaDigitavel('Redistribuição (δ) =', _deltaCtrl),
              _linhaEntradaUnid<UnidadeForca>(
                'Nsd (+ Compr.) =',
                _nsdCtrl,
                _unidNsd,
                UnidadeForca.values,
                (u) => u.rotulo,
                (nova) {
                  final valKN =
                      _unidNsd.converterParaKN(_parse(_nsdCtrl, 0.0));
                  setState(() {
                    _unidNsd = nova!;
                    _nsdCtrl.text =
                        _unidNsd.converterDeKN(valKN).toStringAsFixed(2);
                  });
                },
              ),
              _linhaEntradaUnid<UnidadeMomento>(
                'Msd =',
                _msdCtrl,
                _unidMsd,
                UnidadeMomento.values,
                (u) => u.rotulo,
                (nova) {
                  final valKNm =
                      _unidMsd.converterParaKNm(_parse(_msdCtrl, 0.0));
                  setState(() {
                    _unidMsd = nova!;
                    _msdCtrl.text =
                        _unidMsd.converterDeKNm(valKNm).toStringAsFixed(2);
                  });
                },
              ),
              _linhaCalcUnid<UnidadeMomento>(
                'Msd.min =',
                _unidMsdMin.converterDeKNm(res.msdMinKNm).toStringAsFixed(2),
                _unidMsdMin,
                UnidadeMomento.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidMsdMin = v!),
              ),
              _linhaDropdown<bool>(
                'Arm. mín. de pilar?',
                ctrl.considerarArmMinPilar,
                const [
                  DropdownMenuItem(value: false, child: Text('Não')),
                  DropdownMenuItem(value: true, child: Text('Sim')),
                ],
                (v) => ctrl.atualizarFlexao(
                  novoConsiderarArmMinPilar: v ?? false,
                ),
              ),
            ]),
            _secao('Determinação da linha neutra', [
              _linhaCalculada('Dimensionamento:', res.sc),
              _linhaCalcUnid<UnidadeComprimento>(
                'x =',
                _unidX.converterDeCm(res.xCm).toStringAsFixed(2),
                _unidX,
                UnidadeComprimento.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidX = v!),
              ),
              _linhaCalculada('β (x/d) =', betaD.toStringAsFixed(3)),
              _linhaCalculada('βx (x/h) =', res.betaX.toStringAsFixed(3)),
              _linhaCalculada('β 2/3 =', res.beta23D.toStringAsFixed(3)),
              _linhaCalculada('β 3/4 =', res.beta34D.toStringAsFixed(3)),
              _linhaCalculada('β lim =', res.betaLimD.toStringAsFixed(3)),
              _linhaCalculada('Domínio:', res.dominio),
              _linhaCalculada('Zona:', res.zona),
              _linhaCalculada('Verificação:', res.verificacao),
            ]),
            _secao('Armaduras de equilíbrio geral', [
              _linhaCalculada('Tipo de Armação:', res.tipoArmacao),
              _linhaArea('As2 (sup.) =', 'as2', res.as2, 2),
              _linhaArea('As1 (inf.) =', 'as1', res.as1, 2),
              const Divider(height: 12),
              _linhaArea('As2 efetivo =', 'as2Efetivo', res.as2Efetivo, 2),
              _linhaArea('As1 efetivo =', 'as1Efetivo', res.as1Efetivo, 2),
            ]),
            _secao('Armaduras Limites', [
              _linhaArea('As.min =', 'asMin', res.asMin, 2),
              _linhaArea('As.min.ρ =', 'asMinRho', res.asMinRho, 2),
              _linhaArea('As max =', 'asMax', res.asMax, 0),
              _linhaArea('As total adot. =', 'asTotalEfetivo', asTotalEfetivo, 2),
            ]),
            _secao('Armaduras auxiliares', [
              _linhaArea('As.pele =', 'asPele', res.asPele, 1),
            ]),
          ],
        );
      },
    );
  }

  Widget _alertaAsMaxBanner(ResultadosFlexao res, double asTotalEfetivo) {
    final unid = _getUnidArea('asMax');
    final totalFmt = unid.converterDeCm2(asTotalEfetivo).toStringAsFixed(2);
    final maxFmt = unid.converterDeCm2(res.asMax).toStringAsFixed(2);

    return Card(
      color: Colors.amber.shade50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: Colors.amber.shade800),
      ),
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.amber.shade900),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Armadura máxima (As,max) excedida: As1 efetivo + As2 efetivo = '
                '$totalFmt ${unid.rotulo} > $maxFmt ${unid.rotulo}. '
                'Revise a seção ou o detalhamento (valores não truncados).',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.amber.shade900,
                ),
              ),
            ),
          ],
        ),
      ),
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
        onChanged: (_) => _sincronizarFlexao(),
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
        onChanged: (_) => _sincronizarFlexao(),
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