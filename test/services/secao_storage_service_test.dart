import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:dimis/services/alojamento_service.dart';
import 'package:dimis/services/materiais_service.dart';
import 'package:dimis/services/secao_service.dart';
import 'package:dimis/services/secao_storage_service.dart';
import 'package:dimis/state/projeto_controller.dart';

void main() {
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('dimis_storage_test_');
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('Persistência de seção (toJson / fromJson)', () {
    test(
      'preserva campos, enums, flags de d efetivo e resultados em cadeia',
      () async {
        final origem = ProjetoController()
          ..atualizarMateriais(
            novoGammaS: 1.2,
            novoGammaC: 1.5,
            novoFck: 40,
            novoAgregado: TipoAgregado.granito,
            novoFyk: ClasseAco.ca60,
            novoFywk: ClasseAco.ca50,
          )
          ..atualizarSecao(
            novoTipoElemento: TipoElemento.laje,
            novaGeometria: TipoGeometria.secaoT,
            novoBw: 35.0,
            novoH: 120.0,
            novoBf: 80.0,
            novoHf: 20.0,
            novoD: 108.0,
            novoDLinha: 6.0,
            novoC: 4.0,
          )
          ..atualizarFlexao(
            novoDelta: 1.15,
            novoNsd: -250.0,
            novoMsd: -840.0,
            novoConsiderarArmMinPilar: true,
          )
          ..atualizarCortante(
            novoVsd: 195.0,
            novoNcp: 40.0,
            novoModeloCalculo: 2,
            novoTheta: 35.0,
            novoAlpha: 85.0,
            novoConsiderarVc: false,
            novoTipoArmadura: 'Conectores',
            novoUsarDEfetivo: true,
          )
          ..atualizarTorcao(novoTsd: 42.0, novoIndiceHe: 1)
          ..atualizarArranjo(
            novoPhiP: [10, 10, 8, 8, 6, 5, 5],
            novoQtdP: [4, 4, 2, 2, 0, 0, 0],
            novoPhiN: [12, 10, 8, 5, 5, 5, 5],
            novoQtdN: [3, 2, 0, 0, 0, 0, 0],
          )
          ..atualizarAlojamento(
            novoVibradorMm: 45.0,
            novaBrita: AlojamentoService.opcoesBrita.first,
            novaCamadaInfSel: 2,
            novaCamadaSupSel: 1,
          )
          ..atualizarArmaduras(
            novoPhiTMm: 12.5,
            novoNumRamos: 2,
            novoEspacamentoCm: 12.0,
            novoPhiPeleMm: 6.3,
            novoQtdPele: 4,
          )
          ..atualizarFissuracao(
            novoNsk: 120.0,
            novoMsk: 310.0,
            novoAlphaE: 12.0,
            novoTipoVerif: 'Camada',
            novaCamadaSel: 2,
            novoWkLimMm: 0.20,
            novoUsarDEfetivo: false,
          )
          ..atualizarDeformacao(
            novoMskDef: 260.0,
            novoVaoCm: 950.0,
            novoLimiteFlecha: 300.0,
            novaFlechaElastCm: 1.1,
            novoAnaliseComo: 'Seção',
            novoTFinalMeses: 60.0,
            novoTInicialMeses: 2.0,
            novoUsarDEfetivo: false,
          )
          ..atualizarFadiga(
            novoMFadMax: 400.0,
            novoMFadMin: 120.0,
            novoAlphaEFad: 14.0,
            novoVFadMax: 150.0,
            novoVFadMin: 50.0,
            novoUsarDEfetivo: false,
          )
          ..atualizarDetalhamento(
            novoPhiAncoMm: 16.0,
            novoTipoAncoragem: 'Com gancho',
            novaCondicaoConcretagem: 'Má aderência',
            novaPressaoTransversalMPa: 5.0,
            novoBetaAncoragem: 0.9,
            novaPorcentagemEmendadas: '50',
          );

        final arquivoSemExt = File('${tempDir.path}/secao_teste');
        final salvo =
            await SecaoStorageService.salvarEmArquivo(arquivoSemExt, origem);

        expect(salvo.path.endsWith('.json'), isTrue);
        expect(salvo.existsSync(), isTrue);

        final destino = ProjetoController();
        var notificacoes = 0;
        destino.addListener(() => notificacoes++);

        await SecaoStorageService.abrirDeArquivo(salvo, destino);

        expect(notificacoes, 1);
        expect(destino.fck, 40);
        expect(destino.agregado, TipoAgregado.granito);
        expect(destino.acoFyk, ClasseAco.ca60);
        expect(destino.tipoElemento, TipoElemento.laje);
        expect(destino.geometria, TipoGeometria.secaoT);
        expect(destino.bw, 35.0);
        expect(destino.h, 120.0);
        expect(destino.bf, 80.0);
        expect(destino.hf, 20.0);
        expect(destino.brita.rotulo, origem.brita.rotulo);
        expect(destino.usarDEfetivoCortante, isTrue);
        expect(destino.usarDEfetivoFissuracao, isFalse);
        expect(destino.usarDEfetivoDeformacao, isFalse);
        expect(destino.usarDEfetivoFadiga, isFalse);
        expect(destino.phiP, origem.phiP);
        expect(destino.qtdN, origem.qtdN);

        expect(destino.flexao.as1, closeTo(origem.flexao.as1, 1e-6));
        expect(destino.cortante.asw, closeTo(origem.cortante.asw, 1e-6));
        expect(destino.fissuracao.wk1Mm, closeTo(origem.fissuracao.wk1Mm, 1e-6));
        expect(
          destino.deformacao.flechaDiferidaCm,
          closeTo(origem.deformacao.flechaDiferidaCm, 1e-6),
        );
        expect(
          destino.fadiga.deltaSigmaSLongMPa,
          closeTo(origem.fadiga.deltaSigmaSLongMPa, 1e-6),
        );
      },
    );

    test('aplica fallbacks seguros quando o JSON está incompleto', () {
      final padrao = ProjetoController();
      final ctrl = ProjetoController()
        ..fromJson({
          'secao': {'bw': 50.0, 'geometria': 'inexistente'},
          'alojamento': {'britaRotulo': 'Brita inexistente'},
        });

      expect(ctrl.bw, 50.0);
      expect(ctrl.geometria, padrao.geometria);
      expect(ctrl.brita.rotulo, padrao.brita.rotulo);
      expect(ctrl.h, padrao.h);
    });

    test('lança FormatException para JSON malformado', () async {
      final arquivo = File('${tempDir.path}/corrompido.json')
        ..writeAsStringSync('{ "secao": ');

      final ctrl = ProjetoController();

      await expectLater(
        () => SecaoStorageService.abrirDeArquivo(arquivo, ctrl),
        throwsA(isA<FormatException>()),
      );
    });

    test('lança FormatException quando a raiz do JSON não é objeto', () async {
      final arquivo = File('${tempDir.path}/lista.json')
        ..writeAsStringSync(jsonEncode([1, 2, 3]));

      final ctrl = ProjetoController();

      await expectLater(
        () => SecaoStorageService.abrirDeArquivo(arquivo, ctrl),
        throwsA(isA<FormatException>()),
      );
    });

    test('lança FormatException quando "projeto" não é um mapa', () async {
      final arquivo = File('${tempDir.path}/projeto_invalido.json')
        ..writeAsStringSync(
          jsonEncode({'versaoSchema': 1, 'projeto': 'texto'}),
        );

      final ctrl = ProjetoController();

      await expectLater(
        () => SecaoStorageService.abrirDeArquivo(arquivo, ctrl),
        throwsA(isA<FormatException>()),
      );
    });

    test('lança FileSystemException quando o arquivo não existe', () async {
      final inexistente = File('${tempDir.path}/nao_existe.json');
      final ctrl = ProjetoController();

      await expectLater(
        () => SecaoStorageService.abrirDeArquivo(inexistente, ctrl),
        throwsA(isA<FileSystemException>()),
      );
    });
  });
}