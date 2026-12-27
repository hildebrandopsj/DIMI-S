import 'dart:math';

import 'package:dimis/services/detalhamento_service.dart';
import 'package:flutter_test/flutter_test.dart';

ResultadosDetalhamento _calcularPadrao({
  double phiAncoMm = 16.0,
  String tipoAncoragem = 'Reta',
  String condicaoConcretagem = 'Boa aderência',
  double pressaoTransversalMPa = 0.0,
  double beta = 0.8,
  String porcentagemEmendadas = '≤ 20',
  double fykMPa = 500.0,
  double fydMPa = 500.0 / 1.15,
  double fctdMPa = 1.45,
}) {
  return DetalhamentoService.calcular(
    phiAncoMm: phiAncoMm,
    tipoAncoragem: tipoAncoragem,
    condicaoConcretagem: condicaoConcretagem,
    pressaoTransversalMPa: pressaoTransversalMPa,
    beta: beta,
    porcentagemEmendadas: porcentagemEmendadas,
    fykMPa: fykMPa,
    fydMPa: fydMPa,
    fctdMPa: fctdMPa,
  );
}

void main() {
  group('DetalhamentoService.calcular', () {
    test('calcula ancoragem reta, boa aderencia e emendas <= 20%', () {
      final res = _calcularPadrao(
        phiAncoMm: 16.0,
        tipoAncoragem: 'Reta',
        condicaoConcretagem: 'Boa aderência',
        pressaoTransversalMPa: 0.0,
        beta: 0.8,
        porcentagemEmendadas: '≤ 20',
        fykMPa: 500.0,
        fydMPa: 500.0 / 1.15,
        fctdMPa: 1.45,
      );

      const phiCm = 1.6;
      const fbd = 2.25 * 1.0 * 1.45;
      const lb = (phiCm * (500.0 / 1.15)) / (4.0 * fbd);
      const r = 2.5 * phiCm; // 4.0 cm

      expect(res.alpha, 1.0);
      expect(res.alpha5, 1.0);
      expect(res.eta1, 2.25);
      expect(res.eta2, 1.0);
      expect(res.fbdMPa, closeTo(fbd, 1e-9));
      expect(res.lbCm, closeTo(lb, 1e-9));
      expect(res.lbNecCm, closeTo(lb * 0.8, 1e-9));
      expect(res.lbMinCm, closeTo(max(0.3 * lb, 16.0), 1e-9));
      expect(res.rMais55PhiCm, closeTo(r + 5.5 * phiCm, 1e-9));
      expect(res.raioDobramentoCm, closeTo(r, 1e-9));
      expect(res.gancho90Cm, closeTo(9.0 * phiCm + r, 1e-9));
      expect(res.lbiCm, closeTo(16.0, 1e-9));
      expect(
        res.lbeCm,
        closeTo(max(25.0 * phiCm, max(res.lbMinCm, res.lbNecCm)), 1e-9),
      );
      expect(res.lbnCm, greaterThan(res.lbCm));
      expect(res.alpha0t, 1.2);
      expect(res.l0tCm, closeTo(1.2 * lb * 0.8, 1e-9));
      expect(res.l0cCm, closeTo(lb * 0.8, 1e-9));
      expect(res.l0tMinCm, closeTo(max(0.3 * 1.2 * lb, 24.0), 1e-9));
      expect(res.l0cMinCm, closeTo(max(0.6 * lb, 24.0), 1e-9));
      expect(
        res.descontoDobra90Cm,
        closeTo((r + phiCm / 2.0) * (pi / 2.0) - 2.0 * (r - phiCm), 1e-9),
      );
    });

    test('aplica gancho, ma aderencia, clamp de alpha5/beta e emendas > 50%', () {
      final res = _calcularPadrao(
        phiAncoMm: 25.0,
        tipoAncoragem: 'Com gancho',
        condicaoConcretagem: 'Má aderência',
        pressaoTransversalMPa: 50.0, // clamp em 0.7
        beta: 1.5, // clamp em 1.0
        porcentagemEmendadas: '> 50',
        fykMPa: 250.0,
      );

      expect(res.alpha, 0.7);
      expect(res.alpha5, 0.7);
      expect(res.eta1, 1.0);
      expect(res.eta2, 0.7);
      expect(res.raioDobramentoCm, closeTo(4.0 * 2.5, 1e-9));
      expect(res.alpha0t, 2.0);
      expect(res.l0tCm, closeTo(2.0 * 0.7 * res.lbCm, 1e-9));
      expect(res.l0cCm, closeTo(res.lbCm, 1e-9));
    });

    test('calcula eta1 para fyk intermediarios e aplica fallback em porcentagem invalida', () {
      final res400 = _calcularPadrao(fykMPa: 400.0, porcentagemEmendadas: '33');
      expect(res400.eta1, 1.8);
      expect(res400.alpha0t, 1.6);

      final resFallback = _calcularPadrao(
        fykMPa: 320.0,
        porcentagemEmendadas: 'invalido',
      );
      expect(resFallback.eta1, 1.8);
      expect(resFallback.alpha0t, 1.2);
    });

    test('protege pressao negativa e fctd zero sem NaN ou divisao por zero', () {
      final res = _calcularPadrao(
        pressaoTransversalMPa: -10.0,
        beta: -0.5,
        fctdMPa: 0.0,
      );

      expect(res.alpha5, 1.0);
      expect(res.fbdMPa, 0.0);
      expect(res.lbCm, 0.0);
      expect(res.lbNecCm, 0.0);
      expect(res.lbnCm, 0.0);
      expect(res.l0tCm, 0.0);
      expect(res.l0cCm, 0.0);
    });
  });
}