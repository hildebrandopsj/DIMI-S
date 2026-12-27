import 'package:flutter/material.dart';

Future<void> mostrarTabelaDialog(
  BuildContext context, {
  required String titulo,
  required Widget child,
  double maxWidth = 860,
}) {
  final size = MediaQuery.sizeOf(context);
  final bool mobile = size.width < 600;

  return showDialog<void>(
    context: context,
    builder: (ctx) {
      return AlertDialog(
        backgroundColor: Colors.white,
        insetPadding: EdgeInsets.symmetric(
          horizontal: mobile ? 10 : 24,
          vertical: mobile ? 16 : 24,
        ),
        titlePadding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
        contentPadding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        title: Text(
          titulo,
          style: const TextStyle(color: Colors.black87, fontSize: 15),
        ),
        content: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxWidth,
            maxHeight: size.height * 0.72,
          ),
          child: SizedBox(
            width: size.width,
            child: child,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Fechar'),
          ),
        ],
      );
    },
  );
}