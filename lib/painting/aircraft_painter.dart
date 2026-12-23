import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/aircraft_types.dart';
import '../data/eras.dart';
import '../theme/chacha_colors.dart';
import 'flag_painter.dart';

/// Dessine un avion vu de profil, nez à droite, avec un ombrage qui lui donne du volume.
///
/// Tout est vectoriel : le même dessin reste net d'un téléphone à un écran 4K.
/// Le dessin occupe une boîte de 100 × 50 unités, mise à l'échelle de [box].
class AircraftPainter {
  const AircraftPainter._();

  static void paint(
    Canvas canvas,
    Size box,
    AircraftType type,
    Livery livery, {
    double propPhase = 0,
    double gear = 0,
    bool landingLight = false,
    double blink = 0,
  }) {
    livery = type.livery ?? livery;
    final u = box.width / 100;
    canvas.save();
    canvas.translate(0, box.height * 0.5);
    canvas.scale(u);

    final h = type.bodyHeight / 2;
    final body = _bodyPath(type, h);

    if (landingLight) _drawLandingLight(canvas, h);
    _drawFarWing(canvas, type, h, livery);
    if (type.layout == EngineLayout.rearJets) _drawRearEngine(canvas, h, far: true);
    _drawTail(canvas, type, h, livery);
    if (gear > 0) _drawGear(canvas, type, h, gear);
    _drawBody(canvas, body, type, h, livery);
    _drawWindows(canvas, type, h);
    _drawStabilizer(canvas, h, livery);
    if (type.layout == EngineLayout.rearJets) _drawRearEngine(canvas, h);
    if (type.layout == EngineLayout.triJet) _drawTailEngine(canvas, h);
    _drawNearWing(canvas, type, h, livery, propPhase);
    _drawLights(canvas, type, h, blink);

    canvas.restore();
  }

  // ------------------------------------------------------------- pour la 3D

  static bool _miroir = false;

  /// La peinture à plat d'une compagnie, posée ensuite sur l'avion en 3D : les deux flancs et la dérive (le nom se lit
  /// des deux côtés), le dessus des ailes, puis la palette des capots et du métal. L'image mesure 100 × 100 unités.
  static void peinture(Canvas canvas, AircraftType t, Livery livery) {
    final l = t.livery ?? livery, h = t.bodyHeight / 2;
    canvas.drawRect(const Rect.fromLTWH(0, 0, 100, 100), Paint()..color = l.body);
    for (final (axe, miroir) in const [(32.0, false), (72.0, true)]) {
      _miroir = miroir;
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(0, axe - 32, 100, axe + 8));
      canvas.translate(0, axe);
      canvas.drawRect(const Rect.fromLTRB(0, -32, 100, 8), Paint()..color = l.tail);
      _drawTail(canvas, t, h, l);
      final top = t.hump ? -h * 1.8 : -h * 1.01;
      canvas.save();
      canvas.clipPath(
        t.hump
            ? (Path()
                ..addRect(Rect.fromLTRB(0, -h * 1.01, 100, h * 1.1))
                ..addRect(Rect.fromLTRB(56, top, 100, 0)))
            : (Path()..addRect(Rect.fromLTRB(0, top, 100, h * 1.1))),
      );
      canvas.drawRect(
        Rect.fromLTRB(0, top, 100, h * 1.1),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [l.body, l.body, l.belly, l.belly],
            stops: const [0, 0.62, 0.8, 1],
          ).createShader(Rect.fromLTRB(0, -h, 100, h)),
      );
      canvas.drawRect(Rect.fromLTRB(0, h * 0.02, 100, h * 0.2), Paint()..color = l.stripe);
      canvas.drawRect(Rect.fromLTRB(0, h * 0.26, 100, h * 0.36), Paint()..color = l.stripe2);
      if (l.nose != null) {
        final y0 = top - 1;
        Path biais(double a, double b) => Path()
          ..moveTo(a, y0)
          ..lineTo(b, y0)
          ..lineTo(b > 100 ? b : b - 10, h + 1)
          ..lineTo(a - 10, h + 1)
          ..close();
        canvas.drawPath(biais(66, 101), Paint()..color = l.nose!);
        canvas.drawPath(biais(63.2, 66), Paint()..color = ChachaColors.red);
        canvas.drawPath(biais(62.2, 63.2), Paint()..color = ChachaColors.yellow);
      }
      if (l.word != null) {
        final size = l.wordSize * 0.78;
        _paintWord(canvas, l.word!, l.wordX, -h * 0.5, size, l.wordColor, serif: l.wordSerif, weight: FontWeight.w900);
        if (l.wordSub != null) {
          _paintWord(canvas, l.wordSub!, l.wordX - 27, -h * 0.55, size * 0.4, l.wordColor, weight: FontWeight.w800, spacing: 0.5);
        }
      }
      if (l.fuselageFlag case final flag?) {
        final r = Rect.fromLTWH(20, -h * 0.05, 3.6, 2.4);
        FlagPainter.paintFlag(canvas, r, flag);
      }
      _drawWindows(canvas, t, h, vitres: false);
      // Les tôles du fuselage : à peine visibles, comme sur un vrai avion.
      final tole = Paint()
        ..color = const Color(0x14001433)
        ..strokeWidth = 0.09;
      for (var x = 14.0; x < 92; x += 6.5) {
        canvas.drawLine(Offset(x, top), Offset(x, h), tole);
      }
      canvas.drawLine(Offset(8, -h * 0.72), Offset(92, -h * 0.72), tole);
      canvas.drawLine(Offset(8, h * 0.55), Offset(92, h * 0.55), tole);
      canvas.restore();
      canvas.restore();
    }
    _miroir = false;
    // Le dessus et le dessous des ailes : métal clair, bord d'attaque poli, volets, ailerons et spoilers.
    canvas.save();
    canvas.translate(0, 81);
    const metal = Color(0xFFC3CAD3), dessous = Color(0xFFAAB2BD);
    canvas.drawRect(const Rect.fromLTWH(0, 0, 60, 9.2), Paint()..color = metal);
    canvas.drawRect(const Rect.fromLTWH(0, 9.2, 60, 9.8), Paint()..color = dessous);
    canvas.drawRect(const Rect.fromLTWH(0, 0, 60, 1.2), Paint()..color = const Color(0xFFE6EBF1));
    final trait = Paint()
      ..color = const Color(0x5A28323F)
      ..strokeWidth = 0.14;
    canvas.drawLine(const Offset(0, 1.2), const Offset(60, 1.2), trait);
    canvas.drawLine(const Offset(0, 6.4), const Offset(60, 6.4), trait..strokeWidth = 0.22);
    canvas.drawLine(const Offset(3, 5.2), const Offset(27, 5.2), trait..strokeWidth = 0.12);
    for (final x in const [9.0, 15.0, 21.0, 27.0, 38.0, 41.0, 54.0]) {
      canvas.drawLine(Offset(x, x < 28 ? 5.2 : 6.4), Offset(x, 9.0), trait);
    }
    for (var x = 5.0; x < 60; x += 7) {
      canvas.drawLine(Offset(x, 1.2), Offset(x, 6.4), Paint()..color = const Color(0x1628323F)..strokeWidth = 0.1);
    }
    canvas.restore();
    // La palette, dans l'ordre attendu par les modèles.
    final palette = [
      l.body,
      l.belly,
      l.engine ?? const Color(0xFFECEFF3),
      const Color(0xFFB9C0C9),
      const Color(0xFF14171C),
      const Color(0xFF0C1626),
      ChachaColors.yellow,
      l.tail,
      const Color(0xFF17181A),
      const Color(0xFFE3E8EE),
      const Color(0xFFE02020),
      const Color(0xFF20C050),
    ];
    for (final (i, c) in palette.indexed) {
      canvas.drawRect(Rect.fromLTWH(61 + (i % 6) * 6.0, 80 + (i ~/ 6) * 8.0, 6, 8), Paint()..color = c);
    }
  }

  // ---------------------------------------------------------------- fuselage

  static Path _bodyPath(AircraftType t, double h) {
    final p = Path()..moveTo(2, -h * 0.55);
    p.cubicTo(8, -h * 0.85, 16, -h, 26, -h);
    final noseStart = t.hump ? 90.0 : 86.0;
    if (t.hump) {
      p.lineTo(52, -h);
      p.cubicTo(60, -h, 63, -h * 1.75, 72, -h * 1.75);
      p.cubicTo(82, -h * 1.75, 87, -h * 1.35, noseStart, -h);
    } else {
      p.lineTo(noseStart, -h);
    }
    p.cubicTo(95, -h * 0.98, 100, -h * 0.25, 100, h * 0.2);
    p.cubicTo(100, h * 0.7, 95, h, 88, h);
    p.lineTo(32, h);
    p.cubicTo(20, h, 9, h * 0.25, 2, -h * 0.2);
    p.close();
    return p;
  }

  static void _drawBody(Canvas canvas, Path body, AircraftType t, double h, Livery l) {
    final top = t.hump ? -h * 1.75 : -h;
    // Ombre portée douce sous le fuselage
    canvas.drawPath(
      body.shift(const Offset(0, 1.6)),
      Paint()
        ..color = const Color(0x40001433)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6),
    );

    // Volume du cylindre : reflet en haut, ventre plus sombre
    final shade = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.lerp(l.body, Colors.white, 0.7)!,
          l.body,
          Color.lerp(l.body, l.belly, 0.55)!,
          Color.lerp(l.belly, Colors.black, 0.25)!,
        ],
        stops: const [0, 0.35, 0.72, 1],
      ).createShader(Rect.fromLTRB(0, top, 100, h));
    canvas.drawPath(body, shade);

    canvas.save();
    canvas.clipPath(body);
    // Liseré de la compagnie
    canvas.drawRect(Rect.fromLTRB(0, h * 0.02, 100, h * 0.2), Paint()..color = l.stripe);
    canvas.drawRect(Rect.fromLTRB(0, h * 0.26, 100, h * 0.36), Paint()..color = l.stripe2);
    if (l.nose != null) {
      // Avant peint, puis la diagonale rouge bordée de jaune qui descend vers l'aile
      final top2 = top - 1;
      canvas.drawPath(
        Path()
          ..moveTo(66, top2)
          ..lineTo(101, top2)
          ..lineTo(101, h + 1)
          ..lineTo(56, h + 1)
          ..close(),
        Paint()..color = l.nose!,
      );
      canvas.drawPath(
        Path()
          ..moveTo(66, top2)
          ..lineTo(63.2, top2)
          ..lineTo(53.2, h + 1)
          ..lineTo(56, h + 1)
          ..close(),
        Paint()..color = ChachaColors.red,
      );
      canvas.drawPath(
        Path()
          ..moveTo(63.2, top2)
          ..lineTo(62.2, top2)
          ..lineTo(52.2, h + 1)
          ..lineTo(53.2, h + 1)
          ..close(),
        Paint()..color = ChachaColors.yellow,
      );
    }
    if (l.word != null) {
      _paintWord(
        canvas,
        l.word!,
        l.wordX,
        -h * 0.62,
        l.wordSize,
        l.wordColor,
        serif: l.wordSerif,
        weight: FontWeight.w900,
      );
      if (l.wordSub != null) {
        _paintWord(
          canvas,
          l.wordSub!,
          l.wordX - 27,
          -h * 0.62,
          l.wordSize * 0.36,
          l.wordColor,
          weight: FontWeight.w800,
          spacing: 0.5,
        );
      }
    }
    if (l.fuselageFlag case final flag?) {
      FlagPainter.paintFlag(canvas, Rect.fromLTWH(17, -h * 0.05, 3.6, 2.4), flag);
    }
    // Ombrage du liseré pour garder le volume
    canvas.drawRect(
      Rect.fromLTRB(0, -h * 2, 100, h),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0x00000000), Color(0x00000000), Color(0x33000000)],
          stops: const [0, 0.6, 1],
        ).createShader(Rect.fromLTRB(0, top, 100, h)),
    );
    // Reflet spéculaire, comme sur du métal poli
    canvas.drawLine(
      Offset(24, -h * 0.66),
      Offset(t.hump ? 54 : 88, -h * 0.66),
      Paint()
        ..color = const Color(0xA6FFFFFF)
        ..strokeWidth = h * 0.16
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.6),
    );
    if (t.hump) {
      canvas.drawLine(
        Offset(64, -h * 1.5),
        Offset(84, -h * 1.45),
        Paint()
          ..color = const Color(0x99FFFFFF)
          ..strokeWidth = h * 0.14
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.6),
      );
    }
    canvas.restore();

    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.18
        ..color = const Color(0x55001433),
    );
  }

  static final _words = <String, TextPainter>{};

  /// Écrit un nom sur le fuselage ou la dérive, centré sur (x, y), dans les unités du dessin.
  static void _paintWord(
    Canvas canvas,
    String text,
    double x,
    double y,
    double size,
    Color color, {
    bool serif = false,
    FontWeight weight = FontWeight.w800,
    double spacing = 0,
    double angle = 0,
  }) {
    final tp = _words.putIfAbsent(
      '$text|$size|${color.toARGB32()}|$serif|$spacing',
      () => TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: color,
            fontSize: size,
            fontWeight: weight,
            letterSpacing: spacing,
            fontFamily: serif ? 'serif' : null,
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(),
    );
    canvas.save();
    canvas.translate(x, y);
    if (_miroir) canvas.scale(-1, 1);
    canvas.rotate(_miroir ? -angle : angle);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  static void _drawWindows(Canvas canvas, AircraftType t, double h, {bool vitres = true}) {
    final glass = Paint()..color = const Color(0xFF13284D);
    final shine = Paint()..color = const Color(0x8CBFE0FF);
    final y = -h * 0.3;
    final end = t.hump ? 84.0 : 83.0;
    final step = t.bodyHeight > 12 ? 2.1 : 2.5;
    for (var x = 28.0; x < end; x += step) {
      if ((x - 52).abs() < 1.2) continue; // issue de secours au-dessus de l'aile
      final r = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, y), width: 1.05, height: 1.55),
        const Radius.circular(0.5),
      );
      canvas.drawRRect(r, glass);
      canvas.drawRect(Rect.fromLTWH(x - 0.4, y - 0.65, 0.35, 0.5), shine);
    }
    if (t.hump) {
      for (var x = 66.0; x < 82; x += 2.1) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(x, -h * 1.35), width: 1.05, height: 1.45),
            const Radius.circular(0.5),
          ),
          glass,
        );
      }
    }
    // Portes avant et arrière
    final door = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.18
      ..color = const Color(0x66001433);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(84.3, -h * 0.62, 2.2, h * 1.2), const Radius.circular(0.6)),
      door,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(26.0, -h * 0.62, 2.0, h * 1.15), const Radius.circular(0.6)),
      door,
    );
    // Sur l'avion en 3D, le pare-brise est une vraie vitre du modèle.
    if (!vitres) return;
    // Cockpit
    final cy = t.hump ? -h * 1.45 : -h * 0.5;
    final cx = t.hump ? 85.5 : 92.0;
    final cockpit = Path()
      ..moveTo(cx, cy - h * 0.12)
      ..lineTo(cx + 4.4, cy + h * 0.02)
      ..lineTo(cx + 5.4, cy + h * 0.32)
      ..lineTo(cx + 0.4, cy + h * 0.28)
      ..close();
    canvas.drawPath(cockpit, Paint()..color = const Color(0xFF0E1E3C));
    canvas.drawLine(
      Offset(cx + 0.8, cy),
      Offset(cx + 3.8, cy + h * 0.08),
      Paint()
        ..color = const Color(0xB3D6ECFF)
        ..strokeWidth = 0.35,
    );
  }

  // -------------------------------------------------------------- empennage

  static void _drawTail(Canvas canvas, AircraftType t, double h, Livery l) {
    final finH = t.bodyHeight * 1.45;
    final base = t.layout == EngineLayout.triJet ? -h * 1.55 : -h * 0.9;
    final fin = Path()
      ..moveTo(26, -h * 0.98)
      ..lineTo(10, base - finH)
      ..lineTo(3.2, base - finH)
      ..lineTo(2.6, -h * 0.5)
      ..close();
    canvas.drawPath(
      fin,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          colors: [Color.lerp(l.tail, Colors.white, 0.35)!, l.tail, Color.lerp(l.tail, Colors.black, 0.25)!],
          stops: const [0, 0.45, 1],
        ).createShader(Rect.fromLTRB(2, base - finH, 26, -h * 0.5)),
    );
    // Bord d'attaque brillant
    canvas.drawLine(
      Offset(25, -h * 1.02),
      Offset(10.2, base - finH + 0.3),
      Paint()
        ..color = const Color(0x80FFFFFF)
        ..strokeWidth = 0.5,
    );

    if (l.tailBands.isNotEmpty || l.tailDots != null) {
      canvas.save();
      canvas.clipPath(fin);
      final band = finH * 0.13;
      for (var i = 0; i < l.tailBands.length; i++) {
        // Des bandes courbes qui montent vers l'arrière de la dérive.
        final y = -h * 0.75 - i * band * 1.15;
        canvas.drawPath(
          Path()
            ..moveTo(28, y - finH * 0.55)
            ..quadraticBezierTo(14, y - finH * 0.05, 0, y + band * 0.2)
            ..lineTo(0, y + band * 1.2)
            ..quadraticBezierTo(14, y - finH * 0.05 + band, 28, y - finH * 0.55 + band)
            ..close(),
          Paint()..color = l.tailBands[i],
        );
      }
      if (l.tailDots != null) {
        final dot = Paint()..color = l.tailDots!;
        for (var row = 0; row < 7; row++) {
          for (var col = 0; col < 4; col++) {
            canvas.drawCircle(
              Offset(5 + col * 4.2 + row * 1.6, base - finH * 0.12 - row * finH * 0.12),
              1.1 - row * 0.06,
              dot,
            );
          }
        }
      }
      canvas.restore();
    }

    if (l.tailBase != null) {
      canvas.save();
      canvas.clipPath(fin);
      canvas.drawPath(
        Path()
          ..moveTo(0, -h * 0.2)
          ..lineTo(0, base - finH * 0.42)
          ..lineTo(30, -h * 0.95)
          ..lineTo(30, -h * 0.2)
          ..close(),
        Paint()..color = l.tailBase!,
      );
      canvas.restore();
    }
    if (l.tailWord != null) {
      _paintWord(canvas, l.tailWord!, 14, base - finH * 0.62, finH * 0.2, l.tailBase ?? l.wordColor, angle: -0.42);
    }
    if (l.tailStars) {
      for (var i = 0; i < 6; i++) {
        canvas.drawPath(
          FlagPainter.starPath(Offset(5.4 + i * 0.05, base - finH * (0.86 - i * 0.12)), 0.85),
          Paint()..color = ChachaColors.yellow,
        );
      }
    }

    final center = Offset(9.5, base - finH * 0.52);
    final r = finH * 0.2;
    switch (l.emblem) {
      case TailEmblem.star:
        canvas.drawPath(FlagPainter.starPath(center, r), Paint()..color = ChachaColors.yellow);
      case TailEmblem.zaire:
        // Le bras et la torche du Zaïre, comme sur le drapeau.
        FlagPainter.paintTorch(canvas, center, r * 1.1);
      case TailEmblem.flag:
        canvas.save();
        canvas.clipPath(fin);
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(-math.pi / 3.2);
        canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: finH * 3, height: r * 1.3),
          Paint()..color = ChachaColors.yellow,
        );
        canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: finH * 3, height: r * 0.9),
          Paint()..color = ChachaColors.red,
        );
        canvas.restore();
        canvas.drawPath(
          FlagPainter.starPath(Offset(center.dx - r * 0.2, center.dy - r * 1.6), r * 0.55),
          Paint()..color = ChachaColors.yellow,
        );
        canvas.restore();
      case TailEmblem.roundel:
        canvas.drawCircle(center, r * 1.15, Paint()..color = const Color(0xFF1F6FB8));
        canvas.drawCircle(center, r * 1.05, Paint()..color = const Color(0xFF3FB6E8));
        canvas.drawPath(FlagPainter.starPath(center, r * 0.75), Paint()..color = ChachaColors.yellow);
      case TailEmblem.disc:
        canvas.drawCircle(center, r * 1.1, Paint()..color = Colors.white);
        canvas.drawCircle(center, r * 0.8, Paint()..color = l.tail);
      case TailEmblem.none:
        break;
    }
  }

  static void _drawStabilizer(Canvas canvas, double h, Livery l) {
    final stab = Path()
      ..moveTo(17, -h * 0.25)
      ..lineTo(5.5, h * 0.55)
      ..lineTo(2.2, h * 0.55)
      ..lineTo(5.5, -h * 0.3)
      ..close();
    canvas.drawPath(
      stab,
      Paint()
        ..shader = LinearGradient(
          colors: [Color.lerp(l.body, Colors.white, 0.4)!, Color.lerp(l.belly, Colors.black, 0.1)!],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTRB(2, -h * 0.3, 17, h * 0.55)),
    );
  }

  // ------------------------------------------------------------------- ailes

  static void _drawFarWing(Canvas canvas, AircraftType t, double h, Livery l) {
    if (t.highWing) return;
    final far = Path()
      ..moveTo(60, -h * 0.15)
      ..lineTo(46, -h * 0.15)
      ..lineTo(38, -h * 1.15)
      ..lineTo(41, -h * 1.2)
      ..close();
    canvas.drawPath(far, Paint()..color = Color.lerp(l.belly, Colors.black, 0.35)!);
  }

  static void _drawNearWing(Canvas canvas, AircraftType t, double h, Livery l, double propPhase) {
    final Path wing;
    if (t.highWing) {
      wing = Path()
        ..moveTo(62, -h * 0.98)
        ..lineTo(49, -h * 0.98)
        ..lineTo(38, h * 0.95)
        ..lineTo(41.5, h * 1.0)
        ..close();
    } else {
      final span = t.bodyHeight > 12 ? 2.3 : 2.0;
      wing = Path()
        ..moveTo(63, h * 0.35)
        ..lineTo(45, h * 0.42)
        ..lineTo(33, h * span)
        ..lineTo(37.5, h * (span + 0.06))
        ..close();
    }
    final bounds = wing.getBounds();
    canvas.drawPath(
      wing.shift(const Offset(0, 0.8)),
      Paint()
        ..color = const Color(0x33001433)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1),
    );
    canvas.drawPath(
      wing,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color.lerp(l.body, Colors.white, 0.6)!, Color.lerp(l.belly, Colors.black, 0.05)!],
        ).createShader(bounds),
    );
    // Bord d'attaque
    final lead = t.highWing
        ? [Offset(62, -h * 0.98), Offset(41.5, h * 1.0)]
        : [Offset(63, h * 0.35), Offset(37.5, h * ((t.bodyHeight > 12 ? 2.3 : 2.0) + 0.06))];
    canvas.drawLine(
      lead[0],
      lead[1],
      Paint()
        ..color = const Color(0x99FFFFFF)
        ..strokeWidth = 0.45,
    );

    // Moteurs, du plus loin au plus proche du fuselage
    Offset along(double f) => Offset.lerp(lead[0], lead[1], f)!;
    switch (t.layout) {
      case EngineLayout.twinJets:
      case EngineLayout.triJet:
        _jet(canvas, along(0.3) + Offset(0, h * 0.55), t.bodyHeight > 12 ? 14 : 11, h * 0.42, l.engine);
      case EngineLayout.fourJets:
        _jet(canvas, along(0.55) + Offset(0, h * 0.45), 10, h * 0.34, l.engine);
        _jet(canvas, along(0.25) + Offset(0, h * 0.5), 11, h * 0.38, l.engine);
      case EngineLayout.twinProps:
        _prop(canvas, along(t.highWing ? 0.28 : 0.3) + Offset(-2, h * (t.highWing ? 0.25 : 0.2)), h, propPhase);
      case EngineLayout.fourProps:
        _prop(canvas, along(0.55) + Offset(-2, h * 0.15), h * 0.9, propPhase + 1.3);
        _prop(canvas, along(0.25) + Offset(-2, h * 0.2), h, propPhase);
      case EngineLayout.rearJets:
        break;
    }
    // Feu de navigation vert au bout de l'aile proche (droite de l'avion)
    canvas.drawCircle(lead[1] + const Offset(0.8, 0.1), 0.55, Paint()..color = const Color(0xFF39FF88));
  }

  // ----------------------------------------------------------------- moteurs

  static void _jet(Canvas canvas, Offset c, double len, double r, [Color? paint]) {
    final rect = Rect.fromCenter(center: c, width: len, height: r * 2);
    canvas.drawLine(
      c + Offset(len * 0.1, -r),
      c + Offset(len * 0.2, -r * 2.2),
      Paint()
        ..color = const Color(0xFF9AA6B5)
        ..strokeWidth = r * 0.5,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(r)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: paint == null
              ? const [Color(0xFFFFFFFF), Color(0xFFC8D2DE), Color(0xFF7D8896)]
              : [Color.lerp(paint, Colors.white, 0.55)!, paint, Color.lerp(paint, Colors.black, 0.35)!],
        ).createShader(rect),
    );
    if (paint != null) {
      // Liseré rouge et jaune sur le capot, comme sur la livrée
      canvas.save();
      canvas.clipRRect(RRect.fromRectAndRadius(rect, Radius.circular(r)));
      canvas.drawLine(
        Offset(rect.left + len * 0.2, rect.bottom),
        Offset(rect.left + len * 0.55, rect.top),
        Paint()
          ..color = ChachaColors.yellow
          ..strokeWidth = r * 0.5,
      );
      canvas.drawLine(
        Offset(rect.left + len * 0.27, rect.bottom),
        Offset(rect.left + len * 0.62, rect.top),
        Paint()
          ..color = ChachaColors.red
          ..strokeWidth = r * 0.3,
      );
      canvas.restore();
    }
    // Entrée d'air et sortie des gaz
    canvas.drawOval(
      Rect.fromCenter(center: Offset(rect.right - r * 0.15, c.dy), width: r * 0.6, height: r * 1.75),
      Paint()..color = const Color(0xFF1A2333),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(rect.right - r * 0.05, c.dy), width: r * 0.3, height: r * 1.9),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.25
        ..color = const Color(0xFFE6EDF5),
    );
    canvas.drawPath(
      Path()
        ..moveTo(rect.left + 0.2, c.dy - r * 0.6)
        ..lineTo(rect.left - r * 0.9, c.dy)
        ..lineTo(rect.left + 0.2, c.dy + r * 0.6)
        ..close(),
      Paint()..color = const Color(0xFF5B6573),
    );
    canvas.drawLine(
      Offset(rect.left + r, c.dy - r * 0.55),
      Offset(rect.right - r, c.dy - r * 0.55),
      Paint()
        ..color = const Color(0xCCFFFFFF)
        ..strokeWidth = r * 0.22
        ..strokeCap = StrokeCap.round,
    );
  }

  static void _prop(Canvas canvas, Offset c, double h, double phase) {
    final r = h * 0.4;
    final len = 11.0;
    final rect = Rect.fromLTWH(c.dx - len * 0.5, c.dy - r, len, r * 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(r)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFFFF), Color(0xFFC2CCD8), Color(0xFF6E7987)],
        ).createShader(rect),
    );
    final hub = Offset(rect.right + 0.6, c.dy);
    // Disque d'hélice flou qui tourne
    canvas.drawOval(
      Rect.fromCenter(center: hub, width: 2.2, height: h * 2.8),
      Paint()
        ..shader = RadialGradient(
          colors: const [Color(0x88D8E2EE), Color(0x22D8E2EE)],
        ).createShader(Rect.fromCenter(center: hub, width: 2.2, height: h * 2.8)),
    );
    final blade = Paint()
      ..color = const Color(0xCC2A2F38)
      ..strokeWidth = 0.9
      ..strokeCap = StrokeCap.round;
    for (var k = 0; k < 3; k++) {
      final a = phase + k * 2 * math.pi / 3;
      canvas.drawLine(hub, hub + Offset(math.cos(a) * 0.5, math.sin(a) * h * 1.35), blade);
    }
    canvas.drawPath(
      Path()
        ..moveTo(hub.dx - 0.5, hub.dy - r * 0.7)
        ..quadraticBezierTo(hub.dx + 1.8, hub.dy, hub.dx - 0.5, hub.dy + r * 0.7)
        ..close(),
      Paint()..color = const Color(0xFFE9EEF4),
    );
  }

  static void _drawRearEngine(Canvas canvas, double h, {bool far = false}) {
    if (far) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(23, -h * 1.05), width: 12, height: h * 0.6),
          Radius.circular(h * 0.3),
        ),
        Paint()..color = const Color(0xFF8792A0),
      );
      return;
    }
    _jet(canvas, Offset(21, -h * 0.55), 12, h * 0.36);
  }

  static void _drawTailEngine(Canvas canvas, double h) {
    _jet(canvas, Offset(14, -h * 1.25), 13, h * 0.36);
  }

  // ------------------------------------------------------------ train, feux

  /// Le train d'atterrissage : trappes, jambe en métal avec son amortisseur, et de vraies roues
  /// (pneu sombre au flanc éclairé, jante métallique). Il rentre en vol et sort à l'approche.
  static void _drawGear(Canvas canvas, AircraftType t, double h, double gear) {
    final drop = 6.2 * gear;
    _leg(canvas, 47.6, h, drop, 1.95, twin: true);
    _leg(canvas, 87.0, h * 0.92, drop * 0.85, 1.35);
  }

  static void _leg(Canvas canvas, double x, double h, double drop, double r, {bool twin = false}) {
    final top = h * 0.7, hub = Offset(x, h + drop);
    // La trappe ouverte, le long de la jambe
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTRB(x + 0.9, top, x + 1.5, h + drop * 0.6), const Radius.circular(0.3)),
      Paint()..color = const Color(0xFF6C7581),
    );
    // La jambe : tube clair en haut, amortisseur chromé en bas
    final upper = Rect.fromLTRB(x - 0.55, top, x + 0.55, h + drop * 0.55);
    canvas.drawRect(
      upper,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF59616C), Color(0xFFC9D0D8), Color(0xFF6B7380)],
        ).createShader(upper),
    );
    final oleo = Rect.fromLTRB(x - 0.36, h + drop * 0.5, x + 0.36, hub.dy);
    canvas.drawRect(
      oleo,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF8E98A4), Color(0xFFF4F7FA), Color(0xFF8E98A4)],
        ).createShader(oleo),
    );
    // Le compas qui relie les deux parties
    canvas.drawPath(
      Path()
        ..moveTo(x - 0.5, h + drop * 0.42)
        ..lineTo(x - 1.3, h + drop * 0.62)
        ..lineTo(x - 0.4, h + drop * 0.82),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.28
        ..color = const Color(0xFF3B424C),
    );
    // La roue d'en face, un peu plus sombre et décalée, puis la roue proche
    if (twin) _wheel(canvas, hub + Offset(-r * 0.55, -0.15), r, far: true);
    _wheel(canvas, hub, r);
  }

  static void _wheel(Canvas canvas, Offset c, double r, {bool far = false}) {
    final box = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.35),
          colors: far
              ? const [Color(0xFF2A2E35), Color(0xFF0B0D10)]
              : const [Color(0xFF454B55), Color(0xFF1A1D22), Color(0xFF07080A)],
        ).createShader(box),
    );
    // Le flanc du pneu, éclairé par-dessus
    canvas.drawArc(
      box.deflate(r * 0.12),
      math.pi * 1.1,
      math.pi * 0.8,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.12
        ..color = Color.fromRGBO(255, 255, 255, far ? 0.08 : 0.2),
    );
    // La jante métallique et son moyeu
    final rim = Rect.fromCircle(center: c, radius: r * 0.52);
    canvas.drawCircle(
      c,
      r * 0.52,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: far ? const [Color(0xFF7D858F), Color(0xFF3C424A)] : const [Color(0xFFF1F4F7), Color(0xFF8A939E)],
        ).createShader(rim),
    );
    canvas.drawCircle(
      c,
      r * 0.52,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.06
        ..color = const Color(0x88000000),
    );
    canvas.drawCircle(c, r * 0.16, Paint()..color = const Color(0xFF3B424C));
  }

  static void _drawLights(Canvas canvas, AircraftType t, double h, double blink) {
    final on = (blink % 1) < 0.12;
    if (!on) return;
    final glow = Paint()
      ..color = const Color(0xFFFF2B3D)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2);
    canvas.drawCircle(Offset(55, (t.hump ? -h * 1.75 : -h) - 0.3), 1.0, glow);
    canvas.drawCircle(Offset(52, h + 0.3), 1.0, glow);
    canvas.drawCircle(
      Offset(4.5, -h - t.bodyHeight * 1.4),
      1.2,
      Paint()
        ..color = Colors.white
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.4),
    );
  }

  static void _drawLandingLight(Canvas canvas, double h) {
    final beam = Path()
      ..moveTo(90, h * 0.55)
      ..lineTo(150, h * 0.1)
      ..lineTo(150, h * 3.2)
      ..close();
    canvas.drawPath(
      beam,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0x99FFF6D8), Color(0x00FFF6D8)],
        ).createShader(Rect.fromLTRB(90, -h, 150, h * 3)),
    );
  }
}

/// Un [CustomPainter] pour afficher un avion dans l'interface (hangar, accueil).
class AircraftView extends CustomPainter {
  AircraftView(this.type, this.livery, {this.propPhase = 0, this.gear = 0});

  final AircraftType type;
  final Livery livery;
  final double propPhase;
  final double gear;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = w * 0.5;
    canvas.translate(0, (size.height - h) / 2);
    AircraftPainter.paint(canvas, Size(w, h), type, livery, propPhase: propPhase, gear: gear, blink: 0.5);
  }

  @override
  bool shouldRepaint(AircraftView old) =>
      old.type != type || old.livery != livery || old.propPhase != propPhase || old.gear != gear;
}
