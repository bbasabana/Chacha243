import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../game/chacha_game.dart';
import '../theme/chacha_colors.dart';
import '../trois_d/vues.dart';
import 'passenger_art.dart';

/// Le petit écran de bord : la cabine vue depuis l'avant, les passagers, l'hôtesse dans l'allée.
class CabinCameraView extends StatefulWidget {
  const CabinCameraView({super.key, required this.shot, required this.fill, required this.onClose});

  final CabinCameraShot shot;
  final double fill;
  final VoidCallback onClose;

  @override
  State<CabinCameraView> createState() => _CabinCameraViewState();
}

class _CabinCameraViewState extends State<CabinCameraView> with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();
  final _temps = Stopwatch()..start();

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Un petit écran de bord en relief : bord blanc, tranche sombre dessous, comme les panneaux du jeu.
    // Plus de bulles de conversation : on voit la cabine, le pilote garde les yeux sur le ciel.
    return Container(
      width: 240,
      decoration: BoxDecoration(
        color: const Color(0xFF0B1B3A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0xFF0B2A7E), offset: Offset(0, 3.5)),
          BoxShadow(color: Color(0x55000000), blurRadius: 10, offset: Offset(0, 6)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 112,
            child: Stack(
              fit: StackFit.expand,
              children: [
                IgnorePointer(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: Vues3D.pret
                          ? VuePainter(
                              (c, z) => Vues3D.cabine(c, z, _temps.elapsedMilliseconds / 1000, plein: widget.fill, parle: widget.shot.seat),
                              repaint: _clock,
                            )
                          : _CabinPainter(_clock, widget.shot.seat, widget.fill),
                    ),
                  ),
                ),
                // L'image d'une vraie caméra : les bords s'assombrissent, le voyant rouge clignote.
                const IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(radius: 1.05, colors: [Color(0x00000000), Color(0x00000000), Color(0x77000814)], stops: [0, 0.62, 1]),
                    ),
                  ),
                ),
                Positioned(
                  left: 9,
                  bottom: 7,
                  child: IgnorePointer(
                    child: Row(
                      children: [
                        AnimatedBuilder(
                          animation: _clock,
                          builder: (_, _) => Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: (_clock.value * 8) % 1 < 0.6 ? const Color(0xFFFF3B30) : const Color(0x55FF3B30),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'CABINE',
                          style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.4, shadows: [Shadow(blurRadius: 3)]),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  top: 0,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onClose,
                    child: const Padding(
                      padding: EdgeInsets.all(6),
                      child: Icon(Icons.close_rounded, color: Colors.white, size: 15),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // La publicité de bord a sa propre bande, sous l'image : le logo, le nom, et ce qu'elle propose.
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _clock,
              builder: (context, _) {
                final first = _clock.value < 0.5;
                return AnimatedSwitcher(
                  duration: const Duration(milliseconds: 500),
                  child: first
                      ? const _CabinAd(key: ValueKey(1), logo: 'assets/ads/zwacolis.png', nom: 'ZwaColis', text: 'Vos colis entre l\'Europe et l\'Afrique')
                      : const _CabinAd(key: ValueKey(2), logo: 'assets/ads/jompiks.png', nom: 'Académie Digitale', text: 'Jompik\'s technology'),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// La bande d'une marque : assez haute pour que le texte respire.
class _CabinAd extends StatelessWidget {
  const _CabinAd({super.key, required this.logo, required this.nom, required this.text});

  final String logo, nom, text;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    color: Colors.white,
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
    child: Row(
      children: [
        Image.asset(logo, width: 25, height: 25, cacheWidth: 100),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(nom, maxLines: 1, style: const TextStyle(color: Color(0xFF0B1B3A), fontSize: 13, height: 1.2, fontWeight: FontWeight.w900)),
              const SizedBox(height: 2),
              Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF4A5670), fontSize: 10.5, height: 1.2, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    ),
  );
}

class _CabinPainter extends CustomPainter {
  _CabinPainter(this.clock, this.speaker, this.fill) : super(repaint: clock);

  final Animation<double> clock;
  final int speaker;
  final double fill;

  static const _rows = [0.5, 0.72, 1.0];
  static final _busts = <(PassengerKind, int), ui.Picture>{};

  /// À chaque escale, d'autres tenues : le portrait garde sa forme, ses habits changent.
  static ui.Picture _bust(PassengerKind kind, [int outfit = 0]) => _busts[(kind, outfit)] ??= () {
    final r = ui.PictureRecorder();
    PassengerPainter(kind, outfit: outfit).paint(Canvas(r), const Size(100, 100));
    return r.endRecording();
  }();

  void _person(Canvas c, PassengerKind kind, Offset bottom, double size, [int outfit = 0]) {
    c.save();
    c.translate(bottom.dx - size / 2, bottom.dy - size);
    c.scale(size / 100);
    c.drawPicture(_bust(kind, outfit));
    c.restore();
  }

  double _depth(double z) {
    final i = z.floor().clamp(0, _rows.length - 2);
    return _rows[i] + (_rows[i + 1] - _rows[i]) * (z - i);
  }

  double _floor(Size s, double scale) => s.height * (1.217 * scale - 0.196);

  /// Quelqu'un debout dans l'allée : le buste, puis le corps jusqu'au sol.
  void _standing(Canvas c, Size s, PassengerKind kind, double z, double side, bool crew) {
    final scale = _depth(z);
    final size = s.height * 0.5 * scale;
    final floor = _floor(s, scale);
    final x = s.width / 2 + side * s.width * scale;
    final bust = Offset(x, floor - size * 0.8);
    final color = crew ? const Color(0xFF16305F) : const Color(0xFF8E4A2B);
    c.drawRect(
      Rect.fromCenter(center: Offset(x, floor - size * 0.5), width: size * 0.56, height: size),
      Paint()..color = color,
    );
    _person(c, kind, bust, size);
    if (crew) {
      c.drawRect(
        Rect.fromLTWH(x - size * 0.34, bust.dy - size * 0.2, size * 0.68, size * 0.24),
        Paint()..color = color,
      );
      c.drawPath(
        Path()
          ..moveTo(x - size * 0.12, bust.dy - size * 0.24)
          ..lineTo(x + size * 0.12, bust.dy - size * 0.24)
          ..lineTo(x, bust.dy - size * 0.06)
          ..close(),
        Paint()..color = ChachaColors.yellow,
      );
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, bust.dy - size * 0.92), width: size * 0.34, height: size * 0.11),
          Radius.circular(size * 0.04),
        ),
        Paint()..color = color,
      );
    }
  }

  @override
  void paint(Canvas c, Size s) {
    final turn = clock.value * 2 * math.pi;
    final rect = Offset.zero & s;
    c.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF4EEDF), Color(0xFFC9C0AC)],
        ).createShader(rect),
    );
    final v = Offset(s.width / 2, s.height * 0.16);
    final lines = Paint()
      ..color = const Color(0x55776B55)
      ..strokeWidth = 1;
    c.drawLine(v.translate(-14, -6), const Offset(0, 0), lines);
    c.drawLine(v.translate(14, -6), Offset(s.width, 0), lines);
    // Les hublots, de plus en plus grands vers nous
    for (final r in _rows) {
      for (final side in [-1.0, 1.0]) {
        final w = Rect.fromCenter(
          center: Offset(v.dx + side * s.width * 0.5 * r * 0.9, v.dy + s.height * 0.02),
          width: 9 * r,
          height: 15 * r,
        );
        c.drawRRect(RRect.fromRectAndRadius(w, Radius.circular(4 * r)), Paint()..color = const Color(0xFF7CC4F2));
      }
    }
    // L'allée
    c.drawPath(
      Path()
        ..moveTo(v.dx - 6, v.dy)
        ..lineTo(v.dx + 6, v.dy)
        ..lineTo(s.width * 0.66, s.height)
        ..lineTo(s.width * 0.34, s.height)
        ..close(),
      Paint()..color = const Color(0xFF344A6B),
    );

    const kinds = PassengerKind.values;
    final occupied = (12 * fill.clamp(0.85, 1.0)).ceil();
    final hostess = 1 + 0.75 * math.sin(turn);
    var seat = 0;
    for (var row = 0; row < _rows.length; row++) {
      final r = _rows[row];
      final size = s.height * 0.5 * r;
      final floor = _floor(s, r);
      for (final (place, far) in const [(0.17, -1.0), (0.37, -1.0), (0.17, 1.0), (0.37, 1.0)]) {
        final x = v.dx + far * place * s.width * r * 1.05;
        final back = Rect.fromCenter(center: Offset(x, floor - size * 0.52), width: size * 0.86, height: size * 1.05);
        final radius = Radius.circular(size * 0.14);
        c.drawRRect(
          RRect.fromRectAndRadius(back, radius),
          Paint()..color = Color.lerp(const Color(0xFF1B4F8F), const Color(0xFF2A70BD), r / _rows.last)!,
        );
        // L'appui-tête, comme sur les vrais sièges
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(x, back.top + size * 0.14), width: size * 0.66, height: size * 0.26),
            radius,
          ),
          Paint()..color = const Color(0xFFE6E8EC),
        );
        // Tout le monde n'est pas dans l'ordre des sièges : l'avion se remplit en quinconce.
        if ((seat * 5) % 12 < occupied) {
          final talking = seat == speaker % 12;
          final bob = math.sin(turn * (talking ? 8 : 1) + seat * 1.3) * size * (talking ? 0.03 : 0.012);
          final at = Offset(x, floor - size * 0.08 + bob);
          final crowd = ChachaGame.crowd;
          _person(
            c,
            kinds[(seat * 3 + row + crowd * 3) % kinds.length],
            at,
            size,
            crowd == 0 ? 0 : 1 + (seat + crowd) % 6,
          );
          if (talking) {
            final dots = Paint()..color = Colors.white;
            for (var d = 0; d < 3; d++) {
              final up = math.sin(turn * 12 + d) > 0 ? 1.5 : 0.0;
              c.drawCircle(Offset(x - 5 + d * 5.0, at.dy - size * 1.02 - up), 1.6, dots);
            }
          }
        }
        seat++;
      }
      if (row == 0) _standing(c, s, PassengerKind.youngMan, 0.5, -0.05, false);
      if (hostess >= row && hostess < row + 1) _standing(c, s, PassengerKind.youngWoman, hostess, 0.03, true);
    }
  }

  @override
  bool shouldRepaint(_CabinPainter old) => old.speaker != speaker || old.fill != fill;
}
