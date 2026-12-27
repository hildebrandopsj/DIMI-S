import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../generated/app_version.dart';
import '../state/projeto_controller.dart';

class SobreTab extends StatefulWidget {
  final ProjetoController controller;

  const SobreTab({
    super.key,
    required this.controller,
  });

  @override
  State<SobreTab> createState() => _SobreTabState();
}

class _SobreTabState extends State<SobreTab> with AutomaticKeepAliveClientMixin {
  static const String _autorNome = 'Eng. Hildebrando Pereira dos Santos Junior';
  static const String _autorEmail = 'engenharia@pereirasantos.eng.br';
  static const String _tipoVersao = 'Teste';
  static const String _licencaUrl =
      'https://github.com/hildebrandopsj/DIMI-S/blob/main/LICENSE';
  static const String _iconeUrl = 'https://www.flaticon.com/authors/smashicons';

  @override
  bool get wantKeepAlive => true;

  void _copiarTexto(BuildContext context, String label, String valor) {
    Clipboard.setData(ClipboardData(text: valor));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copiado para a área de transferência.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        _secao('AUTOR', [
          _linhaLink(
            context,
            rotulo: 'Nome:',
            valor: _autorNome,
            onTap: () => _copiarTexto(context, 'Autor', _autorNome),
          ),
          _linhaLink(
            context,
            rotulo: 'E-mail:',
            valor: _autorEmail,
            onTap: () => _copiarTexto(context, 'E-mail', _autorEmail),
          ),
          const SizedBox(height: 6),
          _linhaCampo('Versão:', kAppFullVersion),
          _linhaCampo('Tipo de Versão:', _tipoVersao),
        ]),
        _secao('LICENÇA DE USO MIT', [
          _linhaLink(
            context,
            rotulo: 'Repositório / Licença:',
            valor: 'Licença MIT',
            subtexto: _licencaUrl,
            onTap: () => _copiarTexto(context, 'Link da licença', _licencaUrl),
          ),
        ]),
        _secao('DIREITOS', [
          const Text(
            'Compartilhar:',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          const Text(
            '– Copiar e redistribuir o material em qualquer suporte ou formato',
            style: TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 8),
          const Text(
            'Adaptar:',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          const Text(
            '– Remixar, transformar, e criar a partir do material para qualquer fim, mesmo que comercial.',
            style: TextStyle(fontSize: 13),
          ),
        ]),
        _secao('TERMOS', [
          const Text(
            'Atribuição',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          const Text(
            '– Você deve dar o crédito apropriado, prover um link para a licença e indicar se mudanças foram feitas. Você deve fazê-lo em qualquer circunstância razoável, mas de nenhuma maneira que sugira que o licenciante apoia você ou o seu uso.',
            style: TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 8),
          const Text(
            'Compartilha Igual:',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          const Text(
            '– Se você remixar, transformar, ou criar a partir do material, tem de distribuir as suas contribuições sob a mesma licença que o original.',
            style: TextStyle(fontSize: 13),
          ),
        ]),
        _secao('AVISO LEGAL', [
          const Text(
            'Este aplicativo deve ser utilizado com cuidado; o autor não assume responsabilidade por qualquer dano resultante de seu uso ou mau uso.',
            style: TextStyle(fontSize: 13),
          ),
        ]),
        _secao('ÍCONES', [
          const Text(
            'O ícone utilizado para este programa foi obtido no site:',
            style: TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 6),
          _linhaLink(
            context,
            rotulo: 'Crédito:',
            valor: _iconeUrl,
            onTap: () => _copiarTexto(context, 'Link dos ícones', _iconeUrl),
          ),
        ]),
      ],
    );
  }

  Widget _secao(String titulo, List<Widget> filhos) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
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

  Widget _linhaCampo(String rotulo, String valor) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool estreito = constraints.maxWidth < 460;
        final double larguraRotulo = estreito
            ? (constraints.maxWidth * 0.34).clamp(96.0, 140.0)
            : 180.0;

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              SizedBox(
                width: larguraRotulo,
                child: Text(
                  rotulo,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.grey.shade400),
                  ),
                  child: Text(
                    valor,
                    softWrap: true,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _linhaLink(
    BuildContext context, {
    required String rotulo,
    required String valor,
    String? subtexto,
    required VoidCallback onTap,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool estreito = constraints.maxWidth < 460;
        final double larguraRotulo = estreito
            ? (constraints.maxWidth * 0.32).clamp(88.0, 132.0)
            : 170.0;

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: larguraRotulo,
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    rotulo,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: InkWell(
                  onTap: onTap,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        valor,
                        softWrap: true,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.blue,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                      if (subtexto != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtexto,
                          softWrap: true,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Copiar',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(width: 34, height: 34),
                icon: const Icon(Icons.copy, size: 18),
                visualDensity: VisualDensity.compact,
                onPressed: onTap,
              ),
            ],
          ),
        );
      },
    );
  }
}