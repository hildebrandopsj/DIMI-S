import 'package:dimis/widgets/tabela_caa_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('mostrarTabelaDialog', () {
    testWidgets('abre o dialog com titulo, conteudo e fecha ao tocar em Fechar',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  mostrarTabelaDialog(
                    context,
                    titulo: 'Tabela de Cobrimento',
                    child: const Text('Conteudo da tabela'),
                  );
                },
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Tabela de Cobrimento'), findsOneWidget);
      expect(find.text('Conteudo da tabela'), findsOneWidget);
      expect(find.text('Fechar'), findsOneWidget);

      await tester.tap(find.text('Fechar'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('adapta insetPadding e restricoes em tela mobile (< 600px)',
        (tester) async {
      tester.view.physicalSize = const Size(480, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  mostrarTabelaDialog(
                    context,
                    titulo: 'Mobile',
                    maxWidth: 700,
                    child: const SizedBox(height: 120, child: Text('Grid')),
                  );
                },
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      final dialog = tester.widget<AlertDialog>(find.byType(AlertDialog));
      expect(
        dialog.insetPadding,
        const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
      );
      expect(find.text('Grid'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('adapta insetPadding em tela desktop (>= 600px)',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  mostrarTabelaDialog(
                    context,
                    titulo: 'Desktop',
                    child: const Text('Tabela ampla'),
                  );
                },
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      final dialog = tester.widget<AlertDialog>(find.byType(AlertDialog));
      expect(
        dialog.insetPadding,
        const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      );
      expect(tester.takeException(), isNull);
    });
  });
}