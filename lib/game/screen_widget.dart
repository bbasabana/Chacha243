import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:quick_actions/quick_actions.dart';

/// Le widget de l'écran d'accueil (Android) et les raccourcis de l'icône, par un appui long (Android et iPhone).
class ScreenWidget {
  ScreenWidget._();

  static const _provider = 'cd.chacha243.chacha243.ChachaWidgetProvider';

  static bool get _android => !kIsWeb && Platform.isAndroid;
  static bool get _ios => !kIsWeb && Platform.isIOS;

  /// Le widget montre l'année atteinte et la part du voyage déjà faite.
  static Future<void> update(double year) async {
    if (!_android) return;
    try {
      final y = year.floor().clamp(1960, 2027);
      final pct = ((year - 1960) / 67 * 100).clamp(0, 100).round();
      await HomeWidget.saveWidgetData<String>('year', '$y');
      await HomeWidget.saveWidgetData<String>('percent', '$pct');
      await HomeWidget.saveWidgetData<String>(
        'line',
        year >= 2027.4 ? 'Mission accomplie · vrai PiloPilo' : 'Ton avion t\'attend · $pct % du voyage',
      );
      await HomeWidget.updateWidget(qualifiedAndroidName: _provider);
    } catch (_) {}
  }

  /// Propose d'ajouter le widget sur l'écran d'accueil (quand le téléphone le permet).
  static Future<bool> canPin() async {
    if (!_android) return false;
    try {
      return await HomeWidget.isRequestPinWidgetSupported() ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> pin() async {
    try {
      await HomeWidget.requestPinWidget(qualifiedAndroidName: _provider);
    } catch (_) {}
  }

  /// Ce que le joueur a touché pour ouvrir le jeu : « continuer », « parcours » ou « decoller ».
  static final opened = ValueNotifier<String?>(null);

  /// Les raccourcis de l'icône, et l'écoute du widget.
  static Future<void> start() async {
    if (!_android && !_ios) return;
    try {
      const actions = QuickActions();
      await actions.initialize((type) => opened.value = type);
      // Sur iPhone, les raccourcis s'affichent sans image : iOS met son propre style.
      String? icon(String name) => _android ? name : null;
      await actions.setShortcutItems([
        ShortcutItem(type: 'continuer', localizedTitle: 'Continuer le vol', icon: icon('shortcut_play')),
        ShortcutItem(type: 'duel', localizedTitle: 'Jouer en ligne', icon: icon('shortcut_duel')),
        ShortcutItem(type: 'parcours', localizedTitle: 'Ton parcours', icon: icon('shortcut_route')),
        ShortcutItem(type: 'decoller', localizedTitle: 'Décoller en 1960', icon: icon('shortcut_takeoff')),
      ]);
      if (!_android) return;
      final first = await HomeWidget.initiallyLaunchedFromHomeWidget();
      if (first != null) opened.value = 'continuer';
      HomeWidget.widgetClicked.listen((uri) {
        if (uri != null) opened.value = 'continuer';
      });
    } catch (_) {}
  }
}
