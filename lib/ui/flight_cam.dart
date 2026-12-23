import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../data/aircraft_types.dart';
import '../data/airports.dart';
import '../data/cabin_talk.dart';
import '../data/drc_map.dart';
import '../data/eras.dart';
import '../painting/cockpit.dart';
import '../painting/earth.dart';
import '../painting/plane_3d.dart';
import '../theme/chacha_colors.dart';
import '../trois_d/vues.dart';

/// Les trois caméras de vol : l'avion vu de dehors (la caméra tourne autour), le radar avec la fiche du vol,
/// et le poste de pilotage (souvent de nuit, sous la lune). Elles viennent de temps en temps, quand le ciel est calme.
/// En 3D, une quatrième montre la cabine et ses passagers.
enum FlightCamKind { exterior, radar, cockpit, cabin }

/// Ce que montre une caméra : l'avion, sa peinture, le vol en cours.
class FlightCam {
  const FlightCam({
    required this.kind,
    required this.type,
    required this.livery,
    required this.year,
    required this.airline,
    required this.altitude,
    required this.speedKmh,
    this.from,
    this.to,
    this.progress = 0.4,
    this.minutes = 12,
    this.night = false,
    this.fill = 0.9,
    this.lines = const [],
    this.duree = seconds,
  });

  /// Ce que se disent le commandant, le copilote et la tour pendant la descente ; et la durée du plan.
  final List<TalkLine> lines;
  final double duree;

  final FlightCamKind kind;
  final AircraftType type;
  final Livery livery;
  final double year;
  final String airline;

  /// Altitude en pieds, vitesse sol en km/h.
  final double altitude, speedKmh;
  final Airport? from, to;

  /// Où en est le vol entre le départ et l'arrivée (0 à 1), et depuis combien de minutes il est parti.
  final double progress;
  final int minutes;
  final bool night;

  /// La cabine : de vide (0) à pleine (1).
  final double fill;

  static const seconds = 6.0;

  /// L'indicatif du vol : Chacha 243.
  static const callsign = 'CH243', radioName = 'Chacha 243';

  /// Une immatriculation congolaise (9Q-), propre au jeu.
  String get registration => '9Q-C${const {
        'dc3': 'DA', 'dc6': 'DF', 'b707': 'BS', 'caravelle': 'CV', 'dc10': 'DT', 'b747': 'LJ',
        'b737': 'BK', 'l1011': 'LT', 'b767': 'BR', 'a320': 'AL', 'atr72': 'AT', 'b787': 'DR',
      }[type.id] ?? 'HC'}';

  String code(Airport? a) {
    if (a == null) return '---';
    final c = cityPoints[a.city]?.$3 ?? '';
    return c.isNotEmpty ? c : a.city.substring(0, 3).toUpperCase();
  }

  /// Un poste de pilotage à écrans (années 1980 et après), ou à cadrans ronds.
  bool get glass => const {'a320', 'b767', 'b787', 'atr72', 'b737'}.contains(type.id) && year >= 1985;

  int get flightLevel => (altitude / 1000).round() * 10;

  Offset _ll(Airport? a, Offset fallback) {
    final c = a == null ? null : cityPoints[a.city];
    return c == null ? fallback : Offset(c.$1, c.$2);
  }

  /// Le poste de pilotage de ce vol : la position de l'avion, son cap, ses instruments.
  /// La nuit, l'avion est en approche, à 120 km de la ville : on voit ses lumières devant.
  CockpitData cockpit() {
    final from = _ll(this.from, const Offset(15.31, -4.32));
    var to = _ll(this.to, const Offset(27.48, -11.59));
    var toCode = this.to == null ? 'FBM' : code(this.to);
    if (Earth.km(from, to) < 150) {
      to = const Offset(27.48, -11.59);
      toCode = 'FBM';
    }
    final heading = Earth.bearing(from, to);
    final total = Earth.km(from, to);
    final Offset at;
    // La nuit, l'avion descend vers la ville : à 60 km, à 10 000 pieds, ses lumières remplissent le pare-brise.
    final approach = night && total > 200;
    if (approach) {
      at = Earth.move(to, -math.sin(heading) * 62, -math.cos(heading) * 62);
    } else {
      at = Offset.lerp(from, to, progress.clamp(0.1, 0.85))!;
    }
    final jet = !const {EngineLayout.twinProps, EngineLayout.fourProps}.contains(type.layout);
    final gs = speedKmh / 1.852;
    final left = Earth.km(at, to) / math.max(1, night ? 520 : speedKmh) * 60;
    return CockpitData(
      glass: glass,
      night: night,
      engines: switch (type.layout) {
        EngineLayout.fourProps || EngineLayout.fourJets => 4,
        EngineLayout.triJet => 3,
        _ => 2,
      },
      ias: approach ? 250 : (jet ? 268 + (type.seats % 17).toDouble() : 175),
      mach: approach || !jet ? 0 : (gs / 575).clamp(0.72, 0.86),
      altFt: approach ? 10000 : (jet ? altitude : math.min(altitude, 21000)),
      heading: heading,
      gs: approach ? 285 : gs,
      airbus: type.id == 'a320',
      toCode: toCode,
      at: at,
      dest: to,
      airports: [
        for (final e in cityPoints.entries)
          if (Earth.km(Offset(e.value.$1, e.value.$2), to) > 5)
            (e.value.$3.isEmpty ? e.key.substring(0, 3).toUpperCase() : e.value.$3, Offset(e.value.$1, e.value.$2)),
      ],
      utcMinutes: (night ? 21 * 60 + 40 : 13 * 60 + 5) + left.round(),
      fuelT: (type.seats * 0.09 + 4).clamp(4.0, 60.0),
    );
  }
}

/// La caméra à l'écran : un changement de plan pendant le vol. Elle s'ouvre en fondu et dure [FlightCam.seconds].
/// Le jeu ne s'arrête pas : les touchers passent à travers et pilotent l'avion, que la caméra suit.
class FlightCamView extends StatefulWidget {
  const FlightCamView({super.key, required this.cam, required this.onClose, this.pitch = _level});

  final FlightCam cam;
  final VoidCallback onClose;

  /// Le tangage de l'avion piloté, lu à chaque image (négatif = nez levé).
  final double Function() pitch;

  static double _level() => 0;

  @override
  State<FlightCamView> createState() => _FlightCamViewState();
}

class _FlightCamViewState extends State<FlightCamView> with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (widget.cam.duree * 1000).round()),
  )..forward();
  bool _closing = false;
  late final CockpitData _cockpit = widget.cam.cockpit();

  @override
  void initState() {
    super.initState();
    if (Earth.day == null) Earth.load().then((_) => mounted ? setState(() {}) : null);
    _clock.addStatusListener((s) {
      if (s == AnimationStatus.completed) _close();
    });
  }

  void _close() {
    if (_closing) return;
    _closing = true;
    widget.onClose();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cam = widget.cam;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _clock,
        builder: (_, _) {
          final s = _clock.value * cam.duree;
          final pitch = widget.pitch();
          final fade = (math.min(s / 0.5, (cam.duree - s) / 0.5)).clamp(0.0, 1.0);
          return Opacity(
            opacity: Curves.easeOut.transform(fade),
            child: Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(
                  painter: switch (cam.kind) {
                    FlightCamKind.exterior when Vues3D.pret =>
                      VuePainter((c, z) => Vues3D.dehors(c, z, s, cam.type, cam.livery, pitch)),
                    FlightCamKind.cockpit when Vues3D.pret => VuePainter((c, z) => Vues3D.cockpit(c, z, s, _cockpit, pitch)),
                    FlightCamKind.cabin when Vues3D.pret => VuePainter((c, z) => Vues3D.cabine(c, z, s, plein: cam.fill, grand: true)),
                    FlightCamKind.exterior || FlightCamKind.cabin => _ExteriorPainter(cam, s, pitch),
                    FlightCamKind.radar => _RadarPainter(cam, s),
                    FlightCamKind.cockpit => CockpitPainter(_cockpit, s, pitch: pitch),
                  },
                ),
                ..._labels(cam, s),
              ],
            ),
          );
        },
      ),
    );
  }

  double _in(double s, double at, [double d = 0.45]) => Curves.easeOutCubic.transform(((s - at) / d).clamp(0.0, 1.0));

  Widget _rise(double k, Widget child) =>
      Opacity(opacity: k, child: Transform.translate(offset: Offset(0, 16 * (1 - k)), child: child));

  /// La réplique du moment : qui parle, la phrase en lingala, puis en français.
  Widget _parole(FlightCam cam, double s) {
    final each = (cam.duree - 0.8) / cam.lines.length, i = ((s - 0.4) / each).floor().clamp(0, cam.lines.length - 1);
    final l = cam.lines[i], k = _in(s, 0.4 + i * each, 0.35);
    return Opacity(
      opacity: k,
      child: Transform.scale(
        scale: 0.92 + 0.08 * k,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 460),
          padding: const EdgeInsets.fromLTRB(18, 9, 18, 11),
          decoration: BoxDecoration(
            gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xF22F6BF0), Color(0xF21748C2)]),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 14, offset: Offset(0, 5))],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l.speaker.toUpperCase(), style: const TextStyle(color: Color(0xFFBFD4FF), fontSize: 10.5, fontWeight: FontWeight.w900, letterSpacing: 1.4)),
              const SizedBox(height: 2),
              Text(l.lingala, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFFFD84A), fontSize: 18, height: 1.15, fontWeight: FontWeight.w900)),
              if (l.french.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(l.french, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 13.5, height: 1.2, fontWeight: FontWeight.w700)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _labels(FlightCam cam, double s) {
    switch (cam.kind) {
      case FlightCamKind.exterior:
        return [
          Positioned(
            top: 18,
            right: 18,
            child: SafeArea(child: _rise(_in(s, 0.5), _pill(Icons.threesixty_rounded, 'VUE 360°'))),
          ),
          Positioned(
            top: 18,
            left: 18,
            child: SafeArea(
              child: _rise(
                _in(s, 0.8),
                Text(
                  '${cam.type.maker} ${cam.type.name}\n${cam.airline}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                    shadows: [Shadow(blurRadius: 8, color: Color(0x99001433))],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 34,
            left: 0,
            right: 0,
            child: Center(
              child: _rise(
                _in(s, 1.2),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: const [BoxShadow(color: Color(0x55001433), blurRadius: 14, offset: Offset(0, 4))],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${FlightCam.callsign} · ${cam.registration}',
                        style: const TextStyle(color: Color(0xFF3B4A66), fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(cam.code(cam.from), style: _route),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Icon(Icons.arrow_forward_rounded, color: ChachaColors.sky, size: 22),
                          ),
                          Text(cam.code(cam.to), style: _route),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ];
      case FlightCamKind.cabin:
        return [
          Positioned(
            top: 14,
            left: 16,
            child: SafeArea(
              child: _rise(
                _in(s, 0.4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _pill(Icons.airline_seat_recline_normal_rounded, 'Cabine', bg: const Color(0xCC10151F), fg: Colors.white),
                    const SizedBox(width: 8),
                    _live(s),
                  ],
                ),
              ),
            ),
          ),
        ];
      case FlightCamKind.radar:
        return [
          Positioned(
            top: 16,
            left: 16,
            child: SafeArea(
              child: _rise(
                _in(s, 0.3),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _pill(Icons.radar_rounded, 'Radar', bg: const Color(0xFF13294B), fg: Colors.white),
                    const SizedBox(width: 8),
                    _live(s),
                  ],
                ),
              ),
            ),
          ),
          Positioned(left: 14, bottom: 28, child: _rise(_in(s, 0.9, 0.6), _RadarCard(cam: cam))),
          const Positioned(
            right: 12,
            bottom: 8,
            child: Text(Earth.credit, style: TextStyle(color: Color(0x99FFFFFF), fontSize: 9.5, fontWeight: FontWeight.w600, shadows: [Shadow(blurRadius: 3)])),
          ),
        ];
      case FlightCamKind.cockpit:
        return [
          Positioned(
            top: 14,
            left: 16,
            child: SafeArea(
              child: _rise(
                _in(s, 0.4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _pill(Icons.flight_rounded, 'Cockpit', bg: const Color(0xCC10151F), fg: Colors.white),
                    const SizedBox(width: 8),
                    _live(s),
                  ],
                ),
              ),
            ),
          ),
          // La descente : l'équipage parle, et la carte du pays montre le trajet.
          if (cam.lines.isNotEmpty) ...[
            Positioned(
              top: 16,
              right: 16,
              child: SafeArea(child: _rise(_in(s, 0.5), _Trajet(cam: cam, k: _in(s, 0.8, cam.duree - 1.6)))),
            ),
            Positioned.fill(
              child: Align(
                alignment: const Alignment(0, 0.97),
                child: Padding(padding: const EdgeInsets.symmetric(horizontal: 120), child: _parole(cam, s)),
              ),
            ),
          ],
          // le bandeau du bas, comme à la télévision : l'indicatif, le niveau de vol, la vitesse, la route
          Positioned(
            left: 18,
            bottom: cam.lines.isEmpty ? 30 : null,
            top: cam.lines.isEmpty ? null : 62,
            child: _rise(
              _in(s, 1.2, 0.5),
              Container(
                padding: const EdgeInsets.fromLTRB(12, 7, 14, 8),
                decoration: BoxDecoration(
                  color: const Color(0xCC07090C),
                  borderRadius: BorderRadius.circular(4),
                  border: const Border(left: BorderSide(color: Color(0xFFE0262B), width: 3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${FlightCam.callsign} · ${cam.type.maker} ${cam.type.name} · ${cam.airline}',
                      style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 0.3),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_cockpit.altFt < 18000 ? '${(_cockpit.altFt / 1000).round()} 000 ft' : 'FL${_cockpit.altFt ~/ 1000}0'} · ${_cockpit.gs.round()} kt · ${cam.from == cam.to ? cam.code(cam.to) : '${cam.code(cam.from)} – ${_cockpit.toCode}'}${_cockpit.altFt < 18000 ? ' · approche de nuit' : ''}',
                      style: const TextStyle(color: Color(0xFFB9C4D2), fontSize: 11.5, fontWeight: FontWeight.w600, letterSpacing: 0.3),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Positioned(
            right: 12,
            bottom: 8,
            child: Text(Earth.credit, style: TextStyle(color: Color(0x99FFFFFF), fontSize: 9.5, fontWeight: FontWeight.w600, shadows: [Shadow(blurRadius: 3)])),
          ),
        ];
    }
  }

  static const _route = TextStyle(color: Color(0xFF0B1B3A), fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 0.5);

  Widget _pill(IconData icon, String text, {Color bg = Colors.white, Color fg = ChachaColors.skyDeep}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(22),
      boxShadow: const [BoxShadow(color: Color(0x44001433), blurRadius: 10, offset: Offset(0, 3))],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: fg, size: 20),
        const SizedBox(width: 7),
        Text(text, style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 0.4)),
      ],
    ),
  );

  Widget _live(double s) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(color: const Color(0xFFE0262B), borderRadius: BorderRadius.circular(6)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Opacity(
          opacity: (s * 2).floor().isEven ? 1 : 0.3,
          child: const Icon(Icons.circle, color: Colors.white, size: 9),
        ),
        const SizedBox(width: 5),
        const Text('EN DIRECT', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 0.6)),
      ],
    ),
  );
}

// =====================================================================================================
// 1. Dehors : la caméra fait le tour de l'avion, au-dessus de la mer de nuages et de la forêt.
// =====================================================================================================
class _ExteriorPainter extends CustomPainter {
  _ExteriorPainter(this.cam, this.s, this.pitch);
  final FlightCam cam;
  final double s, pitch;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    // Un tour complet en un peu plus que la durée : on commence de trois quarts avant, comme sur une affiche.
    final yaw = 0.7 + s * 2 * math.pi / 10.5;
    final elev = 0.1 + 0.08 * math.sin(s * 0.55 + 0.4);
    final focal = math.min(w, h) * 1.55;
    final horizon = h * 0.5 - focal * math.tan(elev) * 0.62;

    // Le ciel
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, Offset(0, horizon), const [Color(0xFF1E6FE0), Color(0xFF8CCBFF), Color(0xFFDDF0FF)], const [0, 0.75, 1]),
    );
    // Le soleil : fixe dans le monde, il passe d'un côté à l'autre quand la caméra tourne.
    final sunX = w / 2 + focal * math.tan(_wrap(1.9 - yaw)) * 0.5;
    if (_wrap(1.9 - yaw).abs() < 1.2) {
      final sp = Offset(sunX, horizon - h * 0.28);
      canvas.drawCircle(sp, h * 0.4, Paint()..shader = ui.Gradient.radial(sp, h * 0.4, const [Color(0x99FFF4D6), Color(0x00FFF4D6)]));
      canvas.drawCircle(sp, h * 0.05, Paint()..color = const Color(0xFFFFFBEA));
    }
    // Sous l'horizon : la forêt, et la mer de nuages par-dessus.
    final below = Rect.fromLTRB(0, horizon, w, h);
    canvas.drawRect(
      below,
      Paint()..shader = ui.Gradient.linear(below.topLeft, below.bottomLeft, const [Color(0xFFB8D2D8), Color(0xFF4C7A57), Color(0xFF2C5A38)], const [0, 0.25, 1]),
    );
    // le fleuve qui serpente dans la forêt
    final river = Path();
    final rx = -_wrap(yaw - 0.5) * focal * 0.5 + w / 2;
    for (var i = 0; i <= 24; i++) {
      final k = i / 24;
      final y = horizon + (h - horizon) * k;
      final x = rx + math.sin(k * 5 + 1) * w * 0.12 * (0.2 + k) + (k - 0.5) * w * 0.3;
      i == 0 ? river.moveTo(x, y) : river.lineTo(x, y);
    }
    canvas.drawPath(
      river,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = h * 0.025
        ..color = const Color(0xFF8DB9C9)
        ..strokeCap = StrokeCap.round,
    );
    // La mer de nuages : des amas aplatis, plus gros près de la caméra. Ils glissent quand la caméra tourne.
    final rng = math.Random(7);
    for (var row = 0; row < 9; row++) {
      final k = row / 8;
      final y = horizon + (h - horizon) * (0.02 + k * k * 1.0);
      final r = h * (0.012 + 0.09 * k * k);
      final n = 7 + (5 * (1 - k)).round();
      final shift = (yaw * focal * 0.5) % (w * 1.6);
      for (var j = 0; j < n; j++) {
        if (rng.nextDouble() < 0.22) continue;
        final x0 = (j / n) * w * 1.6 + rng.nextDouble() * w * 0.1;
        final x = (x0 - shift) % (w * 1.6) - w * 0.3;
        final rr = r * (0.8 + rng.nextDouble() * 0.6);
        // l'ombre du nuage sur la forêt
        canvas.drawOval(Rect.fromCenter(center: Offset(x + rr * 0.3, y + rr * 0.55), width: rr * 5.2, height: rr * 1.3), Paint()..color = const Color(0x2A0B2A16));
        final puffs = 4 + rng.nextInt(3);
        for (var q = 0; q < puffs; q++) {
          final px = x + (q - puffs / 2) * rr * 0.85 + rng.nextDouble() * rr * 0.3;
          final pr = rr * (0.55 + 0.5 * math.sin(math.pi * (q + 0.5) / puffs));
          final c = Offset(px, y - pr * 0.35);
          final rect = Rect.fromCenter(center: c, width: pr * 2.3, height: pr * 1.45);
          canvas.drawOval(
            rect,
            Paint()..shader = ui.Gradient.linear(rect.topCenter, rect.bottomCenter, const [Colors.white, Color(0xFFF4F8FD), Color(0xFFB9CCE2)], const [0, 0.55, 1]),
          );
        }
      }
    }
    // Un voile de brume à l'horizon
    canvas.drawRect(
      Rect.fromLTRB(0, horizon - h * 0.05, w, horizon + h * 0.08),
      Paint()..shader = ui.Gradient.linear(Offset(0, horizon - h * 0.05), Offset(0, horizon + h * 0.08), const [Color(0x00EAF5FF), Color(0xCCEAF5FF), Color(0x00EAF5FF)], const [0, 0.45, 1]),
    );
    // L'avion
    final model = Plane3D.of(cam.type, cam.livery);
    model.paint(
      canvas,
      // L'avion suit les commandes : il lève le nez et monte dans l'image quand on monte, et l'inverse.
      Offset(w / 2, h * 0.5 + pitch * h * 0.35 + math.sin(s * 1.3) * h * 0.01),
      focal,
      yaw: yaw,
      elevation: elev,
      distance: 1.45,
      bank: 0.04 * math.sin(s * 0.7),
      pitch: -pitch * 0.9,
      spin: s * 38,
    );
  }

  static double _wrap(double a) => (a + math.pi) % (2 * math.pi) - math.pi;

  @override
  bool shouldRepaint(_ExteriorPainter old) => old.s != s || old.pitch != pitch || old.cam != cam;
}

// =====================================================================================================
// 2. Le radar : la carte du Congo, la route du vol, les autres avions.
// =====================================================================================================
class _RadarPainter extends CustomPainter {
  _RadarPainter(this.cam, this.s);
  final FlightCam cam;
  final double s;

  static const _lon0 = 11.0, _lon1 = 32.5, _lat0 = -14.0, _lat1 = 6.5;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..shader = ui.Gradient.radial(Offset(w * 0.55, h * 0.4), w * 0.8, const [Color(0xFF14325A), Color(0xFF07152B)]),
    );
    // la grille des méridiens
    final grid = Paint()
      ..color = const Color(0x1A8FB8FF)
      ..strokeWidth = 1;
    final from = _pt(cam.from), to = _pt(cam.to);
    final k = Curves.easeInOut.transform((s / FlightCam.seconds).clamp(0.0, 1.0));
    final plane = (from != null && to != null) ? Offset.lerp(from, to, cam.progress + 0.04 * k)! : const Offset(22, -3);
    // La carte remplit l'écran, puis se rapproche doucement de l'avion.
    final base = math.min((w - 440) / (_lon1 - _lon0 - 2), h / (_lat1 - _lat0)) * 0.9;
    final zoom = base * (1 + 0.12 * k);
    final center = Offset.lerp(const Offset(21.5, -3.8), plane, 0.25 * k)!;
    Offset map(Offset ll) => Offset(440 + (w - 440) / 2 + (ll.dx - center.dx) * zoom, h * 0.47 - (ll.dy - center.dy) * zoom);
    final border = Path()..addPolygon([for (final (x, y) in drcBorder) map(Offset(x, y))], true);
    final sat = Earth.day;
    if (sat != null) {
      // La vraie Terre vue de l'espace (NASA), un peu assombrie pour que la route et les avions se lisent.
      final dst = Rect.fromPoints(map(const Offset(Earth.lon0, Earth.lat1)), map(const Offset(Earth.lon1, Earth.lat0)));
      canvas.drawImageRect(sat, Rect.fromLTWH(0, 0, sat.width.toDouble(), sat.height.toDouble()), dst,
          Paint()..filterQuality = FilterQuality.medium);
      canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0x52000814));
      canvas.drawPath(
        Path.combine(PathOperation.difference, Path()..addRect(Offset.zero & size), border),
        Paint()..color = const Color(0x40000814),
      );
    } else {
      for (var lon = 10; lon <= 34; lon += 2) {
        canvas.drawLine(map(Offset(lon.toDouble(), -16)), map(Offset(lon.toDouble(), 8)), grid);
      }
      canvas.drawPath(border, Paint()..color = const Color(0xFF1C4372));
    }
    // la frontière, fine comme sur les vraies cartes
    canvas.drawPath(
      border,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = const Color(0x66000000),
    );
    canvas.drawPath(
      border,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = const Color(0xCCF2EEE0),
    );
    // les villes
    for (final e in cityPoints.entries) {
      final p = map(Offset(e.value.$1, e.value.$2));
      final key = e.key == cam.from?.city || e.key == cam.to?.city;
      canvas.drawCircle(p, key ? 4.5 : 2.6, Paint()..color = key ? Colors.white : const Color(0x99FFFFFF));
      final name = airports.where((a) => a.city == e.key).firstOrNull?.cityAt(cam.year) ?? e.key;
      _text(canvas, name, p + const Offset(6, -7), key ? 12 : 10,
          key ? Colors.white : const Color(0xDDEFF4FA), key ? FontWeight.w800 : FontWeight.w600);
    }
    // les autres avions, en jaune
    final rng = math.Random(cam.year.floor());
    for (var i = 0; i < 6; i++) {
      final a = Offset(13 + rng.nextDouble() * 17, -12 + rng.nextDouble() * 16);
      final hdg = rng.nextDouble() * math.pi * 2;
      final p = a + Offset(math.cos(hdg), math.sin(hdg)) * (s * 0.12);
      _plane(canvas, map(p), -hdg + math.pi / 2, 9, const Color(0xFFFFC21A));
    }
    // La route du vol : déjà faite en bleu plein, le reste en pointillés.
    if (from != null && to != null) {
      final a = map(from), b = map(to), p = map(plane);
      canvas.drawLine(
        a,
        p,
        Paint()
          ..strokeWidth = 3.2
          ..color = const Color(0xFF3D8BFF)
          ..strokeCap = StrokeCap.round,
      );
      final d = b - p;
      final n = (d.distance / 10).floor();
      for (var i = 0; i < n; i += 2) {
        canvas.drawLine(
          p + d * (i / n),
          p + d * ((i + 1) / n),
          Paint()
            ..strokeWidth = 2.4
            ..color = const Color(0x993D8BFF),
        );
      }
      final hdg = math.atan2(-(b - a).dy, (b - a).dx);
      final pulse = (s % 1.6) / 1.6;
      canvas.drawCircle(p, 14 + 26 * pulse, Paint()..color = Color.fromRGBO(61, 139, 255, 0.35 * (1 - pulse)));
      _plane(canvas, p, -hdg + math.pi / 2, 17, const Color(0xFF8FC3FF), glow: true);
    }
  }

  Offset? _pt(Airport? a) {
    final c = a == null ? null : cityPoints[a.city];
    return c == null ? null : Offset(c.$1, c.$2);
  }

  void _text(Canvas c, String s, Offset at, double size, Color color, FontWeight wt) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontWeight: wt,
          fontFamily: 'Roboto',
          shadows: const [Shadow(blurRadius: 3, color: Color(0xE6000000)), Shadow(blurRadius: 1, color: Color(0xFF000000))],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, at);
  }

  /// Un petit avion vu de dessus, le nez vers [angle] (0 = vers le haut de l'écran).
  void _plane(Canvas c, Offset p, double angle, double size, Color color, {bool glow = false}) {
    c.save();
    c.translate(p.dx, p.dy);
    c.rotate(angle);
    final s = size;
    final path = Path()
      ..moveTo(0, -s)
      ..lineTo(s * 0.14, -s * 0.6)
      ..lineTo(s * 0.14, -s * 0.15)
      ..lineTo(s, s * 0.25)
      ..lineTo(s, s * 0.42)
      ..lineTo(s * 0.14, s * 0.18)
      ..lineTo(s * 0.12, s * 0.7)
      ..lineTo(s * 0.4, s * 0.92)
      ..lineTo(s * 0.4, s)
      ..lineTo(0, s * 0.88)
      ..lineTo(-s * 0.4, s)
      ..lineTo(-s * 0.4, s * 0.92)
      ..lineTo(-s * 0.12, s * 0.7)
      ..lineTo(-s * 0.14, s * 0.18)
      ..lineTo(-s, s * 0.42)
      ..lineTo(-s, s * 0.25)
      ..lineTo(-s * 0.14, -s * 0.15)
      ..lineTo(-s * 0.14, -s * 0.6)
      ..close();
    if (glow) c.drawPath(path, Paint()..color = color.withValues(alpha: 0.6)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    c.drawPath(path, Paint()..color = color);
    c.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x66000000),
    );
    c.restore();
  }

  @override
  bool shouldRepaint(_RadarPainter old) => old.s != s || old.cam != cam;
}

/// La fiche du vol, en bas du radar.
class _RadarCard extends StatelessWidget {
  const _RadarCard({required this.cam});
  final FlightCam cam;

  @override
  Widget build(BuildContext context) {
    const label = TextStyle(color: Color(0xFF8EA3C4), fontSize: 9.5, fontWeight: FontWeight.w700, letterSpacing: 0.6);
    const value = TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800);
    final left = ((1 - cam.progress) * cam.minutes / math.max(0.05, cam.progress)).round().clamp(3, 180);
    String ft(double v) {
      final r = (v / 100).round() * 100;
      final s = r.toString();
      return s.length > 3 ? '${s.substring(0, s.length - 3)} ${s.substring(s.length - 3)}' : s;
    }

    return Container(
      width: 400,
      decoration: BoxDecoration(
        color: const Color(0xEE0E1626),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x33FFFFFF)),
        boxShadow: const [BoxShadow(color: Color(0x88000000), blurRadius: 16)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 9, 12, 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text(FlightCam.callsign,
                    style: TextStyle(color: ChachaColors.yellow, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 0.4)),
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text('/${cam.registration}', style: const TextStyle(color: Color(0xFFB8C6DC), fontSize: 11)),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(color: const Color(0xFFE0262B), borderRadius: BorderRadius.circular(5)),
                  child: const Text('EN DIRECT', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
            child: Text(cam.airline, style: const TextStyle(color: Color(0xFFD8E2F2), fontSize: 12, fontWeight: FontWeight.w600)),
          ),
          Container(height: 1, color: const Color(0x22FFFFFF)),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Row(
              children: [
                Expanded(
                  flex: 6,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          _end(cam.code(cam.from), cam.from?.cityAt(cam.year) ?? ''),
                          const Spacer(),
                          Container(
                            width: 26,
                            height: 26,
                            decoration: const BoxDecoration(color: ChachaColors.yellow, shape: BoxShape.circle),
                            child: const Icon(Icons.flight_rounded, color: Color(0xFF0B1B3A), size: 17),
                          ),
                          const Spacer(),
                          _end(cam.code(cam.to), cam.to?.cityAt(cam.year) ?? '', right: true),
                        ],
                      ),
                      const SizedBox(height: 7),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: cam.progress,
                          minHeight: 4,
                          backgroundColor: const Color(0x33FFFFFF),
                          valueColor: const AlwaysStoppedAnimation(ChachaColors.yellow),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Text('Parti il y a ${cam.minutes} min', style: label),
                          const Spacer(),
                          Text('Arrivée dans $left min', style: label),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(width: 1, height: 64, margin: const EdgeInsets.symmetric(horizontal: 12), color: const Color(0x22FFFFFF)),
                Expanded(
                  flex: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('ALTITUDE', style: label),
                      Text('${ft(cam.altitude)} ft', style: value),
                      const SizedBox(height: 5),
                      const Text('VITESSE SOL', style: label),
                      Text('${cam.speedKmh.round()} km/h', style: value),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(height: 1, color: const Color(0x22FFFFFF)),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
            child: Row(
              children: [
                Text('${cam.type.maker} ${cam.type.name}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                const Spacer(),
                Text('IMMAT. ${cam.registration}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _end(String code, String city, {bool right = false}) => Column(
    crossAxisAlignment: right ? CrossAxisAlignment.end : CrossAxisAlignment.start,
    children: [
      Text(code, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
      Text(city.toUpperCase(), style: const TextStyle(color: Color(0xFF8EA3C4), fontSize: 9, fontWeight: FontWeight.w700)),
    ],
  );
}

/// La carte du pays pendant la descente : d'où l'on vient, où l'on se pose, et le retour à Kinshasa en 2027.
class _Trajet extends StatelessWidget {
  const _Trajet({required this.cam, required this.k});

  final FlightCam cam;
  final double k;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(10, 7, 10, 8),
    decoration: BoxDecoration(
      color: const Color(0xD90B1A38),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFF6FA0FF), width: 1.5),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(size: const Size(150, 138), painter: _TrajetPainter(cam, k)),
        const SizedBox(height: 4),
        Text(
          cam.from == null || cam.from == cam.to ? 'Arrivée à ${cam.to?.cityAt(cam.year)}' : '${cam.from!.cityAt(cam.year)} → ${cam.to?.cityAt(cam.year)}',
          style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w900),
        ),
        const Text('Retour à Kinshasa le 30 juin 2027', style: TextStyle(color: Color(0xFFFFD84A), fontSize: 9.5, fontWeight: FontWeight.w800)),
      ],
    ),
  );
}

class _TrajetPainter extends CustomPainter {
  _TrajetPainter(this.cam, this.k);

  final FlightCam cam;
  final double k;

  @override
  void paint(Canvas c, Size z) {
    Offset p((double, double) g) => Offset((g.$1 - 12) / 19.8 * z.width, (5.6 - g.$2) / 19.2 * z.height);
    Path ligne(List<(double, double)> l) {
      final q = Path()..moveTo(p(l.first).dx, p(l.first).dy);
      for (final g in l.skip(1)) {
        q.lineTo(p(g).dx, p(g).dy);
      }
      return q;
    }

    final pays = ligne(drcBorder)..close();
    c.drawPath(pays, Paint()..color = const Color(0xFF2E7D46));
    c.drawPath(ligne(congoRiver), Paint()..color = const Color(0xFF63B9F2)..strokeWidth = 2..style = PaintingStyle.stroke);
    c.drawPath(pays, Paint()..color = const Color(0xFFD9F2DF)..strokeWidth = 1.4..style = PaintingStyle.stroke);
    (double, double)? ou(Airport? x) => switch (cityPoints[x?.city]) {
      final g? => (g.$1, g.$2),
      _ => null,
    };
    final a = ou(cam.from), b = ou(cam.to);
    if (b == null) return;
    final fin = p(b), debut = a == null || a == b ? fin : p(a);
    final milieu = Offset((debut.dx + fin.dx) / 2, math.min(debut.dy, fin.dy) - 16);
    Offset en(double q) => Offset.lerp(Offset.lerp(debut, milieu, q), Offset.lerp(milieu, fin, q), q)!;
    for (var i = 0; i < 18; i++) {
      c.drawLine(en(i / 18), en((i + 0.55) / 18), Paint()..color = const Color(0xFFFFD84A)..strokeWidth = 2);
    }
    c.drawCircle(debut, 3.5, Paint()..color = Colors.white);
    c.drawCircle(fin, 5 + 3 * k, Paint()..color = const Color(0x66E0262B));
    c.drawCircle(fin, 4, Paint()..color = const Color(0xFFE0262B));
    c.drawCircle(en(k), 4.2, Paint()..color = Colors.white);
    c.drawCircle(en(k), 2.6, Paint()..color = const Color(0xFF1748C2));
  }

  @override
  bool shouldRepaint(_TrajetPainter o) => o.k != k;
}
