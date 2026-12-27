import 'dart:math';
import 'package:flutter/material.dart';
import '../services/secao_service.dart';

class SecaoPainter extends CustomPainter {
  final TipoGeometria geometria;
  final double bwCm;
  final double hCm;
  final double bfCm;
  final double hfCm;

  SecaoPainter({
    required this.geometria,
    required this.bwCm,
    required this.hCm,
    required this.bfCm,
    required this.hfCm,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bw = max(bwCm, 1.0) / 100.0;
    final h = max(hCm, 1.0) / 100.0;
    final bf = max(bfCm, bwCm) / 100.0;
    final hf = min(max(hfCm, 0.0), hCm) / 100.0;

    final isT = geometria == TipoGeometria.secaoT;
    final isTInvertido = geometria == TipoGeometria.secaoTInvertido;
    final isI = geometria == TipoGeometria.secaoI;

    final usaAbasLargura = isT || isTInvertido || isI;
    final maxLargura = usaAbasLargura ? max(bw, bf) : bw;
    final xLimit = max(2.0, (maxLargura * 0.75).ceilToDouble());
    final yLimit = max(1.5, ((h * 0.75) * 2).ceilToDouble() / 2.0);

    const padding = EdgeInsets.all(20);
    final plotRect = Rect.fromLTRB(
      padding.left,
      padding.top,
      size.width - padding.right,
      size.height - padding.bottom,
    );

    final scaleX = plotRect.width / (2 * xLimit);
    final scaleY = plotRect.height / (2 * yLimit);
    final scale = min(scaleX, scaleY);

    Offset toCanvas(double xM, double yM) {
      return Offset(
        plotRect.center.dx + xM * scale,
        plotRect.center.dy - yM * scale,
      );
    }

    canvas.save();
    canvas.clipRect(plotRect);

    canvas.drawRect(plotRect, Paint()..color = Colors.white);
    final gridPaint = Paint()
      ..color = Colors.grey.shade300
      ..strokeWidth = 0.8;

    const passo = 0.5;
    for (double x = -xLimit; x <= xLimit; x += passo) {
      canvas.drawLine(toCanvas(x, -yLimit), toCanvas(x, yLimit), gridPaint);
    }
    for (double y = -yLimit; y <= yLimit; y += passo) {
      canvas.drawLine(toCanvas(-xLimit, y), toCanvas(xLimit, y), gridPaint);
    }

    final axisPaint = Paint()
      ..color = Colors.black87
      ..strokeWidth = 1.4;
    canvas.drawLine(toCanvas(-xLimit, 0), toCanvas(xLimit, 0), axisPaint);
    canvas.drawLine(toCanvas(0, -yLimit), toCanvas(0, yLimit), axisPaint);

    final sectionPaint = Paint()
      ..color = Colors.blue.shade700
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final fillPaint = Paint()
      ..color = Colors.blue.shade700.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;

    final yTop = h / 2.0;
    final yBase = -h / 2.0;
    final temMesaValida = bf > bw && hf > 0 && hf < h;

    final path = Path();
    if (isT && temMesaValida) {
      final yMesa = yTop - hf;
      final pts = [
        toCanvas(-bf / 2, yTop),
        toCanvas(bf / 2, yTop),
        toCanvas(bf / 2, yMesa),
        toCanvas(bw / 2, yMesa),
        toCanvas(bw / 2, yBase),
        toCanvas(-bw / 2, yBase),
        toCanvas(-bw / 2, yMesa),
        toCanvas(-bf / 2, yMesa),
      ];
      path.moveTo(pts.first.dx, pts.first.dy);
      for (final p in pts.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      path.close();
    } else if (isTInvertido && temMesaValida) {
      final yMesaTopo = yBase + hf;
      final pts = [
        toCanvas(-bw / 2, yTop),
        toCanvas(bw / 2, yTop),
        toCanvas(bw / 2, yMesaTopo),
        toCanvas(bf / 2, yMesaTopo),
        toCanvas(bf / 2, yBase),
        toCanvas(-bf / 2, yBase),
        toCanvas(-bf / 2, yMesaTopo),
        toCanvas(-bw / 2, yMesaTopo),
      ];
      path.moveTo(pts.first.dx, pts.first.dy);
      for (final p in pts.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      path.close();
    } else if (isI && temMesaValida && (2 * hf) < h) {
      final yMesaSuperior = yTop - hf;
      final yMesaInferior = yBase + hf;
      final pts = [
        toCanvas(-bf / 2, yTop),
        toCanvas(bf / 2, yTop),
        toCanvas(bf / 2, yMesaSuperior),
        toCanvas(bw / 2, yMesaSuperior),
        toCanvas(bw / 2, yMesaInferior),
        toCanvas(bf / 2, yMesaInferior),
        toCanvas(bf / 2, yBase),
        toCanvas(-bf / 2, yBase),
        toCanvas(-bf / 2, yMesaInferior),
        toCanvas(-bw / 2, yMesaInferior),
        toCanvas(-bw / 2, yMesaSuperior),
        toCanvas(-bf / 2, yMesaSuperior),
      ];
      path.moveTo(pts.first.dx, pts.first.dy);
      for (final p in pts.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      path.close();
    } else {
      path.addRect(Rect.fromPoints(toCanvas(-bw / 2, yTop), toCanvas(bw / 2, yBase)));
    }

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, sectionPaint);

    _desenharTexto(canvas, 'x', toCanvas(xLimit - 0.15, -0.05), bold: true);
    _desenharTexto(canvas, 'y', toCanvas(0.08, yLimit - 0.05), bold: true);

    for (double x = -xLimit; x <= xLimit; x += 1.0) {
      if (x == 0) continue;
      _desenharTexto(
        canvas,
        x.toStringAsFixed(0),
        toCanvas(x - 0.08, -0.06),
        cor: Colors.grey.shade700,
      );
    }
    for (double y = -yLimit; y <= yLimit; y += 0.5) {
      if (y == 0) continue;
      final txt = y % 1 == 0 ? y.toStringAsFixed(0) : y.toStringAsFixed(1);
      _desenharTexto(
        canvas,
        txt,
        toCanvas(-xLimit + 0.08, y + 0.12),
        cor: Colors.grey.shade700,
      );
    }

    canvas.restore();

    canvas.drawRect(
      plotRect,
      Paint()
        ..color = Colors.black87
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  void _desenharTexto(
    Canvas canvas,
    String texto,
    Offset pos, {
    Color cor = Colors.black87,
    bool bold = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: texto,
        style: TextStyle(
          color: cor,
          fontSize: 11,
          fontWeight: bold ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos);
  }

  @override
  bool shouldRepaint(covariant SecaoPainter oldDelegate) {
    return oldDelegate.geometria != geometria ||
        oldDelegate.bwCm != bwCm ||
        oldDelegate.hCm != hCm ||
        oldDelegate.bfCm != bfCm ||
        oldDelegate.hfCm != hfCm;
  }
}