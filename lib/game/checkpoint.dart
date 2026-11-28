import 'package:shared_preferences/shared_preferences.dart';

import 'screen_widget.dart';
import 'telemetry.dart';

/// Le point de reprise : après un atterrissage d'urgence, on redécolle là où on s'est arrêté.
///
/// Il est posé à l'entrée de chaque zone de turbulence, à la sortie, et à chaque décennie.
/// L'argent, lui, est celui qui restait au moment du crash : ce qui a été dépensé est perdu.
class Checkpoint {
  Checkpoint(this.year, this.score, this.medals, {this.money = 3000, this.seconds = 0, this.airport});

  final double year;
  int score;
  final int medals;
  int money;

  /// Le temps de vol depuis 1960, gardé d'une reprise à l'autre : c'est lui qui compte au championnat.
  double seconds;

  /// La ville de l'aéroport où l'on était : la reprise repart de là.
  String? airport;

  static const _key = 'chacha243.checkpoint';

  static Future<Checkpoint?> load() async {
    try {
      final v = (await SharedPreferences.getInstance()).getStringList(_key);
      if (v == null || v.length < 3) return null;
      return Checkpoint(
        double.parse(v[0]),
        int.parse(v[1]),
        int.parse(v[2]),
        money: v.length > 3 ? int.parse(v[3]) : 3000,
        seconds: v.length > 4 ? double.parse(v[4]) : 0,
        airport: v.length > 5 && v[5].isNotEmpty ? v[5] : null,
      );
    } catch (_) {
      return null;
    }
  }

  /// Sur le téléphone, et une copie en ligne pour la retrouver après une réinstallation.
  Future<void> save({bool sync = true}) async {
    if (sync) Telemetry.saveProgress(this);
    ScreenWidget.update(year);
    try {
      await (await SharedPreferences.getInstance()).setStringList(_key, [
        '$year',
        '$score',
        '$medals',
        '$money',
        '$seconds',
        airport ?? '',
      ]);
    } catch (_) {}
  }

  static Future<void> clear() async {
    Telemetry.saveProgress(null);
    ScreenWidget.update(1960);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
      await prefs.remove(_seenKey);
    } catch (_) {}
  }

  static const _seenKey = 'chacha243.seen';

  /// Les moments d'histoire déjà lus pendant ce voyage : après un crash, la reprise ne les remontre pas.
  static Future<Set<String>> loadSeen() async {
    try {
      return {...?(await SharedPreferences.getInstance()).getStringList(_seenKey)};
    } catch (_) {
      return {};
    }
  }

  static Future<void> saveSeen(Set<String> seen) async {
    try {
      await (await SharedPreferences.getInstance()).setStringList(_seenKey, seen.toList());
    } catch (_) {}
  }
}
