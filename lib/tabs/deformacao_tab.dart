import 'package:flutter/material.dart';
import '../state/projeto_controller.dart';
import '../utils/unidades.dart';

class DeformacaoTab extends StatefulWidget {
  final ProjetoController controller;

  const DeformacaoTab({
    super.key,
    required this.controller,
  });

  @override
  State<DeformacaoTab> createState() => _DeformacaoTabState();
}

class _DeformacaoTabState extends State<DeformacaoTab>
    with AutomaticKeepAliveClientMixin {
  late final TextEditingController _mskCtrl;
  late final TextEditingController _lCtrl;
  late final TextEditingController _limiteCtrl;
  late final TextEditingController _flechaElastCtrl;
  late final TextEditingController _tFinalCtrl;
  late final TextEditingController _tInicialCtrl;

  UnidadeMomento _unidMsk = UnidadeMomento.knm;
  UnidadeMomento _unidMr = UnidadeMomento.knm;
  UnidadeComprimento _unidL = UnidadeComprimento.cm;
  UnidadeComprimento _unidDEmUso = UnidadeComprimento.cm;
  UnidadeComprimento _unidFlechaElast = UnidadeComprimento.cm;
  UnidadeComprimento _unidX = UnidadeComprimento.cm;
  UnidadeInercia _unidI = UnidadeInercia.cm4;
  UnidadeInercia _unidIeq = UnidadeInercia.cm4;
  UnidadeArea _unidAsLinha = UnidadeArea.cm2;
  UnidadeComprimento _unidFlechaImed = UnidadeComprimento.cm;
  UnidadeComprimento _unidFlechaDif = UnidadeComprimento.cm;
  UnidadeComprimento _unidFlechaAdm = UnidadeComprimento.cm;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final ctrl = widget.controller;
    _mskCtrl = TextEditingController(text: ctrl.mskDef.toStringAsFixed(2));
    _lCtrl = TextEditingController(text: ctrl.vaoCm.toStringAsFixed(1));
    _limiteCtrl = TextEditingController(text: ctrl.limiteFlecha.toStringAsFixed(2));
    _flechaElastCtrl =
        TextEditingController(text: ctrl.flechaElastCm.toStringAsFixed(2));
    _tFinalCtrl = TextEditingController(text: ctrl.tFinalMeses.toStringAsFixed(2));
    _tInicialCtrl =
        TextEditingController(text: ctrl.tInicialMeses.toStringAsFixed(2));
  }

  @override
  void dispose() {
    _mskCtrl.dispose();
    _lCtrl.dispose();
    _limiteCtrl.dispose();
    _flechaElastCtrl.dispose();
    _tFinalCtrl.dispose();
    _tInicialCtrl.dispose();
    super.dispose();
  }

  double _parse(TextEditingController c, double padrao) =>
      double.tryParse(c.text.replaceAll(',', '.')) ?? padrao;

  void _sincronizar() {
    widget.controller.atualizarDeformacao(
      novoMskDef: _unidMsk.converterParaKNm(_parse(_mskCtrl, 0.0)),
      novoVaoCm: _unidL.converterParaCm(_parse(_lCtrl, 0.0)),
      novoLimiteFlecha: _parse(_limiteCtrl, 250.0),
      novaFlechaElastCm:
          _unidFlechaElast.converterParaCm(_parse(_flechaElastCtrl, 0.0)),
      novoTFinalMeses: _parse(_tFinalCtrl, 70.0),
      novoTInicialMeses: _parse(_tInicialCtrl, 1.0),
    );
  }

  String _formatarInerciaCientifica(double valor) {
    if (valor.abs() >= 1e6) {
      return valor.toStringAsExponential(4).toUpperCase().replaceAll('+', '');
    }
    return valor.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final ctrl = widget.controller;

    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final res = ctrl.deformacao;
        final double dAtivoCm =
            ctrl.usarDEfetivoDeformacao ? ctrl.dEfetivo : ctrl.d;

        return ListView(
          padding: const EdgeInsets.all(10),
          children: [
            _secao('Esforços solicitantes', [
              _linhaEntradaUnid<UnidadeMomento>(
                'Msk =',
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
            _secao('Vão', [
              _linhaEntradaUnid<UnidadeComprimento>(
                'L =',
                _lCtrl,
                _unidL,
                UnidadeComprimento.values,
                (u) => u.rotulo,
                (nova) {
                  final valCm = _unidL.converterParaCm(_parse(_lCtrl, 0.0));
                  setState(() {
                    _unidL = nova!;
                    _lCtrl.text =
                        _unidL.converterDeCm(valCm).toStringAsFixed(2);
                  });
                },
              ),
              _linhaEntrada('Limite (L/???) =', _limiteCtrl),
              _linhaEntradaUnid<UnidadeComprimento>(
                'Flecha elástica:',
                _flechaElastCtrl,
                _unidFlechaElast,
                UnidadeComprimento.values,
                (u) => u.rotulo,
                (nova) {
                  final valCm = _unidFlechaElast
                      .converterParaCm(_parse(_flechaElastCtrl, 0.0));
                  setState(() {
                    _unidFlechaElast = nova!;
                    _flechaElastCtrl.text = _unidFlechaElast
                        .converterDeCm(valCm)
                        .toStringAsFixed(2);
                  });
                },
              ),
            ]),
            _secao('Condição da seção', [
              _linhaCalculada('α =', res.alphaMr.toStringAsFixed(1)),
              _linhaCalcUnid<UnidadeMomento>(
                'Mr =',
                _unidMr.converterDeKNm(res.mrKNm).toStringAsFixed(1),
                _unidMr,
                UnidadeMomento.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidMr = v!),
              ),
              _linhaCalculada('Estado da seção:', res.estadoSecao),
            ]),
            _secao('Propriedades da seção', [
              _linhaDropdown<bool>(
                'Altura útil (d):',
                ctrl.usarDEfetivoDeformacao,
                const [
                  DropdownMenuItem(value: false, child: Text('d da seção')),
                  DropdownMenuItem(value: true, child: Text('d efetivo')),
                ],
                (v) => ctrl.atualizarDeformacao(novoUsarDEfetivo: v ?? true),
              ),
              _linhaCalcUnid<UnidadeComprimento>(
                'd em uso =',
                _unidDEmUso.converterDeCm(dAtivoCm).toStringAsFixed(2),
                _unidDEmUso,
                UnidadeComprimento.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidDEmUso = v!),
              ),
              _linhaCalculada('αe =', res.alphaE.toStringAsFixed(2)),
              _linhaCalcUnid<UnidadeComprimento>(
                'x =',
                _unidX.converterDeCm(res.x2Cm).toStringAsFixed(2),
                _unidX,
                UnidadeComprimento.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidX = v!),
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
              _linhaDropdown<String>(
                'Análise como:',
                ctrl.analiseDeformacao,
                const [
                  DropdownMenuItem(value: 'Peça', child: Text('Peça')),
                  DropdownMenuItem(value: 'Seção', child: Text('Seção')),
                ],
                (v) => ctrl.atualizarDeformacao(novoAnaliseComo: v ?? 'Peça'),
              ),
              _linhaCalcUnid<UnidadeInercia>(
                'Ieq =',
                _formatarInerciaCientifica(
                    _unidIeq.converterDeCm4(res.ieqCm4)),
                _unidIeq,
                UnidadeInercia.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidIeq = v!),
              ),
              _linhaCalculada('Ieq / I0 =', res.ieqSobreI0.toStringAsFixed(2)),
            ]),
            _secao('Coeficientes para flecha diferida', [
              _linhaEntrada('Tempo final (meses):', _tFinalCtrl),
              _linhaEntrada('Tempo inicial (Meses):', _tInicialCtrl),
              _linhaCalcUnid<UnidadeArea>(
                "As' =",
                _unidAsLinha
                    .converterDeCm2(ctrl.asComprimidaCm2)
                    .toStringAsFixed(2),
                _unidAsLinha,
                UnidadeArea.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidAsLinha = v!),
              ),
              _linhaCalculada(
                "ρ' =",
                res.rhoLinhaPercent.toStringAsFixed(2),
                unidadeTexto: '%',
              ),
              _linhaCalculada('Δξ =', res.deltaXi.toStringAsFixed(2)),
              _linhaCalculada('αf =', res.alphaF.toStringAsFixed(2)),
            ]),
            _secao('Flechas', [
              _linhaCalcUnid<UnidadeComprimento>(
                'Flecha Imediata:',
                _unidFlechaImed
                    .converterDeCm(res.flechaImediataCm)
                    .toStringAsFixed(2),
                _unidFlechaImed,
                UnidadeComprimento.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidFlechaImed = v!),
              ),
              _linhaCalcUnid<UnidadeComprimento>(
                'Flecha Diferida:',
                _unidFlechaDif
                    .converterDeCm(res.flechaDiferidaCm)
                    .toStringAsFixed(2),
                _unidFlechaDif,
                UnidadeComprimento.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidFlechaDif = v!),
              ),
              _linhaCalcUnid<UnidadeComprimento>(
                'Flecha Admissível:',
                _unidFlechaAdm
                    .converterDeCm(res.flechaAdmissivelCm)
                    .toStringAsFixed(2),
                _unidFlechaAdm,
                UnidadeComprimento.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidFlechaAdm = v!),
              ),
              _linhaStatus('Verificação:', res.verificacao),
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
    final aprovado = texto == 'Aprovada';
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