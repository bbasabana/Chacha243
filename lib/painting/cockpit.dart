import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'earth.dart';

/// Ce que montre le poste de pilotage : l'avion, le vol, et le sol en dessous.
class CockpitData {
  const CockpitData({
    required this.glass,
    required this.night,
    required this.engines,
    required this.ias,
    required this.mach,
    required this.altFt,
    required this.heading,
    required this.gs,
    required this.toCode,
    required this.at,
    required this.dest,
    required this.airports,
    required this.utcMinutes,
    required this.fuelT,
    this.fourStripes = true,
    this.airbus = false,
  });

  /// Des écrans (avions récents) ou des cadrans ronds (avions anciens).
  final bool glass, night;
  final int engines;

  /// Vitesse indiquée (nœuds), Mach, altitude (pieds), cap (radians, 0 = nord), vitesse sol (nœuds).
  final double ias, mach, altFt, heading, gs;
  final String toCode;

  /// La position de l'avion et celle de la destination (longitude, latitude).
  final Offset at, dest;

  /// Les aéroports autour, pour l'écran de navigation : code, position.
  final List<(String, Offset)> airports;

  /// L'heure d'arrivée (minutes depuis minuit, heure universelle) et le carburant (tonnes).
  final int utcMinutes;
  final double fuelT;
  final bool fourStripes;

  /// Un Airbus (A320) : son panneau de pilote automatique et ses modes portent d'autres noms.
  final bool airbus;
}

/// Le poste de pilotage vu de derrière les deux pilotes : le pare-brise, le sol satellite,
/// l'auvent et son panneau de pilote automatique, les écrans (ou les cadrans), le pupitre central.
class CockpitPainter extends CustomPainter {
  CockpitPainter(this.d, this.t, {this.pitch = 0});
  final CockpitData d;
  final double t;

  /// Le tangage de l'avion que le joueur pilote (négatif = nez levé) : l'horizon descend quand on monte.
  final double pitch;

  // L'intérieur ne bouge pas : on le dessine une fois, puis on le repose à chaque image.
  static ui.Picture? _inside;
  static Object? _insideKey;

  /// Ce qu'on voit devant l'avion, sans l'intérieur : la 3D pose le vrai poste de pilotage par-dessus.
  void dehors(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(w / 2, h * 0.275);
    canvas.rotate(pitch * 0.12);
    canvas.translate(-w / 2, -h * 0.275 - pitch * h * 0.42);
    _outside(canvas, size);
    canvas.restore();
  }

  /// Le tableau de bord seul, avec ses écrans ou ses cadrans, pour le poser sur la planche en 3D.
  static void tableau(Canvas c, CockpitData d, Size s, double haut) {
    c.translate(0, -haut * s.height);
    _Inside(d, s)._mainPanel(c);
  }

  /// Le panneau du pilote automatique, sous l'auvent.
  static void auvent(Canvas c, CockpitData d, Size s) {
    c.translate(-s.width * 0.305, -s.height * 0.44);
    c.scale(1);
    _Inside(d, s)._glareshield(c);
  }

  /// Le panneau du plafond : des rangées d'interrupteurs et de voyants.
  static void plafond(Canvas c, bool nuit) {
    c.drawRect(const Rect.fromLTWH(0, 0, 240, 150), Paint()..color = nuit ? const Color(0xFF0E1115) : const Color(0xFF474D54));
    final r = math.Random(9);
    for (var col = 0; col < 6; col++) {
      for (var bloc = 0; bloc < 3; bloc++) {
        final b = Rect.fromLTWH(4 + col * 39.4, 4 + bloc * 49.0, 36, 45);
        c.drawRect(b, Paint()..color = nuit ? const Color(0xFF14181D) : const Color(0xFF535A62));
        c.drawRect(b, Paint()..style = PaintingStyle.stroke..color = const Color(0x55000000));
        for (var i = 0; i < 9; i++) {
          final o = Offset(b.left + 7 + i % 3 * 11, b.top + 11 + i ~/ 3 * 13);
          c.drawRect(Rect.fromCenter(center: o.translate(0, -5), width: 7, height: 1), Paint()..color = const Color(0xAAFFFFFF));
          if (r.nextDouble() < 0.4) {
            c.drawRect(Rect.fromCenter(center: o, width: 7, height: 5), Paint()..color = const Color(0xFF1B1E22));
            if (r.nextDouble() < 0.5) c.drawRect(Rect.fromCenter(center: o, width: 5, height: 1.4), Paint()..color = r.nextBool() ? const Color(0xFF7BE07A) : const Color(0xFFFFB03A));
          } else {
            c.drawCircle(o, 2.8, Paint()..color = const Color(0xFF22262B));
            c.drawLine(o, o.translate(0, -3.4), Paint()..strokeWidth = 1.5..color = const Color(0xFFD5D8DC));
          }
        }
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.save();
    // Le léger balancement de l'avion en croisière ; l'image est un peu agrandie pour ne pas montrer les bords.
    canvas.translate(w / 2, h / 2);
    canvas.scale(1.025);
    canvas.translate(-w / 2 + math.sin(t * 0.7) * w * 0.002, -h / 2 + math.sin(t * 1.13) * h * 0.003);
    // Dehors, l'horizon suit les commandes du joueur : il descend quand l'avion monte, et penche un peu.
    canvas.save();
    canvas.translate(w / 2, h * 0.275);
    canvas.rotate(pitch * 0.12);
    canvas.translate(-w / 2, -h * 0.275 - pitch * h * 0.42);
    _outside(canvas, size);
    canvas.restore();
    final key = Object.hash(size, identityHashCode(d));
    if (_insideKey != key || _inside == null) {
      final rec = ui.PictureRecorder();
      _Inside(d, size).paint(Canvas(rec));
      _inside?.dispose();
      _inside = rec.endRecording();
      _insideKey = key;
    }
    canvas.drawPicture(_inside!);
    canvas.restore();
  }

  void _outside(Canvas c, Size size) {
    final w = size.width, h = size.height;
    final night = d.night;
    final horizon = h * 0.275, focal = w * 0.95;
    final sky = Rect.fromLTRB(-w * 0.1, -h * 0.4, w * 1.1, horizon + 2);
    c.drawRect(
      sky,
      Paint()
        ..shader = ui.Gradient.linear(
          sky.topLeft,
          sky.bottomLeft,
          night
              ? const [Color(0xFF02040A), Color(0xFF07112A), Color(0xFF1A2B4E)]
              : const [Color(0xFF2C68BD), Color(0xFF79AEE6), Color(0xFFD9E7F3)],
          const [0, 0.72, 1],
        ),
    );
    if (night) {
      final rng = math.Random(7);
      for (var i = 0; i < 70; i++) {
        final p = Offset(rng.nextDouble() * w, rng.nextDouble() * horizon * 0.9);
        final a = 0.18 + rng.nextDouble() * 0.45 + 0.08 * math.sin(t * 2 + i);
        c.drawCircle(p, 0.45 + rng.nextDouble() * 0.6, Paint()..color = Color.fromRGBO(220, 230, 255, a.clamp(0, 1)));
      }
      final moon = Offset(w * 0.73, h * 0.13);
      c.drawCircle(moon, h * 0.09, Paint()..shader = ui.Gradient.radial(moon, h * 0.09, const [Color(0x33AFC4F0), Color(0x00AFC4F0)]));
      c.drawCircle(moon, h * 0.016, Paint()..color = const Color(0xFFEDEBE2));
    }
    // Le sol : l'image satellite de la NASA, posée en perspective.
    final ground = Rect.fromLTRB(-w * 0.1, horizon, w * 1.1, h * 0.6);
    c.drawRect(Rect.fromLTRB(ground.left, ground.top, ground.right, h), Paint()..color = night ? const Color(0xFF05070B) : const Color(0xFF51623F));
    final img = night ? Earth.night : Earth.day;
    final altKm = d.altFt * 0.0003048;
    if (img != null) {
      final moved = d.gs * 1.852 / 3600 * t;
      final at = Earth.move(d.at, math.sin(d.heading) * moved, math.cos(d.heading) * moved);
      c.save();
      c.clipRect(ground);
      Earth.paintGround(c, img, at: at, heading: d.heading, altKm: altKm, centerX: w / 2, horizon: horizon, focal: focal, width: w, bottom: h * 0.6);
      c.restore();
    }
    if (night) _cityLights(c, size, horizon, focal, altKm, ground);
    if (!night) _clouds(c, size, horizon, focal, altKm);
    // La brume de l'horizon.
    final haze = Rect.fromLTRB(-20, horizon - h * 0.03, w + 20, horizon + h * 0.16);
    c.drawRect(
      haze,
      Paint()
        ..shader = ui.Gradient.linear(
          haze.topLeft,
          haze.bottomLeft,
          night
              ? const [Color(0x00182748), Color(0xAA1C2C4E), Color(0x00101A30)]
              : const [Color(0x00E4EEF6), Color(0xEEDCE8F2), Color(0x00C7D9EA)],
          const [0, 0.22, 1],
        ),
    );
  }

  // Les lumières devant l'avion, calculées une fois par vol : distance vers l'avant, écart à droite (km), éclat.
  static Float32List? _lights;
  static Object? _lightsKey;

  Float32List _localLights() {
    final key = identityHashCode(d);
    if (_lightsKey == key && _lights != null) return _lights!;
    final out = <double>[];
    final data = Earth.lights;
    if (data != null) {
      final fx = math.sin(d.heading), fy = math.cos(d.heading);
      final rx = math.cos(d.heading), ry = -math.sin(d.heading);
      final kx = 111.32 * math.cos(d.at.dy * math.pi / 180), ky = 110.57;
      const degX = (Earth.lon1 - Earth.lon0) / Earth.lightsW, degY = (Earth.lat1 - Earth.lat0) / Earth.lightsH;
      final rng = math.Random(5);
      for (var i = 0; i + 5 <= data.lengthInBytes; i += 5) {
        final x = data.getUint16(i, Endian.little), y = data.getUint16(i + 2, Endian.little), v = data.getUint8(i + 4);
        final lon = Earth.lon0 + x * degX, lat = Earth.lat1 - y * degY;
        final east = (lon - d.at.dx) * kx, north = (lat - d.at.dy) * ky;
        final fwd = east * fx + north * fy;
        if (fwd < -2 || fwd > 380) continue;
        final right = east * rx + north * ry;
        if (right.abs() > fwd * 0.75 + 4) continue;
        // Plusieurs lampes par case de 500 m, plus il y a de lumière ; chacune un peu décalée.
        final n = v > 200 ? 4 : (v > 140 ? 3 : (v > 90 ? 2 : 1));
        for (var k = 0; k < n; k++) {
          final ox = (rng.nextDouble() - 0.5) * degX * kx, oy = (rng.nextDouble() - 0.5) * degY * ky;
          out
            ..add(fwd + ox * fx + oy * fy)
            ..add(right + ox * rx + oy * ry)
            ..add(v / 255 * (0.55 + rng.nextDouble() * 0.45));
        }
      }
    }
    _lights = Float32List.fromList(out);
    _lightsKey = key;
    return _lights!;
  }

  /// Les villes la nuit : des milliers de lampes, blanches au centre, orange autour, plus petites au loin.
  void _cityLights(Canvas c, Size size, double horizon, double focal, double altKm, Rect clip) {
    final pts = _localLights();
    if (pts.isEmpty) return;
    final w = size.width;
    final moved = d.gs * 1.852 / 3600 * t;
    final buckets = List.generate(6, (_) => <double>[]);
    for (var i = 0; i < pts.length; i += 3) {
      final f = pts[i] - moved;
      if (f < 1.5) continue;
      final x = w / 2 + focal * pts[i + 1] / f;
      if (x < -4 || x > w + 4) continue;
      final y = horizon + focal * altKm / f;
      if (y > clip.bottom) continue;
      final white = pts[i + 2] > 0.72;
      final band = f < 22 ? 0 : (f < 60 ? 1 : 2);
      buckets[band * 2 + (white ? 0 : 1)]
        ..add(x)
        ..add(y);
    }
    c.save();
    c.clipRect(clip);
    for (var b = 0; b < 6; b++) {
      if (buckets[b].isEmpty) continue;
      final band = b ~/ 2, white = b.isEven;
      final pts = Float32List.fromList(buckets[b]);
      final color = white ? const Color(0xFFFFF3DC) : const Color(0xFFFFB15A);
      final width = const [2.4, 1.6, 1.05][band];
      final alpha = const [1.0, 0.9, 0.7][band];
      // le halo dans la brume, puis la lampe
      c.drawRawPoints(
        ui.PointMode.points,
        pts,
        Paint()
          ..strokeWidth = width * 3.2
          ..strokeCap = StrokeCap.round
          ..color = color.withValues(alpha: 0.13 * alpha)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, width),
      );
      c.drawRawPoints(
        ui.PointMode.points,
        pts,
        Paint()
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..color = color.withValues(alpha: alpha),
      );
    }
    c.restore();
  }

  /// Quelques cumulus sous l'avion, qui défilent lentement.
  void _clouds(Canvas c, Size size, double horizon, double focal, double altKm) {
    final w = size.width;
    final rng = math.Random(11);
    final moved = d.gs * 1.852 / 3600 * t;
    final puffs = <(double, double, double)>[];
    for (var i = 0; i < 70; i++) {
      final dist = 18 + math.pow(rng.nextDouble(), 1.6) * 420;
      final e = (rng.nextDouble() * 2 - 1) * dist * 0.75;
      puffs.add((dist - moved, e, 2.5 + rng.nextDouble() * 9));
    }
    puffs.sort((a, b) => b.$1.compareTo(a.$1));
    final drop = altKm - 2.2;
    for (final (dist, e, sz) in puffs) {
      if (dist < 6) continue;
      final x = w / 2 + focal * e / dist, y = horizon + focal * drop / dist;
      final cw = focal * sz / dist, ch = cw * 0.26;
      if (x < -cw || x > w + cw) continue;
      final r = Rect.fromCenter(center: Offset(x, y), width: cw, height: ch);
      c.drawOval(r.shift(Offset(0, ch * 0.25)),
          Paint()
            ..color = const Color(0x553C4A5C)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, math.max(0.6, ch * 0.3)));
      c.drawOval(r,
          Paint()
            ..color = const Color(0xF2FFFFFF)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, math.max(0.5, ch * 0.22)));
    }
  }

  @override
  bool shouldRepaint(CockpitPainter old) => old.pitch != pitch || old.t != t || old.d != d;
}

// ======================================================================================================
// L'intérieur du poste de pilotage.
// ======================================================================================================

class _Inside {
  _Inside(this.d, this.size);
  final CockpitData d;
  final Size size;

  double get w => size.width;
  double get h => size.height;
  bool get night => d.night;

  Offset p(double x, double y) => Offset(x * w, y * h);

  // Les couleurs de l'intérieur : gris Boeing le jour, presque noir la nuit.
  Color get panel => night ? const Color(0xFF101317) : (d.glass ? const Color(0xFF3B4148) : const Color(0xFF4E5650));
  Color get panelLight => night ? const Color(0xFF1A1E24) : (d.glass ? const Color(0xFF4D545C) : const Color(0xFF616A63));
  Color get panelDark => night ? const Color(0xFF07090B) : const Color(0xFF23272C);
  Color get label => night ? const Color(0xCCB8F5A8) : const Color(0xE6F2F2EE);

  List<List<Offset>> get windows => d.glass
      ? [
          [p(0, 0.115), p(0.118, 0.085), p(0.138, 0.425), p(0, 0.47)],
          [p(0.152, 0.075), p(0.492, 0.058), p(0.492, 0.42), p(0.168, 0.43)],
          [p(0.508, 0.058), p(0.848, 0.075), p(0.832, 0.43), p(0.508, 0.42)],
          [p(0.882, 0.085), p(1, 0.115), p(1, 0.47), p(0.862, 0.425)],
        ]
      : [
          [p(0, 0.15), p(0.11, 0.12), p(0.13, 0.42), p(0, 0.47)],
          [p(0.15, 0.105), p(0.482, 0.09), p(0.482, 0.415), p(0.165, 0.425)],
          [p(0.518, 0.09), p(0.85, 0.105), p(0.835, 0.425), p(0.518, 0.415)],
          [p(0.89, 0.12), p(1, 0.15), p(1, 0.47), p(0.87, 0.42)],
          // les petites fenêtres du haut des anciens avions
          [p(0.2, 0.035), p(0.46, 0.028), p(0.46, 0.07), p(0.2, 0.078)],
          [p(0.54, 0.028), p(0.8, 0.035), p(0.8, 0.078), p(0.54, 0.07)],
        ];

  void paint(Canvas c) {
    _frame(c);
    _overhead(c);
    _glareshield(c);
    _mainPanel(c);
    _pedestal(c);
    _pilot(c, 0.165, captain: true);
    _pilot(c, 0.835, captain: false);
  }

  // ---- le cadre et le pare-brise ----

  void _frame(Canvas c) {
    var holes = Path();
    for (final win in windows) {
      holes = Path.combine(PathOperation.union, holes, Path()..addPolygon(win, true));
    }
    final body = Path.combine(PathOperation.difference, Path()..addRect(Rect.fromLTWH(-30, -30, w + 60, h + 60)), holes);
    c.drawPath(
      body,
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, Offset(0, h * 0.5),
            night ? const [Color(0xFF0A0C0F), Color(0xFF14171C)] : const [Color(0xFF24282D), Color(0xFF41474E)]),
    );
    for (final win in windows) {
      final path = Path()..addPolygon(win, true);
      // les reflets de la vitre : une large bande pâle, et la nuit la lueur des écrans en bas
      c.save();
      c.clipPath(path);
      final b = path.getBounds();
      c.drawRect(
        b,
        Paint()
          ..shader = ui.Gradient.linear(b.topLeft, b.bottomRight, const [Color(0x00FFFFFF), Color(0x0FFFFFFF), Color(0x00FFFFFF)],
              const [0.35, 0.5, 0.65]),
      );
      if (night) {
        c.drawOval(
          Rect.fromCenter(center: Offset(b.center.dx, b.bottom), width: b.width * 0.9, height: b.height * 0.35),
          Paint()
            ..color = const Color(0x1446E0C8)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
        );
      }
      c.restore();
      c.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = panelDark,
      );
      c.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = night ? const Color(0x22FFFFFF) : const Color(0x33FFFFFF),
      );
    }
    // les essuie-glaces, rangés en bas des vitres avant
    final wiper = Paint()
      ..strokeWidth = h * 0.006
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF07080A);
    c.drawLine(p(0.215, 0.41), p(0.43, 0.392), wiper);
    c.drawLine(p(0.785, 0.41), p(0.57, 0.392), wiper);
  }

  // ---- le panneau du plafond ----

  void _overhead(Canvas c) {
    final top = d.glass ? 0.052 : 0.024;
    final shape = Path()..addPolygon([p(0.13, -0.05), p(0.87, -0.05), p(0.84, top), p(0.16, top)], true);
    c.drawPath(shape, Paint()..color = night ? const Color(0xFF0B0E12) : const Color(0xFF4A5057));
    final rng = math.Random(3);
    for (var row = 0; row < 2; row++) {
      final y = (top - 0.012 - row * 0.02) * h;
      if (y < 2) continue;
      var x = w * (0.18 + row * 0.01);
      while (x < w * (0.82 - row * 0.01)) {
        final bw = w * (0.012 + rng.nextDouble() * 0.014);
        final r = Rect.fromLTWH(x, y - h * 0.007, bw, h * 0.011);
        c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(1)), Paint()..color = night ? const Color(0xFF171B20) : const Color(0xFF2E3338));
        if (night && rng.nextDouble() < 0.55) {
          c.drawRect(
            Rect.fromLTWH(r.left + bw * 0.15, r.center.dy - 0.5, bw * 0.7, 1.1),
            Paint()
              ..color = const Color(0xCC8CFF7A)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
          );
        } else if (!night) {
          c.drawRect(Rect.fromLTWH(r.left + bw * 0.2, r.center.dy - 0.4, bw * 0.6, 0.8), Paint()..color = const Color(0x99FFFFFF));
        }
        x += bw + w * 0.006;
      }
    }
  }

  // ---- l'auvent et le panneau du pilote automatique ----

  void _glareshield(Canvas c) {
    final top = d.glass ? 0.43 : 0.42;
    final shield = Path()
      ..moveTo(-10, h * 0.5)
      ..lineTo(w * 0.14, h * (top + 0.005))
      ..quadraticBezierTo(w * 0.5, h * (top - 0.012), w * 0.86, h * (top + 0.005))
      ..lineTo(w + 10, h * 0.5)
      ..lineTo(w + 10, h * 0.56)
      ..lineTo(-10, h * 0.56)
      ..close();
    c.drawPath(
      shield,
      Paint()
        ..shader = ui.Gradient.linear(p(0, top), p(0, 0.56),
            night ? const [Color(0xFF1B1F25), Color(0xFF0A0C0F)] : const [Color(0xFF2B3036), Color(0xFF1A1D21)]),
    );
    // le dessus de l'auvent, éclairé
    final lip = Path()
      ..moveTo(w * 0.14, h * (top + 0.005))
      ..quadraticBezierTo(w * 0.5, h * (top - 0.012), w * 0.86, h * (top + 0.005));
    c.drawPath(
      lip,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = night ? const Color(0x33FFFFFF) : const Color(0x55FFFFFF),
    );
    final mcp = Rect.fromLTRB(w * 0.305, h * (top + 0.02), w * 0.695, h * 0.535);
    _box(c, mcp, night ? const Color(0xFF262A30) : const Color(0xFF586068));
    if (d.glass) {
      _mcpModern(c, mcp);
    } else {
      _mcpClassic(c, mcp);
    }
    for (final x in [0.165, 0.715]) {
      final r = Rect.fromLTWH(w * x, h * (top + 0.025), w * 0.12, h * 0.505 - h * (top + 0.025) + h * 0.02);
      _box(c, r, night ? const Color(0xFF22262B) : const Color(0xFF535A62));
      _efis(c, r);
    }
    // les voyants « alarme » et « attention », éteints
    for (final (x, col) in [(0.133, const Color(0xFF5A1010)), (0.848, const Color(0xFF5A1010))]) {
      final r = Rect.fromLTWH(w * x, h * (top + 0.035), w * 0.02, h * 0.028);
      c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(1.5)), Paint()..color = col);
      c.drawRRect(
        RRect.fromRectAndRadius(r.deflate(0.8), const Radius.circular(1)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6
          ..color = const Color(0x55FF8080),
      );
    }
  }

  void _mcpModern(Canvas c, Rect r) {
    final ias = d.mach >= 0.6 ? '.${(d.mach * 1000).round().toString().padLeft(3, '0')}' : d.ias.round().toString();
    final hdg = (d.heading * 180 / math.pi).round() % 360;
    final alt = ((d.altFt / 100).round() * 100).toString();
    final cells = d.airbus
        ? [
            ('SPD  MACH', ias, ['LOC']),
            ('HDG  TRK', hdg.toString().padLeft(3, '0'), ['AP1', 'AP2']),
            ('ALT', alt, ['A/THR']),
            ('V/S  FPA', '', ['EXPED']),
            ('METRIC ALT', '', ['APPR']),
          ]
        : [
            ('IAS/MACH', ias, ['A/T', 'LNAV', 'VNAV']),
            ('HDG', hdg.toString().padLeft(3, '0'), ['HDG HOLD']),
            ('V/S', '', ['V/S']),
            ('ALT', alt, ['ALT HOLD']),
            ('A/P', '', ['A/P', 'DSC']),
          ];
    final cw = r.width / cells.length;
    for (var i = 0; i < cells.length; i++) {
      final (name, value, buttons) = cells[i];
      final x = r.left + cw * i;
      _t(c, name, x + cw / 2, r.top + r.height * 0.1, r.height * 0.11, label, align: TextAlign.center, weight: FontWeight.w700);
      if (value.isNotEmpty || name == 'V/S') {
        final lcd = Rect.fromCenter(center: Offset(x + cw / 2, r.top + r.height * 0.42), width: cw * 0.7, height: r.height * 0.26);
        c.drawRRect(RRect.fromRectAndRadius(lcd, const Radius.circular(1.5)), Paint()..color = const Color(0xFF050607));
        _t(c, value.isEmpty ? '' : value, lcd.center.dx, lcd.top + lcd.height * 0.08, lcd.height * 0.78,
            night ? const Color(0xFFEDEBDF) : const Color(0xFFF3F2EA),
            align: TextAlign.center, weight: FontWeight.w500, mono: true);
      }
      // les boutons, avec leur barre verte allumée quand le mode est engagé
      final bw = cw * 0.8 / buttons.length;
      for (var j = 0; j < buttons.length; j++) {
        final b = Rect.fromLTWH(x + cw * 0.1 + bw * j + 1, r.top + r.height * 0.66, bw - 2, r.height * 0.26);
        c.drawRRect(RRect.fromRectAndRadius(b, const Radius.circular(1.5)), Paint()..color = night ? const Color(0xFF15181C) : const Color(0xFF3A4047));
        final on = const {'A/T', 'LNAV', 'VNAV', 'A/P', 'AP1', 'A/THR'}.contains(buttons[j]);
        c.drawRect(
          Rect.fromLTWH(b.left + b.width * 0.2, b.top + b.height * 0.18, b.width * 0.6, b.height * 0.14),
          Paint()
            ..color = on ? const Color(0xFF6CFF5A) : const Color(0xFF2A302A)
            ..maskFilter = on ? const MaskFilter.blur(BlurStyle.normal, 1) : null,
        );
        _t(c, buttons[j], b.center.dx, b.top + b.height * 0.42, b.height * 0.34, label, align: TextAlign.center, weight: FontWeight.w700);
      }
      if (i > 0) {
        c.drawLine(Offset(x, r.top + 3), Offset(x, r.bottom - 3), Paint()..color = night ? const Color(0x22FFFFFF) : const Color(0x33FFFFFF));
      }
    }
  }

  void _mcpClassic(Canvas c, Rect r) {
    _t(c, 'AUTOPILOT', r.center.dx, r.top + r.height * 0.06, r.height * 0.12, label, align: TextAlign.center, weight: FontWeight.w700);
    for (var i = 0; i < 9; i++) {
      final x = r.left + r.width * (0.08 + i * 0.105);
      // les interrupteurs à bascule des anciens avions
      c.drawCircle(Offset(x, r.top + r.height * 0.45), r.height * 0.1, Paint()..color = const Color(0xFF0C0D0F));
      c.drawLine(
        Offset(x, r.top + r.height * 0.45),
        Offset(x, r.top + r.height * (i.isEven ? 0.28 : 0.6)),
        Paint()
          ..strokeWidth = r.height * 0.06
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFFCBD0D6),
      );
      _t(c, const ['A/P', 'Y/D', 'HDG', 'NAV', 'ALT', 'IAS', 'V/S', 'APP', 'A/T'][i], x, r.top + r.height * 0.74, r.height * 0.13, label,
          align: TextAlign.center, weight: FontWeight.w700);
    }
  }

  void _efis(Canvas c, Rect r) {
    for (var i = 0; i < 2; i++) {
      final k = Offset(r.left + r.width * (0.25 + i * 0.5), r.top + r.height * 0.42);
      _knob(c, k, r.height * 0.2);
    }
    for (var i = 0; i < 4; i++) {
      final b = Rect.fromLTWH(r.left + r.width * (0.08 + i * 0.22), r.top + r.height * 0.74, r.width * 0.18, r.height * 0.16);
      c.drawRRect(RRect.fromRectAndRadius(b, const Radius.circular(1)), Paint()..color = night ? const Color(0xFF15181C) : const Color(0xFF3A4047));
    }
  }

  // ---- le tableau de bord ----

  void _mainPanel(Canvas c) {
    final area = Rect.fromLTRB(-10, h * 0.555, w + 10, h * 0.86);
    c.drawRect(
      area,
      Paint()
        ..shader = ui.Gradient.linear(area.topLeft, area.bottomLeft, [panelLight, panel]),
    );
    c.drawLine(Offset(0, area.top), Offset(w, area.top), Paint()..color = const Color(0x55000000));
    if (d.glass) {
      final y0 = 0.572, y1 = 0.805;
      final screens = [(0.04, 0.2), (0.21, 0.37), (0.42, 0.58), (0.63, 0.79), (0.8, 0.96)];
      for (var i = 0; i < screens.length; i++) {
        final (a, b) = screens[i];
        final bezel = Rect.fromLTRB(w * a, h * y0, w * b, h * y1);
        _box(c, bezel.inflate(2.5), const Color(0xFF1A1C20));
        final screen = bezel.deflate(1.5);
        c.save();
        c.clipRect(screen);
        c.drawRect(screen, Paint()..color = const Color(0xFF020304));
        switch (i) {
          case 0 || 4:
            _pfd(c, screen);
          case 1 || 3:
            _nd(c, screen);
          default:
            _eicas(c, screen);
        }
        // le verre de l'écran
        c.drawRect(
          screen,
          Paint()
            ..shader = ui.Gradient.linear(screen.topLeft, screen.bottomRight, const [Color(0x14FFFFFF), Color(0x00FFFFFF), Color(0x08FFFFFF)],
                const [0, 0.45, 1]),
        );
        c.restore();
        if (night) {
          c.drawRect(
            screen.inflate(6),
            Paint()
              ..color = const Color(0x0E5FD0FF)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
          );
        }
      }
      // le levier du train d'atterrissage, à droite de l'écran du milieu
      final gear = Rect.fromLTWH(w * 0.59, h * 0.6, w * 0.03, h * 0.16);
      _box(c, gear, night ? const Color(0xFF1A1E23) : const Color(0xFF4A5159));
      c.drawLine(Offset(gear.center.dx, gear.top + gear.height * 0.2), Offset(gear.center.dx, gear.top + gear.height * 0.75),
          Paint()
            ..strokeWidth = 2
            ..color = const Color(0xFF9AA0A8));
      final wheel = Offset(gear.center.dx, gear.top + gear.height * 0.2);
      c.drawCircle(wheel, gear.width * 0.2, Paint()..shader = ui.Gradient.radial(wheel.translate(-1, -1), gear.width * 0.25, const [Color(0xFFB4B9BF), Color(0xFF555A60)]));
      c.drawCircle(wheel, gear.width * 0.09, Paint()..color = const Color(0xFF2A2D31));
    } else {
      _analogPanel(c);
    }
  }

  // ---- l'écran de pilotage (PFD) ----

  void _pfd(Canvas c, Rect r) {
    final ac = Offset(r.left + r.width * 0.47, r.top + r.height * 0.5);
    final aw = r.width * 0.46, ah = r.height * 0.58;
    final att = RRect.fromRectAndRadius(Rect.fromCenter(center: ac, width: aw, height: ah), Radius.circular(aw * 0.14));
    final ppd = ah / 36; // pixels par degré
    const pitch = 2.4;
    c.save();
    c.clipRRect(att);
    c.drawRect(att.outerRect.inflate(40).translate(0, -att.height), Paint()..color = const Color(0xFF1C7CD5));
    c.drawRect(Rect.fromLTRB(att.left - 40, ac.dy + pitch * ppd, att.right + 40, att.bottom + 40), Paint()..color = const Color(0xFF8B5A2B));
    c.drawRect(Rect.fromLTRB(att.left - 40, att.top - 40, att.right + 40, ac.dy + pitch * ppd), Paint()..color = const Color(0xFF1C7CD5));
    final white = Paint()
      ..color = const Color(0xFFF4F4F4)
      ..strokeWidth = 0.8;
    c.drawLine(Offset(att.left, ac.dy + pitch * ppd), Offset(att.right, ac.dy + pitch * ppd), white);
    for (final deg in [-10.0, -5.0, -2.5, 2.5, 5.0, 10.0, 15.0]) {
      final y = ac.dy + (pitch - deg) * ppd;
      final len = deg.abs() % 10 == 0 ? aw * 0.3 : (deg.abs() == 5 ? aw * 0.15 : aw * 0.07);
      c.drawLine(Offset(ac.dx - len / 2, y), Offset(ac.dx + len / 2, y), white);
      if (deg.abs() % 10 == 0) {
        _t(c, deg.abs().round().toString(), ac.dx - len / 2 - 2, y - r.height * 0.025, r.height * 0.05, const Color(0xFFF4F4F4), align: TextAlign.right);
        _t(c, deg.abs().round().toString(), ac.dx + len / 2 + 2, y - r.height * 0.025, r.height * 0.05, const Color(0xFFF4F4F4));
      }
    }
    c.restore();
    // l'échelle d'inclinaison
    final rc = ac, rr = ah * 0.46;
    for (final deg in [-60, -45, -30, -20, -10, 0, 10, 20, 30, 45, 60]) {
      final a = (deg - 90) * math.pi / 180;
      final inner = deg.abs() == 30 || deg == 0 || deg.abs() == 60 ? rr - ah * 0.06 : rr - ah * 0.035;
      c.drawLine(rc + Offset(math.cos(a), math.sin(a)) * rr, rc + Offset(math.cos(a), math.sin(a)) * inner, white);
    }
    c.drawPath(
      Path()
        ..moveTo(ac.dx, ac.dy - rr + ah * 0.005)
        ..lineTo(ac.dx - aw * 0.025, ac.dy - rr + ah * 0.05)
        ..lineTo(ac.dx + aw * 0.025, ac.dy - rr + ah * 0.05)
        ..close(),
      Paint()..color = const Color(0xFFF4F4F4),
    );
    // le symbole de l'avion, et les barres magenta du directeur de vol
    final magenta = Paint()
      ..color = const Color(0xFFFF4DF5)
      ..strokeWidth = 1.2;
    c.drawLine(Offset(ac.dx - aw * 0.22, ac.dy - 1), Offset(ac.dx + aw * 0.22, ac.dy - 1), magenta);
    c.drawLine(Offset(ac.dx + 1, ac.dy - ah * 0.24), Offset(ac.dx + 1, ac.dy + ah * 0.24), magenta);
    for (final s in [-1.0, 1.0]) {
      final bar = Rect.fromLTWH(ac.dx + s * aw * 0.12 - (s < 0 ? aw * 0.2 : 0), ac.dy - 1.6, aw * 0.2, 3.2);
      c.drawRect(bar, Paint()..color = const Color(0xFF000000));
      c.drawRect(bar, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = const Color(0xFFF4F4F4));
    }
    c.drawRect(Rect.fromCenter(center: ac, width: 4, height: 4), Paint()..color = const Color(0xFF000000));
    c.drawRect(Rect.fromCenter(center: ac, width: 4, height: 4), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = const Color(0xFFF4F4F4));
    // les modes en vert, en haut
    final fs = r.height * 0.065;
    final fma = d.airbus ? ['MACH', d.altFt < 20000 ? 'DES' : 'ALT CRZ', 'NAV'] : ['SPD', 'LNAV', 'VNAV PTH'];
    _t(c, fma[0], r.left + r.width * 0.2, r.top + 2, fs, const Color(0xFF63F55A), align: TextAlign.center, weight: FontWeight.w600);
    _t(c, fma[1], r.left + r.width * 0.47, r.top + 2, fs, const Color(0xFF63F55A), align: TextAlign.center, weight: FontWeight.w600);
    _t(c, fma[2], r.left + r.width * 0.74, r.top + 2, fs, const Color(0xFF63F55A), align: TextAlign.center, weight: FontWeight.w600);
    c.drawLine(Offset(r.left + r.width * 0.33, r.top + 2), Offset(r.left + r.width * 0.33, r.top + fs * 1.5), white);
    c.drawLine(Offset(r.left + r.width * 0.6, r.top + 2), Offset(r.left + r.width * 0.6, r.top + fs * 1.5), white);
    _t(c, d.airbus ? 'AP1  A/THR' : 'A/P', ac.dx, att.top - fs * 1.05, fs * 0.95, const Color(0xFF63F55A), align: TextAlign.center, weight: FontWeight.w600);
    // les deux bandes : vitesse à gauche, altitude à droite
    _tape(c, Rect.fromLTWH(r.left + r.width * 0.03, ac.dy - ah * 0.5, r.width * 0.14, ah), d.ias, 10, 20, false, r);
    _tape(c, Rect.fromLTWH(r.left + r.width * 0.77, ac.dy - ah * 0.5, r.width * 0.15, ah), d.altFt, 100, 200, true, r);
    _t(c, d.mach >= 0.6 ? '.${(d.mach * 1000).round()}' : '', r.left + r.width * 0.1, ac.dy + ah * 0.52, fs, const Color(0xFFF4F4F4), align: TextAlign.center);
    _t(c, (d.altFt.round()).toString(), r.left + r.width * 0.845, ac.dy - ah * 0.5 - fs * 1.3, fs, const Color(0xFFFF4DF5), align: TextAlign.center);
    // le variomètre
    final vs = Rect.fromLTWH(r.left + r.width * 0.93, ac.dy - ah * 0.4, r.width * 0.05, ah * 0.8);
    c.drawRect(vs, Paint()..color = const Color(0xFF4A4F56));
    c.drawLine(Offset(vs.left, vs.center.dy), Offset(vs.right + 2, vs.center.dy), white..strokeWidth = 1.2);
    // le cap, en bas
    final hc = Offset(ac.dx, r.bottom + r.height * 0.32), hr = r.height * 0.45;
    c.save();
    c.clipRect(Rect.fromLTRB(r.left, ac.dy + ah * 0.5 + 2, r.right, r.bottom));
    c.drawCircle(hc, hr, Paint()..color = const Color(0xFF4A4F56));
    final hdg = d.heading * 180 / math.pi;
    for (var deg = 0; deg < 360; deg += 5) {
      final a = (deg - hdg - 90) * math.pi / 180;
      final u = Offset(math.cos(a), math.sin(a));
      c.drawLine(hc + u * hr, hc + u * (hr - (deg % 10 == 0 ? 4 : 2)), white..strokeWidth = 0.7);
      if (deg % 30 == 0) {
        _t(c, (deg ~/ 10).toString(), (hc + u * (hr - 9)).dx, (hc + u * (hr - 9)).dy - fs * 0.5, fs * 0.85, const Color(0xFFF4F4F4), align: TextAlign.center);
      }
    }
    c.restore();
    _t(c, '${(hdg.round() % 360).toString().padLeft(3, '0')}  MAG', ac.dx, r.bottom - fs * 1.2, fs * 0.9, const Color(0xFF63F55A), align: TextAlign.center);
  }

  /// Une bande de vitesse ou d'altitude, grise, avec sa fenêtre noire au milieu.
  void _tape(Canvas c, Rect t, double value, double step, double numberEvery, bool right, Rect screen) {
    c.drawRect(t, Paint()..color = const Color(0xFF4A4F56));
    c.save();
    c.clipRect(t);
    final perUnit = t.height / (step * 9);
    final fs = screen.height * 0.055;
    final white = Paint()
      ..color = const Color(0xFFF4F4F4)
      ..strokeWidth = 0.7;
    final first = ((value - step * 6) / step).floor() * step;
    for (var v = first; v <= value + step * 6; v += step) {
      final y = t.center.dy - (v - value) * perUnit;
      final x = right ? t.left : t.right;
      c.drawLine(Offset(x, y), Offset(x + (right ? 3 : -3), y), white);
      if ((v / numberEvery).round() * numberEvery == v) {
        final s = right ? (v / 100).round().toString() : v.round().toString();
        _t(c, s, right ? t.left + 4 : t.right - 4, y - fs * 0.55, fs, const Color(0xFFF4F4F4), align: right ? TextAlign.left : TextAlign.right);
      }
    }
    c.restore();
    final box = Rect.fromCenter(center: t.center, width: t.width + 2, height: fs * 1.9);
    c.drawRect(box, Paint()..color = const Color(0xFF000000));
    c.drawRect(box, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = const Color(0xFFF4F4F4));
    _t(c, value.round().toString(), box.center.dx, box.top + fs * 0.3, fs * 1.25, const Color(0xFFF4F4F4), align: TextAlign.center, weight: FontWeight.w600);
  }

  // ---- l'écran de navigation (ND) ----

  void _nd(Canvas c, Rect r) {
    final ac = Offset(r.center.dx, r.top + r.height * 0.84);
    final rad = r.height * 0.66;
    const range = 320.0; // milles nautiques au bord de l'arc
    final hdg = d.heading * 180 / math.pi;
    final white = Paint()
      ..color = const Color(0xFFF4F4F4)
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;
    final fs = r.height * 0.06;
    // les aéroports autour, en bleu clair
    double nm(Offset a, Offset b) => Earth.km(a, b) / 1.852;
    Offset screen(Offset ll) {
      final dist = nm(d.at, ll);
      final brg = Earth.bearing(d.at, ll) - d.heading;
      return ac + Offset(math.sin(brg), -math.cos(brg)) * (dist / range * rad);
    }

    c.save();
    c.clipRect(Rect.fromLTRB(r.left, r.top + fs * 1.8, r.right, ac.dy + 4));
    for (final (code, ll) in d.airports) {
      final s = screen(ll);
      if ((s - ac).distance > rad) continue;
      c.drawCircle(s, 2.4, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = const Color(0xFF52D8FF));
      _t(c, code, s.dx + 4, s.dy - fs * 0.5, fs * 0.9, const Color(0xFF52D8FF));
    }
    // la route en magenta jusqu'à la destination
    final dest = screen(d.dest);
    c.drawLine(ac, dest, Paint()
      ..color = const Color(0xFFFF4DF5)
      ..strokeWidth = 1.3);
    final star = Path();
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      final rr = i.isEven ? 4.5 : 1.6;
      final q = dest + Offset(math.cos(a), math.sin(a)) * rr;
      i == 0 ? star.moveTo(q.dx, q.dy) : star.lineTo(q.dx, q.dy);
    }
    c.drawPath(star..close(), Paint()..color = const Color(0xFFFF4DF5));
    _t(c, d.toCode, dest.dx + 5, dest.dy - fs * 1.2, fs, const Color(0xFFFF4DF5), weight: FontWeight.w600);
    c.restore();
    // l'arc de la rose des caps et l'arc de mi-distance
    c.drawArc(Rect.fromCircle(center: ac, radius: rad), -math.pi / 2 - 0.9, 1.8, false, white);
    for (var i = 0; i < 18; i++) {
      c.drawArc(Rect.fromCircle(center: ac, radius: rad / 2), -math.pi / 2 - 0.9 + i * 0.1, 0.05, false, white..strokeWidth = 0.6);
    }
    for (var deg = 0; deg < 360; deg += 5) {
      final rel = ((deg - hdg + 540) % 360) - 180;
      if (rel.abs() > 51) continue;
      final a = (rel - 90) * math.pi / 180;
      final u = Offset(math.cos(a), math.sin(a));
      c.drawLine(ac + u * rad, ac + u * (rad + (deg % 10 == 0 ? 4 : 2)), white..strokeWidth = 0.8);
      if (deg % 30 == 0) {
        final q = ac + u * (rad - 8);
        _t(c, (deg ~/ 10).toString(), q.dx, q.dy - fs * 0.5, fs, const Color(0xFFF4F4F4), align: TextAlign.center);
      }
    }
    // le cap en haut, dans sa boîte
    final hb = Rect.fromCenter(center: Offset(ac.dx, ac.dy - rad - fs * 1.2), width: fs * 2.6, height: fs * 1.4);
    c.drawRect(hb, white..strokeWidth = 0.8);
    _t(c, (hdg.round() % 360).toString().padLeft(3, '0'), hb.center.dx, hb.top + fs * 0.15, fs * 1.1, const Color(0xFFF4F4F4), align: TextAlign.center);
    _t(c, 'HDG', hb.left - 3, hb.top + fs * 0.25, fs * 0.8, const Color(0xFF63F55A), align: TextAlign.right);
    _t(c, 'MAG', hb.right + 3, hb.top + fs * 0.25, fs * 0.8, const Color(0xFF63F55A));
    // le symbole de l'avion
    c.drawPath(
      Path()
        ..moveTo(ac.dx, ac.dy - 7)
        ..lineTo(ac.dx - 4.5, ac.dy + 4)
        ..lineTo(ac.dx + 4.5, ac.dy + 4)
        ..close(),
      white..strokeWidth = 1.1,
    );
    // les chiffres des coins
    final toNm = nm(d.at, d.dest).round();
    _t(c, 'GS', r.left + 3, r.top + 3, fs * 0.8, const Color(0xFFF4F4F4));
    _t(c, d.gs.round().toString(), r.left + 3 + fs * 1.3, r.top + 2, fs * 1.05, const Color(0xFFF4F4F4), weight: FontWeight.w600);
    _t(c, 'TAS ${(d.gs * 1.03).round()}', r.left + 3 + fs * 4.0, r.top + 3, fs * 0.8, const Color(0xFFF4F4F4));
    _t(c, '250°/14', r.left + 3, r.top + 3 + fs * 1.2, fs * 0.85, const Color(0xFFF4F4F4));
    _t(c, d.toCode, r.right - 3, r.top + 2, fs, const Color(0xFFFF4DF5), align: TextAlign.right, weight: FontWeight.w600);
    final eta = d.utcMinutes % (24 * 60);
    _t(c, '${(eta ~/ 60).toString().padLeft(2, '0')}${(eta % 60).toString().padLeft(2, '0')}.4z', r.right - 3, r.top + 2 + fs * 1.15, fs * 0.9,
        const Color(0xFFF4F4F4), align: TextAlign.right);
    _t(c, '$toNm NM', r.right - 3, r.top + 2 + fs * 2.25, fs * 0.9, const Color(0xFFF4F4F4), align: TextAlign.right);
    _t(c, '${range ~/ 2}', ac.dx - rad / 2 - 2, ac.dy - fs * 1.4, fs * 0.8, const Color(0xFFF4F4F4), align: TextAlign.right);
  }

  // ---- l'écran des moteurs (EICAS) ----

  void _eicas(Canvas c, Rect r) {
    final n = d.engines;
    final fs = r.height * 0.06;
    final colW = r.width * 0.68 / n;
    for (var e = 0; e < n; e++) {
      final cx = r.left + colW * (e + 0.5) + r.width * 0.02;
      _dial(c, Offset(cx, r.top + r.height * 0.22), math.min(colW * 0.42, r.height * 0.15), 0.89 + 0.004 * e, (89.0 + 0.4 * e).toStringAsFixed(1), fs);
      _dial(c, Offset(cx, r.top + r.height * 0.55), math.min(colW * 0.36, r.height * 0.12), 0.68 - 0.01 * e, (612 + 7 * e).toString(), fs);
      _t(c, '${(4.1 + 0.05 * e).toStringAsFixed(1)}', cx, r.top + r.height * 0.78, fs, const Color(0xFFF4F4F4), align: TextAlign.center);
    }
    final lx = r.left + r.width * 0.02 + colW * n / 2;
    _t(c, 'N1', lx, r.top + r.height * 0.36, fs * 0.9, const Color(0xFF52D8FF), align: TextAlign.center);
    _t(c, 'EGT', lx, r.top + r.height * 0.67, fs * 0.9, const Color(0xFF52D8FF), align: TextAlign.center);
    _t(c, 'FF', lx, r.top + r.height * 0.86, fs * 0.9, const Color(0xFF52D8FF), align: TextAlign.center);
    final rx = r.left + r.width * 0.75;
    _t(c, 'TAT', rx, r.top + 3, fs * 0.85, const Color(0xFF52D8FF));
    _t(c, '-38c', rx + fs * 2, r.top + 3, fs * 0.85, const Color(0xFFF4F4F4));
    _t(c, 'FUEL QTY', rx, r.top + r.height * 0.3, fs * 0.8, const Color(0xFF52D8FF));
    _t(c, d.fuelT.toStringAsFixed(1), rx, r.top + r.height * 0.38, fs * 1.4, const Color(0xFFF4F4F4), weight: FontWeight.w600);
    _t(c, 'TONNES', rx, r.top + r.height * 0.52, fs * 0.7, const Color(0xFF52D8FF));
    final gear = Rect.fromLTWH(rx, r.top + r.height * 0.68, r.width * 0.2, fs * 1.6);
    c.drawRect(gear, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = const Color(0xFFF4F4F4));
    _t(c, 'GEAR UP', gear.center.dx, gear.top + fs * 0.3, fs * 0.85, const Color(0xFFF4F4F4), align: TextAlign.center);
    _t(c, 'FLAPS UP', rx, r.top + r.height * 0.86, fs * 0.8, const Color(0xFFF4F4F4));
  }

  void _dial(Canvas c, Offset o, double rad, double value, String text, double fs) {
    const start = math.pi * 0.75, sweep = math.pi * 1.25;
    final rect = Rect.fromCircle(center: o, radius: rad);
    c.drawArc(rect, start, sweep * value, true, Paint()..color = const Color(0xFF3B3F45));
    c.drawArc(rect, start, sweep, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFFF4F4F4));
    c.drawArc(rect, start + sweep * 0.96, sweep * 0.04, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = const Color(0xFFFF3B30));
    final a = start + sweep * value;
    c.drawLine(o, o + Offset(math.cos(a), math.sin(a)) * rad, Paint()
      ..strokeWidth = 1.3
      ..color = const Color(0xFFF4F4F4));
    final box = Rect.fromLTWH(o.dx - rad * 0.05, o.dy - rad - fs * 0.4, rad * 1.25, fs * 1.3);
    c.drawRect(box, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = const Color(0xFFF4F4F4));
    _t(c, text, box.center.dx, box.top + fs * 0.12, fs * 1.0, const Color(0xFFF4F4F4), align: TextAlign.center, weight: FontWeight.w600);
  }

  // ---- les cadrans ronds des anciens avions ----

  void _analogPanel(Canvas c) {
    final y0 = h * 0.57, y1 = h * 0.85;
    // devant chaque pilote : vitesse, horizon, altitude ; dessous : virages, cap, variomètre
    for (final x0 in [0.035, 0.705]) {
      final cw = w * 0.26 / 3, rh = (y1 - y0) / 2;
      for (var row = 0; row < 2; row++) {
        for (var col = 0; col < 3; col++) {
          final o = Offset(w * x0 + cw * (col + 0.5), y0 + rh * (row + 0.5));
          final rad = math.min(cw, rh) * 0.43;
          if (row == 0 && col == 1) {
            _adi(c, o, rad);
          } else {
            _gauge(c, o, rad, seed: row * 3 + col, compass: row == 1 && col == 1);
          }
        }
      }
    }
    // au milieu, les moteurs : une colonne par moteur
    final n = d.engines;
    final left = w * 0.355, right = w * 0.645;
    final cw = (right - left) / n, rh = (y1 - y0) / 4;
    final eng = Rect.fromLTRB(left - 4, y0 - 4, right + 4, y1 + 2);
    c.drawRRect(RRect.fromRectAndRadius(eng, const Radius.circular(3)), Paint()..color = panelDark.withValues(alpha: 0.35));
    for (var row = 0; row < 4; row++) {
      for (var e = 0; e < n; e++) {
        final o = Offset(left + cw * (e + 0.5), y0 + rh * (row + 0.5));
        _gauge(c, o, math.min(cw, rh) * 0.42, seed: 10 + row, engine: true);
      }
    }
  }

  void _gauge(Canvas c, Offset o, double rad, {int seed = 0, bool compass = false, bool engine = false}) {
    c.drawCircle(o, rad * 1.12, Paint()..color = const Color(0xFF0B0C0E));
    c.drawCircle(
      o,
      rad,
      Paint()..shader = ui.Gradient.radial(o.translate(-rad * 0.3, -rad * 0.3), rad * 1.3, const [Color(0xFF26292D), Color(0xFF0A0B0C)]),
    );
    final tick = Paint()
      ..color = const Color(0xFFEDEDE8)
      ..strokeWidth = math.max(0.5, rad * 0.04);
    final n = compass ? 36 : (engine ? 10 : 20);
    final sweep = compass ? math.pi * 2 : math.pi * 1.6;
    final start = compass ? -math.pi / 2 : math.pi * 0.7;
    for (var i = 0; i <= n; i++) {
      if (compass && i == n) break;
      final a = start + sweep * i / n;
      final u = Offset(math.cos(a), math.sin(a));
      final long = i % (compass ? 3 : 2) == 0;
      c.drawLine(o + u * rad * 0.92, o + u * rad * (long ? 0.74 : 0.83), tick);
    }
    if (engine) {
      c.drawArc(Rect.fromCircle(center: o, radius: rad * 0.88), start + sweep * 0.85, sweep * 0.15, false, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = rad * 0.08
        ..color = const Color(0xFFD23A2E));
      c.drawArc(Rect.fromCircle(center: o, radius: rad * 0.88), start + sweep * 0.4, sweep * 0.42, false, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = rad * 0.08
        ..color = const Color(0xFF3BA64A));
    }
    final v = compass ? -d.heading : start + sweep * (0.3 + (seed * 0.137) % 0.5);
    final u = compass ? Offset(math.sin(-v), -math.cos(-v)) : Offset(math.cos(v), math.sin(v));
    c.drawLine(o - u * rad * 0.15, o + u * rad * 0.8, Paint()
      ..strokeWidth = math.max(1, rad * 0.07)
      ..strokeCap = StrokeCap.round
      ..color = compass ? const Color(0xFFFFB02E) : const Color(0xFFF4F4F0));
    c.drawCircle(o, rad * 0.09, Paint()..color = const Color(0xFF2A2D31));
    // le reflet sur la vitre du cadran
    c.drawCircle(
      o.translate(-rad * 0.25, -rad * 0.3),
      rad * 0.6,
      Paint()..shader = ui.Gradient.radial(o.translate(-rad * 0.25, -rad * 0.3), rad * 0.6, const [Color(0x16FFFFFF), Color(0x00FFFFFF)]),
    );
  }

  void _adi(Canvas c, Offset o, double rad) {
    c.drawCircle(o, rad * 1.12, Paint()..color = const Color(0xFF0B0C0E));
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCircle(center: o, radius: rad)));
    c.drawRect(Rect.fromLTRB(o.dx - rad, o.dy - rad, o.dx + rad, o.dy + rad * 0.08), Paint()
      ..shader = ui.Gradient.linear(o.translate(0, -rad), o, const [Color(0xFF155A9E), Color(0xFF4C9BE0)]));
    c.drawRect(Rect.fromLTRB(o.dx - rad, o.dy + rad * 0.08, o.dx + rad, o.dy + rad), Paint()
      ..shader = ui.Gradient.linear(o, o.translate(0, rad), const [Color(0xFF7A4E22), Color(0xFF3E2610)]));
    final white = Paint()
      ..color = const Color(0xFFF4F4F0)
      ..strokeWidth = math.max(0.6, rad * 0.03);
    c.drawLine(o.translate(-rad, rad * 0.08), o.translate(rad, rad * 0.08), white);
    for (final k in [-0.3, -0.15, 0.15, 0.3]) {
      final len = k.abs() > 0.2 ? rad * 0.35 : rad * 0.2;
      c.drawLine(o.translate(-len / 2, rad * (0.08 - k)), o.translate(len / 2, rad * (0.08 - k)), white);
    }
    c.restore();
    c.drawLine(o.translate(-rad * 0.55, 0), o.translate(-rad * 0.18, 0), Paint()
      ..strokeWidth = math.max(1.5, rad * 0.08)
      ..color = const Color(0xFFFFB02E));
    c.drawLine(o.translate(rad * 0.18, 0), o.translate(rad * 0.55, 0), Paint()
      ..strokeWidth = math.max(1.5, rad * 0.08)
      ..color = const Color(0xFFFFB02E));
    c.drawCircle(o, rad * 0.05, Paint()..color = const Color(0xFFFFB02E));
  }

  // ---- le pupitre central : manettes des gaz, ordinateurs de bord ----

  void _pedestal(Canvas c) {
    final ped = Path()..addPolygon([p(0.36, 0.86), p(0.64, 0.86), p(0.68, 1.05), p(0.32, 1.05)], true);
    c.drawPath(
      ped,
      Paint()..shader = ui.Gradient.linear(p(0, 0.86), p(0, 1), [panelLight, panelDark]),
    );
    final n = d.engines;
    // les ordinateurs de bord (FMC) des avions récents, de part et d'autre des manettes
    if (d.glass) {
      for (final x in [0.372, 0.548]) {
        final cdu = Rect.fromLTWH(w * x, h * 0.875, w * 0.08, h * 0.14);
        _box(c, cdu, night ? const Color(0xFF1A1D21) : const Color(0xFF444B52));
        final scr = Rect.fromLTWH(cdu.left + cdu.width * 0.1, cdu.top + cdu.height * 0.08, cdu.width * 0.8, cdu.height * 0.5);
        c.drawRect(scr, Paint()..color = const Color(0xFF020304));
        final lines = ['ACT RTE 1 LEGS', '${(d.heading * 180 / math.pi).round() % 360}°  ${d.toCode}', '${d.ias.round()}/FL${(d.altFt / 100).round()}', '', '<RTE 2   STEP>'];
        for (var i = 0; i < lines.length; i++) {
          _t(c, lines[i], scr.left + 1.5, scr.top + 1 + i * scr.height * 0.19, scr.height * 0.14,
              i == 0 ? const Color(0xFFF4F4F4) : (i == 1 ? const Color(0xFFFF4DF5) : const Color(0xFF63F55A)));
        }
        for (var row = 0; row < 3; row++) {
          for (var col = 0; col < 5; col++) {
            c.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromLTWH(cdu.left + cdu.width * (0.08 + col * 0.17), cdu.top + cdu.height * (0.64 + row * 0.11), cdu.width * 0.14, cdu.height * 0.08),
                const Radius.circular(0.8),
              ),
              Paint()..color = night ? const Color(0xFF2C3036) : const Color(0xFF6A727B),
            );
          }
        }
      }
    }
    // les manettes des gaz
    final span = d.glass ? w * 0.075 : w * 0.11;
    for (var e = 0; e < n; e++) {
      final x = w * 0.5 - span / 2 + span * (n == 1 ? 0.5 : e / (n - 1));
      final base = Offset(x, h * 0.99), knob = Offset(x + (e - (n - 1) / 2) * 0.6, h * 0.875);
      c.drawLine(base, knob, Paint()
        ..strokeWidth = w * 0.006
        ..strokeCap = StrokeCap.round
        ..color = d.glass ? const Color(0xFF2B2F34) : const Color(0xFFB9BEC4));
      final kr = Rect.fromCenter(center: knob, width: w * (d.glass ? 0.016 : 0.014), height: h * 0.034);
      c.drawRRect(
        RRect.fromRectAndRadius(kr, Radius.circular(kr.width * 0.4)),
        Paint()
          ..shader = ui.Gradient.linear(kr.topLeft, kr.bottomRight,
              d.glass ? const [Color(0xFF5B6168), Color(0xFF16181B)] : const [Color(0xFF3A3C40), Color(0xFF0B0B0C)]),
      );
    }
  }

  // ---- les pilotes, de dos, dans leurs fauteuils ----

  void _pilot(Canvas c, double cx0, {required bool captain}) {
    final cx = w * cx0;
    final skin = night ? const Color(0xFF2E1E15) : const Color(0xFF5B3B28);
    final shirtTop = night ? const Color(0xFF8792A0) : const Color(0xFFE3E7EC);
    final shirtLow = night ? const Color(0xFF2A3038) : const Color(0xFF9AA3AE);
    // le dos et les épaules, en chemise blanche
    final torso = Path()
      ..moveTo(cx - w * 0.104, h * 1.05)
      ..lineTo(cx - w * 0.098, h * 0.82)
      ..quadraticBezierTo(cx - w * 0.094, h * 0.748, cx - w * 0.058, h * 0.737)
      ..quadraticBezierTo(cx - w * 0.032, h * 0.729, cx - w * 0.022, h * 0.715)
      ..lineTo(cx + w * 0.022, h * 0.715)
      ..quadraticBezierTo(cx + w * 0.032, h * 0.729, cx + w * 0.058, h * 0.737)
      ..quadraticBezierTo(cx + w * 0.094, h * 0.748, cx + w * 0.098, h * 0.82)
      ..lineTo(cx + w * 0.104, h * 1.05)
      ..close();
    c.drawPath(torso, Paint()..shader = ui.Gradient.linear(Offset(cx, h * 0.72), Offset(cx, h * 0.95), [shirtTop, shirtLow]));
    // le pli du dos
    c.drawLine(Offset(cx, h * 0.76), Offset(cx + w * 0.004, h * 0.95), Paint()
      ..strokeWidth = 1.2
      ..color = const Color(0x22000000));
    // la nuque
    c.drawRect(Rect.fromLTRB(cx - w * 0.016, h * 0.68, cx + w * 0.016, h * 0.725), Paint()..color = skin);
    // le col de la chemise
    c.drawPath(
      Path()
        ..moveTo(cx - w * 0.026, h * 0.718)
        ..quadraticBezierTo(cx, h * 0.706, cx + w * 0.026, h * 0.718)
        ..lineTo(cx + w * 0.022, h * 0.73)
        ..quadraticBezierTo(cx, h * 0.72, cx - w * 0.022, h * 0.73)
        ..close(),
      Paint()..color = night ? const Color(0xFF9AA4B1) : const Color(0xFFF4F6F8),
    );
    // les épaulettes : quatre galons pour le commandant, trois pour le copilote
    for (final s in [-1.0, 1.0]) {
      c.save();
      c.translate(cx + s * w * 0.068, h * 0.744);
      c.rotate(s * 0.12);
      final ep = Rect.fromCenter(center: Offset.zero, width: w * 0.034, height: h * 0.018);
      c.drawRRect(RRect.fromRectAndRadius(ep, const Radius.circular(1.5)), Paint()..color = const Color(0xFF111522));
      final stripes = captain ? 4 : 3;
      for (var i = 0; i < stripes; i++) {
        final x = ep.left + ep.width * (0.2 + i * 0.6 / math.max(1, stripes - 1));
        c.drawLine(Offset(x, ep.top + 1), Offset(x, ep.bottom - 1), Paint()
          ..strokeWidth = 1.1
          ..color = night ? const Color(0xFFA9853A) : const Color(0xFFD9AE4C));
      }
      c.restore();
    }
    // la tête, les cheveux courts, le casque radio
    final head = Rect.fromCenter(center: Offset(cx, h * 0.635), width: w * 0.064, height: h * 0.15);
    c.drawOval(head, Paint()..color = skin);
    c.save();
    c.clipPath(Path()..addOval(head));
    c.drawRect(Rect.fromLTRB(head.left, head.top, head.right, head.top + head.height * 0.8),
        Paint()..shader = ui.Gradient.radial(head.center.translate(-head.width * 0.2, -head.height * 0.3), head.width,
            const [Color(0xFF2A2421), Color(0xFF0C0A09)]));
    c.restore();
    final band = Path()
      ..moveTo(head.left - w * 0.004, head.center.dy + head.height * 0.05)
      ..quadraticBezierTo(head.center.dx, head.top - head.height * 0.14, head.right + w * 0.004, head.center.dy + head.height * 0.05);
    c.drawPath(band, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.006
      ..color = const Color(0xFF1B1D20));
    c.drawPath(band, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = night ? const Color(0x335FD0FF) : const Color(0x44FFFFFF));
    for (final s in [-1.0, 1.0]) {
      final cup = Rect.fromCenter(center: Offset(head.center.dx + s * head.width * 0.52, head.center.dy + head.height * 0.1), width: w * 0.016, height: h * 0.055);
      c.drawRRect(RRect.fromRectAndRadius(cup, Radius.circular(cup.width * 0.45)), Paint()..color = const Color(0xFF16181B));
      c.drawRRect(
        RRect.fromRectAndRadius(cup.deflate(1), Radius.circular(cup.width * 0.4)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7
          ..color = night ? const Color(0x4446E0C8) : const Color(0x33FFFFFF),
      );
    }
    // le dossier du fauteuil, en cuir, devant la caméra
    final seat = RRect.fromRectAndCorners(
      Rect.fromLTRB(cx - w * 0.118, h * 0.835, cx + w * 0.118, h * 1.08),
      topLeft: Radius.circular(w * 0.05),
      topRight: Radius.circular(w * 0.05),
    );
    c.drawRRect(
      seat,
      Paint()
        ..shader = ui.Gradient.linear(seat.outerRect.topLeft, seat.outerRect.bottomRight,
            night ? const [Color(0xFF2A2522), Color(0xFF0B0A09)] : const [Color(0xFF4E4540), Color(0xFF1C1816)]),
    );
    c.drawRRect(
      seat.deflate(w * 0.012),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = const Color(0x22FFFFFF),
    );
  }

  // ---- petits outils ----

  void _box(Canvas c, Rect r, Color color) {
    c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(2)), Paint()..color = color);
    c.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(2)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = const Color(0x22FFFFFF),
    );
  }

  void _knob(Canvas c, Offset o, double r) {
    c.drawCircle(o, r, Paint()..shader = ui.Gradient.radial(o.translate(-r * 0.3, -r * 0.3), r * 1.4, const [Color(0xFF5A5F66), Color(0xFF15171A)]));
    c.drawCircle(o, r * 0.55, Paint()..color = const Color(0xFF1E2125));
  }

  void _t(Canvas c, String s, double x, double y, double size, Color color,
      {TextAlign align = TextAlign.left, FontWeight weight = FontWeight.w500, bool mono = false}) {
    if (s.isEmpty) return;
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontWeight: weight,
          fontFamily: 'Roboto',
          letterSpacing: mono ? size * 0.08 : 0,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = switch (align) {
      TextAlign.center => x - tp.width / 2,
      TextAlign.right => x - tp.width,
      _ => x,
    };
    tp.paint(c, Offset(dx, y));
    tp.dispose();
  }
}
