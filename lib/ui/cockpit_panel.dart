import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/chacha_game.dart';
import '../theme/chacha_colors.dart';
import 'glass.dart';
import 'metal.dart';

/// Le tableau de bord : assiette, altitude, kérosène, vitesse et état de l'avion.
///
/// En zone de turbulence, il passe au rouge ; kérosène bas, l'aiguille clignote.
class CockpitPanel extends StatelessWidget {
  const CockpitPanel({super.key, required this.hud, this.tankWrap});

  final HudState hud;

  /// Entoure le réservoir : l'écran de jeu y repère où envoyer les gouttes de kérosène.
  final Widget Function(Widget tank)? tankWrap;

  @override
  Widget build(BuildContext context) {
    final war = hud.inZone;
    final low = hud.fuel < 25;
    return GamePanel(
      colors: war ? GamePanel.war : GamePanel.blue,
      edge: war ? GamePanel.warEdge : GamePanel.blueEdge,
      padding: const EdgeInsets.fromLTRB(8, 7, 12, 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // À gauche : les trois cadrans (assiette, altitude, vitesse), le réservoir en dessous.
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _Dial(
                    label: 'ASSIETTE',
                    value: '${(-hud.pitch * 57.3).round() >= 0 ? '+' : ''}${(-hud.pitch * 57.3).round()}°',
                    painter: _HorizonPainter(hud.pitch),
                  ),
                  _Dial(
                    label: 'ALTITUDE',
                    value: '${(hud.altitude / 100).round() * 100} ft',
                    painter: _AltimeterPainter(hud.altitude),
                  ),
                  _Dial(
                    label: hud.boost ? 'TURBO' : 'VITESSE',
                    value: '${hud.speedKmh.round()} km/h',
                    painter: _SpeedPainter(hud.speedKmh, hud.boost),
                    hot: hud.boost,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              (tankWrap ?? (w) => w)(_Tank(fuel: hud.fuel, reserve: hud.reserve, low: low)),
            ],
          ),
          const SizedBox(width: 10),
          // À droite : les passagers, l'état de l'avion et sa protection.
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (war)
                const Padding(
                  padding: EdgeInsets.only(bottom: 5),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Voyant(couleur: Color(0xFFFFD34D)),
                      SizedBox(width: 5),
                      Text('ALERTE GUERRE', style: TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w900, letterSpacing: 1)),
                    ],
                  ),
                ),
              _small(Icons.groups_rounded, 'PASSAGERS', '${hud.passengers} / ${hud.seats}'),
              const SizedBox(height: 6),
              // Sous 25 %, l'état passe en rouge et demande la réparation : un choc de plus peut faire tomber l'avion.
              _small(
                Icons.build_rounded,
                'ÉTAT',
                '${hud.condition.round()} %',
                hot: hud.condition <= 25 ? 'RÉPARER' : null,
                color: hud.condition <= 25 ? const Color(0xFFFFD0D0) : Colors.white,
              ),
              const SizedBox(height: 4),
              _Bar(
                width: 96,
                value: hud.condition / 100,
                color: hud.condition < 35 ? ChachaColors.red : const Color(0xFF3DDC84),
              ),
              if (hud.armor > 0) ...[
                const SizedBox(height: 6),
                _small(
                  Icons.shield_rounded,
                  'PROTECTION',
                  '${(hud.armor * 100).round()} %',
                  color: const Color(0xFFCFEAFF),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  static Widget _small(IconData icon, String label, String value, {String? hot, Color color = Colors.white}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: ChachaColors.yellow),
          const SizedBox(width: 3),
          Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1),
          ),
        ],
      ),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: CompteurRouleaux(value, taille: 13.5, couleur: color),
          ),
          if (hot != null) ...[
            const SizedBox(width: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: const Color(0xFFFFD84A),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: Colors.white),
              ),
              child: Text(
                hot,
                style: const TextStyle(color: Color(0xFF5E0A16), fontSize: 9, fontWeight: FontWeight.w900, shadows: []),
              ),
            ),
          ],
        ],
      ),
    ],
  );
}

/// L'état de l'avion : douze voyants en ligne dans un puits noir, qui s'éteignent un à un.
class _Bar extends StatelessWidget {
  const _Bar({required this.width, required this.value, required this.color});

  final double width, value;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(width, 11), painter: _Voyants(value.clamp(0.0, 1.0), color));
}

class _Voyants extends CustomPainter {
  const _Voyants(this.part, this.couleur);

  final double part;
  final Color couleur;

  @override
  void paint(Canvas c, Size s) {
    final r = RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(3.5));
    c.drawRRect(r, Paint()..color = const Color(0xFF070B14));
    c.drawRRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFFAEB6C0),
    );
    const n = 12;
    final l = (s.width - 5) / n, pleins = (part * n).ceil();
    for (var i = 0; i < n; i++) {
      final z = Rect.fromLTWH(2.5 + i * l + 0.6, 2.6, l - 1.2, s.height - 5.2);
      c.drawRRect(
        RRect.fromRectAndRadius(z, const Radius.circular(1.2)),
        i < pleins
            ? (Paint()
                ..shader = LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color.lerp(couleur, Colors.white, 0.6)!, couleur, Color.lerp(couleur, Colors.black, 0.25)!],
                ).createShader(z))
            : (Paint()..color = const Color(0xFF1C2433)),
      );
    }
  }

  @override
  bool shouldRepaint(_Voyants o) => o.part != part || o.couleur != couleur;
}

/// Le réservoir : un bidon de kérosène rouge, et une grosse jauge en relief qui se vide de droite à gauche,
/// verte, puis orange, puis rouge. La réserve s'écrit dessous : elle se verse toute seule à 12 %.
class _Tank extends StatelessWidget {
  const _Tank({required this.fuel, required this.reserve, required this.low});

  final double fuel;
  final double reserve;
  final bool low;

  @override
  Widget build(BuildContext context) {
    final f = (fuel / 100).clamp(0.0, 1.0);
    final color = fuel < 25
        ? ChachaColors.red
        : fuel < 50
        ? const Color(0xFFFFA62B)
        : const Color(0xFF3DDC84);
    return SizedBox(
      width: 184,
      child: Row(
        children: [
          const SizedBox(width: 26, height: 30, child: CustomPaint(painter: JerrycanPainter())),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Text(
                      'KÉROSÈNE',
                      style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1),
                    ),
                    const Spacer(),
                    Text(
                      reserve >= 1 ? '+ réserve ${reserve.round()} %' : 'pas de réserve',
                      style: TextStyle(
                        color: reserve >= 1 ? const Color(0xFFB8FFCB) : Colors.white.withValues(alpha: 0.7),
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                SizedBox(
                  height: 21,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: f),
                    duration: const Duration(milliseconds: 400),
                    builder: (_, v, _) => CustomPaint(
                      painter: _TubePainter(v, color, low),
                      child: Center(
                        child: Text(
                          '${fuel.clamp(0, 100).round()} %',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            height: 1,
                            fontWeight: FontWeight.w900,
                            shadows: [Shadow(color: Colors.black, blurRadius: 3), Shadow(color: Colors.black87, offset: Offset(0, 1))],
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Le niveau du kérosène dans un tube de verre, tenu par deux bagues de métal, avec ses graduations.
class _TubePainter extends CustomPainter {
  const _TubePainter(this.part, this.couleur, this.bas);

  final double part;
  final Color couleur;
  final bool bas;

  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s, tube = RRect.fromRectAndRadius(r.deflate(1.5), Radius.circular(s.height / 2 - 1.5));
    c.drawRRect(tube.inflate(1.5), Paint()..shader = PlaqueMetal.metal.createShader(r));
    c.drawRRect(tube.inflate(0.2), Paint()..color = const Color(0xFF05080F));
    c.save();
    c.clipRRect(tube.deflate(1));
    c.drawRect(r, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF0A1020), Color(0xFF26324A), Color(0xFF0D1424)]).createShader(r));
    final w = s.width * part;
    if (w > 0) {
      final z = Rect.fromLTWH(0, 0, w, s.height);
      c.drawRect(
        z,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color.lerp(couleur, Colors.black, 0.15)!, Color.lerp(couleur, Colors.white, 0.35)!, couleur, Color.lerp(couleur, Colors.black, 0.45)!],
            stops: const [0, 0.3, 0.6, 1],
          ).createShader(z),
      );
      // La surface du liquide, bombée au bout.
      c.drawOval(Rect.fromCenter(center: Offset(w, s.height / 2), width: 5, height: s.height - 3), Paint()..color = Color.lerp(couleur, Colors.white, 0.65)!);
    }
    for (var i = 1; i < 10; i++) {
      final x = s.width * i / 10, grand = i == 5;
      c.drawLine(Offset(x, s.height), Offset(x, s.height - (grand ? 8 : 4.5)), Paint()..color = Color.fromRGBO(255, 255, 255, grand ? 0.95 : 0.6)..strokeWidth = grand ? 1.4 : 1);
    }
    // Le reflet du verre.
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(9, 3, s.width - 18, s.height * 0.24), const Radius.circular(4)),
      Paint()..color = const Color(0x4DFFFFFF),
    );
    c.restore();
    for (final x in [7.0, s.width - 11]) {
      final b = Rect.fromLTWH(x, 0, 4, s.height);
      c.drawRect(b, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF8B939D), Color(0xFFF1F4F7), Color(0xFF6A727C)]).createShader(b));
    }
    if (bas) {
      c.drawRRect(
        tube.inflate(1),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFFFF5A5A),
      );
    }
  }

  @override
  bool shouldRepaint(_TubePainter o) => o.part != part || o.couleur != couleur || o.bas != bas;
}

/// Un bidon de kérosène rouge, en relief : poignée, bouchon, le X embouti sur le flanc.
class JerrycanPainter extends CustomPainter {
  const JerrycanPainter({this.color = const Color(0xFFE53935)});

  final Color color;

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.06, h * 0.22, w * 0.88, h * 0.76),
      Radius.circular(w * 0.14),
    );
    // La tranche sombre dessous, puis le corps éclairé par le haut.
    c.drawRRect(body.shift(Offset(0, h * 0.04)), Paint()..color = Color.lerp(color, Colors.black, 0.55)!);
    c.drawRRect(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(color, Colors.white, 0.35)!, color, Color.lerp(color, Colors.black, 0.25)!],
        ).createShader(body.outerRect),
    );
    // La poignée et le bouchon.
    final dark = Paint()..color = Color.lerp(color, Colors.black, 0.4)!;
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.14, h * 0.04, w * 0.42, h * 0.22), Radius.circular(w * 0.08)),
      dark,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.24, h * 0.1, w * 0.22, h * 0.1), Radius.circular(w * 0.04)),
      Paint()..color = Color.lerp(color, Colors.white, 0.2)!,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.64, h * 0.06, w * 0.22, h * 0.2), Radius.circular(w * 0.05)),
      Paint()..color = const Color(0xFFF7D618),
    );
    // Le X embouti.
    final x = Paint()
      ..color = Color.lerp(color, Colors.black, 0.3)!
      ..strokeWidth = math.max(1, w * 0.07)
      ..strokeCap = StrokeCap.round;
    c.drawLine(Offset(w * 0.24, h * 0.36), Offset(w * 0.76, h * 0.86), x);
    c.drawLine(Offset(w * 0.76, h * 0.36), Offset(w * 0.24, h * 0.86), x);
    c.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, w * 0.06)
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(JerrycanPainter old) => old.color != color;
}

/// Le compteur de vitesse : un arc vert, jaune puis rouge, l'aiguille ; il s'allume quand le TURBO pousse.
class _SpeedPainter extends CustomPainter {
  _SpeedPainter(this.kmh, this.boost);

  final double kmh;
  final bool boost;

  static const _max = 1100.0;

  @override
  void paint(Canvas c, Size s) {
    final o = s.center(Offset.zero);
    final r = s.shortestSide / 2;
    _bezel(c, o, r);
    const start = math.pi * 0.75, sweep = math.pi * 1.5;
    final arc = Rect.fromCircle(center: o, radius: r * 0.72);
    for (final (from, to, color) in const [
      (0.0, 0.6, Color(0xFF3DDC84)),
      (0.6, 0.82, Color(0xFFFFC42B)),
      (0.82, 1.0, Color(0xFFFF5A5A)),
    ]) {
      c.drawArc(
        arc,
        start + sweep * from,
        sweep * (to - from),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.16
          ..color = color.withValues(alpha: 0.85),
      );
    }
    final k = (kmh / _max).clamp(0.0, 1.0);
    final a = start + sweep * k;
    if (boost) {
      c.drawCircle(
        o,
        r * 0.98,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = const Color(0xFF7CF0A6),
      );
    }
    for (var i = 0; i <= 10; i++) {
      final g = start + sweep * i / 10, d = Offset(math.cos(g), math.sin(g));
      c.drawLine(o + d * r * 0.60, o + d * r * (i.isEven ? 0.46 : 0.53), Paint()..color = Colors.white..strokeWidth = 1.1);
    }
    _aiguille(c, o, a, r * 0.70, 2.3, boost ? const Color(0xFF7CF0A6) : const Color(0xFFFFB02E));
    _axe(c, o, 3.6);
    _verre(c, o, r);
  }

  @override
  bool shouldRepaint(_SpeedPainter old) => (old.kmh - kmh).abs() > 2 || old.boost != boost;
}

class _Dial extends StatelessWidget {
  const _Dial({required this.label, required this.painter, this.value, this.hot = false});

  final String label;
  final String? value;
  final CustomPainter painter;
  final bool hot;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Color(0x66000000), blurRadius: 4, offset: Offset(0, 2))],
            ),
            child: SizedBox(width: 54, height: 54, child: CustomPaint(painter: painter)),
          ),
          const SizedBox(height: 2),
          Text(
            value ?? label,
            style: TextStyle(
              color: Colors.white,
              fontSize: value == null ? 8.5 : 10.5,
              fontWeight: FontWeight.w900,
              letterSpacing: value == null ? 1 : 0,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (value != null)
            Text(
              label,
              style: TextStyle(
                color: hot ? const Color(0xFFB8FFCB) : ChachaColors.yellow,
                fontSize: 8.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.8,
              ),
            ),
        ],
      ),
    );
  }
}

/// Le boîtier d'un cadran : une bague de métal tournée, puis un fond noir creusé.
void _bezel(Canvas c, Offset o, double r) {
  final z = Rect.fromCircle(center: o, radius: r);
  c.drawCircle(
    o,
    r,
    Paint()
      ..shader = const SweepGradient(
        colors: [Color(0xFF9DA5AF), Color(0xFFF3F6F8), Color(0xFF6C747E), Color(0xFFC9CFD6), Color(0xFF59616B), Color(0xFFE4E8EC), Color(0xFF9DA5AF)],
      ).createShader(z),
  );
  c.drawCircle(o, r * 0.89, Paint()..color = const Color(0xFF05070B));
  c.drawCircle(
    o,
    r * 0.86,
    Paint()..shader = const RadialGradient(center: Alignment(0, 0.25), colors: [Color(0xFF2B3648), Color(0xFF0B111C)]).createShader(z),
  );
}

/// Le verre du cadran : un croissant de lumière en haut à gauche.
void _verre(Canvas c, Offset o, double r) {
  final z = Rect.fromCircle(center: o, radius: r * 0.86);
  c.save();
  c.clipPath(Path()..addOval(z));
  c.drawOval(
    Rect.fromCenter(center: o.translate(-r * 0.12, -r * 0.62), width: r * 1.7, height: r * 0.95),
    Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x66FFFFFF), Color(0x08FFFFFF)]).createShader(z),
  );
  c.restore();
}

/// Une vraie aiguille : effilée, un contrepoids derrière l'axe, son ombre sur le cadran.
void _aiguille(Canvas c, Offset o, double angle, double long, double large, Color couleur) {
  final d = Offset(math.cos(angle), math.sin(angle)), n = Offset(-d.dy, d.dx);
  final p = Path()
    ..moveTo((o + d * long).dx, (o + d * long).dy)
    ..lineTo((o + n * large).dx, (o + n * large).dy)
    ..lineTo((o - d * long * 0.24).dx, (o - d * long * 0.24).dy)
    ..lineTo((o - n * large).dx, (o - n * large).dy)
    ..close();
  c.drawPath(p.shift(const Offset(0.8, 1.6)), Paint()..color = const Color(0x99000000));
  c.drawPath(p, Paint()..color = couleur);
}

void _axe(Canvas c, Offset o, double r) => c.drawCircle(
  o,
  r,
  Paint()..shader = const RadialGradient(center: Alignment(-0.4, -0.5), colors: [Colors.white, Color(0xFF59616B)]).createShader(Rect.fromCircle(center: o, radius: r)),
);

/// L'horizon artificiel : ciel bleu, terre brune, qui basculent avec l'assiette.
class _HorizonPainter extends CustomPainter {
  _HorizonPainter(this.pitch);

  final double pitch;

  @override
  void paint(Canvas c, Size s) {
    final o = s.center(Offset.zero);
    final r = s.shortestSide / 2;
    _bezel(c, o, r);
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCircle(center: o, radius: r * 0.86)));
    c.translate(o.dx, o.dy);
    c.rotate(-pitch * 0.6);
    final shift = (pitch * r * 1.6).clamp(-r * 0.8, r * 0.8);
    c.drawRect(Rect.fromLTRB(-r * 2, -r * 2, r * 2, shift), Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1560C8), Color(0xFF7CC4F2)]).createShader(Rect.fromLTRB(-r, -r, r, shift)));
    c.drawRect(Rect.fromLTRB(-r * 2, shift, r * 2, r * 2), Paint()..color = const Color(0xFF8A5A2B));
    c.drawLine(
      Offset(-r * 2, shift),
      Offset(r * 2, shift),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 1.5,
    );
    for (final k in [-1, 1]) {
      c.drawLine(
        Offset(-r * 0.25, shift + k * r * 0.3),
        Offset(r * 0.25, shift + k * r * 0.3),
        Paint()
          ..color = const Color(0xAAFFFFFF)
          ..strokeWidth = 1,
      );
    }
    c.restore();
    // La maquette de l'avion, fixe au centre
    final mock = Paint()
      ..color = ChachaColors.yellow
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    c.drawLine(o.translate(-r * 0.55, 0), o.translate(-r * 0.18, 0), mock);
    c.drawLine(o.translate(r * 0.18, 0), o.translate(r * 0.55, 0), mock);
    c.drawCircle(o, 2.5, mock);
    _verre(c, o, r);
  }

  @override
  bool shouldRepaint(_HorizonPainter old) => old.pitch != pitch;
}

/// L'altimètre : une grande aiguille pour les milliers de pieds, une petite pour les dizaines de milliers.
class _AltimeterPainter extends CustomPainter {
  _AltimeterPainter(this.feet);

  final double feet;

  @override
  void paint(Canvas c, Size s) {
    final o = s.center(Offset.zero);
    final r = s.shortestSide / 2;
    _bezel(c, o, r);
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      c.drawLine(
        o + Offset(math.cos(a), math.sin(a)) * r * 0.66,
        o + Offset(math.cos(a), math.sin(a)) * r * 0.81,
        Paint()
          ..color = Colors.white
          ..strokeWidth = 1.5,
      );
    }
    _aiguille(c, o, -math.pi / 2 + feet / 100000 * math.pi * 2, r * 0.42, 3, const Color(0xFFFFB02E));
    _aiguille(c, o, -math.pi / 2 + feet / 10000 * math.pi * 2, r * 0.68, 2, Colors.white);
    _axe(c, o, 3.4);
    _verre(c, o, r);
  }

  @override
  bool shouldRepaint(_AltimeterPainter old) => old.feet != feet;
}
