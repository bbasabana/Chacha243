// Pour les essais dans le simulateur : le vrai jeu, sans parler au serveur (aucun faux joueur dans le classement).
// Le vol à montrer se lit dans un fichier du Mac ; un redémarrage à chaud suffit pour en changer.
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/aircraft_types.dart';
import '../app_state.dart';
import '../game/chacha_game.dart';
import '../ui/game_screen.dart';
import '../ui/hangar_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  ChachaGame.bench = File(const String.fromEnvironment('ESSAI')).readAsStringSync().trim();
  await Decor3D.prepare();
  final q = Uri.splitQueryString(ChachaGame.bench);
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: q['ecran'] == 'hangar'
          ? const HangarScreen()
          : GameScreen(type: selectedAircraft.value = aircraftById(q['avion'] ?? 'dc6')),
    ),
  );
  if (q['ecran'] == 'hangar') _gestes();
}

/// Les vrais gestes d'un doigt : toucher l'avion au bout de 4 s, puis glisser vers le suivant toutes les 5 s.
Future<void> _gestes() async {
  await Future<void>.delayed(const Duration(seconds: 4));
  final vue = WidgetsBinding.instance.platformDispatcher.views.first;
  final e = vue.physicalSize / vue.devicePixelRatio;
  final g = GestureBinding.instance;
  var doigt = 100;
  Future<void> glisse(Offset de, Offset a) async {
    final n = ++doigt;
    g.handlePointerEvent(PointerDownEvent(viewId: vue.viewId, pointer: n, position: de));
    for (var i = 1; i <= 12 && a != de; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 16));
      g.handlePointerEvent(PointerMoveEvent(viewId: vue.viewId, pointer: n, position: Offset.lerp(de, a, i / 12)!, delta: (a - de) / 12));
    }
    g.handlePointerEvent(PointerUpEvent(viewId: vue.viewId, pointer: n, position: a));
  }

  final c = Offset(e.width * 0.5, e.height * 0.28);
  await glisse(c, c);
  for (var i = 0; i < 12; i++) {
    await Future<void>.delayed(const Duration(seconds: 5));
    await glisse(c + Offset(e.width * 0.25, 0), c - Offset(e.width * 0.25, 0));
  }
}
