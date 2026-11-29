import 'package:flutter/material.dart';

import '../app_state.dart';
import '../game/chacha_game.dart';
import '../theme/chacha_colors.dart';
import 'glass.dart';

/// Le carnet de vol : chaque vol gardé sur le téléphone, réussi ou tombé, avec jusqu'où il est allé,
/// l'argent gagné, les points et le temps. On l'ouvre depuis la fin d'un vol ou depuis le parcours.
class FlightLogScreen extends StatelessWidget {
  const FlightLogScreen({super.key, this.justNow = false});

  /// Ouvert à la fin d'un vol : le premier de la liste est « ce vol ».
  final bool justNow;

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
          child: ValueListenableBuilder(
            valueListenable: flights,
            builder: (_, list, _) => Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      GameRoundButton(
                        onTap: () => Navigator.of(context).pop(),
                        icon: Icons.arrow_back_rounded,
                        size: 38,
                      ),
                      const SizedBox(width: 12),
                      const Icon(Icons.menu_book_rounded, color: ChachaColors.yellow, size: 24),
                      const SizedBox(width: 8),
                      const Text(
                        'Mon carnet de vol',
                        style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (list.isEmpty)
                    const Expanded(
                      child: Center(
                        child: Text(
                          'Pas encore de vol. Décolle de N\'djili : chaque vol s\'écrit ici.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                      ),
                    )
                  else ...[
                    _Summary(list),
                    const SizedBox(height: 10),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.only(bottom: 16),
                        itemCount: list.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, i) => _FlightCard(list[i], now: justNow && i == 0),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Le total du carnet, en quatre chiffres.
class _Summary extends StatelessWidget {
  const _Summary(this.list);

  final List<FlightRecord> list;

  @override
  Widget build(BuildContext context) {
    final wins = list.where((f) => f.won).length;
    final far = list.map((f) => f.year).reduce((a, b) => a > b ? a : b);
    final best = list.map((f) => f.score).reduce((a, b) => a > b ? a : b);
    return Row(
      children: [
        _Tile(Icons.flight_takeoff_rounded, 'Vols', '${list.length}'),
        _Tile(Icons.flag_rounded, 'Arrivées', '$wins', gold: wins > 0),
        _Tile(Icons.route_rounded, 'Le plus loin', far >= 2027.49 ? '30/06/2027' : '${far.floor()}'),
        _Tile(Icons.star_rounded, 'Meilleur score', _spaced(best)),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.icon, this.label, this.value, {this.gold = false});

  final IconData icon;
  final String label, value;
  final bool gold;

  @override
  Widget build(BuildContext context) {
    final ink = gold ? Colors.white : const Color(0xFF1748C2);
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: GamePanel(
          colors: gold ? GamePanel.gold : GamePanel.white,
          edge: gold ? GamePanel.goldEdge : GamePanel.whiteEdge,
          radius: 14,
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 7),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 13, color: ink),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      label.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: ink,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                        shadows: gold ? null : const [],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: TextStyle(
                    color: gold ? Colors.white : const Color(0xFF14233F),
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    shadows: gold ? null : const [],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Un vol du carnet : réussi en or, tombé en blanc avec sa raison ; puis ce qu'il a rapporté.
class _FlightCard extends StatelessWidget {
  const _FlightCard(this.f, {this.now = false});

  final FlightRecord f;
  final bool now;

  @override
  Widget build(BuildContext context) {
    final d = f.date;
    String two(int n) => n.toString().padLeft(2, '0');
    final when = '${two(d.day)}/${two(d.month)}/${d.year} · ${two(d.hour)}h${two(d.minute)}';
    final scale = ChachaGame.scaleFor(f.currency);
    final cur = f.currency;
    final earned = f.earned;
    const ink = Color(0xFF14233F);
    return GamePanel(
      colors: f.won ? GamePanel.gold : GamePanel.white,
      edge: f.won ? GamePanel.goldEdge : GamePanel.whiteEdge,
      radius: 16,
      padding: const EdgeInsets.fromLTRB(10, 8, 12, 9),
      child: Row(
        children: [
          GameBadge(
            f.won ? Icons.flag_rounded : Icons.flight_land_rounded,
            color: f.won ? const Color(0xFF22B45A) : const Color(0xFFD62839),
            ink: Colors.white,
            size: 38,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (now)
                      Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.fromLTRB(8, 1, 8, 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2367E8),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const Text(
                          'CE VOL',
                          style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900),
                        ),
                      ),
                    Flexible(
                      child: Text(
                        f.won ? 'Mission accomplie · Kinshasa, 30 juin 2027' : 'Crash en ${f.year.floor()}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: f.won ? Colors.white : ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          shadows: f.won ? null : const [],
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  [when, if (f.why.isNotEmpty) f.why].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: f.won ? Colors.white : const Color(0xFF4A5E80),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    shadows: f.won ? null : const [],
                  ),
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (earned != null)
                      _Chip(
                        earned >= 0 ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                        '${earned >= 0 ? 'Gagné' : 'Dépensé'} ${_spaced((earned.abs() * scale).round())} $cur',
                        color: earned >= 0 ? const Color(0xFF128A40) : const Color(0xFFD62839),
                      ),
                    _Chip(Icons.account_balance_wallet_rounded, 'En caisse ${_spaced((f.money * scale).round())} $cur'),
                    _Chip(Icons.star_rounded, '${_spaced(f.score)} points'),
                    _Chip(Icons.workspace_premium_rounded, '${f.medals} médaillons'),
                    if (f.seconds > 0) _Chip(Icons.timer_rounded, _clock(f.seconds)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.icon, this.text, {this.color = const Color(0xFF1748C2)});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(7, 2, 9, 3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 3),
          Text(
            text,
            style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w900, shadows: const []),
          ),
        ],
      ),
    );
  }
}

String _spaced(int n) {
  final s = n.abs().toString();
  final b = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(' ');
    b.write(s[i]);
  }
  return b.toString();
}

String _clock(double s) {
  final h = s ~/ 3600, m = (s % 3600) ~/ 60, r = (s % 60).floor();
  return h > 0 ? '${h}h${m.toString().padLeft(2, '0')}' : '$m min ${r.toString().padLeft(2, '0')}';
}
