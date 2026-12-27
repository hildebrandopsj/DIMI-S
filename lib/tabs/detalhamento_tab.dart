import 'package:flutter/material.dart';
import '../services/detalhamento_service.dart';
import '../services/materiais_service.dart';
import '../state/projeto_controller.dart';
import '../utils/unidades.dart';

class DetalhamentoTab extends StatefulWidget {
  final ProjetoController controller;

  const DetalhamentoTab({
    super.key,
    required this.controller,
  });

  @override
  State<DetalhamentoTab> createState() => _DetalhamentoTabState();
}

class _DetalhamentoTabState extends State<DetalhamentoTab>
    with AutomaticKeepAliveClientMixin {
  static const List<Bitola> _bitolas = [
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

  late final TextEditingController _pressaoCtrl;
  late final TextEditingController _betaCtrl;

  UnidadeTensao _unidPressao = UnidadeTensao.mpa;
  UnidadeTensao _unidFbd = UnidadeTensao.mpa;
  UnidadeComprimento _unidLb = UnidadeComprimento.cm;
  UnidadeComprimento _unidLbNec = UnidadeComprimento.cm;
  UnidadeComprimento _unidLbMin = UnidadeComprimento.cm;
  UnidadeComprimento _unidRPhi = UnidadeComprimento.cm;
  UnidadeComprimento _unidRaio = UnidadeComprimento.cm;
  UnidadeComprimento _unidGancho = UnidadeComprimento.cm;
  UnidadeComprimento _unidDesconto = UnidadeComprimento.cm;
  UnidadeComprimento _unidL0t = UnidadeComprimento.cm;
  UnidadeComprimento _unidL0c = UnidadeComprimento.cm;
  UnidadeComprimento _unidL0tMin = UnidadeComprimento.cm;
  UnidadeComprimento _unidL0cMin = UnidadeComprimento.cm;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final ctrl = widget.controller;
    _pressaoCtrl = TextEditingController(
      text: ctrl.pressaoTransversalMPa.toStringAsFixed(2),
    );
    _betaCtrl = TextEditingController(
      text: ctrl.betaAncoragem.toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _pressaoCtrl.dispose();
    _betaCtrl.dispose();
    super.dispose();
  }

  double _parse(TextEditingController c, double padrao) =>
      double.tryParse(c.text.replaceAll(',', '.')) ?? padrao;

  void _sincronizar() {
    widget.controller.atualizarDetalhamento(
      novaPressaoTransversalMPa:
          _unidPressao.converterParaMPa(_parse(_pressaoCtrl, 0.0)),
      novoBetaAncoragem: _parse(_betaCtrl, 1.0),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final ctrl = widget.controller;
    final res = ctrl.detalhamento;

    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        _secao('Comprimento de ancoragem', [
          _linhaDropdown<double>(
            'Diâmetro:',
            ctrl.phiAncoMm,
            _bitolas
                .map(
                  (b) => DropdownMenuItem<double>(
                    value: b.diametroMm,
                    child: Text(b.rotulo),
                  ),
                )
                .toList(),
            (v) => ctrl.atualizarDetalhamento(novoPhiAncoMm: v ?? 5.0),
          ),
          _linhaDropdown<String>(
            'Tipo de ancoragem:',
            ctrl.tipoAncoragem,
            DetalhamentoService.opcoesTipoAncoragem
                .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                .toList(),
            (v) => ctrl.atualizarDetalhamento(novoTipoAncoragem: v ?? 'Reta'),
          ),
          _linhaDropdown<String>(
            'Condições de concretagem:',
            ctrl.condicaoConcretagem,
            DetalhamentoService.opcoesCondicoesConcretagem
                .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                .toList(),
            (v) => ctrl.atualizarDetalhamento(
              novaCondicaoConcretagem: v ?? 'Boa aderência',
            ),
          ),
          _linhaEntradaUnid<UnidadeTensao>(
            'Pressão transversal (p):',
            _pressaoCtrl,
            _unidPressao,
            UnidadeTensao.values,
            (u) => u.rotulo,
            (nova) {
              if (nova == null) return;
              final valMPa =
                  _unidPressao.converterParaMPa(_parse(_pressaoCtrl, 0.0));
              setState(() {
                _unidPressao = nova;
                _pressaoCtrl.text =
                    _unidPressao.converterDeMPa(valMPa).toStringAsFixed(2);
              });
              _sincronizar();
            },
          ),
          _linhaEntrada('As Calculado / As Efetivo =', _betaCtrl),
          _linhaCalculada('α =', _formatarNum(res.alpha)),
          _linhaCalculada('α5 =', _formatarNum(res.alpha5)),
          _linhaCalcUnid<UnidadeTensao>(
            'fbd =',
            _unidFbd.converterDeMPa(res.fbdMPa).toStringAsFixed(2),
            _unidFbd,
            UnidadeTensao.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidFbd = v!),
          ),
          _linhaCalcUnid<UnidadeComprimento>(
            'Lb =',
            _unidLb.converterDeCm(res.lbCm).toStringAsFixed(2),
            _unidLb,
            UnidadeComprimento.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidLb = v!),
          ),
          _linhaCalcUnid<UnidadeComprimento>(
            'Lb.nec =',
            _unidLbNec.converterDeCm(res.lbNecCm).toStringAsFixed(2),
            _unidLbNec,
            UnidadeComprimento.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidLbNec = v!),
          ),
          _linhaCalcUnid<UnidadeComprimento>(
            'Lb.mín =',
            _unidLbMin.converterDeCm(res.lbMinCm).toStringAsFixed(2),
            _unidLbMin,
            UnidadeComprimento.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidLbMin = v!),
          ),
          _linhaCalcUnid<UnidadeComprimento>(
            'r+5,5 φ =',
            _unidRPhi.converterDeCm(res.rMais55PhiCm).toStringAsFixed(2),
            _unidRPhi,
            UnidadeComprimento.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidRPhi = v!),
          ),
        ]),
        _secao('Ganchos', [
          _linhaCalcUnid<UnidadeComprimento>(
            'Raio de dobramento:',
            _unidRaio.converterDeCm(res.raioDobramentoCm).toStringAsFixed(2),
            _unidRaio,
            UnidadeComprimento.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidRaio = v!),
          ),
          _linhaCalcUnid<UnidadeComprimento>(
            'Gancho 90° =',
            _unidGancho.converterDeCm(res.gancho90Cm).toStringAsFixed(2),
            _unidGancho,
            UnidadeComprimento.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidGancho = v!),
          ),
          _linhaCalcUnid<UnidadeComprimento>(
            'Desconto de dobra (90°) =',
            _unidDesconto
                .converterDeCm(res.descontoDobra90Cm)
                .toStringAsFixed(2),
            _unidDesconto,
            UnidadeComprimento.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidDesconto = v!),
          ),
        ]),
        _secao('Traspasse', [
          _linhaDropdown<String>(
            'Porcentagem de barras emendadas:',
            ctrl.porcentagemEmendadas,
            DetalhamentoService.opcoesPorcentagemEmendadas
                .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                .toList(),
            (v) => ctrl.atualizarDetalhamento(
              novaPorcentagemEmendadas: v ?? '≤ 20',
            ),
          ),
          _linhaCalculada('α.0.t =', res.alpha0t.toStringAsFixed(1)),
          _linhaCalcUnid<UnidadeComprimento>(
            'L0.t - barras tracionadas =',
            _unidL0t.converterDeCm(res.l0tCm).toStringAsFixed(2),
            _unidL0t,
            UnidadeComprimento.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidL0t = v!),
          ),
          _linhaCalcUnid<UnidadeComprimento>(
            'L0.c - barras comprimidas =',
            _unidL0c.converterDeCm(res.l0cCm).toStringAsFixed(2),
            _unidL0c,
            UnidadeComprimento.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidL0c = v!),
          ),
          _linhaCalcUnid<UnidadeComprimento>(
            'L0.t mín =',
            _unidL0tMin.converterDeCm(res.l0tMinCm).toStringAsFixed(2),
            _unidL0tMin,
            UnidadeComprimento.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidL0tMin = v!),
          ),
          _linhaCalcUnid<UnidadeComprimento>(
            'L0.c mín =',
            _unidL0cMin.converterDeCm(res.l0cMinCm).toStringAsFixed(2),
            _unidL0cMin,
            UnidadeComprimento.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidL0cMin = v!),
          ),
        ]),
      ],
    );
  }

  String _formatarNum(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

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
            ? (constraints.maxWidth * 0.36).clamp(92.0, 132.0)
            : 155.0;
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
        key: ValueKey(unidadeAtual),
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
          style: const TextStyle(fontSize: 12.5),
          overflow: TextOverflow.ellipsis,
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
        key: ValueKey(unidadeAtual),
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