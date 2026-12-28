import 'package:flutter/material.dart';

class SeletorDEfetivo extends StatelessWidget {
  final String rotulo;
  final bool valorAtual;
  final double dSecaoCm;
  final double dEfetivoCm;
  final ValueChanged<bool> onChanged;

  const SeletorDEfetivo({
    super.key,
    this.rotulo = 'Altura útil (d) =',
    required this.valorAtual,
    required this.dSecaoCm,
    required this.dEfetivoCm,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final dAtivo = valorAtual ? dEfetivoCm : dSecaoCm;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 140,
                child: Text(
                  rotulo,
                  style: const TextStyle(fontSize: 12.5),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: DropdownButtonFormField<bool>(
                  key: ValueKey(valorAtual),
                  initialValue: valorAtual,
                  isDense: true,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: false,
                      child: Text('d da seção', style: TextStyle(fontSize: 12.5)),
                    ),
                    DropdownMenuItem(
                      value: true,
                      child: Text('d efetivo', style: TextStyle(fontSize: 12.5)),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) onChanged(v);
                  },
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 144, top: 2),
            child: Text(
              'Em uso: ${dAtivo.toStringAsFixed(2)} cm '
              '(seção: ${dSecaoCm.toStringAsFixed(2)} | '
              'efetivo: ${dEfetivoCm.toStringAsFixed(2)})',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
            ),
          ),
        ],
      ),
    );
  }
}