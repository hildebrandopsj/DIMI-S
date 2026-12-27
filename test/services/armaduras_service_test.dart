import 'dart:math';

import 'package:dimis/services/armaduras_service.dart';
import 'package:flutter_test/flutter_test.dart';

ResultadosArmaduras _calcularPadrao({
  double phiTMm = 6.3,
  int numRamos = 2,
  double espacamentoCm = 12.0,
  String posTracionadaSel = 'Inferior',
  double phiPeleMm = 10.0,
  int qtdPele = 4,
  String geo = 'Seção Retangular',
  double hCm = 50.0,
  double msdKNm = 120.0,
  double as1FCm2 = 6.0,
  double as2FCm2 = 0.0,
  double asMinCm2 = 2.0,
  double asPeleCm2 = 0.0,
  double sMaxCm = 20.0,
  double aswCm2PorM = 5.0,
  double aswMinCm2PorM = 2.0,
  double a90Cm2PorM = 1.5,
  double a90MinCm2PorM = 0.5,
  double aslCm2PorM = 3.0,
  double aslMinCm2PorM = 1.0,
  double bsCm = 22.0,
  double hsCm = 42.0,
  double ueCm = 128.0,
  double as1RealCm2 = 12.0,
  double as2RealCm2 = 8.0,
  double ycgPCm = 4.5,
  double ycgNCm = 4.2,
  double ypMinCm = 4.5,
  double ypMaxCm = 4.5,
  double ynMinCm = 4.2,
  double ynMaxCm = 4.2,
}) {
  return ArmadurasService.calcular(
    phiTMm: phiTMm,
    numRamos: numRamos,
    espacamentoCm: espacamentoCm,
    posTracionadaSel: posTracionadaSel,
    phiPeleMm: phiPeleMm,
    qtdPele: qtdPele,
    geo: geo,
    hCm: hCm,
    msdKNm: msdKNm,
    as1FCm2: as1FCm2,
    as2FCm2: as2FCm2,
    asMinCm2: asMinCm2,
    asPeleCm2: asPeleCm2,
    sMaxCm: sMaxCm,
    aswCm2PorM: aswCm2PorM,
    aswMinCm2PorM: aswMinCm2PorM,
    a90Cm2PorM: a90Cm2PorM,
    a90MinCm2PorM: a90MinCm2PorM,
    aslCm2PorM: aslCm2PorM,
    aslMinCm2PorM: aslMinCm2PorM,
    bsCm: bsCm,
    hsCm: hsCm,
    ueCm: ueCm,
    as1RealCm2: as1RealCm2,
    as2RealCm2: as2RealCm2,
    ycgPCm: ycgPCm,
    ycgNCm: ycgNCm,
    ypMinCm: ypMinCm,
    ypMaxCm: ypMaxCm,
    ynMinCm: ynMinCm,
    ynMaxCm: ynMaxCm,
  );
}

void main() {
  group('ArmadurasService.calcular', () {
    test('calcula armaduras com Msd positivo (face inferior tracionada)', () {
      final res = _calcularPadrao(
        msdKNm: 120.0,
        phiTMm: 8.0,
        numRamos: 2,
        espacamentoCm: 10.0,
        hCm: 50.0,
        as1RealCm2: 14.0,
        as2RealCm2: 10.0,
        ycgPCm: 4.5,
        ycgNCm: 4.0,
      );

      final expectedAsd = 0.25 * pow(0.80, 2) * pi;
      final expectedAsdT = ((expectedAsd * 2) / 10.0) * 100.0;

      expect(res.asdTCm2PorM, closeTo(expectedAsdT, 1e-6));
      expect(res.asRamoCm2PorM, closeTo(expectedAsdT / 2, 1e-6));
      expect(res.a90NecCm2PorM, closeTo(5.0 / 2 + 1.5, 1e-9));
      expect(res.verifTransversal, 'Aprovada');

      expect(res.posTracionada, 'Inferior');
      expect(res.opcoesPosicao, ['Inferior']);
      expect(res.ycgCm, 4.5);
      expect(res.d1Cm, 45.5);
      expect(res.as1EfetivoCm2, 14.0);

      expect(res.posComprimida, 'Superior');
      expect(res.d2Cm, 4.0);
      expect(res.as2EfetivoCm2, 10.0);

      // h <= 60 cm -> aslNecCm2 = 0 e parcela de torcao usa 0.5 * ueM * asl
      expect(res.aslNecCm2, 0.0);
      expect(res.verifLateral, 'Aprovada');
    });

    test('inverte posicoes e areas quando Msd e negativo', () {
      final res = _calcularPadrao(
        msdKNm: -90.0,
        as1RealCm2: 6.0,
        as2RealCm2: 18.0,
        ycgPCm: 5.0,
        ycgNCm: 4.2,
      );

      expect(res.posTracionada, 'Superior');
      expect(res.opcoesPosicao, ['Superior']);
      expect(res.ycgCm, 4.2);
      expect(res.d1Cm, 45.8);
      expect(res.as1EfetivoCm2, 18.0);

      expect(res.posComprimida, 'Inferior');
      expect(res.d2Cm, 5.0);
      expect(res.as2EfetivoCm2, 6.0);
    });

    test('reprova transversal por area insuficiente e por espacamento acima de sMax', () {
      final areaInsuf = _calcularPadrao(
        phiTMm: 5.0,
        espacamentoCm: 20.0,
        aswCm2PorM: 50.0,
      );
      expect(areaInsuf.verifTransversal, 'Reprovada');

      final espacAlto = _calcularPadrao(
        phiTMm: 10.0,
        numRamos: 2,
        espacamentoCm: 25.0,
        sMaxCm: 20.0,
        aswCm2PorM: 2.0,
        aswMinCm2PorM: 1.0,
        a90Cm2PorM: 0.5,
      );
      expect(espacAlto.verifTransversal, 'Reprovada — espaçamento acima de s,máx');
    });

    test('sinaliza verificacao de escoamento quando camadas ficam distantes do ycg', () {
      final res = _calcularPadrao(
        hCm: 50.0,
        ycgPCm: 10.0,
        ypMinCm: 3.0, // diferença 7.0 > 0.1 * 50 = 5.0
        ypMaxCm: 10.0,
        as1RealCm2: 20.0,
      );

      expect(res.verifTracionada, 'Verificar o escoamento das armaduras');
    });

    test('calcula armadura lateral de torcao e reprova quando insuficiente em h > 60 cm', () {
      final aprovado = _calcularPadrao(
        hCm: 80.0,
        phiPeleMm: 16.0,
        qtdPele: 6,
        aslCm2PorM: 4.0,
        hsCm: 70.0,
      );
      expect(aprovado.aslNecCm2, closeTo(0.7 * 4.0, 1e-9));
      expect(aprovado.verifLateral, 'Aprovada');

      final reprovado = _calcularPadrao(
        hCm: 80.0,
        phiPeleMm: 6.3,
        qtdPele: 2,
        aslCm2PorM: 10.0,
        hsCm: 70.0,
      );
      expect(reprovado.verifLateral, 'Reprovada');
    });
  });
}