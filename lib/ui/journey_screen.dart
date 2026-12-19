import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/aircraft_types.dart';
import '../data/archive.dart';
import '../data/history_events.dart';
import '../game/screen_widget.dart';
import 'widget_offer.dart';
import '../theme/chacha_colors.dart';
import 'flight_log.dart';
import 'glass.dart';

/// Le parcours du pilote, de 1960 à 2027 : une route qui serpente d'année en année.
///
/// Les années déjà gagnées brillent en or, l'avion montre où l'on en est, et les années suivantes
/// restent fermées : on y devine les moments à débloquer en continuant le vol.
class JourneyScreen extends StatefulWidget {
  const JourneyScreen({super.key, required this.reached, this.seen = const {}, this.onPlay, this.afterFlight = false});

  /// Ouvert tout seul au retour d'un vol : un mot en haut dit pourquoi.
  final bool afterFlight;

  static const _countKey = 'chacha243.journey.flights', _lastKey = 'chacha243.journey.lastShown';

  /// Après un vol, le parcours s'ouvre tout seul quand le pilote a vraiment avancé :
  /// une nouvelle décennie, au moins trois ans de plus, ou quatre vols depuis la dernière fois.
  /// Jamais deux vols de suite, et jamais après un vol qui n'a presque rien gagné.
  static Future<bool> dueAfterFlight(double before, double after) async {
    final prefs = await SharedPreferences.getInstance();
    final count = (prefs.getInt(_countKey) ?? 0) + 1;
    await prefs.setInt(_countKey, count);
    final since = count - (prefs.getInt(_lastKey) ?? 0);
    final gained = after - before;
    if (gained < 0.25) return false;
    final decade = (after ~/ 10) > (before ~/ 10);
    final due = since >= 2 && (decade || gained >= 3 || since >= 4);
    if (due) await prefs.setInt(_lastKey, count);
    return due;
  }

  /// L'année la plus loin atteinte (point de reprise ou meilleur vol).
  final double reached;

  /// Les moments déjà lus en vol.
  final Set<String> seen;

  /// « Continuer le vol » : le bouton n'apparaît que si on peut reprendre.
  final VoidCallback? onPlay;

  static const first = 1960, last = 2027;

  @override
  State<JourneyScreen> createState() => _JourneyScreenState();
}

class _JourneyScreenState extends State<JourneyScreen> with TickerProviderStateMixin {
  final _scroll = ScrollController();
  late final _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();

  static const _gap = 118.0, _margin = 140.0;
  int get _current => widget.reached.floor().clamp(JourneyScreen.first, JourneyScreen.last);

  /// Les moments de chaque année.
  late final Map<int, List<HistoryEvent>> _byYear = () {
    final m = <int, List<HistoryEvent>>{};
    for (final e in historyEvents) {
      m.putIfAbsent(e.yearLabel, () => []).add(e);
    }
    return m;
  }();

  /// Les avions qui arrivent au Congo cette année-là.
  List<AircraftType> _planesOf(int year) => [
    for (final t in aircraftTypes)
      if (t.from.floor() == year) t,
  ];

  /// Le widget du jeu existe (Android) : le bouton reste toujours là, même quand le téléphone ne sait pas
  /// le poser seul (on explique alors comment le poser à la main).
  final _canPin = ScreenWidget.available;

  double _x(int year) => _margin + (year - JourneyScreen.first) * _gap;
  double _y(int year, double h) => h * 0.52 + math.sin((year - JourneyScreen.first) * 0.85) * h * 0.2;

  @override
  void initState() {
    super.initState();
    // On arrive au début du voyage, puis la route défile jusqu'à l'année où l'on est.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!_scroll.hasClients) return;
      final w = MediaQuery.sizeOf(context).width;
      final target = (_x(_current) - w * 0.5).clamp(0.0, _scroll.position.maxScrollExtent);
      final ms = (600 + (_current - JourneyScreen.first) * 28).clamp(600, 2400);
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (!mounted || !_scroll.hasClients) return;
      _scroll.animateTo(
        target,
        duration: Duration(milliseconds: ms),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _pulse.dispose();
    super.dispose();
  }

  void _open(int year) {
    final events = _byYear[year] ?? const [];
    final planes = _planesOf(year);
    final open = year <= _current;
    showDialog<void>(
      context: context,
      barrierColor: const Color(0xAA020818),
      builder: (_) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460, maxHeight: 340),
          child: Material(
            color: Colors.transparent,
            child: GamePanel(
              colors: open
                  ? const [Color(0xFF4A9BFF), Color(0xFF2367E8), Color(0xFF1748C2)]
                  : const [Color(0xFF5B6478), Color(0xFF3A4256), Color(0xFF262C3C)],
              edge: open ? const Color(0xFF0B2A7E) : const Color(0xFF151A26),
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '$year',
                          style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            open
                                ? (year == _current ? 'Tu es ici' : 'Année gagnée')
                                : 'À débloquer en continuant le vol',
                            style: TextStyle(
                              color: open ? ChachaColors.yellow : Colors.white70,
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        Icon(
                          open ? Icons.verified_rounded : Icons.lock_rounded,
                          color: open ? ChachaColors.yellow : Colors.white70,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (events.isEmpty && planes.isEmpty)
                      Text(
                        'Une année de vol tranquille… ou presque : orages, oiseaux et surprises t\'attendent.',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13),
                      ),
                    for (final e in events)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            _EventDot(event: e, open: open || widget.seen.contains(e.title), size: 38),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                open || widget.seen.contains(e.title) ? '${e.date} · ${e.title}' : '${e.date} · ???',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    for (final p in planes)
                      Row(
                        children: [
                          const Icon(Icons.flight_rounded, color: ChachaColors.yellow, size: 22),
                          const SizedBox(width: 10),
                          Text(
                            'Nouvel avion : ${p.maker} ${p.name}',
                            style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final years = JourneyScreen.last - JourneyScreen.first + 1;
    final width = _margin * 2 + (years - 1) * _gap;
    final done = ((_current - JourneyScreen.first) / (years - 1) * 100).round();
    return Scaffold(
      backgroundColor: ChachaColors.night,
      body: LayoutBuilder(
        builder: (context, box) {
          final h = box.maxHeight;
          return Stack(
            children: [
              SingleChildScrollView(
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: SizedBox(
                  width: width,
                  height: h,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Le ciel change d'une époque à l'autre.
                      const Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Color(0xFFE0893A),
                                Color(0xFF22A3C4),
                                Color(0xFF2367E8),
                                Color(0xFF6A4FD6),
                                Color(0xFFB0459E),
                                Color(0xFF1C9C8E),
                              ],
                            ),
                          ),
                        ),
                      ),
                      for (var d = 1960; d <= 2020; d += 10)
                        Positioned(
                          left: _x(d) - 20,
                          top: 18,
                          child: Text(
                            d == 2020 ? 'AUJOURD\'HUI' : (d < 2000 ? 'ANNÉES ${d % 100}' : 'ANNÉES $d'),
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.12),
                              fontSize: 64,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2,
                            ),
                          ),
                        ),
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _RoadPainter(current: _current, x: _x, y: (year) => _y(year, h)),
                        ),
                      ),
                      for (var year = JourneyScreen.first; year <= JourneyScreen.last; year++) ..._node(year, h),
                    ],
                  ),
                ),
              ),
              // L'en-tête, au-dessus de la route
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GameRoundButton(icon: Icons.arrow_back_rounded, onTap: () => Navigator.of(context).pop()),
                      const SizedBox(width: 10),
                      // Le carnet : tous les vols, réussis ou tombés, et ce que chacun a rapporté.
                      GameRoundButton(
                        icon: Icons.menu_book_rounded,
                        onTap: () => Navigator.of(
                          context,
                        ).push(MaterialPageRoute<void>(builder: (_) => const FlightLogScreen())),
                      ),
                      const SizedBox(width: 10),
                      GamePanel(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.route_rounded, color: ChachaColors.yellow, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              widget.afterFlight ? 'Après ce vol : voici où tu es' : 'Ton parcours',
                              style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
                            ),
                            Container(
                              width: 1.5,
                              height: 20,
                              margin: const EdgeInsets.symmetric(horizontal: 10),
                              color: const Color(0x55FFFFFF),
                            ),
                            Text(
                              '$_current · $done %',
                              style: const TextStyle(
                                color: ChachaColors.yellow,
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_canPin)
                Positioned(
                  left: 18,
                  bottom: 16,
                  child: SafeArea(
                    child: GestureDetector(
                      onTap: () => addHomeWidget(context),
                      child: const GamePanel(
                        padding: EdgeInsets.fromLTRB(12, 9, 14, 10),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.widgets_rounded, color: Colors.white, size: 20),
                            SizedBox(width: 6),
                            Text(
                              'Mettre sur l\'écran d\'accueil',
                              style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              if (widget.onPlay != null)
                Positioned(
                  right: 18,
                  bottom: 16,
                  child: SafeArea(
                    child: GestureDetector(
                      onTap: widget.onPlay,
                      child: GamePanel(
                        colors: const [Color(0xFFFFE066), Color(0xFFFFC21A), Color(0xFFF0A000)],
                        edge: const Color(0xFF9A5B00),
                        padding: const EdgeInsets.fromLTRB(16, 10, 18, 11),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.play_arrow_rounded, color: Color(0xFF3A2200), size: 24),
                            const SizedBox(width: 6),
                            Text(
                              'Continuer en $_current',
                              style: const TextStyle(
                                color: Color(0xFF3A2200),
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                shadows: [],
                              ),
                            ),
                          ],
                        ),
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

  List<Widget> _node(int year, double h) {
    final x = _x(year), y = _y(year, h);
    final past = year < _current, here = year == _current;
    final events = _byYear[year] ?? const [];
    final withPhoto = events.where((e) => archivePhotos[e.photo] != null).toList();
    final planes = _planesOf(year);
    final size = here ? 62.0 : 46.0;
    // La vignette du moment phare de l'année, au-dessus ou au-dessous de la route.
    final up = math.sin((year - JourneyScreen.first) * 0.85) > 0;
    return [
      if (withPhoto.isNotEmpty)
        Positioned(
          left: x - 24,
          top: up ? y - size / 2 - 66 : y + size / 2 + 14,
          child: GestureDetector(
            onTap: () => _open(year),
            child: _EventDot(event: withPhoto.first, open: year <= _current, size: 48, count: events.length),
          ),
        ),
      if (planes.isNotEmpty && !here)
        Positioned(
          left: x - 46,
          top: up ? y + size / 2 + 10 : y - size / 2 - 34,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: year <= _current ? ChachaColors.yellow : const Color(0x66FFFFFF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '✈ ${planes.first.name}',
              style: TextStyle(
                color: year <= _current ? const Color(0xFF3A2200) : const Color(0xFF1B2030),
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      Positioned(
        left: x - size / 2,
        top: y - size / 2,
        child: GestureDetector(
          onTap: () => _open(year),
          child: here
              ? AnimatedBuilder(
                  animation: _pulse,
                  builder: (_, child) {
                    final k = _pulse.value;
                    return DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: ChachaColors.yellow.withValues(alpha: 0.6 * (1 - k)),
                            blurRadius: 8,
                            spreadRadius: 18 * k,
                          ),
                        ],
                      ),
                      child: child,
                    );
                  },
                  child: _Coin(year: year, size: size, state: _CoinState.here),
                )
              : _Coin(year: year, size: size, state: past ? _CoinState.done : _CoinState.locked),
        ),
      ),
      if (here)
        Positioned(
          left: x - 80,
          width: 160,
          top: y - size / 2 - 58,
          child: AnimatedBuilder(
            animation: _pulse,
            builder: (_, child) =>
                Transform.translate(offset: Offset(0, math.sin(_pulse.value * math.pi * 2) * 4), child: child),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: const Color(0xFFCE1021), borderRadius: BorderRadius.circular(8)),
                  child: Text.rich(
                    TextSpan(
                      text: 'TU ES ICI',
                      children: [
                        if (planes.isNotEmpty)
                          TextSpan(
                            text: '  ✈ ${planes.first.name}',
                            style: const TextStyle(color: ChachaColors.yellow, letterSpacing: 0),
                          ),
                      ],
                    ),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                const Icon(
                  Icons.flight_rounded,
                  color: Colors.white,
                  size: 32,
                  shadows: [Shadow(color: Color(0x88000000), offset: Offset(0, 2), blurRadius: 3)],
                ),
              ],
            ),
          ),
        ),
    ];
  }
}

enum _CoinState { done, here, locked }

/// Une année sur la route : une pièce d'or gagnée, la pièce où l'on est, ou un cadenas.
class _Coin extends StatelessWidget {
  const _Coin({required this.year, required this.size, required this.state});

  final int year;
  final double size;
  final _CoinState state;

  @override
  Widget build(BuildContext context) {
    final locked = state == _CoinState.locked;
    final colors = switch (state) {
      _CoinState.done => const [Color(0xFFFFF1A8), Color(0xFFFFC21A), Color(0xFFD98E00)],
      _CoinState.here => const [Color(0xFFFFFFFF), Color(0xFF8FD0FF), Color(0xFF2367E8)],
      _CoinState.locked => const [Color(0xFF6B7488), Color(0xFF3D4558), Color(0xFF252B3A)],
    };
    return Container(
      width: size,
      height: size + 4,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: locked ? const Color(0xFF151A26) : const Color(0xFF8A5A00),
      ),
      alignment: Alignment.topCenter,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors),
          border: Border.all(color: Colors.white.withValues(alpha: locked ? 0.35 : 0.95), width: 2.2),
        ),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (locked) Icon(Icons.lock_rounded, size: size * 0.32, color: Colors.white.withValues(alpha: 0.75)),
            Text(
              '$year',
              style: TextStyle(
                color: switch (state) {
                  _CoinState.done => const Color(0xFF5A3A00),
                  _CoinState.here => const Color(0xFF0B2A7E),
                  _CoinState.locked => Colors.white.withValues(alpha: 0.7),
                },
                fontSize: state == _CoinState.here ? 16 : (locked ? 11 : 13),
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// La photo d'un moment : nette quand l'année est gagnée, floutée sous un cadenas sinon.
class _EventDot extends StatelessWidget {
  const _EventDot({required this.event, required this.open, required this.size, this.count = 1});

  final HistoryEvent event;
  final bool open;
  final double size;
  final int count;

  @override
  Widget build(BuildContext context) {
    final photo = archivePhotos[event.photo];
    Widget img = photo == null
        ? ColoredBox(
            color: const Color(0xFF2A3346),
            child: Icon(Icons.history_edu_rounded, color: Colors.white54, size: size * 0.5),
          )
        : Image.asset(
            photo.asset,
            fit: BoxFit.cover,
            cacheWidth: (size * 3).round(),
            errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFF2A3346)),
          );
    if (!open) {
      img = Stack(
        fit: StackFit.expand,
        children: [
          ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: 5, sigmaY: 5), child: img),
          const ColoredBox(color: Color(0x88101626)),
          Icon(Icons.question_mark_rounded, color: Colors.white70, size: size * 0.45),
        ],
      );
    }
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          padding: const EdgeInsets.all(2.2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: open ? ChachaColors.yellow : const Color(0xFF6B7488),
            boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 6, offset: Offset(0, 3))],
          ),
          child: ClipOval(child: SizedBox.expand(child: img)),
        ),
        if (count > 1)
          Positioned(
            right: -4,
            top: -4,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFCE1021)),
              child: Text(
                '$count',
                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900),
              ),
            ),
          ),
      ],
    );
  }
}

/// La route : dorée jusqu'à l'année où l'on est, en pointillés ensuite.
class _RoadPainter extends CustomPainter {
  _RoadPainter({required this.current, required this.x, required this.y});

  final int current;
  final double Function(int) x;
  final double Function(int) y;

  Path _path(int from, int to) {
    final p = Path()..moveTo(x(from), y(from));
    for (var yr = from; yr < to; yr++) {
      final a = Offset(x(yr), y(yr)), b = Offset(x(yr + 1), y(yr + 1));
      final mid = (b.dx - a.dx) / 2;
      p.cubicTo(a.dx + mid, a.dy, b.dx - mid, b.dy, b.dx, b.dy);
    }
    return p;
  }

  @override
  void paint(Canvas canvas, Size size) {
    const first = JourneyScreen.first, last = JourneyScreen.last;
    final all = _path(first, last);
    canvas.drawPath(
      all,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 26
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x33000000),
    );
    // Le chemin à venir : des pointillés pâles
    for (final metric in _path(current, last).computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 22) {
        final seg = metric.extractPath(d, math.min(d + 11, metric.length));
        canvas.drawPath(
          seg,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 7
            ..strokeCap = StrokeCap.round
            ..color = const Color(0x66FFFFFF),
        );
      }
    }
    // Le chemin parcouru : une route dorée
    if (current > first) {
      final done = _path(first, current);
      canvas.drawPath(
        done,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 16
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFF9A5B00),
      );
      canvas.drawPath(
        done,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 11
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFFFFC21A),
      );
      canvas.drawPath(
        done.shift(const Offset(0, -2)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = const Color(0x88FFF6C8),
      );
    }
  }

  @override
  bool shouldRepaint(_RoadPainter old) => old.current != current;
}
