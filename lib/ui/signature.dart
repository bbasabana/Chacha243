import 'package:flutter/material.dart';

/// La signature « Bbasabana », tracée à la plume, d'un seul geste, puis soulignée.
class Signature extends StatelessWidget {
  const Signature({super.key, required this.trace, this.largeur = 150, this.couleur = const Color(0xFF14306E)});

  /// De 0 (rien) à 1 (signé).
  final double trace;
  final double largeur;
  final Color couleur;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(largeur, largeur * 0.40), painter: _Plume(trace.clamp(0.0, 1.0), couleur));
}

class _Plume extends CustomPainter {
  const _Plume(this.trace, this.couleur);

  final double trace;
  final Color couleur;

  /// Chaque lettre : son avance, puis ses courbes (x1, y1, x2, y2, x, y) depuis le point d'entrée, ligne de base à 0.
  static const _a = (13.0, [3.0, -3.0, 6.0, -10.0, 9.5, -9.0, 4.0, -11.5, 0.5, -5.0, 2.5, -1.5, 4.5, 1.5, 8.5, -3.0, 9.8, -9.0, 9.0, -5.0, 8.5, 0.0, 10.5, 0.0, 11.5, 0.0, 12.4, -1.0, 13.0, -2.0]);
  static const _b = (11.5, [4.0, -7.0, 8.0, -19.0, 6.2, -23.0, 4.0, -25.0, 2.6, -13.0, 2.6, -4.0, 2.8, 1.5, 8.0, 0.8, 8.6, -4.0, 9.0, -7.5, 6.4, -8.6, 5.6, -6.0, 6.8, -4.0, 9.6, -4.6, 11.5, -2.0]);
  static const _s = (10.5, [3.0, -4.0, 5.0, -8.5, 5.6, -11.0, 5.6, -7.0, 8.6, -4.0, 6.6, -0.8, 5.4, 0.8, 3.2, 0.2, 2.4, -1.2, 4.4, 1.0, 8.4, 0.6, 10.5, -2.0]);
  static const _n = (13.5, [1.4, -5.0, 2.4, -9.0, 4.0, -9.0, 5.0, -8.6, 3.8, -3.0, 3.2, 0.0, 4.2, -5.0, 7.0, -10.0, 9.0, -9.0, 11.0, -8.0, 8.2, 0.0, 10.6, 0.0, 11.8, 0.0, 12.8, -1.0, 13.5, -2.0]);

  static final Path _chemin = () {
    final p = Path()
      // Le grand B.
      ..moveTo(5, -27)
      ..cubicTo(5, -18, 3, -7, 0, 1)
      ..moveTo(-5, -20)
      ..cubicTo(-2, -32, 19, -34, 17.5, -23)
      ..cubicTo(16.5, -17, 9, -15, 5, -15)
      ..cubicTo(14, -17, 20, -11, 16, -4.5)
      ..cubicTo(12, 1.5, 3, 2, -3, -2)
      ..moveTo(17, -3);
    var x = 17.0;
    for (final (avance, c) in const [_b, _a, _s, _a, _b, _a, _n, _a]) {
      for (var i = 0; i < c.length; i += 6) {
        p.cubicTo(x + c[i], c[i + 1], x + c[i + 2], c[i + 3], x + c[i + 4], c[i + 5]);
      }
      x += avance;
    }
    // Le paraphe : la plume repart, revient sous le nom et file vers la droite.
    p
      ..cubicTo(x + 9, -7, x + 13, 4, x - 8, 6)
      ..cubicTo(x - 45, 9, 28, 7, 16, 11)
      ..cubicTo(36, 9, x - 22, 10, x + 8, 5);
    return p.transform((Matrix4.identity()..setEntry(0, 1, -0.22)).storage);
  }();

  @override
  void paint(Canvas c, Size s) {
    if (trace <= 0) return;
    final b = _chemin.getBounds(), k = (s.width / b.width) < (s.height / b.height) ? s.width / b.width : s.height / b.height;
    c.translate((s.width - b.width * k) / 2, (s.height - b.height * k) / 2);
    c.scale(k);
    c.translate(-b.left, -b.top);
    final traits = _chemin.computeMetrics().toList();
    var reste = traits.fold(0.0, (n, m) => n + m.length) * trace;
    final encre = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 1.25
      ..color = couleur;
    for (final m in traits) {
      if (reste <= 0) break;
      final bout = m.extractPath(0, reste < m.length ? reste : m.length);
      // Le plein et le délié de la plume.
      c.drawPath(bout, encre);
      c.drawPath(bout.shift(const Offset(0.55, 0.2)), encre);
      reste -= m.length;
    }
  }

  @override
  bool shouldRepaint(_Plume o) => o.trace != trace || o.couleur != couleur;
}
