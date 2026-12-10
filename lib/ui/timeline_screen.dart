import 'package:flutter/material.dart';

import '../data/history_events.dart';
import '../theme/chacha_colors.dart';
import 'glass.dart';
import 'sky_page.dart';

/// Les dates à retenir, de 1960 à 2027 : une frise à relire après le vol, pour les élèves.
///
/// [caught] = les titres des médaillons attrapés pendant le vol, cochés dans la liste.
class TimelineScreen extends StatelessWidget {
  const TimelineScreen({super.key, this.caught = const {}});

  final Set<String> caught;

  static const _finale = HistoryEvent(
    2027.5,
    EventKind.glory,
    '30 juin 2027',
    'Tout le pays',
    '67 ans d\'indépendance',
    'Le vol s\'achève : le Congo fête ses 67 ans au son d\'« Indépendance Cha Cha ».',
  );

  @override
  Widget build(BuildContext context) {
    final events = [...historyEvents, _finale];
    final decades = <int, List<HistoryEvent>>{};
    for (final e in events) {
      decades.putIfAbsent(e.year ~/ 10 * 10, () => []).add(e);
    }
    return SkyPage(
      title: 'Les dates à retenir',
      tag: '1960 – 2027',
      trailing: caught.isEmpty
          ? null
          : Glass(
              radius: 12,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: Text(
                '${caught.length} médaillons attrapés',
                style: const TextStyle(color: ChachaColors.yellow, fontWeight: FontWeight.w800),
              ),
            ),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          for (final MapEntry(key: decade, value: list) in decades.entries) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 12, 0, 8),
              child: Align(alignment: Alignment.centerLeft, child: SkyLabel('Années $decade')),
            ),
            for (final e in list) _Row(event: e, caught: caught.contains(e.title)),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.event, required this.caught});

  final HistoryEvent event;
  final bool caught;

  @override
  Widget build(BuildContext context) {
    final e = event;
    final (icon, color) = switch (e.kind) {
      EventKind.glory => (Icons.emoji_events_rounded, ChachaColors.yellow),
      EventKind.life => (Icons.star_rounded, ChachaColors.skyLight),
      EventKind.obstacle => (e.war ? Icons.warning_amber_rounded : Icons.thunderstorm_rounded, const Color(0xFFFF7A7A)),
      EventKind.memory => (Icons.local_florist_rounded, Colors.white),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      // Un verre bleu nuit assez sombre : le texte se lit aussi devant la bande rouge du drapeau.
      child: Glass(
        tint: const Color(0xB30A2A66),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 150,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.date,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14),
                  ),
                  Text(e.city, style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12)),
                ],
              ),
            ),
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.title,
                    style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 15),
                  ),
                  Text(e.text, style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 13)),
                ],
              ),
            ),
            if (caught) const Icon(Icons.check_circle_rounded, color: Color(0xFF7CF0A6), size: 20),
          ],
        ),
      ),
    );
  }
}
