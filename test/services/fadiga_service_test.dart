import 'dart:math';

import 'package:dimis/services/fadiga_service.dart';
import 'package:flutter_test/flutter_test.dart';

ResultadosFadiga _calcularPadrao({
  double mFadMaxKNm = 80.0,
  double mFadMinKNm = 40.0,
  double alphaE = 15.0,
  double vFadMaxKN = 90.0,
  double vFadMinKN = 30.0,
  double fydMPa = 500.0 / 1.15,
  String geo = 'Seção Retangular',
  double bwCm = 25.0,
  double bfCm = 0.0,
  double hfCm = 0.0,
  double dCm = 45.0,
  int modeloCalculo = 1,
  double thetaGraus = 45.0,
  double vc1KN = 40.0,
  double asTracionadaCm2 = 10.0,
  double aswTransCm2PorM = 8.0,
  double deltaFsdFadLongMPa = 85.0,
  double deltaFsdFadTransMPa = 85.0,
}) {
  return FadigaService.calcular(
    mFadMaxKNm: mFadMaxKNm,
    mFadMinKNm: mFadMinKNm,
    alphaE: alphaE,
    vFadMaxKN: vFadMaxKN,
    vFadMinKN: vFadMinKN,
    fydMPa: fydMPa,
    geo: geo,
    bwCm: bwCm,
    bfCm: bfCm,
    hfCm: hfCm,
    dCm: dCm,
    modeloCalculo: modeloCalculo,
    thetaGraus: thetaGraus,
    vc1KN: vc1KN,
    asTracionadaCm2: asTracionadaCm2,
    aswTransCm2PorM: aswTransCm2PorM,
    deltaFsdFadLongMPa: deltaFsdFadLongMPa,
    deltaFsdFadTransMPa: deltaFsdFadTransMPa,
  );
}

void main() {
  group('FadigaService.calcular', () {
    test('calcula tensoes e verificacoes longitudinais e transversais no modelo 1', () {
      final res = _calcularPadrao(
        mFadMaxKNm: 80.0,
        mFadMinKNm: 40.0,
        vFadMaxKN: 90.0,
        vFadMinKN: 30.0,
        modeloCalculo: 1,
        thetaGraus: 45.0,
        vc1KN: 40.0,
        deltaFsdFadLongMPa: 500.0,
        deltaFsdFadTransMPa: 500.0,
      );

      expect(res.classificacaoSecao, 'Seção Retangular');
      expect(res.x2Cm, greaterThan(0.0));
      expect(res.i2Cm4, greaterThan(0.0));
      expect(res.z2Cm, greaterThan(0.0));

      expect(res.sigmaSMaxLongMPa, greaterThan(res.sigmaSMinLongMPa));
      expect(
        res.deltaSigmaSLongMPa,
        closeTo(res.sigmaSMaxLongMPa - res.sigmaSMinLongMPa, 1e-9),
      );
      expect(res.verificacaoLong, 'OK');

      expect(res.vcFadKN, closeTo(20.0, 1e-9));
      expect(res.thetaCorrGraus, closeTo(45.0, 1e-9));
      expect(res.vswMaxKN, closeTo(70.0, 1e-9));
      expect(res.vswMinKN, closeTo(10.0, 1e-9));
      expect(res.sigmaSMaxTransMPa, greaterThan(res.sigmaSMinTransMPa));
      expect(res.verificacaoTrans, 'OK');
    });

    test('aplica correcao de theta no modelo 2', () {
      final res = _calcularPadrao(
        modeloCalculo: 2,
        thetaGraus: 35.0,
      );

      final expectedGraus =
          atan(sqrt(tan(35.0 * pi / 180.0))) * 180.0 / pi;
      expect(res.thetaCorrGraus, closeTo(expectedGraus, 1e-9));
    });

    test('classifica Secao Te Falsa e Secao Te Verdadeira conforme x2 e hf', () {
      final teFalsa = _calcularPadrao(
        geo: 'Seção Tê',
        mFadMaxKNm: 90.0,
        bwCm: 20.0,
        bfCm: 80.0,
        hfCm: 30.0,
        dCm: 54.0,
        asTracionadaCm2: 8.0,
      );
      expect(teFalsa.classificacaoSecao, 'Seção Tê Falsa');

      final teVerdadeira = _calcularPadrao(
        geo: 'Seção Tê',
        mFadMaxKNm: 250.0,
        bwCm: 20.0,
        bfCm: 80.0,
        hfCm: 8.0,
        dCm: 54.0,
        asTracionadaCm2: 20.0,
      );
      expect(teVerdadeira.classificacaoSecao, 'Seção Tê Verdadeira');
    });

    test('limita tensoes longitudinais a fyd e reprova variacoes acima do limite', () {
      final res = _calcularPadrao(
        mFadMaxKNm: 5000.0,
        mFadMinKNm: 10.0,
        vFadMaxKN: 2000.0,
        vFadMinKN: 0.0,
        fydMPa: 434.78,
        deltaFsdFadLongMPa: 85.0,
        deltaFsdFadTransMPa: 85.0,
      );

      expect(res.sigmaSMaxLongMPa, closeTo(434.78, 1e-9));
      expect(res.verificacaoLong, 'Reprovada');
      expect(res.verificacaoTrans, 'Reprovada');
    });

    test('zera vsw quando esforcos cortantes estao abaixo de vcFad', () {
      final res = _calcularPadrao(
        vFadMaxKN: -15.0,
        vFadMinKN: 10.0,
        vc1KN: 40.0, // vcFad = 20.0 kN
      );

      expect(res.vswMaxKN, 0.0);
      expect(res.vswMinKN, 0.0);
      expect(res.sigmaSMaxTransMPa, 0.0);
      expect(res.sigmaSMinTransMPa, 0.0);
      expect(res.verificacaoTrans, 'OK');
    });
  });
}