import 'package:flutter/material.dart';
import '../services/secao_service.dart';
import '../state/projeto_controller.dart';
import '../utils/unidades.dart';

class CortanteTab extends StatefulWidget {
  final ProjetoController controller;

  const CortanteTab({
    super.key,
    required this.controller,
  });

  @override
  State<CortanteTab> createState() => _CortanteTabState();
}

class _CortanteTabState extends State<CortanteTab>
    with AutomaticKeepAliveClientMixin {
  late final TextEditingController _vsdCtrl;
  late final TextEditingController _ncpCtrl;
  late final TextEditingController _thetaCtrl;
  late final TextEditingController _alphaCtrl;

  UnidadeForca _unidVsd = UnidadeForca.kn;
  UnidadeForca _unidNcp = UnidadeForca.kn;
  UnidadeForca _unidVrd2 = UnidadeForca.kn;
  UnidadeForca _unidVc1 = UnidadeForca.kn;
  UnidadeForca _unidVsw = UnidadeForca.kn;
  UnidadeForca _unidVsdMin = UnidadeForca.kn;
  UnidadeComprimento _unidSMax = UnidadeComprimento.cm;
  UnidadeComprimento _unidSRamos = UnidadeComprimento.cm;
  UnidadeComprimento _unidAl = UnidadeComprimento.cm;
  UnidadeComprimento _unidDEmUso = UnidadeComprimento.cm;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final ctrl = widget.controller;
    final thetaInicial = ctrl.modeloCalculo == 1
        ? 45.0
        : ctrl.theta.clamp(30.0, 45.0).toDouble();
    final alphaInicial = ctrl.alpha.clamp(45.0, 90.0).toDouble();

    _vsdCtrl = TextEditingController(text: ctrl.vsd.toStringAsFixed(2));
    _ncpCtrl = TextEditingController(text: ctrl.ncp.toString());
    _thetaCtrl = TextEditingController(text: thetaInicial.toStringAsFixed(0));
    _alphaCtrl = TextEditingController(text: alphaInicial.toStringAsFixed(0));

    if (ctrl.theta != thetaInicial || ctrl.alpha != alphaInicial) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ctrl.atualizarCortante(
          novoTheta: thetaInicial,
          novoAlpha: alphaInicial,
        );
      });
    }
  }

  @override
  void dispose() {
    _vsdCtrl.dispose();
    _ncpCtrl.dispose();
    _thetaCtrl.dispose();
    _alphaCtrl.dispose();
    super.dispose();
  }

  double _parse(TextEditingController c, double padrao) =>
      double.tryParse(c.text.replaceAll(',', '.')) ?? padrao;

  void _sincronizarCortante() {
    final thetaClamped = widget.controller.modeloCalculo == 1
        ? 45.0
        : _parse(_thetaCtrl, 30.0).clamp(30.0, 45.0).toDouble();
    final alphaClamped =
        _parse(_alphaCtrl, 90.0).clamp(45.0, 90.0).toDouble();

    widget.controller.atualizarCortante(
      novoVsd: _unidVsd.converterParaKN(_parse(_vsdCtrl, 10.0)),
      novoNcp: _unidNcp.converterParaKN(_parse(_ncpCtrl, 0.0)),
      novoTheta: thetaClamped,
      novoAlpha: alphaClamped,
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final ctrl = widget.controller;

    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final res = ctrl.cortante;
        final bool travarTheta = ctrl.modeloCalculo == 1;

        if (travarTheta && _thetaCtrl.text != '45') {
          _thetaCtrl.text = '45';
        }

        final bool isViga = ctrl.tipoElemento == TipoElemento.viga;
        final List<String> opcoesArmadura = isViga
            ? const ['Estribos']
            : const ['Estribos', 'Conectores'];
        final String tipoArmaduraAtual =
            opcoesArmadura.contains(ctrl.tipoArmadura)
                ? ctrl.tipoArmadura
                : 'Estribos';

        if (ctrl.tipoArmadura != tipoArmaduraAtual) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            ctrl.atualizarCortante(novoTipoArmadura: tipoArmaduraAtual);
          });
        }

        final double dAtivoCm =
            ctrl.usarDEfetivoCortante ? ctrl.dEfetivo : ctrl.d;

        return ListView(
          padding: const EdgeInsets.all(10),
          children: [
            _secao('Esforços solicitantes', [
              _linhaEntradaUnid<UnidadeForca>(
                'Vsd =',
                _vsdCtrl,
                _unidVsd,
                UnidadeForca.values,
                (u) => u.rotulo,
                (nova) {
                  final valKN =
                      _unidVsd.converterParaKN(_parse(_vsdCtrl, 0.0));
                  setState(() {
                    _unidVsd = nova!;
                    _vsdCtrl.text =
                        _unidVsd.converterDeKN(valKN).toStringAsFixed(2);
                  });
                },
              ),
              _linhaEntradaUnid<UnidadeForca>(
                'Ncp (+ Compr.) =',
                _ncpCtrl,
                _unidNcp,
                UnidadeForca.values,
                (u) => u.rotulo,
                (nova) {
                  final valKN =
                      _unidNcp.converterParaKN(_parse(_ncpCtrl, 0.0));
                  setState(() {
                    _unidNcp = nova!;
                    _ncpCtrl.text =
                        _unidNcp.converterDeKN(valKN).toStringAsFixed(2);
                  });
                },
              ),
            ]),
            _secao('Parâmetros das bielas', [
              _linhaDropdown<bool>(
                'Altura útil (d):',
                ctrl.usarDEfetivoCortante,
                const [
                  DropdownMenuItem(value: false, child: Text('d da seção')),
                  DropdownMenuItem(value: true, child: Text('d efetivo')),
                ],
                (v) => ctrl.atualizarCortante(novoUsarDEfetivo: v ?? false),
              ),
              _linhaCalcUnid<UnidadeComprimento>(
                'd em uso =',
                _unidDEmUso.converterDeCm(dAtivoCm).toStringAsFixed(2),
                _unidDEmUso,
                UnidadeComprimento.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidDEmUso = v!),
              ),
              _linhaDropdown<int>(
                'Modelo de Cálculo:',
                ctrl.modeloCalculo,
                const [
                  DropdownMenuItem(value: 1, child: Text('1')),
                  DropdownMenuItem(value: 2, child: Text('2')),
                ],
                (v) {
                  final modelo = v ?? 2;
                  if (modelo == 1) {
                    setState(() {
                      _thetaCtrl.text = '45';
                    });
                    ctrl.atualizarCortante(
                      novoModeloCalculo: modelo,
                      novoTheta: 45.0,
                    );
                  } else {
                    setState(() {});
                    ctrl.atualizarCortante(novoModeloCalculo: modelo);
                  }
                },
              ),
              _linhaDigitavelComSpinner(
                travarTheta ? 'θ (fixo em 45°) =' : 'θ (30° a 45°) =',
                _thetaCtrl,
                30,
                45,
                enabled: !travarTheta,
              ),
              _linhaDigitavelComSpinner('α (45° a 90°) =', _alphaCtrl, 45, 90),
              _linhaDropdown<bool>(
                'Considerar Vc?',
                ctrl.considerarVc,
                const [
                  DropdownMenuItem(value: true, child: Text('Sim')),
                  DropdownMenuItem(value: false, child: Text('Não')),
                ],
                (v) => ctrl.atualizarCortante(novoConsiderarVc: v ?? true),
              ),
            ]),
            _secao('Dispensa da armadura transversal', [
              _linhaCalculada('VRd1 =', res.vrd1Text),
              _linhaCalculada('Vsd / VRd1 =', res.vsdVrd1Text),
              _linhaCalculada('Dispensa armadura?', res.dispensaText),
            ]),
            _secao('Verificações do concreto', [
              _linhaCalcUnid<UnidadeForca>(
                'VRd2 =',
                _unidVrd2.converterDeKN(res.vrd2).toStringAsFixed(2),
                _unidVrd2,
                UnidadeForca.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidVrd2 = v!),
              ),
              _linhaCalculada(
                'Vsd / VRd2 =',
                '${res.vsdVrd2Percent.toStringAsFixed(2)} %',
              ),
              _linhaStatus('Condição da seção:', res.condicaoSecao),
              _linhaCalcUnid<UnidadeForca>(
                'Vc1 =',
                _unidVc1.converterDeKN(res.vc1).toStringAsFixed(2),
                _unidVc1,
                UnidadeForca.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidVc1 = v!),
              ),
            ]),
            _secao('Armaduras de equilíbrio geral', [
              _linhaDropdown<String>(
                'Tipo de armadura:',
                tipoArmaduraAtual,
                opcoesArmadura
                    .map((op) => DropdownMenuItem(value: op, child: Text(op)))
                    .toList(),
                (v) =>
                    ctrl.atualizarCortante(novoTipoArmadura: v ?? 'Estribos'),
                enabled: !isViga,
              ),
              _linhaCalculada('fywd =', '${res.fywdMPa.toStringAsFixed(0)} MPa'),
              _linhaCalcUnid<UnidadeForca>(
                'Vsw =',
                _unidVsw.converterDeKN(res.vsw).toStringAsFixed(2),
                _unidVsw,
                UnidadeForca.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidVsw = v!),
              ),
              _linhaCalculada('Asw =', '${res.asw.toStringAsFixed(2)} (cm²)/m'),
              _linhaCalculada(
                'Asw.mín =',
                '${res.aswMin.toStringAsFixed(2)} (cm²)/m',
              ),
              _linhaCalcUnid<UnidadeForca>(
                'Vsd mín =',
                _unidVsdMin.converterDeKN(res.vsdMin).toStringAsFixed(2),
                _unidVsdMin,
                UnidadeForca.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidVsdMin = v!),
              ),
            ]),
            _secao('Espaçamentos máximos', [
              _linhaCalcUnid<UnidadeComprimento>(
                'Entre estribos:',
                _unidSMax.converterDeCm(res.sMax).toStringAsFixed(2),
                _unidSMax,
                UnidadeComprimento.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidSMax = v!),
              ),
              _linhaCalcUnid<UnidadeComprimento>(
                'Entre ramos:',
                _unidSRamos.converterDeCm(res.sRamosMax).toStringAsFixed(2),
                _unidSRamos,
                UnidadeComprimento.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidSRamos = v!),
              ),
            ]),
            _secao('Decalagem (al)', [
              _linhaCalcUnid<UnidadeComprimento>(
                'al =',
                _unidAl.converterDeCm(res.al).toStringAsFixed(2),
                _unidAl,
                UnidadeComprimento.values,
                (u) => u.rotulo,
                (v) => setState(() => _unidAl = v!),
              ),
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
            ? (constraints.maxWidth * 0.34).clamp(86.0, 122.0)
            : 132.0;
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

  Widget _linhaDigitavelComSpinner(
    String rotulo,
    TextEditingController ctrl,
    double minV,
    double maxV, {
    bool enabled = true,
  }) {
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
              onChanged: (_) => _sincronizarCortante(),
            ),
          ),
          const SizedBox(width: 2),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                padding: EdgeInsets.zero,
                constraints:
                    const BoxConstraints.tightFor(width: 26, height: 20),
                icon: const Icon(Icons.arrow_drop_up, size: 18),
                onPressed: enabled
                    ? () {
                        final v =
                            _parse(ctrl, minV).clamp(minV, maxV).toDouble();
                        if (v < maxV) {
                          ctrl.text =
                              (v + 1).clamp(minV, maxV).toStringAsFixed(0);
                          _sincronizarCortante();
                        }
                      }
                    : null,
              ),
              IconButton(
                padding: EdgeInsets.zero,
                constraints:
                    const BoxConstraints.tightFor(width: 26, height: 20),
                icon: const Icon(Icons.arrow_drop_down, size: 18),
                onPressed: enabled
                    ? () {
                        final v =
                            _parse(ctrl, minV).clamp(minV, maxV).toDouble();
                        if (v > minV) {
                          ctrl.text =
                              (v - 1).clamp(minV, maxV).toStringAsFixed(0);
                          _sincronizarCortante();
                        }
                      }
                    : null,
              ),
            ],
          ),
        ],
      ),
      const Center(child: Text('°', style: TextStyle(fontSize: 16))),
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
        onChanged: (_) => _sincronizarCortante(),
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