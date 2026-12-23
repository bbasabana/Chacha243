import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/archive.dart';
import '../data/cabin_talk.dart';
import '../game/chacha_game.dart';
import '../theme/chacha_colors.dart';
import 'glass.dart';
import 'signature.dart';

const _months = [
  'janvier',
  'février',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'août',
  'septembre',
  'octobre',
  'novembre',
  'décembre',
];

/// Le mois et l'année d'une année décimale : 2027.2 → (« mars », 2027).
(String, int) monthOf(double year) => (_months[((year - year.floor()) * 12).floor().clamp(0, 11)], year.floor());

// ------------------------------------------------------------ la cabine parle

/// Les répliques sortent de l'avion, l'une après l'autre, comme des bulles de BD.
class TalkBubbles extends StatelessWidget {
  const TalkBubbles({super.key, required this.game});

  final ChachaGame game;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: game.talk,
      builder: (_, talk, _) {
        if (talk == null) return const SizedBox.shrink();
        return ValueListenableBuilder(
          valueListenable: game.hud,
          builder: (context, _, _) {
            final size = MediaQuery.sizeOf(context);
            const width = 260.0;
            // Sur notre avion, ou sur l'autre avion quand c'est son pilote qui parle.
            final at = talk.at?.call() ?? Offset(game.planeX, game.planeY);
            final other = talk.at != null;
            // Au-dessus de l'avion quand il vole bas, en dessous quand il vole haut.
            final above = at.dy > size.height * 0.42;
            final left = (at.dx - (other ? width / 2 : 30))
                .clamp(12.0, math.max(12.0, size.width - width - 12))
                .toDouble();
            final gap = game.planeLength * (other ? 0.12 : 0.22) + 14;
            return Stack(
              children: [
                AnimatedPositioned(
                  key: ObjectKey(talk),
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutCubic,
                  left: left,
                  width: width,
                  top: above ? null : at.dy + gap,
                  bottom: above ? size.height - at.dy + gap : null,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    verticalDirection: above ? VerticalDirection.up : VerticalDirection.down,
                    children: [
                      for (var i = 0; i < talk.lines.length; i++)
                        _Bubble(
                          key: ValueKey('${identityHashCode(talk)}-$i'),
                          line: talk.lines[i],
                          delay: i * 1.3,
                          left: i.isOdd,
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

/// Une pique en lingala, à côté de l'avion : trois points, puis le message s'écrit comme dans un chat.
class TauntBubble extends StatelessWidget {
  const TauntBubble({super.key, required this.game});

  final ChachaGame game;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: game.taunt,
      builder: (_, taunt, _) {
        if (taunt == null) return const SizedBox.shrink();
        return ValueListenableBuilder(
          valueListenable: game.hud,
          builder: (context, _, _) {
            final size = MediaQuery.sizeOf(context);
            final width = math.min(300.0, size.width * 0.42);
            // Au crash, la parole est seule au milieu de l'écran, avant le bilan.
            if (game.phase == FlightPhase.crashed) {
              if (game.crashShown) return const SizedBox.shrink();
              return Align(
                alignment: const Alignment(0, -0.35),
                child: SizedBox(
                  width: math.min(380.0, size.width * 0.6),
                  child: TauntMessage(key: ObjectKey(taunt), taunt: taunt, big: true),
                ),
              );
            }
            // Juste devant le nez de l'avion ; au-dessus quand il vole bas, en dessous quand il vole haut.
            final above = game.planeY > size.height * 0.45;
            final left = (game.planeX + game.planeLength * 0.2)
                .clamp(12.0, math.max(12.0, size.width - width - 12))
                .toDouble();
            final gap = game.planeLength * 0.14 + 10;
            return Stack(
              children: [
                Positioned(
                  left: left,
                  width: width,
                  top: above ? null : game.planeY + gap,
                  bottom: above ? size.height - game.planeY + gap : null,
                  child: TauntMessage(key: ObjectKey(taunt), taunt: taunt, tailDown: above),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class TauntMessage extends StatefulWidget {
  const TauntMessage({super.key, required this.taunt, this.tailDown = false, this.big = false});

  final Taunt taunt;
  final bool tailDown;

  /// Plus grand, centré : la parole du crash.
  final bool big;

  @override
  State<TauntMessage> createState() => _TauntMessageState();
}

class _TauntMessageState extends State<TauntMessage> with SingleTickerProviderStateMixin {
  late final _a = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (widget.taunt.seconds * 1000).round()),
  )..forward();

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.taunt.text;
    const radius = Radius.circular(18);
    return AnimatedBuilder(
      animation: _a,
      builder: (_, _) {
        final s = _a.value * widget.taunt.seconds;
        final pop = Curves.easeOutBack.transform((s / 0.28).clamp(0.0, 1.0));
        final typing = s < Taunt.dots;
        final letters = ((s - Taunt.dots) / Taunt.perLetter).floor().clamp(0, text.length);
        return Align(
          alignment: widget.big ? Alignment.center : Alignment.centerLeft,
          child: Transform.scale(
            scale: 0.6 + 0.4 * pop,
            alignment: widget.tailDown ? Alignment.bottomLeft : Alignment.topLeft,
            child: Opacity(
              opacity: (s / 0.18).clamp(0.0, 1.0),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: widget.tailDown ? radius : const Radius.circular(4),
                    bottomLeft: widget.tailDown ? const Radius.circular(4) : radius,
                    topRight: radius,
                    bottomRight: radius,
                  ),
                  boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 14, offset: Offset(0, 4))],
                ),
                child: typing
                    ? TypingDots(phase: s)
                    : Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: text.substring(0, letters)),
                            // Le reste garde sa place : la bulle ne saute pas pendant que le texte s'écrit.
                            TextSpan(
                              text: text.substring(letters),
                              style: const TextStyle(color: Colors.transparent),
                            ),
                          ],
                        ),
                        style: TextStyle(
                          color: const Color(0xFF0B1B3A),
                          fontSize: widget.big ? 18 : 14.5,
                          height: 1.25,
                          fontWeight: widget.big ? FontWeight.w800 : FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Les trois points qui sautent, comme quand quelqu'un écrit.
class TypingDots extends StatelessWidget {
  const TypingDots({super.key, required this.phase});

  final double phase;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 18,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var i = 0; i < 3; i++)
            Transform.translate(
              offset: Offset(0, -4 * math.max(0, math.sin(phase * 9 - i * 0.9))),
              child: Container(
                width: 9,
                height: 9,
                decoration: const BoxDecoration(color: Color(0xFF8A94A6), shape: BoxShape.circle),
              ),
            ),
        ],
      ),
    );
  }
}

class _Bubble extends StatefulWidget {
  const _Bubble({super.key, required this.line, required this.delay, required this.left});

  final TalkLine line;
  final double delay;
  final bool left;

  @override
  State<_Bubble> createState() => _BubbleState();
}

class _BubbleState extends State<_Bubble> with SingleTickerProviderStateMixin {
  late final _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: (widget.delay * 1000).round()), () {
      if (mounted) _a.forward();
    });
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  IconData get _icon {
    final s = widget.line.speaker.toLowerCase();
    if (s.contains('hôtesse')) return Icons.support_agent_rounded;
    if (s.contains('commandant') || s.contains('copilote') || s.contains(' vers ')) return Icons.flight_rounded;
    if (s.contains('enfant')) return Icons.child_care_rounded;
    if (s.contains('maman') || s.contains('passagère')) return Icons.face_3_rounded;
    if (s == 'passagers') return Icons.groups_rounded;
    return Icons.person_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.line;
    return AnimatedBuilder(
      animation: _a,
      builder: (_, child) {
        final v = Curves.easeOutBack.transform(_a.value);
        return Opacity(
          opacity: _a.value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(widget.left ? 18 : 0, (1 - v) * 14),
            child: Transform.scale(scale: 0.7 + 0.3 * v, alignment: Alignment.bottomLeft, child: child),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: GamePanel(
          colors: GamePanel.white,
          edge: GamePanel.whiteEdge,
          radius: 16,
          padding: const EdgeInsets.fromLTRB(7, 7, 12, 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GameBadge(_icon, color: const Color(0xFFF5A800), ink: Colors.white, size: 28),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.speaker.toUpperCase(),
                      style: const TextStyle(
                        color: Color(0xFF1748C2),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                        shadows: [],
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      l.lingala,
                      style: const TextStyle(
                        color: Color(0xFF14233F),
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        height: 1.2,
                        shadows: [],
                      ),
                    ),
                    if (l.french.isNotEmpty)
                      Text(
                        l.french,
                        style: const TextStyle(
                          color: Color(0xB314233F),
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                          shadows: [],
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
}

// ------------------------------------------------------ la dernière ligne droite

/// Les mois défilent jusqu'au 30 juin 2027 : une page de calendrier qui se tourne à chaque mois, les jours
/// qui restent en grand, et un rail où l'avion avance vers le 30 juin. En 2027, le panneau passe à l'or.
class FinaleCountdown extends StatelessWidget {
  const FinaleCountdown({super.key, required this.hud});

  final HudState hud;

  static const _start = 2026.75, _end = 2027.4945;

  @override
  Widget build(BuildContext context) {
    final (month, year) = monthOf(hud.year);
    final days = math.max(0, ((_end - hud.year) * 365).ceil());
    final k = ((hud.year - _start) / (_end - _start)).clamp(0.0, 1.0);
    // Sur un téléphone couché, le compte à rebours se fait plus petit et passe sous les bandeaux.
    final small = MediaQuery.sizeOf(context).height < 500;
    return Transform.translate(
      offset: Offset(0, small ? 34 : 0),
      child: Transform.scale(scale: small ? 0.86 : 1, child: _box(month, year, days, k)),
    );
  }

  Widget _box(String month, int year, int days, double k) {
    final gold = year >= 2027;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Le passage en 2027 : un ruban rouge « Bonne année » le temps du mois de janvier.
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 500),
          transitionBuilder: (c, a) => ScaleTransition(
            scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack),
            child: c,
          ),
          child: hud.stormWave > 0
              ? Padding(
                  key: ValueKey('vague ${hud.stormWave}'),
                  padding: const EdgeInsets.only(bottom: 6),
                  child: GamePanel(
                    colors: GamePanel.war,
                    edge: GamePanel.warEdge,
                    radius: 999,
                    padding: const EdgeInsets.fromLTRB(12, 3, 12, 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.thunderstorm_rounded, color: Colors.white, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          'TEMPÊTE · VAGUE ${hud.stormWave} / 4',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                          ),
                        ),
                        for (var i = 1; i <= 4; i++)
                          Container(
                            margin: const EdgeInsets.only(left: 4),
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i <= hud.stormWave ? Colors.white : const Color(0x55FFFFFF),
                            ),
                          ),
                      ],
                    ),
                  ),
                )
              : gold && month == 'janvier'
              ? const Padding(
                  key: ValueKey('bonne'),
                  padding: EdgeInsets.only(bottom: 6),
                  child: GamePanel(
                    colors: GamePanel.war,
                    edge: GamePanel.warEdge,
                    radius: 999,
                    padding: EdgeInsets.fromLTRB(14, 4, 14, 5),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.celebration_rounded, color: Colors.white, size: 16),
                        SizedBox(width: 6),
                        Text(
                          'Bonne année 2027 !',
                          style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900),
                        ),
                      ],
                    ),
                  ),
                )
              : const SizedBox.shrink(key: ValueKey('rien')),
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 600),
          child: GamePanel(
            key: ValueKey(gold),
            colors: gold ? GamePanel.gold : GamePanel.blue,
            edge: gold ? GamePanel.goldEdge : GamePanel.blueEdge,
            padding: const EdgeInsets.fromLTRB(9, 8, 14, 10),
            child: SizedBox(
              width: 290,
              child: Row(
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 420),
                    transitionBuilder: (child, a) => AnimatedBuilder(
                      animation: a,
                      builder: (_, c) => Transform(
                        alignment: Alignment.topCenter,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.002)
                          ..rotateX((1 - a.value) * math.pi / 2),
                        child: c,
                      ),
                      child: child,
                    ),
                    child: _CalendarPage(key: ValueKey('$month $year'), month: month, year: year),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              days > 0 ? 'J-$days' : 'JOUR J',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 30,
                                height: 1,
                                fontWeight: FontWeight.w900,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Flexible(
                              child: Text(
                                'avant le\n30 juin 2027',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  height: 1.1,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        _CountRail(k: k, gold: gold),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Une page de calendrier en relief : deux anneaux, le mois sur une bande rouge, l'année en grand.
class _CalendarPage extends StatelessWidget {
  const _CalendarPage({super.key, required this.month, required this.year});

  final String month;
  final int year;

  static const _short = {
    'janvier': 'JANV',
    'février': 'FÉVR',
    'mars': 'MARS',
    'avril': 'AVRIL',
    'mai': 'MAI',
    'juin': 'JUIN',
    'juillet': 'JUIL',
    'août': 'AOÛT',
    'septembre': 'SEPT',
    'octobre': 'OCT',
    'novembre': 'NOV',
    'décembre': 'DÉC',
  };

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 62,
      height: 66,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            top: 4,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFF8FA6C8),
                borderRadius: BorderRadius.circular(10),
                boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 4, offset: Offset(0, 2))],
              ),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFFFFFFF), Color(0xFFE6EDF9)],
                    ),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      Container(
                        height: 22,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFFFF6B6B), Color(0xFFD62839)],
                          ),
                        ),
                        child: Text(
                          _short[month] ?? month.toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                            shadows: [Shadow(color: Color(0x88000000), offset: Offset(0, 1))],
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            '$year',
                            style: const TextStyle(
                              color: Color(0xFF14233F),
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              shadows: [],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Les deux anneaux du calendrier.
          for (final x in [16.0, 40.0])
            Positioned(
              left: x,
              top: 0,
              child: Container(
                width: 6,
                height: 11,
                decoration: BoxDecoration(
                  color: const Color(0xFF3B4A6B),
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(color: Colors.white, width: 1),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Le rail du compte à rebours : il se remplit de couleur et le petit avion avance vers le 30 juin.
class _CountRail extends StatelessWidget {
  const _CountRail({required this.k, required this.gold});

  final double k;
  final bool gold;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 18,
      child: LayoutBuilder(
        builder: (_, box) {
          final w = box.maxWidth;
          final x = (w - 18) * k;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 4,
                height: 11,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: gold ? const Color(0xFF8A4E00) : const Color(0xFF0B2A7E),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                ),
              ),
              Positioned(
                left: 1.5,
                top: 5.5,
                height: 8,
                width: math.max(8, x + 12),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    gradient: LinearGradient(
                      colors: gold
                          ? const [Color(0xFFFFFFFF), Color(0xFFFFF1A0)]
                          : const [Color(0xFF7FD3FF), Color(0xFFFFE680)],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: x - 1,
                top: -1,
                child: Transform.rotate(
                  angle: math.pi / 2,
                  child: const Icon(
                    Icons.flight_rounded,
                    color: Colors.white,
                    size: 20,
                    shadows: [Shadow(color: Color(0xAA001040), offset: Offset(0, 1.5), blurRadius: 2)],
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

/// La grande annonce de la tempête, au milieu de l'écran, à la manière des jeux de course : le titre arrive
/// en grand, contouré, penché, rebondit, tremble un peu, puis s'envole. Au-dessus, la vague ; dessous, une phrase.
class StormCallout extends StatelessWidget {
  const StormCallout({super.key, required this.game});

  final ChachaGame game;

  static const _palettes = [
    (GamePanel.blue, GamePanel.blueEdge),
    (GamePanel.war, GamePanel.warEdge),
    (GamePanel.gold, GamePanel.goldEdge),
    (GamePanel.green, GamePanel.greenEdge),
  ];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: game.stormCall,
      builder: (_, call, _) {
        if (call == null) return const SizedBox.shrink();
        final (colors, edge) = _palettes[call.color.clamp(0, 3)];
        return TweenAnimationBuilder<double>(
          key: ObjectKey(call),
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 1800),
          builder: (_, v, _) {
            final inK = Curves.easeOutBack.transform((v / 0.2).clamp(0.0, 1.0));
            // La sortie : l'annonce rétrécit et file vers le haut, vite, pour rendre le ciel au pilote.
            final outK = Curves.easeInBack.transform(((v - 0.74) / 0.26).clamp(0.0, 1.0));
            final wobble = v < 0.4 ? math.sin(v * 60) * 0.02 * (1 - v / 0.4) : 0.0;
            final h = MediaQuery.sizeOf(context).height;
            // À droite de l'avion, jamais dessus : plus bas quand il vole haut, plus haut quand il vole bas.
            return Align(
              alignment: Alignment(0.78, call.low ? 0.1 : -0.34),
              child: Opacity(
                opacity: inK.clamp(0.0, 1.0) * (1 - outK.clamp(0.0, 1.0)),
                child: Transform.translate(
                  offset: Offset(30 * outK, -h * 0.35 * outK),
                  child: Transform.rotate(
                    angle: -0.06 + wobble,
                    child: Transform.scale(
                      scale: (1.8 - 0.8 * inK) * (1 - 0.6 * outK),
                      // Toujours dans l'écran, même sur un petit téléphone couché.
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.44),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              GamePanel(
                                colors: colors,
                                edge: edge,
                                radius: 999,
                                padding: const EdgeInsets.fromLTRB(14, 3, 14, 4),
                                child: Text(
                                  call.kicker,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 2,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 2),
                              _Outlined(call.title, edge: edge, fill: colors.first),
                              const SizedBox(height: 4),
                              GamePanel(
                                colors: GamePanel.white,
                                edge: GamePanel.whiteEdge,
                                radius: 999,
                                padding: const EdgeInsets.fromLTRB(14, 3, 14, 5),
                                child: Text(
                                  call.line,
                                  style: const TextStyle(
                                    color: Color(0xFF14233F),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                    shadows: [],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Un grand titre de jeu : un épais contour de couleur, le blanc par-dessus et une ombre portée.
class _Outlined extends StatelessWidget {
  const _Outlined(this.text, {required this.edge, required this.fill});

  final String text;
  final Color edge, fill;

  @override
  Widget build(BuildContext context) {
    const size = 40.0;
    return Stack(
      children: [
        Transform.translate(
          offset: const Offset(0, 4),
          child: Text(
            text,
            style: TextStyle(
              fontSize: size,
              fontWeight: FontWeight.w900,
              height: 1.05,
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 9
                ..strokeJoin = StrokeJoin.round
                ..color = Color.lerp(edge, Colors.black, 0.3)!,
            ),
          ),
        ),
        Text(
          text,
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w900,
            height: 1.05,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 9
              ..strokeJoin = StrokeJoin.round
              ..color = edge,
          ),
        ),
        Text(
          text,
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w900,
            height: 1.05,
            foreground: Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.white, Color.lerp(fill, Colors.white, 0.55)!],
              ).createShader(const Rect.fromLTWH(0, 0, 10, size * 1.05)),
          ),
        ),
      ],
    );
  }
}

// --------------------------------------------------------------- l'arrivée

/// Posé à N'djili le 30 juin 2027 : les années d'indépendance, le message au pays,
/// les « Vive… », puis le bilan du pilote.
class FinaleView extends StatefulWidget {
  const FinaleView({super.key, required this.game, required this.bilan});

  final ChachaGame game;
  final WidgetBuilder bilan;

  @override
  State<FinaleView> createState() => _FinaleViewState();
}

class _FinaleViewState extends State<FinaleView> with SingleTickerProviderStateMixin {
  // La fête part du moment de l'atterrissage : « ?avance= » permet d'en capturer chaque étape.
  late final _clock = AnimationController(vsync: this, duration: const Duration(minutes: 3))
    ..value = (widget.game.phaseTime / 180).clamp(0.0, 1.0)
    ..forward();
  bool _bilan = false;
  int _cheered = -1;

  static const _years = 2027 - 1960;
  static const _titleAt = 2.5, _presidentAt = 6.4, _pilotAt = 12.6, _messageAt = 18.4, _typing = 34.0, _cheerGap = 1.6;
  static const cheers = [
    'Vive le Congo !',
    'Vive l\'indépendance !',
    'Vive le pays de Lumumba !',
    'Vive le pays de Kasa-Vubu !',
  ];

  /// Le message au pays ; ce qui est entre ** s'écrit en gras. Il passe paragraphe par paragraphe, comme des pages.
  late final _pages = [
    for (final p
        in ('**$_years ans** de parcours pour le Congo.\n\n'
                'Le Congo va s\'élever. **Le Congo est un pays fort**, et nos enfants doivent le savoir.\n\n'
                'La puissance d\'un pays ne réside pas seulement dans sa géographie, mais dans la mentalité de sa population '
                'et de sa jeunesse : bâtir un Congo **dans l\'unité et dans l\'amour**, afin qu\'il soit prospère.\n\n'
                'Nos divergences politiques et ethniques doivent être bannies, pour que nous développions le Congo ensemble. '
                '**Nous n\'avons qu\'un seul pays.**\n\n'
                'Merci à tout le monde. Merci au **Dieu Tout-Puissant** qui nous a protégés.')
            .split('\n\n'))
      _parse(p),
  ];

  /// Le temps de lire une page une fois écrite, avant la suivante.
  static const _hold = 1.8;

  late final List<int> _lengths = [for (final p in _pages) p.fold(0, (n, s) => n + s.$1.length)];

  /// Le moment où chaque page commence à s'écrire, et celui où le message est fini.
  late final List<double> _starts = () {
    final out = <double>[];
    var at = _messageAt;
    for (final l in _lengths) {
      out.add(at);
      at += l / _typing + _hold;
    }
    // La dernière page reste : le temps de signer.
    out.add(at + 4.2);
    return out;
  }();

  double get _messageEnd => _starts.last;
  double get _cheersAt => _messageEnd + 0.8;
  double get _doneAt => _cheersAt + cheers.length * _cheerGap + 1.5;

  static List<(String, bool)> _parse(String text) {
    final parts = text.split('**');
    return [
      for (var i = 0; i < parts.length; i++)
        if (parts[i].isNotEmpty) (parts[i], i.isOdd),
    ];
  }

  @override
  void initState() {
    super.initState();
    _clock.addListener(_onTick);
  }

  void _onTick() {
    final e = _elapsed;
    if (e >= _cheersAt) {
      final i = ((e - _cheersAt) / _cheerGap).floor();
      if (i != _cheered && i < cheers.length) {
        _cheered = i;
        widget.game.cheer();
      }
    }
    if (e >= _doneAt && !_bilan) setState(() => _bilan = true);
  }

  /// La fête attend la fin des trois messages de la cabine, juste après l'atterrissage.
  static const _lead = 15.0;

  double get _elapsed => _clock.value * 180 - _lead;

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  double _in(double from, [double over = 0.6]) => ((_elapsed - from) / over).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    int page0(double e) {
      var p = 0;
      while (p < _pages.length - 1 && e >= _starts[p + 1]) {
        p++;
      }
      return p;
    }

    if (_bilan) return widget.bilan(context);
    return AnimatedBuilder(
      animation: _clock,
      builder: (context, _) {
        final e = _elapsed;
        final title = Curves.easeOutBack.transform(_in(_titleAt, 0.8));
        final compact = Curves.easeInOutCubic.transform(_in(_presidentAt - 0.8, 0.8));
        final count = (Curves.easeOutCubic.transform(_in(_titleAt, 2.2)) * _years).round();
        final message = _in(_messageAt, 0.5);
        // Le président de la République d'abord ; sa photo passe, puis vient le message du concepteur.
        final president = _in(_presidentAt, 0.6) * (1 - _in(_pilotAt - 0.6, 0.5));
        // Puis le pilote qui nous a conduits : la personne qui joue, sous son nom.
        final pilote = _in(_pilotAt, 0.6) * (1 - _in(_messageAt - 0.6, 0.5));
        final signe = page0(e) == _pages.length - 1 ? ((e - _starts[_pages.length - 1] - _lengths.last / _typing - 0.3) / 2.4).clamp(0.0, 1.0) : 0.0;
        final cheering = e >= _cheersAt;
        final cheer = cheering ? ((e - _cheersAt) / _cheerGap).floor().clamp(0, cheers.length - 1) : -1;
        final cheerT = cheering ? ((e - _cheersAt) % _cheerGap) / _cheerGap : 0.0;
        final page = page0(e);
        return Stack(
          children: [
            Align(
              alignment: Alignment.bottomRight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 0, 14, 12),
                child: GlassButton(
                  onTap: () => setState(() => _bilan = true),
                  radius: 999,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Passer', style: TextStyle(fontSize: 14)),
                      SizedBox(width: 4),
                      Icon(Icons.fast_forward_rounded, size: 18),
                    ],
                  ),
                ),
              ),
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (title > 0)
                      Transform.scale(
                        scale: title,
                        child: _Title(count: count, compact: compact, birthday: _in(_titleAt + 2.4), spin: e),
                      ),
                    if (pilote > 0)
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Opacity(
                            opacity: pilote,
                            child: Transform.scale(scale: 0.86 + 0.14 * Curves.easeOutBack.transform(_in(_pilotAt, 0.7)), child: const _PilotCard()),
                          ),
                        ),
                      ),
                    if (president > 0)
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Opacity(
                            opacity: president,
                            child: Transform.scale(scale: 0.86 + 0.14 * Curves.easeOutBack.transform(_in(_presidentAt, 0.7)), child: const _PresidentCard()),
                          ),
                        ),
                      ),
                    if (message > 0 && !cheering)
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Transform.translate(
                            offset: Offset(0, (1 - Curves.easeOutCubic.transform(message)) * 40),
                            child: Opacity(
                              opacity: message,
                              child: _MessageCard(
                                page: page,
                                pages: _pages.length,
                                signe: page == _pages.length - 1 ? signe : null,
                                child: _typed(_pages[page], ((e - _starts[page]) * _typing).floor(), _lengths[page]),
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (cheering)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Transform.scale(
                          scale: 0.6 + 0.4 * Curves.elasticOut.transform((cheerT * 2.2).clamp(0.0, 1.0)),
                          child: GamePanel(
                            key: ValueKey(cheer),
                            colors: GamePanel.gold,
                            edge: GamePanel.goldEdge,
                            radius: 999,
                            padding: const EdgeInsets.fromLTRB(26, 8, 26, 10),
                            child: Text(
                              cheers[cheer],
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 34,
                                fontWeight: FontWeight.w900,
                                height: 1.1,
                                shadows: [Shadow(color: Color(0xAA6A3A00), offset: Offset(0, 2.5))],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Une page du message, tapée lettre après lettre, avec un curseur qui clignote.
  Widget _typed(List<(String, bool)> segments, int shown, int length) {
    final spans = <TextSpan>[];
    var left = math.max(0, shown);
    for (final (text, bold) in segments) {
      final part = text.substring(0, math.min(left, text.length));
      final rest = text.substring(part.length);
      left -= part.length;
      final style = bold ? const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFFD62839)) : null;
      spans.add(TextSpan(text: part, style: style));
      // Le reste est déjà là, invisible : la carte garde sa taille pendant que la page s'écrit.
      if (rest.isNotEmpty) {
        spans.add(
          TextSpan(
            text: rest,
            style: (style ?? const TextStyle()).copyWith(color: const Color(0x00000000)),
          ),
        );
      }
    }
    if (shown < length && (_elapsed * 2).floor().isEven) {
      spans.insert(
        spans.indexWhere((s) => s.style?.color == const Color(0x00000000)).clamp(0, spans.length),
        const TextSpan(
          text: '▍',
          style: TextStyle(color: Color(0xFF1748C2)),
        ),
      );
    }
    return Text.rich(
      TextSpan(children: spans),
      style: const TextStyle(
        color: Color(0xFF14233F),
        fontSize: 16,
        height: 1.4,
        fontWeight: FontWeight.w700,
        shadows: [],
      ),
    );
  }
}

/// Le président de la République au jour du 30 juin 2027 : sa photo en grand, son nom, sa fonction.
class _PresidentCard extends StatelessWidget {
  const _PresidentCard();

  @override
  Widget build(BuildContext context) => GamePanel(
    colors: GamePanel.gold,
    edge: GamePanel.goldEdge,
    padding: const EdgeInsets.all(8),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.asset(
            archivePhotos['president']!.asset,
            width: 150,
            height: 170,
            fit: BoxFit.cover,
            alignment: const Alignment(0, -0.6),
            errorBuilder: (_, _, _) => const SizedBox(width: 150, height: 170),
          ),
        ),
        const SizedBox(width: 16),
        const Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('30 JUIN 2027', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.6)),
              SizedBox(height: 4),
              Text('Félix Tshisekedi', style: TextStyle(color: Colors.white, fontSize: 25, height: 1.1, fontWeight: FontWeight.w900)),
              SizedBox(height: 6),
              Text('Président de la République\nDémocratique du Congo', style: TextStyle(color: Colors.white, fontSize: 14, height: 1.3, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
        const SizedBox(width: 14),
      ],
    ),
  );
}

/// Le pilote qui nous a conduits : la photo et le nom de la personne qui joue.
class _PilotCard extends StatelessWidget {
  const _PilotCard();

  @override
  Widget build(BuildContext context) {
    final nom = pilotName.value?.trim() ?? '', photo = pilotPhoto.value;
    return GamePanel(
      padding: const EdgeInsets.fromLTRB(16, 14, 26, 16),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Color(0xFFFFF1A8), Color(0xFFE0A100), Color(0xFFFFD34D)])),
            child: CircleAvatar(
              radius: 50,
              backgroundColor: const Color(0xFF0B2A7E),
              backgroundImage: photo == null ? null : MemoryImage(photo),
              child: photo == null ? const Icon(Icons.person_rounded, color: Colors.white, size: 58) : null,
            ),
          ),
          const SizedBox(width: 18),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('LE PILOTE QUI NOUS A CONDUITS', style: TextStyle(color: Color(0xFFFFD34D), fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.4)),
                const SizedBox(height: 6),
                Text(
                  nom.isEmpty ? 'PiloPilo' : nom,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 28, height: 1.1, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                const Text('De 1960 à 2027, merci commandant.', style: TextStyle(color: Colors.white, fontSize: 14, height: 1.3, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// La carte blanche du message au pays, avec les pages en points, et la signature à la fin.
class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.page, required this.pages, required this.child, this.signe});

  /// Où en est la signature, sur la dernière page.
  final double? signe;

  final int page, pages;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GamePanel(
      colors: GamePanel.white,
      edge: GamePanel.whiteEdge,
      padding: const EdgeInsets.fromLTRB(14, 10, 18, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                padding: const EdgeInsets.all(2.5),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [Color(0xFFFFF1A8), Color(0xFFE0A100), Color(0xFFFFD34D)]),
                  boxShadow: [BoxShadow(color: Color(0x55000000), offset: Offset(0, 2))],
                ),
                child: const DecoratedBox(
                  decoration: BoxDecoration(shape: BoxShape.circle, color: Color(0xFF1748C2)),
                  child: Icon(Icons.edit_rounded, color: Colors.white, size: 19),
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'MESSAGE POUR LE CONGO',
                  style: TextStyle(color: Color(0xFF1748C2), fontSize: 12.5, fontWeight: FontWeight.w900, letterSpacing: 1.2, shadows: []),
                ),
              ),
              // Les pages du message : la page en cours s'allonge.
              for (var i = 0; i < pages; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.only(left: 4),
                  width: i == page ? 18 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: i <= page ? const Color(0xFFF5A800) : const Color(0x3314233F),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            transitionBuilder: (c, a) => FadeTransition(
              opacity: a,
              child: SlideTransition(
                position: Tween(begin: const Offset(0.08, 0), end: Offset.zero).animate(a),
                child: c,
              ),
            ),
            child: KeyedSubtree(key: ValueKey(page), child: child),
          ),
          if (signe case final k?) Align(alignment: Alignment.centerRight, child: Signature(trace: k)),
        ],
      ),
    );
  }
}

/// « 67 ans d'indépendance » : un sceau doré qui compte jusqu'à 67 devant des rayons qui tournent,
/// la date sur un ruban rouge, puis « Joyeux anniversaire, Congo ! ». Il rapetisse quand le message arrive.
class _Title extends StatelessWidget {
  const _Title({required this.count, required this.compact, required this.birthday, required this.spin});

  final int count;
  final double compact;
  final double birthday;
  final double spin;

  @override
  Widget build(BuildContext context) {
    final seal = 118 - 62 * compact;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Transform.scale(
          scale: 1 - 0.2 * compact,
          child: const GamePanel(
            colors: GamePanel.war,
            edge: GamePanel.warEdge,
            radius: 999,
            padding: EdgeInsets.fromLTRB(14, 3, 14, 4),
            child: Text(
              '30 JUIN 2027 · KINSHASA',
              style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w900, letterSpacing: 2),
            ),
          ),
        ),
        SizedBox(height: 6 - 3 * compact),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: seal,
              height: seal,
              child: CustomPaint(
                painter: _SealPainter(spin),
                child: Center(
                  child: Text(
                    '$count',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: seal * 0.42,
                      fontWeight: FontWeight.w900,
                      height: 1,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      shadows: const [Shadow(color: Color(0xAA6A3A00), offset: Offset(0, 3))],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ANS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 34 - 14 * compact,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    shadows: const [Shadow(color: Color(0xAA001040), offset: Offset(0, 2.5), blurRadius: 3)],
                  ),
                ),
                Text(
                  'D\'INDÉPENDANCE',
                  style: TextStyle(
                    color: ChachaColors.yellow,
                    fontSize: 20 - 7 * compact,
                    height: 1.1,
                    fontWeight: FontWeight.w900,
                    shadows: const [Shadow(color: Color(0xAA001040), offset: Offset(0, 2), blurRadius: 3)],
                  ),
                ),
              ],
            ),
          ],
        ),
        if (birthday > 0 && compact < 1)
          Opacity(
            opacity: birthday * (1 - compact),
            child: Transform.scale(
              scale: 0.8 + 0.2 * Curves.easeOutBack.transform(birthday),
              child: const Padding(
                padding: EdgeInsets.only(top: 8),
                child: GamePanel(
                  colors: GamePanel.white,
                  edge: GamePanel.whiteEdge,
                  radius: 999,
                  padding: EdgeInsets.fromLTRB(16, 5, 16, 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.cake_rounded, color: Color(0xFFD62839), size: 20),
                      SizedBox(width: 7),
                      Text(
                        'Joyeux anniversaire, Congo !',
                        style: TextStyle(
                          color: Color(0xFF14233F),
                          fontSize: 17,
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
  }
}

/// Le sceau doré : des rayons qui tournent doucement derrière, la tranche, le disque bombé et son anneau.
class _SealPainter extends CustomPainter {
  _SealPainter(this.spin);

  final double spin;

  @override
  void paint(Canvas c, Size s) {
    final o = s.center(Offset.zero);
    final r = s.width / 2;
    // Les rayons de lumière, une branche sur deux.
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(spin * 0.35);
    final ray = Paint()..color = const Color(0x55FFE680);
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6;
      c.drawPath(
        Path()
          ..moveTo(0, 0)
          ..lineTo(math.cos(a - 0.12) * r, math.sin(a - 0.12) * r)
          ..lineTo(math.cos(a + 0.12) * r, math.sin(a + 0.12) * r)
          ..close(),
        ray,
      );
    }
    c.restore();
    final d = r * 0.72;
    c.drawCircle(o + Offset(0, r * 0.07), d, Paint()..color = const Color(0xFF8A4E00));
    c.drawCircle(
      o,
      d,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.45),
          radius: 1.05,
          colors: [Color(0xFFFFF1A0), Color(0xFFF5B818), Color(0xFFD98000)],
          stops: [0, 0.55, 1],
        ).createShader(Rect.fromCircle(center: o, radius: d)),
    );
    c.drawCircle(
      o,
      d * 0.8,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, r * 0.03)
        ..color = const Color(0x998A4E00),
    );
    c.drawCircle(
      o,
      d,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2, r * 0.05)
        ..color = Colors.white,
    );
    c.drawOval(
      Rect.fromCenter(center: o + Offset(-d * 0.3, -d * 0.5), width: d * 0.7, height: d * 0.28),
      Paint()..color = const Color(0x66FFFFFF),
    );
  }

  @override
  bool shouldRepaint(_SealPainter old) => old.spin != spin;
}

/// Le cri du pilote dans le nuage noir (« Mama nanga ! ») : une bulle de jeu dorée qui saute au-dessus de l'avion.
class ShoutBubble extends StatelessWidget {
  const ShoutBubble({super.key, required this.game});

  final ChachaGame game;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: game.shout,
      builder: (context, text, _) {
        if (text == null) return const SizedBox.shrink();
        final size = MediaQuery.sizeOf(context);
        final above = game.planeY > size.height * 0.3;
        final left = (game.planeX - 20).clamp(12.0, math.max(12.0, size.width - 240)).toDouble();
        final gap = game.planeLength * 0.12 + 12;
        return Stack(
          children: [
            Positioned(
              left: left,
              top: above ? null : game.planeY + gap,
              bottom: above ? size.height - game.planeY + gap : null,
              child: TweenAnimationBuilder<double>(
                key: ValueKey(text),
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 420),
                curve: Curves.elasticOut,
                builder: (_, k, child) => Transform.rotate(
                  angle: -0.06,
                  child: Transform.scale(scale: 0.4 + 0.6 * k, alignment: Alignment.bottomLeft, child: child),
                ),
                child: GamePanel(
                  colors: GamePanel.gold,
                  edge: GamePanel.goldEdge,
                  radius: 16,
                  padding: const EdgeInsets.fromLTRB(10, 6, 14, 7),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('😱', style: TextStyle(fontSize: 20)),
                      const SizedBox(width: 6),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            text.split('\n').first,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                              shadows: [Shadow(color: Color(0x55000000), offset: Offset(0, 1.5), blurRadius: 2)],
                            ),
                          ),
                          if (text.contains('\n'))
                            Text(
                              text.split('\n').last,
                              style: const TextStyle(
                                color: Color(0xFFFFF4CC),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Le bureau de change : quand la monnaie change (1967, 1993, 1998), un grand panneau doré montre l'ancien billet
/// qui s'en va, le nouveau qui arrive, le montant du pilote qui se convertit sous ses yeux et la règle de l'échange.
/// À la fin, le panneau rapetisse et file vers l'argent du pilote, en haut à droite : c'est là qu'est son argent.
class MoneySwapView extends StatefulWidget {
  const MoneySwapView({super.key, required this.game});

  final ChachaGame game;

  @override
  State<MoneySwapView> createState() => _MoneySwapViewState();
}

class _MoneySwapViewState extends State<MoneySwapView> with SingleTickerProviderStateMixin {
  static const _seconds = 6.6;
  // Créée tout de suite : créée seulement à la fermeture de l'écran, elle cherchait un parent déjà parti.
  late final AnimationController _c;
  MoneySwap? _swap;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: (_seconds * 1000).round()),
    );
    widget.game.moneySwap.addListener(_start);
    _start();
  }

  void _start() {
    final s = widget.game.moneySwap.value;
    if (s == null || s == _swap) return;
    setState(() => _swap = s);
    _c.forward(from: 0).whenComplete(() {
      if (mounted && widget.game.moneySwap.value == s) widget.game.moneySwap.value = null;
    });
  }

  @override
  void dispose() {
    widget.game.moneySwap.removeListener(_start);
    _c.dispose();
    super.dispose();
  }

  static String _fmt(int v) {
    final s = v.abs().toString();
    final b = StringBuffer(v < 0 ? '-' : '');
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(' ');
      b.write(s[i]);
    }
    return b.toString();
  }

  /// 0 avant [from] secondes, 1 après [from] + [length].
  double _step(double from, double length, [Curve curve = Curves.easeOutCubic]) =>
      curve.transform(((_c.value * _seconds - from) / length).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final swap = _swap;
    if (swap == null) return const SizedBox.shrink();
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) {
        if (_c.value <= 0 || _c.value >= 1) return const SizedBox.shrink();
        final pop = _step(0, 0.6, Curves.elasticOut);
        // L'échange : l'ancien billet part, les pièces filent, le nouveau arrive et le montant se convertit.
        final melt = _step(1.2, 1.5, Curves.easeInOutCubic);
        final shown = (swap.before + (swap.after - swap.before) * melt).round();
        final done = melt >= 1;
        // Puis le panneau file vers l'argent, en haut à droite.
        final fly = _step(_seconds - 0.85, 0.8, Curves.easeInCubic);
        return Stack(
          children: [
            // Un voile léger derrière, le temps de l'échange : on comprend que c'est important.
            Positioned.fill(child: ColoredBox(color: Color.fromRGBO(0, 8, 30, 0.35 * pop.clamp(0.0, 1.0) * (1 - fly)))),
            Align(
              alignment: Alignment.lerp(const Alignment(0, -0.2), const Alignment(0.92, -0.98), fly)!,
              child: Transform.scale(
                scale: (0.5 + 0.5 * pop) * (1 - 0.82 * fly),
                child: Opacity(
                  opacity: 1 - fly * fly,
                  child: SizedBox(
                    width: 480,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.topCenter,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: GamePanel(
                            colors: GamePanel.gold,
                            edge: GamePanel.goldEdge,
                            radius: 20,
                            padding: const EdgeInsets.fromLTRB(16, 22, 16, 12),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  swap.title,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  height: 74,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      _billSide(swap.from, 1 - melt * 0.6, -1),
                                      Expanded(child: _Coins(t: _step(1.0, 1.9, Curves.linear))),
                                      _billSide(swap.to, 0.25 + 0.75 * melt, 1),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                // Le montant du pilote : il se convertit, puis il se pose en vert.
                                GamePanel(
                                  colors: done ? GamePanel.green : GamePanel.white,
                                  edge: done ? GamePanel.greenEdge : GamePanel.whiteEdge,
                                  radius: 999,
                                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        done ? Icons.account_balance_wallet_rounded : Icons.sync_rounded,
                                        color: done ? Colors.white : const Color(0xFF1748C2),
                                        size: 22,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${_fmt(shown)} ${melt > 0.5 ? swap.to : swap.from}',
                                        style: TextStyle(
                                          color: done ? Colors.white : const Color(0xFF14233F),
                                          fontSize: 26,
                                          height: 1.1,
                                          fontWeight: FontWeight.w900,
                                          fontFeatures: const [FontFeature.tabularFigures()],
                                          shadows: done ? null : const [],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 7),
                                Opacity(
                                  opacity: _step(2.8, 0.5),
                                  child: Text(
                                    '${swap.rate} · ton argent est déjà changé',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Le ruban rouge en haut : la nouvelle monnaie et sa date.
                        GamePanel(
                          colors: GamePanel.war,
                          edge: GamePanel.warEdge,
                          radius: 999,
                          padding: const EdgeInsets.fromLTRB(14, 4, 14, 5),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.currency_exchange_rounded, color: Colors.white, size: 16),
                              const SizedBox(width: 6),
                              Text(
                                'NOUVELLE MONNAIE · ${swap.date.toUpperCase()}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ],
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
    );
  }

  /// Un billet et son nom : l'ancien (à gauche) pâlit et penche, le nouveau (à droite) arrive en tournant.
  Widget _billSide(String code, double k, int side) {
    final turn = side < 0 ? -0.12 * (1 - k) : 0.5 * (1 - k);
    return Opacity(
      opacity: k.clamp(0.0, 1.0),
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.002)
          ..rotateY(turn)
          ..scaleByDouble(0.8 + 0.2 * k, 0.8 + 0.2 * k, 1, 1),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Bill(code),
            const SizedBox(height: 3),
            Text(
              currencyName(code).toUpperCase(),
              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1),
            ),
          ],
        ),
      ),
    );
  }
}

/// Un billet en relief : la vraie photo quand on l'a (zaïre, nouveau zaïre, franc congolais), sinon un billet dessiné.
class _Bill extends StatelessWidget {
  const _Bill(this.code);

  final String code;

  @override
  Widget build(BuildContext context) {
    final photo = switch (code) {
      'Z' => archivePhotos['billet1z'],
      'NZ' => archivePhotos['billetnz'],
      'FC' => archivePhotos['billet1f'],
      _ => null,
    };
    return Container(
      width: 96,
      height: 52,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white, width: 2.5),
        color: const Color(0xFF6E8F4E),
        boxShadow: const [BoxShadow(color: Color(0x88000000), offset: Offset(0, 3), blurRadius: 3)],
      ),
      clipBehavior: Clip.antiAlias,
      child: photo != null
          ? Image.asset(photo.asset, fit: BoxFit.cover, cacheWidth: 260, errorBuilder: (_, _, _) => _drawn())
          : _drawn(),
    );
  }

  /// Le billet dessiné : un fond vert, un médaillon, et le nom de la monnaie.
  Widget _drawn() => Container(
    decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF9DB872), Color(0xFF5E7E40)])),
    child: Row(
      children: [
        const SizedBox(width: 6),
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0x55FFFFFF),
            border: Border.all(color: const Color(0xAAFFFFFF), width: 1.5),
          ),
          child: const Icon(Icons.account_balance_rounded, color: Colors.white, size: 17),
        ),
        Expanded(
          child: Center(
            child: Text(
              code,
              style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Les pièces dorées qui filent de l'ancien billet vers le nouveau, sur une flèche.
class _Coins extends StatelessWidget {
  const _Coins({required this.t});

  final double t;

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _CoinsPainter(t), size: const Size.fromHeight(74));
}

class _CoinsPainter extends CustomPainter {
  _CoinsPainter(this.t);

  final double t;

  @override
  void paint(Canvas c, Size s) {
    final y = s.height * 0.4;
    // La flèche, en pointillés blancs.
    final dash = Paint()
      ..color = const Color(0xCCFFFFFF)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var x = 8.0; x < s.width - 22; x += 12) {
      c.drawLine(Offset(x, y), Offset(x + 5, y), dash);
    }
    c.drawPath(
      Path()
        ..moveTo(s.width - 20, y - 8)
        ..lineTo(s.width - 8, y)
        ..lineTo(s.width - 20, y + 8)
        ..close(),
      Paint()..color = Colors.white,
    );
    if (t <= 0 || t >= 1) return;
    // Cinq pièces qui sautent en arc l'une après l'autre.
    for (var i = 0; i < 5; i++) {
      final k = ((t - i * 0.12) / 0.5).clamp(0.0, 1.0);
      if (k <= 0 || k >= 1) continue;
      final p = Offset(8 + (s.width - 24) * k, y - math.sin(k * math.pi) * 26);
      c.drawCircle(p + const Offset(0, 2), 8, Paint()..color = const Color(0xFF8A4E00));
      c.drawCircle(p, 8, Paint()..color = const Color(0xFFFFD84A));
      c.drawCircle(
        p,
        8,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = Colors.white,
      );
      c.drawCircle(p, 3.5, Paint()..color = const Color(0xFFF5A800));
    }
  }

  @override
  bool shouldRepaint(_CoinsPainter old) => old.t != t;
}
