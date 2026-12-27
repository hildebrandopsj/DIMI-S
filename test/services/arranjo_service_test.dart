import 'dart:math';

import 'package:dimis/services/arranjo_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ArranjoService.calcular', () {
    test('calcula areas, bitola inicial (phiL) e bitolas maximas ativas', () {
      const phiP = [16.0, 20.0, 12.5, 0.0, 0.0, 0.0, 0.0];
      const qtdP = [2, 3, 2, 0, 0, 0, 0];
      const phiN = [12.5, 16.0, 0.0, 0.0, 0.0, 0.0, 0.0];
      const qtdN = [2, 2, 0, 0, 0, 0, 0];

      final res = ArranjoService.calcular(
        phiP: phiP,
        qtdP: qtdP,
        phiN: phiN,
        qtdN: qtdN,
      );

      final expectedInf = 2 * (pi * pow(1.6, 2) / 4.0) +
          3 * (pi * pow(2.0, 2) / 4.0) +
          2 * (pi * pow(1.25, 2) / 4.0);
      final expectedSup =
          2 * (pi * pow(1.25, 2) / 4.0) + 2 * (pi * pow(1.6, 2) / 4.0);

      expect(res.phiL, 16.0);
      expect(res.phiMaxP, 20.0);
      expect(res.phiMaxN, 16.0);
      expect(res.asInfCm2, closeTo(expectedInf, 1e-9));
      expect(res.asSupCm2, closeTo(expectedSup, 1e-9));
    });

    test('ignora camadas com quantidade zero ao determinar phiL e phiMax', () {
      const phiP = [25.0, 16.0, 20.0, 0.0, 0.0, 0.0, 0.0];
      const qtdP = [0, 2, 1, 0, 0, 0, 0];
      const phiN = [32.0, 10.0, 0.0, 0.0, 0.0, 0.0, 0.0];
      const qtdN = [0, 3, 0, 0, 0, 0, 0];

      final res = ArranjoService.calcular(
        phiP: phiP,
        qtdP: qtdP,
        phiN: phiN,
        qtdN: qtdN,
      );

      expect(res.phiL, 16.0);
      expect(res.phiMaxP, 20.0);
      expect(res.phiMaxN, 10.0);
      expect(res.asInfCm2, greaterThan(0.0));
      expect(res.asSupCm2, greaterThan(0.0));
    });

    test('protege quantidades e bitolas negativas e listas de tamanhos diferentes', () {
      const phiP = [16.0, -10.0, 20.0];
      const qtdP = [2, -3, 1, 5];
      const phiN = [12.5];
      const qtdN = [2, 2];

      final res = ArranjoService.calcular(
        phiP: phiP,
        qtdP: qtdP,
        phiN: phiN,
        qtdN: qtdN,
      );

      final expectedInf =
          2 * (pi * pow(1.6, 2) / 4.0) + 1 * (pi * pow(2.0, 2) / 4.0);
      final expectedSup = 2 * (pi * pow(1.25, 2) / 4.0);

      expect(res.asInfCm2, closeTo(expectedInf, 1e-9));
      expect(res.asSupCm2, closeTo(expectedSup, 1e-9));
    });

    test('retorna zeros e listas vazias quando nao ha barras ativas', () {
      final res = ArranjoService.calcular(
        phiP: const [],
        qtdP: const [],
        phiN: const [16.0, 20.0],
        qtdN: const [0, 0],
      );

      expect(res.phiL, 0.0);
      expect(res.phiMaxP, 0.0);
      expect(res.phiMaxN, 0.0);
      expect(res.asInfCm2, 0.0);
      expect(res.asSupCm2, 0.0);
    });

    test('retorna listas imutaveis', () {
      final res = ArranjoService.calcular(
        phiP: [16.0],
        qtdP: [2],
        phiN: [12.5],
        qtdN: [2],
      );

      expect(() => res.phiP.add(20.0), throwsUnsupportedError);
      expect(() => res.qtdP.add(1), throwsUnsupportedError);
      expect(() => res.phiN.add(20.0), throwsUnsupportedError);
      expect(() => res.qtdN.add(1), throwsUnsupportedError);
    });
  });
}