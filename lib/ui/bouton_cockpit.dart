import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Un vrai bouton de poste de pilotage : une platine de métal vissée, une collerette, et une touche en relief
/// qui s'enfonce et s'éclaire sous le doigt.
class BoutonCockpit extends StatefulWidget {
  const BoutonCockpit({
    super.key,
    required this.child,
    required this.largeur,
    required this.hauteur,
    this.onTap,
    this.onPressChanged,
    this.couleur = const Color(0xFF2B3444),
    this.rond = false,
    this.allume = false,
    this.lueur = const Color(0xFFFFC94A),
  });

  final Widget child;
  final double largeur, hauteur;
  final VoidCallback? onTap;
  final ValueChanged<bool>? onPressChanged;
  final Color couleur, lueur;
  final bool rond, allume;

  @override
  State<BoutonCockpit> createState() => _BoutonCockpitState();
}

class _BoutonCockpitState extends State<BoutonCockpit> {
  bool _bas = false;

  void _presse(bool v) {
    if (_bas == v) return;
    if (v) HapticFeedback.selectionClick();
    setState(() => _bas = v);
    widget.onPressChanged?.call(v);
  }

  @override
  void dispose() {
    // Le bouton disparaît sous le doigt : la commande est relâchée.
    if (_bas) widget.onPressChanged?.call(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => _presse(true),
    onPointerUp: (_) => _presse(false),
    onPointerCancel: (_) => _presse(false),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      child: CustomPaint(
        painter: _Platine(widget.couleur, widget.lueur, widget.rond, _bas, widget.allume),
        child: SizedBox(
          width: widget.largeur,
          height: widget.hauteur,
          child: Center(
            child: Transform.translate(
              offset: Offset(0, _bas ? 1 : -2),
              child: DefaultTextStyle.merge(
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  shadows: [Shadow(color: Color(0xCC000000), offset: Offset(0, 1.2), blurRadius: 1)],
                ),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Platine extends CustomPainter {
  const _Platine(this.couleur, this.lueur, this.rond, this.bas, this.allume);

  final Color couleur, lueur;
  final bool rond, bas, allume;

  RRect _forme(Rect r, double rayon) => RRect.fromRectAndRadius(r, Radius.circular(rond ? r.shortestSide / 2 : rayon));

  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s, u = s.shortestSide;
    // L'ombre, puis la platine de métal brossé.
    c.drawRRect(
      _forme(r.shift(const Offset(0, 4)), 13),
      Paint()
        ..color = const Color(0x77000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    final metal = rond
        ? const SweepGradient(
            colors: [Color(0xFF9DA5AF), Color(0xFFEFF2F5), Color(0xFF7D858F), Color(0xFFC9CFD6), Color(0xFF6C747E), Color(0xFFE4E8EC), Color(0xFF9DA5AF)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFE6EAEE), Color(0xFF8B939D), Color(0xFFC3C9D0), Color(0xFF6A727C)],
          );
    c.drawRRect(_forme(r, 13), Paint()..shader = metal.createShader(r));
    c.drawRRect(
      _forme(r.deflate(0.6), 12.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFF3C434C),
    );
    // La couronne crantée du bouton rond ; les quatre vis de la platine carrée.
    if (rond) {
      final n = (u * 0.5).round(), o = r.center, cran = Paint()
        ..color = const Color(0x55202830)
        ..strokeWidth = 1.1;
      for (var i = 0; i < n; i++) {
        final a = i / n * 2 * math.pi, d = Offset(math.cos(a), math.sin(a));
        c.drawLine(o + d * (u / 2 - 1.5), o + d * (u / 2 - u * 0.055), cran);
      }
    } else {
      for (final p in [r.topLeft + const Offset(6, 6), r.topRight + const Offset(-6, 6), r.bottomLeft + const Offset(6, -6), r.bottomRight + const Offset(-6, -6)]) {
        c.drawCircle(p, 2.2, Paint()..color = const Color(0xFF59616B));
        c.drawLine(p + const Offset(-1.3, -1.3), p + const Offset(1.3, 1.3), Paint()..color = const Color(0xFFD9DEE3)..strokeWidth = 0.8);
      }
    }
    // Le logement noir, puis la touche bombée.
    final bord = rond ? u * 0.075 : 9.5, puits = _forme(r.deflate(bord), 9);
    c.drawRRect(puits, Paint()..color = const Color(0xFF0A0D12));
    if (allume || bas) {
      c.drawRRect(
        puits,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = lueur
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
    final t = r.deflate(bord + 2.5).shift(Offset(0, bas ? 1.2 : -1.4)), touche = _forme(t, 7.5);
    if (!bas) c.drawRRect(touche.shift(const Offset(0, 3)), Paint()..color = Color.lerp(couleur, Colors.black, 0.6)!);
    final clair = Color.lerp(couleur, Colors.white, allume ? 0.42 : 0.26)!, fonce = Color.lerp(couleur, Colors.black, bas ? 0.45 : 0.30)!;
    c.drawRRect(
      touche,
      Paint()
        ..shader = (rond
                ? RadialGradient(center: const Alignment(-0.28, -0.42), radius: 0.95, colors: [clair, couleur, fonce], stops: const [0, 0.5, 1])
                : LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [clair, couleur, fonce], stops: const [0, 0.35, 1]))
            .createShader(t),
    );
    // Le reflet de la lampe du poste sur le haut de la touche.
    c.save();
    c.clipRRect(touche);
    final reflet = Rect.fromLTWH(t.left + t.width * 0.12, t.top + t.height * 0.03, t.width * 0.76, t.height * 0.36);
    c.drawOval(
      reflet,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white.withValues(alpha: bas ? 0.16 : 0.40), Colors.white.withValues(alpha: 0)],
        ).createShader(reflet),
    );
    c.restore();
    c.drawRRect(
      touche,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.28),
    );
  }

  @override
  bool shouldRepaint(_Platine o) => o.bas != bas || o.allume != allume || o.couleur != couleur || o.lueur != lueur || o.rond != rond;
}

/// Le chevron gravé des touches monter et descendre.
class ChevronGrave extends StatelessWidget {
  const ChevronGrave({super.key, required this.haut});

  final bool haut;

  @override
  Widget build(BuildContext context) => CustomPaint(size: const Size(24, 20), painter: _Chevron(haut));
}

class _Chevron extends CustomPainter {
  const _Chevron(this.haut);

  final bool haut;

  @override
  void paint(Canvas c, Size s) {
    if (!haut) {
      c.translate(0, s.height);
      c.scale(1, -1);
    }
    for (final (dy, k) in const [(0.0, 1.0), (9.0, 0.45)]) {
      final p = Path()
        ..moveTo(2, 10 + dy)
        ..lineTo(s.width / 2, 1.5 + dy)
        ..lineTo(s.width - 2, 10 + dy);
      final trait = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 4.2;
      c.drawPath(p.shift(Offset(0, haut ? 1.4 : -1.4)), trait..color = Color.fromRGBO(0, 0, 0, 0.7 * k));
      c.drawPath(p, trait..color = Color.fromRGBO(255, 255, 255, k));
    }
  }

  @override
  bool shouldRepaint(_Chevron o) => o.haut != haut;
}
