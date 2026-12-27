import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../state/projeto_controller.dart';

class InstrucoesTab extends StatefulWidget {
  final ProjetoController controller;

  const InstrucoesTab({
    super.key,
    required this.controller,
  });

  @override
  State<InstrucoesTab> createState() => _InstrucoesTabState();
}

class _InstrucoesTabState extends State<InstrucoesTab>
    with AutomaticKeepAliveClientMixin {
  static const String _wikiUrl = 'https://github.com/hildebrandopsj/DIMI-S/wiki';

  @override
  bool get wantKeepAlive => true;

  void _copiarWiki(BuildContext context) {
    Clipboard.setData(const ClipboardData(text: _wikiUrl));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content:
            Text('Link do manual teórico copiado para a área de transferência.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _secao('Como usar este programa?', [
          const Text(
            'Os cálculos são avaliados em sequência sempre que um parâmetro é '
            'alterado. Ainda assim, recomenda-se revisar Materiais, Seção e '
            'Esforços antes de validar Armaduras, Fissuração, Deformação, '
            'Fadiga e Detalhamento, pois os módulos dependentes leem esses '
            'estados compartilhados.',
            style: TextStyle(fontSize: 13),
          ),
        ]),
        _secao('Convenção de sinais', [
          const Text(
            'O sinal de Msd governa automaticamente a face tracionada na '
            'sincronização do projeto (Msd ≥ 0 indica face inferior tracionada; '
            'Msd < 0 indica face superior tracionada), mantendo a coerência '
            'entre Flexão, Armaduras e verificações associadas.',
            style: TextStyle(fontSize: 13),
          ),
        ]),
        _secao('Consulta CAA (cobrimento e wk)', [
          const Text(
            'As abas Seção e Fissuração contam com acesso direto à tabela de '
            'Classe de Agressividade Ambiental (CAA) para apoiar a escolha do '
            'cobrimento nominal (c) e do limite de abertura de fissuras (wk), '
            'respeitando os elementos ativos do aplicativo (viga e laje).',
            style: TextStyle(fontSize: 13),
          ),
        ]),
        _secao('Módulo de cortante', [
          const Text(
            'As verificações de cisalhamento seguem os parâmetros configurados '
            'no modelo de cálculo, no tipo de elemento e nas propriedades de '
            'materiais e seção sincronizadas.',
            style: TextStyle(fontSize: 13),
          ),
        ]),
        _secao('Módulo de arranjo', [
          const Text(
            'Organiza as camadas de armadura longitudinal e fornece os dados '
            'geométricos utilizados por Alojamento, Armaduras e verificações '
            'em serviço.',
            style: TextStyle(fontSize: 13),
          ),
        ]),
        _secao('Módulo de armaduras', [
          const Text(
            'A posição tracionada acompanha o sinal de Msd em vez de depender '
            'de seleção manual livre na aba, consolidando áreas calculadas e '
            'efetivas a partir do arranjo e dos esforços vigentes.',
            style: TextStyle(fontSize: 13),
          ),
        ]),
        _secao('Módulo de abertura de fissuras e detalhamento', [
          const Text(
            'A verificação de fissuração utiliza os esforços em serviço, '
            'propriedades da camada ativa e o limite wk configurado. O módulo '
            'de Detalhamento reúne comprimentos de ancoragem, ganchos e '
            'traspasse a partir dos parâmetros de materiais e entradas da aba.',
            style: TextStyle(fontSize: 13),
          ),
        ]),
        _secao('Manual teórico', [
          const Text(
            'O manual teórico de referência pode ser consultado em:',
            style: TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => _copiarWiki(context),
                  child: const Text(
                    _wikiUrl,
                    softWrap: true,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.blue,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'Copiar link',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(width: 34, height: 34),
                icon: const Icon(Icons.copy, size: 18),
                visualDensity: VisualDensity.compact,
                onPressed: () => _copiarWiki(context),
              ),
            ],
          ),
        ]),
      ],
    );
  }

  Widget _secao(String titulo, List<Widget> filhos) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const Divider(height: 16),
            ...filhos,
          ],
        ),
      ),
    );
  }
}