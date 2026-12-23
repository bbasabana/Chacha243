import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/chacha_game.dart';
import 'glass.dart';

/// Le hangar de l'entretien : l'avion à l'abri sous la charpente, le capot du moteur ouvert,
/// un mécanicien à la clé sous l'aile, un autre sur l'échelle qui soude, le chariot à outils rouge.
/// [progress] va de 0 à 1 : les traces du choc et la fumée s'effacent à mesure que le travail avance.
class GaragePainter extends CustomPainter {
  GaragePainter({required this.t, required this.progress, this.damaged = false});

  final double t, progress;
  final bool damaged;

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final floorY = h * 0.8;
    _hangar(c, s, floorY);
    // L'avion : un peu plus de la moitié de la largeur, posé sur ses roues et ses cales.
    final len = w * 0.64;
    final x0 = w * 0.16, axis = floorY - h * 0.27;
    _plane(c, x0, axis, len, h);
    _people(c, x0, axis, len, floorY, h);
    // La lumière des lampes par-dessus tout, très douce.
    for (final lx in [w * 0.25, w * 0.75]) {
      final cone = Path()
        ..moveTo(lx - w * 0.02, h * 0.16)
        ..lineTo(lx + w * 0.02, h * 0.16)
        ..lineTo(lx + w * 0.16, floorY)
        ..lineTo(lx - w * 0.16, floorY)
        ..close();
      c.drawPath(
        cone,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x40FFF3C4), Color(0x00FFF3C4)],
          ).createShader(Rect.fromLTWH(lx - w * 0.16, h * 0.16, w * 0.32, floorY - h * 0.16)),
      );
    }
  }

  void _hangar(Canvas c, Size s, double floorY) {
    final w = s.width, h = s.height;
    // Le mur du fond, en tôle ondulée.
    final wall = Rect.fromLTWH(0, 0, w, floorY);
    c.drawRect(
      wall,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2A3442), Color(0xFF465263), Color(0xFF5B6779)],
        ).createShader(wall),
    );
    final rib = Paint()
      ..color = const Color(0x22000000)
      ..strokeWidth = 1;
    for (var x = 0.0; x < w; x += w / 34) {
      c.drawLine(Offset(x, h * 0.18), Offset(x, floorY), rib);
    }
    // La charpente : une poutre en arc et ses croisillons.
    final truss = Paint()
      ..color = const Color(0xFF1A212B)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    c.drawLine(Offset(0, h * 0.14), Offset(w, h * 0.14), truss);
    c.drawLine(Offset(0, h * 0.04), Offset(w, h * 0.04), truss);
    for (var i = 0; i < 12; i++) {
      final x = i * w / 11;
      c.drawLine(Offset(x, h * 0.04), Offset(x + w / 22, h * 0.14), truss..strokeWidth = 1.2);
      c.drawLine(Offset(x + w / 22, h * 0.14), Offset(x + w / 11, h * 0.04), truss);
    }
    // Les lampes suspendues.
    for (final lx in [w * 0.25, w * 0.75]) {
      c.drawLine(Offset(lx, h * 0.14), Offset(lx, h * 0.17), Paint()..color = const Color(0xFF111111));
      c.drawArc(
        Rect.fromCenter(center: Offset(lx, h * 0.18), width: w * 0.06, height: h * 0.06),
        math.pi,
        math.pi,
        true,
        Paint()..color = const Color(0xFF2B2F35),
      );
      c.drawCircle(Offset(lx, h * 0.18), w * 0.008, Paint()..color = const Color(0xFFFFF3C4));
    }
    // Une affiche de sécurité et une étagère de pièces au mur.
    c.drawRect(Rect.fromLTWH(w * 0.04, h * 0.3, w * 0.07, h * 0.16), Paint()..color = const Color(0xFFE8C52E));
    c.drawRect(Rect.fromLTWH(w * 0.05, h * 0.33, w * 0.05, h * 0.015), Paint()..color = const Color(0xFF222222));
    c.drawRect(Rect.fromLTWH(w * 0.05, h * 0.37, w * 0.035, h * 0.015), Paint()..color = const Color(0xFF222222));
    for (var k = 0; k < 2; k++) {
      final y = h * (0.32 + k * 0.14);
      c.drawRect(Rect.fromLTWH(w * 0.86, y, w * 0.11, h * 0.012), Paint()..color = const Color(0xFF8A8F96));
      for (var j = 0; j < 3; j++) {
        c.drawRect(
          Rect.fromLTWH(w * (0.87 + j * 0.033), y - h * 0.06, w * 0.025, h * 0.06),
          Paint()..color = const [Color(0xFF2F6DB5), Color(0xFFCE1021), Color(0xFF3E8E5A)][(j + k) % 3],
        );
      }
    }
    // Le sol en béton, sa ligne jaune, et le reflet des lampes.
    final floor = Rect.fromLTWH(0, floorY, w, h - floorY);
    c.drawRect(
      floor,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF8C9096), Color(0xFF5F646B)],
        ).createShader(floor),
    );
    c.drawRect(Rect.fromLTWH(0, floorY + (h - floorY) * 0.55, w, 2), Paint()..color = const Color(0xFFE8C52E));
    c.drawLine(Offset(0, floorY), Offset(w, floorY), Paint()..color = const Color(0xFF2B2F35));
  }

  void _plane(Canvas c, double x0, double axis, double len, double h) {
    Offset p(double x, double y) => Offset(x0 + x * len / 100, axis + y * len / 100);
    final fh = len * 0.11;
    // L'ombre sous l'avion.
    c.drawOval(
      Rect.fromCenter(center: p(50, 0) + Offset(0, h * 0.25), width: len * 0.9, height: h * 0.05),
      Paint()
        ..color = const Color(0x44000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    // La dérive.
    final fin = Path()
      ..moveTo(p(4, -5.2).dx, p(4, -5.2).dy)
      ..lineTo(p(-1, -21).dx, p(-1, -21).dy)
      ..lineTo(p(9, -21).dx, p(9, -21).dy)
      ..lineTo(p(18, -5.2).dx, p(18, -5.2).dy)
      ..close();
    c.drawPath(fin, Paint()..color = const Color(0xFF1C5DB8));
    // Le fuselage, éclairé par-dessus.
    final body = RRect.fromRectAndRadius(
      Rect.fromLTRB(p(2, 0).dx, axis - fh / 2, p(100, 0).dx, axis + fh / 2),
      Radius.circular(fh / 2),
    );
    c.drawRRect(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFFFF), Color(0xFFE6E9EE), Color(0xFFA9B0BA)],
        ).createShader(body.outerRect),
    );
    // La bande bleue et les hublots.
    c.drawRect(
      Rect.fromLTRB(p(6, 0).dx, axis + fh * 0.05, p(97, 0).dx, axis + fh * 0.16),
      Paint()..color = const Color(0xFF1C5DB8),
    );
    for (var k = 0; k < 18; k++) {
      c.drawCircle(p(20 + k * 3.8, 0) - Offset(0, fh * 0.12), fh * 0.07, Paint()..color = const Color(0xFF2B3440));
    }
    // Le cockpit.
    c.drawPath(
      Path()
        ..moveTo(p(92, 0).dx, axis - fh * 0.12)
        ..lineTo(p(95.5, 0).dx, axis - fh * 0.3)
        ..lineTo(p(98, 0).dx, axis - fh * 0.12)
        ..close(),
      Paint()..color = const Color(0xFF1E2A36),
    );
    // L'aile, et le moteur dessous, capot ouvert pendant le travail.
    final wing = Path()
      ..moveTo(p(40, 2).dx, p(40, 2).dy)
      ..lineTo(p(62, 2).dx, p(62, 2).dy)
      ..lineTo(p(52, 8).dx, p(52, 8).dy)
      ..lineTo(p(38, 8).dx, p(38, 8).dy)
      ..close();
    c.drawPath(wing, Paint()..color = const Color(0xFF8E96A3));
    final nacelle = RRect.fromRectAndRadius(
      Rect.fromLTRB(p(44, 0).dx, p(0, 8).dy, p(60, 0).dx, p(0, 14).dy),
      Radius.circular(len * 0.03),
    );
    c.drawRRect(
      nacelle,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFD7DBE1), Color(0xFF8E96A3)],
        ).createShader(nacelle.outerRect),
    );
    final open = progress < 1 ? 1.0 : 0.0;
    if (open > 0) {
      // Le capot relevé, et les entrailles du moteur : tuyaux, aubes.
      final inside = Rect.fromLTRB(p(48, 0).dx, p(0, 9).dy, p(56, 0).dx, p(0, 13).dy);
      c.drawRect(inside, Paint()..color = const Color(0xFF3A3F47));
      for (var k = 0; k < 4; k++) {
        c.drawLine(
          Offset(inside.left + inside.width * (0.15 + k * 0.23), inside.top),
          Offset(inside.left + inside.width * (0.1 + k * 0.23), inside.bottom),
          Paint()
            ..color = const Color(0xFFB0753A)
            ..strokeWidth = 1.2,
        );
      }
      c.drawLine(
        Offset(inside.left, inside.top),
        Offset(inside.left - len * 0.02, inside.top - len * 0.06),
        Paint()
          ..color = const Color(0xFFC9CED6)
          ..strokeWidth = len * 0.012,
      );
    }
    // Le train et ses cales jaunes.
    for (final x in [18.0, 52.0, 88.0]) {
      final top = p(x, 4);
      final wheel = p(x, 0) + Offset(0, h * 0.25 - len * 0.022);
      c.drawLine(
        top,
        wheel,
        Paint()
          ..color = const Color(0xFF555B63)
          ..strokeWidth = len * 0.012,
      );
      c.drawCircle(wheel, len * 0.022, Paint()..color = const Color(0xFF15171A));
      c.drawCircle(wheel, len * 0.009, Paint()..color = const Color(0xFF9AA0A8));
      c.drawRect(
        Rect.fromLTWH(wheel.dx + len * 0.022, wheel.dy, len * 0.018, len * 0.02),
        Paint()..color = const Color(0xFFE8C52E),
      );
    }
    // Les traces du choc : elles pâlissent à mesure que le travail avance, et la fumée s'arrête.
    if (damaged && progress < 1) {
      final k = 1 - progress;
      for (final (x, y, r) in [(30.0, -1.0, 4.0), (66.0, 1.0, 3.2), (82.0, -2.0, 2.4)]) {
        c.drawCircle(
          p(x, y),
          len * r / 100,
          Paint()
            ..color = Color.fromRGBO(30, 26, 22, 0.55 * k)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
        );
      }
      for (var i = 0; i < 4; i++) {
        final age = (t * 0.5 + i / 4) % 1;
        c.drawCircle(
          p(58, -6) + Offset(-age * len * 0.08, -age * h * 0.35),
          len * (0.02 + age * 0.04),
          Paint()..color = Color.fromRGBO(80, 80, 84, 0.35 * (1 - age) * k),
        );
      }
    }
  }

  void _people(Canvas c, double x0, double axis, double len, double floorY, double h) {
    Offset p(double x) => Offset(x0 + x * len / 100, floorY);
    final working = progress < 1;
    // Le mécanicien du moteur : debout sous l'aile, il tourne sa clé.
    _mechanic(c, p(57), h * 0.25, const Color(0xFFE07B1E), arm: working ? math.sin(t * 7) * 0.5 - 0.9 : -0.2);
    // L'échelle à la queue, et celui qui soude dessus.
    final lx = p(26).dx, top = axis + len * 0.02;
    final ladder = Paint()
      ..color = const Color(0xFFB8BEC6)
      ..strokeWidth = 1.6;
    c.drawLine(Offset(lx - len * 0.03, floorY), Offset(lx, top), ladder);
    c.drawLine(Offset(lx + len * 0.03, floorY), Offset(lx + len * 0.006, top), ladder);
    for (var k = 1; k < 5; k++) {
      final y = floorY - (floorY - top) * k / 5;
      final spread = len * 0.03 * (1 - k / 5);
      c.drawLine(Offset(lx - spread, y), Offset(lx + spread + len * 0.006, y), ladder..strokeWidth = 1.1);
    }
    final stand = Offset(lx, floorY - (floorY - top) * 0.55);
    _mechanic(c, stand, h * 0.22, const Color(0xFF2F6DB5), arm: -1.4);
    if (working) {
      // Les étincelles de la soudure contre le fuselage.
      final spot = Offset(lx + len * 0.06, axis + len * 0.01);
      c.drawCircle(spot, len * 0.012, Paint()..color = const Color(0xFFFFF6D0));
      c.drawCircle(
        spot,
        len * 0.03,
        Paint()
          ..color = const Color(0x55FFB54A)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
      final r = math.Random((t * 18).floor());
      for (var i = 0; i < 7; i++) {
        final a = math.pi * (0.15 + r.nextDouble() * 0.8);
        final d = len * (0.02 + r.nextDouble() * 0.06);
        c.drawLine(
          spot,
          spot + Offset(math.cos(a) * d, math.sin(a) * d),
          Paint()
            ..color = const Color(0xFFFFD36B)
            ..strokeWidth = 1,
        );
      }
    }
    // Le chariot à outils rouge, et la cheffe d'atelier avec sa tablette.
    final cart = Rect.fromLTWH(p(96).dx, floorY - h * 0.15, len * 0.11, h * 0.13);
    c.drawRRect(RRect.fromRectAndRadius(cart, const Radius.circular(2)), Paint()..color = const Color(0xFFCE1021));
    for (var k = 1; k < 3; k++) {
      c.drawLine(
        Offset(cart.left + 2, cart.top + cart.height * k / 3),
        Offset(cart.right - 2, cart.top + cart.height * k / 3),
        Paint()
          ..color = const Color(0xFF7A0A14)
          ..strokeWidth = 1,
      );
    }
    for (final wx in [cart.left + 3, cart.right - 3]) {
      c.drawCircle(Offset(wx, floorY), 2.2, Paint()..color = const Color(0xFF15171A));
    }
    _mechanic(c, p(110), h * 0.25, const Color(0xFF3E8E5A), arm: 0.3, tablet: true);
  }

  /// Un mécanicien en combinaison, casque sur la tête ; [arm] incline son bras de travail.
  void _mechanic(Canvas c, Offset foot, double tall, Color suit, {double arm = 0, bool tablet = false}) {
    final u = tall / 10;
    final shade = Color.lerp(suit, Colors.black, 0.3)!;
    // Les jambes et les chaussures de sécurité.
    final leg = Paint()
      ..color = shade
      ..strokeWidth = u * 1.3
      ..strokeCap = StrokeCap.round;
    c.drawLine(foot + Offset(-u * 0.6, -u * 0.4), foot + Offset(-u * 0.5, -u * 4.2), leg);
    c.drawLine(foot + Offset(u * 0.6, -u * 0.4), foot + Offset(u * 0.5, -u * 4.2), leg);
    for (final sx in [-0.7, 0.7]) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(foot.dx + sx * u - u * 0.6, foot.dy - u * 0.6, u * 1.5, u * 0.6),
          Radius.circular(u * 0.3),
        ),
        Paint()..color = const Color(0xFF1C1C1C),
      );
    }
    // Le buste en combinaison, la bande réfléchissante.
    final torso = RRect.fromRectAndRadius(
      Rect.fromLTWH(foot.dx - u * 1.4, foot.dy - u * 8, u * 2.8, u * 4.2),
      Radius.circular(u),
    );
    c.drawRRect(
      torso,
      Paint()
        ..shader = LinearGradient(
          colors: [Color.lerp(suit, Colors.white, 0.2)!, suit, shade],
        ).createShader(torso.outerRect),
    );
    c.drawRect(
      Rect.fromLTWH(foot.dx - u * 1.4, foot.dy - u * 5.4, u * 2.8, u * 0.45),
      Paint()..color = const Color(0xFFE6F0C0),
    );
    // Le bras de travail, et la clé ou la tablette.
    final shoulder = foot + Offset(u * 0.9, -u * 7.4);
    final hand = shoulder + Offset(math.cos(arm) * u * 3.2, math.sin(arm) * u * 3.2);
    c.drawLine(
      shoulder,
      hand,
      Paint()
        ..color = suit
        ..strokeWidth = u * 1.1
        ..strokeCap = StrokeCap.round,
    );
    if (tablet) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: hand, width: u * 1.6, height: u * 2.1),
          Radius.circular(u * 0.2),
        ),
        Paint()..color = const Color(0xFF1E2A36),
      );
    } else {
      c.drawLine(
        hand,
        hand + Offset(math.cos(arm - 0.6) * u * 1.8, math.sin(arm - 0.6) * u * 1.8),
        Paint()
          ..color = const Color(0xFFC9CED6)
          ..strokeWidth = u * 0.6
          ..strokeCap = StrokeCap.round,
      );
    }
    // La tête et le casque jaune.
    final head = foot + Offset(0, -u * 9);
    c.drawCircle(head, u * 1.05, Paint()..color = const Color(0xFF5A3A24));
    c.drawArc(
      Rect.fromCircle(center: head + Offset(0, -u * 0.15), radius: u * 1.2),
      math.pi,
      math.pi,
      true,
      Paint()..color = const Color(0xFFF2C230),
    );
    c.drawLine(
      head + Offset(-u * 1.4, -u * 0.12),
      head + Offset(u * 1.5, -u * 0.12),
      Paint()
        ..color = const Color(0xFFD9A400)
        ..strokeWidth = u * 0.35,
    );
  }

  @override
  bool shouldRepaint(GaragePainter old) => old.t != t || old.progress != progress;
}

/// Le hangar qui s'anime tout seul : le travail avance de 0 à 1 en [seconds], ou suit [progress] quand on le donne.
class GarageScene extends StatefulWidget {
  const GarageScene({super.key, this.progress, this.seconds = 4.5, this.damaged = false});

  final double? progress;
  final double seconds;
  final bool damaged;

  @override
  State<GarageScene> createState() => _GarageSceneState();
}

class _GarageSceneState extends State<GarageScene> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(days: 1))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(10),
    child: AnimatedBuilder(
      animation: _c,
      builder: (_, _) {
        final t = _c.lastElapsedDuration == null ? 0.0 : _c.lastElapsedDuration!.inMicroseconds / 1e6;
        final k = widget.progress ?? math.min(1.0, t / widget.seconds);
        return CustomPaint(
          painter: GaragePainter(t: t, progress: k, damaged: widget.damaged),
        );
      },
    ),
  );
}

/// La réparation après un crash : l'avion au garage, et ce que coûte la réparation.
class RepairPanel extends StatelessWidget {
  const RepairPanel({super.key, required this.bill, required this.broke});

  final String bill;
  final bool broke;

  @override
  Widget build(BuildContext context) {
    final parts = bill.split(' · ');
    return GamePanel(
      colors: broke ? GamePanel.war : GamePanel.blue,
      edge: broke ? GamePanel.warEdge : GamePanel.blueEdge,
      radius: 16,
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          const SizedBox(width: 150, height: 84, child: GarageScene(damaged: true)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'AU GARAGE · RÉPARATION',
                  style: TextStyle(
                    color: Color(0xFFFFE27A),
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.3,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  parts.first,
                  style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900),
                ),
                if (parts.length > 1)
                  Text(
                    parts.skip(1).join(' · '),
                    style: const TextStyle(color: Color(0xFFE8F0FF), fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                if (broke)
                  const Text(
                    'Pas assez d\'argent pour réparer l\'avion : recommence en 1960 et récolte de l\'argent.',
                    style: TextStyle(color: Color(0xFFFFE0E0), fontSize: 12, fontWeight: FontWeight.w700),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// L'entretien en vol (un kit attrapé) : un loader vert en relief apparaît tout seul à côté de l'avion,
/// la clé serre, la bague se remplit ; il s'en va quand l'avion est à 100 %.
class MaintenanceCard extends StatelessWidget {
  const MaintenanceCard({super.key, required this.game});

  final ChachaGame game;

  static const width = 210.0;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: game.maint,
    builder: (context, k, _) {
      // La position de l'avion n'existe qu'une fois le jeu posé à l'écran : rien à montrer avant un entretien.
      if (k == null) return const SizedBox.shrink();
      final size = MediaQuery.sizeOf(context);
      // Au-dessus de l'avion quand il vole bas, en dessous quand il vole haut : il ne cache jamais l'avion.
      final above = game.planeY > size.height * 0.42;
      final gap = game.planeLength * 0.22 + 12;
      final left = (game.planeX - width / 2).clamp(12.0, math.max(12.0, size.width - width - 12)).toDouble();
      return Stack(
        children: [
          Positioned(
            left: left,
            width: width,
            top: above ? null : game.planeY + gap,
            bottom: above ? size.height - game.planeY + gap : null,
            // Il apparaît d'un petit bond.
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.6, end: 1),
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutBack,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: MaintPill(progress: k),
            ),
          ),
        ],
      );
    },
  );
}

/// Le loader de l'entretien en vol : une bague qui se remplit, une clé qui serre, une barre et le pourcentage,
/// dans un panneau vert en relief comme les autres boutons du jeu.
class MaintPill extends StatefulWidget {
  const MaintPill({super.key, required this.progress});

  final double progress;

  @override
  State<MaintPill> createState() => _MaintPillState();
}

class _MaintPillState extends State<MaintPill> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final k = widget.progress.clamp(0.0, 1.0);
    return Material(
      type: MaterialType.transparency,
      child: GamePanel(
        colors: GamePanel.green,
        edge: GamePanel.greenEdge,
        radius: 999,
        padding: const EdgeInsets.fromLTRB(5, 5, 14, 6),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF0A4D24)),
              child: AnimatedBuilder(
                animation: _c,
                builder: (_, _) => CustomPaint(painter: _RingPainter(k, _c.value)),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'ENTRETIEN EN VOL',
                            maxLines: 1,
                            style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 0.8),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${(k * 100).round()} %',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Container(
                    height: 9,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0A4D24),
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: Colors.white, width: 1.3),
                    ),
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: math.max(0.06, k),
                      heightFactor: 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(5),
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFFFFF3B0), Color(0xFFF5C518)],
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
      ),
    );
  }
}

/// La bague verte qui se remplit, une étincelle qui court au bout, et la clé qui serre au milieu.
class _RingPainter extends CustomPainter {
  _RingPainter(this.k, this.t);

  final double k, t;

  @override
  void paint(Canvas canvas, Size size) {
    // Dessinée pour 24 points, agrandie à la taille de sa place.
    canvas.save();
    canvas.scale(size.width / 24);
    _paint(canvas, const Size(24, 24));
    canvas.restore();
  }

  void _paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 2;
    canvas.drawCircle(c, r, Paint()..color = const Color(0x33000000));
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..color = const Color(0x33FFFFFF),
    );
    final sweep = math.max(0.02, k) * math.pi * 2;
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..shader = const SweepGradient(
          colors: [Color(0xFF3FCF7A), Color(0xFF9CFFC4), Color(0xFF3FCF7A)],
        ).createShader(rect),
    );
    // L'étincelle au bout de la bague.
    final a = -math.pi / 2 + sweep;
    final tip = c + Offset(math.cos(a), math.sin(a)) * r;
    final glow = 0.6 + 0.4 * math.sin(t * math.pi * 2);
    canvas.drawCircle(tip, 3.2, Paint()..color = Color.fromRGBO(156, 255, 196, 0.35 * glow));
    canvas.drawCircle(tip, 1.5, Paint()..color = Colors.white);
    // La clé : elle serre d'un petit coup, puis revient.
    final turn = math.sin(t * math.pi * 2) * 0.45;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-0.8 + turn);
    final p = Paint()..color = const Color(0xFFE8EEF5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, 1.5), width: 2.4, height: 9),
        const Radius.circular(1.2),
      ),
      p,
    );
    // La tête ouverte de la clé.
    final head = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: const Offset(0, -3.6), radius: 3.1)),
      Path()..addRect(Rect.fromCenter(center: const Offset(0, -5.4), width: 2.2, height: 3.6)),
    );
    canvas.drawPath(head, p);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.k != k || o.t != t;
}
