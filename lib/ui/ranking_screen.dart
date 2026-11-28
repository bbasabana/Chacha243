import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/medals.dart';
import '../game/achievements.dart';
import '../game/play_games.dart';
import '../game/telemetry.dart';
import '../theme/chacha_colors.dart';
import 'glass.dart';
import 'medal_icon.dart';

/// Le classement du pilote : sa place, sa médaille, jusqu'où il a volé, son meilleur score.
class RankingScreen extends StatefulWidget {
  const RankingScreen({super.key});

  @override
  State<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends State<RankingScreen> {
  late Future<Standing?> _standing = Telemetry.standing();
  Timer? _retry;

  @override
  void initState() {
    super.initState();
    // Hors connexion, on redemande tout seul : dès que le réseau revient, la vraie place s'affiche.
    _retry = Timer.periodic(const Duration(seconds: 12), (_) async {
      final s = await _standing;
      if (!mounted || (s != null && !s.stale)) return;
      setState(() => _standing = Telemetry.standing());
    });
  }

  @override
  void dispose() {
    _retry?.cancel();
    super.dispose();
  }

  String _clock(int s) =>
      s >= 3600 ? '${s ~/ 3600} h ${(s % 3600 ~/ 60).toString().padLeft(2, '0')}' : '${s ~/ 60} min';

  String _score(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ' ');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [ChachaColors.skyDeep, ChachaColors.night],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GameRoundButton(onTap: () => Navigator.of(context).pop(), icon: Icons.arrow_back_rounded, size: 38),
                    const SizedBox(width: 12),
                    const Icon(Icons.emoji_events_rounded, color: ChachaColors.yellow, size: 24),
                    const SizedBox(width: 8),
                    const Text(
                      'Mon classement',
                      style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
                    ),
                    const Spacer(),
                    GameRoundButton(
                      onTap: () => setState(() => _standing = Telemetry.standing()),
                      icon: Icons.refresh_rounded,
                      size: 38,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: FutureBuilder<Standing?>(
                    future: _standing,
                    builder: (_, snap) {
                      if (snap.connectionState != ConnectionState.done) {
                        return const Center(child: CircularProgressIndicator(color: ChachaColors.yellow));
                      }
                      final s = snap.data;
                      if (s == null || s.total == 0) return _offline();
                      return Column(
                        children: [
                          if (s.stale) _banner(),
                          Expanded(child: _content(s)),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Hors connexion : un bandeau doux, les données gardées sur le téléphone, et une nouvelle demande toute seule.
  Widget _banner() => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: GamePanel(
      colors: GamePanel.gold,
      edge: GamePanel.goldEdge,
      radius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_rounded, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Hors connexion : ta dernière place connue. Elle se met à jour dès que tu es en ligne.',
              style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    ),
  );

  /// Jamais classé en ligne et pas de connexion : on montre au moins ce que le téléphone sait de ses vols.
  Widget _offline() {
    final list = flights.value;
    final best = list.isEmpty ? null : list.map((f) => f.year).reduce(math.max);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Glass(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, color: ChachaColors.yellow, size: 34),
              const SizedBox(height: 8),
              const Text(
                'Pas de connexion',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              Text(
                best == null
                    ? 'Vole une première fois, puis connecte-toi à Internet : ta place dans le classement apparaîtra toute seule.'
                    : 'Ton meilleur vol : ${best.floor()} · ${list.length} vol${list.length > 1 ? 's' : ''}.\n'
                          'Ta place dans le classement apparaîtra toute seule dès que tu seras en ligne.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 14, height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _place(int n) => n == 1 ? '1er' : '${n}e';

  Widget _content(Standing s) {
    final mine = medalFor(s.bestYear, s.wins);
    final next = nextMedal(s.bestYear, s.wins);
    // Jusqu'à la prochaine médaille : la part du chemin faite depuis la médaille d'avant.
    final from = mine == null ? 1960 : (mine == medals.last ? 2027 : mine.from);
    final k = next == null ? 1.0 : ((s.bestYear - from) / (next.from - from)).clamp(0.0, 1.0);
    final wide = MediaQuery.sizeOf(context).width > 640;
    final hero = _hero(s, mine, next, k);
    final rivals = _rivals(s);
    return ListView(
      padding: const EdgeInsets.only(bottom: 20),
      children: [
        if (wide)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: 11, child: hero),
                const SizedBox(width: 12),
                Expanded(flex: 9, child: rivals),
              ],
            ),
          )
        else ...[
          hero,
          const SizedBox(height: 12),
          rivals,
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            _fact(Icons.flag_rounded, 'Plus loin', s.wins > 0 ? '2027 ✓' : '${s.bestYear.floor()}'),
            const SizedBox(width: 10),
            _fact(Icons.star_rounded, 'Meilleur score', _score(s.bestScore)),
            const SizedBox(width: 10),
            _fact(Icons.flight_takeoff_rounded, 'Vols', '${s.flights}'),
            const SizedBox(width: 10),
            _fact(Icons.timer_rounded, 'Temps de jeu', _clock(s.seconds)),
          ],
        ),
        _title('LES MÉDAILLES'),
        Row(
          children: [
            for (final m in medals) ...[
              if (m != medals.first) const SizedBox(width: 8),
              Expanded(child: _medalTile(m, mine, s)),
            ],
          ],
        ),
        const SizedBox(height: 16),
        const AchievementsPanel(),
      ],
    );
  }

  static Widget _title(String t) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 8, left: 2),
    child: Text(
      t,
      style: const TextStyle(color: ChachaColors.yellow, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.4),
    ),
  );

  /// Ma place en grand, ma médaille dessinée, et la barre jusqu'à la suivante.
  Widget _hero(Standing s, Medal? mine, Medal? next, double k) => GamePanel(
    padding: const EdgeInsets.fromLTRB(14, 12, 16, 14),
    child: Row(
      children: [
        MedalIcon(mine, size: 74),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    _place(s.rank),
                    style: const TextStyle(color: Colors.white, fontSize: 40, height: 1, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      '/ ${_score(s.total)}',
                      maxLines: 1,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                mine == null ? 'Pilo Pilo · pas encore de médaille' : 'Pilo Pilo · médaille ${mine.name}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: mine == null ? Colors.white : Color.lerp(mine.color, Colors.white, 0.35),
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (next != null) ...[
                const SizedBox(height: 8),
                SizedBox(
                  height: 13,
                  width: double.infinity,
                  child: CustomPaint(painter: _BarPainter(k, next.color)),
                ),
                const SizedBox(height: 3),
                Text(
                  next == medals.last
                      ? 'Diamant : arrive à Kinshasa en 2027'
                      : '${next.name} : vole jusqu\'en ${next.from}',
                  style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );

  /// Les pilotes juste devant moi, puis moi : on voit qui dépasser au prochain vol.
  Widget _rivals(Standing s) {
    Widget row(int place, String name, String what, {bool me = false}) => Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Container(
        padding: const EdgeInsets.fromLTRB(5, 4, 10, 4),
        decoration: BoxDecoration(
          color: me ? const Color(0xFFF5A800) : const Color(0x22FFFFFF),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: me ? Colors.white : const Color(0x33FFFFFF), width: 1.5),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: me ? Colors.white : const Color(0xFF0B2A7E),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                _place(place),
                style: TextStyle(
                  color: me ? const Color(0xFF8A4E00) : Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w900),
              ),
            ),
            Text(
              what,
              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
    final first = s.ahead.firstOrNull;
    return GamePanel(
      colors: GamePanel.green,
      edge: GamePanel.greenEdge,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.trending_up_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 6),
              Text(
                s.rank == 1 ? 'TU ES EN TÊTE' : 'DEVANT TOI',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          for (final a in s.ahead.reversed) row(a.place, a.name, a.arrived ? '2027 ✓' : '${a.year}'),
          row(s.rank, pilotName.value ?? 'Moi', s.wins > 0 ? '2027 ✓' : '${s.bestYear.floor()}', me: true),
          const SizedBox(height: 7),
          Text(
            s.rank == 1
                ? 'Personne devant toi : garde ta place !'
                : first == null
                ? 'Vole plus loin pour monter au classement.'
                : first.arrived
                ? 'Arrive à Kinshasa en 2027 pour dépasser ${first.name}.'
                : 'Vole jusqu\'en ${first.year + 1} pour dépasser ${first.name} !',
            style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }

  Widget _fact(IconData icon, String label, String value) => Expanded(
    child: GamePanel(
      radius: 16,
      padding: const EdgeInsets.fromLTRB(10, 7, 10, 8),
      child: Row(
        children: [
          Icon(icon, color: ChachaColors.yellow, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  /// Une médaille du tableau : gagnée en couleur, celle à venir avec son année, la mienne marquée.
  Widget _medalTile(Medal m, Medal? mine, Standing s) {
    final got = s.wins > 0 || (m != medals.last && s.bestYear >= m.from);
    final isMine = m == mine;
    return GamePanel(
      colors: isMine
          ? GamePanel.gold
          : (got ? GamePanel.blue : const [Color(0xFF3A4A66), Color(0xFF2B3852), Color(0xFF212C42)]),
      edge: isMine ? GamePanel.goldEdge : (got ? GamePanel.blueEdge : const Color(0xFF141B2A)),
      radius: 16,
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            MedalIcon(m, size: 40, locked: !got),
            const SizedBox(height: 4),
            Text(
              m.name,
              style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900),
            ),
            Text(
              isMine ? 'la tienne ✓' : (m == medals.last ? 'arriver en 2027' : 'dès ${m.from}'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withValues(alpha: got ? 1 : 0.75),
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Les succès du pilote : gagnés en couleur, les autres en gris avec où il en est.
/// Avec Play Jeux, un bouton ouvre ses succès Google (ceux que ses amis voient).
class AchievementsPanel extends StatelessWidget {
  const AchievementsPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([Achievements.earned, Achievements.progress, PlayGames.player]),
      builder: (_, _) {
        final got = Achievements.earned.value;
        final points = got.fold(0, (n, a) => n + a.points);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'MES SUCCÈS · ${got.length}/${Achievement.values.length} · $points/1000 PTS',
                  style: const TextStyle(
                    color: ChachaColors.yellow,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.4,
                  ),
                ),
                const Spacer(),
                if (PlayGames.player.value != null)
                  GlassButton(
                    onTap: PlayGames.showAchievements,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    radius: 14,
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.sports_esports_rounded, color: Colors.white, size: 16),
                        SizedBox(width: 6),
                        Text('Voir dans Play Jeux', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (_, box) {
                final cols = box.maxWidth > 700 ? 3 : 2;
                final w = (box.maxWidth - 10 * (cols - 1)) / cols;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [for (final a in Achievement.values) _tile(a, got.contains(a), w)],
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _tile(Achievement a, bool won, double width) {
    final done = Achievements.progress.value[a] ?? 0;
    return SizedBox(
      width: width,
      child: GamePanel(
        radius: 16,
        colors: won ? GamePanel.green : const [Color(0xFF3A4A66), Color(0xFF2B3852), Color(0xFF212C42)],
        edge: won ? GamePanel.greenEdge : const Color(0xFF141B2A),
        padding: const EdgeInsets.fromLTRB(8, 7, 10, 8),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: won ? RadialGradient(colors: [Color.lerp(a.color, Colors.white, 0.35)!, a.color]) : null,
                color: won ? null : Colors.white.withValues(alpha: 0.08),
                border: Border.all(color: won ? Colors.white.withValues(alpha: 0.7) : Colors.white24, width: 1.5),
              ),
              child: Icon(
                won ? a.icon : Icons.lock_rounded,
                color: won ? ChachaColors.night : Colors.white38,
                size: 21,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    a.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: won ? Colors.white : Colors.white70,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    won
                        ? '+${a.points} pts ✓'
                        : a.goal > 1
                        ? '$done/${a.goal} · ${a.how}'
                        : a.how,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: won ? 0.85 : 0.6),
                      fontSize: 11,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// La barre jusqu'à la prochaine médaille : un rail bleu bordé de blanc, rempli de la couleur de la médaille.
class _BarPainter extends CustomPainter {
  _BarPainter(this.k, this.color);

  final double k;
  final Color color;

  @override
  void paint(Canvas c, Size s) {
    final r = Radius.circular(s.height / 2);
    final track = RRect.fromRectAndRadius(Offset.zero & s, r);
    c.drawRRect(track, Paint()..color = const Color(0xFF0B2A7E));
    final w = math.max(s.height, s.width * k.clamp(0.0, 1.0));
    final fill = RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, w, s.height), r);
    c.drawRRect(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(color, Colors.white, 0.5)!, color],
        ).createShader(fill.outerRect),
    );
    c.drawRRect(
      track,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_BarPainter old) => old.k != k || old.color != color;
}
