import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'glass.dart';

const _noir = Color(0xFF0A0D12);

/// Une plaque de poste de pilotage : un cadre de métal brossé, vissé aux quatre coins, et un fond émaillé
/// encastré dedans, éclairé par le haut. Les panneaux, les messages et le bilan sont tous faits de cette plaque.
class PlaqueMetal extends CustomPainter {
  const PlaqueMetal({required this.rayon, required this.couleurs, this.cadre = 5, this.lueur});

  final double rayon, cadre;
  final List<Color> couleurs;

  /// Un voyant allumé derrière la plaque (alarme, record).
  final Color? lueur;

  static const metal = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF1F4F7), Color(0xFFA3ABB5), Color(0xFFDDE2E7), Color(0xFF868E98), Color(0xFFC4CAD1), Color(0xFF6E7680)],
    stops: [0, 0.22, 0.42, 0.62, 0.8, 1],
  );

  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s, ray = math.min(rayon, s.shortestSide / 2);
    RRect f(double d) => RRect.fromRectAndRadius(r.deflate(d), Radius.circular(math.max(2, ray - d)));
    c.drawRRect(
      f(0).shift(const Offset(0, 5)),
      Paint()
        ..color = const Color(0x77000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    if (lueur case final l?) {
      c.drawRRect(
        f(-1),
        Paint()
          ..color = l
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 11),
      );
    }
    // La tranche, puis le cadre de métal.
    c.drawRRect(f(0).shift(const Offset(0, 2.5)), Paint()..color = const Color(0xFF3A414A));
    c.drawRRect(f(0), Paint()..shader = metal.createShader(r));
    c.drawRRect(
      f(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFF454C55),
    );
    // Le joint noir, puis l'émail.
    c.drawRRect(f(cadre - 1.3), Paint()..color = _noir);
    final fond = f(cadre), z = fond.outerRect;
    c.drawRRect(
      fond,
      Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: couleurs).createShader(z),
    );
    c.save();
    c.clipRRect(fond);
    // L'ombre du cadre sur le fond, puis le reflet de la lampe du poste.
    final haut = Rect.fromLTWH(z.left, z.top, z.width, 7);
    c.drawRect(
      haut,
      Paint()
        ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x66000000), Color(0x00000000)]).createShader(haut),
    );
    final reflet = Path()
      ..moveTo(z.left, z.top)
      ..lineTo(z.left + z.width * 0.62, z.top)
      ..lineTo(z.left + z.width * 0.40, z.bottom)
      ..lineTo(z.left, z.bottom)
      ..close();
    c.drawPath(
      reflet,
      Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0x30FFFFFF), Color(0x06FFFFFF)]).createShader(z),
    );
    c.restore();
    // Les vis, sur le métal des quatre coins.
    if (rayon < 60 && s.height >= 54 && s.width >= 90) {
      final d = ray - (ray - cadre / 2 - 0.4) * 0.7071;
      for (final (i, p) in [Offset(d, d), Offset(s.width - d, d), Offset(d, s.height - d), Offset(s.width - d, s.height - d)].indexed) {
        c.drawCircle(p, 2.1, Paint()..color = const Color(0xFF515963));
        final a = 0.6 + i * 1.1, v = Offset(math.cos(a), math.sin(a)) * 1.5;
        c.drawLine(p - v, p + v, Paint()..color = const Color(0xFFE6EAEE)..strokeWidth = 0.8);
      }
    }
  }

  @override
  bool shouldRepaint(PlaqueMetal o) => o.rayon != rayon || o.cadre != cadre || o.lueur != lueur || !_memes(o.couleurs, couleurs);

  static bool _memes(List<Color> a, List<Color> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// Une plaque sombre pour les questions et les choix : le même métal, un fond bleu nuit.
class PlaqueNuit extends StatelessWidget {
  const PlaqueNuit({
    super.key,
    required this.child,
    this.radius = 18,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;


  static const nuit = [Color(0xFF1D3F86), Color(0xFF122B63), Color(0xFF0B1C45)];

  @override
  Widget build(BuildContext context) => GamePanel(radius: radius, padding: padding, colors: nuit, child: child);
}

/// Un bouton de métal, de la largeur de son texte : une bague, un joint noir, une touche émaillée qui s'enfonce.
class BoutonMetal extends StatefulWidget {
  const BoutonMetal({
    super.key,
    required this.child,
    this.onTap,
    this.onPressChanged,
    this.radius = 14,
    this.padding = const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
    this.tint = const Color(0xFF2367E8),
  });

  final Widget child;
  final VoidCallback? onTap;
  final ValueChanged<bool>? onPressChanged;
  final double radius;
  final EdgeInsetsGeometry padding;
  final Color tint;

  @override
  State<BoutonMetal> createState() => _BoutonMetalState();
}

class _BoutonMetalState extends State<BoutonMetal> {
  bool _bas = false;

  bool get _actif => widget.onTap != null || widget.onPressChanged != null;

  void _presse(bool v) {
    if (_bas == v || !_actif) return;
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
  Widget build(BuildContext context) => Opacity(
    opacity: _actif ? 1 : 0.45,
    child: Listener(
      onPointerDown: (_) => _presse(true),
      onPointerUp: (_) => _presse(false),
      onPointerCancel: (_) => _presse(false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: CustomPaint(
          painter: _Touche(GamePanel.paletteFor(widget.tint).$1, widget.radius, _bas),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 3, 4, 6),
            child: Padding(
              padding: widget.padding,
              child: Transform.translate(
                offset: Offset(0, _bas ? 2 : 0),
                child: DefaultTextStyle.merge(
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    shadows: [Shadow(color: Color(0xCC000820), offset: Offset(0, 1.3), blurRadius: 1)],
                  ),
                  child: IconTheme.merge(
                    data: const IconThemeData(
                      color: Colors.white,
                      shadows: [Shadow(color: Color(0xAA000820), offset: Offset(0, 1.3))],
                    ),
                    child: widget.child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Touche extends CustomPainter {
  const _Touche(this.couleurs, this.rayon, this.bas);

  final List<Color> couleurs;
  final double rayon;
  final bool bas;

  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s, ray = math.min(rayon, s.shortestSide / 2);
    RRect f(double d) => RRect.fromRectAndRadius(r.deflate(d), Radius.circular(math.max(2, ray - d)));
    c.drawRRect(
      f(0).shift(const Offset(0, 3)),
      Paint()
        ..color = const Color(0x66000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    c.drawRRect(f(0), Paint()..shader = PlaqueMetal.metal.createShader(r));
    c.drawRRect(
      f(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFF454C55),
    );
    c.drawRRect(f(2.8), Paint()..color = _noir);
    // La tranche de la touche, puis la touche : elle descend de trois points sous le doigt.
    final z = Rect.fromLTRB(4, bas ? 6 : 3.6, s.width - 4, s.height - (bas ? 4 : 6.8));
    final t = RRect.fromRectAndRadius(z, Radius.circular(math.max(2, ray - 4)));
    if (!bas) c.drawRRect(t.shift(const Offset(0, 2.8)), Paint()..color = Color.lerp(couleurs.last, Colors.black, 0.55)!);
    c.drawRRect(
      t,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [for (final k in couleurs) Color.lerp(k, Colors.black, bas ? 0.18 : 0)!],
        ).createShader(z),
    );
    final h = Rect.fromLTWH(z.left + 4, z.top + 1.5, z.width - 8, z.height * 0.40);
    c.drawRRect(
      RRect.fromRectAndRadius(h, Radius.circular(math.max(2, ray - 6))),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white.withValues(alpha: bas ? 0.14 : 0.38), const Color(0x05FFFFFF)],
        ).createShader(h),
    );
    c.drawRRect(
      t,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x55FFFFFF),
    );
  }

  @override
  bool shouldRepaint(_Touche o) => o.bas != bas || o.rayon != rayon || !PlaqueMetal._memes(o.couleurs, couleurs);
}

/// Un compteur à rouleaux, comme sur les vieux tableaux de bord : chaque chiffre est un tambour qui tourne.
class CompteurRouleaux extends StatelessWidget {
  const CompteurRouleaux(this.texte, {super.key, this.taille = 18, this.couleur = Colors.white, this.depart = false});

  final String texte;
  final double taille;
  final Color couleur;

  /// Part de zéro quand il apparaît (le bilan).
  final bool depart;

  @override
  Widget build(BuildContext context) {
    final t = MediaQuery.textScalerOf(context).scale(taille);
    final style = TextStyle(
      color: couleur,
      fontSize: t,
      height: 1,
      fontWeight: FontWeight.w900,
      fontFeatures: const [FontFeature.tabularFigures()],
      shadows: const [],
    );
    final n = texte.length;
    return Semantics(
      label: texte,
      excludeSemantics: true,
      child: MediaQuery.withNoTextScaling(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // La clé compte depuis la droite : les unités restent les unités quand le nombre s'allonge.
            for (var i = 0; i < n; i++)
              if (int.tryParse(texte[i]) case final d?)
                _Rouleau(key: ValueKey(n - i), chiffre: d, taille: t, style: style, depart: depart, rang: n - i)
              else if (texte[i] == ' ' || texte[i] == ' ' || texte[i] == ' ')
                SizedBox(key: ValueKey(n - i), width: t * 0.16)
              else
                Text(texte[i], key: ValueKey(n - i), style: style.copyWith(shadows: const [Shadow(color: Color(0xAA000820), offset: Offset(0, 1.2))])),
          ],
        ),
      ),
    );
  }
}

class _Rouleau extends StatelessWidget {
  const _Rouleau({super.key, required this.chiffre, required this.taille, required this.style, required this.depart, required this.rang});

  final int chiffre, rang;
  final double taille;
  final TextStyle style;
  final bool depart;

  @override
  Widget build(BuildContext context) {
    final w = taille * 0.74, h = taille * 1.26;
    return Container(
      width: w,
      height: h,
      margin: const EdgeInsets.symmetric(horizontal: 0.6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(taille * 0.13),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF05070B), Color(0xFF2C3440), Color(0xFF39424F), Color(0xFF2C3440), Color(0xFF05070B)],
          stops: [0, 0.28, 0.5, 0.72, 1],
        ),
        border: Border.all(color: _noir, width: 0.8),
      ),
      clipBehavior: Clip.hardEdge,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: depart ? 0 : null, end: chiffre.toDouble()),
        duration: Duration(milliseconds: depart ? 900 + 160 * rang.clamp(0, 6) : 420),
        curve: Curves.easeInOutCubic,
        builder: (_, v, _) {
          final bas = v.floor(), k = v - bas;
          Widget face(int d, double dy) => Positioned(
            left: -4,
            right: -4,
            top: dy * h,
            height: h - 1.6,
            child: Center(child: Text('${d % 10}', style: style)),
          );
          return Stack(clipBehavior: Clip.hardEdge, children: [face(bas, -k), if (k > 0.001) face(bas + 1, 1 - k)]);
        },
      ),
    );
  }
}

/// Un voyant rond : éteint, il est presque noir ; allumé, il brille.
class Voyant extends StatelessWidget {
  const Voyant({super.key, required this.couleur, this.allume = true, this.taille = 9});

  final Color couleur;
  final bool allume;
  final double taille;

  @override
  Widget build(BuildContext context) => Container(
    width: taille,
    height: taille,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(
        center: const Alignment(-0.3, -0.4),
        colors: allume ? [Colors.white, couleur, Color.lerp(couleur, Colors.black, 0.35)!] : [const Color(0xFF4A5260), const Color(0xFF1B212B)],
        stops: allume ? const [0, 0.45, 1] : null,
      ),
      border: Border.all(color: const Color(0xFF8B939D)),
      boxShadow: allume ? [BoxShadow(color: couleur.withValues(alpha: 0.8), blurRadius: 6)] : null,
    ),
  );
}
