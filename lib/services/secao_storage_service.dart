import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import '../state/projeto_controller.dart';

class SecaoStorageService {
  static String normalizarCaminhoJson(String caminho) {
    final limpo = caminho.trim();
    return limpo.toLowerCase().endsWith('.json') ? limpo : '$limpo.json';
  }

  static Future<File> salvarEmArquivo(
    File arquivo,
    ProjetoController controller,
  ) async {
    final destino = File(normalizarCaminhoJson(arquivo.path));
    final payload = {
      'app': 'DIMIS',
      'versaoSchema': 1,
      'salvoEm': DateTime.now().toIso8601String(),
      'projeto': controller.toJson(),
    };
    await destino.writeAsString(
      const JsonEncoder.withIndent('  ').convert(payload),
    );
    return destino;
  }

  static Future<void> abrirDeArquivo(
    File arquivo,
    ProjetoController controller,
  ) async {
    final conteudo = await arquivo.readAsString();
    final decoded = jsonDecode(conteudo);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Arquivo de seção inválido: raiz não é objeto JSON.');
    }

    final projetoBruto = decoded['projeto'];
    final Map<String, dynamic> dados;
    if (projetoBruto != null) {
      if (projetoBruto is! Map<String, dynamic>) {
        throw const FormatException('Arquivo de seção inválido: campo "projeto" inválido.');
      }
      dados = projetoBruto;
    } else {
      dados = decoded;
    }

    controller.fromJson(dados);
  }

  static Future<String?> salvarSecao(ProjetoController controller) async {
    final caminho = await FilePicker.platform.saveFile(
      dialogTitle: 'Salvar seção DIMIS',
      fileName: 'secao_dimis.json',
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (caminho == null || caminho.trim().isEmpty) return null;

    final arquivoSalvo = await salvarEmArquivo(File(caminho), controller);
    return arquivoSalvo.path;
  }

  static Future<String?> abrirSecao(ProjetoController controller) async {
    final resultado = await FilePicker.platform.pickFiles(
      dialogTitle: 'Abrir seção DIMIS',
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    final caminho = resultado?.files.single.path;
    if (caminho == null || caminho.isEmpty) return null;

    await abrirDeArquivo(File(caminho), controller);
    return caminho;
  }
}