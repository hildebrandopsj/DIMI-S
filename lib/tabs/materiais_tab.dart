import 'package:flutter/material.dart';
import '../services/materiais_service.dart';
import '../state/projeto_controller.dart';
import '../utils/unidades.dart';

class MateriaisTab extends StatefulWidget {
  final ProjetoController controller;

  const MateriaisTab({
    super.key,
    required this.controller,
  });

  @override
  State<MateriaisTab> createState() => _MateriaisTabState();
}

class _MateriaisTabState extends State<MateriaisTab>
    with AutomaticKeepAliveClientMixin {
  late final TextEditingController _gammaSController;
  late final TextEditingController _gammaCController;

  // Unidade selecionada para cada grandeza (pode ser individual por linha)
  final Map<String, UnidadeTensao> _unidTensao = {};
  final Map<String, UnidadeDeformacao> _unidDef = {};
  UnidadeTaxa _unidRho = UnidadeTaxa.porCento;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _gammaSController = TextEditingController(
      text: widget.controller.gammaS.toString(),
    );
    _gammaCController = TextEditingController(
      text: widget.controller.gammaC.toString(),
    );
  }

  @override
  void dispose() {
    _gammaSController.dispose();
    _gammaCController.dispose();
    super.dispose();
  }

  UnidadeTensao _getUnidTensao(String chave) =>
      _unidTensao[chave] ?? UnidadeTensao.mpa;

  UnidadeDeformacao _getUnidDef(String chave) =>
      _unidDef[chave] ?? UnidadeDeformacao.porMil;

  double _parse(TextEditingController c, double padrao) =>
      double.tryParse(c.text.replaceAll(',', '.')) ?? padrao;

  String _fmt(double v, int casas) => v.toStringAsFixed(casas);

  void _abrirTabelaCaa() {
    const linhas = [
      ('I-Fraca', 'Rural / Submersa', 'C20', 20),
      ('II-Moderada', 'Urbana', 'C25', 25),
      ('III-Forte', 'Marinha / Industrial', 'C30', 30),
      ('IV-Muito Forte', 'Industrial / Respingos de Maré', 'C40', 40),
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
            'Classe de Agressividade Ambiental (CAA)',
            style: TextStyle(color: Colors.black87, fontSize: 15),
          ),
          content: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 560,
              maxHeight: size.height * 0.72,
            ),
            child: SizedBox(
              width: size.width,
              child: SingleChildScrollView(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columnSpacing: mobile ? 14 : 22,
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
                      DataColumn(label: Text('fck min (CA)')),
                    ],
                    rows: linhas.map((row) {
                      final (caa, classe, ca, fckCa) = row;
                      return DataRow(
                        cells: [
                          DataCell(Text(caa)),
                          DataCell(Text(classe)),
                          DataCell(Text(ca)),
                        ],
                        onSelectChanged: (_) {
                          if (MateriaisService.opcoesFck.contains(fckCa)) {
                            widget.controller.atualizarMateriais(novoFck: fckCa);
                          }
                          Navigator.of(ctx).pop();
                        },
                      );
                    }).toList(),
                  ),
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
    final res = ctrl.materiais;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: _abrirTabelaCaa,
              icon: const Icon(Icons.table_chart_outlined),
              label: const Text('Tabela CAA (fck mín.)'),
            ),
          ),
        ),
        _secao('Coeficientes de ponderação', [
          _linhaDigitavel(
            'γs =',
            _gammaSController,
            (_) => ctrl.atualizarMateriais(
              novoGammaS: _parse(_gammaSController, 1.15),
            ),
          ),
          _linhaDigitavel(
            'γc =',
            _gammaCController,
            (_) => ctrl.atualizarMateriais(
              novoGammaC: _parse(_gammaCController, 1.4),
            ),
          ),
        ]),
        _secao('Propriedades do Concreto', [
          _linhaDropdown<int>(
            'fck =',
            ctrl.fck,
            MateriaisService.opcoesFck
                .map((v) => DropdownMenuItem(value: v, child: Text('$v')))
                .toList(),
            (v) => ctrl.atualizarMateriais(novoFck: v),
          ),
          _linhaTensao('fcd =', 'fcd', res.fcd, 2),
          _linhaCalculada('αv2 =', _fmt(res.alphaV2, 2)),
          _linhaTensao('fcd1 =', 'fcd1', res.fcd1, 2),
          _linhaTensao('fcd2 =', 'fcd2', res.fcd2, 2),
          _linhaTensao('fcd3 =', 'fcd3', res.fcd3, 2),
          _linhaTensao('fctm =', 'fctm', res.fctm, 2),
          _linhaTensao('fctk,inf =', 'fctk_inf', res.fctkInf, 2),
          _linhaTensao('fctk,sup =', 'fctk_sup', res.fctkSup, 2),
          _linhaTensao('fctd =', 'fctd', res.fctd, 2),
          _linhaDropdown<TipoAgregado>(
            'αe =',
            ctrl.agregado,
            TipoAgregado.values
                .map((a) => DropdownMenuItem(value: a, child: Text(a.rotulo)))
                .toList(),
            (v) => ctrl.atualizarMateriais(novoAgregado: v),
          ),
          _linhaCalculada('αi =', _fmt(res.alphaI, 4)),
          _linhaTensao('Eci =', 'eci', res.eci, 2),
          _linhaTensao('Ecs =', 'ecs', res.ecs, 2),
          _linhaTensao('Gc =', 'gc', res.gc, 2),
        ]),
        _secao('Parâmetros do diagrama retangular', [
          _linhaDeformacao('εc2 =', 'eps_c2', res.epsC2, 2),
          _linhaDeformacao('εcu =', 'eps_cu', res.epsCu, 2),
          _linhaCalculada('αc =', _fmt(res.alphaC, 2)),
          _linhaCalculada('λ =', _fmt(res.lambda, 2)),
        ]),
        _secao('Propriedades do Aço', [
          _linhaDropdown<ClasseAco>(
            'fyk =',
            ctrl.acoFyk,
            ClasseAco.values
                .map((a) => DropdownMenuItem(value: a, child: Text(a.rotulo)))
                .toList(),
            (v) => ctrl.atualizarMateriais(novoFyk: v),
          ),
          _linhaDropdown<ClasseAco>(
            'fywk =',
            ctrl.acoFywk,
            ClasseAco.values
                .map((a) => DropdownMenuItem(value: a, child: Text(a.rotulo)))
                .toList(),
            (v) => ctrl.atualizarMateriais(novoFywk: v),
          ),
          _linhaTensao('fyd =', 'fyd', res.fyd, 2),
          _linhaTensao('fywd =', 'fywd', res.fywd, 2),
          _linhaTensao('Es =', 'es', res.es, 0),
          _linhaDeformacao('εyd =', 'eps_yd', res.epsYd, 4),
          _linhaTaxa('ρ =', res.rhoMin, 3),
        ]),
      ],
    );
  }

  Widget _secao(String titulo, List<Widget> linhas) {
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
            ...linhas,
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
            ? (constraints.maxWidth * 0.30).clamp(72.0, 95.0)
            : 95.0;
        final double larguraUnidade = estreito ? 86.0 : 105.0;

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              SizedBox(
                width: larguraRotulo,
                child: Text(
                  rotulo,
                  maxLines: 1,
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

  Widget _linhaDigitavel(
    String rotulo,
    TextEditingController controller,
    ValueChanged<String> onChanged,
  ) {
    return _linhaBase(
      rotulo,
      TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          border: OutlineInputBorder(),
        ),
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

  Widget _campoSomenteLeitura(String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.grey.shade400),
      ),
      child: Text(
        texto,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _linhaCalculada(String rotulo, String texto) {
    return _linhaBase(rotulo, _campoSomenteLeitura(texto));
  }

  Widget _linhaTensao(String rotulo, String chave, double valorMPa, int casas) {
    final unid = _getUnidTensao(chave);
    final convertido = unid.converterDeMPa(valorMPa);
    return _linhaBase(
      rotulo,
      _campoSomenteLeitura(_fmt(convertido, casas)),
      DropdownButtonFormField<UnidadeTensao>(
        initialValue: unid,
        isDense: true,
        isExpanded: true,
        decoration: const InputDecoration(
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          border: OutlineInputBorder(),
        ),
        items: UnidadeTensao.values
            .map(
              (u) => DropdownMenuItem(
                value: u,
                child: Text(u.rotulo, overflow: TextOverflow.ellipsis),
              ),
            )
            .toList(),
        onChanged: (v) {
          if (v != null) setState(() => _unidTensao[chave] = v);
        },
      ),
    );
  }

  Widget _linhaDeformacao(
    String rotulo,
    String chave,
    double valorPorMil,
    int casas,
  ) {
    final unid = _getUnidDef(chave);
    final convertido = unid.converterDePorMil(valorPorMil);
    return _linhaBase(
      rotulo,
      _campoSomenteLeitura(_fmt(convertido, casas)),
      DropdownButtonFormField<UnidadeDeformacao>(
        initialValue: unid,
        isDense: true,
        isExpanded: true,
        decoration: const InputDecoration(
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          border: OutlineInputBorder(),
        ),
        items: UnidadeDeformacao.values
            .map(
              (u) => DropdownMenuItem(
                value: u,
                child: Text(u.rotulo, overflow: TextOverflow.ellipsis),
              ),
            )
            .toList(),
        onChanged: (v) {
          if (v != null) setState(() => _unidDef[chave] = v);
        },
      ),
    );
  }

  Widget _linhaTaxa(String rotulo, double valorPorCento, int casas) {
    final convertido = _unidRho.converterDePorCento(valorPorCento);
    return _linhaBase(
      rotulo,
      _campoSomenteLeitura(_fmt(convertido, casas)),
      DropdownButtonFormField<UnidadeTaxa>(
        initialValue: _unidRho,
        isDense: true,
        isExpanded: true,
        decoration: const InputDecoration(
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          border: OutlineInputBorder(),
        ),
        items: UnidadeTaxa.values
            .map(
              (u) => DropdownMenuItem(
                value: u,
                child: Text(u.rotulo, overflow: TextOverflow.ellipsis),
              ),
            )
            .toList(),
        onChanged: (v) {
          if (v != null) setState(() => _unidRho = v);
        },
      ),
    );
  }
}