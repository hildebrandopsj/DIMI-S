import 'dart:math';

import 'package:dimis/services/secao_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SecaoService.calcular', () {
    test('calcula propriedades geometricas de secao retangular', () {
      final res = SecaoService.calcular(
        geometria: TipoGeometria.retangular,
        bw: 20.0,
        h: 50.0,
        bf: 0.0,
        hf: 0.0,
      );

      final expectedI0 = 20.0 * pow(50.0, 3) / 12.0;

      expect(res.h09, closeTo(45.0, 1e-9));
      expect(res.ac, closeTo(1000.0, 1e-9));
      expect(res.u, closeTo(140.0, 1e-9));
      expect(res.ycg, closeTo(25.0, 1e-9));
      expect(res.i0, closeTo(expectedI0, 1e-9));
      expect(res.w0Sup, closeTo(expectedI0 / 25.0, 1e-9));
      expect(res.w0Inf, closeTo(expectedI0 / 25.0, 1e-9));
    });

    test('calcula secao Te com centroide acima do meio e W0 assimetricos', () {
      final res = SecaoService.calcular(
        geometria: TipoGeometria.secaoT,
        bw: 20.0,
        h: 60.0,
        bf: 80.0,
        hf: 12.0,
      );

      const hAlma = 60.0 - 12.0;
      const aMesa = 80.0 * 12.0;
      const aAlma = 20.0 * hAlma;
      const ac = aMesa + aAlma;
      const yMesa = hAlma + 6.0;
      const yAlma = hAlma / 2.0;
      const ycg = (aMesa * yMesa + aAlma * yAlma) / ac;
      final iMesa = (80.0 * pow(12.0, 3) / 12.0) + aMesa * pow(yMesa - ycg, 2);
      final iAlma = (20.0 * pow(hAlma, 3) / 12.0) + aAlma * pow(yAlma - ycg, 2);
      final i0 = iMesa + iAlma;

      expect(res.h09, closeTo(54.0, 1e-9));
      expect(res.ac, closeTo(ac, 1e-9));
      expect(res.u, closeTo(2.0 * (80.0 + 60.0), 1e-9));
      expect(res.ycg, closeTo(ycg, 1e-9));
      expect(res.ycg, greaterThan(30.0));
      expect(res.i0, closeTo(i0, 1e-9));
      expect(res.w0Sup, closeTo(i0 / (60.0 - ycg), 1e-9));
      expect(res.w0Inf, closeTo(i0 / ycg, 1e-9));
      expect(res.w0Sup, greaterThan(res.w0Inf));
    });

    test('calcula secao Te Invertido com centroide abaixo do meio', () {
      final res = SecaoService.calcular(
        geometria: TipoGeometria.secaoTInvertido,
        bw: 20.0,
        h: 60.0,
        bf: 80.0,
        hf: 12.0,
      );

      const hAlma = 60.0 - 12.0;
      const aMesa = 80.0 * 12.0;
      const aAlma = 20.0 * hAlma;
      const ac = aMesa + aAlma;
      const yMesa = 6.0;
      const yAlma = 12.0 + (hAlma / 2.0);
      const ycg = (aMesa * yMesa + aAlma * yAlma) / ac;
      final iMesa = (80.0 * pow(12.0, 3) / 12.0) + aMesa * pow(yMesa - ycg, 2);
      final iAlma = (20.0 * pow(hAlma, 3) / 12.0) + aAlma * pow(yAlma - ycg, 2);
      final i0 = iMesa + iAlma;

      expect(res.ac, closeTo(ac, 1e-9));
      expect(res.ycg, closeTo(ycg, 1e-9));
      expect(res.ycg, lessThan(30.0));
      expect(res.i0, closeTo(i0, 1e-9));
      expect(res.w0Inf, greaterThan(res.w0Sup));
    });

    test('calcula secao I simetrica com perimetro externo e W0 iguais', () {
      final res = SecaoService.calcular(
        geometria: TipoGeometria.secaoI,
        bw: 16.0,
        h: 60.0,
        bf: 40.0,
        hf: 10.0,
      );

      const hAlma = 40.0;
      const ac = 2.0 * 40.0 * 10.0 + 16.0 * hAlma;
      final i0 = (40.0 * pow(60.0, 3) - (40.0 - 16.0) * pow(hAlma, 3)) / 12.0;
      const u = 2.0 * (2.0 * 40.0 - 16.0 + 60.0);

      expect(res.ac, closeTo(ac, 1e-9));
      expect(res.ycg, closeTo(30.0, 1e-9));
      expect(res.u, closeTo(u, 1e-9));
      expect(res.i0, closeTo(i0, 1e-9));
      expect(res.w0Sup, closeTo(i0 / 30.0, 1e-9));
      expect(res.w0Inf, closeTo(res.w0Sup, 1e-9));
    });

    test('faz fallback para retangular quando bf <= bw ou hf invalido', () {
      final resBfMenor = SecaoService.calcular(
        geometria: TipoGeometria.secaoT,
        bw: 30.0,
        h: 50.0,
        bf: 25.0,
        hf: 10.0,
      );

      final resRetangular = SecaoService.calcular(
        geometria: TipoGeometria.retangular,
        bw: 30.0,
        h: 50.0,
        bf: 0.0,
        hf: 0.0,
      );

      expect(resBfMenor.ac, closeTo(resRetangular.ac, 1e-9));
      expect(resBfMenor.i0, closeTo(resRetangular.i0, 1e-9));
      expect(resBfMenor.ycg, closeTo(resRetangular.ycg, 1e-9));

      final resSecaoIMesaAlta = SecaoService.calcular(
        geometria: TipoGeometria.secaoI,
        bw: 20.0,
        h: 50.0,
        bf: 40.0,
        hf: 25.0,
      );
      expect(resSecaoIMesaAlta.ac, closeTo(20.0 * 50.0, 1e-9));
    });

    test('trata dimensoes zero ou negativas sem divisao por zero', () {
      final res = SecaoService.calcular(
        geometria: TipoGeometria.retangular,
        bw: -10.0,
        h: 0.0,
        bf: -5.0,
        hf: -2.0,
      );

      expect(res.h09, 0.0);
      expect(res.ac, 0.0);
      expect(res.u, 0.0);
      expect(res.ycg, 0.0);
      expect(res.i0, 0.0);
      expect(res.w0Sup, 0.0);
      expect(res.w0Inf, 0.0);
    });
  });
}