import 'package:dimis/services/alojamento_service.dart';
import 'package:dimis/services/materiais_service.dart';
import 'package:dimis/services/secao_service.dart';
import 'package:dimis/state/projeto_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ProjetoController', () {
    test('calcula cadeia completa com valores padrao e notifica ouvintes', () {
      final controller = ProjetoController();
      int notificacoes = 0;
      controller.addListener(() => notificacoes++);

      expect(controller.fyk, 500.0);
      expect(controller.posTracionada, 'Inferior');
      expect(controller.acR, closeTo(40.0 * 190.0, 1e-9));
      expect(controller.uR, closeTo(2.0 * (40.0 + 190.0), 1e-9));
      expect(controller.ycgR, closeTo(95.0, 1e-9));

      // Garante que todos os getters da cadeia executam sem erro
      expect(controller.materiais.fcd, greaterThan(0.0));
      expect(controller.secao.ac, greaterThan(0.0));
      expect(controller.flexao.asMin, greaterThan(0.0));
      expect(controller.cortante.vrd2, greaterThan(0.0));
      expect(controller.arranjo.asInfCm2, greaterThan(0.0));
      expect(controller.torcao.heCm, greaterThan(0.0));
      expect(controller.alojamento.as1RealCm2, greaterThan(0.0));
      expect(controller.armaduras.asdTCm2PorM, greaterThan(0.0));
      expect(controller.fissuracao.mrKNm, greaterThan(0.0));
      expect(controller.deformacao.flechaAdmissivelCm, greaterThan(0.0));
      expect(controller.fadiga.z2Cm, greaterThan(0.0));
      expect(controller.detalhamento.fbdMPa, greaterThan(0.0));
      expect(controller.asComprimidaCm2, controller.armaduras.as2EfetivoCm2);

      controller.atualizarMateriais(novoFck: 40);
      expect(controller.fck, 40);
      expect(notificacoes, 1);
    });

    test('zera bf e hf ao mudar geometria para retangular', () {
      final controller = ProjetoController();

      controller.atualizarSecao(
        novaGeometria: TipoGeometria.secaoT,
        novoBf: 90.0,
        novoHf: 15.0,
      );
      expect(controller.bf, 90.0);
      expect(controller.hf, 15.0);

      controller.atualizarSecao(
        novaGeometria: TipoGeometria.retangular,
        novoBf: 50.0,
        novoHf: 10.0,
      );
      expect(controller.bf, 0.0);
      expect(controller.hf, 0.0);
    });

    test('forca tipoArmadura Estribos ao mudar tipoElemento para viga', () {
      final controller = ProjetoController();

      controller.atualizarSecao(novoTipoElemento: TipoElemento.laje);
      controller.atualizarCortante(novoTipoArmadura: 'Conectores');
      expect(controller.tipoArmadura, 'Conectores');

      controller.atualizarSecao(novoTipoElemento: TipoElemento.viga);
      expect(controller.tipoArmadura, 'Estribos');
    });

    test('aplica regras de theta e clamp no atualizarCortante', () {
      final controller = ProjetoController();

      controller.atualizarCortante(novoModeloCalculo: 1, novoTheta: 32.0);
      expect(controller.theta, 45.0);
      expect(controller.torcao.trd2KNm, greaterThan(0.0));

      controller.atualizarCortante(
        novoModeloCalculo: 2,
        novoTheta: 10.0,
        novoAlpha: 120.0,
      );
      expect(controller.theta, 30.0);
      expect(controller.alpha, 90.0);
    });

    test('atualiza arranjo com copias defensivas e propaga para alojamento', () {
      final controller = ProjetoController();
      final novoPhiP = [16.0, 16.0, 0.0, 0.0, 0.0, 0.0, 0.0];
      final novoQtdP = [3, 2, 0, 0, 0, 0, 0];

      controller.atualizarArranjo(novoPhiP: novoPhiP, novoQtdP: novoQtdP);
      novoPhiP[0] = 32.0;

      expect(controller.phiP[0], 16.0);
      expect(controller.arranjo.phiL, 16.0);
      expect(controller.alojamento.camadasInfAtivas.length, 2);
    });

    test('reflete sinal de msd em posTracionada e fissuracao', () {
      final controller = ProjetoController();

      controller.atualizarFlexao(novoMsd: -500.0);
      expect(controller.posTracionada, 'Superior');
      expect(controller.armaduras.posTracionada, 'Superior');
      expect(controller.fissuracao.mrKNm, greaterThan(0.0));
    });

    test('atualiza demais parametros e propaga para os respectivos servicos', () {
      final controller = ProjetoController();

      controller.atualizarMateriais(
        novoGammaS: 1.2,
        novoGammaC: 1.5,
        novoAgregado: TipoAgregado.granito,
        novoFyk: ClasseAco.ca60,
        novoFywk: ClasseAco.ca25,
      );
      expect(controller.fyk, 600.0);

      controller.atualizarAlojamento(
        novoVibradorMm: 50.0,
        novaBrita: AlojamentoService.opcoesBrita.first,
        novaCamadaInfSel: 2,
        novaCamadaSupSel: 1,
      );
      expect(controller.alojamento.shVibMm, 70.0);

      controller.atualizarTorcao(novoTsd: 80.0, novoIndiceHe: 1);
      expect(controller.tsd, 80.0);

      controller.atualizarArmaduras(
        novoPhiTMm: 8.0,
        novoNumRamos: 2,
        novoEspacamentoCm: 12.0,
        novoPhiPeleMm: 12.5,
        novoQtdPele: 6,
      );
      expect(controller.armaduras.asLateralCm2, greaterThan(0.0));

      controller.atualizarArranjo(
        novoPhiP: [16.0, 16.0, 0.0, 0.0, 0.0, 0.0, 0.0],
        novoQtdP: [3, 2, 0, 0, 0, 0, 0],
      );

      controller.atualizarFissuracao(
        novoNsk: 50.0,
        novoMsk: 120.0,
        novoAlphaE: 12.0,
        novoTipoVerif: 'Camada',
        novaCamadaSel: 1,
        novoWkLimMm: 0.2,
      );
      expect(controller.fissuracao.phiWkMm, closeTo(16.0, 1e-9));

      controller.atualizarDeformacao(
        novoMskDef: 400.0,
        novoVaoCm: 900.0,
        novoLimiteFlecha: 300.0,
        novaFlechaElastCm: 1.0,
        novoAnaliseComo: 'Seção',
        novoTFinalMeses: 48.0,
        novoTInicialMeses: 2.0,
      );
      expect(controller.deformacao.flechaAdmissivelCm, closeTo(3.0, 1e-9));

      final vMaxAcimaDeVc = controller.cortante.vc1 + 200.0;
      controller.atualizarFadiga(
        novoMFadMax: 200.0,
        novoMFadMin: 100.0,
        novoAlphaEFad: 14.0,
        novoVFadMax: vMaxAcimaDeVc,
        novoVFadMin: 50.0,
      );
      expect(controller.fadiga.vswMaxKN, greaterThan(0.0));

      controller.atualizarDetalhamento(
        novoPhiAncoMm: 16.0,
        novoTipoAncoragem: 'Com gancho',
        novaCondicaoConcretagem: 'Má aderência',
        novaPressaoTransversalMPa: 5.0,
        novoBetaAncoragem: 0.9,
        novaPorcentagemEmendadas: '50',
      );
      expect(controller.detalhamento.alpha, 0.7);
      expect(controller.detalhamento.alpha0t, 1.8);
    });
  });
}