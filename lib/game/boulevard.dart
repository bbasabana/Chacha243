import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'ads.dart';

/// Comment la rue est disposée pour une descente : où le Wewa roule et quand son chauffeur voit l'avion,
/// et ce qui n'apparaît qu'une fois (le roulage au bord du trottoir, le robot roulage au rond-point).
/// Les moments sont des secondes passées dans la rue.
class StreetPlan {
  const StreetPlan({
    required this.wewaIn,
    required this.wewaStop,
    required this.amazedAt,
    required this.honks,
    this.amazedFor = 6,
    this.drift = true,
    this.roulages = const [],
    this.shout,
    this.robotAt,
    this.ahead = false,
  });

  /// Le Wewa arrive par la droite à partir de [wewaIn], puis se tient à [wewaStop] de la largeur de l'écran.
  final double wewaIn, wewaStop;

  /// Son chauffeur voit l'avion à [amazedAt] et reste bouche bée pendant [amazedFor] secondes.
  final double amazedAt, amazedFor;

  /// Ses coups de klaxon ; le dernier, c'est la surprise.
  final List<double> honks;

  /// Il se rabat vers la voie de l'avion (« tu vas cogner un Wewa ! »).
  final bool drift;

  /// Les roulages debout au bord du trottoir : le moment où chacun passe au milieu de l'écran.
  final List<double> roulages;

  /// Le premier roulage met les mains sur la tête entre ces deux moments (« Jésus Marie Joseph ! »).
  final (double, double)? shout;

  /// Le rond-point et son robot passent sous l'avion vers ce moment-là, juste après le décollage.
  final double? robotAt;

  /// Une fois sa surprise passée, le Wewa file devant l'avion au lieu de rester derrière.
  final bool ahead;
}

/// Le boulevard Lumumba à Kinshasa, redessiné d'après des photos : la tour de l'échangeur de Limete,
/// la chaussée et sa séparation rouge et blanche, les taxis jaunes, les « 207 » bleu et jaune
/// (« Esprit de mort »), les motos-taxis (les Wewa), les policiers de roulage et le robot roulage.
///
/// Trois vues : la ville de haut pendant la descente, la rue de côté quand l'avion rase la chaussée,
/// et le pare-brise de près, avec le pilote et son casque.
abstract final class Boulevard {
  /// Les bandes de la rue, en parts de la hauteur de l'écran.
  static const skyline = 0.52, farRoad = 0.545, median = 0.64, nearRoad = 0.665, kerb = 0.95;

  /// La voie de l'avion (celle du milieu) et la voie de devant, au bord du trottoir.
  static const planeLane = 0.845, frontLane = 0.94;

  /// La vitesse de la rue sous l'avion, en unités par seconde.
  static const speed = 300.0;

  /// Le trou dans la chaussée : sa distance depuis l'entrée dans la rue.
  static const holeAt = speed * 4.6;

  /// Les quatre descentes ne se ressemblent pas : 1963, 1990 (le rond-point du robot), 1997, et le Mondial
  /// de 2026 sur le boulevard Triomphal.
  static const plans = [
    StreetPlan(wewaIn: 10, wewaStop: 0.58, amazedAt: 29.4, honks: [13, 18.5, 29.4]),
    StreetPlan(
      wewaIn: -1,
      wewaStop: 0.6,
      amazedAt: 6.6,
      amazedFor: 17,
      honks: [3.4, 5.4, 6.6],
      drift: false,
      roulages: [26.5, 45.2],
      shout: (24.4, 30.2),
      robotAt: 48.8,
    ),
    StreetPlan(wewaIn: 8, wewaStop: 0.66, amazedAt: 29.4, honks: [13, 18.5, 29.4], roulages: [34]),
    StreetPlan(
      wewaIn: 1,
      wewaStop: 0.62,
      amazedAt: 6.6,
      amazedFor: 15,
      honks: [3.2, 5.0, 6.6],
      drift: false,
      ahead: true,
    ),
  ];

  /// Les photos des panneaux du Mondial, chargées par le jeu : sans elles, les panneaux gardent leur fond bleu.
  static final photos = <String, ui.Image>{};

  /// La scène du Mondial 2026, sur le boulevard Triomphal, à côté du stade des Martyrs.
  static const mondial = 3;

  static double _rnd(int i, int salt) {
    final x = math.sin(i * 127.1 + salt * 311.7) * 43758.5453;
    return x - x.floorToDouble();
  }

  static double _ease(double k) {
    k = k.clamp(0.0, 1.0);
    return k * k * (3 - 2 * k);
  }

  static const _haze = Color(0xFFB9C8D2);

  // ------------------------------------------------------------------ la tour

  /// La tour de l'échangeur de Limete, d'après la photo : quatre hauts piliers jaunes serrés, deux plates-formes
  /// rondes en haut, les antennes, puis la longue flèche jaune. Au pied, la place ronde, ses gradins et ses
  /// murets jaunes ([plaza]).
  static void tower(Canvas c, Offset base, double h, {double mist = 0, bool plaza = false}) {
    Color tone(Color col) => Color.lerp(col, _haze, mist)!;
    final gold = tone(const Color(0xFFE2B33C)),
        light = tone(const Color(0xFFF2CF63)),
        shade = tone(const Color(0xFFA77A22)),
        deep = tone(const Color(0xFF5E4415));
    final x = base.dx, y = base.dy;
    Offset at(double dx, double dy) => Offset(x + h * dx, y - h * dy);
    // Un volume rond éclairé de la gauche : clair, doré, puis à l'ombre.
    Paint round(Rect r) => Paint()
      ..shader = LinearGradient(
        colors: [shade, light, gold, shade, deep],
        stops: const [0, 0.25, 0.5, 0.82, 1],
      ).createShader(r);

    if (plaza) {
      // La place ronde, ses gradins, ses murets jaunes qui partent en courbe, et la rampe vers la route.
      final disc = Rect.fromCenter(center: at(0, 0), width: h * 0.42, height: h * 0.12);
      c.drawOval(disc.inflate(h * 0.03), Paint()..color = tone(const Color(0xFF5E9A45)));
      c.drawOval(disc, Paint()..color = tone(const Color(0xFFB9A88A)));
      for (var i = 0; i < 4; i++) {
        c.drawArc(
          disc.deflate(h * (0.012 + i * 0.012)),
          math.pi * 0.15,
          math.pi * 0.7,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = h * 0.006
            ..color = tone(i.isEven ? const Color(0xFF8D7F68) : const Color(0xFFD8CCB4)),
        );
      }
      final wall = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = h * 0.009
        ..color = gold;
      c.drawArc(disc.inflate(h * 0.004), math.pi * 0.05, math.pi * 0.9, false, wall);
      c.drawPath(
        Path()
          ..moveTo(x - h * 0.2, y + h * 0.01)
          ..quadraticBezierTo(x - h * 0.3, y + h * 0.05, x - h * 0.46, y + h * 0.04),
        wall,
      );
      c.drawPath(
        Path()
          ..moveTo(x + h * 0.2, y - h * 0.005)
          ..quadraticBezierTo(x + h * 0.3, y - h * 0.04, x + h * 0.42, y - h * 0.03),
        wall,
      );
      c.drawPath(
        Path()..addPolygon([at(0.01, -0.05), at(0.05, -0.05), at(0.07, -0.2), at(0.0, -0.2)], true),
        Paint()..color = tone(const Color(0xFFCFC6B5)),
      );
    }
    // Les quatre piliers, serrés, avec leurs fentes d'ombre.
    const top = 0.6, wide = 0.1;
    final pillars = Rect.fromLTRB(x - h * wide / 2, y - h * top, x + h * wide / 2, y);
    c.drawRect(pillars, Paint()..color = deep);
    for (var i = 0; i < 4; i++) {
      final r = Rect.fromLTWH(
        pillars.left + i * h * wide / 4 + h * 0.002,
        pillars.top,
        h * wide / 4 - h * 0.004,
        pillars.height,
      );
      c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(h * 0.006)), round(r));
    }
    // Les joints de béton, tous les quelques étages.
    for (var i = 1; i < 9; i++) {
      final yy = y - h * top * i / 9;
      c.drawLine(
        Offset(pillars.left, yy),
        Offset(pillars.right, yy),
        Paint()
          ..color = shade.withValues(alpha: 0.35)
          ..strokeWidth = math.max(0.5, h * 0.002),
      );
    }
    // Les deux plates-formes : des disques jaunes, plus larges que les piliers, vus un peu d'en haut.
    void platform(double level, double half, double thick) {
      final r = Rect.fromCenter(center: at(0, level), width: h * half * 2, height: h * thick);
      c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(h * thick / 2)), round(r));
      c.drawOval(Rect.fromCenter(center: r.topCenter, width: r.width, height: h * thick * 0.7), Paint()..color = light);
      c.drawRect(
        Rect.fromLTRB(r.left + h * 0.01, r.bottom, r.right - h * 0.01, r.bottom + h * 0.008),
        Paint()..color = deep.withValues(alpha: 0.6),
      );
    }

    platform(top - 0.04, 0.072, 0.022);
    // Le tambour vitré entre les deux plates-formes.
    final drum = Rect.fromLTRB(x - h * 0.048, y - h * (top + 0.04), x + h * 0.048, y - h * (top - 0.03));
    c.drawRect(drum, round(drum));
    for (var i = 0; i < 6; i++) {
      c.drawRect(
        Rect.fromLTWH(drum.left + h * (0.006 + i * 0.015), drum.top + h * 0.016, h * 0.008, h * 0.026),
        Paint()..color = deep,
      );
    }
    platform(top + 0.04, 0.066, 0.02);
    // Les antennes : des mâts en treillis sur la plate-forme du haut.
    final lattice = Paint()
      ..color = tone(const Color(0xFF6B6157))
      ..strokeWidth = math.max(0.5, h * 0.0025);
    for (final dx in const [-0.04, -0.012, 0.02, 0.042]) {
      final foot = at(dx, top + 0.05), head = at(dx, top + 0.1 + (dx * 31 % 0.02).abs());
      c.drawLine(foot, head, lattice);
      for (var k = 0; k < 3; k++) {
        final yy = foot.dy + (head.dy - foot.dy) * (k + 0.5) / 3;
        c.drawLine(Offset(foot.dx - h * 0.006, yy), Offset(foot.dx + h * 0.006, yy - h * 0.008), lattice);
      }
    }
    // La flèche : un fût carré, puis l'aiguille, de plus en plus fine.
    void column(double from, double to, double half) {
      final r = Rect.fromLTRB(x - h * half, y - h * to, x + h * half, y - h * from);
      c.drawRect(r, round(r));
    }

    column(top + 0.05, top + 0.2, 0.019);
    c.drawRect(
      Rect.fromLTRB(x - h * 0.019, y - h * (top + 0.135), x + h * 0.019, y - h * (top + 0.125)),
      Paint()..color = deep,
    );
    column(top + 0.2, top + 0.32, 0.012);
    column(top + 0.32, 1.0, 0.0075);
    c.drawCircle(at(0, 1.0), math.max(0.8, h * 0.006), Paint()..color = tone(const Color(0xFFFF5A3A)));
  }

  // ------------------------------------------------------------ la ville de haut

  /// Kinshasa vue de l'avion qui descend : les toits, les arbres, la tour au milieu, le boulevard qui file
  /// vers l'horizon avec ses voitures. [approach] va de 0 (de haut) à 1 (tout près de la chaussée).
  static void aerial(Canvas c, Size s, double u, double approach, double t, double fade, {int layout = 0}) {
    if (fade <= 0) return;
    final w = s.width, h = s.height;
    c.saveLayer(Offset.zero & s, Paint()..color = Color.fromRGBO(255, 255, 255, fade.clamp(0.0, 1.0)));
    // On s'approche du boulevard : toute la vue grossit autour de la chaussée.
    final zoom = 1 + 2.3 * approach * approach;
    final focus = Offset(w * 0.2, h * 0.86);
    c.translate(focus.dx, focus.dy);
    c.scale(zoom);
    c.translate(-focus.dx, -focus.dy);

    final y0 = h * 0.34;
    // L'horizon : la brume, puis les collines.
    c.drawRect(
      Rect.fromLTRB(-w, y0 - h * 0.14, w * 2, y0 + 2),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_haze.withValues(alpha: 0), _haze],
        ).createShader(Rect.fromLTRB(0, y0 - h * 0.14, w, y0 + 2)),
    );
    final hills = Path()..moveTo(-w, y0 + 2);
    for (var i = 0; i <= 40; i++) {
      final x = -w * 0.2 + w * 1.4 * i / 40;
      hills.lineTo(x, y0 - h * (0.012 + 0.03 * (0.5 + 0.5 * math.sin(i * 0.9)) * (0.6 + 0.4 * math.sin(i * 0.37 + 1))));
    }
    hills
      ..lineTo(w * 2, y0 + 2)
      ..close();
    c.drawPath(hills, Paint()..color = const Color(0xFF8FA5B4));
    // Le sol de la ville : sable et verdure, plus pâle au loin.
    final ground = Rect.fromLTRB(-w, y0, w * 2, h * 1.4);
    c.drawRect(
      ground,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFA9BBB4), Color(0xFF9DAE8C), Color(0xFF8C9A6B), Color(0xFF7F8A58)],
          stops: [0, 0.18, 0.55, 1],
        ).createShader(Rect.fromLTRB(0, y0, w, h)),
    );

    // En 2026, le boulevard Triomphal file tout droit : à droite, le stade des Martyrs et l'aréna en chantier.
    final triomphal = layout == mondial;
    // Le boulevard : du bas de l'écran jusqu'à l'horizon, à gauche de la tour.
    double roadX(double d) => w * (0.42 - 0.26 * d);
    double roadHalf(double d) => w * (0.003 + 0.115 * d * d);
    double depthY(double d) => y0 + (h * 1.05 - y0) * math.pow(d, 1.7);
    // La deuxième chaussée, qui vient de la droite et tourne au pied de la tour.
    double sideX(double d) => w * (0.57 + 0.3 * (d - 0.45) / 0.55);
    double sideHalf(double d) => w * (0.012 + 0.07 * (d - 0.45) / 0.55 * d);
    bool onRoad(double x, double d) =>
        (x - roadX(d)).abs() < roadHalf(d) * 1.25 ||
        (!triomphal && d > 0.45 && (x - sideX(d)).abs() < sideHalf(d) * 1.3);

    final towerBase = triomphal ? Offset(w * 0.66, depthY(0.5)) : Offset(w * 0.56, depthY(0.45));
    // Les quartiers : des rangées de toits de tôle et de dalles, des manguiers entre les maisons.
    const roofs = [
      Color(0xFFB5583A),
      Color(0xFFC8C4BA),
      Color(0xFF9C4A30),
      Color(0xFFE0DCD2),
      Color(0xFF7FA4BF),
      Color(0xFFA9A49A),
      Color(0xFFC77B4A),
      Color(0xFF8E3F2C),
    ];
    const rows = 22;
    for (var r = 1; r <= rows; r++) {
      final d = r / rows, y = depthY(d), size = (3 + 40 * math.pow(d, 1.6)) * u, mist = (1 - d) * 0.72;
      final step = size * 1.32;
      final n = (w * 1.6 / step).ceil();
      for (var i = 0; i < n; i++) {
        final x = -w * 0.3 + i * step + _rnd(r, 9) * step, k = _rnd(i, r), k2 = _rnd(i, r + 40);
        if (onRoad(x, d)) continue;
        // Le parc au pied de la tour reste vert.
        final park = (Offset(x, y) - towerBase).distance < w * 0.09 * (0.5 + d);
        if (k < 0.26 || park) {
          if (k2 < 0.7) {
            final tree = Color.lerp(k2 < 0.35 ? const Color(0xFF2F6B35) : const Color(0xFF4A8A3C), _haze, mist)!;
            c.drawOval(
              Rect.fromCenter(center: Offset(x, y), width: size * 0.9, height: size * 0.6),
              Paint()..color = tree,
            );
            c.drawOval(
              Rect.fromCenter(center: Offset(x - size * 0.12, y - size * 0.1), width: size * 0.45, height: size * 0.28),
              Paint()..color = Color.lerp(tree, Colors.white, 0.16)!,
            );
          }
          continue;
        }
        final roof = Color.lerp(roofs[(k2 * roofs.length).floor()], _haze, mist)!;
        final bw = size * (0.7 + 0.45 * k), bh = size * (0.34 + 0.22 * k2), wall = size * 0.2;
        final rect = Rect.fromCenter(center: Offset(x, y), width: bw, height: bh);
        // Le mur qu'on voit de biais, sous le toit.
        c.drawRect(
          Rect.fromLTRB(rect.left, rect.bottom, rect.right, rect.bottom + wall),
          Paint()..color = Color.lerp(const Color(0xFFD8CDB8), _haze, mist)!.withValues(alpha: 0.95),
        );
        c.drawRect(rect, Paint()..color = roof);
        c.drawRect(
          Rect.fromLTRB(rect.left, rect.top, rect.right, rect.top + bh * 0.45),
          Paint()..color = Colors.white.withValues(alpha: 0.1),
        );
      }
    }

    // Les chaussées.
    void road(double Function(double) cx, double Function(double) half, double from, double to, {bool lanes = true}) {
      const steps = 26;
      final left = <Offset>[], right = <Offset>[];
      for (var i = 0; i <= steps; i++) {
        final d = from + (to - from) * i / steps, y = depthY(d);
        left.add(Offset(cx(d) - half(d), y));
        right.add(Offset(cx(d) + half(d), y));
      }
      final shape = Path()..addPolygon([...left, ...right.reversed], true);
      c.drawPath(
        shape,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF9FA9AE), Color(0xFF74777B), Color(0xFF5C5E62)],
            stops: [0, 0.35, 1],
          ).createShader(Rect.fromLTRB(0, y0, w, h)),
      );
      if (!lanes) return;
      // La séparation rouge et blanche au milieu, et les lignes des voies.
      for (var i = 0; i < steps; i++) {
        final a = Offset((left[i].dx + right[i].dx) / 2, left[i].dy);
        final b = Offset((left[i + 1].dx + right[i + 1].dx) / 2, left[i + 1].dy);
        final dd = from + (to - from) * (i + 0.5) / steps;
        c.drawLine(
          a,
          b,
          Paint()
            ..color = Color.lerp(i.isEven ? const Color(0xFFD23B2E) : Colors.white, _haze, (1 - dd) * 0.6)!
            ..strokeWidth = math.max(0.8, half(dd) * 0.08),
        );
        if (i.isOdd) continue;
        for (final side in const [-0.5, 0.5]) {
          c.drawLine(
            Offset.lerp(a, side < 0 ? left[i] : right[i], 0.5)!,
            Offset.lerp(b, side < 0 ? left[i + 1] : right[i + 1], 0.5)!,
            Paint()
              ..color = Colors.white.withValues(alpha: 0.75 * dd)
              ..strokeWidth = math.max(0.5, half(dd) * 0.035),
          );
        }
      }
    }

    if (!triomphal) road(sideX, sideHalf, 0.45, 1.05);
    road(roadX, roadHalf, 0.0, 1.05);

    // En 1990, un rond-point coupe le boulevard : le robot roulage y est debout, les voitures le contournent.
    final island = layout == 1 ? 0.62 : -1.0;

    // Les voitures du boulevard : elles montent à droite de la séparation, descendent à gauche.
    const colors = [
      Color(0xFFF4C20D),
      Colors.white,
      Color(0xFF2E9BD6),
      Color(0xFFF4C20D),
      Color(0xFF3B3F46),
      Color(0xFFC0392B),
    ];
    for (var i = 0; i < 26; i++) {
      final up = i.isEven;
      var p = (_rnd(i, 3) + t * (0.035 + 0.03 * _rnd(i, 4)) * (up ? -1 : 1)) % 1.0;
      if (p < 0) p += 1;
      final d = 0.12 + 0.93 * p, half = roadHalf(d);
      final around = island > 0 ? math.max(0.0, 1 - (d - island).abs() / 0.06) : 0.0;
      final lane = (up ? 1 : -1) * (0.22 + 0.5 * _rnd(i, 5)) * (1 + 1.1 * around);
      final at = Offset(roadX(d) + half * lane, depthY(d));
      final len = half * 0.2, wide = half * 0.13;
      if (len < 0.8) continue;
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: wide, height: len), Radius.circular(wide * 0.3)),
        Paint()..color = Color.lerp(colors[i % colors.length], _haze, (1 - d) * 0.5)!,
      );
      c.drawRect(
        Rect.fromCenter(center: at.translate(0, up ? -len * 0.12 : len * 0.12), width: wide * 0.8, height: len * 0.25),
        Paint()..color = const Color(0xAA1B2530),
      );
    }

    if (island > 0) {
      final at = Offset(roadX(island), depthY(island)), half = roadHalf(island);
      final ring = Rect.fromCenter(center: at, width: half * 1.15, height: half * 0.46);
      c.drawOval(ring, Paint()..color = const Color(0xFFF2EFE8));
      for (var i = 0; i < 10; i += 2) {
        c.drawArc(
          ring,
          i * math.pi / 5,
          math.pi / 5,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = half * 0.05
            ..color = const Color(0xFFD23B2E),
        );
      }
      c.drawOval(ring.deflate(half * 0.05), Paint()..color = const Color(0xFF5E9A45));
      robot(c, at.translate(0, half * 0.04), half * 0.0042, t, mist: 0.12);
    }

    if (triomphal) {
      arena(c, Offset(w * 0.93, depthY(0.4)), h * 0.1, t, mist: 0.16);
      stadium(c, towerBase, h * 0.14, t, mist: 0.1, inside: true);
    } else {
      tower(c, towerBase, h * 0.5, mist: 0.12, plaza: true);
    }

    // Des nuages bas passent sous l'avion.
    for (var i = 0; i < 5; i++) {
      final x = (w * (1.3 - ((t * (0.05 + 0.02 * i) + _rnd(i, 7)) % 1.0) * 1.7)), y = h * (0.42 + 0.11 * i);
      c.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: w * (0.22 + 0.05 * i), height: h * 0.05),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.2 * (1 - approach))
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 14 * u),
      );
    }
    c.restore();
  }

  // ------------------------------------------------------------------- la rue

  static const _walls = [
    Color(0xFFE8DCC2),
    Color(0xFFD9B98A),
    Color(0xFFBFD3DE),
    Color(0xFFE6C3B2),
    Color(0xFFF1EEE6),
    Color(0xFFC9CCC6),
    Color(0xFFDDD0A0),
  ];
  static const _awnings = [
    Color(0xFFC0392B),
    Color(0xFF1E8449),
    Color(0xFF2471A3),
    Color(0xFFF1C40F),
    Color(0xFFE67E22),
  ];

  /// La rue vue de côté. D'abord [front] à faux : le ciel de la ville, la tour, les immeubles, la chaussée
  /// et ce qui roule derrière l'avion ; puis, l'avion dessiné, [front] à vrai : la voie de devant et le trottoir.
  ///
  /// [dist] est le chemin parcouru sur la rue (en pixels), [st] les secondes passées dans la rue,
  /// [drop] fait descendre la rue quand l'avion remonte, [plane] est la place de l'avion à l'écran.
  static void street(
    Canvas c,
    Size s,
    double u,
    double dist,
    double st,
    double t, {
    required bool front,
    required Offset plane,
    required double planeLength,
    double fade = 1,
    double drop = 0,
    int layout = 0,
  }) {
    if (fade <= 0) return;
    final w = s.width, h = s.height;
    final layered = fade < 1;
    if (layered) c.saveLayer(Offset.zero & s, Paint()..color = Color.fromRGBO(255, 255, 255, fade.clamp(0.0, 1.0)));
    c.save();
    c.translate(0, h * 1.02 * _ease(drop));
    // Ce que l'élan ajoute au chemin : les voitures qui roulent dans le même sens reculent d'autant.
    final lead = dist - speed * u * st;
    front
        ? _streetFront(c, w, h, u, dist, st, t, lead, plane, layout)
        : _streetBack(c, w, h, u, dist, st, t, lead, plane, planeLength, layout);
    c.restore();
    if (layered) c.restore();
  }

  static void _streetBack(
    Canvas c,
    double w,
    double h,
    double u,
    double dist,
    double st,
    double t,
    double lead,
    Offset plane,
    double planeLength,
    int layout,
  ) {
    final base = h * skyline;
    // La brume chaude de la ville, derrière les toits.
    c.drawRect(
      Rect.fromLTRB(0, h * 0.2, w, base),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00E9DCC6), Color(0xCCE9DCC6)],
        ).createShader(Rect.fromLTRB(0, h * 0.2, w, base)),
    );
    // Les quartiers au loin, en silhouette.
    final far = dist * 0.05;
    for (var i = (far / (46 * u)).floor() - 1; i * 46 * u - far < w + 60 * u; i++) {
      final x = i * 46 * u - far, bh = (16 + 44 * _rnd(i, 21)) * u, bw = (30 + 26 * _rnd(i, 22)) * u;
      c.drawRect(Rect.fromLTRB(x, base - bh, x + bw, base), Paint()..color = const Color(0xFFAFC0CC));
    }
    final fans = layout == mondial;
    if (fans) {
      // Le boulevard Triomphal : à droite, l'aréna en chantier puis le stade des Martyrs, qui passent lentement.
      arena(c, Offset(w * 0.34 - dist * 0.02, base), h * 0.17, t, mist: 0.08);
      stadium(c, Offset(w * 0.78 - dist * 0.02, base), h * 0.28, t, mist: 0.06);
    } else {
      // La tour de l'échangeur : le repère, qui passe lentement.
      tower(c, Offset(w * 0.98 - dist * 0.085, base), h * 0.47, mist: 0.1);
      _buildings(c, w, u, base, dist * 0.42);
    }

    // Le trottoir d'en face, ses arbres, ses parasols et ses passants.
    c.drawRect(Rect.fromLTRB(0, base, w, h * farRoad), Paint()..color = const Color(0xFFCDBFA6));
    c.drawRect(Rect.fromLTRB(0, h * farRoad - 2 * u, w, h * farRoad), Paint()..color = const Color(0xFF8E8676));
    final walk = dist * 0.9;
    for (var i = (walk / (150 * u)).floor() - 1; i * 150 * u - walk < w + 80 * u; i++) {
      final x = i * 150 * u - walk, k = _rnd(i, 31);
      if (k < 0.42) {
        _tree(c, Offset(x + 40 * u, base + 3 * u), (58 + 30 * _rnd(i, 32)) * u);
      } else if (k < 0.75) {
        _stall(c, Offset(x + 30 * u, base + 4 * u), u, _awnings[(i % _awnings.length).abs()]);
      }
      if (fans) {
        // Les supporters : le maillot bleu des Léopards, et un drapeau sur deux.
        _walker(c, Offset(x + 96 * u, base + 5 * u), u * 0.8, t + i, _fanShirts[(i % _fanShirts.length).abs()]);
        flag(c, Offset(x + 100 * u, base - 30 * u), 7 * u, t + i);
        _walker(c, Offset(x + 120 * u, base + 5 * u), u * 0.76, t * 0.8 + i * 2, leopards);
        if (k > 0.5) flag(c, Offset(x + 124 * u, base - 28 * u), 6.5 * u, t * 1.1 + i);
        continue;
      }
      _walker(c, Offset(x + 96 * u, base + 5 * u), u * 0.8, t + i, _awnings[((i * 3) % _awnings.length).abs()]);
      if (k > 0.5) _walker(c, Offset(x + 120 * u, base + 5 * u), u * 0.76, t * 0.8 + i * 2, const Color(0xFFF1EEE6));
    }

    // Les panneaux numériques, devant les arbres du trottoir pour qu'on lise les marques ; en 2026, les matchs.
    fans ? _mondialBoards(c, w, u, base, dist * 0.42, t) : _boards(c, w, u, base, dist * 0.42, t, layout);

    // La chaussée : l'asphalte, plus clair au loin.
    final asphalt = Rect.fromLTRB(0, h * farRoad, w, h * kerb);
    c.drawRect(
      asphalt,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF7C7B7C), Color(0xFF656466), Color(0xFF545356)],
        ).createShader(asphalt),
    );
    // Les lignes blanches des voies, qui défilent.
    void dashes(double y, double thick, double len, double gap) {
      final period = (len + gap) * u, off = dist % period;
      final p = Paint()..color = const Color(0xE6F4F1E8);
      for (var x = -off; x < w; x += period) {
        c.drawRect(Rect.fromLTWH(x, y - thick * u / 2, len * u, thick * u), p);
      }
    }

    dashes(h * (farRoad + (median - farRoad) / 2), 1.6, 26, 34);
    dashes(h * (nearRoad + (kerb - nearRoad) / 3), 2.6, 40, 50);
    dashes(h * (nearRoad + (kerb - nearRoad) * 2 / 3), 3.2, 46, 56);
    // Des raccords d'asphalte plus sombres.
    for (var i = (dist / (420 * u)).floor() - 1; i * 420 * u - dist < w; i++) {
      final x = i * 420 * u - dist + 380 * u * _rnd(i, 41), y = h * (nearRoad + 0.03 + 0.2 * _rnd(i, 42));
      c.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: (60 + 80 * _rnd(i, 43)) * u, height: 9 * u),
        Paint()..color = const Color(0x22201E20),
      );
    }

    // En face, la circulation vient vers nous ; elle n'est pas la même à chaque descente.
    final kinds = const [
      [0, 1, 2, 3, 0, 2, 1, 3],
      [2, 0, 3, 2, 1, 0, 2, 3],
      [3, 2, 0, 1, 2, 3, 0, 2],
      [2, 1, 2, 2, 0, 2, 1, 2],
    ][layout];
    final lane = h * (farRoad + (median - farRoad) * 0.72);
    for (var i = 0; i < kinds.length; i++) {
      final span = w * 2.8, v = (speed * 1.35 + 60 * _rnd(i, 51)) * u;
      final x = w * 1.4 - ((dist * 0.5 + st * v * 0.5 + _rnd(i, 52) * span + i * span / kinds.length) % span);
      final at = Offset(x, lane - (i.isOdd ? 12 * u : 0));
      switch (kinds[i]) {
        case 0:
          car(c, at, u * 0.58, t, flip: true);
        case 1:
          bus207(c, at, u * 0.58, t, flip: true, fans: fans);
        case 2:
          wewa(c, at, u * 0.58, t, flip: true, riders: fans ? 2 + i % 2 : 1 + i % 2, fans: fans);
        default:
          car(
            c,
            at,
            u * 0.58,
            t,
            flip: true,
            color: i == 3 ? const Color(0xFF3B3F46) : const Color(0xFFE9E6DF),
            taxi: false,
          );
      }
    }

    // La séparation : des blocs rouges et blancs, et les lampadaires à deux bras.
    final top = h * median, bottom = h * nearRoad;
    c.drawRect(Rect.fromLTRB(0, bottom - 1.5 * u, w, bottom + 2.5 * u), Paint()..color = const Color(0x55000000));
    final block = 30 * u;
    for (var i = (dist / block).floor() - 1; i * block - dist < w; i++) {
      final x = i * block - dist;
      final r = Rect.fromLTRB(x, top - 5 * u, x + block, bottom);
      c.drawRect(r, Paint()..color = i.isEven ? const Color(0xFFD23B2E) : const Color(0xFFF2EFE8));
      c.drawRect(Rect.fromLTRB(x, top - 5 * u, x + block, top - 2 * u), Paint()..color = const Color(0x33FFFFFF));
      c.drawRect(Rect.fromLTRB(x, bottom - 3 * u, x + block, bottom), Paint()..color = const Color(0x33000000));
    }
    for (var i = (dist / (300 * u)).floor() - 1; i * 300 * u - dist < w + 40 * u; i++) {
      _lamp(c, Offset(i * 300 * u - dist + 60 * u, top - 4 * u), u, 150 * u);
    }

    // Le rond-point de 1990 : le robot roulage au milieu, des voitures qui attendent, d'autres qui le contournent.
    final back = h * (nearRoad + 0.075);
    if (plans[layout].robotAt case final at?) {
      final rx = robotX(plane.dx, u, dist, at);
      if (rx > -400 * u && rx < w + 400 * u) {
        car(c, Offset(rx + 190 * u, lane), u * 0.58, t, flip: true, color: const Color(0xFFE9E6DF), taxi: false);
        roundabout(c, Offset(rx, h * (median + nearRoad) / 2), u, t);
        car(c, Offset(rx - 175 * u, back), u * 0.86, t);
        car(c, Offset(rx - 270 * u, back), u * 0.86, t, color: const Color(0xFF3B3F46), taxi: false);
        // Celle-ci a eu le passage : elle fait le tour devant le robot.
        car(c, Offset(rx - 110 * u + (t * 30 * u) % (240 * u), back), u * 0.86, t, color: const Color(0xFF2E9BD6));
      }
    }

    // Le trou dans la voie de l'avion, signalé par une branche et un vieux pneu.
    // Pas de trou sur le boulevard Triomphal.
    final holeX = plane.dx + holeAt * u - dist;
    if (!fans && holeX > -160 * u && holeX < w + 160 * u) pothole(c, Offset(holeX, h * (planeLane - 0.012)), u * 1.25);

    switch (layout) {
      case 1:
        // Le 207 roule sur la voie du fond, et son receveur voit l'avion arriver derrière lui.
        bus207(c, Offset(w * 0.92 - 50 * u * st - lead, back), u * 0.95, t);
      case 2:
        // Un pick-up rouge sur la voie du fond.
        car(c, Offset(w * 1.1 - 44 * u * st - lead, back), u * 0.86, t, color: const Color(0xFFB03A2E), taxi: false);
      case mondial:
        // Un 207 de supporters sur la voie du fond, les drapeaux aux fenêtres, puis des Wewa qui sifflent.
        bus207(c, Offset(w * 0.95 - 40 * u * st - lead, back), u * 0.95, t, fans: true);
        wewa(c, Offset(w * 1.6 - 52 * u * (st - 12) - lead, back), u * 0.9, t, riders: 3, fans: true);
        wewa(c, Offset(w * 1.6 - 48 * u * (st - 30) - lead, back), u * 0.9, t, riders: 2, fans: true);
      default:
        // Une jeep roule sur la voie du fond, à côté de la séparation.
        car(c, Offset(w * 1.02 - 36 * u * st - lead, back), u * 0.86, t, color: const Color(0xFF2F3E46), taxi: false);
    }

    // L'ombre de l'avion sur sa voie.
    final alt = ((h * planeLane - plane.dy) / (h * 0.4)).clamp(0.0, 1.0);
    c.drawOval(
      Rect.fromCenter(
        center: Offset(plane.dx - planeLength * 0.04, h * planeLane - 3 * u),
        width: planeLength * (0.92 - 0.4 * alt),
        height: 13 * u * (1 - 0.4 * alt),
      ),
      Paint()
        ..color = Color.fromRGBO(0, 0, 0, 0.42 - 0.3 * alt)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 5 * u),
    );
  }

  static void _streetFront(
    Canvas c,
    double w,
    double h,
    double u,
    double dist,
    double st,
    double t,
    double lead,
    Offset plane,
    int layout,
  ) {
    // Le Wewa roule sur la voie de devant, à côté de l'avion : la voie de l'avion reste libre devant lui.
    // Il s'en approche un moment (« tu vas cogner un Wewa ! »), puis le chauffeur voit l'avion et reste bouche bée.
    final plan = plans[layout], lane = h * frontLane;
    final wx = wewaX(w, u, st, lead, layout);
    final drift = plan.drift ? math.sin(((st - 12) / 12).clamp(0.0, 1.0) * math.pi) : 0.0;
    final amazed = _ease((st - plan.amazedAt) / 0.6) * (1 - _ease((st - plan.amazedAt - plan.amazedFor) / 0.8));
    final wewaAt = Offset(wx, h * (frontLane - 0.035 * drift)), lean = -0.06 * drift + 0.05 * math.sin(st * 3) * amazed;
    // Le 207 serre l'avion, puis s'écarte : « Esprit de mort ».
    final swerve = h * 0.03 * math.sin(((st - 7) / 6).clamp(0.0, 1.0) * math.pi);

    switch (layout) {
      case 1:
        // 1990 : derrière le chauffeur, une maman enceinte ; quand elle crie, elle met la main sur la tête.
        final alarm = _ease((st - 12.8) / 0.5) * (1 - _ease((st - 18.3) / 0.6));
        wewa(c, wewaAt, u * 1.22, t, lean: lean, amazed: amazed, mama: true, alarm: alarm);
        car(c, Offset(w * 1.3 - 52 * u * (st - 20) - lead, lane), u * 1.2, t);
        // Au rond-point, un Wewa attend son tour.
        if (plan.robotAt case final at?) {
          wewa(c, Offset(robotX(plane.dx, u, dist, at) - 320 * u, lane), u * 1.22, t, riders: 2);
        }
      case 2:
        // 1997 : le 207 double l'avion par derrière, deux Wewa roulent ensemble.
        car(c, Offset(w * 0.9 - 40 * u * st - lead, lane), u * 1.2, t, color: const Color(0xFFE9E6DF), taxi: false);
        wewa(c, wewaAt.translate(130 * u, 0), u * 1.18, t, riders: 3);
        wewa(c, wewaAt, u * 1.22, t, lean: lean, amazed: amazed, riders: 2);
        bus207(c, Offset(-w * 0.2 + 100 * u * (st - 3) - lead, lane - swerve), u * 1.24, t);
        car(c, Offset(w * 1.5 - 62 * u * (st - 38) - lead, lane), u * 1.2, t);
      case mondial:
        // 2026 : les motards sifflent et klaxonnent à côté de l'avion, puis filent devant.
        wewa(c, wewaAt.translate(150 * u, 0), u * 1.18, t, riders: 3, fans: true);
        wewa(c, wewaAt, u * 1.22, t, lean: lean, amazed: amazed, riders: 2, fans: true);
        // Le 207 des supporters arrive par derrière et roule avec l'avion le temps de sa conversation,
        // puis il reste en arrière.
        final bus = math.min(-w * 0.35 + 110 * u * (st - 20), w * 0.7) - math.max(0.0, st - 41) * 130 * u;
        bus207(c, Offset(bus - lead, lane), u * 1.24, t, fans: true);
        // Un Wewa se rabat vers l'avion : « Attention, okotuta moto Wewa ! »
        final close = _ease((st - 44) / 2.5) * (1 - _ease((st - 52) / 2));
        final cx = math.max(w * 1.15 - 80 * u * (st - 40), w * 0.56) + math.max(0.0, st - 53) * 120 * u;
        wewa(
          c,
          Offset(cx - lead, h * (frontLane - 0.055 * close)),
          u * 1.22,
          t,
          lean: -0.07 * close,
          amazed: close,
          riders: 3,
          fans: true,
        );
      default:
        wewa(c, wewaAt, u * 1.22, t, lean: lean, amazed: amazed);
        // Le taxi jaune, puis le 207, sur la voie de devant.
        car(c, Offset(w * 0.84 - 45 * u * st - lead, lane), u * 1.2, t);
        bus207(c, Offset(w * 1.14 - 84 * u * (st - 5) - lead, lane - swerve), u * 1.24, t);
        // Un autre taxi, plus tard.
        car(c, Offset(w * 1.5 - 62 * u * (st - 38) - lead, lane), u * 1.2, t);
    }

    // Le bord du trottoir : rouge et blanc, comme sur le boulevard.
    final top = h * kerb, block = 34 * u;
    for (var i = (dist * 1.06 / block).floor() - 1; i * block - dist * 1.06 < w; i++) {
      final x = i * block - dist * 1.06;
      c.drawRect(
        Rect.fromLTRB(x, top, x + block, top + 7 * u),
        Paint()..color = i.isEven ? const Color(0xFFC9372B) : const Color(0xFFF2EFE8),
      );
    }
    c.drawRect(Rect.fromLTRB(0, top + 7 * u, w, h * 1.3), Paint()..color = const Color(0xFFBEB29A));
    c.drawRect(Rect.fromLTRB(0, top + 7 * u, w, top + 9 * u), Paint()..color = const Color(0x33000000));
    // Les roulages, debout au bord du trottoir comme des piétons : ils filent avec lui.
    for (final (i, at) in plan.roulages.indexed) {
      final x = w * 0.5 + (speed * u * at - dist) * 1.06;
      if (x < -60 * u || x > w + 60 * u) continue;
      final shout = i > 0 ? null : plan.shout;
      roulage(
        c,
        Offset(x, top + 15 * u),
        u * 1.25,
        t + i * 1.7,
        amazed: shout == null ? 0 : _ease((st - shout.$1) / 0.5) * (1 - _ease((st - shout.$2) / 0.6)),
      );
    }
    // Les lampadaires du premier plan filent plus vite que la rue.
    final near = dist * 1.3;
    for (var i = (near / (980 * u)).floor() - 1; i * 980 * u - near < w + 60 * u; i++) {
      _lamp(c, Offset(i * 980 * u - near + 700 * u, h * 1.04), u * 1.9, 250 * u, single: true);
    }
  }

  /// La place du Wewa devant l'avion, à l'écran.
  static double wewaX(double w, double u, double st, double lead, [int layout = 0]) {
    final p = plans[layout];
    final arrive = w * 1.12 - 70 * u * (st - p.wewaIn);
    final gone = math.max(0.0, st - p.amazedAt - p.amazedFor - 0.5) * 110 * u;
    return math.max(arrive, w * p.wewaStop) + (p.ahead ? gone : -gone) - lead;
  }

  /// La place du robot roulage à l'écran : il est posé sur la chaussée et passe sous l'avion vers [at].
  static double robotX(double planeX, double u, double dist, double at) => planeX + speed * u * at - dist;

  static void _buildings(Canvas c, double w, double u, double base, double scroll) {
    final period = 138 * u;
    for (var i = (scroll / period).floor() - 1; i * period - scroll < w + period; i++) {
      final x = i * period - scroll, k = _rnd(i, 1), k2 = _rnd(i, 2), k3 = _rnd(i, 3);
      final bw = (84 + 46 * k) * u, bh = (52 + 96 * k2 * k2) * u;
      final wall = _walls[(k3 * _walls.length).floor() % _walls.length];
      final r = Rect.fromLTRB(x, base - bh, x + bw, base);
      c.drawRect(r, Paint()..color = wall);
      // Le côté à l'ombre, la corniche.
      c.drawRect(Rect.fromLTRB(r.right - 9 * u, r.top, r.right, r.bottom), Paint()..color = const Color(0x2A000000));
      c.drawRect(
        Rect.fromLTRB(r.left - 2 * u, r.top - 3 * u, r.right + 2 * u, r.top + 2 * u),
        Paint()..color = Color.lerp(wall, Colors.black, 0.25)!,
      );
      // Les fenêtres, étage par étage.
      final shop = 22 * u, floors = ((bh - shop - 8 * u) / (19 * u)).floor(), cols = ((bw - 14 * u) / (17 * u)).floor();
      for (var f = 0; f < floors; f++) {
        final y = r.bottom - shop - (f + 1) * 19 * u + 4 * u;
        for (var j = 0; j < cols; j++) {
          final wx = r.left + 8 * u + j * (bw - 16 * u) / cols, open = _rnd(i * 31 + f * 7 + j, 4);
          c.drawRect(
            Rect.fromLTWH(wx, y, 10 * u, 11 * u),
            Paint()
              ..color = open < 0.2
                  ? const Color(0xFFE9D9A8)
                  : (open < 0.3 ? const Color(0xFFB3472F) : const Color(0xFF46586A)),
          );
          c.drawRect(Rect.fromLTWH(wx, y, 10 * u, 2 * u), Paint()..color = const Color(0x33FFFFFF));
        }
        if (k3 > 0.5) {
          c.drawRect(
            Rect.fromLTWH(r.left + 5 * u, y + 12.5 * u, bw - 12 * u, 1.6 * u),
            Paint()..color = const Color(0x55000000),
          );
        }
      }
      // Le rez-de-chaussée : les boutiques, leurs stores et leurs enseignes.
      final awning = _awnings[(i % _awnings.length).abs()];
      c.drawRect(
        Rect.fromLTRB(r.left, r.bottom - shop, r.right, r.bottom),
        Paint()..color = Color.lerp(wall, Colors.black, 0.45)!,
      );
      c.drawRect(
        Rect.fromLTRB(r.left + 4 * u, r.bottom - shop - 5 * u, r.right - 4 * u, r.bottom - shop + 4 * u),
        Paint()..color = awning,
      );
      for (var j = 0; j < 4; j++) {
        c.drawRect(
          Rect.fromLTWH(r.left + 8 * u + j * (bw - 16 * u) / 4, r.bottom - shop - 5 * u, (bw - 16 * u) / 8, 9 * u),
          Paint()..color = const Color(0x55FFFFFF),
        );
      }
      // Sur le toit : une citerne bleue, une antenne, ou les fers d'un étage en attente.
      if (k < 0.34) {
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(r.left + bw * 0.55, r.top - 16 * u, 16 * u, 14 * u),
            Radius.circular(3 * u),
          ),
          Paint()..color = const Color(0xFF2B6CB0),
        );
      } else if (k < 0.62) {
        final p = Paint()
          ..color = const Color(0xFF5B5F66)
          ..strokeWidth = 1.2 * u;
        c.drawLine(Offset(r.left + bw * 0.3, r.top), Offset(r.left + bw * 0.3, r.top - 26 * u), p);
        c.drawLine(
          Offset(r.left + bw * 0.3 - 6 * u, r.top - 20 * u),
          Offset(r.left + bw * 0.3 + 6 * u, r.top - 20 * u),
          p,
        );
      } else if (k < 0.8) {
        final p = Paint()
          ..color = const Color(0xFF7A5A44)
          ..strokeWidth = u;
        for (var j = 0; j < 5; j++) {
          final px = r.left + 8 * u + j * (bw - 16 * u) / 4;
          c.drawLine(Offset(px, r.top), Offset(px, r.top - 12 * u), p);
        }
      }
      // Un panneau d'affichage entre deux immeubles : des formes, pas de marque.
      if (k2 > 0.6) {
        final px = r.right + 8 * u, board = Rect.fromLTWH(px, base - 74 * u, 34 * u, 24 * u);
        c.drawRect(Rect.fromLTWH(px + 15 * u, base - 50 * u, 3 * u, 50 * u), Paint()..color = const Color(0xFF5B5F66));
        c.drawRect(board, Paint()..color = _awnings[((i * 2 + 1) % _awnings.length).abs()]);
        c.drawCircle(board.center.translate(-7 * u, 0), 6 * u, Paint()..color = const Color(0xDDFFFFFF));
        c.drawRect(
          Rect.fromLTWH(board.center.dx + 2 * u, board.center.dy - 5 * u, 10 * u, 2.4 * u),
          Paint()..color = const Color(0xDDFFFFFF),
        );
        c.drawRect(
          Rect.fromLTWH(board.center.dx + 2 * u, board.center.dy + 1 * u, 7 * u, 2.4 * u),
          Paint()..color = const Color(0xAAFFFFFF),
        );
      }
    }
  }

  /// L'année de chaque descente dans la rue : 1963, 1990, 1997, 2026.
  static const _years = [1963.0, 1990.0, 1997.0, 2026.0];

  /// Les panneaux numériques de l'aéroport, au pied des immeubles, tout le long du boulevard : déjà là quand
  /// l'avion arrive dans la rue, deux ou trois à l'écran, chacun avec ses marques à lui.
  static void _boards(Canvas c, double w, double u, double base, double scroll, double t, int layout) {
    const period = 400.0;
    final step = period * u, year = _years[layout.clamp(0, 3)];
    for (var i = (scroll / step).floor() - 1; i * step - scroll < w + step; i++) {
      final x = i * step - scroll + 120 * u;
      Ads.board(c, Offset(x, base + 3 * u), u, t, ((i % 3) + 3) % 3, year, 0, motion: true);
    }
  }

  // ------------------------------------------------------------ le Mondial 2026

  /// Le bleu du maillot des Léopards (2026) ; on y ajoute ses chevrons blancs.
  static const leopards = Color(0xFF2E86DE);
  static const _fanShirts = [leopards, leopards, Color(0xFFD23B2E), leopards, Color(0xFFF7D618)];

  /// Les chevrons blancs du maillot, sur la poitrine.
  static void _chevron(Canvas c, Offset at, double size) {
    final p = Paint()
      ..color = const Color(0xEEFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size * 0.32
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final dy in const [0.0, 0.55]) {
      c.drawPath(
        Path()
          ..moveTo(at.dx - size, at.dy + (dy - 0.45) * size)
          ..lineTo(at.dx, at.dy + (dy + 0.2) * size)
          ..lineTo(at.dx + size, at.dy + (dy - 0.45) * size),
        p,
      );
    }
  }

  static Path _starPath(Offset o, double r) {
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final rr = i.isEven ? r : r * 0.42, a = -math.pi / 2 + i * math.pi / 5;
      final pt = o + Offset(math.cos(a), math.sin(a)) * rr;
      i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
    }
    return p..close();
  }

  /// Le drapeau de la RDC qui flotte : bleu ciel, la bande rouge bordée de jaune en diagonale, l'étoile jaune.
  /// [top] est le haut de la hampe ; le drapeau part vers la droite, haut de [size].
  static void flag(Canvas c, Offset top, double size, double t, {double mist = 0}) {
    Color tone(Color col) => Color.lerp(col, _haze, mist)!;
    final fw = size * 1.45, fh = size;
    c.drawLine(
      top.translate(0, -size * 0.1),
      top.translate(0, size * 2),
      Paint()
        ..color = tone(const Color(0xFF6B5A48))
        ..strokeWidth = size * 0.1
        ..strokeCap = StrokeCap.round,
    );
    // Le tissu ondule : on le peint en bandes verticales, chacune soulevée par la vague.
    final len = math.sqrt(fw * fw + fh * fh), n = Offset(fh / len, fw / len);
    Path band(double half) => Path()
      ..addPolygon([
        Offset(0, fh) + n * half,
        Offset(fw, 0) + n * half,
        Offset(fw, 0) - n * half,
        Offset(0, fh) - n * half,
      ], true);
    final blue = Paint()..color = tone(const Color(0xFF007FFF));
    final yellow = Paint()..color = tone(const Color(0xFFF7D618));
    final red = Paint()..color = tone(const Color(0xFFCE1021));
    final yellowBand = band(fh * 0.2),
        redBand = band(fh * 0.13),
        star = _starPath(Offset(fw * 0.18, fh * 0.27), fh * 0.17);
    const slices = 5;
    for (var i = 0; i < slices; i++) {
      final k = i / slices, a = t * 7 - k * 4.2;
      final lift = math.sin(a) * fh * 0.13 * (0.2 + k), light = math.cos(a) * 0.12 * k;
      c.save();
      c.translate(top.dx, top.dy + lift);
      c.clipRect(Rect.fromLTRB(fw * k - 0.2, -fh, fw * (i + 1) / slices + 0.2, fh * 2));
      c.drawRect(Rect.fromLTWH(0, 0, fw, fh), blue);
      c.save();
      c.clipRect(Rect.fromLTWH(0, 0, fw, fh));
      c.drawPath(yellowBand, yellow);
      c.drawPath(redBand, red);
      c.restore();
      c.drawPath(star, yellow);
      if (light.abs() > 0.01) {
        c.drawRect(
          Rect.fromLTWH(0, 0, fw, fh),
          Paint()..color = (light > 0 ? Colors.white : Colors.black).withValues(alpha: light.abs()),
        );
      }
      c.restore();
    }
  }

  /// Le stade des Martyrs, d'après la photo : un grand anneau de béton porté par des poteaux penchés deux à deux,
  /// la bande du haut couverte de banderoles rouges et bleues (sans marque), le socle jaune, deux drapeaux.
  /// Vu d'en haut ([inside]), on voit aussi les gradins pleins, la piste rouge et la pelouse. [h] est sa hauteur.
  static void stadium(Canvas c, Offset base, double h, double t, {double mist = 0, bool inside = false}) {
    Color tone(Color col) => Color.lerp(col, _haze, mist)!;
    final half = h * 1.3, x0 = base.dx, y0 = base.dy, top = y0 - h, bandH = h * 0.2, socle = h * 0.12;
    // Le haut de l'anneau se bombe vers nous, le bas aussi : s va de -1 (bord gauche) à 1.
    double rim(double s) => top + h * (0.02 - 0.06 * (1 - s * s));
    double foot(double s) => y0 + h * 0.04 * (1 - s * s);
    // Une bande entre deux bords ; le pied de l'anneau est un peu moins large que son sommet.
    Path between(double Function(double) a, double Function(double) b, double from, double to, [double narrow = 1]) {
      final p = Path();
      const steps = 24;
      for (var i = 0; i <= steps; i++) {
        final s = from + (to - from) * i / steps, x = x0 + s * half;
        i == 0 ? p.moveTo(x, a(s)) : p.lineTo(x, a(s));
      }
      for (var i = steps; i >= 0; i--) {
        final s = from + (to - from) * i / steps;
        p.lineTo(x0 + s * half * narrow, b(s));
      }
      return p..close();
    }

    if (inside) {
      final bowl = Rect.fromCenter(center: Offset(x0, top - h * 0.27), width: half * 2, height: h * 0.62);
      c.drawOval(bowl, Paint()..color = tone(const Color(0xFFD8D1C2)));
      final stands = bowl.deflate(h * 0.05);
      c.drawOval(stands, Paint()..color = tone(const Color(0xFF7D8696)));
      // La foule, en bleu, jaune et rouge.
      const crowd = [leopards, Color(0xFFF7D618), Color(0xFFD23B2E), Colors.white];
      for (var i = 0; i < 120; i++) {
        final a = i / 120 * 2 * math.pi, rr = 0.78 + 0.16 * _rnd(i, 61);
        final p = stands.center + Offset(math.cos(a) * stands.width / 2 * rr, math.sin(a) * stands.height / 2 * rr);
        final jump = math.max(0.0, math.sin(t * 6 + i * 0.7)) * h * 0.012;
        c.drawCircle(p.translate(0, -jump), h * 0.016, Paint()..color = tone(crowd[i % 4]));
      }
      final track = Rect.fromCenter(center: stands.center, width: stands.width * 0.7, height: stands.height * 0.6);
      c.drawRRect(
        RRect.fromRectAndRadius(track, Radius.circular(track.height / 2)),
        Paint()..color = tone(const Color(0xFFB4553A)),
      );
      final pitch = Rect.fromCenter(center: track.center, width: track.width * 0.74, height: track.height * 0.72);
      c.drawRect(pitch, Paint()..color = tone(const Color(0xFF3F8E3A)));
      for (var j = 0; j < 8; j += 2) {
        c.drawRect(
          Rect.fromLTWH(pitch.left + pitch.width * j / 8, pitch.top, pitch.width / 8, pitch.height),
          Paint()..color = tone(const Color(0xFF4C9C44)),
        );
      }
      final line = Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.6, h * 0.008);
      c.drawRect(pitch, line);
      c.drawLine(pitch.topCenter, pitch.bottomCenter, line);
      c.drawOval(Rect.fromCenter(center: pitch.center, width: pitch.height * 0.36, height: pitch.height * 0.36), line);
    }

    // L'ombre sous l'anneau, entre les poteaux.
    c.drawPath(between(rim, foot, -1, 1, 0.94), Paint()..color = tone(const Color(0xFF5E5A54)));
    // La rampe à mi-hauteur.
    double mid(double s) => rim(s) + bandH + (foot(s) - socle - rim(s) - bandH) * 0.45;
    c.drawPath(between(mid, (s) => mid(s) + h * 0.035, -0.97, 0.97), Paint()..color = tone(const Color(0xFFCFC8B8)));
    // Les poteaux penchés, deux à deux : clairs à gauche, à l'ombre à droite.
    const n = 30;
    for (var i = 0; i < n; i++) {
      final a = -1.35 + 2.7 * i / (n - 1), s = math.sin(a), wide = math.cos(a);
      final x = x0 + s * half * 0.97, lean = (i.isEven ? 1 : -1) * h * 0.07 * wide;
      final wc = h * 0.045 * wide + h * 0.008, yt = rim(s) + bandH, yb = foot(s) - socle;
      c.drawPath(
        Path()..addPolygon([
          Offset(x - wc / 2, yt),
          Offset(x + wc / 2, yt),
          Offset(x + lean + wc * 0.35, yb),
          Offset(x + lean - wc * 0.35, yb),
        ], true),
        Paint()..color = tone(Color.lerp(const Color(0xFFEDE7DA), const Color(0xFFADA697), (s + 1) / 2)!),
      );
    }
    // Le socle jaune et ses portes.
    c.drawPath(between((s) => foot(s) - socle, foot, -0.94, 0.94), Paint()..color = tone(const Color(0xFFD9C27C)));
    for (var i = 0; i < 14; i++) {
      final s = -0.85 + 1.7 * i / 13, x = x0 + s * half * 0.9;
      c.drawRect(
        Rect.fromLTWH(x - h * 0.02, foot(s) - socle * 0.75, h * 0.04, socle * 0.75),
        Paint()..color = tone(const Color(0xFF6E5A3A)),
      );
    }
    // La bande du haut, et ses banderoles rouges et bleues.
    c.drawPath(between(rim, (s) => rim(s) + bandH, -1, 1), Paint()..color = tone(const Color(0xFFF0EBDF)));
    const banners = 11;
    for (var i = 0; i < banners; i++) {
      final a0 = -1.3 + 2.6 * i / banners + 0.03, a1 = -1.3 + 2.6 * (i + 1) / banners - 0.03;
      final s0 = math.sin(a0), s1 = math.sin(a1), xa = x0 + s0 * half, xb = x0 + s1 * half;
      final color = tone(i.isEven ? const Color(0xFFE0303A) : const Color(0xFF2A8FC4));
      c.drawPath(
        Path()..addPolygon([
          Offset(xa, rim(s0) + bandH * 0.16),
          Offset(xb, rim(s1) + bandH * 0.16),
          Offset(xb, rim(s1) + bandH * 0.84),
          Offset(xa, rim(s0) + bandH * 0.84),
        ], true),
        Paint()..color = color,
      );
      // Des formes blanches à la place des lettres.
      final cx = (xa + xb) / 2, cy = (rim(s0) + rim(s1)) / 2 + bandH / 2;
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy), width: (xb - xa) * 0.56, height: bandH * 0.2),
          Radius.circular(bandH * 0.1),
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );
    }
    final edge = Path();
    for (var i = 0; i <= 24; i++) {
      final s = -1 + 2 * i / 24;
      i == 0 ? edge.moveTo(x0 + s * half, rim(s)) : edge.lineTo(x0 + s * half, rim(s));
    }
    c.drawPath(
      edge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = h * 0.016
        ..color = tone(const Color(0xFF9E978A)),
    );
    for (final s in const [-0.55, 0.45]) {
      flag(c, Offset(x0 + s * half, rim(s) - h * 0.22), h * 0.11, t + s * 3, mist: mist);
    }
  }

  /// L'aréna en chantier, à côté du stade, d'après la photo : un grand tambour de poutres grises, des échafaudages,
  /// la grue à tour jaune qui promène sa charge, la pelleteuse jaune qui creuse et la baraque bleue. [h] est la
  /// hauteur du tambour.
  static void arena(Canvas c, Offset base, double h, double t, {double mist = 0}) {
    Color tone(Color col) => Color.lerp(col, _haze, mist)!;
    final half = h * 1.05, x0 = base.dx, y0 = base.dy, top = y0 - h;
    final drum = Rect.fromLTRB(x0 - half, top, x0 + half, y0);
    c.drawRRect(
      RRect.fromRectAndCorners(
        drum,
        topLeft: Radius.elliptical(half * 0.22, h * 0.18),
        topRight: Radius.elliptical(half * 0.22, h * 0.18),
      ),
      Paint()
        ..shader = LinearGradient(
          colors: [tone(const Color(0xFF3B3F44)), tone(const Color(0xFF6A6F75)), tone(const Color(0xFF34383C))],
        ).createShader(drum),
    );
    // Les poutres : les poteaux, plus serrés vers les bords du tambour, et les étages.
    final beam = Paint()
      ..color = tone(const Color(0xFF222529))
      ..strokeWidth = math.max(0.6, h * 0.014);
    const cols = 22, floors = 6;
    for (var i = 0; i <= cols; i++) {
      final x = x0 + math.sin(-1.4 + 2.8 * i / cols) * half * 0.99;
      c.drawLine(Offset(x, top + h * 0.06), Offset(x, y0), beam);
    }
    for (var f = 1; f < floors; f++) {
      final y = top + h * f / floors;
      c.drawLine(Offset(x0 - half, y), Offset(x0 + half, y), beam);
    }
    // Quelques travées déjà bardées en gris clair, et des croix de contreventement.
    for (var i = 0; i < cols; i++) {
      for (var f = 2; f < floors; f++) {
        final k = _rnd(i * 7 + f, 71);
        final xa = x0 + math.sin(-1.4 + 2.8 * i / cols) * half * 0.99,
            xb = x0 + math.sin(-1.4 + 2.8 * (i + 1) / cols) * half * 0.99;
        final ya = top + h * f / floors, yb = top + h * (f + 1) / floors;
        if (k < 0.3) {
          c.drawRect(
            Rect.fromLTRB(xa + 0.6, ya + 0.6, xb - 0.6, yb - 0.6),
            Paint()..color = tone(const Color(0xFF8E939A)),
          );
        } else if (k < 0.45) {
          c.drawLine(Offset(xa, ya), Offset(xb, yb), beam);
          c.drawLine(Offset(xb, ya), Offset(xa, yb), beam);
        }
      }
    }
    // Les fermes du toit, à moitié posées.
    final truss = Paint()
      ..color = tone(const Color(0xFF2A2D31))
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.6, h * 0.016);
    for (final (rise, sweep) in const [(0.26, 0.62), (0.2, 0.8), (0.14, 1.0)]) {
      c.drawArc(
        Rect.fromLTRB(x0 - half * 0.86, top - h * rise, x0 + half * 0.86, top + h * rise),
        math.pi,
        math.pi * sweep,
        false,
        truss,
      );
    }
    // L'échafaudage sur la droite.
    final scaff = Paint()
      ..color = tone(const Color(0xFFC2C6CA))
      ..strokeWidth = math.max(0.5, h * 0.008);
    for (var i = 0; i <= 6; i++) {
      final x = x0 + half * (0.42 + 0.1 * i);
      c.drawLine(Offset(x, top + h * 0.12), Offset(x, y0), scaff);
    }
    for (var f = 0; f < 8; f++) {
      final y = top + h * (0.12 + 0.11 * f);
      c.drawLine(Offset(x0 + half * 0.42, y), Offset(x0 + half * 1.02, y), scaff);
      c.drawLine(Offset(x0 + half * 0.42, y), Offset(x0 + half * 1.02, y + h * 0.11), scaff);
    }

    // La grue à tour : le mât en treillis jaune, la flèche, la contre-flèche et son lest, la cabine.
    final yellow = tone(const Color(0xFFF0B323));
    final lattice = Paint()
      ..color = yellow
      ..strokeWidth = math.max(0.6, h * 0.014);
    final mx = x0 - half * 0.5, mTop = y0 - h * 1.85, mw = h * 0.07;
    c.drawLine(Offset(mx - mw / 2, y0), Offset(mx - mw / 2, mTop), lattice);
    c.drawLine(Offset(mx + mw / 2, y0), Offset(mx + mw / 2, mTop), lattice);
    for (var y = y0; y > mTop; y -= mw) {
      c.drawLine(Offset(mx - mw / 2, y), Offset(mx + mw / 2, y - mw), lattice);
    }
    final jibL = mx - h * 0.55, jibR = mx + h * 1.75, jh = h * 0.06;
    c.drawLine(Offset(jibL, mTop), Offset(jibR, mTop), lattice);
    c.drawLine(Offset(mx, mTop - jh), Offset(jibR, mTop - jh * 0.4), lattice);
    for (var x = mx; x < jibR - jh; x += jh * 1.4) {
      c.drawLine(Offset(x, mTop), Offset(x + jh * 0.7, mTop - jh * 0.8), lattice);
    }
    // Les tirants depuis la pointe du mât.
    final tie = Paint()
      ..color = tone(const Color(0xFF8A7A50))
      ..strokeWidth = math.max(0.4, h * 0.006);
    final peak = Offset(mx, mTop - h * 0.24);
    c.drawLine(Offset(mx - mw / 2, mTop), peak, lattice);
    c.drawLine(Offset(mx + mw / 2, mTop), peak, lattice);
    c.drawLine(peak, Offset(jibR - h * 0.4, mTop - jh * 0.5), tie);
    c.drawLine(peak, Offset(jibL, mTop), tie);
    c.drawRect(
      Rect.fromLTWH(jibL, mTop - h * 0.02, h * 0.16, h * 0.13),
      Paint()..color = tone(const Color(0xFF8D9096)),
    );
    c.drawRect(Rect.fromLTWH(mx + mw / 2, mTop + h * 0.01, h * 0.09, h * 0.08), Paint()..color = yellow);
    c.drawRect(
      Rect.fromLTWH(mx + mw / 2 + h * 0.045, mTop + h * 0.025, h * 0.035, h * 0.04),
      Paint()..color = tone(const Color(0xFF22323C)),
    );
    // Le chariot glisse le long de la flèche, la charge se balance au bout du câble.
    final tx = mx + h * (0.85 + 0.5 * math.sin(t * 0.22)), hook = mTop + h * (0.95 + 0.12 * math.sin(t * 0.31));
    c.drawLine(Offset(tx, mTop), Offset(tx, hook), tie);
    c.save();
    c.translate(tx, hook);
    c.rotate(0.12 * math.sin(t * 0.7));
    c.drawRect(
      Rect.fromCenter(center: Offset(0, h * 0.03), width: h * 0.42, height: h * 0.045),
      Paint()..color = tone(const Color(0xFFB0432E)),
    );
    c.restore();

    // La pelleteuse, devant le chantier, et la baraque bleue.
    _excavator(c, Offset(x0 + half * 0.92, y0), h * 0.2, t, tone);
    c.drawRect(
      Rect.fromLTWH(x0 + half * 1.3, y0 - h * 0.2, h * 0.34, h * 0.2),
      Paint()..color = tone(const Color(0xFF2D6FB5)),
    );
    c.drawRect(
      Rect.fromLTWH(x0 + half * 1.3 + h * 0.05, y0 - h * 0.16, h * 0.07, h * 0.16),
      Paint()..color = tone(const Color(0xFF1D4F86)),
    );
  }

  /// Une pelleteuse jaune qui creuse : les chenilles, la cabine, le bras qui monte et descend.
  static void _excavator(Canvas c, Offset base, double s, double t, Color Function(Color) tone) {
    final yellow = tone(const Color(0xFFF2B01E));
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(base.dx - 0.62 * s, base.dy - 0.26 * s, base.dx + 0.62 * s, base.dy),
        Radius.circular(0.13 * s),
      ),
      Paint()..color = tone(const Color(0xFF2B2B2E)),
    );
    for (var i = 0; i < 5; i++) {
      c.drawCircle(
        Offset(base.dx - 0.48 * s + i * 0.24 * s, base.dy - 0.13 * s),
        0.07 * s,
        Paint()..color = tone(const Color(0xFF6A6A6E)),
      );
    }
    c.drawRect(
      Rect.fromLTRB(base.dx - 0.55 * s, base.dy - 0.6 * s, base.dx + 0.4 * s, base.dy - 0.26 * s),
      Paint()..color = yellow,
    );
    c.drawRect(
      Rect.fromLTRB(base.dx - 0.1 * s, base.dy - 1.0 * s, base.dx + 0.36 * s, base.dy - 0.6 * s),
      Paint()..color = yellow,
    );
    c.drawRect(
      Rect.fromLTRB(base.dx - 0.04 * s, base.dy - 0.94 * s, base.dx + 0.3 * s, base.dy - 0.66 * s),
      Paint()..color = tone(const Color(0xFF22323C)),
    );
    // Le bras : la flèche, le balancier et le godet, qui creusent en rythme.
    final arm = Paint()
      ..color = yellow
      ..strokeWidth = 0.13 * s
      ..strokeCap = StrokeCap.round;
    final dig = math.sin(t * 0.9);
    final shoulder = Offset(base.dx + 0.35 * s, base.dy - 0.55 * s);
    final elbow = shoulder + Offset(math.cos(-0.9 + 0.2 * dig), math.sin(-0.9 + 0.2 * dig)) * 1.0 * s;
    final wrist = elbow + Offset(math.cos(1.2 + 0.35 * dig), math.sin(1.2 + 0.35 * dig)) * 0.8 * s;
    c.drawLine(shoulder, elbow, arm);
    c.drawLine(elbow, wrist, arm..strokeWidth = 0.1 * s);
    c.drawPath(
      Path()..addPolygon([wrist, wrist + Offset(0.24 * s, 0.05 * s), wrist + Offset(0.05 * s, 0.26 * s)], true),
      Paint()..color = tone(const Color(0xFF4A4A4E)),
    );
  }

  /// Les matchs des Léopards sur les panneaux du boulevard Triomphal : la photo, le score, les buteurs.
  static const mondialSlides = [
    ('mondialportugal', 'RDC 1 – 1 PORTUGAL', 'But de Wissa · Houston, 17 juin'),
    ('mondialcr7', 'MBEMBA FACE À CR7', 'Le Portugal tenu en échec'),
    ('mondialmaillot', 'COLOMBIE 1 – 0 RDC', 'Guadalajara, 23 juin'),
    ('mondialfete', 'RDC 3 – 1 OUZBÉKISTAN', 'Wissa (2), Mayele · Atlanta, 28 juin'),
    ('mondialangleterre', 'ANGLETERRE 2 – 1 RDC', 'But de Cipenga · Atlanta, 1er juillet'),
    ('mondialpresident', 'LE PRÉSIDENT AU STADE', 'Félix Tshisekedi suit les Léopards'),
  ];

  static void _mondialBoards(Canvas c, double w, double u, double base, double scroll, double t) {
    final step = 720 * u;
    for (var i = (scroll / step).floor() - 1; i * step - scroll < w + step; i++) {
      mondialBoard(c, Offset(i * step - scroll + 260 * u, base + 3 * u), u, t + i * 1.7, i * 2);
    }
  }

  /// Un panneau du Mondial : chaque match reste quelques secondes, la photo grossit doucement, le bandeau
  /// du score glisse dessous ; le suivant arrive en balayant l'écran.
  static void mondialBoard(Canvas c, Offset base, double u, double t, int offset) {
    const bw = 172.0, bh = 96.0, legs = 14.0, stay = 4.8, swap = 0.7;
    final frame = Rect.fromLTWH(base.dx - bw / 2 * u, base.dy - (bh + legs) * u, bw * u, bh * u);
    final posts = Paint()..color = const Color(0xFF232833);
    for (final x in [-52.0, 52.0]) {
      c.drawRect(Rect.fromLTWH(base.dx + (x - 2.5) * u, frame.bottom, 5 * u, legs * u), posts);
    }
    final rr = RRect.fromRectAndRadius(frame, Radius.circular(6 * u));
    c.drawRRect(
      rr.inflate(2 * u),
      Paint()
        ..color = leopards.withValues(alpha: 0.35)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 9 * u),
    );
    c.drawRRect(rr, Paint()..color = const Color(0xFF0B0E14));
    final screen = frame.deflate(3 * u);
    final clock = math.max(0.0, t), n = (clock / stay).floor(), phase = clock - n * stay;
    final count = mondialSlides.length;
    c.save();
    c.clipRRect(RRect.fromRectAndRadius(screen, Radius.circular(3.5 * u)));
    if (phase < swap && n > 0) {
      _slide(c, screen, u, mondialSlides[(n - 1 + offset) % count], stay);
      // Le nouveau match balaie l'ancien, de droite à gauche, en biais.
      final edge = screen.right + 30 * u - (screen.width + 60 * u) * _ease(phase / swap);
      c.save();
      c.clipPath(
        Path()..addPolygon([
          Offset(edge, screen.top),
          Offset(screen.right + 40 * u, screen.top),
          Offset(screen.right + 40 * u, screen.bottom),
          Offset(edge - 30 * u, screen.bottom),
        ], true),
      );
      _slide(c, screen, u, mondialSlides[(n + offset) % count], phase);
      c.restore();
      c.drawLine(
        Offset(edge, screen.top),
        Offset(edge - 30 * u, screen.bottom),
        Paint()
          ..color = const Color(0xFFF7D618)
          ..strokeWidth = 2.4 * u,
      );
    } else {
      _slide(c, screen, u, mondialSlides[(n + offset) % count], phase);
    }
    final led = Paint()..color = const Color(0x12000000);
    for (var y = screen.top; y < screen.bottom; y += 2.2 * u) {
      c.drawRect(Rect.fromLTWH(screen.left, y, screen.width, 0.8 * u), led);
    }
    c.restore();
    c.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = u
        ..color = const Color(0x33FFFFFF),
    );
  }

  static void _slide(Canvas c, Rect r, double u, (String, String, String) s, double phase) {
    final img = photos[s.$1];
    if (img != null) {
      // La photo couvre l'écran et grossit doucement pendant que le match reste affiché.
      final iw = img.width.toDouble(), ih = img.height.toDouble();
      final scale = math.max(r.width / iw, r.height / ih) * (1.03 + 0.07 * (phase / 4.8));
      final sw = r.width / scale, sh = r.height / scale;
      c.drawImageRect(
        img,
        Rect.fromLTWH((iw - sw) / 2, (ih - sh) * 0.3, sw, sh),
        r,
        Paint()..filterQuality = FilterQuality.medium,
      );
    } else {
      c.drawRect(r, Paint()..shader = const LinearGradient(colors: [Color(0xFF0B3C7A), leopards]).createShader(r));
    }
    // Le petit badge du Mondial, en haut à gauche.
    final badge = _text('MONDIAL 2026', 5.6 * u, const Color(0xFF0B1F3A));
    final br = Rect.fromLTWH(r.left + 5 * u, r.top + 5 * u, badge.width + 8 * u, badge.height + 3 * u);
    c.drawRRect(RRect.fromRectAndRadius(br, Radius.circular(2 * u)), Paint()..color = const Color(0xFFF7D618));
    badge.paint(c, br.topLeft + Offset(4 * u, 1.5 * u));
    // Le bandeau du score glisse depuis la gauche, le titre puis la ligne des buteurs.
    final band = Rect.fromLTRB(r.left, r.bottom - r.height * 0.36, r.right, r.bottom);
    final slideIn = _ease((phase - 0.2) / 0.5);
    c.save();
    c.clipRect(band);
    c.translate(-r.width * (1 - slideIn), 0);
    c.drawRect(band, Paint()..color = const Color(0xE60B1F3A));
    for (final (i, col) in const [leopards, Color(0xFFF7D618), Color(0xFFCE1021)].indexed) {
      c.drawRect(Rect.fromLTWH(band.left + i * 2.4 * u, band.top, 2.4 * u, band.height), Paint()..color = col);
    }
    final room = band.width - 16 * u;
    void line(TextPainter tp, double y, double appear) {
      final k = _ease((phase - appear) / 0.45);
      if (k <= 0) return;
      c.save();
      c.translate(band.left + 11 * u - 12 * u * (1 - k), y);
      if (tp.width > room) c.scale(room / tp.width);
      tp.paint(c, Offset.zero);
      c.restore();
    }

    final title = _text(s.$2, 11 * u, Colors.white), sub = _text(s.$3, 7 * u, const Color(0xFFF7D618));
    line(title, band.top + 3.5 * u, 0.45);
    line(sub, band.top + 5 * u + title.height, 0.75);
    c.restore();
  }

  /// L'affiche d'un match, entière, pour les écrans en 3D.
  static void affiche(Canvas c, Rect r, (String, String, String) s) => _slide(c, r, 1, s, 3);

  static final _texts = <String, TextPainter>{};

  static TextPainter _text(String text, double size, Color color) {
    if (_texts.length > 120) _texts.clear();
    return _texts['$text|${size.toStringAsFixed(1)}|${color.toARGB32()}'] ??= TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w900, letterSpacing: 0.2, height: 1.05),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
  }

  static void _tree(Canvas c, Offset base, double size) {
    c.drawRect(
      Rect.fromLTWH(base.dx - size * 0.035, base.dy - size * 0.5, size * 0.07, size * 0.5),
      Paint()..color = const Color(0xFF5A4030),
    );
    for (final (dx, dy, r, col) in const [
      (0.0, -0.66, 0.3, Color(0xFF2F6B35)),
      (-0.2, -0.56, 0.22, Color(0xFF3C7C3E)),
      (0.2, -0.58, 0.24, Color(0xFF28602F)),
      (-0.05, -0.78, 0.2, Color(0xFF4A8A3C)),
    ]) {
      c.drawCircle(base + Offset(dx * size, dy * size), r * size, Paint()..color = col);
    }
  }

  /// Un étal sous son parasol, comme sur les trottoirs de Kinshasa.
  static void _stall(Canvas c, Offset base, double u, Color color) {
    c.drawRect(
      Rect.fromLTWH(base.dx - 9 * u, base.dy - 11 * u, 18 * u, 11 * u),
      Paint()..color = const Color(0xFF8A6A48),
    );
    c.drawRect(
      Rect.fromLTWH(base.dx - 0.8 * u, base.dy - 30 * u, 1.6 * u, 20 * u),
      Paint()..color = const Color(0xFF4A4A4A),
    );
    c.drawPath(
      Path()
        ..moveTo(base.dx - 17 * u, base.dy - 26 * u)
        ..quadraticBezierTo(base.dx, base.dy - 42 * u, base.dx + 17 * u, base.dy - 26 * u)
        ..close(),
      Paint()..color = color,
    );
    c.drawPath(
      Path()
        ..moveTo(base.dx - 6 * u, base.dy - 26 * u)
        ..quadraticBezierTo(base.dx, base.dy - 40 * u, base.dx + 6 * u, base.dy - 26 * u)
        ..close(),
      Paint()..color = const Color(0x55FFFFFF),
    );
  }

  static void _walker(Canvas c, Offset feet, double u, double t, Color shirt) {
    final swing = math.sin(t * 5) * 3 * u;
    final leg = Paint()
      ..color = const Color(0xFF2B2B33)
      ..strokeWidth = 2.6 * u
      ..strokeCap = StrokeCap.round;
    c.drawLine(feet + Offset(0, -11 * u), feet + Offset(swing, 0), leg);
    c.drawLine(feet + Offset(0, -11 * u), feet + Offset(-swing, 0), leg);
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(feet.dx - 3.4 * u, feet.dy - 23 * u, 6.8 * u, 13 * u),
        Radius.circular(2.4 * u),
      ),
      Paint()..color = shirt,
    );
    c.drawCircle(feet + Offset(0, -26.5 * u), 3.4 * u, Paint()..color = const Color(0xFF5A3A26));
  }

  static void _lamp(Canvas c, Offset base, double u, double height, {bool single = false}) {
    final pole = Paint()
      ..color = const Color(0xFF8F979E)
      ..strokeWidth = 2.6 * u
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    c.drawLine(base, base.translate(0, -height), pole);
    for (final side in single ? const [1.0] : const [-1.0, 1.0]) {
      final arm = Path()
        ..moveTo(base.dx, base.dy - height)
        ..quadraticBezierTo(
          base.dx + side * 4 * u,
          base.dy - height - 9 * u,
          base.dx + side * 22 * u,
          base.dy - height - 8 * u,
        );
      c.drawPath(arm, pole);
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(base.dx + side * 25 * u, base.dy - height - 7 * u),
            width: 13 * u,
            height: 4.4 * u,
          ),
          Radius.circular(2 * u),
        ),
        Paint()..color = const Color(0xFFDDE3E6),
      );
    }
    c.drawRect(
      Rect.fromCenter(center: base.translate(0, -3 * u), width: 6 * u, height: 7 * u),
      Paint()..color = const Color(0xFF6E757B),
    );
  }

  /// Le trou : la boue autour, l'eau au fond, une branche et un pneu pour prévenir.
  static void pothole(Canvas c, Offset at, double u) {
    c.save();
    c.translate(at.dx, at.dy);
    c.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 132 * u, height: 22 * u),
      Paint()..color = const Color(0xFF8A6E4E),
    );
    final hole = Path();
    for (var i = 0; i < 14; i++) {
      final a = i / 14 * math.pi * 2, k = 0.82 + 0.3 * _rnd(i, 61);
      final p = Offset(math.cos(a) * 54 * u * k, math.sin(a) * 7.6 * u * k);
      i == 0 ? hole.moveTo(p.dx, p.dy) : hole.lineTo(p.dx, p.dy);
    }
    hole.close();
    c.drawPath(hole, Paint()..color = const Color(0xFF2B211A));
    c.drawOval(
      Rect.fromCenter(center: Offset(4 * u, 1.4 * u), width: 70 * u, height: 7 * u),
      Paint()..color = const Color(0xFF6E5A46),
    );
    c.drawOval(
      Rect.fromCenter(center: Offset(-6 * u, 1 * u), width: 30 * u, height: 2.4 * u),
      Paint()..color = const Color(0x66D8E6EE),
    );
    // Des fissures qui partent du bord.
    final crack = Paint()
      ..color = const Color(0xFF3A3432)
      ..strokeWidth = 1.2 * u;
    for (final (a, b) in const [(-66.0, -4.0), (70.0, 3.0), (-40.0, 10.0), (38.0, -10.0)]) {
      c.drawLine(Offset(a * 0.84 * u, b * 0.5 * u), Offset(a * 1.25 * u, b * 1.3 * u), crack);
    }
    // Le vieux pneu debout dans le trou, et la branche plantée dedans.
    c.drawOval(
      Rect.fromCenter(center: Offset(-30 * u, -9 * u), width: 15 * u, height: 22 * u),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.6 * u
        ..color = const Color(0xFF1B1B1D),
    );
    final branch = Paint()
      ..color = const Color(0xFF5A4030)
      ..strokeWidth = 2 * u
      ..strokeCap = StrokeCap.round;
    c.drawLine(Offset(14 * u, 1 * u), Offset(20 * u, -34 * u), branch);
    c.drawLine(Offset(18 * u, -20 * u), Offset(28 * u, -30 * u), branch);
    for (final p in const [Offset(20, -36), Offset(29, -32), Offset(15, -30), Offset(24, -26)]) {
      c.drawOval(
        Rect.fromCenter(center: p * u, width: 11 * u, height: 6 * u),
        Paint()..color = const Color(0xFF3C7C3E),
      );
    }
    c.restore();
  }

  // ------------------------------------------------------------- ce qui roule

  static void _wheel(Canvas c, Offset at, double r, double t) {
    c.drawCircle(at, r, Paint()..color = const Color(0xFF17171A));
    c.drawCircle(at, r * 0.52, Paint()..color = const Color(0xFF9AA0A6));
    final spoke = Paint()
      ..color = const Color(0xFF4A4E54)
      ..strokeWidth = r * 0.16;
    for (var i = 0; i < 3; i++) {
      final a = t * 16 + i * math.pi / 3;
      c.drawLine(
        at + Offset(math.cos(a), math.sin(a)) * r * 0.5,
        at - Offset(math.cos(a), math.sin(a)) * r * 0.5,
        spoke,
      );
    }
  }

  static void _shadow(Canvas c, double half, double u) => c.drawOval(
    Rect.fromCenter(center: Offset(0, 1.5), width: half * 2.1, height: 8),
    Paint()..color = const Color(0x55000000),
  );

  static void _begin(Canvas c, Offset base, double k, bool flip, [double lean = 0]) {
    c.save();
    c.translate(base.dx, base.dy);
    c.scale(flip ? -k : k, k);
    if (lean != 0) c.rotate(lean);
  }

  static const _skins = [Color(0xFF5A3A26), Color(0xFF6B4530), Color(0xFF4A2E1E), Color(0xFF7A4E34)];

  /// Le « 207 » : le minibus Mercedes bleu en haut, jaune en bas, plein à craquer, le receveur à la porte.
  /// Rien n'est écrit sur lui : « Esprit de mort », on ne le dit que dans la conversation.
  /// [fans] : un jour de Mondial, tout le monde porte le maillot des Léopards et les drapeaux sortent des fenêtres.
  static void bus207(Canvas c, Offset base, double k, double t, {bool flip = false, bool fans = false}) {
    _begin(c, base, k, flip);
    _shadow(c, 64, 1);
    // Il tremble sur ses vieux amortisseurs.
    c.translate(0, math.sin(t * 13) * 0.6);
    final body = Path()
      ..moveTo(-62, -9)
      ..lineTo(-62, -58)
      ..quadraticBezierTo(-62, -67, -53, -67)
      ..lineTo(30, -67)
      ..quadraticBezierTo(37, -67, 41, -60)
      ..lineTo(50, -42)
      ..lineTo(61, -39)
      ..quadraticBezierTo(64, -38, 64, -33)
      ..lineTo(64, -9)
      ..close();
    c.save();
    c.clipPath(body);
    c.drawRect(const Rect.fromLTRB(-70, -70, 70, 0), Paint()..color = const Color(0xFFF2C230));
    c.drawRect(const Rect.fromLTRB(-70, -70, 70, -37), Paint()..color = const Color(0xFF2E9BD6));
    c.drawRect(const Rect.fromLTRB(-70, -70, 70, -62), Paint()..color = const Color(0xFF6FC0EA));
    c.drawRect(const Rect.fromLTRB(-70, -22, 70, -18), Paint()..color = const Color(0xFF2E9BD6));
    // La rouille et la poussière du bas de caisse.
    c.drawRect(const Rect.fromLTRB(-70, -13, 70, 0), Paint()..color = const Color(0x448A5A2B));
    for (final (x, y, r) in const [(-40.0, -30.0, 5.0), (12.0, -14.0, 4.0), (-12.0, -50.0, 3.0), (48.0, -24.0, 3.5)]) {
      c.drawCircle(Offset(x, y), r, Paint()..color = const Color(0x557A4A26));
    }
    c.restore();
    c.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = const Color(0xFF1F4E6B),
    );
    // Le pare-brise et les vitres : des têtes à chaque fenêtre.
    const glass = Color(0xFF22323C);
    c.drawPath(
      Path()
        ..moveTo(33, -62)
        ..lineTo(38, -61)
        ..lineTo(47, -43)
        ..lineTo(33, -43)
        ..close(),
      Paint()..color = glass,
    );
    c.drawCircle(const Offset(37, -49), 4, Paint()..color = _skins[0]);
    for (var i = 0; i < 4; i++) {
      if (i == 3) continue; // la porte
      final x = -56.0 + i * 21;
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, -61, 18, 19), const Radius.circular(2)),
        Paint()..color = glass,
      );
      for (var j = 0; j < 2; j++) {
        final bob = math.sin(t * 9 + i * 2 + j) * 0.7;
        c.drawCircle(Offset(x + 5 + j * 8, -48 + bob + j * 1.5), 3.9, Paint()..color = _skins[(i + j) % _skins.length]);
        c.drawRect(
          Rect.fromLTWH(x + 1.5 + j * 8, -44.5 + bob, 7, 3),
          Paint()..color = fans ? leopards : _awnings[(i * 2 + j) % _awnings.length],
        );
      }
      c.drawRect(Rect.fromLTWH(x, -61, 18, 2.5), Paint()..color = const Color(0x33FFFFFF));
      // Un drapeau par fenêtre, tenu à bout de bras au-dessus du toit.
      if (fans) flag(c, Offset(x + 6, -84 + math.sin(t * 5 + i) * 1.5), 9, t * 1.3 + i);
    }
    // La porte coulissante ouverte, et le receveur accroché dehors qui appelle les clients.
    c.drawRect(const Rect.fromLTRB(8, -61, 28, -11), Paint()..color = const Color(0xFF141C22));
    final wave = math.sin(t * 6) * 4;
    final limb = Paint()
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round;
    c.drawLine(const Offset(19, -30), const Offset(18, -11), limb..color = const Color(0xFF2B2B33));
    c.drawLine(const Offset(22, -30), const Offset(24, -11), limb);
    c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(15, -48, 11, 19), const Radius.circular(3)),
      Paint()..color = fans ? leopards : const Color(0xFFC0392B),
    );
    if (fans) _chevron(c, const Offset(20.5, -41), 3.2);
    c.drawLine(const Offset(24, -45), Offset(36, -52 + wave), limb..color = _skins[1]);
    // Le receveur agite le drapeau.
    if (fans) flag(c, Offset(36, -72 + wave), 11, t * 1.5);
    c.drawLine(const Offset(17, -45), const Offset(12, -58), limb);
    c.drawCircle(const Offset(21, -53), 4.6, Paint()..color = _skins[1]);
    // Le phare, le pare-chocs, le feu arrière.
    c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(58, -34, 6, 7), const Radius.circular(2)),
      Paint()..color = const Color(0xFFFFF2B0),
    );
    c.drawRect(const Rect.fromLTRB(52, -13, 67, -8), Paint()..color = const Color(0xFF3A3F45));
    c.drawRect(const Rect.fromLTRB(-64, -13, -56, -8), Paint()..color = const Color(0xFF3A3F45));
    c.drawRect(const Rect.fromLTRB(-63, -34, -60, -26), Paint()..color = const Color(0xFFC0392B));
    c.drawCircle(const Offset(-36, -9), 11.5, Paint()..color = const Color(0xFF1A2A33));
    c.drawCircle(const Offset(40, -9), 11.5, Paint()..color = const Color(0xFF1A2A33));
    _wheel(c, const Offset(-36, -9), 9.5, t);
    _wheel(c, const Offset(40, -9), 9.5, t);
    c.restore();
  }

  /// Une voiture : le taxi jaune de Kinshasa par défaut, ou une voiture d'une autre couleur.
  static void car(
    Canvas c,
    Offset base,
    double k,
    double t, {
    bool flip = false,
    Color color = const Color(0xFFF4C20D),
    bool taxi = true,
  }) {
    _begin(c, base, k, flip);
    _shadow(c, 43, 1);
    final body = Path()
      ..moveTo(-42, -8)
      ..lineTo(-42, -24)
      ..quadraticBezierTo(-41, -29, -36, -30)
      ..lineTo(-27, -41)
      ..quadraticBezierTo(-25, -43, -21, -43)
      ..lineTo(5, -43)
      ..quadraticBezierTo(9, -43, 12, -40)
      ..lineTo(23, -29)
      ..lineTo(37, -26)
      ..quadraticBezierTo(43, -24, 43, -18)
      ..lineTo(43, -8)
      ..close();
    c.drawPath(body, Paint()..color = color);
    c.save();
    c.clipPath(body);
    c.drawRect(const Rect.fromLTRB(-50, -50, 50, -36), Paint()..color = const Color(0x33FFFFFF));
    c.drawRect(const Rect.fromLTRB(-50, -14, 50, 0), Paint()..color = const Color(0x2A000000));
    c.restore();
    // Les vitres, le montant, le chauffeur.
    c.drawPath(
      Path()
        ..moveTo(-33, -30)
        ..lineTo(-25, -40)
        ..lineTo(4, -40)
        ..lineTo(18, -29)
        ..close(),
      Paint()..color = const Color(0xFF22323C),
    );
    c.drawRect(const Rect.fromLTRB(-9, -40, -6.5, -29), Paint()..color = color);
    c.drawCircle(const Offset(3, -33.5), 3.6, Paint()..color = _skins[2]);
    if (taxi) c.drawCircle(const Offset(-17, -33.5), 3.4, Paint()..color = _skins[0]);
    final line = Paint()
      ..color = const Color(0x55000000)
      ..strokeWidth = 0.7;
    c.drawLine(const Offset(-8, -29), const Offset(-8, -10), line);
    c.drawLine(const Offset(18, -29), const Offset(19, -10), line);
    c.drawRect(const Rect.fromLTRB(-3, -25, 2, -23.6), Paint()..color = const Color(0x77000000));
    // Les feux, les pare-chocs.
    c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(37, -24, 6, 4.5), const Radius.circular(1.5)),
      Paint()..color = const Color(0xFFFFF7D0),
    );
    c.drawRect(const Rect.fromLTRB(-43, -25, -40, -19), Paint()..color = const Color(0xFFC0392B));
    c.drawRect(const Rect.fromLTRB(34, -12, 45, -8), Paint()..color = const Color(0xFF3A3F45));
    c.drawRect(const Rect.fromLTRB(-45, -12, -36, -8), Paint()..color = const Color(0xFF3A3F45));
    if (!taxi) {
      // La roue de secours à l'arrière.
      c.drawOval(const Rect.fromLTRB(-48, -30, -42, -12), Paint()..color = const Color(0xFF2A2A2E));
    }
    c.drawCircle(const Offset(-26, -8), 9.6, Paint()..color = const Color(0xFF1E1E22));
    c.drawCircle(const Offset(27, -8), 9.6, Paint()..color = const Color(0xFF1E1E22));
    _wheel(c, const Offset(-26, -8), 7.8, t);
    _wheel(c, const Offset(27, -8), 7.8, t);
    c.restore();
  }

  /// Le Wewa : la moto-taxi (un modèle chinois de 125 cm³, comme sur le boulevard), son chauffeur penché sur
  /// le guidon et ses clients serrés derrière lui. Elle roule : les rayons tournent, le pot fume, l'air file.
  /// [amazed] : le chauffeur voit l'avion, tourne la tête et lève le bras, bouche ouverte.
  /// [mama] : une maman enceinte est assise derrière lui ; [alarm] : elle crie, la main sur la tête.
  /// [fans] : un jour de Mondial, tous en maillot des Léopards, celui de derrière brandit le drapeau.
  static void wewa(
    Canvas c,
    Offset base,
    double k,
    double t, {
    bool flip = false,
    int riders = 3,
    double lean = 0,
    double amazed = 0,
    bool mama = false,
    double alarm = 0,
    bool fans = false,
  }) {
    _begin(c, base, k, flip, lean);
    _shadow(c, 36, 1);
    // L'air qui file derrière : la moto avance.
    for (final (y, len) in const [(-8.0, 16.0), (-21.0, 11.0), (-36.0, 13.0)]) {
      final off = (t * 90 + y * 7) % 24;
      c.drawLine(
        Offset(-38 - off, y),
        Offset(-38 - off - len, y),
        Paint()
          ..color = const Color(0x66FFFFFF)
          ..strokeWidth = 1.2
          ..strokeCap = StrokeCap.round,
      );
    }
    // La fumée du pot, en petites bouffées.
    for (var i = 0; i < 3; i++) {
      final age = (t * 1.6 + i / 3) % 1.0;
      c.drawCircle(
        Offset(-32 - age * 22, -12 - age * 6),
        2 + age * 4,
        Paint()..color = Color.fromRGBO(170, 170, 170, 0.35 * (1 - age)),
      );
    }
    c.translate(0, math.sin(t * 17) * 0.45);

    const rear = Offset(-23, -10), front = Offset(24, -10);
    final dark = Paint()
      ..color = const Color(0xFF26292E)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final chrome = Paint()
      ..color = const Color(0xFFC9CED3)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    const blue = Color(0xFF1F5E96), blueLight = Color(0xFF3F86C6);

    void wheel(Offset at) {
      c.drawCircle(at, 10, Paint()..color = const Color(0xFF151618));
      c.drawCircle(at, 7.6, Paint()..color = const Color(0xFF2E3136));
      c.drawCircle(
        at,
        7.2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = const Color(0xFFB8BEC4),
      );
      final spoke = Paint()
        ..color = const Color(0xAAD5DADF)
        ..strokeWidth = 0.45;
      for (var i = 0; i < 9; i++) {
        final a = t * 22 + i * math.pi / 4.5;
        c.drawLine(at, at + Offset(math.cos(a), math.sin(a)) * 7, spoke);
      }
      c.drawCircle(at, 1.9, Paint()..color = const Color(0xFF9AA0A6));
    }

    // La roue arrière, le bras oscillant, l'amortisseur à ressort jaune.
    wheel(rear);
    c.drawLine(rear, const Offset(-1, -15), dark..strokeWidth = 3);
    c.drawLine(
      const Offset(-19, -13),
      const Offset(-15, -26),
      Paint()
        ..color = const Color(0xFF3A3F45)
        ..strokeWidth = 1.6,
    );
    for (var i = 0; i < 5; i++) {
      final y = -14.5 - i * 2.3, x = -18.6 + i * 0.75;
      c.drawLine(
        Offset(x - 1.8, y),
        Offset(x + 1.8, y - 0.8),
        Paint()
          ..color = const Color(0xFFF2C230)
          ..strokeWidth = 1.1,
      );
    }
    // Le garde-boue arrière, le porte-bagages, le feu rouge.
    c.drawArc(
      Rect.fromCircle(center: rear, radius: 12.5),
      math.pi * 1.05,
      math.pi * 0.62,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = blue,
    );
    c.drawLine(const Offset(-20, -27.5), const Offset(-33, -27), chrome);
    c.drawLine(const Offset(-33, -27), const Offset(-31, -21), chrome);
    c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-35.5, -26, 4.5, 3.2), const Radius.circular(1)),
      Paint()..color = const Color(0xFFD6302A),
    );
    // Le moteur et ses ailettes, la chaîne, le pot d'échappement chromé.
    c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-5, -20, 13, 11), const Radius.circular(2.6)),
      Paint()..color = const Color(0xFF6E757C),
    );
    for (var i = 0; i < 4; i++) {
      c.drawLine(
        Offset(-3 + i * 3.0, -19),
        Offset(-3 + i * 3.0, -11),
        Paint()
          ..color = const Color(0xFF4A4F55)
          ..strokeWidth = 1,
      );
    }
    c.drawCircle(const Offset(-1, -12.5), 2.6, Paint()..color = const Color(0xFF8E959C));
    c.drawLine(
      const Offset(-1, -12.5),
      rear + const Offset(0, -2),
      Paint()
        ..color = const Color(0xFF1B1C1F)
        ..strokeWidth = 1.4,
    );
    final pipe = Path()
      ..moveTo(4, -12)
      ..quadraticBezierTo(0, -6, -10, -7)
      ..lineTo(-24, -9);
    c.drawPath(pipe, chrome..strokeWidth = 2.6);
    c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-33, -12, 15, 5.2), const Radius.circular(2.4)),
      Paint()..color = const Color(0xFFD5DADF),
    );
    c.drawRect(const Rect.fromLTWH(-31, -11, 11, 1.2), Paint()..color = const Color(0x66FFFFFF));
    // Le cadre, le cache latéral bleu sous la selle.
    c.drawLine(const Offset(-1, -15), const Offset(14, -31), dark..strokeWidth = 3.2);
    c.drawPath(
      Path()
        ..moveTo(-17, -26)
        ..lineTo(-2, -26)
        ..lineTo(1, -19)
        ..lineTo(-12, -19)
        ..close(),
      Paint()..color = blue,
    );
    c.drawLine(
      const Offset(-14, -23),
      const Offset(-3, -23),
      Paint()
        ..color = const Color(0xAAFFFFFF)
        ..strokeWidth = 0.9,
    );
    // La selle longue, le réservoir bleu avec son filet blanc.
    c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-24, -30.5, 26, 5), const Radius.circular(2.5)),
      Paint()..color = const Color(0xFF17181B),
    );
    final tank = Path()
      ..moveTo(1, -26)
      ..quadraticBezierTo(2, -33, 9, -33)
      ..quadraticBezierTo(15, -33, 16, -28)
      ..lineTo(13, -24)
      ..close();
    c.drawPath(tank, Paint()..color = blue);
    c.drawPath(
      Path()
        ..moveTo(3, -29)
        ..quadraticBezierTo(8, -32, 14, -30),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = const Color(0xDDFFFFFF),
    );
    c.drawOval(const Rect.fromLTWH(5, -32.5, 6, 2), Paint()..color = blueLight);
    // La roue avant, sa fourche chromée, son garde-boue, le phare et le guidon.
    wheel(front);
    c.drawLine(front, const Offset(17.5, -33), dark..strokeWidth = 3);
    c.drawLine(front + const Offset(-0.6, -2), const Offset(18.6, -26), chrome..strokeWidth = 1.6);
    c.drawArc(
      Rect.fromCircle(center: front, radius: 12),
      math.pi * 1.15,
      math.pi * 0.55,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = blue,
    );
    c.drawPath(
      Path()
        ..moveTo(17, -36)
        ..quadraticBezierTo(25, -35, 24.5, -29)
        ..lineTo(19, -28)
        ..close(),
      Paint()..color = blue,
    );
    c.drawOval(const Rect.fromLTWH(21, -34, 4.4, 5), Paint()..color = const Color(0xFFFFF4C2));
    c.drawLine(const Offset(17.5, -34), const Offset(12, -38.5), dark..strokeWidth = 2);
    c.drawLine(
      const Offset(12, -38.5),
      const Offset(10, -38.5),
      Paint()
        ..color = const Color(0xFF111111)
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
    c.drawLine(
      const Offset(17, -35),
      const Offset(19, -41),
      Paint()
        ..color = const Color(0xFF9AA0A6)
        ..strokeWidth = 0.9,
    );
    c.drawCircle(const Offset(19.3, -41.5), 1.3, Paint()..color = const Color(0xFFC9CED3));

    // Les gens : d'abord les passagers (derrière), puis le chauffeur.
    final limb = Paint()
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    void head(Offset at, Color skin, int hat, {bool turned = false}) {
      c.drawCircle(at, 4.4, Paint()..color = skin);
      // Le nez et l'oreille : on voit le profil (ou le visage tourné vers l'avion).
      if (turned) {
        c.drawCircle(at + const Offset(-1.6, -0.6), 0.75, Paint()..color = Colors.white);
        c.drawCircle(at + const Offset(1.2, -0.6), 0.75, Paint()..color = Colors.white);
        c.drawCircle(at + const Offset(-1.6, -0.6), 0.4, Paint()..color = Colors.black);
        c.drawCircle(at + const Offset(1.2, -0.6), 0.4, Paint()..color = Colors.black);
        c.drawOval(
          Rect.fromCenter(center: at + const Offset(-0.2, 2.2), width: 1.8, height: 2.2),
          Paint()..color = const Color(0xFF2A0E0A),
        );
      } else {
        c.drawCircle(at + const Offset(4.3, 0.4), 1.2, Paint()..color = skin);
        c.drawCircle(at + const Offset(2.2, -1), 0.55, Paint()..color = Colors.black);
        c.drawCircle(at + const Offset(-1.2, 0.3), 1.1, Paint()..color = Color.lerp(skin, Colors.black, 0.25)!);
      }
      switch (hat) {
        case 1:
          c.drawArc(
            Rect.fromCircle(center: at + const Offset(0, -0.4), radius: 4.7),
            math.pi,
            math.pi,
            true,
            Paint()..color = const Color(0xFF1B1B1D),
          );
          c.drawLine(
            at + Offset(turned ? -4 : 3, -1.2),
            at + Offset(turned ? -8.5 : 8, -0.8),
            Paint()
              ..color = const Color(0xFF1B1B1D)
              ..strokeWidth = 1.4,
          );
        case 2:
          c.drawArc(
            Rect.fromCircle(center: at + const Offset(-0.5, -0.5), radius: 5),
            math.pi * 0.85,
            math.pi * 1.25,
            true,
            Paint()..color = const Color(0xFF3A2A44),
          );
          c.drawRect(Rect.fromLTWH(at.dx + 0.6, at.dy - 1.6, 4, 1.8), Paint()..color = const Color(0xFF0E0E10));
        case 3:
          c.drawArc(
            Rect.fromCircle(center: at, radius: 4.7),
            math.pi * 1.05,
            math.pi * 0.9,
            true,
            Paint()..color = const Color(0xFF2456A6),
          );
          c.drawLine(
            at + const Offset(3, -2),
            at + const Offset(8, -1.6),
            Paint()
              ..color = const Color(0xFF2456A6)
              ..strokeWidth = 1.3,
          );
        case 4:
          // Le foulard en pagne, noué sur le haut de la tête.
          c.drawArc(
            Rect.fromCircle(center: at + const Offset(0, -0.6), radius: 5.2),
            math.pi * 0.92,
            math.pi * 1.16,
            true,
            Paint()..color = const Color(0xFFF2C230),
          );
          c.drawCircle(at + const Offset(-0.6, -6.1), 2.3, Paint()..color = const Color(0xFFE0532B));
          c.drawCircle(at + const Offset(2, -6.7), 1.7, Paint()..color = const Color(0xFFE0532B));
      }
    }

    void passenger(double x, Color top, Color legs, Color skin, int hat, {bool waves = false}) {
      final hip = Offset(x, -30), shoulder = Offset(x + 1.5, -45), knee = Offset(x + 8, -27);
      // La jambe : la cuisse vers l'avant, le tibia vers le repose-pied.
      c.drawLine(
        hip,
        knee,
        limb
          ..strokeWidth = 4.2
          ..color = legs,
      );
      c.drawLine(knee, Offset(x + 5, -14), limb..strokeWidth = 3.4);
      c.drawLine(
        Offset(x + 4, -13.5),
        Offset(x + 8.5, -13),
        limb
          ..strokeWidth = 2.6
          ..color = const Color(0xFFF1EEE6),
      );
      // Le buste droit, la main sur la taille de celui de devant.
      c.drawLine(
        hip,
        shoulder,
        limb
          ..strokeWidth = 7
          ..color = top,
      );
      if (fans) _chevron(c, Offset(x + 0.8, -39), 2.6);
      if (waves) {
        // Le bras levé, le drapeau au bout.
        final hand = Offset(x - 1 + math.sin(t * 4) * 1.5, -62);
        c.drawLine(shoulder + const Offset(0.5, 1), hand, limb..strokeWidth = 2.6);
        flag(c, hand.translate(0, -12), 10, t * 1.4);
      } else {
        c.drawLine(shoulder + const Offset(0.5, 2), Offset(x + 7, -36), limb..strokeWidth = 2.8);
      }
      head(shoulder + const Offset(1.4, -6.6), skin, hat);
    }

    // La maman : le pagne jusqu'aux chevilles, le ventre rond, une main sur le ventre (ou sur la tête).
    void mother(double x) {
      const pagne = Color(0xFFE0532B), motif = Color(0xFFF2C230);
      final hip = Offset(x, -30), shoulder = Offset(x + 0.5, -45), skin = _skins[3];
      c.drawPath(
        Path()..addPolygon([
          Offset(x - 3, -33),
          Offset(x + 10, -29),
          Offset(x + 8, -13),
          Offset(x + 2, -13),
          Offset(x - 2, -25),
        ], true),
        Paint()..color = pagne,
      );
      for (final p in const [Offset(1, -27), Offset(6, -23), Offset(3.5, -18), Offset(7.5, -28), Offset(5.5, -15)]) {
        c.drawCircle(Offset(x + p.dx, p.dy), 0.9, Paint()..color = motif);
      }
      c.drawLine(
        Offset(x + 4, -13.2),
        Offset(x + 8.5, -12.8),
        limb
          ..strokeWidth = 2.2
          ..color = const Color(0xFF8A5A3B),
      );
      c.drawLine(
        hip,
        shoulder,
        limb
          ..strokeWidth = 7
          ..color = pagne,
      );
      c.drawCircle(Offset(x + 5, -35), 6, Paint()..color = pagne);
      c.drawCircle(Offset(x + 7, -36.5), 1.2, Paint()..color = motif);
      final hand = Offset.lerp(Offset(x + 8, -34), Offset(x + 5, -56), alarm)!;
      c.drawLine(shoulder + const Offset(0.5, 2), hand, limb..strokeWidth = 2.6);
      c.drawCircle(hand, 1.6, Paint()..color = skin);
      head(shoulder + const Offset(1.2, -6.4), skin, 4, turned: alarm > 0.5);
    }

    if (mama) {
      mother(-15);
    } else {
      if (fans) {
        if (riders >= 3) passenger(-19, leopards, const Color(0xFF1B1B1D), _skins[2], 0, waves: true);
        if (riders >= 2) passenger(-11, leopards, const Color(0xFF2456A6), _skins[3], 3, waves: riders == 2);
      } else {
        if (riders >= 3) passenger(-19, const Color(0xFF2456A6), const Color(0xFF2456A6), _skins[2], 3);
        if (riders >= 2) passenger(-11, const Color(0xFF8A5A3B), const Color(0xFF1B1B1D), _skins[3], 2);
      }
    }
    // Le chauffeur : penché sur le guidon, les mains sur les poignées, les pieds sur les repose-pieds.
    final skin = _skins[0];
    const hip = Offset(-2, -30), knee = Offset(9, -28), shoulder = Offset(5, -45);
    c.drawLine(
      hip,
      knee,
      limb
        ..strokeWidth = 4.4
        ..color = const Color(0xFF4A4238),
    );
    c.drawLine(knee, const Offset(4, -14), limb..strokeWidth = 3.6);
    c.drawLine(
      const Offset(3, -13.5),
      const Offset(8.5, -13),
      limb
        ..strokeWidth = 2.8
        ..color = const Color(0xFF111111),
    );
    final shirt = fans ? leopards : const Color(0xFFB3261E);
    c.drawLine(
      hip,
      shoulder,
      limb
        ..strokeWidth = 7.6
        ..color = shirt,
    );
    if (fans) _chevron(c, const Offset(3.8, -39), 2.8);
    c.drawLine(
      const Offset(0, -40),
      const Offset(7, -41),
      limb
        ..strokeWidth = 1.2
        ..color = const Color(0x66000000),
    );
    if (amazed > 0) {
      // Il lève le bras vers l'avion, l'autre main reste sur le guidon.
      final up = Offset.lerp(const Offset(10, -38), const Offset(-4, -60), amazed)!;
      c.drawLine(
        shoulder + const Offset(0, 1),
        up,
        limb
          ..strokeWidth = 2.8
          ..color = shirt,
      );
      c.drawCircle(up, 1.7, Paint()..color = skin);
    }
    c.drawLine(
      shoulder + const Offset(1, 2),
      const Offset(10.5, -38.3),
      limb
        ..strokeWidth = 2.8
        ..color = shirt,
    );
    c.drawCircle(const Offset(11, -38.4), 1.6, Paint()..color = skin);
    head(shoulder + const Offset(2.6, -6.2), skin, 1, turned: amazed > 0.5);
    c.restore();
  }

  // ------------------------------------------------------- roulage et robot

  /// Un policier de roulage, d'après la photo de leur tenue : pantalon et chemise bleu nuit, gilet orange
  /// à deux bandes grises, brassard rouge, casque bleu ciel, rangers noires. Debout au bord du trottoir,
  /// un bras tendu, l'autre fait passer les voitures. [amazed] : il voit l'avion et met les mains sur la tête.
  static void roulage(Canvas c, Offset feet, double k, double t, {double amazed = 0}) {
    c.save();
    c.translate(feet.dx, feet.dy);
    c.scale(k);
    // Surpris, il recule un peu.
    c.rotate(-0.08 * amazed);
    const navy = Color(0xFF1F2A44), orange = Color(0xFFFF7A1A), band = Color(0xFFD5D9DE), skin = Color(0xFF5A3A26);
    c.drawOval(const Rect.fromLTRB(-12, -2, 12, 2.5), Paint()..color = const Color(0x44000000));
    final limb = Paint()
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    // Les jambes et les rangers.
    for (final x in const [-4.0, 4.0]) {
      c.drawLine(
        Offset(x, -36),
        Offset(x * 1.2, -4),
        limb
          ..strokeWidth = 6.4
          ..color = navy,
      );
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x * 1.2 - 4, -5, 8.5, 5), const Radius.circular(1.6)),
        Paint()..color = const Color(0xFF0E0F12),
      );
    }
    // Les bras : derrière le gilet quand ils montent sur la tête.
    final head = const Offset(0, -71);
    void arms() {
      for (final side in const [-1.0, 1.0]) {
        final shoulder = Offset(side * 10, -61);
        // Au repos : le bras droit tendu vers la route, le gauche fait signe de passer.
        final wave = math.sin(t * 4.2) * 0.5;
        final rest = side > 0 ? Offset(side * 27, -61) : Offset(-20 - 4 * wave, -50 - 12 * wave);
        final elbow = Offset.lerp(Offset.lerp(shoulder, rest, 0.5)!, Offset(side * 15, -76), amazed)!;
        final hand = Offset.lerp(rest, head + Offset(side * 5, -5), amazed)!;
        c.drawLine(
          shoulder,
          elbow,
          limb
            ..strokeWidth = 5
            ..color = navy,
        );
        c.drawLine(elbow, hand, limb);
        // Le brassard rouge, sur le bras gauche.
        if (side < 0) {
          final mid = Offset.lerp(shoulder, elbow, 0.55)!;
          c.drawLine(
            mid,
            Offset.lerp(shoulder, elbow, 0.85)!,
            limb
              ..strokeWidth = 5.6
              ..color = const Color(0xFFD6302A),
          );
          c.drawCircle(mid, 0.9, Paint()..color = Colors.white);
        }
        c.drawCircle(hand, 2.4, Paint()..color = skin);
      }
    }

    if (amazed > 0.5) arms();
    // Le buste : la chemise, puis le gilet orange et ses bandes grises.
    c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(-11, -64, 11, -34), const Radius.circular(4)),
      Paint()..color = navy,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(-10, -63, 10, -35), const Radius.circular(3)),
      Paint()..color = orange,
    );
    c.drawPath(
      Path()..addPolygon(const [Offset(-3, -63), Offset(3, -63), Offset(0, -56)], true),
      Paint()..color = navy,
    );
    for (final y in const [-52.0, -43.0]) {
      c.drawRect(Rect.fromLTRB(-10, y, 10, y + 3), Paint()..color = band);
    }
    c.drawLine(
      const Offset(-6, -63),
      const Offset(-6, -52),
      Paint()
        ..color = band
        ..strokeWidth = 2,
    );
    c.drawLine(
      const Offset(6, -63),
      const Offset(6, -52),
      Paint()
        ..color = band
        ..strokeWidth = 2,
    );
    if (amazed <= 0.5) arms();
    // La tête et le casque bleu ciel.
    c.drawRect(const Rect.fromLTRB(-2.5, -67, 2.5, -62), Paint()..color = skin);
    c.drawCircle(head, 6.4, Paint()..color = skin);
    for (final x in const [-2.3, 2.3]) {
      c.drawCircle(head + Offset(x, -0.5), 1.1, Paint()..color = Colors.white);
      c.drawCircle(head + Offset(x, -0.3), 0.55, Paint()..color = Colors.black);
    }
    c.drawOval(
      Rect.fromCenter(center: head + const Offset(0, 3.4), width: 3 + 1.4 * amazed, height: 1.2 + 2.8 * amazed),
      Paint()..color = const Color(0xFF2A0E0A),
    );
    c.drawArc(
      Rect.fromCircle(center: head + const Offset(0, -1.4), radius: 7.4),
      math.pi,
      math.pi,
      true,
      Paint()..color = const Color(0xFF8EC3E8),
    );
    c.drawRect(const Rect.fromLTRB(-7.4, -73.4, 7.4, -71.6), Paint()..color = const Color(0xFF5C8FBF));
    c.drawLine(
      const Offset(0, -79.6),
      const Offset(0, -73.4),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 1.8,
    );
    c.restore();
  }

  /// Le robot roulage de Kinshasa, d'après la photo : un grand robot de métal debout au milieu du carrefour,
  /// le panneau solaire au-dessus de la tête, un feu sur la poitrine et au bout des bras. Il ne parle pas :
  /// il lève un bras, puis l'autre, pour laisser passer une file après l'autre, et sa tête balaie la route.
  static void robot(Canvas c, Offset base, double k, double t, {double mist = 0}) {
    Color tone(Color col) => Color.lerp(col, _haze, mist)!;
    final steel = tone(const Color(0xFFB7BEC6)),
        dark = tone(const Color(0xFF6F7780)),
        light = tone(const Color(0xFFE6EAEE)),
        black = tone(const Color(0xFF1E2328));
    const red = Color(0xFFFF3B30), green = Color(0xFF34E07A);
    c.save();
    c.translate(base.dx, base.dy);
    c.scale(k);
    Paint metal(Rect r) =>
        Paint()
          ..shader = LinearGradient(colors: [dark, light, steel, dark], stops: const [0, 0.3, 0.6, 1]).createShader(r);

    // Un bras levé, l'autre tendu : ils changent toutes les quatre secondes, en douceur.
    final left = _ease(0.5 + 1.6 * math.sin(t * math.pi / 4)), right = 1 - left;

    // Le mât et le panneau solaire, derrière lui.
    c.drawLine(
      const Offset(3, -150),
      const Offset(3, -214),
      Paint()
        ..color = dark
        ..strokeWidth = 3,
    );
    final panel = Path()
      ..addPolygon(const [Offset(-32, -222), Offset(34, -227), Offset(38, -215), Offset(-28, -210)], true);
    c.drawPath(panel, Paint()..color = tone(const Color(0xFF26456E)));
    for (var i = 1; i < 4; i++) {
      c.drawLine(
        Offset(-32 + i * 16.5 + i * 1.0, -222 - i * 1.3),
        Offset(-28 + i * 16.5 + i * 1.0, -210 - i * 1.3),
        Paint()
          ..color = tone(const Color(0xFF8FB4D8))
          ..strokeWidth = 0.8,
      );
    }
    c.drawPath(
      panel,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = steel,
    );
    // Le socle et la longue jambe-colonne.
    c.drawRect(const Rect.fromLTRB(-22, -10, 22, 0), Paint()..color = dark);
    const leg = Rect.fromLTRB(-15, -102, 15, -10);
    c.drawRect(leg, metal(leg));
    c.drawLine(
      const Offset(0, -100),
      const Offset(0, -12),
      Paint()
        ..color = dark
        ..strokeWidth = 1,
    );
    for (final y in const [-80.0, -46.0]) {
      c.drawRect(
        Rect.fromLTRB(-11, y, 11, y + 22),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = dark,
      );
    }
    // Les bras, avec un feu au bout : rouge levé (on attend), vert tendu (on passe).
    for (final (side, up) in [(-1.0, left), (1.0, right)]) {
      final shoulder = Offset(side * 25, -144);
      final a = up * math.pi * 0.45;
      final hand = shoulder + Offset(side * math.cos(a), -math.sin(a)) * 50;
      c.drawLine(
        shoulder,
        hand,
        Paint()
          ..color = steel
          ..strokeWidth = 10
          ..strokeCap = StrokeCap.round,
      );
      c.drawLine(
        shoulder + const Offset(0, -2.5),
        hand + const Offset(0, -2.5),
        Paint()
          ..color = light
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );
      c.drawCircle(hand, 7, Paint()..color = black);
      c.drawCircle(hand, 4.6, Paint()..color = up > 0.5 ? red : green);
      c.drawCircle(shoulder, 8, Paint()..color = steel);
    }
    // Le torse et ses feux.
    const chest = Rect.fromLTRB(-24, -152, 24, -100);
    c.drawRRect(RRect.fromRectAndRadius(chest, const Radius.circular(5)), metal(chest));
    c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(-13, -144, 13, -110), const Radius.circular(3)),
      Paint()..color = black,
    );
    final stop = left > 0.5;
    c.drawCircle(const Offset(0, -135), 6, Paint()..color = stop ? red : red.withValues(alpha: 0.18));
    c.drawCircle(const Offset(0, -119), 6, Paint()..color = stop ? green.withValues(alpha: 0.18) : green);
    // Le cou, la tête et sa visière où un œil rouge balaie la route.
    c.drawRect(const Rect.fromLTRB(-5, -160, 5, -151), Paint()..color = dark);
    const skull = Rect.fromLTRB(-16, -184, 16, -158);
    c.drawRRect(RRect.fromRectAndRadius(skull, const Radius.circular(5)), metal(skull));
    c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(-12, -177, 12, -167), const Radius.circular(2)),
      Paint()..color = black,
    );
    c.drawCircle(Offset(math.sin(t * 1.3) * 8, -172), 2.8, Paint()..color = red);
    c.restore();
  }

  /// Le rond-point vu de côté : un îlot rond bordé de rouge et blanc, son gazon, et le robot debout dessus.
  static void roundabout(Canvas c, Offset center, double u, double t) {
    final island = Rect.fromCenter(center: center, width: 300 * u, height: 26 * u);
    c.drawOval(island.translate(0, 4 * u), Paint()..color = const Color(0x55000000));
    c.drawOval(island, Paint()..color = const Color(0xFFF2EFE8));
    for (var i = 0; i < 16; i += 2) {
      c.drawArc(
        island,
        i * math.pi / 8,
        math.pi / 8,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5 * u
          ..color = const Color(0xFFD23B2E),
      );
    }
    c.drawOval(island.deflate(4 * u).translate(0, -3 * u), Paint()..color = const Color(0xFF5E9A45));
    for (var i = 0; i < 9; i++) {
      c.drawCircle(
        center + Offset((i - 4) * 28 * u, -4 * u + (i.isEven ? 2 : -1) * u),
        2.2 * u,
        Paint()..color = i % 3 == 0 ? const Color(0xFFF2C230) : const Color(0xFFE85A8A),
      );
    }
    robot(c, center, u * 0.74, t);
  }

  // ------------------------------------------------------------ le pare-brise

  /// Le nez de l'avion vu de tout près : derrière le pare-brise, le commandant, son casque et son micro,
  /// et le copilote à côté. [talk] ouvre la bouche du commandant quand il parle, [copilotTalk] celle du copilote.
  /// [party] : un jour de fête (le Mondial), pas d'alarme ; ils sourient et un fanion pend au plafond.
  static void cockpit(
    Canvas c,
    Size s,
    double t,
    double fade, {
    required Color skin,
    required Color band,
    double talk = 0,
    double copilotTalk = 0,
    bool party = false,
  }) {
    if (fade <= 0) return;
    final layered = fade < 1;
    if (layered) c.saveLayer(Offset.zero & s, Paint()..color = Color.fromRGBO(255, 255, 255, fade.clamp(0.0, 1.0)));
    c.save();
    // Un dessin de 1000 × 460 qui couvre l'écran ; on arrive en avançant vers la vitre.
    final k = math.max(s.width / 1000, s.height / 460) * (1.18 - 0.18 * _ease(fade));
    c.translate(s.width / 2, s.height / 2);
    c.scale(k);
    // L'avion est secoué.
    c.translate(-500 + math.sin(t * 23) * 1.6, -230 + math.sin(t * 31 + 1) * 1.8);
    // Les vitres prennent presque tout l'écran ; le haut reste libre pour la bulle de la réplique.
    c.translate(500, 205 + 34);
    c.scale(1.22);
    c.translate(-500, -205);

    // La peau du nez : claire en haut, à l'ombre en bas, la bande de la compagnie sous les vitres.
    const full = Rect.fromLTRB(-200, -200, 1200, 700);
    c.drawRect(
      full,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(skin, Colors.white, 0.35)!, skin, Color.lerp(skin, const Color(0xFF3A4654), 0.4)!],
          stops: const [0.2, 0.55, 0.95],
        ).createShader(const Rect.fromLTRB(0, 0, 1000, 460)),
    );
    c.drawPath(
      Path()
        ..moveTo(-200, 372)
        ..quadraticBezierTo(500, 330, 1200, 372)
        ..lineTo(1200, 412)
        ..quadraticBezierTo(500, 372, -200, 412)
        ..close(),
      Paint()..color = band,
    );
    // Les lignes de tôle et les rivets.
    final seam = Paint()
      ..color = const Color(0x33203040)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    c.drawPath(
      Path()
        ..moveTo(-200, 62)
        ..quadraticBezierTo(500, 22, 1200, 62),
      seam,
    );
    c.drawLine(const Offset(500, -200), const Offset(500, 78), seam);
    for (var i = 0; i < 40; i++) {
      final x = 20.0 + i * 25, y = 70 - 40 * math.sin(x / 1000 * math.pi);
      c.drawCircle(Offset(x, y), 1.6, Paint()..color = const Color(0x44203040));
    }

    // Les quatre vitres du pare-brise.
    final panes = [
      Path()..addPolygon(const [Offset(96, 150), Offset(226, 112), Offset(196, 312), Offset(44, 296)], true),
      Path()..addPolygon(const [Offset(250, 106), Offset(490, 92), Offset(490, 318), Offset(218, 314)], true),
      Path()..addPolygon(const [Offset(510, 92), Offset(750, 106), Offset(782, 314), Offset(510, 318)], true),
      Path()..addPolygon(const [Offset(774, 112), Offset(904, 150), Offset(956, 296), Offset(804, 312)], true),
    ];
    final glassArea = Path();
    for (final p in panes) {
      glassArea.addPath(p, Offset.zero);
    }
    // Le cadre sombre autour des vitres.
    c.drawPath(
      glassArea,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 30
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFF23272E),
    );
    c.save();
    c.clipPath(glassArea);
    // Dedans : la pénombre du poste, le panneau du plafond et ses voyants.
    c.drawRect(
      const Rect.fromLTRB(0, 60, 1000, 340),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0C1420), Color(0xFF1B2A3E), Color(0xFF22344A)],
        ).createShader(const Rect.fromLTRB(0, 60, 1000, 340)),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(400, 84, 600, 132), const Radius.circular(8)),
      Paint()..color = const Color(0xFF2A3442),
    );
    for (var i = 0; i < 18; i++) {
      final on = math.sin(t * (2 + i % 4) + i) > -0.2;
      c.drawCircle(
        Offset(414.0 + (i % 9) * 21.5, 98.0 + (i ~/ 9) * 19),
        3.2,
        Paint()
          ..color =
              (i % 5 == 0 ? const Color(0xFFFF5A4A) : (i.isEven ? const Color(0xFFFFC857) : const Color(0xFF6FE08A)))
                  .withValues(alpha: on ? 0.95 : 0.25),
      );
    }
    // L'alarme : la lumière rouge bat dans le poste.
    final alarm = party ? 0.0 : 0.5 + 0.5 * math.sin(t * 7);
    c.drawRect(const Rect.fromLTRB(0, 60, 1000, 340), Paint()..color = Color.fromRGBO(255, 60, 40, 0.1 * alarm));

    _pilot(c, const Offset(362, 240), 1.0, t, captain: false, talk: copilotTalk, happy: party);
    _pilot(c, const Offset(640, 238), 1.2, t, captain: true, talk: talk, happy: party);
    // Les drapeaux du Mondial, accrochés au panneau du plafond, un de chaque côté du montant.
    if (party) {
      flag(c, const Offset(430, 136), 22, t * 0.7);
      flag(c, const Offset(528, 136), 22, t * 0.8 + 1);
    }

    // La casquette du tableau de bord, en bas des vitres, avec ses cadrans.
    c.drawPath(
      Path()
        ..moveTo(0, 300)
        ..quadraticBezierTo(500, 268, 1000, 300)
        ..lineTo(1000, 360)
        ..lineTo(0, 360)
        ..close(),
      Paint()..color = const Color(0xFF10151C),
    );
    for (var i = 0; i < 9; i++) {
      c.drawCircle(
        Offset(260.0 + i * 60, 299 - 12 * math.sin((260 + i * 60) / 1000 * math.pi)),
        3,
        Paint()
          ..color = (i == 4 ? const Color(0xFFFF5A4A) : const Color(0xFF6FE08A)).withValues(
            alpha: i == 4 ? alarm : 0.7,
          ),
      );
    }
    // Les reflets du ciel sur la vitre.
    c.drawRect(const Rect.fromLTRB(0, 60, 1000, 340), Paint()..color = const Color(0x1A9CCBFF));
    for (final (x, wdt) in const [(140.0, 34.0), (330.0, 60.0), (410.0, 18.0), (700.0, 48.0), (860.0, 26.0)]) {
      c.drawPath(
        Path()..addPolygon([
          Offset(x + 70, 60),
          Offset(x + 70 + wdt, 60),
          Offset(x - 50 + wdt, 340),
          Offset(x - 50, 340),
        ], true),
        Paint()..color = const Color(0x16FFFFFF),
      );
    }
    c.restore();
    // Les montants entre les vitres et les essuie-glaces.
    final frame = Paint()
      ..color = const Color(0xFF2E333B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeJoin = StrokeJoin.round;
    for (final p in panes) {
      c.drawPath(p, frame);
    }
    final wiper = Paint()
      ..color = const Color(0xFF14171B)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    c.drawLine(const Offset(300, 322), const Offset(452, 296), wiper);
    c.drawLine(const Offset(700, 322), const Offset(548, 296), wiper);
    c.restore();
    if (layered) c.restore();
  }

  /// Un pilote derrière la vitre : la casquette, le casque sur les oreilles, le micro devant la bouche,
  /// la chemise blanche et les galons. Le commandant fronce les sourcils ; le copilote ouvre de grands yeux.
  static void _pilot(
    Canvas c,
    Offset at,
    double k,
    double t, {
    required bool captain,
    required double talk,
    bool happy = false,
  }) {
    c.save();
    c.translate(at.dx, at.dy + math.sin(t * 9 + (captain ? 0 : 2)) * 1.5);
    c.scale(k);
    const face = Color(0xFF7A4B2A), shade = Color(0xFF5E381E), light = Color(0xFF94603A);
    // Le dossier du siège.
    c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(-58, -40, 58, 130), const Radius.circular(22)),
      Paint()..color = const Color(0xFF26364A),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(-34, -64, 34, -18), const Radius.circular(14)),
      Paint()..color = const Color(0xFF2E4058),
    );
    // Les épaules : la chemise blanche, la cravate, les galons dorés.
    c.drawPath(
      Path()
        ..moveTo(-82, 130)
        ..quadraticBezierTo(-78, 52, -30, 44)
        ..lineTo(30, 44)
        ..quadraticBezierTo(78, 52, 82, 130)
        ..close(),
      Paint()..color = const Color(0xFFF4F4F0),
    );
    c.drawPath(
      Path()
        ..addPolygon(const [Offset(-7, 46), Offset(7, 46), Offset(10, 110), Offset(0, 122), Offset(-10, 110)], true),
      Paint()..color = const Color(0xFF16233A),
    );
    c.drawPath(
      Path()..addPolygon(const [Offset(-30, 44), Offset(-7, 46), Offset(-16, 70)], true),
      Paint()..color = const Color(0xFFDADAD4),
    );
    c.drawPath(
      Path()..addPolygon(const [Offset(30, 44), Offset(7, 46), Offset(16, 70)], true),
      Paint()..color = const Color(0xFFDADAD4),
    );
    for (final side in const [-1.0, 1.0]) {
      c.save();
      c.translate(side * 56, 58);
      c.rotate(side * 0.2);
      c.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTRB(-17, -8, 17, 8), const Radius.circular(3)),
        Paint()..color = const Color(0xFF16233A),
      );
      for (var i = 0; i < (captain ? 4 : 3); i++) {
        c.drawRect(Rect.fromLTWH(-13.0 + i * 7, -6, 3.6, 12), Paint()..color = const Color(0xFFF2C230));
      }
      c.restore();
    }
    // Le cou, puis le visage.
    c.drawRect(const Rect.fromLTRB(-14, 22, 14, 50), Paint()..color = shade);
    c.drawOval(const Rect.fromLTRB(-37, -42, 37, 40), Paint()..color = face);
    c.drawOval(const Rect.fromLTRB(-37, -10, -20, 30), Paint()..color = shade.withValues(alpha: 0.5));
    c.drawOval(const Rect.fromLTRB(-10, -8, 22, 12), Paint()..color = light.withValues(alpha: 0.35));
    // Les yeux et les sourcils.
    final wide = captain || happy ? 1.0 : 1.35;
    for (final side in const [-1.0, 1.0]) {
      final eye = Offset(side * 14, -6);
      c.drawOval(Rect.fromCenter(center: eye, width: 15, height: 9.5 * wide), Paint()..color = const Color(0xFFF7F4EC));
      c.drawCircle(eye.translate(captain ? 1.5 : -1, captain ? 1 : 0.5), 3.9, Paint()..color = const Color(0xFF1B120C));
      c.drawCircle(eye.translate(captain ? 2.4 : 0, -0.6), 1.1, Paint()..color = Colors.white);
      final brow = Paint()
        ..color = const Color(0xFF120B07)
        ..strokeWidth = 4.4
        ..strokeCap = StrokeCap.round;
      if (happy) {
        // Content : les sourcils en arc, bien haut.
        c.drawArc(
          Rect.fromCenter(center: eye.translate(0, -11), width: 18, height: 8),
          math.pi * 1.1,
          math.pi * 0.8,
          false,
          brow..style = PaintingStyle.stroke,
        );
      } else {
        captain
            // En colère : les sourcils plongent vers le nez.
            ? c.drawLine(eye + Offset(side * 10, -13), eye + Offset(-side * 7, -8), brow)
            // Effrayé : ils montent.
            : c.drawLine(eye + Offset(side * 9, -13), eye + Offset(-side * 7, -17), brow);
      }
    }
    c.drawPath(
      Path()
        ..moveTo(-3, -2)
        ..quadraticBezierTo(-8, 12, 0, 14)
        ..quadraticBezierTo(8, 12, 4, 6),
      Paint()
        ..color = shade
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
    // La bouche : elle s'ouvre quand il parle (ou reste ronde de peur).
    final open = captain || happy ? talk : 0.55 + 0.15 * math.sin(t * 3);
    final mouth = Rect.fromCenter(
      center: const Offset(0, 25),
      width: captain || happy ? 24 : 15,
      height: 3 + 13 * open,
    );
    if (happy && open < 0.2) {
      // Le sourire, quand il ne parle pas.
      c.drawArc(
        Rect.fromCenter(center: const Offset(0, 18), width: 26, height: 16),
        0.15 * math.pi,
        0.7 * math.pi,
        false,
        Paint()
          ..color = const Color(0xFF2A0E0A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round,
      );
    } else {
      c.drawOval(mouth, Paint()..color = const Color(0xFF2A0E0A));
    }
    if (open > 0.25) {
      c.drawRect(
        Rect.fromLTRB(mouth.left + 4, mouth.top + 1, mouth.right - 4, mouth.top + 4),
        Paint()..color = const Color(0xFFF7F4EC),
      );
    }
    // Une goutte de sueur (pas un jour de fête).
    final drop = happy ? 1.0 : (t * 0.5 + (captain ? 0 : 0.5)) % 1.0;
    c.drawOval(
      Rect.fromCenter(center: Offset(captain ? 30 : -30, -18 + drop * 34), width: 5, height: 8),
      Paint()..color = Color.fromRGBO(190, 225, 255, 0.85 * (1 - drop)),
    );

    // La casquette : la coiffe bleu nuit, l'insigne doré, la visière.
    c.drawPath(
      Path()
        ..moveTo(-42, -32)
        ..quadraticBezierTo(-46, -72, 0, -74)
        ..quadraticBezierTo(46, -72, 42, -32)
        ..close(),
      Paint()..color = const Color(0xFF16233A),
    );
    c.drawRect(const Rect.fromLTRB(-40, -40, 40, -31), Paint()..color = const Color(0xFF0C1524));
    c.drawPath(
      Path()
        ..moveTo(-40, -32)
        ..quadraticBezierTo(0, -16, 40, -32)
        ..quadraticBezierTo(0, -26, -40, -32)
        ..close(),
      Paint()..color = const Color(0xFF05080E),
    );
    c.drawOval(const Rect.fromLTRB(-9, -62, 9, -44), Paint()..color = const Color(0xFFF2C230));
    c.drawPath(
      Path()..addPolygon(const [Offset(-17, -52), Offset(-8, -56), Offset(-8, -49)], true),
      Paint()..color = const Color(0xFFF2C230),
    );
    c.drawPath(
      Path()..addPolygon(const [Offset(17, -52), Offset(8, -56), Offset(8, -49)], true),
      Paint()..color = const Color(0xFFF2C230),
    );
    // Le casque : l'arceau par-dessus la casquette, les deux coques, le bras du micro.
    c.drawArc(
      const Rect.fromLTRB(-45, -84, 45, 6),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = const Color(0xFF0A0C10)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7,
    );
    for (final side in const [-1.0, 1.0]) {
      final cup = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(side * 43, -2), width: 21, height: 36),
        const Radius.circular(9),
      );
      c.drawRRect(cup, Paint()..color = const Color(0xFF15181D));
      c.drawRRect(cup.deflate(4), Paint()..color = const Color(0xFF3A4048));
      c.drawCircle(Offset(side * 43, -2), 3, Paint()..color = const Color(0xFF6FE08A));
    }
    c.drawPath(
      Path()
        ..moveTo(-43, 12)
        ..quadraticBezierTo(-40, 36, -15, 31),
      Paint()
        ..color = const Color(0xFF0A0C10)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.6
        ..strokeCap = StrokeCap.round,
    );
    c.drawOval(const Rect.fromLTRB(-21, 25, -8, 37), Paint()..color = const Color(0xFF15181D));
    // Les mains crispées sur le manche.
    c.drawPath(
      Path()
        ..moveTo(-44, 120)
        ..lineTo(-44, 98)
        ..lineTo(-30, 98)
        ..lineTo(-30, 112)
        ..lineTo(30, 112)
        ..lineTo(30, 98)
        ..lineTo(44, 98)
        ..lineTo(44, 120)
        ..close(),
      Paint()..color = const Color(0xFF0B0E12),
    );
    for (final side in const [-1.0, 1.0]) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(side * 37, 96), width: 21, height: 17),
          const Radius.circular(7),
        ),
        Paint()..color = face,
      );
      for (var i = 0; i < 3; i++) {
        c.drawLine(
          Offset(side * 37 - 6 + i * 6, 89),
          Offset(side * 37 - 6 + i * 6, 97),
          Paint()
            ..color = shade
            ..strokeWidth = 1.4,
        );
      }
    }
    c.restore();
  }
}
