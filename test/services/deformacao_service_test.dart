import 'package:dimis/services/deformacao_service.dart';
import 'package:flutter_test/flutter_test.dart';

ResultadosDeformacao _calcularPadrao({
  double mskKNm = 10.0,
  double lCm = 500.0,
  double limiteL = 250.0,
  double flechaElastCm = 0.5,
  String analiseComo = 'Peça',
  double tFinalMeses = 60.0,
  double tInicialMeses = 1.0,
  double fctmMPa = 2.90,
  double esMPa = 210000.0,
  double ecsMPa = 30672.0,
  String geo = 'Seção Retangular',
  double bwCm = 20.0,
  double bfCm = 0.0,
  double hfCm = 0.0,
  double dCm = 45.0,
  double i0Cm4 = 208333.33,
  double ycgCm = 25.0,
  double w0SupCm3 = 8333.33,
  double w0InfCm3 = 8333.33,
  double asTracionadaCm2 = 6.0,
  double asComprimidaCm2 = 2.0,
}) {
  return DeformacaoService.calcular(
    mskKNm: mskKNm,
    lCm: lCm,
    limiteL: limiteL,
    flechaElastCm: flechaElastCm,
    analiseComo: analiseComo,
    tFinalMeses: tFinalMeses,
    tInicialMeses: tInicialMeses,
    fctmMPa: fctmMPa,
    esMPa: esMPa,
    ecsMPa: ecsMPa,
    geo: geo,
    bwCm: bwCm,
    bfCm: bfCm,
    hfCm: hfCm,
    dCm: dCm,
    i0Cm4: i0Cm4,
    ycgCm: ycgCm,
    w0SupCm3: w0SupCm3,
    w0InfCm3: w0InfCm3,
    asTracionadaCm2: asTracionadaCm2,
    asComprimidaCm2: asComprimidaCm2,
  );
}

void main() {
  group('DeformacaoService.calcular', () {
    test('calcula secao nao fissurada com flecha diferida e aprovacao', () {
      final res = _calcularPadrao(
        mskKNm: 5.0,
        lCm: 500.0,
        limiteL: 250.0,
        flechaElastCm: 0.4,
      );

      expect(res.alphaMr, 1.5);
      expect(res.fissurada, isFalse);
      expect(res.estadoSecao, 'Seção Não Fissurada');
      expect(res.ieqCm4, closeTo(208333.33, 1e-6));
      expect(res.ieqSobreI0, closeTo(1.0, 1e-9));
      expect(res.flechaImediataCm, closeTo(0.4, 1e-9));
      expect(res.flechaDiferidaCm, closeTo(0.4 * (1.0 + res.alphaF), 1e-9));
      expect(res.flechaAdmissivelCm, closeTo(2.0, 1e-9));
      expect(res.verificacao, 'Aprovada');
    });

    test('aplica Branson com expoente 3 para Peca e 4 para Secao quando fissurada', () {
      const i0Ref = 208333.33;
      final peca = _calcularPadrao(
        mskKNm: 120.0,
        analiseComo: 'Peça',
        flechaElastCm: 0.8,
        i0Cm4: i0Ref,
      );
      final secao = _calcularPadrao(
        mskKNm: 120.0,
        analiseComo: 'Seção',
        flechaElastCm: 0.8,
        i0Cm4: i0Ref,
      );

      expect(peca.fissurada, isTrue);
      expect(peca.estadoSecao, 'Seção Fissurada');
      expect(peca.ieqCm4, lessThan(i0Ref));
      expect(peca.ieqCm4, greaterThanOrEqualTo(peca.i2Cm4));
      expect(secao.ieqCm4, lessThan(i0Ref));
      // Para mr/mcqp < 1, (mr/mcqp)^3 > (mr/mcqp)^4, logo Peça tem Ieq maior que Seção
      expect(peca.ieqCm4, greaterThan(secao.ieqCm4));
    });

    test('classifica Secao Te Falsa e Secao Te Verdadeira quando fissurada', () {
      final teFalsa = _calcularPadrao(
        geo: 'Seção Tê',
        mskKNm: 120.0,
        bwCm: 20.0,
        bfCm: 80.0,
        hfCm: 30.0, // x2 deve ficar <= hfCm
        dCm: 54.0,
        i0Cm4: 500000.0,
        ycgCm: 35.0,
        w0InfCm3: 10000.0,
        asTracionadaCm2: 6.0,
      );
      expect(teFalsa.classificacaoSecao, 'Seção Tê Falsa');

      final teVerdadeira = _calcularPadrao(
        geo: 'Seção Tê',
        mskKNm: 350.0,
        bwCm: 20.0,
        bfCm: 80.0,
        hfCm: 8.0, // x2 ultrapassa hfCm
        dCm: 54.0,
        i0Cm4: 500000.0,
        ycgCm: 35.0,
        w0InfCm3: 10000.0,
        asTracionadaCm2: 18.0,
      );
      expect(teVerdadeira.classificacaoSecao, 'Seção Tê Verdadeira');
    });

    test('calcula deltaXi zero quando tFinal <= tInicial e reduz alphaF com rhoLinha', () {
      final semDelta = _calcularPadrao(
        tFinalMeses: 3.0,
        tInicialMeses: 6.0,
      );
      expect(semDelta.deltaXi, 0.0);
      expect(semDelta.alphaF, 0.0);

      final baixaArm = _calcularPadrao(asComprimidaCm2: 0.0);
      final altaArm = _calcularPadrao(asComprimidaCm2: 12.0);
      expect(altaArm.rhoLinha, greaterThan(baixaArm.rhoLinha));
      expect(altaArm.alphaF, lessThan(baixaArm.alphaF));
    });

    test('reprova quando flecha diferida excede L / limiteL', () {
      final res = _calcularPadrao(
        mskKNm: 200.0,
        lCm: 600.0,
        limiteL: 500.0, // admissível = 1.2 cm
        flechaElastCm: 1.5,
      );

      expect(res.flechaAdmissivelCm, closeTo(1.2, 1e-9));
      expect(res.flechaDiferidaCm, greaterThan(1.2));
      expect(res.verificacao, 'Reprovada');
    });

    test('protege divisao por zero quando limiteL e zero', () {
      final res = _calcularPadrao(limiteL: 0.0);

      expect(res.flechaAdmissivelCm, 0.0);
      expect(res.flechaImediataCm.isFinite, isTrue);
      expect(res.flechaDiferidaCm.isFinite, isTrue);
    });
  });
}