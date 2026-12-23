import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Le mouvement d'un bouton du jeu : sous le doigt, il s'écrase et rebondit, une onde part, des étincelles volent.
/// [actif] : tant que le bouton travaille (le turbo), un anneau de feu tourne autour et des traits de vitesse filent.
class TouchFx extends StatefulWidget {
  const TouchFx({super.key, required this.child, this.couleur = const Color(0xFF9CC4FF), this.actif = false, this.sens = Offset.zero});

  final Widget child;
  final Color couleur;
  final bool actif;

  /// La direction du geste : la flèche du haut pousse vers le haut.
  final Offset sens;

  @override
  State<TouchFx> createState() => _TouchFxState();
}

class _TouchFxState extends State<TouchFx> with TickerProviderStateMixin {
  late final _appui = AnimationController(vsync: this, duration: const Duration(milliseconds: 90), reverseDuration: const Duration(milliseconds: 420));
  late final _onde = AnimationController(vsync: this, duration: const Duration(milliseconds: 620));
  late final _feu = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void initState() {
    super.initState();
    if (widget.actif) _feu.repeat();
  }

  @override
  void didUpdateWidget(TouchFx old) {
    super.didUpdateWidget(old);
    if (widget.actif == old.actif) return;
    if (widget.actif) {
      _onde.forward(from: 0);
      _feu.repeat();
    } else {
      _feu
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _appui.dispose();
    _onde.dispose();
    _feu.dispose();
    super.dispose();
  }

  void _lache() => _appui.reverse();

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (_) {
      _appui.forward();
      _onde.forward(from: 0);
    },
    onPointerUp: (_) => _lache(),
    onPointerCancel: (_) => _lache(),
    child: AnimatedBuilder(
      animation: Listenable.merge([_appui, _onde, _feu]),
      builder: (_, child) {
        // Au relâchement, le bouton dépasse sa taille puis se pose : un ressort.
        final a = _appui.status == AnimationStatus.reverse
            ? 1 - Curves.elasticOut.transform(1 - _appui.value)
            : Curves.easeOut.transform(_appui.value);
        final bat = widget.actif ? 0.02 * math.sin(_feu.value * math.pi * 4) : 0.0;
        return CustomPaint(
          painter: _TouchPainter(_onde.isAnimating ? _onde.value : 0, widget.actif ? _feu.value : -1, widget.couleur),
          child: Transform.translate(
            offset: widget.sens * (7 * a),
            child: Transform.scale(scaleX: 1 - 0.07 * a + bat, scaleY: 1 - 0.13 * a + bat, child: child),
          ),
        );
      },
      child: widget.child,
    ),
  );
}

class _TouchPainter extends CustomPainter {
  _TouchPainter(this.onde, this.feu, this.couleur);

  final double onde, feu;
  final Color couleur;

  @override
  void paint(Canvas c, Size s) {
    final o = s.center(Offset.zero), r = s.shortestSide / 2;
    if (onde > 0) {
      final k = Curves.easeOutCubic.transform(onde), f = 1 - onde;
      for (final (d, w) in const [(0.55, 5.0), (0.32, 2.5)]) {
        c.drawCircle(o, r * (1 + d * k), Paint()..style = PaintingStyle.stroke..strokeWidth = w * f + 0.5..color = couleur.withValues(alpha: 0.8 * f));
      }
      for (var i = 0; i < 12; i++) {
        final a = i * math.pi / 6 + 0.3, d = r * (1.02 + (0.4 + 0.25 * (i % 3)) * k), u = Offset(math.cos(a), math.sin(a));
        c.drawLine(o + u * d, o + u * (d + 9 * f), Paint()..strokeCap = StrokeCap.round..strokeWidth = 3.2 * f + 0.4..color = (i.isEven ? Colors.white : couleur).withValues(alpha: f));
      }
    }
    if (feu < 0) return;
    // L'anneau de feu du turbo, et les traits de vitesse qui partent derrière.
    final cercle = Rect.fromCircle(center: o, radius: r + 5);
    c.drawCircle(
      o,
      r + 5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..shader = SweepGradient(
          transform: GradientRotation(feu * math.pi * 2),
          colors: const [Color(0x00FFC400), Color(0xFFFFC400), Color(0xFFFFFFFF), Color(0x00FF5A1F), Color(0xFFFF5A1F), Color(0xFFFFE27A), Color(0x00FFC400)],
        ).createShader(cercle),
    );
    for (var i = 0; i < 9; i++) {
      final k = (feu * 2 + i * 0.37) % 1, y = o.dy + ((i * 0.618) % 1 - 0.5) * r * 1.7, x = o.dx - r * 0.9 - k * r * 1.1;
      c.drawLine(Offset(x, y), Offset(x - 12 - 14 * k, y), Paint()..strokeCap = StrokeCap.round..strokeWidth = 2.4..color = const Color(0xFFFFE27A).withValues(alpha: 0.75 * (1 - k)));
    }
  }

  @override
  bool shouldRepaint(_TouchPainter o) => o.onde != onde || o.feu != feu || o.couleur != couleur;
}
