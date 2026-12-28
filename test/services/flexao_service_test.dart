import 'dart:math';

import 'package:dimis/services/flexao_service.dart';
import 'package:flutter_test/flutter_test.dart';

ResultadosFlexao _calcularPadrao({
  double delta = 1.0,
  double nsdKN = 0.0,
  double msdKNm = 120.0,
  bool considerarArmMinPilar = false,
  int fck = 30,
  double fcdMPa = 30.0 / 1.4,
  double fctkSupMPa = 3.77,
  double fydMPa = 500.0 / 1.15,
  double esMPa = 210000.0,
  double alphaC = 0.85,
  double etaC = 1.0,
  double lambda = 0.8,
  double epsC2PorMil = 2.0,
  double epsCuPorMil = 3.5,
  double epsYdPorMil = -2.0704,
  double rhoMinPorCento = 0.15,
  String tipoElemento = 'Viga',
  String geo = 'Seção Retangular',
  double bwCm = 20.0,
  double bfCm = 0.0,
  double hCm = 50.0,
  double hfCm = 0.0,
  double dCm = 45.0,
  double dLinhaCm = 5.0,
  double acCm2 = 1000.0,
  double acRCm2 = 1000.0,
  double ycgCm = 25.0,
  double ycgRCm = 25.0,
  double w0SupCm3 = 8333.33,
  double w0InfCm3 = 8333.33,
}) {
  return FlexaoService.calcular(
    delta: delta,
    nsdKN: nsdKN,
    msdKNm: msdKNm,
    considerarArmMinPilar: considerarArmMinPilar,
    fck: fck,
    fcdMPa: fcdMPa,
    fctkSupMPa: fctkSupMPa,
    fydMPa: fydMPa,
    esMPa: esMPa,
    alphaC: alphaC,
    etaC: etaC,
    lambda: lambda,
    epsC2PorMil: epsC2PorMil,
    epsCuPorMil: epsCuPorMil,
    epsYdPorMil: epsYdPorMil,
    rhoMinPorCento: rhoMinPorCento,
    tipoElemento: tipoElemento,
    geo: geo,
    bwCm: bwCm,
    bfCm: bfCm,
    hCm: hCm,
    hfCm: hfCm,
    dCm: dCm,
    dLinhaCm: dLinhaCm,
    acCm2: acCm2,
    acRCm2: acRCm2,
    ycgCm: ycgCm,
    ycgRCm: ycgRCm,
    w0SupCm3: w0SupCm3,
    w0InfCm3: w0InfCm3,
  );
}

void main() {
  group('FlexaoService.calcular', () {
    test('calcula flexao simples em secao retangular no dominio esperado', () {
      final res = _calcularPadrao(msdKNm: 120.0);

      expect(res.msdAbsKNm, 120.0);
      expect(res.eCm, 0.0);
      expect(res.nu, 0.0);
      expect(res.sc, 'Seção Retangular');
      expect(res.betaLimDuct, closeTo(0.45, 1e-9));
      expect(res.xCm, greaterThan(0.0));
      expect(res.as1, greaterThan(0.0));
      expect(res.as1Efetivo, greaterThanOrEqualTo(res.as1));
      expect(res.as1Efetivo, greaterThanOrEqualTo(res.asMin));
      expect(res.asMax, closeTo(40.0, 1e-9));
      expect(res.alertaAsMax, isFalse);
      expect(res.verificacao, 'Ductilidade atendida');
      expect(res.erroDeformacao, isFalse);
      expect(res.msdMinKNm, closeTo((0.8 * 8333.33 * 0.377) / 100.0, 1e-4));
    });

    test('trata secao Te com momento negativo como retangular de mesa tracionada e aplica asMin em As2', () {
      final res = _calcularPadrao(
        geo: 'Seção Tê',
        msdKNm: -110.0,
        bwCm: 20.0,
        bfCm: 80.0,
        hCm: 60.0,
        hfCm: 12.0,
        dCm: 54.0,
        dLinhaCm: 6.0,
        acCm2: 1536.0,
        acRCm2: 1200.0,
        ycgCm: 38.0,
        ycgRCm: 30.0,
        w0SupCm3: 15000.0,
        w0InfCm3: 12000.0,
      );

      expect(res.msdAbsKNm, 110.0);
      expect(res.sc, 'Seção Retangular (mesa tracionada)');
      expect(res.as2Efetivo, greaterThanOrEqualTo(res.asMin));
      expect(res.as1Efetivo, greaterThanOrEqualTo(0.0));
      expect(res.alertaAsMax, isFalse);
      expect(res.msdMinKNm, closeTo((0.8 * 15000.0 * 0.377) / 100.0, 1e-4));
    });

    test('calcula secao Te Invertido com momento negativo usando mesa comprimida', () {
      final res = _calcularPadrao(
        geo: 'Seção Tê Invertido',
        msdKNm: -180.0,
        bwCm: 20.0,
        bfCm: 70.0,
        hCm: 60.0,
        hfCm: 12.0,
        dCm: 54.0,
        dLinhaCm: 6.0,
        acCm2: 1560.0,
        acRCm2: 1200.0,
        ycgCm: 20.0,
        ycgRCm: 30.0,
        w0SupCm3: 14000.0,
        w0InfCm3: 16000.0,
      );

      expect(res.sc, 'Seção Tê Invertido');
      expect(res.betaF, closeTo(0.2, 1e-9));
      expect(res.betaW, closeTo(3.5, 1e-9));
      expect(res.as2Efetivo, greaterThanOrEqualTo(res.asMin));
      expect(res.msdMinKNm, closeTo((0.8 * 14000.0 * 0.377) / 100.0, 1e-4));
    });

    test('calcula armadura de pele apenas para viga com h > 60 cm limitada a 5 cm2/m', () {
      final vigaAlta = _calcularPadrao(
        tipoElemento: 'Viga',
        bwCm: 30.0,
        hCm: 120.0,
        dCm: 114.0,
        acCm2: 3600.0,
        acRCm2: 3600.0,
        ycgCm: 60.0,
        ycgRCm: 60.0,
      );
      // 0.001 * 3600 = 3.6 cm²; 5 * 1.2 = 6.0 cm² -> min é 3.6
      expect(vigaAlta.asPele, closeTo(3.6, 1e-9));

      final vigaMuitoAlta = _calcularPadrao(
        tipoElemento: 'Viga',
        bwCm: 60.0,
        hCm: 120.0,
        dCm: 114.0,
        acCm2: 7200.0,
        acRCm2: 7200.0,
        ycgCm: 60.0,
        ycgRCm: 60.0,
      );
      // 0.001 * 7200 = 7.2 cm²; 5 * 1.2 = 6.0 cm² -> limitado a 6.0
      expect(vigaMuitoAlta.asPele, closeTo(6.0, 1e-9));

      final lajeAlta = _calcularPadrao(
        tipoElemento: 'Laje',
        bwCm: 100.0,
        hCm: 80.0,
        dCm: 75.0,
        acCm2: 8000.0,
        acRCm2: 8000.0,
        ycgCm: 40.0,
        ycgRCm: 40.0,
      );
      expect(lajeAlta.asPele, 0.0);
    });

    test('aplica armadura minima de pilar quando habilitada com compressao', () {
      final semPilar = _calcularPadrao(
        nsdKN: 600.0,
        msdKNm: 30.0,
        considerarArmMinPilar: false,
      );
      final comPilar = _calcularPadrao(
        nsdKN: 600.0,
        msdKNm: 30.0,
        considerarArmMinPilar: true,
      );

      expect(comPilar.asMin, greaterThanOrEqualTo(semPilar.asMin));
      expect(comPilar.asMin, greaterThanOrEqualTo(0.004 * 1000.0));
      expect(max(comPilar.as1Efetivo, comPilar.as2Efetivo), greaterThanOrEqualTo(comPilar.asMin));
    });

    test('aplica limites de ductilidade para fck > 50 e delta < 0.75', () {
      final baixaDuct = _calcularPadrao(
        delta: 0.6,
        fck: 60,
        msdKNm: 80.0,
      );
      expect(baixaDuct.betaLimDuct, closeTo(0.15, 1e-9));
    });

    test('trava linha neutra em yLim, ativa armadura dupla e dispara alertaAsMax quando excede asMax', () {
      final res = _calcularPadrao(
        delta: 0.75,
        fck: 30,
        msdKNm: 2000.0,
        bwCm: 20.0,
        hCm: 40.0,
        dCm: 36.0,
        acCm2: 800.0,
        acRCm2: 800.0,
      );

      expect(res.zona, 'C');
      expect(res.xCm, closeTo(res.betaXLim * 40.0, 1e-9));
      expect(res.tipoArmacao, 'Armadura Dupla');
      expect(res.as2, greaterThan(0.0));
      expect(res.as1Efetivo + res.as2Efetivo, greaterThan(res.asMax));
      expect(res.alertaAsMax, isTrue);
      expect(res.verificacao, 'Ductilidade atendida');
    });
  });
}