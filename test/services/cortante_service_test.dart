import 'dart:math';

import 'package:dimis/services/cortante_service.dart';
import 'package:flutter_test/flutter_test.dart';

ResultadosCortante _calcularPadrao({
  double vsdKN = 120.0,
  double ncpKN = 0.0,
  int modeloCalculo = 1,
  double thetaGraus = 35.0,
  double alphaGraus = 90.0,
  bool considerarVc = true,
  String tipoArmadura = 'Estribos',
  double gammaC = 1.4,
  double gammaS = 1.15,
  double fck = 30.0,
  double fcdMPa = 30.0 / 1.4,
  double fctmMPa = 2.90,
  double fctdMPa = 1.45,
  double alphaV2 = 0.88,
  String tipoElemento = 'Viga',
  String dominio = '3',
  double bwCm = 20.0,
  double hCm = 50.0,
  double dCm = 45.0,
  double acCm2 = 1000.0,
  double as1Cm2 = 6.0,
}) {
  return CortanteService.calcular(
    vsdKN: vsdKN,
    ncpKN: ncpKN,
    modeloCalculo: modeloCalculo,
    thetaGraus: thetaGraus,
    alphaGraus: alphaGraus,
    considerarVc: considerarVc,
    tipoArmadura: tipoArmadura,
    gammaC: gammaC,
    gammaS: gammaS,
    fck: fck,
    fcdMPa: fcdMPa,
    fctmMPa: fctmMPa,
    fctdMPa: fctdMPa,
    alphaV2: alphaV2,
    tipoElemento: tipoElemento,
    dominio: dominio,
    bwCm: bwCm,
    hCm: hCm,
    dCm: dCm,
    acCm2: acCm2,
    as1Cm2: as1Cm2,
  );
}

void main() {
  group('CortanteService.calcular', () {
    test('calcula viga no modelo 1 com theta fixo em 45 graus e sem VRd1', () {
      final res = _calcularPadrao(
        vsdKN: 120.0,
        modeloCalculo: 1,
        thetaGraus: 30.0, // deve ser ignorado no modelo 1
        tipoElemento: 'Viga',
      );

      expect(res.vrd1, isNull);
      expect(res.vrd1Text, 'Parâmetro disponível apenas para lajes');
      expect(res.vsdVrd1Text, '-');
      expect(res.dispensaText, '-');

      final expectedVrd2 =
          0.54 * 0.88 * (30.0 / 1.4 / 10.0) * 20.0 * 45.0 * 0.5 * 1.0;
      expect(res.vrd2, closeTo(expectedVrd2, 1e-6));
      expect(res.condicaoSecao, 'Aprovada');
      expect(res.vc1, closeTo(res.vc0, 1e-9));
      expect(res.fywkEfetivoMPa, 500.0);
      expect(res.fywdMPa, closeTo(500.0 / 1.15, 1e-9));
      expect(res.vsw, closeTo(max(0.0, 120.0 - res.vc0), 1e-9));
      expect(res.al, closeTo(45.0, 1e-9));
    });

    test('aplica modelo 2 com theta clampado entre 30 e 45 graus e decalagem', () {
      final resBaixo = _calcularPadrao(
        vsdKN: 220.0,
        modeloCalculo: 2,
        thetaGraus: 20.0, // clamp para 30°
      );
      final resAlto = _calcularPadrao(
        vsdKN: 220.0,
        modeloCalculo: 2,
        thetaGraus: 60.0, // clamp para 45°
      );

      // Com sin²(theta)*cot(theta) = 0.5*sin(2*theta), 30° fica abaixo de 45°
      expect(resBaixo.vrd2, lessThan(resAlto.vrd2));
      expect(resBaixo.vrd2, closeTo(396.83758359699505, 1e-6));
      expect(resBaixo.vc1, lessThanOrEqualTo(resBaixo.vc0));
      expect(
        resBaixo.al,
        closeTo(max(0.5 * 45.0 * (1.0 / tan(30.0 * pi / 180.0)), 0.5 * 45.0), 1e-6),
      );
    });

    test('zera vc0 quando dominio e 1 ou quando considerarVc e false', () {
      final dom1 = _calcularPadrao(dominio: '1', considerarVc: true);
      final semVc = _calcularPadrao(dominio: '3', considerarVc: false);

      expect(dom1.vc0, 0.0);
      expect(dom1.vc1, 0.0);
      expect(semVc.vc0, 0.0);
      expect(semVc.vc1, 0.0);
    });

    test('calcula VRd1 e fywk efetivo para laje dentro da NBR 6118 (h <= 60 cm)', () {
      final lajeLeve = _calcularPadrao(
        tipoElemento: 'Laje',
        tipoArmadura: 'Estribos',
        bwCm: 100.0,
        hCm: 20.0,
        dCm: 17.0,
        acCm2: 2000.0,
        vsdKN: 10.0,
      );

      expect(lajeLeve.vrd1, isNotNull);
      expect(lajeLeve.vrd1!, greaterThan(0.0));
      expect(lajeLeve.dispensaText, 'Sim');
      expect(lajeLeve.al, closeTo(1.5 * 17.0, 1e-9));

      // Interpolação de fywk para h = 25 cm com Estribos (fMax = 287.5)
      final expectedFywk = 500.0 - ((500.0 - 287.5) / 20.0) * (35.0 - 25.0);
      final laje25 = _calcularPadrao(
        tipoElemento: 'Laje',
        tipoArmadura: 'Estribos',
        bwCm: 100.0,
        hCm: 25.0,
        dCm: 22.0,
        acCm2: 2500.0,
        vsdKN: 500.0,
      );
      expect(laje25.fywkEfetivoMPa, closeTo(expectedFywk, 1e-9));
      expect(laje25.dispensaText, 'Não');
    });

    test('calcula VRd1 para laje espessa (h > 60 cm) via Eurocode 2', () {
      final res = _calcularPadrao(
        tipoElemento: 'Laje',
        bwCm: 100.0,
        hCm: 80.0,
        dCm: 74.0,
        acCm2: 8000.0,
        ncpKN: -100.0, // ncp negativo deve ser tratado como 0
        vsdKN: 50.0,
      );

      expect(res.vrd1, isNotNull);
      expect(res.vrd1!, greaterThan(0.0));
      expect(res.fywkEfetivoMPa, 500.0);
    });

    test('reprova secao quando Vsd supera VRd2 e ajusta espacamentos maximos', () {
      final res = _calcularPadrao(
        vsdKN: 9999.0,
        bwCm: 20.0,
        hCm: 50.0,
        dCm: 45.0,
      );

      expect(res.condicaoSecao, 'Reprovada');
      expect(res.vsdVrd2Percent, greaterThan(100.0));
      expect(res.sMax, 13.5);
      expect(res.sRamosMax, 27.0);
    });
  });
}