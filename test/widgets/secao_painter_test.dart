import 'package:dimis/services/secao_service.dart';
import 'package:dimis/widgets/secao_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SecaoPainter', () {
    testWidgets('renderiza secao retangular, Te e shouldRepaint funciona',
        (tester) async {
      const painterKey = Key('secao_painter_canvas');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 320,
              child: CustomPaint(
                key: painterKey,
                painter: SecaoPainter(
                  geometria: TipoGeometria.retangular,
                  bwCm: 40.0,
                  hCm: 190.0,
                  bfCm: 0.0,
                  hfCm: 0.0,
                ),
              ),
            ),
          ),
        ),
      );

      final customPaint = tester.widget<CustomPaint>(find.byKey(painterKey));
      final painterA = customPaint.painter! as SecaoPainter;

      final painterMesmo = SecaoPainter(
        geometria: TipoGeometria.retangular,
        bwCm: 40.0,
        hCm: 190.0,
        bfCm: 0.0,
        hfCm: 0.0,
      );
      expect(painterMesmo.shouldRepaint(painterA), isFalse);

      final painterAlterado = SecaoPainter(
        geometria: TipoGeometria.secaoT,
        bwCm: 30.0,
        hCm: 60.0,
        bfCm: 90.0,
        hfCm: 15.0,
      );
      expect(painterAlterado.shouldRepaint(painterA), isTrue);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 320,
              child: CustomPaint(
                key: painterKey,
                painter: painterAlterado,
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('suporta dimensoes minimas e secao I sem excecao',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 240,
              height: 200,
              child: CustomPaint(
                key: const Key('secao_painter_min'),
                painter: SecaoPainter(
                  geometria: TipoGeometria.secaoI,
                  bwCm: 0.0,
                  hCm: 0.0,
                  bfCm: -10.0,
                  hfCm: 500.0,
                ),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });
}