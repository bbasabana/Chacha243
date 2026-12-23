import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/aircraft_types.dart';
import '../data/eras.dart';
import '../game/reminders.dart';
import '../game/chacha_game.dart';
import '../painting/aircraft_painter.dart';
import '../trois_d/vues.dart';
import '../theme/chacha_colors.dart';
import 'glass.dart';
import 'home_screen.dart';

/// Une explication au lancement : « Continuer » la retire pour de bon, « Passer » la laisse revenir.
class Onboarding {
  Onboarding._();

  static const _done = 'onboarding_done';

  static bool pending = false;

  static Future<void> load() async {
    pending = !((await SharedPreferences.getInstance()).getBool(_done) ?? false);
  }

  static Future<void> finish() async {
    pending = false;
    await (await SharedPreferences.getInstance()).setBool(_done, true);
  }
}

/// Le film d'ouverture, en cinq plans :
/// l'aube sur Kinshasa le 30 juin 1960, le décollage de N'djili, le voyage (les années défilent, les avions
/// changent, les médaillons d'histoire viennent à l'avion), l'esquive des avions de guerre, puis l'arrivée
/// le 30 juin 2027 : « Pilo Pilo teleka ».
const _dawn = 0.0, _takeoff = 3.2, _journey = 6.4, _war = 10.4, _arrival = 12.8, _end = 15.6;

/// Sans un geste, le film reprend après quelques secondes sur le dernier plan.
const _replayAfter = 8.0;

const _ink = Color(0xFF0B1B3A);

double _clamp01(double x) => x.clamp(0.0, 1.0);
double _ease(double x) => 1 - math.pow(1 - _clamp01(x), 3).toDouble();
double _smooth(double x) {
  final v = _clamp01(x);
  return v * v * (3 - 2 * v);
}

double _inOut(double x) {
  final v = _clamp01(x);
  return v < 0.5 ? 4 * v * v * v : 1 - math.pow(-2 * v + 2, 3) / 2;
}

/// Apparition puis disparition entre [from] et [to], avec [fade] secondes de fondu.
double _window(double s, double from, double to, [double fade = 0.45]) =>
    math.min(_smooth((s - from) / fade), 1 - _smooth((s - to + fade) / fade));

/// L'année affichée pendant le voyage, de 1960 à 2027.
double _yearAt(double s) => 1960 + 67 * _inOut((s - _journey) / (_war - _journey + 1.4));

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(vsync: this, duration: const Duration(seconds: 60));
  ui.Image? _skyline;
  final _photos = <ui.Image>[];
  bool _shook = false, _leaving = false;

  static const _medals = [
    'assets/photos/patrice-lumumba.jpg',
    'assets/photos/lovanium-1969.jpg',
    'assets/photos/mazembe-inter-2010.jpg',
    'assets/photos/jeux-francophonie-2023.jpg',
  ];

  double get _s => _clock.value * 60;

  @override
  void initState() {
    super.initState();
    _clock.addListener(_watch);
    _load();
    _demarre();
  }

  /// Le film commence quand les décors 3D sont là ; un téléphone lent n'attend jamais plus de trois secondes.
  Future<void> _demarre() async {
    if (!Vues3D.pret && Decor3D.actif) {
      await Future.any([Decor3D.prepare(), _attente = Future<void>.delayed(const Duration(seconds: 3))]);
    }
    if (mounted) _clock.forward();
  }

  // ignore: unused_field
  Future<void>? _attente;

  Future<ui.Image> _image(String path, {int? width}) async {
    final data = await rootBundle.load(path);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List(), targetWidth: width);
    return (await codec.getNextFrame()).image;
  }

  Future<void> _load() async {
    try {
      final sky = await _image('assets/scenery/kinshasa-skyline.png');
      final photos = [for (final p in _medals) await _image(p, width: 220)];
      if (!mounted) return;
      setState(() {
        _skyline = sky;
        _photos.addAll(photos);
      });
    } catch (_) {}
  }

  void _watch() {
    final s = _s;
    // Le frôlement d'un avion de guerre se sent dans la main.
    if (!_shook && s >= _war + 1.1) {
      _shook = true;
      HapticFeedback.mediumImpact();
    }
    if (!_leaving && s >= _end + _replayAfter) {
      _shook = false;
      _clock.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  void _leave() {
    if (_leaving) return;
    _leaving = true;
    if (!kIsWeb) Reminders.askIfDue();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, a, _) => FadeTransition(opacity: a, child: const HomeScreen()),
      ),
    );
  }

  void _continue() {
    Onboarding.finish();
    _leave();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _ink,
      body: AnimatedBuilder(
        animation: _clock,
        builder: (_, _) {
          final s = _s;
          final done = _smooth((s - _arrival - 1.2) / 0.6);
          return Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(painter: _FilmPainter(s, _skyline, _photos)),
              // Plan 1 : la date, puis la mission en lingala
              _Title(
                s: s,
                from: _dawn + 0.3,
                to: _takeoff + 0.4,
                over: '30 JUIN 1960',
                title: 'Yo nde PILOTE !',
                under: 'Mema biso na 30 juin 1960 ti 30 juin 2027',
              ),
              // Plan 2 : le décollage
              _Chip(s: s, from: _takeoff + 0.5, to: _journey + 0.2, text: 'N\'djili · Léopoldville · décollage'),
              // Plan 3 : les années qui défilent
              _YearCounter(s: s),
              _Chip(s: s, from: _journey + 0.6, to: _war, text: 'Attrape les médaillons d\'histoire', icon: '🏅'),
              // Plan 4 : la guerre
              _Chip(
                s: s,
                from: _war + 0.2,
                to: _arrival,
                text: 'Évite les avions de guerre',
                icon: '⚠️',
                colors: GamePanel.war,
                edge: GamePanel.warEdge,
              ),
              // Plan 5 : l'arrivée
              _Title(
                s: s,
                from: _arrival + 0.2,
                to: 1e9,
                over: '30 JUIN 2027 · KINSHASA',
                title: 'PILO PILO TELEKA',
                under: 'Deviens un vrai PiloPilo',
                top: true,
              ),
              if (done > 0)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 22,
                  child: SafeArea(
                    child: Opacity(
                      opacity: done,
                      child: Transform.translate(
                        offset: Offset(0, 24 * (1 - done)),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            GlassButton(
                              onTap: done > 0.5 ? _leave : null,
                              radius: 999,
                              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                              child: const Text('Passer'),
                            ),
                            const SizedBox(width: 14),
                            GlassButton(
                              onTap: done > 0.5 ? _continue : null,
                              tint: const Color(0xFFCE1021),
                              radius: 999,
                              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('Continuer'),
                                  SizedBox(width: 6),
                                  Icon(Icons.flight_takeoff_rounded, color: Colors.white, size: 22),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              else
                Positioned(
                  right: 18,
                  bottom: 16,
                  child: SafeArea(
                    child: GlassButton(
                      onTap: _leave,
                      radius: 999,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Passer', style: TextStyle(fontSize: 15)),
                          SizedBox(width: 4),
                          Icon(Icons.skip_next_rounded, color: Colors.white, size: 22),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Un titre de plan : la date en petites capitales, le titre qui arrive en grandissant, une ligne dessous.
class _Title extends StatelessWidget {
  const _Title({
    required this.s,
    required this.from,
    required this.to,
    required this.over,
    required this.title,
    required this.under,
    this.top = false,
  });

  final double s, from, to;
  final String over, title, under;
  final bool top;

  @override
  Widget build(BuildContext context) {
    final o = _window(s, from, to);
    if (o <= 0) return const SizedBox.shrink();
    final k = _ease((s - from) / 0.7);
    final k2 = _ease((s - from - 0.35) / 0.7);
    final k3 = _ease((s - from - 0.7) / 0.7);
    return Align(
      alignment: Alignment(0, top ? -0.55 : -0.42),
      child: Opacity(
        opacity: o,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Opacity(
              opacity: k,
              child: Text(
                over,
                style: TextStyle(
                  color: ChachaColors.yellow,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2 + 6 * (1 - k),
                  shadows: const [Shadow(color: Color(0x88000F3A), blurRadius: 8)],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Transform.scale(
              scale: 0.7 + 0.3 * k2,
              child: Opacity(
                opacity: k2,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 40,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    shadows: [
                      Shadow(color: Color(0xFF0B2A7E), offset: Offset(0, 4)),
                      Shadow(color: Color(0x88000F3A), blurRadius: 16, offset: Offset(0, 6)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Transform.translate(
              offset: Offset(0, 12 * (1 - k3)),
              child: Opacity(
                opacity: k3,
                child: Text(
                  under,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    shadows: [Shadow(color: Color(0x88000F3A), blurRadius: 8, offset: Offset(0, 2))],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Une étiquette de jeu qui glisse du haut : ce qu'il faut faire dans ce plan.
class _Chip extends StatelessWidget {
  const _Chip({
    required this.s,
    required this.from,
    required this.to,
    required this.text,
    this.icon,
    this.colors = GamePanel.blue,
    this.edge = GamePanel.blueEdge,
  });

  final double s, from, to;
  final String text;
  final String? icon;
  final List<Color> colors;
  final Color edge;

  @override
  Widget build(BuildContext context) {
    final o = _window(s, from, to, 0.35);
    if (o <= 0) return const SizedBox.shrink();
    final k = Curves.easeOutBack.transform(_clamp01((s - from) / 0.5));
    return Positioned(
      top: 18,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Center(
          child: Opacity(
            opacity: o,
            child: Transform.translate(
              offset: Offset(0, -30 * (1 - k)),
              child: GamePanel(
                colors: colors,
                edge: edge,
                padding: const EdgeInsets.fromLTRB(16, 8, 18, 9),
                child: Text(
                  icon == null ? text : '$icon  $text',
                  style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Le compteur des années, gros et doré, qui file de 1960 à 2027 pendant le voyage.
class _YearCounter extends StatelessWidget {
  const _YearCounter({required this.s});

  final double s;

  @override
  Widget build(BuildContext context) {
    final o = _window(s, _journey + 0.2, _arrival + 0.1, 0.4);
    if (o <= 0) return const SizedBox.shrink();
    final year = _yearAt(s).floor().clamp(1960, 2027);
    final pulse = 1 + 0.06 * math.max(0.0, math.sin((s - _journey) * 9));
    return Align(
      alignment: const Alignment(0, -0.5),
      child: Opacity(
        opacity: o,
        child: Transform.scale(
          scale: pulse,
          child: Text(
            '$year',
            style: const TextStyle(
              color: ChachaColors.yellow,
              fontSize: 64,
              height: 1,
              fontWeight: FontWeight.w900,
              fontFeatures: [FontFeature.tabularFigures()],
              shadows: [
                Shadow(color: Color(0xFF8A4E00), offset: Offset(0, 5)),
                Shadow(color: Color(0x88000F3A), blurRadius: 18, offset: Offset(0, 8)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tout ce qui bouge : le ciel qui change d'heure et d'époque, la ville, la piste, l'avion, les médaillons,
/// les avions de guerre.
class _FilmPainter extends CustomPainter {
  _FilmPainter(this.s, this.skyline, this.photos);

  final double s;
  final ui.Image? skyline;
  final List<ui.Image> photos;

  /// Les avions du voyage, avec l'année où chacun prend la suite.
  static final _fleet = [
    (1960.0, aircraftById('dc6')),
    (1966.0, aircraftById('b707')),
    (1974.0, aircraftById('b747')),
    (1999.0, aircraftById('b767')),
    (2015.8, aircraftById('a320')),
    (2026.0, aircraftById('b787')),
  ];

  static const _dawnSky = [Color(0xFF0E2A5C), Color(0xFF3B6FB6), Color(0xFFF3A86B), Color(0xFFFFD9A0)];
  static const _daySky = [Color(0xFF1D7BF5), Color(0xFF4B9FFF), Color(0xFFA9D3FF), Color(0xFFEEF6FF)];
  static const _warSky = [Color(0xFF3A1020), Color(0xFF7A2030), Color(0xFFC0503A), Color(0xFFE8A080)];
  static const _goldSky = [Color(0xFF1B3B8C), Color(0xFF5A6FD0), Color(0xFFF6A35B), Color(0xFFFFE0A3)];

  List<Color> _mix(List<Color> a, List<Color> b, double k) => [
    for (var i = 0; i < a.length; i++) Color.lerp(a[i], b[i], k)!,
  ];

  /// Jusqu'où la caméra est montée : 0 sur la piste, 1 en plein ciel.
  double get _climb => _smooth((s - _takeoff - 1.2) / 1.8) * (1 - _smooth((s - _arrival - 0.3) / 2.2) * 0.85);

  /// La vitesse du décor (nuages, traits de vitesse, piste).
  double get _speed => 0.2 + _smooth((s - _takeoff) / 1.6) * 1.4 - _smooth((s - _arrival - 0.6) / 1.6) * 1.0;

  /// Le temps du décor : il avance plus vite quand l'avion va vite.
  double get _travel => s * 0.2 + math.max(0, s - _takeoff) * 1.1 - math.max(0, s - _arrival - 0.6) * 0.8;

  @override
  void paint(Canvas c, Size z) {
    final all = Offset.zero & z;
    // La caméra s'approche doucement tout le long du film.
    c.save();
    final zoom = 1.04 + 0.04 * math.sin(s * 0.35);
    c.translate(z.width / 2, z.height / 2);
    c.scale(zoom);
    c.translate(-z.width / 2, -z.height / 2);

    var sky = _mix(_dawnSky, _daySky, _smooth((s - _takeoff) / 2.0));
    sky = _mix(sky, _warSky, _window(s, _war, _arrival + 0.2, 0.6) * 0.85);
    sky = _mix(sky, _goldSky, _smooth((s - _arrival) / 1.4));
    c.drawRect(
      all.inflate(40),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: sky,
          // En 3D, l'horizon est plus haut : la lumière de l'aube descend jusqu'à lui.
          stops: [
            for (final (haut, sol) in const [(0.0, 0.0), (0.38, 0.14), (0.7, 0.30), (1.0, 0.40)])
              Vues3D.pret ? sol + (haut - sol) * _climb : haut,
          ],
        ).createShader(all),
    );
    _sun(c, z);
    if (Vues3D.pret) {
      _film3D(c, z);
      _speedLines(c, z);
      _medals(c, z);
    } else {
      _clouds(c, z, back: true);
      _city(c, z);
      _runway(c, z);
      _speedLines(c, z);
      _jets(c, z);
      _plane(c, z);
      _medals(c, z);
      _clouds(c, z, back: false);
    }
    c.restore();

    // Le bord rouge qui bat pendant la guerre, et le voile sombre des coins
    final war = _window(s, _war, _arrival, 0.5);
    c.drawRect(
      all,
      Paint()
        ..shader = RadialGradient(
          radius: 0.9,
          colors: [
            Colors.transparent,
            Color.lerp(const Color(0x66000814), const Color(0xAAB3101F), war * (0.6 + 0.4 * math.sin(s * 8)))!,
          ],
          stops: const [0.6, 1],
        ).createShader(all),
    );
  }

  void _sun(Canvas c, Size z) {
    final rise = _smooth(s / 3);
    final at = Offset(z.width * 0.78, z.height * (0.62 - 0.3 * rise + 0.25 * _climb));
    final r = z.height * 0.11;
    c.drawCircle(
      at,
      r * 3,
      Paint()
        ..shader = RadialGradient(
          colors: [const Color(0x88FFE7A8), const Color(0x00FFE7A8)],
        ).createShader(Rect.fromCircle(center: at, radius: r * 3)),
    );
    c.drawCircle(at, r, Paint()..color = const Color(0xFFFFF1C4));
  }

  void _clouds(Canvas c, Size z, {required bool back}) {
    final layers = back ? const [(0.14, 0.16, 0.05), (0.3, 0.12, 0.08)] : const [(0.7, 0.22, 0.22)];
    for (final (i, (y, r, speed)) in layers.indexed) {
      for (var n = 0; n < 3; n++) {
        final x = (1.3 - (_travel * speed + i * 0.37 + n * 0.55) % 1.7) * z.width;
        final at = Offset(
          x,
          (y + 0.35 * _climb * (back ? 0.4 : 1)) * z.height - (back ? 0 : z.height * 0.4 * (1 - _climb)),
        );
        final rad = r * z.height * (back ? 1.4 : 1.8);
        c.save();
        c.translate(at.dx, at.dy);
        c.scale(1.9, 0.62);
        c.drawCircle(
          Offset.zero,
          rad,
          Paint()
            ..shader = RadialGradient(
              colors: [
                Colors.white.withValues(alpha: back ? 0.7 : 0.85),
                Colors.white.withValues(alpha: 0),
              ],
            ).createShader(Rect.fromCircle(center: Offset.zero, radius: rad)),
        );
        c.restore();
      }
    }
  }

  /// Kinshasa en bas de l'écran : elle descend quand l'avion monte, revient à l'arrivée.
  void _city(Canvas c, Size z) {
    final img = skyline;
    if (img == null) return;
    final h = z.height * 0.3;
    final w = h * img.width / img.height;
    final drop = _climb * z.height * 0.45;
    final src = Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble());
    final dusk = _smooth((s - _arrival) / 1.4) + (1 - _smooth((s - _takeoff) / 2));
    final paint = Paint()
      ..filterQuality = FilterQuality.medium
      ..colorFilter = ColorFilter.mode(
        Color.lerp(Colors.transparent, const Color(0x55301040), _clamp01(dusk))!,
        BlendMode.srcATop,
      );
    var x = -((_travel * 30) % w);
    while (x < z.width) {
      c.drawImageRect(img, src, Rect.fromLTWH(x, z.height * 0.86 - h + drop, w, h), paint);
      x += w;
    }
  }

  /// La piste de N'djili : l'asphalte, la ligne du milieu qui défile, les feux de bord.
  void _runway(Canvas c, Size z) {
    final top = z.height * 0.86 + _climb * z.height * 0.6;
    if (top > z.height) return;
    c.drawRect(Rect.fromLTRB(-40, top, z.width + 40, z.height + 40), Paint()..color = const Color(0xFF2A2E36));
    c.drawRect(Rect.fromLTRB(-40, top, z.width + 40, top + 3), Paint()..color = const Color(0xFFDDE3EA));
    final dash = Paint()..color = const Color(0xFFF2F4F7);
    final step = z.width * 0.16;
    final shift = (_travel * z.width * 0.9) % step;
    for (var x = -shift; x < z.width + step; x += step) {
      c.drawRect(Rect.fromLTWH(x, top + z.height * 0.06, step * 0.55, 4), dash);
    }
    final light = Paint()..color = const Color(0xFFFFE7A8);
    for (var x = -shift * 0.5; x < z.width + step; x += step / 2) {
      c.drawCircle(Offset(x, top + 8), 3.2, light);
    }
  }

  void _speedLines(Canvas c, Size z) {
    final k = _clamp01((_speed - 0.6) / 1.0) * (1 - _smooth((s - _arrival - 0.6) / 1.0));
    if (k <= 0) return;
    final p = Paint()
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 14; i++) {
      final y = ((i * 0.618) % 1) * z.height;
      final len = z.width * (0.08 + 0.06 * ((i * 0.37) % 1));
      final x = z.width * 1.2 - ((_travel * (1.6 + (i % 3) * 0.4) + i * 0.29) % 1.5) * z.width;
      p.color = Colors.white.withValues(alpha: 0.35 * k);
      c.drawLine(Offset(x, y), Offset(x + len, y), p);
    }
  }

  /// Où est l'avion : sur la piste, puis en l'air, à gauche de l'écran ; il esquive à la guerre et descend à la fin.
  Offset _planeAt(Size z) {
    final roll = _ease((s - 0.6) / (_takeoff + 0.6));
    var x = -0.25 + 0.6 * roll;
    final ground = 0.86 - 0.075;
    final lift = _smooth((s - _takeoff - 0.6) / 1.6);
    var y = ground - lift * 0.33 + _climb * 0.0;
    // L'esquive : en haut, puis en bas
    final dodge = _window(s, _war + 0.6, _war + 1.6, 0.35) - _window(s, _war + 1.5, _war + 2.4, 0.35) * 0.8;
    y -= dodge * 0.17;
    // L'arrivée : l'avion avance vers la droite et descend vers Kinshasa
    final land = _smooth((s - _arrival - 0.4) / 2.6);
    x += land * 0.12;
    y += land * 0.12;
    y += math.sin(s * 2.2) * 0.006 * lift;
    return Offset(x * z.width, y * z.height);
  }

  /// Le même plan, en 3D : la piste, la ville, les nuages, les chasseurs et l'avion de l'époque.
  void _film3D(Canvas c, Size z) {
    final (type, next, swap, livery, pitch, gear) = _vol();
    Ouverture3D.film(
      c,
      z,
      s,
      monte: _climb,
      file: _travel,
      jour: _clamp01(_smooth((s - _takeoff) / 2.0) - _smooth((s - _arrival) / 1.4)),
      avions: [(swap < 0.5 || next == null ? type : next, livery, 1)],
      at: _planeAt(z),
      len: z.height * 0.74,
      pitch: pitch,
      train: gear,
      chasseurs: [
        for (final (i, (delay, y)) in const [(0.3, 0.36), (1.2, 0.62)].indexed)
          if ((s - _war - delay) / 1.6 case final k when k >= 0 && k <= 1)
            (Offset(z.width * (1.2 - 1.5 * k), z.height * y + math.sin(k * 6 + i) * 6), z.height * 0.34),
      ],
    );
  }

  /// L'avion de l'époque, celui qui vient après lui, sa compagnie, son tangage et son train.
  (AircraftType, AircraftType?, double, Livery, double, double) _vol() {
    final year = s < _journey ? 1960.0 : _yearAt(s);
    var idx = 0;
    for (var i = 0; i < _fleet.length; i++) {
      if (year >= _fleet[i].$1) idx = i;
    }
    final next = idx + 1 < _fleet.length ? _fleet[idx + 1] : null;
    return (
      _fleet[idx].$2,
      next?.$2,
      next == null ? 0.0 : _smooth((year - next.$1 + 1.2) / 1.2),
      airlineAt(math.min(year, 2026.9)).livery,
      -0.16 * (_smooth((s - _takeoff - 0.4) / 0.6) - _smooth((s - _takeoff - 2.0) / 1.0)) -
          0.12 * (_window(s, _war + 0.6, _war + 1.6, 0.35) - _window(s, _war + 1.5, _war + 2.4, 0.35)) +
          0.06 * _window(s, _arrival + 0.4, _end + 10, 0.8),
      _clamp01(1 - _smooth((s - _takeoff - 1.1) / 1.0) + _smooth((s - _arrival - 1.6) / 1.0)),
    );
  }

  void _plane(Canvas c, Size z) {
    final at = _planeAt(z);
    final len = z.height * 0.62;
    final year = s < _journey ? 1960.0 : _yearAt(s);
    // L'avion de l'époque ; au changement, le nouveau arrive en fondu.
    var idx = 0;
    for (var i = 0; i < _fleet.length; i++) {
      if (year >= _fleet[i].$1) idx = i;
    }
    final type = _fleet[idx].$2;
    final next = idx + 1 < _fleet.length ? _fleet[idx + 1] : null;
    final swap = next == null ? 0.0 : _smooth((year - next.$1 + 1.2) / 1.2);
    final livery = airlineAt(math.min(year, 2026.9)).livery;
    final pitch =
        -0.16 * (_smooth((s - _takeoff - 0.4) / 0.6) - _smooth((s - _takeoff - 2.0) / 1.0)) -
        0.12 * (_window(s, _war + 0.6, _war + 1.6, 0.35) - _window(s, _war + 1.5, _war + 2.4, 0.35)) +
        0.06 * _window(s, _arrival + 0.4, _end + 10, 0.8);
    final gear = 1 - _smooth((s - _takeoff - 1.1) / 1.0) + _smooth((s - _arrival - 1.6) / 1.0);

    void draw(AircraftType t, double alpha) {
      if (alpha <= 0) return;
      c.save();
      c.translate(at.dx, at.dy);
      c.rotate(pitch);
      c.translate(-len / 2, -len / 4);
      if (alpha < 1)
        c.saveLayer(Rect.fromLTWH(-len, -len, len * 3, len * 2), Paint()..color = Color.fromRGBO(0, 0, 0, alpha));
      AircraftPainter.paint(c, Size(len, len / 2), t, livery, propPhase: s * 40, gear: _clamp01(gear), blink: s);
      if (alpha < 1) c.restore();
      c.restore();
    }

    // L'ombre sur la piste tant qu'on est près du sol
    final groundY = z.height * 0.86 + _climb * z.height * 0.6;
    final near = 1 - _clamp01((groundY - at.dy) / (z.height * 0.4));
    if (near > 0) {
      c.drawOval(
        Rect.fromCenter(center: Offset(at.dx, groundY + 6), width: len * 0.8, height: 10),
        Paint()..color = Colors.black.withValues(alpha: 0.25 * near),
      );
    }
    draw(type, 1 - swap);
    if (next != null) draw(next.$2, swap);
  }

  /// Les médaillons d'histoire : ils arrivent de la droite, rejoignent l'avion, éclatent en étoiles.
  void _medals(Canvas c, Size z) {
    if (photos.isEmpty) return;
    final plane = _planeAt(z);
    for (var i = 0; i < photos.length; i++) {
      final born = _journey + 0.5 + i * 0.85;
      final k = (s - born) / 1.0;
      if (k < 0 || k > 1.35) continue;
      final start = Offset(z.width * 1.1, z.height * (0.25 + 0.15 * (i % 3)));
      final target = plane.translate(z.height * 0.12, -z.height * 0.04);
      final r = z.height * 0.085;
      if (k <= 1) {
        final p = _inOut(k);
        final at = Offset.lerp(start, target, p)! + Offset(0, -math.sin(p * math.pi) * z.height * 0.12);
        final size = r * (1 - 0.35 * p);
        c.drawCircle(at, size + 5, Paint()..color = const Color(0xFFF5A800));
        c.drawCircle(at, size + 2.5, Paint()..color = const Color(0xFFFFE066));
        c.save();
        c.clipPath(Path()..addOval(Rect.fromCircle(center: at, radius: size)));
        final img = photos[i];
        final side = math.min(img.width, img.height).toDouble();
        c.drawImageRect(
          img,
          Rect.fromLTWH((img.width - side) / 2, 0, side, side),
          Rect.fromCircle(center: at, radius: size),
          Paint()..filterQuality = FilterQuality.medium,
        );
        c.restore();
      } else {
        // Les étoiles qui jaillissent quand l'avion l'attrape
        final b = (k - 1) / 0.35;
        for (var n = 0; n < 8; n++) {
          final a = n * math.pi / 4 + i;
          final p = target + Offset(math.cos(a), math.sin(a)) * (z.height * 0.12 * _ease(b));
          c.drawCircle(p, 4 * (1 - b) + 1, Paint()..color = const Color(0xFFFFE066).withValues(alpha: 1 - b));
        }
      }
    }
  }

  /// Deux avions de guerre, gris foncé, sans insigne, qui traversent l'écran en sens inverse.
  void _jets(Canvas c, Size z) {
    for (final (i, (delay, y)) in const [(0.3, 0.36), (1.2, 0.62)].indexed) {
      final k = (s - _war - delay) / 1.6;
      if (k < 0 || k > 1) continue;
      final at = Offset(z.width * (1.2 - 1.5 * k), z.height * y + math.sin(k * 6 + i) * 6);
      _jet(c, at, z.height * 0.3);
    }
  }

  void _jet(Canvas c, Offset at, double l) {
    c.save();
    c.translate(at.dx, at.dy);
    c.scale(l / 100);
    // La flamme de la postcombustion, à l'arrière (à droite : il vole vers la gauche)
    c.drawOval(
      Rect.fromCenter(center: const Offset(58, 0), width: 22, height: 7),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFFF4C2), Color(0xFFFF8A1A), Color(0x00FF5A00)],
        ).createShader(const Rect.fromLTWH(47, -4, 22, 8)),
    );
    final hull = Path()
      ..moveTo(-52, 0)
      ..cubicTo(-34, -7, -10, -9, 16, -8)
      ..lineTo(48, -6)
      ..lineTo(48, 6)
      ..lineTo(0, 8)
      ..cubicTo(-24, 7, -40, 4, -52, 0)
      ..close();
    c.drawPath(
      hull,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF8A939E), Color(0xFF4A525C), Color(0xFF2A3038)],
        ).createShader(const Rect.fromLTWH(-52, -9, 100, 18)),
    );
    final wing = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF5A636E), Color(0xFF2A3038)],
      ).createShader(const Rect.fromLTWH(-10, -30, 60, 60));
    c.drawPath(
      Path()
        ..moveTo(-6, 2)
        ..lineTo(30, 28)
        ..lineTo(40, 28)
        ..lineTo(30, 4)
        ..close(),
      wing,
    );
    c.drawPath(
      Path()
        ..moveTo(26, -6)
        ..lineTo(46, -28)
        ..lineTo(54, -28)
        ..lineTo(50, -6)
        ..close(),
      wing,
    );
    // La verrière et son reflet
    c.drawPath(
      Path()
        ..moveTo(-30, -6)
        ..quadraticBezierTo(-18, -15, -2, -9)
        ..close(),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFCFEFFF), Color(0xFF3A7AB0)],
        ).createShader(const Rect.fromLTWH(-30, -15, 28, 9)),
    );
    c.restore();
  }

  @override
  bool shouldRepaint(_FilmPainter old) => old.s != s || old.skyline != skyline || old.photos.length != photos.length;
}
