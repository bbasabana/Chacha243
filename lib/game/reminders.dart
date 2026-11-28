import '../ui/onboarding_screen.dart';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import 'checkpoint.dart';

/// Les rappels du jeu, préparés sur le téléphone : rien ne passe par un serveur.
///
/// Ils ne doivent jamais déranger : un seul par jour au plus, sans son ni vibration, à l'heure où le joueur
/// joue d'habitude (jamais la nuit), et de plus en plus espacés tant qu'il ne revient pas. Un joueur qui joue
/// souvent est relancé dès le lendemain ; un joueur de passage, seulement quelques jours plus tard.
/// À chaque ouverture, le calendrier repart à zéro : un joueur qui revient n'est jamais relancé pour son absence.
class Reminders {
  Reminders._();

  static const _asked = 'notifications_asked';

  static final _plugin = FlutterLocalNotificationsPlugin();
  static const _launches = 'reminders_launches';
  static const _hoursKey = 'reminders_hours', _daysKey = 'reminders_days';

  /// Les jours après la dernière partie où l'on écrit : un habitué, puis un joueur de passage.
  static const _habitGaps = [1, 2, 4, 7, 12, 20, 30];
  static const _casualGaps = [2, 5, 9, 15, 24, 35];

  static const _absent = [
    ('PiloPilo, ton avion t\'attend', 'Cela fait quelques jours que tu n\'as pas volé. Tes passagers sont prêts.'),
    ('Chacha 243', 'Esali mikolo ebele obeti Jeu te. Mpepo na yo ezali kozela yo.'),
    ('Ton voyage continue', 'Objectif : arriver à Kinshasa le 30 juin 2027. Reprends les commandes quand tu veux.'),
    ('Chacha 243', 'PiloPilo, zonga ! Kinshasa ezali kozela yo, 30 juin 2027.'),
    ('Un moment d\'histoire t\'attend', 'Quelques minutes de vol pour redécouvrir l\'histoire du Congo.'),
  ];

  /// Les petits mots en lingala, pour les habitués.
  static const _daily = [
    ('Pilo, lelo opumbwi te !', 'Avion na yo ezali kozela yo na Ndjili ✈️'),
    ('Bapasaje bazali kozela', 'Bazali na aéroport, bazali kozela pilote na bango. Yaka !'),
    ('Kérosène etondi', 'Moteur ezali chaud. Tokende, pilo !'),
    ('Lelo na lisolo ya Congo', 'Mokolo nini ya histoire ozali koyeba naino te ? Yaka koyeba yango.'),
    ('Classement ezali kobongwana', 'Baninga na yo bazali koleka yo 👀'),
    ('Tour de contrôle epai ya pilo', 'Ozali wapi ? Piste ezali libre 📡'),
    ('Mokolo moko, vol moko', 'Kobosana te : mwa vol moke lelo.'),
    ('PiloPilo ya solo', 'Apumbwaka mikolo nyonso 💪'),
    ('Décollage na minute 5 ?', 'Ndjili ezali kozela yo.'),
    ('Mbote pilo !', 'Histoire ya Congo ezali kozela yo 🇨🇩'),
  ];

  static const _saturday = [
    (
      'Un petit jeu en famille ?',
      'Fais jouer tes enfants : ils découvriront les grands moments du pays en s\'amusant.',
    ),
    ('Weekend elamu', 'Tika bana na yo babeta Chacha 243, bayeba lisolo ya ekolo na biso.'),
  ];

  static NotificationDetails _details(int count) => NotificationDetails(
    android: AndroidNotificationDetails(
      'rappels_doux',
      'Rappels',
      channelDescription: 'Une invitation discrète à reprendre le vol, sans son ni vibration',
      icon: '@mipmap/ic_launcher_monochrome',
      importance: Importance.low,
      priority: Priority.low,
      playSound: false,
      enableVibration: false,
      channelShowBadge: true,
      number: count,
    ),
    iOS: DarwinNotificationDetails(presentAlert: true, presentBadge: true, presentSound: false, badgeNumber: count),
  );

  /// L'heure où le joueur ouvre le jeu d'habitude (la médiane de ses dernières ouvertures), entre 9 h et 20 h.
  static int _usualHour(List<int> hours) {
    if (hours.length < 3) return 18;
    final sorted = [...hours]..sort();
    return sorted[sorted.length ~/ 2].clamp(9, 20);
  }

  /// Une erreur de rappel ne doit jamais gêner le jeu.
  static Future<void> start() async {
    try {
      // Les rappels sont donnés en heure UTC : pas besoin de charger la carte des fuseaux du monde entier,
      // un gros calcul qui bloquait le téléphone au lancement.
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher_monochrome'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      await _askOnce();
      await _clearBadge();
      await _plugin.cancelAll();
      // L'ancien canal sonnait : on le retire.
      await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.deleteNotificationChannel(channelId: 'rappels_jeu');

      // Ce que fait le joueur : à quelle heure il ouvre le jeu, et combien de jours sur les sept derniers.
      final p = await SharedPreferences.getInstance();
      final now = DateTime.now();
      final hours = [...(p.getStringList(_hoursKey) ?? const []).map(int.parse), now.hour];
      final today = '${now.year}-${now.month}-${now.day}';
      final days = {...?p.getStringList(_daysKey), today}.toList();
      await p.setStringList(_hoursKey, [for (final h in hours.skip(math.max(0, hours.length - 20))) '$h']);
      await p.setStringList(_daysKey, days.skip(math.max(0, days.length - 14)).toList());
      final lastWeek = days.where((d) {
        final parts = d.split('-').map(int.parse).toList();
        return now.difference(DateTime(parts[0], parts[1], parts[2])).inDays < 7;
      }).length;
      final habit = lastWeek >= 3;
      final hour = _usualHour(hours);

      // Le message le plus utile d'abord : l'année et l'aéroport où l'attend son avion.
      final cp = await Checkpoint.load();
      final where = cp == null
          ? null
          : (
              'Ton avion t\'attend en ${cp.year.floor()}',
              cp.airport == null
                  ? 'Reprends le vol là où tu t\'es arrêté. Tes passagers sont à bord ✈️'
                  : 'Reprends le vol depuis ${cp.airport}. Tes passagers sont à bord ✈️',
            );
      final start = now.difference(DateTime(now.year)).inDays;
      var saturdays = 0;
      final gaps = habit ? _habitGaps : _casualGaps;
      for (final (i, gap) in gaps.indexed) {
        var at = DateTime(now.year, now.month, now.day + gap, hour, i.isEven ? 0 : 30);
        (String, String) text;
        if (at.weekday == DateTime.saturday && saturdays < 1) {
          // Un seul samedi : le jeu en famille, le matin.
          text = _saturday[saturdays++ % _saturday.length];
          at = DateTime(at.year, at.month, at.day, math.max(hour, 10));
        } else if (i == 0 && where != null) {
          text = where;
        } else if (habit && i < 3) {
          text = _daily[(start + gap) % _daily.length];
        } else {
          text = i.isOdd && where != null ? where : _absent[i % _absent.length];
        }
        // Dans l'ordre du calendrier : la pastille de l'icône compte 1, 2, 3… tant que le joueur ne revient pas.
        await _at(i, at, text, i + 1);
      }
    } catch (_) {}
  }

  /// La demande d'autorisation attend la deuxième ouverture, et jamais par-dessus l'explication du jeu.
  static Future<void> _askOnce() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(_launches, (p.getInt(_launches) ?? 0) + 1);
    if (!Onboarding.pending) await askIfDue();
  }

  /// Appelé aussi quand le joueur quitte l'explication.
  static Future<void> askIfDue() async {
    final p = await SharedPreferences.getInstance();
    if ((p.getInt(_launches) ?? 0) < 2 || (p.getBool(_asked) ?? false)) return;
    await p.setBool(_asked, true);
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    await _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  /// Le joueur est revenu : la pastille disparaît de l'icône (Android le fait seul avec les notifications).
  static Future<void> _clearBadge() async {
    if (!Platform.isIOS) return;
    await _plugin.show(
      id: 900,
      notificationDetails: const NotificationDetails(
        iOS: DarwinNotificationDetails(
          presentAlert: false,
          presentBanner: false,
          presentList: false,
          presentSound: false,
          presentBadge: true,
          badgeNumber: 0,
        ),
      ),
    );
  }

  static Future<void> _at(int id, DateTime when, (String, String) text, int count) async {
    if (!when.isAfter(DateTime.now())) return;
    await _plugin.zonedSchedule(
      id: id,
      scheduledDate: tz.TZDateTime.from(when.toUtc(), tz.UTC),
      notificationDetails: _details(count),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: text.$1,
      body: text.$2,
    );
  }
}
