import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:dimis/services/materiais_service.dart';

void main() {
  group('MateriaisService.calcular', () {
    test('calcula propriedades padrao para concreto <= 50 MPa e CA50', () {
      final res = MateriaisService.calcular(
        gammaS: 1.15,
        gammaC: 1.4,
        fck: 30,
        agregado: TipoAgregado.granito,
        acoFyk: ClasseAco.ca50,
        acoFywk: ClasseAco.ca50,
      );

      const expectedFcd = 30.0 / 1.4;
      const expectedAlphaV2 = 1.0 - (30.0 / 250.0);
      final expectedFctm = 0.3 * pow(30.0, 2.0 / 3.0).toDouble();
      final expectedEci = 1.0 * 5600.0 * sqrt(30.0);

      expect(res.fcd, closeTo(expectedFcd, 1e-9));
      expect(res.alphaV2, closeTo(expectedAlphaV2, 1e-9));
      expect(res.fcd1, closeTo(expectedFcd * expectedAlphaV2 * 0.85, 1e-9));
      expect(res.fcd2, closeTo(expectedFcd * expectedAlphaV2 * 0.60, 1e-9));
      expect(res.fcd3, closeTo(expectedFcd * expectedAlphaV2 * 0.72, 1e-9));

      expect(res.fctm, closeTo(expectedFctm, 1e-9));
      expect(res.fctkInf, closeTo(0.7 * expectedFctm, 1e-9));
      expect(res.fctkSup, closeTo(1.3 * expectedFctm, 1e-9));
      expect(res.fctd, closeTo((0.7 * expectedFctm) / 1.4, 1e-9));

      expect(res.alphaI, closeTo(0.8 + 0.2 * (30.0 / 80.0), 1e-9));
      expect(res.eci, closeTo(expectedEci, 1e-9));
      expect(res.ecs, closeTo(res.alphaI * expectedEci, 1e-9));
      expect(res.gc, closeTo(res.ecs / 2.4, 1e-9));
      expect(res.etaC, 1.0);

      expect(res.lambda, 0.8);
      expect(res.alphaC, 0.85);
      expect(res.epsC2, 2.0);
      expect(res.epsCu, 3.5);

      expect(res.fyd, closeTo(500.0 / 1.15, 1e-9));
      expect(res.fywd, closeTo(500.0 / 1.15, 1e-9));
      expect(res.es, 210000.0);
      expect(res.epsYd, closeTo(-(500.0 / 1.15) / 210000.0 * 1000.0, 1e-9));
      expect(res.rhoMin, 0.15);

      expect(res.bitolas.any((b) => b.diametroMm == 16.0), isTrue);
      expect(res.bitolas.any((b) => b.diametroMm == 3.4), isFalse);
      expect(res.bitolasEstribo.length, 10);
    });

    test('aplica formulas de concreto de alta resistencia (> 50 MPa) e etaC', () {
      final res = MateriaisService.calcular(
        gammaS: 1.15,
        gammaC: 1.4,
        fck: 70,
        agregado: TipoAgregado.basalto,
        acoFyk: ClasseAco.ca50,
        acoFywk: ClasseAco.ca25,
      );

      final expectedFctm = 2.12 * log(1.0 + 0.1 * (70.0 + 8.0));
      final expectedEci =
          1.2 * 21.5e3 * pow((70.0 / 10.0) + 1.25, 1.0 / 3.0).toDouble();
      final expectedEtaC = pow(40.0 / 70.0, 1.0 / 3.0).toDouble();
      final expectedLambda = 0.8 - ((70.0 - 50.0) / 400.0);
      final expectedAlphaC = 0.85 * (1.0 - ((70.0 - 50.0) / 200.0));
      final expectedEpsC2 = 2.6 + 0.085 * pow(20.0, 0.53).toDouble();
      final expectedEpsCu = 2.6 + 35.0 * pow((90.0 - 70.0) / 100.0, 4).toDouble();

      expect(res.fctm, closeTo(expectedFctm, 1e-9));
      expect(res.eci, closeTo(expectedEci, 1e-9));
      expect(res.etaC, closeTo(expectedEtaC, 1e-9));
      expect(res.lambda, closeTo(expectedLambda, 1e-9));
      expect(res.alphaC, closeTo(expectedAlphaC, 1e-9));
      expect(res.epsC2, closeTo(expectedEpsC2, 1e-9));
      expect(res.epsCu, closeTo(expectedEpsCu, 1e-9));

      expect(res.fywd, closeTo(250.0 / 1.15, 1e-9));
      expect(res.rhoMin, 0.233);
    });

    test('seleciona bitolas CA60 quando fyk e 600 MPa', () {
      final res = MateriaisService.calcular(
        gammaS: 1.15,
        gammaC: 1.4,
        fck: 35,
        agregado: TipoAgregado.calcario,
        acoFyk: ClasseAco.ca60,
        acoFywk: ClasseAco.ca50,
      );

      expect(res.fyd, closeTo(600.0 / 1.15, 1e-9));
      expect(res.bitolas.any((b) => b.diametroMm == 3.4), isTrue);
      expect(res.bitolas.any((b) => b.diametroMm == 10.0), isTrue);
      expect(res.bitolas.any((b) => b.diametroMm == 25.0), isFalse);
      expect(res.rhoMin, 0.164);
    });

    test('faz fallback para gammaS=1.15 e gammaC=1.4 quando nao positivos', () {
      final resZero = MateriaisService.calcular(
        gammaS: 0.0,
        gammaC: -1.0,
        fck: 25,
        agregado: TipoAgregado.arenito,
        acoFyk: ClasseAco.ca50,
        acoFywk: ClasseAco.ca50,
      );

      final resPadrao = MateriaisService.calcular(
        gammaS: 1.15,
        gammaC: 1.4,
        fck: 25,
        agregado: TipoAgregado.arenito,
        acoFyk: ClasseAco.ca50,
        acoFywk: ClasseAco.ca50,
      );

      expect(resZero.fcd, closeTo(resPadrao.fcd, 1e-9));
      expect(resZero.fctd, closeTo(resPadrao.fctd, 1e-9));
      expect(resZero.fyd, closeTo(resPadrao.fyd, 1e-9));
      expect(resZero.fywd, closeTo(resPadrao.fywd, 1e-9));
    });

    test('mantem etaC=1.0 ate fck=40 e usa fallback em fck fora da tabela', () {
      final res40 = MateriaisService.calcular(
        gammaS: 1.15,
        gammaC: 1.4,
        fck: 40,
        agregado: TipoAgregado.granito,
        acoFyk: ClasseAco.ca50,
        acoFywk: ClasseAco.ca50,
      );
      expect(res40.etaC, 1.0);
      expect(res40.rhoMin, 0.179);

      final res20 = MateriaisService.calcular(
        gammaS: 1.15,
        gammaC: 1.4,
        fck: 20,
        agregado: TipoAgregado.granito,
        acoFyk: ClasseAco.ca50,
        acoFywk: ClasseAco.ca50,
      );
      expect(res20.rhoMin, 0.15);
    });
  });
}