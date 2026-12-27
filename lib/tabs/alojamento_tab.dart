import 'package:flutter/material.dart';
import '../services/alojamento_service.dart';
import '../state/projeto_controller.dart';
import '../utils/unidades.dart';

class AlojamentoTab extends StatefulWidget {
  final ProjetoController controller;

  const AlojamentoTab({
    super.key,
    required this.controller,
  });

  @override
  State<AlojamentoTab> createState() => _AlojamentoTabState();
}

class _AlojamentoTabState extends State<AlojamentoTab>
    with AutomaticKeepAliveClientMixin {
  UnidadeComprimento _unidSv = UnidadeComprimento.mm;
  UnidadeComprimento _unidSh = UnidadeComprimento.mm;
  UnidadeComprimento _unidShVib = UnidadeComprimento.mm;
  UnidadeComprimento _unidShInf = UnidadeComprimento.mm;
  UnidadeComprimento _unidShSup = UnidadeComprimento.mm;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final ctrl = widget.controller;
    final res = ctrl.alojamento;

    final int? camInfAtual = res.camadasInfAtivas.any(
      (c) => c.camada == ctrl.camadaInfSel,
    )
        ? ctrl.camadaInfSel
        : (res.camadasInfAtivas.isNotEmpty
            ? res.camadasInfAtivas.first.camada
            : null);

    final int? camSupAtual = res.camadasSupAtivas.any(
      (c) => c.camada == ctrl.camadaSupSel,
    )
        ? ctrl.camadaSupSel
        : (res.camadasSupAtivas.isNotEmpty
            ? res.camadasSupAtivas.first.camada
            : null);

    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        _secao('Vibrador', [
          _linhaDropdown<double>(
            'Bitola:',
            ctrl.vibradorMm,
            AlojamentoService.opcoesVibradorMm
                .map(
                  (v) => DropdownMenuItem<double>(
                    value: v,
                    child: Text('${v.toStringAsFixed(0)} mm'),
                  ),
                )
                .toList(),
            (v) => ctrl.atualizarAlojamento(novoVibradorMm: v ?? 35.0),
          ),
        ]),
        _secao('Espaçamento entre barras', [
          _linhaDropdown<Brita>(
            'Brita:',
            ctrl.brita,
            AlojamentoService.opcoesBrita
                .map(
                  (b) => DropdownMenuItem<Brita>(
                    value: b,
                    child: Text(b.rotulo),
                  ),
                )
                .toList(),
            (v) => ctrl.atualizarAlojamento(novaBrita: v ?? ctrl.brita),
          ),
          _linhaCalcUnid<UnidadeComprimento>(
            'sv =',
            _unidSv.converterDeCm(res.svMm / 10.0).toStringAsFixed(0),
            _unidSv,
            UnidadeComprimento.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidSv = v!),
          ),
          _linhaCalcUnid<UnidadeComprimento>(
            'sh =',
            _unidSh.converterDeCm(res.shMm / 10.0).toStringAsFixed(0),
            _unidSh,
            UnidadeComprimento.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidSh = v!),
          ),
          _linhaCalcUnid<UnidadeComprimento>(
            'sh vibrador =',
            _unidShVib.converterDeCm(res.shVibMm / 10.0).toStringAsFixed(0),
            _unidShVib,
            UnidadeComprimento.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidShVib = v!),
          ),
        ]),
        _secao('Espaçamento entre as barras da armadura inferior', [
          _linhaDropdown<int?>(
            'Camada:',
            camInfAtual,
            res.camadasInfAtivas.isEmpty
                ? const [DropdownMenuItem<int?>(value: null, child: Text('-'))]
                : res.camadasInfAtivas
                    .map(
                      (c) => DropdownMenuItem<int?>(
                        value: c.camada,
                        child: Text('${c.camada}'),
                      ),
                    )
                    .toList(),
            (v) => ctrl.atualizarAlojamento(novaCamadaInfSel: v),
          ),
          _linhaCalcUnid<UnidadeComprimento>(
            'sh =',
            _unidShInf.converterDeCm(res.shInfCamMm / 10.0).toStringAsFixed(0),
            _unidShInf,
            UnidadeComprimento.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidShInf = v!),
          ),
          _linhaStatus('Verificação:', res.verifInf),
        ]),
        _secao('Espaçamento entre as barras da armadura superior', [
          _linhaDropdown<int?>(
            'Camada:',
            camSupAtual,
            res.camadasSupAtivas.isEmpty
                ? const [DropdownMenuItem<int?>(value: null, child: Text('-'))]
                : res.camadasSupAtivas
                    .map(
                      (c) => DropdownMenuItem<int?>(
                        value: c.camada,
                        child: Text('${c.camada}'),
                      ),
                    )
                    .toList(),
            (v) => ctrl.atualizarAlojamento(novaCamadaSupSel: v),
          ),
          _linhaCalcUnid<UnidadeComprimento>(
            'sh =',
            _unidShSup.converterDeCm(res.shSupCamMm / 10.0).toStringAsFixed(0),
            _unidShSup,
            UnidadeComprimento.values,
            (u) => u.rotulo,
            (v) => setState(() => _unidShSup = v!),
          ),
          _linhaStatus('Passagem vibrador:', res.verifSupVib),
        ]),
        _secao('Tabela Resumo — Inferior', [
          _tabelaResumo(res.camadasInf, 'Arranjo das Armaduras Inferiores'),
        ]),
        _secao('Tabela Resumo — Superior', [
          _tabelaResumo(res.camadasSup, 'Arranjo das Armaduras Superiores'),
        ]),
      ],
    );
  }

  Widget _tabelaResumo(List<CamadaAlojamento> camadas, String legenda) {
    final borda = BorderSide(color: Colors.grey.shade500, width: 0.8);
    return LayoutBuilder(
      builder: (context, constraints) {
        final double larguraTabela =
            constraints.maxWidth < 340 ? 340.0 : constraints.maxWidth;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: larguraTabela,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.grey.shade700),
              ),
              child: Column(
                children: [
                  Table(
                    border: TableBorder(
                      horizontalInside: borda,
                      verticalInside: borda,
                    ),
                    columnWidths: const {
                      0: FlexColumnWidth(0.9),
                      1: FlexColumnWidth(1.0),
                      2: FlexColumnWidth(0.9),
                      3: FlexColumnWidth(1.2),
                      4: FlexColumnWidth(1.2),
                    },
                    children: [
                      _linhaTabela(['Cam', 'φ', 'Qtd', 'x', 'y'], negrito: true),
                      _linhaTabela(['-', 'mm', '-', 'cm', 'cm'], negrito: true),
                      ...camadas.map(
                        (c) => _linhaTabela([
                          '${c.camada}',
                          c.phiMm == c.phiMm.roundToDouble()
                              ? c.phiMm.toStringAsFixed(0)
                              : c.phiMm.toStringAsFixed(1),
                          '${c.qtd}',
                          c.xCm.toStringAsFixed(2),
                          c.yCm.toStringAsFixed(2),
                        ]),
                      ),
                    ],
                  ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      border: Border(top: borda),
                    ),
                    child: Text(
                      legenda,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  TableRow _linhaTabela(List<String> celulas, {bool negrito = false}) {
    return TableRow(
      decoration: BoxDecoration(
        color: negrito ? Colors.grey.shade200 : Colors.white,
      ),
      children: celulas
          .map(
            (texto) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
              child: Text(
                texto,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  color: Colors.black87,
                  fontWeight: negrito ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
          )
          .toList(),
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

  Widget _linhaStatus(String rotulo, String texto) {
    final bool neutro = texto == '-';
    final bool ok = texto.contains('adequado');
    return _linhaBase(
      rotulo,
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: neutro
              ? Colors.grey.shade200
              : (ok ? Colors.green.shade50 : Colors.red.shade50),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: neutro
                ? Colors.grey.shade400
                : (ok ? Colors.green.shade400 : Colors.red.shade400),
          ),
        ),
        child: Text(
          texto,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: neutro ? FontWeight.normal : FontWeight.bold,
            color: neutro
                ? Colors.black87
                : (ok ? Colors.green.shade800 : Colors.red.shade800),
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