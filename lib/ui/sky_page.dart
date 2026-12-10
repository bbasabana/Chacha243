import 'package:flutter/material.dart';

import '../game/scenery.dart';
import '../painting/flag_painter.dart';
import '../theme/chacha_colors.dart';
import 'glass.dart';

/// Un écran du menu dans le style de l'accueil : le ciel bleu, ses nuages, l'étoile et la bande du drapeau,
/// avec en haut le bouton retour et le titre. Les fiches en verre bleu nuit se posent dessus.
class SkyPage extends StatelessWidget {
  const SkyPage({super.key, required this.title, this.tag, this.trailing, required this.child});

  final String title;

  /// Une petite étiquette jaune à côté du titre (« 1960 – 2027 »).
  final String? tag;

  /// À droite du titre (un compteur, un bouton).
  final Widget? trailing;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const CustomPaint(painter: _Sky()),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      GlassButton(
                        onTap: () => Navigator.of(context).pop(),
                        padding: const EdgeInsets.all(10),
                        radius: 16,
                        child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 14),
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            height: 1.1,
                            fontWeight: FontWeight.w900,
                            shadows: [Shadow(color: Color(0x40001433), blurRadius: 8, offset: Offset(0, 2))],
                          ),
                        ),
                      ),
                      if (tag case final t?) ...[
                        const SizedBox(width: 14),
                        Glass(
                          radius: 12,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          tint: const Color(0x66F7D618),
                          child: Text(
                            t,
                            style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900),
                          ),
                        ),
                      ],
                      const Spacer(),
                      ?trailing,
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(child: child),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Une étiquette jaune pour ranger une liste (« ANNÉES 1960 »), comme sur les affiches du jeu.
class SkyLabel extends StatelessWidget {
  const SkyLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: ChachaColors.yellow,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Color(0x33001433), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(color: ChachaColors.ink, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.2),
      ),
    );
  }
}

/// Le ciel de l'accueil, sans l'avion : dégradé, nuages, étoile, bande du drapeau et reflet de verre.
class _Sky extends CustomPainter {
  const _Sky();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [ChachaColors.skyLight, ChachaColors.sky, ChachaColors.skyDeep],
          stops: [0, 0.55, 1],
        ).createShader(rect),
    );
    final unit = h / 420;
    for (final (x, y, r) in [
      (0.08, 0.92, 22.0),
      (0.5, 0.97, 16.0),
      (0.62, 0.86, 26.0),
      (0.78, 0.3, 14.0),
      (0.97, 0.7, 20.0),
    ]) {
      Scenery.cloud(canvas, Offset(w * x, h * y), unit * r);
    }

    // La bande du drapeau, en bas, qui monte vers la droite
    final a = Offset(-w * 0.1, h * 1.08), b = Offset(w * 1.1, h * 0.62);
    for (final (color, width) in [(ChachaColors.yellow, h * 0.14), (ChachaColors.red, h * 0.1)]) {
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = color
          ..strokeWidth = width,
      );
    }

    // L'étoile, en haut à droite
    final star = Offset(w * 0.93, h * 0.17);
    Scenery.glow(canvas, star, h * 0.02, ChachaColors.yellow);
    canvas.drawPath(FlagPainter.starPath(star, h * 0.07), Paint()..color = ChachaColors.yellow);

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.6, -0.8),
          radius: 1.2,
          colors: [Color(0x55FFFFFF), Color(0x00FFFFFF)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_Sky old) => false;
}
