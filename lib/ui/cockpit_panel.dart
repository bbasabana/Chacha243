import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/chacha_game.dart';
import '../theme/chacha_colors.dart';
import 'glass.dart';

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
                Container(
                  margin: const EdgeInsets.only(bottom: 5),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6)),
                  child: const Text(
                    'ALERTE GUERRE',
                    style: TextStyle(
                      color: Color(0xFFA3132A),
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                      shadows: [],
                    ),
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
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 15,
              height: 1.15,
              fontWeight: FontWeight.w900,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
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

/// Une petite barre en relief : un rail sombre bordé de blanc, rempli d'une couleur vive et brillante.
class _Bar extends StatelessWidget {
  const _Bar({required this.width, required this.value, required this.color});

  static const height = 9.0;
  final double width, value;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: const Color(0xFF0B1A4A),
      borderRadius: BorderRadius.circular(height),
      border: Border.all(color: Colors.white, width: 1.4),
    ),
    alignment: Alignment.centerLeft,
    child: Container(
      width: math.max(height - 2.8, (width - 2.8) * value.clamp(0.0, 1.0)),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(height),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(color, Colors.white, 0.5)!, color],
        ),
      ),
    ),
  );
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
      width: 172,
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
                Container(
                  height: 18,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0B1A4A),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: low ? const Color(0xFFFFB0B0) : Colors.white, width: 1.6),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Stack(
                      children: [
                        FractionallySizedBox(
                          widthFactor: f,
                          heightFactor: 1,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color.lerp(color, Colors.white, 0.55)!,
                                  color,
                                  Color.lerp(color, Colors.black, 0.2)!,
                                ],
                              ),
                            ),
                          ),
                        ),
                        // Les repères du quart, de la moitié et des trois quarts.
                        for (final k in const [0.25, 0.5, 0.75])
                          Align(
                            alignment: Alignment(k * 2 - 1, 0),
                            child: Container(width: 1.2, height: 8, color: const Color(0x88FFFFFF)),
                          ),
                        // Le reflet du dessus, comme un tube de verre.
                        Positioned(
                          left: 4,
                          right: 4,
                          top: 1.5,
                          height: 4,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: const Color(0x44FFFFFF),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                        Center(
                          child: Text(
                            '${fuel.clamp(0, 100).round()} %',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                              shadows: [Shadow(color: Colors.black87, blurRadius: 3)],
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ],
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
    final arc = Rect.fromCircle(center: o, radius: r * 0.74);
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
    c.drawLine(
      o,
      o + Offset(math.cos(a), math.sin(a)) * r * 0.78,
      Paint()
        ..color = boost ? const Color(0xFF7CF0A6) : ChachaColors.yellow
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
    c.drawCircle(o, 3, Paint()..color = Colors.white);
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
            child: SizedBox(width: 50, height: 50, child: CustomPaint(painter: painter)),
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
                fontSize: 8,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
            ),
        ],
      ),
    );
  }
}

void _bezel(Canvas c, Offset o, double r) {
  c.drawCircle(o, r, Paint()..color = const Color(0xFF0B1424));
  c.drawCircle(
    o,
    r,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = Colors.white,
  );
}

/// L'horizon artificiel : ciel bleu, terre brune, qui basculent avec l'assiette.
class _HorizonPainter extends CustomPainter {
  _HorizonPainter(this.pitch);

  final double pitch;

  @override
  void paint(Canvas c, Size s) {
    final o = s.center(Offset.zero);
    final r = s.shortestSide / 2;
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCircle(center: o, radius: r)));
    c.translate(o.dx, o.dy);
    c.rotate(-pitch * 0.6);
    final shift = (pitch * r * 1.6).clamp(-r * 0.8, r * 0.8);
    c.drawRect(Rect.fromLTRB(-r * 2, -r * 2, r * 2, shift), Paint()..color = ChachaColors.sky);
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
    c.drawCircle(
      o,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0x88FFFFFF),
    );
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
        o + Offset(math.cos(a), math.sin(a)) * r * 0.78,
        o + Offset(math.cos(a), math.sin(a)) * r * 0.92,
        Paint()
          ..color = Colors.white
          ..strokeWidth = 1.5,
      );
    }
    void hand(double turns, double len, double width, Color color) {
      final a = -math.pi / 2 + turns * math.pi * 2;
      c.drawLine(
        o,
        o + Offset(math.cos(a), math.sin(a)) * r * len,
        Paint()
          ..color = color
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }

    hand(feet / 100000, 0.45, 3.5, ChachaColors.yellow);
    hand(feet / 10000, 0.75, 2, Colors.white);
    c.drawCircle(o, 2.5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_AltimeterPainter old) => old.feet != feet;
}
