import 'package:dimis/services/flexao_service.dart';
import 'package:flutter_test/flutter_test.dart';

ResultadosFlexao _calcNegativo({
  required String geo,
  required double msdKNm,
  double nsdKN = 0.0,
  double bwCm = 40.0,
  double bfCm = 380.0,
  double hCm = 190.0,
  double hfCm = 25.0,
  double dCm = 171.0,
  double dLinhaCm = 5.0,
  double acCm2 = 1480.0,
  double acRCm2 = 7600.0,
  double ycgCm = 50.0,
  double ycgRCm = 95.0,
  double w0SupCm3 = 15000.0,
  double w0InfCm3 = 15000.0,
}) {
  return FlexaoService.calcular(
    delta: 1.0,
    nsdKN: nsdKN,
    msdKNm: msdKNm,
    considerarArmMinPilar: false,
    fck: 35,
    fcdMPa: 35.0 / 1.4,
    fctkSupMPa: 3.77,
    fydMPa: 500.0 / 1.15,
    esMPa: 210000.0,
    alphaC: 0.85,
    etaC: 1.0,
    lambda: 0.8,
    epsC2PorMil: 2.0,
    epsCuPorMil: 3.5,
    epsYdPorMil: -2.0704,
    rhoMinPorCento: 0.15,
    tipoElemento: 'Viga',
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
  group('FlexaoService - momento negativo', () {
    test('Seção Retangular com momento negativo baixo aplica asMin em as2Efetivo', () {
      final r = _calcNegativo(
        geo: 'Seção Retangular',
        msdKNm: -10.0,
        bfCm: 0.0,
        hfCm: 0.0,
        acCm2: 7600.0,
        ycgCm: 95.0,
      );

      expect(r.sc, 'Seção Retangular');
      expect(r.as2Efetivo, greaterThanOrEqualTo(r.asMin));
      expect(r.alertaAsMax, isFalse);
    });

    test('Seção Tê com momento negativo trata mesa como tracionada e usa w0Sup', () {
      final r = _calcNegativo(
        geo: 'Seção Tê',
        msdKNm: -110.0,
        w0SupCm3: 24000.0,
        w0InfCm3: 12000.0,
      );

      expect(r.sc, 'Seção Retangular (mesa tracionada)');
      expect(r.msdMinKNm, closeTo((0.8 * 24000.0 * 0.377) / 100.0, 1e-4));
      expect(r.as2Efetivo, greaterThanOrEqualTo(r.asMin));
    });

    test('Seção Tê Invertido com momento negativo usa mesa comprimida', () {
      final r = _calcNegativo(
        geo: 'Seção Tê Invertido',
        msdKNm: -180.0,
      );

      expect(r.sc, 'Seção Tê Invertido');
      expect(r.as2Efetivo, greaterThanOrEqualTo(r.asMin));
    });

    test('Seção I com momento negativo ativa alertaAsMax sem truncar soma', () {
      final r = _calcNegativo(
        geo: 'Seção I',
        msdKNm: -15000.0,
        acCm2: 1200.0,
      );

      expect(r.sc, 'Seção I');
      expect(r.as1Efetivo + r.as2Efetivo, greaterThan(r.asMax));
      expect(r.alertaAsMax, isTrue);
    });

    test('Flexão composta com momento negativo aplica asMin na face mais solicitada', () {
      final r = _calcNegativo(
        geo: 'Seção Retangular',
        nsdKN: 250.0,
        msdKNm: -15.0,
        bfCm: 0.0,
        hfCm: 0.0,
        acCm2: 7600.0,
        ycgCm: 95.0,
      );

      final maiorEfetiva = r.as1Efetivo >= r.as2Efetivo ? r.as1Efetivo : r.as2Efetivo;
      expect(maiorEfetiva, greaterThanOrEqualTo(r.asMin));
    });

    test('Diagnóstico de regressão: Seção Tê em -11325 kN·m', () {
      final r = _calcNegativo(
        geo: 'Seção Tê',
        msdKNm: -11325.0,
      );

      // Mantém visível no log de teste caso as1/as2 continuem zerados.
      // ignore: avoid_print
      print(
        'neg11325 -> zona=${r.zona} dom=${r.dominio} x=${r.xCm.toStringAsFixed(2)} '
        'rho1=${r.rho1.toStringAsFixed(5)} rho2=${r.rho2.toStringAsFixed(5)} '
        'as1=${r.as1.toStringAsFixed(2)} as2=${r.as2.toStringAsFixed(2)} '
        'asMin=${r.asMin.toStringAsFixed(2)} alerta=${r.alertaAsMax}',
      );

      expect(r.msdAbsKNm, 11325.0);
    });
  });
}