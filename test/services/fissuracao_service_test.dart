import 'package:dimis/services/alojamento_service.dart';
import 'package:dimis/services/fissuracao_service.dart';
import 'package:flutter_test/flutter_test.dart';

const List<CamadaAlojamento> _camadasPadrao = [
  CamadaAlojamento(
    camada: 1,
    qtd: 3,
    phiMm: 16.0,
    xCm: 10.0,
    yCm: 4.4,
    yInternoCm: 4.4,
    shCamMm: 50.0,
    acrCm2: 180.0,
    asCm2: 6.03,
  ),
  CamadaAlojamento(
    camada: 2,
    qtd: 2,
    phiMm: 20.0,
    xCm: 10.0,
    yCm: 9.8,
    yInternoCm: 9.8,
    shCamMm: 60.0,
    acrCm2: 120.0,
    asCm2: 6.28,
  ),
];

ResultadosFissuracao _calcularPadrao({
  double nskKN = 0.0,
  double mskKNm = 20.0,
  double alphaE = 15.0,
  String tipoVerificacao = 'Conjunto',
  int? camadaSel,
  double wkLimMm = 0.3,
  double fctkInfMPa = 2.03,
  double fctmMPa = 2.90,
  double esMPa = 210000.0,
  double fydMPa = 500.0 / 1.15,
  String geo = 'Seção Retangular',
  double bwCm = 20.0,
  double bfCm = 0.0,
  double hCm = 50.0,
  double hfCm = 0.0,
  double dCm = 45.0,
  double dLinhaCm = 5.0,
  double acCm2 = 1000.0,
  double i0Cm4 = 208333.33,
  double ycgCm = 25.0,
  double w0SupCm3 = 8333.33,
  double w0InfCm3 = 8333.33,
  String posTracionada = 'Inferior',
  double as1Cm2 = 6.03,
  double as2Cm2 = 2.0,
  double acrTotalCm2 = 300.0,
  List<CamadaAlojamento> camadasTracionadasAtivas = _camadasPadrao,
  double eta1 = 2.25,
}) {
  return FissuracaoService.calcular(
    nskKN: nskKN,
    mskKNm: mskKNm,
    alphaE: alphaE,
    tipoVerificacao: tipoVerificacao,
    camadaSel: camadaSel,
    wkLimMm: wkLimMm,
    fctkInfMPa: fctkInfMPa,
    fctmMPa: fctmMPa,
    esMPa: esMPa,
    fydMPa: fydMPa,
    geo: geo,
    bwCm: bwCm,
    bfCm: bfCm,
    hCm: hCm,
    hfCm: hfCm,
    dCm: dCm,
    dLinhaCm: dLinhaCm,
    acCm2: acCm2,
    i0Cm4: i0Cm4,
    ycgCm: ycgCm,
    w0SupCm3: w0SupCm3,
    w0InfCm3: w0InfCm3,
    posTracionada: posTracionada,
    as1Cm2: as1Cm2,
    as2Cm2: as2Cm2,
    acrTotalCm2: acrTotalCm2,
    camadasTracionadasAtivas: camadasTracionadasAtivas,
    eta1: eta1,
  );
}

void main() {
  group('FissuracaoService.calcular', () {
    test('identifica secao nao fissurada em flexao simples de baixo momento', () {
      final res = _calcularPadrao(
        nskKN: 0.0,
        mskKNm: 5.0,
        wkLimMm: 0.3,
      );

      expect(res.caso, 'Flexão Simples');
      expect(res.alphaMr, 1.5);
      expect(res.fissurada, isFalse);
      expect(res.estadoSecao, 'Seção Não Fissurada');
      expect(res.conclusao, 'Seção não fissurada');
      expect(res.wk1Mm, 0.0);
      expect(res.wk2Mm, 0.0);
      expect(res.sigmaS2Text, 'Não considera armadura de compressão');
      expect(res.i2Cm4, closeTo(208333.33, 1e-6));
    });

    test('calcula abertura de fissuras no modo Conjunto quando fissurada', () {
      final res = _calcularPadrao(
        nskKN: 0.0,
        mskKNm: 150.0,
        tipoVerificacao: 'Conjunto',
        wkLimMm: 0.3,
        as1Cm2: 12.31,
        acrTotalCm2: 300.0,
      );

      expect(res.fissurada, isTrue);
      expect(res.estadoSecao, 'Seção Fissurada');
      expect(res.asICm2, closeTo(12.31, 1e-9));
      expect(res.acrICm2, closeTo(300.0, 1e-9));
      expect(res.sigmaSiMPa, closeTo(res.sigmaS1MPa, 1e-9));
      expect(res.wk1Mm, greaterThan(0.0));
      expect(res.wk2Mm, greaterThan(0.0));
      expect(res.conclusao, isNot('Seção não fissurada'));
    });

    test('seleciona camada ativa no modo Camada e aplica fallback se ausente', () {
      final resCam2 = _calcularPadrao(
        mskKNm: 150.0,
        tipoVerificacao: 'Camada',
        camadaSel: 2,
      );
      expect(resCam2.phiWkMm, 20.0);
      expect(resCam2.asICm2, closeTo(6.28, 1e-9));
      expect(resCam2.acrICm2, closeTo(120.0, 1e-9));
      expect(resCam2.ycWkCm, closeTo(9.8, 1e-9));

      final resFallback = _calcularPadrao(
        mskKNm: 150.0,
        tipoVerificacao: 'Camada',
        camadaSel: 7,
      );
      expect(resFallback.phiWkMm, 16.0);
    });

    test('identifica Flexo Compressao e Flexo Tracao em secao retangular', () {
      final compressao = _calcularPadrao(
        geo: 'Seção Retangular',
        nskKN: 180.0,
        mskKNm: 90.0,
      );
      expect(compressao.caso, 'Flexo Compressão');
      expect(compressao.x2Cm, greaterThan(0.0));

      final tracao = _calcularPadrao(
        geo: 'Seção Retangular',
        nskKN: -120.0,
        mskKNm: 80.0,
      );
      expect(tracao.caso, 'Flexo Tração');
    });

    test('aplica alphaMr especifico para Secao Te e Secao Te Invertido', () {
      final secaoTe = _calcularPadrao(
        geo: 'Seção Tê',
        mskKNm: 60.0,
        bfCm: 80.0,
        hfCm: 12.0,
      );
      expect(secaoTe.caso, 'Flexão Simples');
      expect(secaoTe.alphaMr, 1.2);

      final secaoTeInv = _calcularPadrao(
        geo: 'Seção Tê Invertido',
        mskKNm: -60.0,
        bfCm: 80.0,
        hfCm: 12.0,
      );
      expect(secaoTeInv.alphaMr, 1.3);
    });

    test('trata lista vazia de camadas ativas sem quebrar', () {
      final res = _calcularPadrao(
        mskKNm: 150.0,
        tipoVerificacao: 'Camada',
        camadasTracionadasAtivas: const [],
      );

      expect(res.phiWkMm, 0.0);
      expect(res.asICm2, 0.0);
      expect(res.acrICm2, 0.0);
      expect(res.wk1Mm, 0.0);
      expect(res.wk2Mm, 0.0);
    });
  });
}