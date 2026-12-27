import 'dart:math';

import 'package:dimis/services/alojamento_service.dart';
import 'package:flutter_test/flutter_test.dart';

ResultadosAlojamento _calcularPadrao({
  double vibradorMm = 38.0,
  Brita brita = const Brita('Brita 1 (19 mm)', 19.0),
  int? camadaInfSelecionada,
  int? camadaSupSelecionada,
  List<double> phiP = const [16.0, 16.0, 0.0, 0.0, 0.0, 0.0, 0.0],
  List<int> qtdP = const [3, 2, 0, 0, 0, 0, 0],
  List<double> phiN = const [12.5, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
  List<int> qtdN = const [3, 0, 0, 0, 0, 0, 0],
  double bwCm = 30.0,
  double hCm = 60.0,
  double cCm = 3.0,
  double phiTMm = 6.3,
  int numRamos = 2,
}) {
  return AlojamentoService.calcular(
    vibradorMm: vibradorMm,
    brita: brita,
    camadaInfSelecionada: camadaInfSelecionada,
    camadaSupSelecionada: camadaSupSelecionada,
    phiP: phiP,
    qtdP: qtdP,
    phiN: phiN,
    qtdN: qtdN,
    bwCm: bwCm,
    hCm: hCm,
    cCm: cCm,
    phiTMm: phiTMm,
    numRamos: numRamos,
  );
}

void main() {
  group('AlojamentoService.calcular', () {
    test('calcula espacamentos minimos, camadas ativas, ycg e verificacoes', () {
      final res = _calcularPadrao(
        vibradorMm: 38.0,
        brita: AlojamentoService.opcoesBrita[1], // Brita 1 (19 mm)
        phiP: [16.0, 20.0, 0.0, 0.0, 0.0, 0.0, 0.0],
        qtdP: [3, 2, 0, 0, 0, 0, 0],
        phiN: [12.5, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
        qtdN: [2, 0, 0, 0, 0, 0, 0],
        bwCm: 35.0,
        hCm: 60.0,
        cCm: 3.0,
        phiTMm: 6.3,
        numRamos: 2,
      );

      // max(0.5*19, max(20, 20)) = 20.0; max(1.2*19=22.8, 20) = 22.8
      expect(res.svMm, closeTo(20.0, 1e-9));
      expect(res.shMm, closeTo(22.8, 1e-9));
      expect(res.shVibMm, closeTo(58.0, 1e-9));

      expect(res.camadasInf.length, 7);
      expect(res.camadasSup.length, 7);
      expect(res.camadasInfAtivas.map((c) => c.camada).toList(), [1, 2]);
      expect(res.camadasSupAtivas.map((c) => c.camada).toList(), [1]);

      final expectedAs1 = 3 * (pi * pow(1.6, 2) / 4.0) + 2 * (pi * pow(2.0, 2) / 4.0);
      final expectedAs2 = 2 * (pi * pow(1.25, 2) / 4.0);
      expect(res.as1RealCm2, closeTo(expectedAs1, 1e-9));
      expect(res.as2RealCm2, closeTo(expectedAs2, 1e-9));

      expect(res.ypMinCm, closeTo(3.0 + 0.63 + 0.8, 1e-9));
      expect(res.ypMaxCm, greaterThan(res.ypMinCm!));
      expect(res.ynMinCm, closeTo(3.0 + 0.63 + 0.625, 1e-9));
      expect(res.ynMaxCm, closeTo(res.ynMinCm!, 1e-9));

      // Camada superior tem yCm = hCm - yInternoCm
      final sup1 = res.camadasSup.first;
      expect(sup1.yCm, closeTo(60.0 - sup1.yInternoCm, 1e-9));
    });

    test('seleciona camada especifica quando ativa e faz fallback para primeira ativa', () {
      final res = _calcularPadrao(
        camadaInfSelecionada: 2,
        camadaSupSelecionada: 5, // inativa -> fallback para camada 1
        phiP: [16.0, 16.0, 0.0, 0.0, 0.0, 0.0, 0.0],
        qtdP: [3, 3, 0, 0, 0, 0, 0],
        phiN: [12.5, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
        qtdN: [3, 0, 0, 0, 0, 0, 0],
      );

      expect(res.shInfCamMm, closeTo(res.camadasInf[1].shCamMm, 1e-9));
      expect(res.shSupCamMm, closeTo(res.camadasSup[0].shCamMm, 1e-9));
    });

    test('sinaliza espacamento insuficiente quando shCamMm < shMm ou shVibMm', () {
      final res = _calcularPadrao(
        vibradorMm: 75.0, // shVibMm = 95 mm
        brita: AlojamentoService.opcoesBrita[3], // Brita 3 (50 mm) -> shMm = 60 mm
        phiP: [25.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
        qtdP: [5, 0, 0, 0, 0, 0, 0],
        phiN: [25.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
        qtdN: [5, 0, 0, 0, 0, 0, 0],
        bwCm: 25.0,
      );

      expect(res.verifInf, 'Espaçamento insuficiente');
      expect(res.verifSupVib, 'Espaçamento insuficiente');
    });

    test('retorna tracos, zeros e extremos nulos quando nao ha camadas ativas', () {
      final res = _calcularPadrao(
        phiP: const [16.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
        qtdP: const [0, 0, 0, 0, 0, 0, 0],
        phiN: const [12.5, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
        qtdN: const [0, 0, 0, 0, 0, 0, 0],
      );

      expect(res.camadasInfAtivas, isEmpty);
      expect(res.camadasSupAtivas, isEmpty);
      expect(res.ypMinCm, isNull);
      expect(res.ypMaxCm, isNull);
      expect(res.ynMinCm, isNull);
      expect(res.ynMaxCm, isNull);
      expect(res.as1RealCm2, 0.0);
      expect(res.as2RealCm2, 0.0);
      expect(res.ycgPCm, 0.0);
      expect(res.ycgNCm, 0.0);
      expect(res.verifInf, '-');
      expect(res.verifSupVib, '-');
    });
  });
}