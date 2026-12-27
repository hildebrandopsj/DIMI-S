import 'dart:math';

import 'package:dimis/services/torcao_service.dart';
import 'package:flutter_test/flutter_test.dart';

ResultadosTorcao _calcularPadrao({
  double tsdKNm = 40.0,
  int indiceHe = 0,
  double bwCm = 30.0,
  double hCm = 50.0,
  double acRCm2 = 1500.0,
  double uCm = 160.0,
  double cCm = 3.0,
  double phiTMm = 6.3,
  double phiLMm = 12.5,
  double alphaV2 = 0.88,
  double fcdMPa = 30.0 / 1.4,
  double fctmMPa = 2.90,
  double fykMPa = 500.0,
  double fydMPa = 500.0 / 1.15,
  double fywdMPa = 500.0 / 1.15,
  double thetaGraus = 45.0,
  double vsdVrd2Percent = 25.0,
  double aswCm2PorM = 4.0,
  int numRamos = 2,
  double asPeleCm2 = 0.0,
}) {
  return TorcaoService.calcular(
    tsdKNm: tsdKNm,
    indiceHe: indiceHe,
    bwCm: bwCm,
    hCm: hCm,
    acRCm2: acRCm2,
    uCm: uCm,
    cCm: cCm,
    phiTMm: phiTMm,
    phiLMm: phiLMm,
    alphaV2: alphaV2,
    fcdMPa: fcdMPa,
    fctmMPa: fctmMPa,
    fykMPa: fykMPa,
    fydMPa: fydMPa,
    fywdMPa: fywdMPa,
    thetaGraus: thetaGraus,
    vsdVrd2Percent: vsdVrd2Percent,
    aswCm2PorM: aswCm2PorM,
    numRamos: numRamos,
    asPeleCm2: asPeleCm2,
  );
}

void main() {
  group('TorcaoService.calcular', () {
    test('calcula parede equivalente, TRd2, armaduras e interacao em viga <= 60 cm', () {
      final res = _calcularPadrao(
        tsdKNm: -40.0, // deve usar valor absoluto
        bwCm: 30.0,
        hCm: 50.0,
        acRCm2: 1500.0,
        uCm: 160.0,
        cCm: 3.0,
        phiTMm: 6.3,
        phiLMm: 12.5,
        thetaGraus: 45.0,
        vsdVrd2Percent: 20.0,
        aswCm2PorM: 6.0,
        numRamos: 2,
        asPeleCm2: 1.5,
      );

      // c1 = 3.0 + 0.63 + 0.625 = 4.255 cm; 2*c1 = 8.51 cm; Ac/u = 9.375 cm
      expect(res.c1Cm, closeTo(4.255, 1e-6));
      expect(res.doisC1Cm, closeTo(8.51, 1e-6));
      expect(res.aSobreUCm, closeTo(9.375, 1e-6));
      expect(res.opcoesHe.length, 2);
      expect(res.heCm, closeTo(9.375, 1e-6));

      final bs = 30.0 - 9.375;
      final hs = 50.0 - 9.375;
      expect(res.aeCm2, closeTo(bs * hs, 1e-6));
      expect(res.ueCm, closeTo(2.0 * (bs + hs), 1e-6));

      final expectedTrd2KNm =
          (0.50 * 0.88 * (30.0 / 1.4 / 10.0) * (bs * hs) * 9.375 * sin(pi / 2.0)) /
              100.0;
      expect(res.trd2KNm, closeTo(expectedTrd2KNm, 1e-6));
      expect(res.somaInteracaoPercent, closeTo(20.0 + res.tsdTrd2Percent, 1e-6));
      expect(res.condicaoSecao, 'Aprovada');

      expect(res.a90PorRamo, greaterThan(0.0));
      expect(res.a90MaisAswPorRamo, closeTo(res.a90PorRamo + 3.0, 1e-9));
      expect(res.asl, greaterThan(0.0));
      expect(res.aslVert, 0.0); // h <= 60 cm
      expect(res.aslHoriz, closeTo(0.5 * (res.ueCm / 100.0) * res.asl, 1e-9));
      expect(res.asPele, 1.5);
    });

    test('permite selecionar segunda opcao de he (2*c1) e clamp de indice', () {
      final resHe1 = _calcularPadrao(indiceHe: 1);
      expect(resHe1.heCm, closeTo(resHe1.doisC1Cm, 1e-9));

      final resClamp = _calcularPadrao(indiceHe: 99);
      expect(resClamp.heCm, closeTo(resHe1.doisC1Cm, 1e-9));
    });

    test('calcula distribuicoes horizontal e vertical para viga com h > 60 cm', () {
      final res = _calcularPadrao(
        bwCm: 35.0,
        hCm: 80.0,
        acRCm2: 2800.0,
        uCm: 230.0,
      );

      expect(res.aslHoriz, closeTo((res.bsCm / 100.0) * res.asl, 1e-9));
      expect(res.aslVert, closeTo((res.hsCm / 100.0) * res.asl, 1e-9));
    });

    test('reprova secao quando soma da interacao excede 100%', () {
      final res = _calcularPadrao(
        tsdKNm: 500.0,
        vsdVrd2Percent: 80.0,
      );

      expect(res.somaInteracaoPercent, greaterThan(100.0));
      expect(res.condicaoSecao, 'Reprovada');
    });

    test('zera minimos e protege dimensoes vazadas quando Tsd = 0 ou Ac/u < 2*c1', () {
      final zeroTsd = _calcularPadrao(tsdKNm: 0.0);
      expect(zeroTsd.a90MinPorRamo, 0.0);
      expect(zeroTsd.aslMin, 0.0);
      expect(zeroTsd.aslHorizMin, 0.0);
      expect(zeroTsd.aslVertMin, 0.0);

      final secaoEstreita = _calcularPadrao(
        bwCm: 15.0,
        hCm: 30.0,
        acRCm2: 450.0,
        uCm: 90.0, // Ac/u = 5.0 < 2*c1
        cCm: 4.0,
      );
      expect(secaoEstreita.opcoesHe.length, 1);
      expect(secaoEstreita.aeCm2, greaterThanOrEqualTo(0.0));
      expect(secaoEstreita.ueCm, greaterThanOrEqualTo(0.0));
    });
  });
}