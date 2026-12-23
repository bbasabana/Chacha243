import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_state.dart';
import 'data/aircraft_types.dart';
import 'game/achievements.dart';
import 'game/ads.dart';
import 'game/chacha_game.dart';
import 'game/checkpoint.dart';
import 'game/play_games.dart';
import 'game/reminders.dart';
import 'game/screen_widget.dart';
import 'game/telemetry.dart';
import 'theme/chacha_colors.dart';
import 'ui/game_screen.dart';
import 'ui/hangar_screen.dart';
import 'ui/home_screen.dart';
import 'ui/onboarding_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Android ne rend la main au joueur qu'une fois la première image du jeu dessinée. Si on attend le serveur
  // avant de dessiner (réseau lent), un doigt posé sur l'écran pendant 5 secondes fait dire au téléphone
  // que l'appli ne répond plus. On dessine donc tout de suite l'écran de départ, puis on prépare le reste.
  lockLandscape();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const _Boot());
  // Les décors 3D se préparent pendant l'accueil : ils sont là quand le vol commence.
  Future.delayed(const Duration(milliseconds: 150), Decor3D.prepare);
  await loadProfile();
  await Onboarding.load();
  // Réinstallé ? Le nom du pilote et son point de reprise reviennent depuis le serveur.
  if (!kIsWeb) await Telemetry.restore();
  // Le concepteur : un saut demandé depuis le tableau de bord le ramène à 2023 (ou à l'année choisie).
  if (!kIsWeb) await Telemetry.jump();
  // Les succès : ceux du téléphone, puis ceux que le serveur connaît, et les médailles déjà gagnées.
  await Achievements.load();
  final cp = await Checkpoint.load();
  if (cp != null) await Achievements.catchUp(bestYear: cp.year);
  if (!kIsWeb) {
    Telemetry.hello().then((_) {
      Telemetry.syncPhoto();
      Telemetry.flushDuels();
      Telemetry.syncAchievements();
    });
  }
  // Au retour dans l'app, ce qui a été joué hors connexion part vers le tableau de bord.
  if (!kIsWeb) _resume = AppLifecycleListener(onResume: Telemetry.flush);
  Ads.load();
  // Les succès gagnés hors connexion (ou avant Play Jeux) partent dès que le joueur y est connecté.
  PlayGames.check().then((_) => Achievements.sync());
  runApp(const Chacha243App());
  // Les rappels attendent que le jeu soit affiché : programmer les notifications occupe Android,
  // et au lancement, le téléphone doit d'abord répondre au joueur.
  if (!kIsWeb) Future.delayed(const Duration(seconds: 5), Reminders.start);
  // Les raccourcis de l'icône et le widget : un peu après l'affichage, pour ne pas ralentir l'ouverture.
  if (!kIsWeb) {
    Future.delayed(const Duration(milliseconds: 1200), () async {
      await ScreenWidget.start();
      await ScreenWidget.update(cp?.year ?? 1960);
    });
  }
}

/// Gardé en vie tant que l'app tourne.
// ignore: unused_element
AppLifecycleListener? _resume;

class Chacha243App extends StatelessWidget {
  const Chacha243App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Chacha243',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: ChachaColors.sky,
          brightness: Brightness.dark,
          primary: ChachaColors.sky,
          secondary: ChachaColors.yellow,
          error: ChachaColors.red,
        ),
        scaffoldBackgroundColor: ChachaColors.night,
        useMaterial3: true,
      ),
      // `?demo=1&avion=b747` ouvre directement un vol en pilote automatique.
      // `?ecran=hangar` ouvre le hangar.
      // Le jeu se joue couché. Sur le web, on ne peut pas tourner l'écran : on demande de tourner le téléphone.
      builder: (context, child) {
        final size = MediaQuery.sizeOf(context);
        if (size.height <= size.width) return _fitTablet(MediaQuery.of(context), child!);
        if (kIsWeb && size.width <= 700) return const _TurnPhone();
        if (kIsWeb) return child!;
        // Sur le téléphone, si le système tourne quand même l'écran en portrait (en voiture, un réglage
        // du constructeur…), le jeu reste couché : on le dessine tourné d'un quart de tour.
        final mq = MediaQuery.of(context);
        return RotatedBox(
          quarterTurns: 1,
          child: _fitTablet(
            mq.copyWith(
              size: Size(size.height, size.width),
              padding: EdgeInsets.zero,
              viewPadding: EdgeInsets.zero,
              viewInsets: EdgeInsets.zero,
            ),
            child!,
          ),
        );
      },
      home: switch (ChachaGame.bench.isNotEmpty ? Uri.splitQueryString(ChachaGame.bench) : Uri.base.queryParameters) {
        {'demo': '1'} && final q => GameScreen(type: selectedAircraft.value = aircraftById(q['avion'] ?? 'dc6')),
        {'ecran': 'hangar'} => const HangarScreen(),
        _ => Onboarding.pending ? const OnboardingScreen() : const HomeScreen(),
      },
    );
  }
}

/// Sur tablette, tout le jeu est dessiné pour un écran de 844 points de large, puis agrandi :
/// l'écran reste plein et les boutons gardent leur place, à la bonne taille.
Widget _fitTablet(MediaQueryData mq, Widget child) {
  final k = math.min(mq.size.width / 844, mq.size.height / 390);
  if (kIsWeb || mq.size.shortestSide < 600 || k <= 1) return MediaQuery(data: mq, child: child);
  final size = mq.size / k;
  return FittedBox(
    fit: BoxFit.fill,
    child: SizedBox.fromSize(
      size: size,
      child: MediaQuery(
        data: mq.copyWith(
          size: size,
          devicePixelRatio: mq.devicePixelRatio * k,
          padding: mq.padding / k,
          viewPadding: mq.viewPadding / k,
          viewInsets: mq.viewInsets / k,
          systemGestureInsets: mq.systemGestureInsets / k,
        ),
        child: child,
      ),
    ),
  );
}

/// L'écran de départ, le temps de relire le profil et de demander au serveur ce qui a changé.
/// Le temps de préparer le jeu : le ciel de l'accueil, sans rien d'autre, pour que l'accueil arrive sans changement d'écran.
class _Boot extends StatelessWidget {
  const _Boot();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [ChachaColors.skyLight, ChachaColors.sky, ChachaColors.skyDeep],
          stops: [0, 0.55, 1],
        ),
      ),
    );
  }
}

class _TurnPhone extends StatelessWidget {
  const _TurnPhone();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: ChachaColors.night,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.screen_rotation_rounded, color: ChachaColors.yellow, size: 64),
            SizedBox(height: 16),
            Text(
              'Tourne ton téléphone',
              style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
            ),
            SizedBox(height: 6),
            Text('Chacha243 se joue en paysage', style: TextStyle(color: Colors.white70, fontSize: 14)),
          ],
        ),
      ),
    );
  }
}
