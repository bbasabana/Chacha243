import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'duel.dart';

/// Comment un duel s'est fini pour moi.
enum DuelResult { pending, won, lost, draw, teamWon, teamLost, cancelled }

/// Un duel joué, gardé sur le téléphone : créé par moi ou une invitation acceptée, avec son résultat.
class DuelRecord {
  DuelRecord({
    required this.id,
    required this.at,
    required this.host,
    required this.hostName,
    required this.mode,
    required this.start,
    required this.target,
    required this.players,
    this.online = false,
    this.result = DuelResult.pending,
    this.year = 0,
  });

  final String id;
  final DateTime at;

  /// Vrai si c'est moi qui ai créé la salle.
  final bool host;
  final String hostName;
  final DuelMode mode;
  final int start, target;
  List<String> players;
  final bool online;
  DuelResult result;

  /// L'année que j'ai atteinte.
  double year;

  Map<String, Object?> toJson() => {
    'id': id,
    'at': at.millisecondsSinceEpoch,
    'h': host,
    'hn': hostName,
    'm': mode.index,
    's': start,
    'g': target,
    'p': players,
    'o': online,
    'r': result.index,
    'y': year,
  };

  static DuelRecord? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'], at = j['at'], m = j['m'], s = j['s'], g = j['g'], r = j['r'];
    if (id is! String || at is! int || m is! int || s is! int || g is! int || r is! int) return null;
    if (m < 0 || m >= DuelMode.values.length || r < 0 || r >= DuelResult.values.length) return null;
    return DuelRecord(
      id: id,
      at: DateTime.fromMillisecondsSinceEpoch(at),
      host: j['h'] == true,
      hostName: j['hn'] is String ? j['hn'] as String : 'Pilote',
      mode: DuelMode.values[m],
      start: s,
      target: g,
      players: [
        for (final p in (j['p'] is List ? j['p'] as List : const []))
          if (p is String) p,
      ],
      online: j['o'] == true,
      result: DuelResult.values[r],
      year: (j['y'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// Les derniers duels du pilote, du plus récent au plus ancien (30 au plus).
class DuelHistory {
  static const _key = 'chacha243.duels';
  static const max = 30;

  static Future<List<DuelRecord>> load() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key);
      if (raw == null) return [];
      return [for (final j in jsonDecode(raw) as List) ?DuelRecord.fromJson(j)];
    } catch (_) {
      return [];
    }
  }

  static Future<void> _save(List<DuelRecord> list) async {
    try {
      await (await SharedPreferences.getInstance()).setString(
        _key,
        jsonEncode([for (final r in list.take(max)) r.toJson()]),
      );
    } catch (_) {}
  }

  /// J'entre dans une salle : le duel s'inscrit, encore sans résultat.
  static Future<void> enter(DuelNet net, {required bool host}) async {
    final list = await load();
    list.removeWhere((r) => r.id == net.duelId);
    final hostName = host ? 'Moi' : (net.players.firstOrNull?.name ?? 'Pilote');
    list.insert(
      0,
      DuelRecord(
        id: net.duelId,
        at: DateTime.now(),
        host: host,
        hostName: hostName,
        mode: net.rules.mode,
        start: net.rules.start,
        target: net.rules.target,
        players: [for (final p in net.players) p.name],
        online: net.online,
      ),
    );
    await _save(list);
  }

  /// Le duel est fini (ou je l'ai quitté) : son résultat et les pilotes qui y étaient.
  static Future<void> finish(DuelNet net) async {
    final list = await load();
    final r = list.where((x) => x.id == net.duelId).firstOrNull;
    if (r == null) return;
    r.players = [for (final p in net.players) p.name];
    r.year = net.me.year;
    r.result = resultOf(net);
    await _save(list);
  }

  /// Ce que le duel veut dire pour moi.
  static DuelResult resultOf(DuelNet net) {
    final o = net.outcome;
    if (o == null) return DuelResult.lost;
    final mine = o.winners.contains(net.myId);
    return switch (o.end) {
      DuelEnd.win when net.rules.mode == DuelMode.equipe => DuelResult.teamWon,
      DuelEnd.win => mine ? DuelResult.won : DuelResult.lost,
      DuelEnd.draw => mine ? DuelResult.draw : DuelResult.lost,
      DuelEnd.teamFail => DuelResult.teamLost,
      DuelEnd.voided => DuelResult.cancelled,
    };
  }
}
