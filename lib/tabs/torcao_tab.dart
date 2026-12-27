import 'package:flutter/material.dart';
import '../state/projeto_controller.dart';
import '../utils/unidades.dart';

class TorcaoTab extends StatefulWidget {
  final ProjetoController controller;

  const TorcaoTab({
    super.key,
    required this.controller,
  });

  @override
  State<TorcaoTab> createState() => _TorcaoTabState();
}

class _TorcaoTabState extends State<TorcaoTab>
    with AutomaticKeepAliveClientMixin {
  late final TextEditingController _tsdCtrl;

  UnidadeMomento _unidTsd = UnidadeMomento.knm;
  UnidadeMomento _unidTrd2 = UnidadeMomento.knm;
  UnidadeComprimento _unidC1 = UnidadeComprimento.mm;
  UnidadeComprimento _unid2C1 = UnidadeComprimento.cm;
  UnidadeComprimento _unidHe = UnidadeComprimento.cm;
  UnidadeComprimento _unidAU = UnidadeComprimento.cm;
  UnidadeComprimento _unidUe = UnidadeComprimento.cm;
  UnidadeArea _unidAe = UnidadeArea.cm2;
  final Map<String, UnidadeArea> _unidArea = {};

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _tsdCtrl = TextEditingController(
      text: widget.controller.tsd.toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _tsdCtrl.dispose();
    super.dispose();
  }

  double _parse(TextEditingController c, double padrao) =>
      double.tryParse(c.text.replaceAll(',', '.')) ?? padrao;

  UnidadeArea _getUnidArea(String chave) =>
      _unidArea[chave] ?? UnidadeArea.cm2;

  void _sincronizarTsd() {
    widget.controller.atualizarTorcao(
      novoTsd: _unidTsd.converterParaKNm(_parse(_tsdCtrl, 0.0)),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final ctrl = widget.controller;
    final res = ctrl.torcao;
    final idxAtual = ctrl.indiceHe.clamp(0, res.opcoesHe.length - 1);

    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        _secao('Esforços solicitantes', [
          _linhaEntradaUnid<UnidadeMomento>(
            'Tsd =',
            _tsdCtrl,
            _unidTsd,
            UnidadeMomento.values,
            (u) => u.rotulo,
            (nova) {
              final valKNm = _unidTsd.converterParaKNm(_parse(_tsdCtrl, 0.0));
              setState(() {
                _unidTsd = nova!;
                _tsdCtrl.text =
                    _unidTsd.converterDeKNm(valKNm).toStringAsFixed(2);
              });
            },
          ),
        ]),
        _secao('Parede equivalente', [
          _linhaCalcUnid<UnidadeComprimento>(
            'c1 =',
            _unidC1.converterDeCm(res.c1Cm).toStringAsFixed(2),
            _unidC1,
            UnidadeComprimento.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidC1 = v!),
          ),
          _linhaCalcUnid<UnidadeComprimento>(
            '2c1 =',
            _unid2C1.converterDeCm(res.doisC1Cm).toStringAsFixed(2),
            _unid2C1,
            UnidadeComprimento.values,
            (u) => u.rotulo,
            (v) => setState(() => _unid2C1 = v!),
          ),
          _linhaDropdown<int>(
            'he =',
            idxAtual,
            List.generate(
              res.opcoesHe.length,
              (i) => DropdownMenuItem(
                value: i,
                child: Text(res.opcoesHe[i].rotulo),
              ),
            ),
            (v) => ctrl.atualizarTorcao(novoIndiceHe: v ?? 0),
          ),
          _linhaCalcUnid<UnidadeComprimento>(
            'he =',
            _unidHe.converterDeCm(res.heCm).toStringAsFixed(2),
            _unidHe,
            UnidadeComprimento.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidHe = v!),
          ),
          _linhaCalcUnid<UnidadeComprimento>(
            'A/u =',
            _unidAU.converterDeCm(res.aSobreUCm).toStringAsFixed(2),
            _unidAU,
            UnidadeComprimento.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidAU = v!),
          ),
          _linhaCalcUnid<UnidadeArea>(
            'Ae =',
            _unidAe.converterDeCm2(res.aeCm2).toStringAsFixed(2),
            _unidAe,
            UnidadeArea.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidAe = v!),
          ),
          _linhaCalcUnid<UnidadeComprimento>(
            'ue =',
            _unidUe.converterDeCm(res.ueCm).toStringAsFixed(2),
            _unidUe,
            UnidadeComprimento.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidUe = v!),
          ),
        ]),
        _secao('Verificações do concreto', [
          _linhaCalcUnid<UnidadeMomento>(
            'TRd2 =',
            _unidTrd2.converterDeKNm(res.trd2KNm).toStringAsFixed(2),
            _unidTrd2,
            UnidadeMomento.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidTrd2 = v!),
          ),
          _linhaCalculada(
            'Tsd / TRd2 =',
            '${res.tsdTrd2Percent.toStringAsFixed(2)} %',
          ),
          _linhaCalculada(
            'Vsd/VRd2 + Tsd/TRd2 =',
            '${res.somaInteracaoPercent.toStringAsFixed(2)} %',
          ),
          _linhaStatus('Condição da seção:', res.condicaoSecao),
        ]),
        _secao('Armaduras transversais de equilíbrio geral', [
          _linhaCalculada(
            'A90 (por ramo) =',
            '${res.a90PorRamo.toStringAsFixed(2)} (cm²)/m',
          ),
          _linhaCalculada(
            'A90.mín (por ramo) =',
            '${res.a90MinPorRamo.toStringAsFixed(2)} (cm²)/m',
          ),
          _linhaCalculada(
            'A90 + Asw (por ramo) =',
            '${res.a90MaisAswPorRamo.toStringAsFixed(2)} (cm²)/m',
          ),
        ]),
        _secao('Armaduras longitudinais de equilíbrio geral', [
          _linhaCalculada(
            'Asl =',
            '${res.asl.toStringAsFixed(2)} (cm²)/m',
          ),
          _linhaCalculada(
            'Asl.mín =',
            '${res.aslMin.toStringAsFixed(2)} (cm²)/m',
          ),
        ]),
        _secao('Distribuição horizontal', [
          _linhaArea('Asl =', 'aslH', res.aslHoriz, 2),
          _linhaArea('Asl.mín =', 'aslHMin', res.aslHorizMin, 2),
        ]),
        _secao('Distribuição vertical', [
          _linhaArea('Asl =', 'aslV', res.aslVert, 2),
          _linhaArea('Asl.mín =', 'aslVMin', res.aslVertMin, 2),
          _linhaArea('As Pele =', 'asPele', res.asPele, 2),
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
        onChanged: (_) => _sincronizarTsd(),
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

  Widget _linhaStatus(String rotulo, String texto) {
    final aprovado = texto.contains('Aprovada');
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