import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/medals.dart';

/// Une médaille dessinée en relief : le ruban aux couleurs du Congo, le disque bombé et son reflet,
/// une étoile gravée (un diamant pour la dernière). Sans médaille, un disque gris avec un cadenas.
class MedalIcon extends StatelessWidget {
  const MedalIcon(this.medal, {super.key, this.size = 56, this.locked = false});

  final Medal? medal;
  final double size;
  final bool locked;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size * 1.18,
    child: CustomPaint(painter: _MedalPainter(medal, locked || medal == null)),
  );
}

class _MedalPainter extends CustomPainter {
  _MedalPainter(this.medal, this.locked);

  final Medal? medal;
  final bool locked;

  @override
  void paint(Canvas c, Size s) {
    final w = s.width;
    final r = w * 0.4;
    final o = Offset(w / 2, s.height - r - w * 0.04);
    final base = locked ? const Color(0xFF7D8BA3) : medal!.color;
    final diamond = !locked && medal == medals.last;

    // Le ruban : deux bandes qui partent du haut et se croisent derrière le disque.
    if (!locked) {
      for (final (dx, color) in [(-1.0, const Color(0xFF1F6FE0)), (1.0, const Color(0xFFCE1021))]) {
        final p = Path()
          ..moveTo(w / 2 + dx * w * 0.36, 0)
          ..lineTo(w / 2 + dx * w * 0.08, 0)
          ..lineTo(w / 2 - dx * w * 0.12, o.dy - r * 0.6)
          ..lineTo(w / 2 + dx * w * 0.14, o.dy - r * 0.6)
          ..close();
        c.drawPath(p, Paint()..color = color);
        c.drawPath(
          p,
          Paint()
            ..color = const Color(0x33000000)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1,
        );
      }
      // Le liseré jaune du drapeau, au milieu du ruban.
      c.drawLine(
        Offset(w / 2, 0),
        Offset(w / 2, o.dy - r * 0.6),
        Paint()
          ..color = const Color(0xFFF7D618)
          ..strokeWidth = w * 0.05,
      );
    }

    // L'ombre, la tranche sombre, puis le disque bombé.
    c.drawCircle(o + Offset(0, w * 0.04), r, Paint()..color = const Color(0x55000000));
    c.drawCircle(o + Offset(0, w * 0.025), r, Paint()..color = Color.lerp(base, Colors.black, 0.45)!);
    c.drawCircle(
      o,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.45),
          radius: 1.1,
          colors: [Color.lerp(base, Colors.white, 0.65)!, base, Color.lerp(base, Colors.black, 0.25)!],
          stops: const [0, 0.55, 1],
        ).createShader(Rect.fromCircle(center: o, radius: r)),
    );
    // L'anneau gravé.
    c.drawCircle(
      o,
      r * 0.78,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, w * 0.025)
        ..color = Color.lerp(base, Colors.black, 0.3)!.withValues(alpha: 0.7),
    );
    c.drawCircle(
      o,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, w * 0.035)
        ..color = Colors.white.withValues(alpha: 0.9),
    );

    final ink = Color.lerp(base, Colors.black, 0.42)!;
    if (locked) {
      // Le cadenas.
      final body = RRect.fromRectAndRadius(
        Rect.fromCenter(center: o + Offset(0, r * 0.14), width: r * 0.8, height: r * 0.6),
        Radius.circular(r * 0.1),
      );
      c.drawArc(
        Rect.fromCenter(center: o + Offset(0, -r * 0.14), width: r * 0.52, height: r * 0.62),
        math.pi,
        math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.14
          ..color = ink,
      );
      c.drawRRect(body, Paint()..color = ink);
    } else if (diamond) {
      // Le diamant : une pierre taillée.
      final d = r * 0.5;
      final top = o + Offset(0, -d * 0.55);
      final gem = Path()
        ..moveTo(top.dx - d * 0.75, top.dy)
        ..lineTo(top.dx - d * 0.4, top.dy - d * 0.42)
        ..lineTo(top.dx + d * 0.4, top.dy - d * 0.42)
        ..lineTo(top.dx + d * 0.75, top.dy)
        ..lineTo(o.dx, o.dy + d * 0.95)
        ..close();
      c.drawPath(gem, Paint()..color = Colors.white);
      c.drawPath(
        gem,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1, w * 0.02)
          ..color = ink,
      );
      final facet = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.8, w * 0.012)
        ..color = ink.withValues(alpha: 0.7);
      c.drawLine(Offset(top.dx - d * 0.75, top.dy), Offset(top.dx + d * 0.75, top.dy), facet);
      c.drawLine(Offset(top.dx - d * 0.2, top.dy), Offset(o.dx, o.dy + d * 0.95), facet);
      c.drawLine(Offset(top.dx + d * 0.2, top.dy), Offset(o.dx, o.dy + d * 0.95), facet);
    } else {
      // L'étoile gravée, en relief.
      final star = Path();
      for (var i = 0; i < 10; i++) {
        final a = -math.pi / 2 + i * math.pi / 5;
        final rr = i.isEven ? r * 0.5 : r * 0.21;
        final p = o + Offset(math.cos(a), math.sin(a)) * rr;
        i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
      }
      star.close();
      c.drawPath(star.shift(Offset(0, w * 0.015)), Paint()..color = ink);
      c.drawPath(star, Paint()..color = Color.lerp(base, Colors.white, 0.45)!);
    }

    // Le reflet de la lumière.
    c.drawOval(
      Rect.fromCenter(center: o + Offset(-r * 0.34, -r * 0.46), width: r * 0.62, height: r * 0.3),
      Paint()..color = Colors.white.withValues(alpha: 0.45),
    );
  }

  @override
  bool shouldRepaint(_MedalPainter old) => old.medal != medal || old.locked != locked;
}
