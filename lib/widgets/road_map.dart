import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme.dart';

/// 1. adımdaki örnek harita. Tasarımdaki 390×844'lük çizim ekrana ölçeklenir.
/// 2. adımda yerini gerçek harita (asfalt renklerine boyanmış) alacak.
class RoadMapPainter extends CustomPainter {
  RoadMapPainter();

  static const designW = 390.0;
  static const designH = 844.0;

  /// Tasarım koordinatını ekrandaki noktaya çevirir (işaretleri yerleştirmek için).
  static Offset toScreen(Size size, double x, double y) =>
      Offset(x * size.width / designW, y * size.height / designH);

  @override
  void paint(Canvas canvas, Size size) {
    Offset p(double x, double y) => toScreen(size, x, y);

    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF1B1C1E));

    // Deniz (Ege kıyısı)
    final sea = Path()
      ..moveTo(0, 0)
      ..lineTo(p(70, 0).dx, 0)
      ..quadraticBezierTo(p(50, 200).dx, p(50, 200).dy, p(90, 320).dx, p(90, 320).dy)
      ..quadraticBezierTo(p(120, 420).dx, p(120, 420).dy, p(60, 560).dx, p(60, 560).dy)
      ..quadraticBezierTo(p(30, 660).dx, p(30, 660).dy, p(70, 844).dx, p(70, 844).dy)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(sea, Paint()..color = const Color(0xFF15222C));

    Paint road(double w, Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Ara yollar
    canvas.drawLine(p(0, 404), p(390, 404), road(12, const Color(0xFF2E3034)));
    canvas.drawPath(
      Path()
        ..moveTo(p(0, 250).dx, p(0, 250).dy)
        ..quadraticBezierTo(p(200, 230).dx, p(200, 230).dy, p(390, 260).dx, p(390, 260).dy),
      road(8, const Color(0xFF2A2C30)),
    );
    canvas.drawLine(p(270, 404), p(280, 844), road(8, const Color(0xFF2A2C30)));
    canvas.drawPath(
      Path()
        ..moveTo(p(90, 700).dx, p(90, 700).dy)
        ..quadraticBezierTo(p(200, 720).dx, p(200, 720).dy, p(390, 690).dx, p(390, 690).dy),
      road(8, const Color(0xFF2A2C30)),
    );

    // Rota
    final ahead = Path()
      ..moveTo(p(170, 600).dx, p(170, 600).dy)
      ..lineTo(p(171, 440).dx, p(171, 440).dy)
      ..quadraticBezierTo(p(173, 410).dx, p(173, 410).dy, p(215, 404).dx, p(215, 404).dy)
      ..lineTo(p(330, 390).dx, p(330, 390).dy)
      ..quadraticBezierTo(p(362, 386).dx, p(362, 386).dy, p(366, 352).dx, p(366, 352).dy)
      ..lineTo(p(372, 170).dx, p(372, 170).dy)
      ..lineTo(p(378, 0).dx, p(378, 0).dy);
    final behind = Path()
      ..moveTo(p(170, 844).dx, p(170, 844).dy)
      ..lineTo(p(170, 600).dx, p(170, 600).dy);

    canvas.drawPath(behind, road(12, const Color(0xFF2E3034)));
    canvas.drawPath(ahead, road(12, const Color(0xFF2E3034)));
    canvas.drawPath(behind, road(10, const Color(0xFF6B5A1E)));
    canvas.drawPath(ahead, road(10, MC.yellow));
    canvas.drawPath(_dashed(ahead, 10, 12), road(2, MC.asphalt)..strokeCap = StrokeCap.butt);

    _label(canvas, 'D300', p(300, 372), bold: true);
    _label(canvas, 'Urla', p(290, 280));
  }

  static Path _dashed(Path source, double dash, double gap) {
    final out = Path();
    for (final ui.PathMetric m in source.computeMetrics()) {
      double d = 0;
      while (d < m.length) {
        out.addPath(m.extractPath(d, d + dash), Offset.zero);
        d += dash + gap;
      }
    }
    return out;
  }

  static void _label(Canvas canvas, String text, Offset at, {bool bold = false}) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: MC.body(12, color: MC.grey, weight: bold ? FontWeight.w600 : FontWeight.w400),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at);
  }

  @override
  bool shouldRepaint(covariant RoadMapPainter oldDelegate) => false;
}

/// Rota ekranındaki küçük önizleme haritası (İzmir → Urla → Çeşme).
class MiniRoutePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 342;
    final sy = size.height / 196;
    Offset p(double x, double y) => Offset(x * sx, y * sy);

    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF1E1F22));
    final sea = Path()
      ..moveTo(0, 0)
      ..lineTo(p(130, 0).dx, 0)
      ..quadraticBezierTo(p(110, 60).dx, p(110, 60).dy, p(150, 90).dx, p(150, 90).dy)
      ..quadraticBezierTo(p(190, 120).dx, p(190, 120).dy, p(160, 196).dx, p(160, 196).dy)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(sea, Paint()..color = const Color(0xFF15222C));

    final grey = Paint()
      ..color = const Color(0xFF33353A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    canvas.drawPath(
      Path()
        ..moveTo(p(0, 150).dx, p(0, 150).dy)
        ..quadraticBezierTo(p(80, 120).dx, p(80, 120).dy, p(160, 140).dx, p(160, 140).dy)
        ..quadraticBezierTo(p(240, 160).dx, p(240, 160).dy, p(342, 120).dx, p(342, 120).dy),
      grey,
    );
    canvas.drawLine(p(240, 0), p(250, 196), grey..strokeWidth = 5);

    final route = Path()
      ..moveTo(p(300, 30).dx, p(300, 30).dy)
      ..quadraticBezierTo(p(200, 60).dx, p(200, 60).dy, p(170, 100).dx, p(170, 100).dy)
      ..quadraticBezierTo(p(130, 150).dx, p(130, 150).dy, p(40, 160).dx, p(40, 160).dy);
    canvas.drawPath(
      route,
      Paint()
        ..color = MC.yellow
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );

    void dot(Offset c, double r, Color fill, Color ring) {
      canvas.drawCircle(c, r, Paint()..color = fill);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..color = ring
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }

    dot(p(300, 30), 9, MC.white, MC.asphalt);
    dot(p(170, 100), 8, MC.asphalt, MC.yellow);
    dot(p(40, 160), 10, MC.yellow, MC.asphalt);
  }

  @override
  bool shouldRepaint(covariant MiniRoutePainter oldDelegate) => false;
}
