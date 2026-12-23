import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/aircraft_types.dart';
import '../data/eras.dart';
import '../painting/aircraft_painter.dart';
import '../theme/chacha_colors.dart';
import '../trois_d/salon.dart';
import 'glass.dart';

/// Le hangar : le joueur choisit son avion, du DC-3 au Boeing 787.
class HangarScreen extends StatefulWidget {
  const HangarScreen({super.key});

  @override
  State<HangarScreen> createState() => _HangarScreenState();
}

/// Livrée montrée au hangar : l'époque où l'avion vole au Congo.
const _showcaseYear = {
  'dc3': 1962.0,
  'dc6': 1960.2,
  'b707': 1966.0,
  'caravelle': 1968.0,
  'dc10': 1975.0,
  'b747': 1974.0,
  'b737': 2025.0,
  'a320': 2016.0,
  'atr72': 2025.0,
  'l1011': 2008.0,
  'b767': 2008.0,
  'b787': 2026.0,
};

class _HangarScreenState extends State<HangarScreen> with TickerProviderStateMixin {
  late final _page = PageController(viewportFraction: 0.62, initialPage: _types.indexOf(selectedAircraft.value));
  late final _spin = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat();
  /// Dans l'ordre des années : en faisant défiler, on avance dans le temps.
  static final _types = [...aircraftTypes]
    ..sort((a, b) => _annee(a) == _annee(b) ? aircraftTypes.indexOf(a) - aircraftTypes.indexOf(b) : _annee(a).compareTo(_annee(b)));
  late int _index = _types.indexOf(selectedAircraft.value);

  /// Un avion touché passe en grand, avec son année ; on fait défiler les autres, et on retouche pour revenir.
  late final _grand = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
  final _montre = Stopwatch()..start();
  double _tour = 0;

  static double _annee(AircraftType t) => _showcaseYear[t.id] ?? 1960;
  late final _livrees = [for (final t in _types) t.livery ?? airlineAt(_annee(t)).livery];
  late final _annees = [for (final t in _types) _annee(t).floor()];

  void _bascule() {
    _tour = 0;
    _grand.isForwardOrCompleted ? _grand.reverse() : _grand.forward();
  }

  double get _place =>
      _page.hasClients && _page.position.haveDimensions ? _page.page ?? _index.toDouble() : _index.toDouble();

  @override
  void dispose() {
    _page.dispose();
    _spin.dispose();
    _grand.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final type = _types[_index];
    final era = airlineAt(_showcaseYear[type.id] ?? 1960);
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.3),
            radius: 1.2,
            colors: [Color(0xFF1C4A8F), ChachaColors.night],
          ),
        ),
        child: AnimatedBuilder(
          animation: _grand,
          builder: (context, _) => Stack(
            fit: StackFit.expand,
            children: [
              AnimatedBuilder(
                animation: Listenable.merge([_page, _spin]),
                builder: (context, _) => Salon3D.pret
                    ? CustomPaint(
                        painter: Salon3D(
                          _place,
                          _montre.elapsedMicroseconds / 1e6,
                          _grand.value,
                          _types,
                        _livrees,
                          _annees,
                          MediaQuery.devicePixelRatioOf(context),
                          _tour,
                        ),
                      )
                    : const SizedBox.expand(),
              ),
              SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                      child: Row(
                        children: [
                          GlassButton(
                            onTap: () => _grand.value > 0.5 ? _bascule() : Navigator.of(context).pop(),
                            padding: const EdgeInsets.all(12),
                            radius: 18,
                            child: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                          ),
                          const SizedBox(width: 16),
                          Opacity(
                            opacity: 1 - _grand.value,
                            child: const Text(
                              'Hangar',
                              style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${_index + 1} / ${_types.length}',
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: Salon3D.pret ? _bascule : null,
                        onVerticalDragUpdate: Salon3D.pret ? (d) => _tour += d.delta.dy * 0.012 : null,
                        child: PageView.builder(
                          controller: _page,
                          itemCount: _types.length,
                          onPageChanged: (i) => setState(() => _index = i),
                          itemBuilder: (_, i) {
                            final t = _types[i];
                            final livery = airlineAt(_showcaseYear[t.id] ?? 1960).livery;
                            return AnimatedBuilder(
                              animation: Listenable.merge([_page, _spin]),
                              builder: (_, _) {
                                if (Salon3D.pret) return const SizedBox.expand();
                                final page = _place;
                                final d = (page - i).abs().clamp(0.0, 1.0);
                                return Transform.scale(
                                  scale: 1 - d * 0.25,
                                  child: Opacity(
                                    opacity: 1 - d * 0.55,
                                    child: CustomPaint(
                                      painter: AircraftView(t, livery, propPhase: _spin.value * 40, gear: 1),
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ),
                    if (_grand.value > 0) _legende(type, era),
                    // La fiche s'efface vers le bas quand l'avion passe en grand.
                    ClipRect(
                      child: Align(
                        alignment: Alignment.topCenter,
                        heightFactor: 1 - Curves.easeInOut.transform(_grand.value),
                        child: Opacity(
                          opacity: (1 - _grand.value * 1.6).clamp(0.0, 1.0),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
                            child: Glass(
                              padding: const EdgeInsets.fromLTRB(22, 16, 16, 16),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '${type.maker} ${type.name}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 22,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Au Congo : ${type.inCongo} · ${type.operator ?? 'livrée ${era.name}'}',
                                          style: const TextStyle(
                                            color: ChachaColors.yellow,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(type.story, style: TextStyle(color: Colors.white.withValues(alpha: 0.85))),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${type.seats} passagers · au Congo ${type.inCongo}',
                                          style: const TextStyle(
                                            color: ChachaColors.yellow,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 20),
                                  SizedBox(
                                    width: 190,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        _Stat('Vitesse', type.speed),
                                        _Stat('Maniabilité', type.handling),
                                        _Stat('Réservoir', type.tank),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  ValueListenableBuilder(
                                    valueListenable: selectedAircraft,
                                    builder: (_, selected, _) {
                                      final chosen = selected == type;
                                      // On décolle en 1960 : seuls les avions de 1960 se choisissent.
                                      // Les autres arrivent en vol, avec leur époque.
                                      if (!type.fliesIn(1960.5)) {
                                        return Glass(
                                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(Icons.lock_clock_rounded, color: Colors.white70),
                                              Text(
                                                'Arrive en vol\nen ${type.from.floor()}',
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      }
                                      return GlassButton(
                                        tint: chosen ? const Color(0x5539D98A) : const Color(0x55CE1021),
                                        onTap: chosen ? null : () => selectedAircraft.value = type,
                                        child: Text(chosen ? 'Choisi ✓' : 'Choisir pour 1960'),
                                      );
                                    },
                                  ),
                                ],
                              ),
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
      ),
    );
  }

  /// Sous l'avion en grand : son nom et sa compagnie glissent avec lui, et la frise des années suit le doigt.
  Widget _legende(AircraftType type, AirlineEra era) => Opacity(
    opacity: _grand.value,
    child: SizedBox(
      height: 112 * Curves.easeOut.transform(_grand.value),
      child: AnimatedBuilder(
        animation: _page,
        builder: (context, _) {
          final e = (_place - _index).clamp(-0.5, 0.5), k = (1 - e.abs() * 2).clamp(0.0, 1.0);
          return OverflowBox(
            maxHeight: 112,
            alignment: Alignment.topCenter,
            child: Column(
              children: [
                Opacity(
                  opacity: k,
                  child: Transform.translate(
                    offset: Offset(-e * 260, 14 * (1 - k)),
                    child: Column(
                      children: [
                        Text(
                          '${type.maker} ${type.name}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 27,
                            height: 1.1,
                            fontWeight: FontWeight.w900,
                            shadows: [Shadow(color: Color(0x99001A3A), blurRadius: 12)],
                          ),
                        ),
                        Text(
                          '${type.operator ?? era.name} · au Congo ${type.inCongo} · ${type.seats} passagers',
                          style: const TextStyle(
                            color: ChachaColors.yellow,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            shadows: [Shadow(color: Color(0xCC001A3A), blurRadius: 8)],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < _types.length; i++)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _page.animateToPage(
                          i,
                          duration: const Duration(milliseconds: 900),
                          curve: Curves.easeInOutCubic,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
                          child: Builder(
                            builder: (_) {
                              final p = (1 - (_place - i).abs()).clamp(0.0, 1.0);
                              return Container(
                                padding: EdgeInsets.symmetric(horizontal: 6 + 5 * p, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Color.lerp(const Color(0x66001A3A), ChachaColors.yellow, p),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${_annees[i]}',
                                  style: TextStyle(
                                    color: Color.lerp(Colors.white, const Color(0xFF0B1F3A), p),
                                    fontSize: 11 + 2 * p,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 84,
            child: Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12)),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Stack(
                children: [
                  Container(height: 7, color: const Color(0x33FFFFFF)),
                  FractionallySizedBox(
                    widthFactor: value,
                    child: Container(
                      height: 7,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(colors: [ChachaColors.yellow, ChachaColors.red]),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
