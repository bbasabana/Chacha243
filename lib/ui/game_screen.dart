import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/aircraft_types.dart';
import '../data/medals.dart';
import '../data/archive.dart';
import '../data/history_events.dart';
import '../data/war_zones.dart';
import '../game/chacha_game.dart';
import '../game/checkpoint.dart';
import '../game/duel.dart';
import '../game/duel_history.dart';
import '../game/music.dart';
import '../game/sfx.dart';
import '../game/telemetry.dart';
import 'guide.dart';
import '../painting/flag_painter.dart';
import '../theme/chacha_colors.dart';
import '../app_state.dart';
import 'bouton_cockpit.dart';
import 'cabin_camera.dart';
import 'cockpit_panel.dart';
import 'duel_overlay.dart';
import 'duel_screen.dart';
import 'finale.dart';
import 'touch_fx.dart';
import '../painting/earth.dart';
import 'flight_cam.dart';
import 'flight_log.dart';
import 'garage.dart';
import 'glass.dart';
import 'share_card.dart';
import 'medal_icon.dart';
import 'timeline_screen.dart';
import 'window_view.dart';
import '../trois_d/vues.dart';
import 'passenger_art.dart';

/// L'écran de vol : le jeu Flame, avec par-dessus le tableau de bord en verre.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.type, this.resume, this.duel});

  /// Un duel entre amis sur le Wi-Fi : le vol ne s'enregistre pas, et l'écran montre où en sont les autres.
  final DuelNet? duel;

  final AircraftType type;

  /// Reprendre le vol à ce point de reprise plutôt qu'au décollage de 1960.
  final Checkpoint? resume;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late ChachaGame _game = _newGame(widget.resume);

  /// Sur le web, `?demo=1&vitesse=3&annee=1974` lance le pilote automatique (bande-annonce, tests).
  ChachaGame _newGame(Checkpoint? from) {
    final q = ChachaGame.bench.isNotEmpty ? Uri.splitQueryString(ChachaGame.bench) : Uri.base.queryParameters;
    final d = widget.duel;
    final game = ChachaGame(widget.type)
      ..duel = d != null
      ..autopilot = q['demo'] == '1' && q['montrer'] != 'plein'
      ..timeScale = d != null ? 1 : double.tryParse(q['vitesse'] ?? '') ?? 1
      ..startYear = d != null
          ? (d.rules.start > 1960 ? d.rules.start.toDouble() : null)
          : from?.year ?? double.tryParse(q['annee'] ?? '')
      ..warmup = double.tryParse(q['avance'] ?? '') ?? 0
      ..startFuel = double.tryParse(q['kerosene'] ?? '')
      ..startScore = from?.score ?? 0
      ..startMedals = from?.medals ?? 0
      ..startMoney = from?.money
      ..startSeconds = from?.seconds ?? 0
      ..startAirport = from?.airport
      ..onBuzz = Sfx.instance.buzz
      ..onStill = Sfx.instance.still
      ..resumed = from != null || q['reprise'] == '1'
      ..onSound = Sfx.instance.play
      ..quizNow = q['quiz'] == '1'
      ..showcase = q['montrer']
      // « Indépendance Cha Cha » pour l'arrivée du 30 juin 2027, en boucle pendant la fête ;
      // les chansons des moments quand leur fichier est là.
      ..onFinale = (() => Music.instance.finale())
      ..onSong = ((key, {level, loop = false}) => Music.instance.play(key, level: level, loop: loop))
      ..onSwell = Music.instance.swell
      ..songBusy = (() => Music.instance.busy)
      ..onHush = Music.instance.stop
      ..onSuspense = Sfx.instance.suspense;
    if (d != null) game.duelSeed = d.seed;
    // Les pilotes juste devant moi : l'avion les dépasse en vol, et la pause montre ma place.
    if (d == null) {
      _standing.then((s) {
        if (s == null) return;
        game.rivals = [
          for (final a in s.ahead)
            if (!a.arrived) (a.name, a.place, a.year),
        ];
      });
    }
    return game;
  }

  /// Ma place au classement, lue au début du vol (la dernière connue hors connexion), relue à la pause si elle manquait.
  late Future<Standing?> _standing = Telemetry.standing();

  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    // Les images satellite des caméras de vol (radar, sol vu du poste de pilotage), prêtes avant la première caméra.
    Earth.load();
    WidgetsBinding.instance.addObserver(this);
    Glass.cheap = true;
    // Au décollage, plus de musique : seulement le vol.
    Music.instance.stop();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pauseTimer?.cancel();
    // Le duel reste ouvert un instant : le dernier état part avant la fermeture.
    final d = widget.duel;
    if (d != null) Timer(const Duration(milliseconds: 800), d.close);
    Glass.cheap = false;
    _focus.dispose();
    Music.instance.stop();
    Sfx.instance.suspense(false);
    super.dispose();
  }

  // Pour les captures : `?montrer=guide` ouvre le guide dès le départ.
  late bool _guide = Uri.base.queryParameters['montrer'] == 'guide';

  /// Le guide met le vol en pause le temps de le lire.
  void _showGuide(bool open) {
    if (open) markGuideRead();
    _budget(open || _paused);
    _game.paused = open || _paused;
    if (!_paused) open ? Music.instance.pause() : Music.instance.resume();
    if (!_paused) Sfx.instance.holdSuspense(open);
    setState(() => _guide = open);
  }

  late bool _paused = Uri.base.queryParameters['montrer'] == 'pause';

  /// Un appel, l'écran qui s'éteint : le vol se met en pause tout seul.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if ((state == AppLifecycleState.paused || state == AppLifecycleState.hidden) && !_paused) _pause(true);
    // Au retour (écran déverrouillé), on redemande le jeu couché et en plein écran.
    if (state == AppLifecycleState.resumed) {
      lockLandscape();
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
  }

  /// La pause : le vol s'arrête, on règle le son, puis on reprend là où on était.
  void _pause(bool on) {
    _budget(on || _guide);
    _game.paused = on;
    on ? Music.instance.pause() : Music.instance.resume();
    Sfx.instance.holdSuspense(on);
    if (on) Sfx.instance.still();
    if (on && widget.duel == null) _standing = _standing.then((s) => s ?? Telemetry.standing());
    setState(() => _paused = on);
  }

  // ---------------------------------------------------------- duel : la pause coûte du temps

  /// Le duel continue pendant que ton vol attend : une minute de pause en tout, puis le vol reprend tout seul.
  final _pauseLeft = ValueNotifier<int?>(null);
  Timer? _pauseTimer;
  int _pausedFor = 0;
  bool _holding = false;

  void _budget(bool on) {
    if (widget.duel == null || on == _holding) return;
    _holding = on;
    _pauseTimer?.cancel();
    if (!on) {
      _pauseLeft.value = null;
      return;
    }
    _pauseLeft.value = duelPauseBudget - _pausedFor;
    _pauseTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _pausedFor++;
      final left = duelPauseBudget - _pausedFor;
      if (left <= 0) {
        _pauseTimer?.cancel();
        _holding = false;
        _pauseLeft.value = null;
        _guide = false;
        _pause(false);
        return;
      }
      _pauseLeft.value = left;
    });
  }

  /// On quitte le duel : s'il n'est pas fini, on s'y arrête, et le résultat part au tableau de bord.
  void _leaveDuel() {
    final d = widget.duel;
    if (d == null) return Navigator.of(context).pop();
    if (!d.me.out && d.outcome == null) {
      d.report(year: _game.hud.value?.year ?? d.me.year, lives: _game.hud.value?.lives ?? 0, state: Pilot.stopped);
    }
    if (d.outcome == null) Telemetry.sendDuel({'kind': 'result', ...d.result()});
    DuelHistory.finish(d);
    Navigator.of(context).pop();
  }

  /// La revanche : retour à l'écran du duel, où la salle se rouvre aux mêmes règles.
  void _rematch() {
    final d = widget.duel;
    if (d == null) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) =>
            DuelScreen(rematch: d.rules, rematchOf: d.duelId, host: d.isHost, online: d.online ? d.code : ''),
      ),
    );
  }

  void _restart(Checkpoint? from) {
    // Reprendre après un crash : la chanson qui jouait continue. Un nouveau vol repart en silence.
    if (from == null) Music.instance.stop();
    setState(() => _game = _newGame(from));
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent e) {
    final down = e is! KeyUpEvent;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.arrowUp) {
      _game.keyY = down ? -1 : 0;
    } else if (k == LogicalKeyboardKey.arrowDown) {
      _game.keyY = down ? 1 : 0;
    } else if (k == LogicalKeyboardKey.arrowLeft) {
      _game.keyX = down ? -1 : 0;
    } else if (k == LogicalKeyboardKey.arrowRight) {
      _game.keyX = down ? 1 : 0;
    } else if (k == LogicalKeyboardKey.space) {
      _game.boost = down;
    } else if (k == LogicalKeyboardKey.keyP && e is KeyDownEvent) {
      _game.useMagnet();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  /// L'écran de jeu entier : les compteurs s'y repèrent dans le même espace que le jeu.
  final _space = GlobalKey();

  @override
  Widget build(BuildContext context) {
    _game.space = () => _space.currentContext?.findRenderObject() as RenderBox?;
    return Scaffold(
      body: Focus(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: _onKey,
        child: Stack(
          key: _space,
          fit: StackFit.expand,
          children: [
            GestureDetector(
              onPanDown: (d) => _game.touchTarget = d.localPosition,
              onPanUpdate: (d) => _game.touchTarget = d.localPosition,
              onPanEnd: (_) => _game.touchTarget = null,
              onPanCancel: () => _game.touchTarget = null,
              // Le jeu se redessine à chaque image ; les panneaux par-dessus, seulement quand ils changent.
              child: RepaintBoundary(
                child: GameWidget(key: ObjectKey(_game), game: _game),
              ),
            ),
            ValueListenableBuilder(
              valueListenable: _game.hud,
              builder: (_, hud, _) => hud == null
                  ? const SizedBox.shrink()
                  : _Scaled(
                      child: _Hud(
                        game: _game,
                        hud: hud,
                        onRestart: _restart,
                        onGuide: () => _showGuide(true),
                        onPause: () => _pause(true),
                      ),
                    ),
            ),
            // Les bulles de la cabine passent devant le tableau de bord : on les lit toujours.
            IgnorePointer(
              child: TalkBubbles(key: ObjectKey(_game), game: _game),
            ),
            IgnorePointer(
              child: TauntBubble(key: ObjectKey(_game), game: _game),
            ),
            IgnorePointer(
              child: ShoutBubble(key: ObjectKey(_game), game: _game),
            ),
            IgnorePointer(
              child: MoneySwapView(key: ObjectKey(_game.moneySwap), game: _game),
            ),
            // Pendant la tempête : la vague annoncée en grand, au milieu, devant les fiches.
            Positioned.fill(
              child: IgnorePointer(
                child: StormCallout(key: ObjectKey(_game), game: _game),
              ),
            ),
            IgnorePointer(
              child: MaintenanceCard(key: ObjectKey(_game.maint), game: _game),
            ),
            // Les caméras de vol : dehors (360°), le radar, le poste de pilotage. Tout l'écran, bord à bord.
            Positioned.fill(
              child: ValueListenableBuilder(
                valueListenable: _game.flightCam,
                builder: (_, cam, _) => cam == null
                    ? const SizedBox.shrink()
                    : _Scaled(
                        child: FlightCamView(
                          key: ValueKey(cam),
                          cam: cam,
                          onClose: _game.closeFlightCam,
                          pitch: () => _game.pitch,
                        ),
                      ),
              ),
            ),
            if (widget.duel case final d?)
              Positioned.fill(
                child: DuelOverlay(
                  key: ObjectKey(_game),
                  net: d,
                  game: _game,
                  pauseLeft: _pauseLeft,
                  onQuit: _leaveDuel,
                  onRematch: _rematch,
                ),
              ),
            if (_paused && !_guide)
              Positioned.fill(
                child: _Scaled(
                  child: _PauseView(
                    onResume: () => _pause(false),
                    onGuide: () => _showGuide(true),
                    onHome: _leaveDuel,
                    standing: widget.duel == null ? _standing : null,
                    year: _game.hud.value?.year ?? 1960,
                    passed: _game.rivalsPassed,
                  ),
                ),
              ),
            if (_guide)
              Positioned.fill(
                child: _Scaled(child: GuideView(onClose: () => _showGuide(false))),
              ),
          ],
        ),
      ),
    );
  }
}

/// Le tableau de bord garde les mêmes proportions sur un petit téléphone et sur une tablette :
/// tout est dessiné pour un écran de 430 points de haut, puis agrandi ou réduit d'un bloc.
class _Scaled extends StatelessWidget {
  const _Scaled({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    // Petit téléphone, grand téléphone ou tablette : le même tableau de bord, à la taille de l'écran.
    // Le tableau de bord est dessiné pour 844 × 390 : on garde au moins cette place, quelle que soit la forme de l'écran.
    final w = math.max(mq.size.width, mq.size.height), h = math.min(mq.size.width, mq.size.height);
    final k = math.min(w / 844, h / 390).clamp(0.6, 3.0);
    final size = mq.size / k;
    return FittedBox(
      fit: BoxFit.fill,
      child: SizedBox.fromSize(
        size: size,
        child: MediaQuery(
          data: mq.copyWith(size: size, padding: mq.padding / k, viewPadding: mq.viewPadding / k),
          child: child,
        ),
      ),
    );
  }
}

class _Hud extends StatelessWidget {
  const _Hud({
    required this.game,
    required this.hud,
    required this.onRestart,
    required this.onGuide,
    required this.onPause,
  });

  final ChachaGame game;
  final HudState hud;
  final void Function(Checkpoint? from) onRestart;
  final VoidCallback onGuide, onPause;

  /// La part de largeur d'un des deux panneaux du haut : après les trois boutons, et un espace de 14 points
  /// gardé entre l'année et les points, même avec cinq cœurs et beaucoup d'argent.
  static double _part(BuildContext context, double k) {
    final m = MediaQuery.of(context);
    return (m.size.width - m.padding.horizontal - 16 - 118 - 14) * k;
  }

  @override
  Widget build(BuildContext context) {
    final p = hud.phase;
    final flying = p == FlightPhase.cruising || p == FlightPhase.climbing || p == FlightPhase.approach;
    final ended = p == FlightPhase.crashed || p == FlightPhase.finished;
    // Le bilan attend que l'avion ait touché le sol : on voit le crash.
    final showEnd = ended && game.crashShown;
    // Pendant un repas ou une question, le vol attend : rien d'autre ne gêne le panneau.
    final modal = game.meal.value != null || game.quiz.value != null || game.stagePause.value != null;
    // On découvre le tableau de bord pas à pas : l'année au décollage, les points en montée,
    // les instruments une fois en vol.
    // Pendant le bilan, l'année se cache : le panneau du bilan ne passe jamais sur un autre.
    // Pendant une scène (la descente sur le boulevard), le tableau de bord s'efface : on regarde, on lit.
    final scene = hud.scene;
    final showYear = (p != FlightPhase.ready || !hud.firstFlight) && !showEnd && !scene;
    final showStatus = p != FlightPhase.ready && p != FlightPhase.rolling && !scene;
    final showCockpit = !modal && !ended && !scene && (p == FlightPhase.cruising || p == FlightPhase.approach);
    return SafeArea(
      child: Padding(
        // Serré à gauche : le milieu de l'écran reste libre pour l'avion.
        padding: const EdgeInsets.fromLTRB(4, 8, 12, 8),
        child: Stack(
          children: [
            Align(
              alignment: Alignment.topLeft,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GameRoundButton(
                        onTap: () => Navigator.of(context).pop(),
                        icon: Icons.close_rounded,
                        faint: hud.quiet,
                      ),
                      const SizedBox(width: 5),
                      GameRoundButton(onTap: onPause, icon: Icons.pause_rounded, faint: hud.quiet),
                      const SizedBox(width: 5),
                      GameRoundButton(onTap: onGuide, icon: Icons.help_outline_rounded, faint: hud.quiet),
                      const SizedBox(width: 6),
                      _Reveal(
                        visible: showYear,
                        dim: hud.planeHigh,
                        faint: hud.quiet,
                        from: const Offset(-0.3, 0),
                        // Compact, mais il grandit avec les textes du téléphone : agrandis dans les réglages,
                        // « Air Congo » et « avion actuel » restaient coupés. Jamais plus de la moitié de l'écran.
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: math.min(MediaQuery.textScalerOf(context).scale(290), _Hud._part(context, 0.47)),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: _YearPanel(hud: hud),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (hud.finale)
              // Quand une fiche ou une annonce passe à droite, le compte à rebours glisse vers la gauche.
              ListenableBuilder(
                listenable: Listenable.merge([game.card, game.banner, game.radio, game.planeCard, game.stormCall]),
                builder: (_, _) {
                  final busy =
                      game.stormCall.value != null ||
                      game.card.value != null ||
                      game.banner.value != null ||
                      game.radio.value != null ||
                      game.planeCard.value != null;
                  // Le calendrier passe au début du mois, seul, puis remonte et s'en va : le ciel reste au pilote.
                  final on = hud.countdown && !busy;
                  return IgnorePointer(
                    child: Align(
                      alignment: const Alignment(0, -0.58),
                      child: AnimatedSlide(
                        offset: on ? Offset.zero : const Offset(0, -2.2),
                        duration: Duration(milliseconds: on ? 520 : 420),
                        curve: on ? Curves.easeOutBack : Curves.easeInBack,
                        child: AnimatedOpacity(
                          opacity: on ? 1 : 0,
                          duration: const Duration(milliseconds: 300),
                          child: FinaleCountdown(hud: hud),
                        ),
                      ),
                    ),
                  );
                },
              ),
            Align(
              alignment: Alignment.topRight,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _Reveal(
                    visible: showStatus,
                    faint: hud.quiet,
                    from: const Offset(0.3, 0),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: _Hud._part(context, 0.53)),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: _StatusPanel(hud: hud, game: game),
                      ),
                    ),
                  ),
                  if (!ended && !hud.finale && !scene && hud.showMission)
                    ValueListenableBuilder(
                      valueListenable: game.mission,
                      builder: (_, m, _) => m == null
                          ? const SizedBox.shrink()
                          : Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: _MissionChip(mission: m, hud: hud),
                            ),
                    ),
                  // La caméra de la cabine prend la place des annonces, sous les points : elle ne touche jamais les boutons.
                  if (!ended && !modal && !scene && p != FlightPhase.ready)
                    ValueListenableBuilder(
                      valueListenable: game.cabinCamera,
                      builder: (_, shot, _) => Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: shot != null && flying
                            ? _SwipeAway(
                                onGone: game.closeCabinCamera,
                                tap: false,
                                child: CabinCameraView(
                                  shot: shot,
                                  fill: hud.seats == 0 ? 1 : hud.passengers / hud.seats,
                                  onClose: game.closeCabinCamera,
                                ),
                              )
                            // La zone de guerre prend la place des annonces quand elles sont passées.
                            : _StageSlot(game: game, zoneNext: flying ? hud.nextStage : null),
                      ),
                    ),
                ],
              ),
            ),
            // Les répliques d'une scène : une bulle à la fois, en haut, au milieu.
            if (!ended && flying)
              Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.only(left: 84, right: 12),
                  child: ValueListenableBuilder(
                    valueListenable: game.sceneLine,
                    builder: (_, line, _) => AnimatedSwitcher(
                      duration: const Duration(milliseconds: 380),
                      switchInCurve: Curves.easeOutBack,
                      transitionBuilder: (child, a) => FadeTransition(
                        opacity: a,
                        child: ScaleTransition(scale: Tween(begin: 0.92, end: 1.0).animate(a), child: child),
                      ),
                      child: line == null ? const SizedBox.shrink() : _SceneBubble(key: ValueKey(line), line: line),
                    ),
                  ),
                ),
              ),
            if (!modal && !ended && flying)
              Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.only(top: 46),
                  child: ValueListenableBuilder(
                    valueListenable: game.windowView,
                    builder: (_, animal, _) => AnimatedSwitcher(
                      duration: const Duration(milliseconds: 450),
                      child: animal == null
                          ? const SizedBox.shrink()
                          : WindowView(
                              key: ValueKey(animal),
                              animal: animal,
                              onClose: () => game.windowView.value = null,
                            ),
                    ),
                  ),
                ),
              ),
            if (p == FlightPhase.ground)
              Align(
                alignment: Alignment.bottomCenter,
                child: ValueListenableBuilder(
                  valueListenable: game.stopover,
                  builder: (_, st, _) => st == null ? const SizedBox.shrink() : _StopoverView(stop: st, game: game),
                ),
              ),
            // À droite : l'avion reste visible à gauche.
            Align(
              alignment: const Alignment(0.85, -0.45),
              child: ValueListenableBuilder(
                valueListenable: game.turningPoint,
                builder: (_, tp, _) => AnimatedSwitcher(
                  duration: const Duration(milliseconds: 500),
                  transitionBuilder: _slide,
                  layoutBuilder: (current, _) => current ?? const SizedBox.shrink(),
                  child: tp == null ? const SizedBox.shrink() : _TurningPointView(key: ValueKey(tp), point: tp),
                ),
              ),
            ),
            Center(
              child: ValueListenableBuilder(
                valueListenable: game.quiz,
                builder: (_, q, _) => AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  transitionBuilder: _slide,
                  layoutBuilder: (current, _) => current ?? const SizedBox.shrink(),
                  child: q == null ? const SizedBox.shrink() : _QuizView(key: ValueKey(q), quiz: q, game: game),
                ),
              ),
            ),
            Center(
              child: ValueListenableBuilder(
                valueListenable: game.meal,
                builder: (_, m, _) => AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  transitionBuilder: _slide,
                  layoutBuilder: (current, _) => current ?? const SizedBox.shrink(),
                  child: m == null ? const SizedBox.shrink() : _MealView(key: ValueKey(m), offer: m, game: game),
                ),
              ),
            ),
            // Au sol : le panneau du décollage sous la barre du haut, et les messages juste dessous,
            // chacun à sa place, sans se couvrir.
            // À droite : l'avion attend sur la piste, à gauche, et on le voit en entier.
            if (p == FlightPhase.ready)
              Align(
                // Au premier vol, le panneau se met à droite pour laisser voir l'avion ; après une reprise,
                // le plein se fait au milieu, au-dessus de la piste, pour voir le camion arriver.
                alignment: hud.firstFlight || game.stranded ? Alignment.topRight : Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.only(top: 62),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: hud.firstFlight || game.stranded
                        ? CrossAxisAlignment.end
                        : CrossAxisAlignment.center,
                    children: [
                      // Un message de la tour prend la place du panneau, le temps de le lire : jamais collés.
                      ListenableBuilder(
                        listenable: Listenable.merge([game.radio, game.banner]),
                        builder: (_, _) => game.radio.value != null || game.banner.value != null
                            ? const SizedBox.shrink()
                            : _TakeoffPanel(hud: hud, game: game, onRestart: () => onRestart(null)),
                      ),
                      if (!modal) ...[const SizedBox(height: 8), _StageSlot(game: game)],
                    ],
                  ),
                ),
              ),
            if (!modal &&
                (!hud.finale || hud.stormRun) &&
                !scene &&
                !game.stranded &&
                (flying || p == FlightPhase.ready || p == FlightPhase.rolling))
              Align(
                alignment: Alignment.bottomRight,
                child: AnimatedOpacity(
                  opacity: hud.quiet ? 0.6 : 1,
                  duration: const Duration(milliseconds: 400),
                  child: _Controls(game: game, hud: hud),
                ),
              ),
            Align(
              alignment: Alignment.bottomLeft,
              child: _Reveal(
                visible: showCockpit,
                dim: hud.planeLow,
                level: hud.cockpit,
                from: const Offset(0, 0.4),
                child: Transform.scale(
                  scale: 0.84,
                  alignment: Alignment.bottomLeft,
                  child: CockpitPanel(
                    hud: hud,
                    tankWrap: (tank) => _Anchor(
                      game: game,
                      id: 'fuel',
                      child: _Bump(on: game.bumpFuel, child: tank),
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: ValueListenableBuilder(
                valueListenable: game.stagePause,
                builder: (_, pause, _) => pause == null
                    ? const SizedBox.shrink()
                    : pause.tribute != null
                    ? _TributeView(key: ValueKey(pause), event: pause.tribute!, game: game)
                    : _StagePauseView(key: ValueKey(pause), pause: pause, game: game),
              ),
            ),
            if (showEnd && game.homecoming.value)
              Positioned.fill(
                child: FinaleView(
                  game: game,
                  bilan: (_) => Center(
                    child: _EndPanel(hud: hud, game: game, checkpoint: null, onRestart: onRestart),
                  ),
                ),
              )
            else if (showEnd)
              Center(
                child: _EndPanel(hud: hud, game: game, checkpoint: game.checkpoint.value, onRestart: onRestart),
              ),
          ],
        ),
      ),
    );
  }

  /// La fiche avion glisse depuis la droite, comme un avion qui entre dans le hangar.
  static Widget _fromSide(Widget child, Animation<double> a) => SlideTransition(
    position: Tween(
      begin: const Offset(1.3, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)),
    child: child,
  );

  // Pas de fondu : un flou de verre dans un fondu blanchit tout l'écran sur le web.
  static Widget _slide(Widget child, Animation<double> a) => ScaleTransition(
    scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack),
    child: SlideTransition(
      position: Tween(
        begin: const Offset(0, -0.3),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
      child: child,
    ),
  );
}

/// En haut à gauche, comme les points et l'argent à droite : le drapeau et l'année en gras, un trait,
/// l'avion du moment, un trait, puis le temps de vol.
class _YearPanel extends StatelessWidget {
  const _YearPanel({required this.hud});

  final HudState hud;

  static Widget _big(String text, {Color color = Colors.white, double size = 18}) => Text(
    text,
    maxLines: 1,
    softWrap: false,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(
      color: color,
      fontSize: size,
      height: 1.1,
      fontWeight: FontWeight.w900,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
  );

  static Widget _small(String text, {Color? color}) => Text(
    text,
    maxLines: 1,
    softWrap: false,
    style: TextStyle(
      color: color ?? Colors.white.withValues(alpha: 0.65),
      fontSize: 9,
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
  );

  /// Le nom court de la compagnie : « avion actuel » dit déjà de quoi il s'agit.
  static String _short(String airline) => switch (airline) {
    'Lignes Aériennes Congolaises' => 'LAC',
    'Hewa Bora Airways' => 'Hewa Bora',
    'Premier avion · Sabena' => 'Sabena',
    _ => airline,
  };

  static Widget _bar() => Container(
    width: 1,
    height: 22,
    margin: const EdgeInsets.symmetric(horizontal: 10),
    color: const Color(0x44FFFFFF),
  );

  @override
  Widget build(BuildContext context) {
    final flying = hud.phase != FlightPhase.ready && hud.flightSeconds >= 1;
    final left = ((2027.5 - hud.year) / 67 * 100).clamp(0, 100).ceil();
    return GamePanel(
      colors: hud.inZone ? GamePanel.war : const [Color(0xFF4A9BFF), Color(0xFF2367E8), Color(0xFF1748C2)],
      edge: hud.inZone ? GamePanel.warEdge : const Color(0xFF0B2A7E),
      padding: const EdgeInsets.fromLTRB(12, 7, 14, 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(width: 24, height: 16, child: CustomPaint(painter: FlagPainter(hud.flag))),
          const SizedBox(width: 8),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _big('${hud.year.floor()}'),
              _small(hud.phase == FlightPhase.ready ? 'objectif 2027' : 'reste $left %'),
            ],
          ),
          _bar(),
          // Faute de place, le nom rapetisse au lieu d'être coupé ; « avion actuel » garde sa taille.
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: _big(_short(hud.airline), color: ChachaColors.yellow, size: 13),
                ),
                _small('avion actuel'),
              ],
            ),
          ),
          if (flying) ...[
            _bar(),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _big(_clock(hud.flightSeconds), size: 15),
                _small(
                  '${hud.inZone ? 'zone' : 'paix'} ${_clock(hud.stageSeconds)}',
                  color: hud.inZone ? const Color(0xFFFF9A9A) : null,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Un panneau qui entre en glissant quand son moment vient, et s'efface quand l'avion passe derrière.
class _Reveal extends StatelessWidget {
  const _Reveal({
    required this.visible,
    required this.from,
    required this.child,
    this.dim = false,
    this.faint = false,
    this.level = 1,
  });

  final bool visible, dim, faint;

  /// Au plus cette opacité : le tableau de bord se cache (0) ou repasse pâle.
  final double level;
  final Offset from;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedSlide(
        offset: visible ? Offset.zero : from,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: !visible ? 0 : math.min(level, dim ? 0.3 : (faint ? 0.4 : 1.0)),
          duration: Duration(milliseconds: level < 1 ? 1200 : 400),
          child: child,
        ),
      ),
    );
  }
}

/// La place unique des messages, sous les points : la tour, les bannières, les moments d'histoire,
/// la fiche de l'avion et la cabine y passent un par un, jamais ensemble.
/// Un message en vol : on le touche, ou on le glisse du doigt (de côté ou vers le haut), et il s'en va.
/// Il suit le doigt ; lâché trop tôt, il revient à sa place.
class _SwipeAway extends StatefulWidget {
  const _SwipeAway({super.key, required this.onGone, required this.child, this.tap = true});

  final VoidCallback onGone;
  final Widget child;

  /// Le toucher ferme aussi le message ; la caméra de la cabine garde ses propres boutons.
  final bool tap;

  @override
  State<_SwipeAway> createState() => _SwipeAwayState();
}

class _SwipeAwayState extends State<_SwipeAway> with SingleTickerProviderStateMixin {
  // Créée dès le début : créée au premier glissé seulement, elle naissait parfois à la fermeture et plantait.
  late final AnimationController _back;
  Offset _drag = Offset.zero, _from = Offset.zero;
  bool _gone = false;

  @override
  void initState() {
    super.initState();
    _back = AnimationController(vsync: this, duration: const Duration(milliseconds: 220))
      ..addListener(() => setState(() => _drag = _from * (1 - _back.value)));
  }

  @override
  void dispose() {
    _back.dispose();
    super.dispose();
  }

  void _end(DragEndDetails d) {
    final v = d.velocity.pixelsPerSecond;
    if (_drag.dx.abs() > 70 || _drag.dy < -40 || v.dx.abs() > 500 || v.dy < -500) {
      _gone = true;
      widget.onGone();
      return;
    }
    _from = _drag;
    _back.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.tap ? widget.onGone : null,
      onPanStart: (_) => _back.stop(),
      onPanUpdate: (d) => setState(() => _drag = Offset(_drag.dx + d.delta.dx, math.min(0.0, _drag.dy + d.delta.dy))),
      onPanEnd: _end,
      child: Opacity(
        opacity: _gone ? 0 : (1 - _drag.distance / 260).clamp(0.25, 1.0),
        child: Transform.translate(offset: _drag, child: widget.child),
      ),
    );
  }
}

class _StageSlot extends StatelessWidget {
  const _StageSlot({required this.game, this.zoneNext});

  final ChachaGame game;

  /// En vol : la prochaine étape, pour le panneau de la zone de guerre quand aucune annonce n'est là.
  final String? zoneNext;

  @override
  Widget build(BuildContext context) {
    final g = game;
    return ListenableBuilder(
      listenable: Listenable.merge([g.cabin, g.radio, g.banner, g.card, g.planeCard, g.zoneHud]),
      builder: (_, _) {
        final Widget child;
        if (g.cabin.value case final c?) {
          child = _CabinView(key: ValueKey(c.mode), cabin: c, game: g);
        } else if (g.radio.value case final r?) {
          // Avec un choix (le plein, l'escale), la tour attend son bouton ; sinon on la touche et elle s'en va.
          child = r.offer != null
              ? _RadioView(key: ValueKey(r), call: r, game: g)
              : _SwipeAway(
                  key: ValueKey(r),
                  onGone: g.skipMessage,
                  child: _RadioView(call: r, game: g),
                );
        } else if (g.banner.value case final b?) {
          child = _SwipeAway(
            key: ValueKey(b),
            onGone: g.skipMessage,
            child: _BannerView(banner: b),
          );
        } else if (g.card.value case final c?) {
          child = _SwipeAway(
            key: ValueKey(c),
            onGone: g.finishReading,
            child: _StoryCardView(card: c),
          );
        } else if (g.planeCard.value case final pc?) {
          child = _SwipeAway(
            key: ValueKey(pc),
            onGone: g.skipMessage,
            child: _PlaneCardView(card: pc),
          );
        } else if ((g.zoneHud.value, zoneNext) case (final z?, final next?)) {
          // L'alerte de guerre passe six secondes à chaque nouvelle vague, puis laisse le ciel au pilote.
          child = _Brief(
            key: ValueKey('${z.zone.name} ${z.wave} ${z.active}'),
            child: _ZonePanel(zone: z, next: next),
          );
        } else {
          child = const SizedBox.shrink();
        }
        return ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 450),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: _Hud._fromSide,
            layoutBuilder: (current, previous) =>
                Stack(alignment: Alignment.topRight, children: [...previous, ?current]),
            child: child,
          ),
        );
      },
    );
  }
}

class _StatusPanel extends StatelessWidget {
  const _StatusPanel({required this.hud, required this.game});

  final HudState hud;
  final ChachaGame game;

  static Widget _label(String text) => Text(
    text,
    style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 9, fontWeight: FontWeight.w800),
  );

  @override
  Widget build(BuildContext context) {
    final debt = hud.money < 0;
    return GamePanel(
      padding: const EdgeInsets.fromLTRB(12, 7, 14, 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < hud.lives.clamp(0, 9); i++)
            const Padding(
              padding: EdgeInsets.only(left: 2),
              child: Icon(
                Icons.favorite_rounded,
                size: 15,
                color: Color(0xFFFF4D6A),
                shadows: [Shadow(color: Colors.white, blurRadius: 2)],
              ),
            ),
          const SizedBox(width: 10),
          _Anchor(
            game: game,
            id: 'points',
            child: _Bump(
              on: game.bumpPoints,
              child: const Icon(
                Icons.star_rounded,
                size: 20,
                color: Color(0xFFFFD233),
                shadows: [Shadow(color: Color(0xFF8A5A00), offset: Offset(0, 1.5))],
              ),
            ),
          ),
          const SizedBox(width: 3),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Rolling(
                value: hud.score,
                format: _money,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  height: 1.1,
                  fontWeight: FontWeight.w900,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              _label('points'),
            ],
          ),
          Container(
            width: 1.5,
            height: 24,
            margin: const EdgeInsets.symmetric(horizontal: 10),
            color: const Color(0x55FFFFFF),
          ),
          _Anchor(
            game: game,
            id: 'money',
            child: _Bump(
              on: game.bumpMoney,
              child: _MiniNote(currency: hud.currency),
            ),
          ),
          const SizedBox(width: 6),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Rolling(
                value: hud.money,
                format: (v) => v < 0 ? '−${_cash(-v)} ${hud.currency}' : '${_cash(v)} ${hud.currency}',
                style: TextStyle(
                  color: debt ? const Color(0xFFFFB3B3) : const Color(0xFFB8FFCB),
                  fontSize: 16,
                  height: 1.1,
                  fontWeight: FontWeight.w900,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              // La monnaie en toutes lettres : on comprend que Z veut dire zaïres. En dette, on le dit.
              _label(debt ? 'dette · remboursée en volant' : 'argent · ${currencyName(hud.currency)}'),
            ],
          ),
        ],
      ),
    );
  }
}

/// Un chiffre qui défile jusqu'à sa nouvelle valeur, comme un compteur de jeu.
class _Rolling extends StatelessWidget {
  const _Rolling({required this.value, required this.format, required this.style});

  final int value;
  final String Function(int) format;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value.toDouble()),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (_, v, _) => Text(format(v.round()), maxLines: 1, softWrap: false, style: style),
    );
  }
}

/// Dit au jeu où se trouve ce compteur à l'écran : les pièces, étoiles et gouttes y volent.
class _Anchor extends StatelessWidget {
  const _Anchor({required this.game, required this.id, required this.child});

  final ChachaGame game;
  final String id;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      final box = context.findRenderObject();
      final space = game.space?.call();
      if (box is! RenderBox || space == null || !box.attached || !space.attached || !box.hasSize) return;
      game.anchors[id] = box.localToGlobal(box.size.center(Offset.zero), ancestor: space);
    });
    return child;
  }
}

/// Le compteur sautille quand il reçoit ce qu'on vient d'attraper.
class _Bump extends StatefulWidget {
  const _Bump({required this.on, required this.child});

  final ValueListenable<int> on;
  final Widget child;

  @override
  State<_Bump> createState() => _BumpState();
}

class _BumpState extends State<_Bump> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));

  void _go() => _c.forward(from: 0);

  @override
  void initState() {
    super.initState();
    widget.on.addListener(_go);
  }

  @override
  void didUpdateWidget(_Bump old) {
    super.didUpdateWidget(old);
    if (old.on != widget.on) {
      old.on.removeListener(_go);
      widget.on.addListener(_go);
    }
  }

  @override
  void dispose() {
    widget.on.removeListener(_go);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) => Transform.scale(scale: 1 + 0.32 * math.sin(_c.value * math.pi), child: child),
      child: widget.child,
    );
  }
}

/// Une pastille ronde en relief, avec son icône : qui parle (la tour, le commandant, la rue…).
/// La tour de contrôle parle : lingala en grand, traduction dessous, et le choix de l'escale.
class _RadioView extends StatelessWidget {
  const _RadioView({super.key, required this.call, required this.game});

  final RadioCall call;
  final ChachaGame game;

  @override
  Widget build(BuildContext context) {
    Widget button(String label, IconData icon, VoidCallback onTap, Color tint) => GlassButton(
      onTap: onTap,
      tint: tint,
      radius: 999,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(fontSize: 13.5)),
        ],
      ),
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: GamePanel(
        padding: const EdgeInsets.fromLTRB(10, 8, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const GameBadge(Icons.cell_tower_rounded, size: 34),
                const SizedBox(width: 9),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        call.speaker.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                        ),
                      ),
                      Text(
                        call.lingala,
                        style: const TextStyle(
                          color: ChachaColors.yellow,
                          fontSize: 18,
                          height: 1.15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        call.french,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          height: 1.25,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (call.offer != null) ...[
              const SizedBox(height: 9),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  if (call.fuelPrice != null)
                    button(
                      'Kérosène · ${call.fuelPrice}',
                      Icons.local_gas_station_rounded,
                      game.buyFuel,
                      const Color(0xFFF5A800),
                    ),
                  // Descendre est le bon choix quand des passagers attendent : le bouton est rouge.
                  button(
                    'Descendre à ${call.offer}',
                    Icons.flight_land_rounded,
                    game.acceptStopover,
                    const Color(0xFFCE1021),
                  ),
                  button('Continuer', Icons.arrow_forward_rounded, game.declineStopover, const Color(0x22FFFFFF)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// L'escale : le plein, l'entretien et les contrôles, étape par étape.
class _StopoverView extends StatelessWidget {
  const _StopoverView({required this.stop, required this.game});

  final StopoverHud stop;
  final ChachaGame game;

  @override
  Widget build(BuildContext context) {
    // Un bandeau en bas : l'avion, la citerne et l'équipe restent bien visibles au-dessus.
    Widget jauge(IconData icon, String label, double v, Color color) => Expanded(
      child: Padding(
        padding: const EdgeInsets.only(right: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  v >= 1 ? Icons.check_circle_rounded : icon,
                  size: 16,
                  color: v >= 1 ? const Color(0xFF7CF0A6) : Colors.white,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(
                value: v,
                minHeight: 8,
                backgroundColor: const Color(0xFF0B2A7E),
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
          ],
        ),
      ),
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 700),
      child: GamePanel(
        padding: const EdgeInsets.fromLTRB(16, 8, 4, 11),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '${stop.airport.toUpperCase()}   ',
                            style: const TextStyle(color: ChachaColors.yellow, fontSize: 11, letterSpacing: 1.1),
                          ),
                          TextSpan(text: stop.step),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900),
                    ),
                  ),
                  if (stop.bill.isNotEmpty) ...[
                    if (noteFor(ChachaGame.landingFee, game.year) case final Banknote n)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: Image.asset(
                          n.asset,
                          width: 34,
                          height: 17,
                          fit: BoxFit.cover,
                          cacheWidth: 100,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      )
                    else
                      const Icon(Icons.payments_rounded, size: 16, color: Color(0xFF9CF0B8)),
                    const SizedBox(width: 6),
                    Text(
                      stop.bill,
                      style: const TextStyle(color: Color(0xFF9CF0B8), fontSize: 11.5, fontWeight: FontWeight.w700),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 7),
            Row(
              children: [
                jauge(Icons.local_gas_station_rounded, 'Kérosène', stop.fuel, ChachaColors.yellow),
                jauge(Icons.build_rounded, 'Entretien', stop.repair, const Color(0xFF7CF0A6)),
                jauge(Icons.fact_check_rounded, 'Contrôles', stop.checks, ChachaColors.skyLight),
                if (stop.boarding != null)
                  jauge(Icons.groups_rounded, stop.boardingLabel, stop.boarding!, const Color(0xFFFFB86B)),
                if (stop.fleet.length > 1 && !stop.rescue)
                  for (final t in stop.fleet)
                    GestureDetector(
                      onTap: () => game.changeAircraft(t),
                      child: Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          color: t == stop.current ? const Color(0x55F7D618) : const Color(0x22FFFFFF),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: t == stop.current ? ChachaColors.yellow : const Color(0x33FFFFFF)),
                        ),
                        child: Text(
                          '${t.name} · ${t.seats}',
                          style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BannerView extends StatelessWidget {
  const _BannerView({required this.banner});

  final FlightBanner banner;

  @override
  Widget build(BuildContext context) {
    // La couleur du message choisit le panneau : rouge pour un danger, vert pour une bonne nouvelle, bleu sinon.
    final h = HSVColor.fromColor(banner.color);
    final (List<Color> colors, Color edge, IconData icon) = h.saturation < 0.25
        ? (GamePanel.blue, GamePanel.blueEdge, Icons.info_rounded)
        : (h.hue < 20 || h.hue > 330)
        ? (GamePanel.war, GamePanel.warEdge, Icons.warning_rounded)
        : (h.hue > 90 && h.hue < 175)
        ? (GamePanel.green, GamePanel.greenEdge, Icons.check_circle_rounded)
        : (GamePanel.blue, GamePanel.blueEdge, h.hue > 175 ? Icons.shield_rounded : Icons.campaign_rounded);
    final blue = colors == GamePanel.blue;
    return GamePanel(
      colors: colors,
      edge: edge,
      padding: const EdgeInsets.fromLTRB(10, 7, 14, 9),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, color: blue ? banner.color : Colors.white, size: 22),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  banner.title,
                  style: TextStyle(
                    color: blue ? banner.color : Colors.white,
                    fontSize: 16,
                    height: 1.15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (banner.typed)
                  _Typed(
                    banner.subtitle,
                    style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.3, fontWeight: FontWeight.w700),
                  )
                else
                  Text(
                    banner.subtitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      height: 1.25,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Une réplique d'une scène : la phrase en grand, sa traduction dessous. Pas de nom : la couleur du panneau
/// et sa pastille disent qui parle (le commandant, la tour, la moto, le bus, la police, la cabine).
class _SceneBubble extends StatelessWidget {
  const _SceneBubble({super.key, required this.line});

  final SceneLine line;

  static const _white = GamePanel.white;
  static const _navy = [Color(0xFF3B4A6B), Color(0xFF26324D), Color(0xFF1A2440)];

  @override
  Widget build(BuildContext context) {
    final (List<Color> colors, Color edge, Color ink, Color badge, IconData sign) = switch (line.voice) {
      SceneVoice.pilot => (
        GamePanel.blue,
        GamePanel.blueEdge,
        Colors.white,
        ChachaColors.yellow,
        Icons.headset_mic_rounded,
      ),
      SceneVoice.tower => (GamePanel.green, GamePanel.greenEdge, Colors.white, Colors.white, Icons.cell_tower_rounded),
      SceneVoice.street => (GamePanel.gold, GamePanel.goldEdge, Colors.white, Colors.white, Icons.two_wheeler_rounded),
      SceneVoice.bus => (
        GamePanel.blue,
        GamePanel.blueEdge,
        Colors.white,
        const Color(0xFFF2C230),
        Icons.airport_shuttle_rounded,
      ),
      SceneVoice.police => (
        _navy,
        const Color(0xFF0B1120),
        Colors.white,
        const Color(0xFFFF7A1A),
        Icons.local_police_rounded,
      ),
      SceneVoice.cabin => (
        _white,
        const Color(0xFF8FA6C8),
        const Color(0xFF14233F),
        const Color(0xFFE0262B),
        Icons.airline_seat_recline_normal_rounded,
      ),
    };
    final light = colors == _white;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 470),
      child: GamePanel(
        colors: colors,
        edge: edge,
        padding: const EdgeInsets.fromLTRB(9, 8, 16, 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GameBadge(sign, color: badge, ink: badge == Colors.white ? edge : const Color(0xFF0B1B3A), size: 32),
            const SizedBox(width: 10),
            Flexible(
              child: DefaultTextStyle.merge(
                style: TextStyle(shadows: light ? const [] : null),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      line.text,
                      style: TextStyle(
                        color: ink,
                        fontSize: 17,
                        height: 1.25,
                        fontWeight: FontWeight.w900,
                        shadows: light ? const [] : null,
                      ),
                    ),
                    if (line.french case final fr?)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                          fr,
                          style: TextStyle(
                            color: ink.withValues(alpha: 0.88),
                            fontSize: 13.5,
                            height: 1.25,
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w700,
                            shadows: light ? const [] : null,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Une phrase qui s'écrit lettre après lettre, comme si quelqu'un la disait, derrière un curseur.
class _Typed extends StatefulWidget {
  const _Typed(this.text, {required this.style});

  final String text;
  final TextStyle style;

  @override
  State<_Typed> createState() => _TypedState();
}

class _TypedState extends State<_Typed> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 45 * widget.text.length + 600),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) {
          final n = (widget.text.length * _c.value).round().clamp(0, widget.text.length);
          final cursor = _c.value < 1 ? '▌' : '';
          // Le reste de la phrase est déjà là, invisible : le bloc garde sa taille pendant qu'elle s'écrit.
          return Text.rich(
            TextSpan(
              children: [
                TextSpan(text: widget.text.substring(0, n)),
                TextSpan(
                  text: cursor,
                  style: const TextStyle(color: Color(0xFF7CC4F2)),
                ),
                TextSpan(
                  text: widget.text.substring(n),
                  style: const TextStyle(color: Color(0x00000000)),
                ),
              ],
            ),
            textAlign: TextAlign.left,
            style: widget.style,
          );
        },
      ),
    );
  }
}

/// Une fiche d'histoire seule, pour la voir dans les tests de rendu.
@visibleForTesting
Widget storyCardPreview(StoryCard card) => _StoryCardView(card: card);

class _StoryCardView extends StatelessWidget {
  const _StoryCardView({required this.card});

  final StoryCard card;

  static const _navy = [Color(0xFF3B4A6B), Color(0xFF26324D), Color(0xFF1A2440)];

  /// Le début de l'explication, coupé à la fin d'une phrase : deux ou trois lignes, pas un paragraphe.
  static String _short(String text, [int max = 150]) {
    if (text.length <= max) return text;
    final ends = RegExp(r'[.!?…»](\s|$)').allMatches(text).map((m) => m.start + 1).toList();
    final cut = ends.lastWhere((e) => e <= max, orElse: () => ends.isEmpty ? -1 : ends.first);
    if (cut > 40 && cut <= max + 60) return text.substring(0, cut).trim();
    final space = text.lastIndexOf(' ', max);
    return '${text.substring(0, space > 0 ? space : max).trim()}…';
  }

  @override
  Widget build(BuildContext context) {
    final e = card.event;
    final (label, List<Color> colors, Color edge, IconData sign) = switch (e.kind) {
      EventKind.glory => ('MOMENT DE GLOIRE', GamePanel.gold, GamePanel.goldEdge, Icons.emoji_events_rounded),
      // « Boyebi ke… » : savez-vous que… Plus parlant que « moment marquant ».
      EventKind.life => (Lingala.boyebiKe, GamePanel.blue, GamePanel.blueEdge, Icons.lightbulb_rounded),
      EventKind.obstacle => ('MOMENT DIFFICILE', GamePanel.war, GamePanel.warEdge, Icons.warning_rounded),
      EventKind.memory => ('RECUEILLEMENT', _navy, const Color(0xFF0B1120), Icons.local_florist_rounded),
    };
    final tag = e.tag ?? card.label ?? (card.caught ? label : 'MÉDAILLON MANQUÉ');
    final photo = archivePhotos[e.photo];
    final hasPhoto = photo != null && photo.visible;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 380),
      child: GamePanel(
        colors: colors,
        edge: edge,
        padding: const EdgeInsets.fromLTRB(10, 8, 12, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasPhoto)
              Padding(
                padding: const EdgeInsets.only(right: 10, top: 2),
                child: switch (archivePhotos[e.photo2]) {
                  final ArchivePhoto p2? when p2.visible => _Slides(photos: [photo, p2]),
                  _ => _Thumb(photo: photo),
                },
              )
            else
              Padding(
                padding: const EdgeInsets.only(right: 9, top: 2),
                child: GameBadge(sign, color: Colors.white, ink: edge, size: 34),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // L'étiquette du moment, puis la date et le lieu.
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: [BoxShadow(color: edge, offset: const Offset(0, 1.5))],
                        ),
                        child: Text(
                          tag,
                          style: TextStyle(
                            color: edge,
                            fontSize: tag == Lingala.boyebiKe ? 12 : 9.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                            shadows: const [],
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          '${e.date} · ${e.city}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    e.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      height: 1.15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  // Le cœur de l'histoire, en deux ou trois lignes : ce qui s'est passé (jamais le nom du son).
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      _short(e.text),
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        height: 1.3,
                        fontWeight: FontWeight.w700,
                      ),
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

/// Un hommage : le ciel s'assombrit, la grande photo entre en scène et glisse lentement, l'autre photo lui succède
/// en fondu ; le nom, les années, puis quelques lignes arrivent l'une après l'autre. Il se referme seul, ou d'un toucher.
class _TributeView extends StatefulWidget {
  const _TributeView({super.key, required this.event, required this.game});

  final HistoryEvent event;
  final ChachaGame game;

  @override
  State<_TributeView> createState() => _TributeViewState();
}

class _TributeViewState extends State<_TributeView> with SingleTickerProviderStateMixin {
  static const _photoSeconds = 5.0;
  late final _clock = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (ChachaGame.tributeSeconds * 1000).round()),
  )..forward().whenComplete(_close);
  bool _closing = false;

  List<ArchivePhoto> get _photos => [
    for (final key in [widget.event.photo, widget.event.photo2])
      if (archivePhotos[key] case final ArchivePhoto p when p.visible) p,
  ];

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  void _close() {
    if (_closing || !mounted) return;
    _closing = true;
    if (widget.game.stagePause.value?.tribute == widget.event) widget.game.closePause();
  }

  /// Une étape de l'entrée : 0 avant [from] secondes, 1 après [from] + [length].
  double _step(double from, double length) {
    final s = _clock.value * ChachaGame.tributeSeconds;
    return Curves.easeOutCubic.transform(((s - from) / length).clamp(0.0, 1.0));
  }

  /// La sortie : tout s'efface pendant la dernière demi-seconde.
  double get _out => ((ChachaGame.tributeSeconds - _clock.value * ChachaGame.tributeSeconds) / 0.5).clamp(0.0, 1.0);

  Widget _reveal(double k, Widget child, {double rise = 14}) => Opacity(
    opacity: k,
    child: Transform.translate(offset: Offset(0, rise * (1 - k)), child: child),
  );

  @override
  Widget build(BuildContext context) {
    final e = widget.event;
    final photos = _photos;
    final wide = photos.isNotEmpty && photos.every((p) => p.wide);
    const gold = Color(0xFFE9C46A);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _close,
      child: LayoutBuilder(
        builder: (_, box) => AnimatedBuilder(
          animation: _clock,
          builder: (_, _) {
            final s = _clock.value * ChachaGame.tributeSeconds;
            final frameH = math.min(box.maxHeight * 0.8, 360.0);
            final frameW = math.min(frameH * (wide ? 1.35 : 0.78), box.maxWidth * 0.5);
            final shown = photos.isEmpty ? 0 : (s / _photoSeconds).floor() % photos.length;
            // Chaque photo glisse et grossit doucement pendant qu'on la regarde.
            // Une seule photo : elle glisse d'un bout à l'autre pendant toute la fiche, sans jamais sauter.
            final single = photos.length == 1;
            final drift = single ? s / ChachaGame.tributeSeconds : (s % _photoSeconds) / _photoSeconds;
            final photoIn = _step(0, 0.7);
            return Opacity(
              opacity: _out,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (photos.isNotEmpty)
                        Opacity(
                          opacity: photoIn,
                          child: Transform.translate(
                            offset: Offset(-40 * (1 - photoIn), 0),
                            child: Transform.scale(
                              scale: 1.06 - 0.06 * photoIn,
                              child: Container(
                                width: frameW,
                                height: frameH,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: gold.withValues(alpha: 0.7), width: 1.5),
                                  boxShadow: const [
                                    BoxShadow(color: Color(0x99000000), blurRadius: 30, spreadRadius: 2),
                                  ],
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 800),
                                  child: Transform.scale(
                                    key: ValueKey(shown),
                                    scale: 1.02 + (single && wide ? 0.16 : 0.08) * drift,
                                    // Une grande photo seule (l'Outeniqua) se parcourt de gauche à droite.
                                    alignment: single && wide
                                        ? Alignment.lerp(Alignment.centerLeft, Alignment.centerRight, drift)!
                                        : (shown.isEven ? Alignment.topLeft : Alignment.bottomRight),
                                    child: Image.asset(
                                      photos[shown].asset,
                                      width: frameW,
                                      height: frameH,
                                      fit: BoxFit.cover,
                                      alignment: Alignment.topCenter,
                                      cacheWidth: (frameW * 2.5).round(),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(width: 26),
                      Flexible(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 380),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _reveal(
                                _step(0.6, 0.6),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      e.tag ??
                                          (e.kind == EventKind.memory
                                              ? 'HOMMAGE'
                                              : (e.medal ?? 'Moment de gloire').toUpperCase()),
                                      style: const TextStyle(
                                        color: gold,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 3,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Container(width: 60 * _step(0.8, 0.9), height: 1.5, color: gold),
                                  ],
                                ),
                                rise: 0,
                              ),
                              const SizedBox(height: 6),
                              _reveal(
                                _step(0.9, 0.6),
                                Text(
                                  e.title.replaceFirst(RegExp(r"^Mort (de |d')"), ''),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 26,
                                    height: 1.05,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              _reveal(
                                _step(1.25, 0.6),
                                Text(
                                  [?e.lifespan, e.date, e.city].where((x) => x.isNotEmpty).join(' · '),
                                  style: const TextStyle(color: gold, fontSize: 13, fontWeight: FontWeight.w700),
                                ),
                              ),
                              const SizedBox(height: 10),
                              _reveal(
                                _step(1.7, 0.8),
                                Text(
                                  e.text,
                                  maxLines: 7,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    fontSize: 13.5,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              _reveal(
                                _step(2.4, 0.6),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // Le temps qui reste : un fil doré qui se vide.
                                    Container(
                                      width: 120,
                                      height: 2,
                                      alignment: Alignment.centerLeft,
                                      color: Colors.white.withValues(alpha: 0.15),
                                      child: FractionallySizedBox(
                                        widthFactor: 1 - _clock.value,
                                        child: Container(color: gold),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      'Toucher pour continuer',
                                      style: TextStyle(
                                        color: Colors.white.withValues(alpha: 0.6),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                rise: 0,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Une étape : le vol s'arrête, les visages, quelques lignes, et on repart.
class _StagePauseView extends StatefulWidget {
  const _StagePauseView({super.key, required this.pause, required this.game});

  final StagePause pause;
  final ChachaGame game;

  @override
  State<_StagePauseView> createState() => _StagePauseViewState();
}

/// L'étape entre en scène : les bords de l'écran s'allument, la fiche monte et se pose. Elle repart de même.
class _StagePauseViewState extends State<_StagePauseView> with TickerProviderStateMixin {
  late final _in = AnimationController(vsync: this, duration: const Duration(milliseconds: 560))..forward();
  late final _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    if (widget.pause.war) _pulse.repeat(reverse: true);
  }

  @override
  void dispose() {
    _in.dispose();
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    await _in.animateBack(0, duration: const Duration(milliseconds: 260));
    if (widget.game.stagePause.value == widget.pause) widget.game.closePause();
  }

  @override
  Widget build(BuildContext context) {
    final pause = widget.pause;
    final color = pause.acclaim ? const Color(0xFF7CF0A6) : (pause.war ? const Color(0xFFFF5A5A) : ChachaColors.yellow);
    return AnimatedBuilder(
      animation: Listenable.merge([_in, _pulse]),
      builder: (_, card) {
        final k = Curves.easeOutCubic.transform(_in.value);
        return Stack(
          children: [
            Opacity(
              opacity: k,
              child: Transform.translate(
                offset: Offset(0, 34 * (1 - k)),
                child: Transform.scale(scale: 0.9 + 0.1 * k, child: card),
              ),
            ),
          ],
        );
      },
      child: _card(color),
    );
  }

  Widget _card(Color color) {
    final pause = widget.pause;
    // La même carte de jeu que les autres : verte quand on a gagné l'étape, rouge pour la guerre, dorée sinon.
    final (colors, edge) = pause.acclaim
        ? (GamePanel.green, GamePanel.greenEdge)
        : pause.war
        ? (GamePanel.war, GamePanel.warEdge)
        : (GamePanel.blue, GamePanel.blueEdge);
    const shadow = [Shadow(color: Color(0x66000000), offset: Offset(0, 2), blurRadius: 3)];
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: GamePanel(
            colors: colors,
            edge: edge,
            radius: 22,
            padding: const EdgeInsets.fromLTRB(16, 12, 18, 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final e in pause.people)
                  if (archivePhotos[e.photo] case final ArchivePhoto p when p.visible)
                    Padding(
                      padding: const EdgeInsets.only(right: 14),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [Color(0xFFFFF1A8), Color(0xFFE0A100), Color(0xFFFFD34D)],
                              ),
                              boxShadow: [BoxShadow(color: Color(0x55000000), blurRadius: 8, offset: Offset(0, 3))],
                            ),
                            child: ClipOval(
                              child: Image.asset(p.asset, width: 74, height: 74, fit: BoxFit.cover, cacheWidth: 222),
                            ),
                          ),
                          if (e.medal != null) ...[
                            const SizedBox(height: 5),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFD34D),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                e.medal!,
                                style: const TextStyle(
                                  color: Color(0xFF5A3A00),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              pause.acclaim
                                  ? Icons.celebration_rounded
                                  : (pause.war ? Icons.warning_amber_rounded : Icons.flag_rounded),
                              color: const Color(0xFFFFE27A),
                              size: 14,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                pause.kicker,
                                style: const TextStyle(
                                  color: Color(0xFFFFE27A),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        pause.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                          shadows: shadow,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        pause.text,
                        maxLines: 6,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          height: 1.28,
                          fontWeight: FontWeight.w600,
                          shadows: [Shadow(color: Color(0x44000000), offset: Offset(0, 1), blurRadius: 2)],
                        ),
                      ),
                      const SizedBox(height: 12),
                      GlassButton(
                        onTap: _close,
                        tint: ChachaColors.yellow,
                        radius: 16,
                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
                        child: const Text('Continuer', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TakeoffPanel extends StatelessWidget {
  const _TakeoffPanel({required this.hud, required this.game, required this.onRestart});

  final HudState hud;
  final ChachaGame game;
  final VoidCallback onRestart;

  static const _caps = TextStyle(
    color: ChachaColors.yellow,
    fontSize: 11.5,
    fontWeight: FontWeight.w900,
    letterSpacing: 1.3,
  );
  static const _big = TextStyle(color: Colors.white, fontSize: 22, height: 1.1, fontWeight: FontWeight.w900);

  /// Plus de quoi payer le kérosène : on montre pourquoi, et seulement le bouton pour recommencer.
  Widget _stranded() {
    final need = (ChachaGame.fuelPrice * (50 - hud.fuel).clamp(5, 100)).round();
    final has = math.max(0, hud.money) + hud.score;
    return SizedBox(
      width: 440,
      child: GamePanel(
        colors: GamePanel.war,
        edge: GamePanel.warEdge,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('AÉROPORT · ${hud.airport.toUpperCase()}', style: _caps.copyWith(color: Colors.white)),
            const SizedBox(height: 2),
            Text('${hud.year.floor()} · pas moyen de continuer', style: _big),
            const SizedBox(height: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _TankGauge(fuel: hud.fuel, filling: false),
                const SizedBox(width: 12),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Kérosène : ${hud.fuel.round()} % · il en faut 50 % pour décoller',
                        style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Le kérosène manquant coûte ${_cash(need)} ${hud.currency}',
                        style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                      Text(
                        'Tu as ${_cash(math.max(0, hud.money))} ${hud.currency} et ${_money(hud.score)} points · il manque ${_cash(math.max(0, need - has))}',
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Sans argent pour le kérosène, l\'avion ne peut plus partir. Ton voyage s\'arrête en ${hud.year.floor()}.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            GlassButton(
              onTap: onRestart,
              tint: const Color(0xFFF5A800),
              radius: 999,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.replay_rounded, size: 18),
                  SizedBox(width: 6),
                  Text('Recommencer en 1960', style: TextStyle(fontSize: 14)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Après une reprise : un panneau court, au milieu, au-dessus de la piste. La jauge monte pendant que le camion
  /// pompe, et la piste reste libre : on voit le camion arriver, brancher son tuyau et repartir.
  Widget _refuelPanel() {
    final step = hud.refuel;
    final enough = hud.fuel >= 50;
    final (IconData icon, String text) = switch (step) {
      1 => (Icons.local_shipping_rounded, 'Le camion-citerne arrive'),
      2 => (Icons.local_gas_station_rounded, 'Le kérosène coule dans le réservoir'),
      _ => (Icons.check_circle_rounded, 'Plein fait · le camion repart'),
    };
    return SizedBox(
      width: 430,
      child: GamePanel(
        padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white, width: 1.5),
                    boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 3, offset: Offset(0, 1.5))],
                  ),
                  child: SizedBox(width: 30, height: 20, child: CustomPaint(painter: FlagPainter(hud.flag))),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(hud.airport.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: _caps),
                ),
                _JourneyChip(year: hud.year),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const SizedBox(width: 30, height: 36, child: CustomPaint(painter: JerrycanPainter())),
                const SizedBox(width: 8),
                Expanded(
                  child: _FuelRail(fuel: hud.fuel, filling: step == 2),
                ),
              ],
            ),
            const SizedBox(height: 8),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (c, a) => FadeTransition(
                opacity: a,
                child: ScaleTransition(scale: Tween(begin: 0.92, end: 1.0).animate(a), child: c),
              ),
              child: step == 0 && hud.fuel < 99
                  ? Row(
                      key: const ValueKey('acheter'),
                      children: [
                        GlassButton(
                          onTap: game.buyFuel,
                          tint: const Color(0xFFF5A800),
                          radius: 999,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.local_gas_station_rounded, size: 18),
                              const SizedBox(width: 6),
                              Text(
                                'Faire le plein · ${_cash(game.fuelBill)} ${hud.currency}',
                                style: const TextStyle(fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Tu as ${_cash(hud.money)} ${hud.currency}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    )
                  : step > 0
                  ? Row(
                      key: ValueKey(step),
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icon, color: ChachaColors.yellow, size: 20),
                        const SizedBox(width: 7),
                        Text(
                          text,
                          style: const TextStyle(color: ChachaColors.yellow, fontSize: 14, fontWeight: FontWeight.w900),
                        ),
                      ],
                    )
                  : const SizedBox.shrink(key: ValueKey('plein')),
            ),
            if (step == 0 && enough) ...[
              const SizedBox(height: 8),
              const _TurboHint(text: 'Maintiens TURBO pour décoller', active: true),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!hud.firstFlight && game.stranded) return _stranded();
    if (game.boarding) {
      return GamePanel(
        padding: const EdgeInsets.fromLTRB(12, 6, 16, 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.airline_stops_rounded, color: ChachaColors.yellow, size: 20),
            const SizedBox(width: 8),
            Text(
              hud.firstFlight ? '30 juin 1960 · les passagers montent à bord' : 'Les passagers montent à bord',
              style: const TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w900),
            ),
          ],
        ),
      );
    }
    final first = hud.firstFlight;
    final refuel = !first && (hud.fuel < 99 || hud.refuel > 0);
    if (refuel) return _refuelPanel();
    return SizedBox(
      width: 440,
      child: GamePanel(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Où l'on est : le drapeau du moment, l'aéroport, et le pays de l'époque.
            Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white, width: 1.5),
                    boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 3, offset: Offset(0, 1.5))],
                  ),
                  child: SizedBox(width: 36, height: 24, child: CustomPaint(painter: FlagPainter(hud.flag))),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        first ? 'LÉOPOLDVILLE · AÉROPORT DE N\'DJILI' : 'AÉROPORT · ${hud.airport.toUpperCase()}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _caps,
                      ),
                      Text(
                        first
                            ? '30 juin 1960 · prêt au décollage'
                            : hud.refuel > 0
                            ? '${hud.year.floor()} · plein en cours'
                            : '${hud.year.floor()} · prêt au décollage',
                        maxLines: 1,
                        style: _big,
                      ),
                      if (first)
                        const Text(
                          'République du Congo, l\'ex-Congo belge, indépendant aujourd\'hui',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Le voyage entier, de 1960 au 30 juin 2027 : l'avion montre où on en est.
            _JourneyLine(year: hud.year),
            const SizedBox(height: 4),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.flag_rounded, color: ChachaColors.yellow, size: 16),
                SizedBox(width: 5),
                Text(
                  'Objectif : Kinshasa, le 30 juin 2027',
                  style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900),
                ),
              ],
            ),
            if (refuel) ...[
              const SizedBox(height: 10),
              // Après une reprise : le réservoir est presque vide, on paie le plein avant de partir.
              Container(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                decoration: BoxDecoration(
                  color: const Color(0x330B2A7E),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0x66FFFFFF), width: 1.5),
                ),
                child: Row(
                  children: [
                    _TankGauge(fuel: hud.fuel, filling: hud.refuel == 2),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Kérosène : ${hud.fuel.round()} %',
                            style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 5),
                          if (hud.refuel == 0) ...[
                            GlassButton(
                              onTap: game.buyFuel,
                              tint: const Color(0xFFF5A800),
                              radius: 999,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.local_gas_station_rounded, size: 17),
                                  const SizedBox(width: 5),
                                  Text(
                                    'Faire le plein · ${_cash(game.fuelBill)} ${hud.currency}',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            // Le prix se lit : le kérosène d'avion coûte cher.
                            Text(
                              '${(100 - hud.fuel).round()} % à ${_cash(ChachaGame.fuelPrice)} ${hud.currency} le pourcent · tu as ${_cash(hud.money)} ${hud.currency}',
                              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                            ),
                          ] else
                            Row(
                              children: [
                                Icon(
                                  hud.refuel == 2 ? Icons.local_gas_station_rounded : Icons.local_shipping_rounded,
                                  color: ChachaColors.yellow,
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  switch (hud.refuel) {
                                    1 => 'Le camion-citerne arrive…',
                                    2 => 'Plein en cours…',
                                    _ => 'Plein terminé · le camion repart',
                                  },
                                  style: const TextStyle(
                                    color: ChachaColors.yellow,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            _TurboHint(
              text: hud.refuel > 0
                  ? 'Attends la fin du plein : le camion doit repartir'
                  : hud.fuel < 50
                  ? 'Fais le plein, puis maintiens TURBO pour décoller'
                  : 'Maintiens TURBO pour prendre de la vitesse',
              active: hud.refuel == 0 && hud.fuel >= 50,
            ),
            // Au tout premier vol, la tour explique les commandes une fois en l'air.
            if (!first) ...[
              const SizedBox(height: 4),
              Text(
                hud.tiltAvailable
                    ? 'En vol : incline le téléphone, glisse le doigt ou utilise ▲ ▼'
                    : 'En vol : glisse le doigt, ▲ ▼ ou les flèches · espace = TURBO',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// « Maintiens TURBO » : le petit bouton rouge du TURBO, la phrase, et une flèche qui pousse vers le vrai bouton.
class _TurboHint extends StatefulWidget {
  const _TurboHint({required this.text, required this.active});

  final String text;
  final bool active;

  @override
  State<_TurboHint> createState() => _TurboHintState();
}

class _TurboHintState extends State<_TurboHint> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(5, 5, 12, 5),
      decoration: BoxDecoration(
        color: widget.active ? const Color(0xFFF5A800) : const Color(0x330B2A7E),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white, width: 1.8),
      ),
      child: Row(
        children: [
          // Le bouton TURBO en petit, qui bat comme le vrai.
          AnimatedBuilder(
            animation: _c,
            builder: (_, child) =>
                Transform.scale(scale: widget.active ? 1 + 0.08 * math.sin(_c.value * math.pi * 2) : 1, child: child),
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFFF6B6B), Color(0xFFD62839)],
                ),
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: const [BoxShadow(color: Color(0xFF5E0A16), offset: Offset(0, 2))],
              ),
              child: const Icon(Icons.rocket_launch_rounded, color: Colors.white, size: 17),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              widget.text,
              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900),
            ),
          ),
          if (widget.active)
            AnimatedBuilder(
              animation: _c,
              builder: (_, child) => Transform.translate(
                offset: Offset(6 * math.sin(_c.value * math.pi * 2), 3 * math.sin(_c.value * math.pi * 2)),
                child: child,
              ),
              child: const Icon(Icons.south_east_rounded, color: Colors.white, size: 22),
            ),
        ],
      ),
    );
  }
}

/// Le voyage en une ligne : de 1960 à 2027, 67 ans d'histoire. Un rail en relief, rempli jusqu'à l'année
/// où l'on est, l'avion posé dessus, et l'arrivée au bout.
class _JourneyLine extends StatelessWidget {
  const _JourneyLine({required this.year});

  final double year;

  static Widget _pill(String t, {bool gold = false}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: gold ? const [Color(0xFFFFD84A), Color(0xFFD98000)] : const [Color(0xFFFFFFFF), Color(0xFFDCE6F7)],
      ),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: Colors.white, width: 1.5),
      boxShadow: const [BoxShadow(color: Color(0x66000000), offset: Offset(0, 2))],
    ),
    child: Text(
      t,
      style: TextStyle(
        color: gold ? Colors.white : const Color(0xFF1748C2),
        fontSize: 12,
        fontWeight: FontWeight.w900,
        shadows: gold ? const [Shadow(color: Color(0x88000000), offset: Offset(0, 1))] : null,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final k = ((year - 1960) / 67).clamp(0.0, 1.0);
    final left = (2027.5 - year).clamp(0, 67).round();
    return Row(
      children: [
        _pill('1960'),
        const SizedBox(width: 6),
        Expanded(
          child: SizedBox(
            height: 30,
            child: LayoutBuilder(
              builder: (_, box) {
                final w = box.maxWidth;
                final x = 4 + (w - 30) * k;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 12,
                      height: 10,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xFF0B2A7E),
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 1.5,
                      top: 13.5,
                      height: 7,
                      width: math.max(7, x + 12),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFFFFE680), Color(0xFFF5A800)],
                          ),
                        ),
                      ),
                    ),
                    // Le nombre d'années à traverser, au milieu du rail.
                    Positioned(
                      left: 0,
                      right: 0,
                      top: -2,
                      child: Center(
                        child: Text(
                          year < 1961 ? '67 ans d\'histoire' : 'encore $left ans',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            shadows: [Shadow(color: Color(0x88001040), offset: Offset(0, 1))],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: x,
                      top: 6,
                      child: Transform.rotate(
                        angle: math.pi / 2,
                        child: const Icon(
                          Icons.flight_rounded,
                          color: Colors.white,
                          size: 22,
                          shadows: [Shadow(color: Color(0xAA001040), offset: Offset(0, 1.5), blurRadius: 2)],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        const SizedBox(width: 6),
        _pill('2027', gold: true),
      ],
    );
  }
}

/// L'année et ce qu'il reste jusqu'en 2027, en une pastille dorée.
class _JourneyChip extends StatelessWidget {
  const _JourneyChip({required this.year});

  final double year;

  @override
  Widget build(BuildContext context) {
    final left = (2027.5 - year).clamp(0, 67).round();
    return Container(
      padding: const EdgeInsets.fromLTRB(9, 3, 4, 3),
      decoration: BoxDecoration(
        color: const Color(0x330B2A7E),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0x88FFFFFF), width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${year.floor()}',
            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900, height: 1.1),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFD84A), Color(0xFFD98000)],
              ),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '2027 · $left ans',
              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }
}

/// La jauge du plein, en long : un rail en relief, le kérosène ambré qui avance avec des reflets qui défilent
/// pendant que le camion pompe, le trait des 50 % pour décoller, et le pourcentage en gros qui compte.
class _FuelRail extends StatefulWidget {
  const _FuelRail({required this.fuel, required this.filling});

  final double fuel;
  final bool filling;

  @override
  State<_FuelRail> createState() => _FuelRailState();
}

class _FuelRailState extends State<_FuelRail> with SingleTickerProviderStateMixin {
  late final AnimationController _flow;

  @override
  void initState() {
    super.initState();
    _flow = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();
  }

  @override
  void dispose() {
    _flow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: widget.fuel.clamp(0.0, 100.0)),
      duration: const Duration(milliseconds: 200),
      builder: (_, f, _) => SizedBox(
        height: 36,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedBuilder(
              animation: _flow,
              builder: (_, _) => CustomPaint(painter: _FuelRailPainter(f / 100, _flow.value, widget.filling)),
            ),
            Center(
              child: Text(
                '${f.round()} %',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  height: 1,
                  shadows: [Shadow(color: Color(0xCC3A1C00), offset: Offset(0, 1.5), blurRadius: 2)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FuelRailPainter extends CustomPainter {
  _FuelRailPainter(this.f, this.phase, this.filling);

  final double f, phase;
  final bool filling;

  @override
  void paint(Canvas c, Size s) {
    final r = Radius.circular(s.height / 2);
    final rail = RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, s.width, s.height - 3), r);
    // La tranche sous le rail, puis le fond sombre.
    c.drawRRect(rail.shift(const Offset(0, 3)), Paint()..color = const Color(0xFF061A55));
    c.drawRRect(rail, Paint()..color = const Color(0xFF0B2A7E));
    c.save();
    c.clipRRect(rail.deflate(2.5));
    final low = f < 0.5;
    final w = rail.width * f;
    final liquid = Rect.fromLTWH(0, 0, w, rail.height);
    c.drawRect(
      liquid,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: low
              ? const [Color(0xFFFFB0A0), Color(0xFFE2463A), Color(0xFFA01E1A)]
              : const [Color(0xFFFFF1A0), Color(0xFFF5B818), Color(0xFFC07A00)],
        ).createShader(liquid),
    );
    // Des bandes claires qui défilent : le kérosène coule.
    if (filling) {
      final band = Paint()..color = const Color(0x40FFFFFF);
      for (var x = -30.0 + phase * 30; x < w; x += 30) {
        c.drawPath(
          Path()
            ..moveTo(x, rail.height)
            ..lineTo(x + 12, 0)
            ..lineTo(x + 24, 0)
            ..lineTo(x + 12, rail.height)
            ..close(),
          band,
        );
      }
    }
    // Le reflet en haut, comme un tube de verre.
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(6, 3, rail.width - 12, rail.height * 0.28), r),
      Paint()..color = const Color(0x40FFFFFF),
    );
    c.restore();
    // Le trait des 50 % : il en faut la moitié pour décoller.
    final mx = rail.width * 0.5;
    final tick = Paint()
      ..color = const Color(0xCCFFFFFF)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    c.drawLine(Offset(mx, 4), Offset(mx, 9), tick);
    c.drawLine(Offset(mx, rail.height - 9), Offset(mx, rail.height - 4), tick);
    c.drawRRect(
      rail,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_FuelRailPainter old) => old.f != f || old.phase != phase || old.filling != filling;
}

/// Le réservoir de l'avion, dessiné à côté du bouton : il se remplit pendant que le camion pompe.
/// La jauge du réservoir : un petit réservoir de verre en relief, le kérosène ambré dedans, sa surface qui ondule,
/// des bulles quand le camion remplit, et le trait des 50 % qu'il faut pour décoller.
class _TankGauge extends StatefulWidget {
  const _TankGauge({required this.fuel, required this.filling});

  final double fuel;
  final bool filling;

  @override
  State<_TankGauge> createState() => _TankGaugeState();
}

class _TankGaugeState extends State<_TankGauge> with SingleTickerProviderStateMixin {
  late final _wave = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: (widget.fuel / 100).clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 160),
      builder: (_, f, _) => AnimatedBuilder(
        animation: _wave,
        builder: (_, _) => CustomPaint(size: const Size(34, 62), painter: _TankPainter(f, _wave.value, widget.filling)),
      ),
    );
  }
}

class _TankPainter extends CustomPainter {
  _TankPainter(this.f, this.phase, this.filling);

  final double f, phase;
  final bool filling;

  @override
  void paint(Canvas c, Size s) {
    final body = RRect.fromRectAndRadius(Rect.fromLTWH(2, 4, s.width - 4, s.height - 6), const Radius.circular(10));
    final low = f < 0.5;
    // Le bouchon du réservoir.
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(s.width / 2 - 6, 0, 12, 6), const Radius.circular(2)),
      Paint()..color = const Color(0xFFCE1021),
    );
    // Le verre, plus sombre derrière.
    c.drawRRect(body, Paint()..color = const Color(0x66101820));
    c.save();
    c.clipRRect(body);
    // Le kérosène : ambré, plus foncé au fond ; sa surface ondule.
    final top = body.bottom - body.height * f;
    final amp = filling ? 2.2 : 1.1;
    final liquid = Path()..moveTo(body.left, body.bottom);
    for (var x = body.left; x <= body.right + 1; x += 2) {
      liquid.lineTo(x, top + math.sin(phase * math.pi * 2 + x * 0.35) * amp);
    }
    liquid
      ..lineTo(body.right, body.bottom)
      ..close();
    c.drawPath(
      liquid,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: low
              ? const [Color(0xFFFFB0A0), Color(0xFFE2463A), Color(0xFF9E1E1A)]
              : const [Color(0xFFFFF1A0), Color(0xFFF5C518), Color(0xFFC98A00)],
        ).createShader(body.outerRect),
    );
    // Les bulles qui montent pendant le plein.
    if (filling) {
      for (var i = 0; i < 6; i++) {
        final k = (phase * 1.6 + i / 6) % 1;
        final y = body.bottom - (body.bottom - top) * k;
        c.drawCircle(
          Offset(body.left + body.width * (0.2 + (i * 0.37) % 0.6), y),
          1.2 + (i % 2) * 0.6,
          Paint()..color = const Color(0xAAFFFFFF),
        );
      }
    }
    // Les graduations, et le trait des 50 % qu'il faut pour décoller.
    for (final g in [0.25, 0.5, 0.75]) {
      final y = body.bottom - body.height * g;
      c.drawLine(
        Offset(body.left, y),
        Offset(body.left + (g == 0.5 ? body.width : 6), y),
        Paint()
          ..color = g == 0.5 ? const Color(0xCCFFFFFF) : const Color(0x88FFFFFF)
          ..strokeWidth = g == 0.5 ? 1.4 : 1,
      );
    }
    // Le reflet du verre : une bande claire sur le côté, comme un cylindre.
    c.drawRect(
      Rect.fromLTWH(body.left + 3, body.top, 5, body.height),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0x00FFFFFF), Color(0x66FFFFFF), Color(0x00FFFFFF)],
        ).createShader(Rect.fromLTWH(body.left + 3, body.top, 5, body.height)),
    );
    c.restore();
    c.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = low ? const Color(0xFFFF9A9A) : Colors.white.withValues(alpha: 0.85),
    );
  }

  @override
  bool shouldRepaint(_TankPainter old) => old.f != f || old.phase != phase || old.filling != filling;
}

String _clock(double s) {
  final m = s ~/ 60, r = (s % 60).floor();
  return '$m:${r.toString().padLeft(2, '0')}';
}

/// L'honneur à celui qui connaît son pays : son nom et ses bonnes réponses, que le vol soit réussi ou non.
class _BonsSavoirs extends StatelessWidget {
  const _BonsSavoirs({required this.nom, required this.justes, required this.posees});

  final String nom;
  final int justes, posees;

  @override
  Widget build(BuildContext context) {
    final part = justes / math.max(1, posees);
    final titre = part >= 0.8 && justes >= 5
        ? 'Mémoire du Congo'
        : part >= 0.5 && justes >= 3
        ? 'Fin connaisseur du Congo'
        : 'Bonnes réponses';
    return _Pop(
      delay: 700,
      child: GamePanel(
        colors: GamePanel.gold,
        edge: GamePanel.goldEdge,
        radius: 16,
        padding: const EdgeInsets.fromLTRB(14, 9, 16, 10),
        child: Row(
          children: [
            const Icon(Icons.school_rounded, color: Colors.white, size: 30),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titre, style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.2, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 2),
                  Text(
                    nom.isEmpty ? 'Bravo, tu connais ton pays.' : 'Bravo $nom, tu connais ton pays.',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 12, height: 1.2, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text('$justes / $posees', style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
          ],
        ),
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.game, required this.hud});

  final ChachaGame game;
  final HudState hud;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (game.canUseReserve && hud.fuel < 35) ...[
          // La réserve : ce qui a débordé du plein, à verser quand le kérosène manque.
          GlassButton(
            onTap: game.useReserve,
            radius: 20,
            tint: hud.fuel < 15 ? const Color(0x99F7D618) : ChachaColors.glassFill,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.local_gas_station_rounded, color: Colors.white, size: 22),
                Text('RÉSERVE ${hud.reserve.round()} %', style: const TextStyle(fontSize: 10, letterSpacing: 0.6)),
              ],
            ),
          ),
          const SizedBox(width: 10),
        ],
        if (game.landingUseful) ...[
          // Le pilote peut demander l'atterrissage : là où l'attendent ses passagers, sinon au plus proche.
          ValueListenableBuilder(
            valueListenable: game.mission,
            builder: (_, m, _) => BoutonCockpit(
              onTap: game.requestLanding,
              largeur: 92,
              hauteur: 66,
              couleur: m != null ? const Color(0xFFB07A08) : const Color(0xFF1F6B45),
              allume: m != null,
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.flight_land_rounded, color: Colors.white, size: 23),
                  SizedBox(height: 1),
                  Text('ATTERRIR', style: TextStyle(fontSize: 10, letterSpacing: 0.6)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
        ],
        if (hud.phase == FlightPhase.cruising) ...[
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TouchFx(
                sens: const Offset(0, -1),
                child: BoutonCockpit(
                  onPressChanged: (down) => game.keyY = down ? -1 : 0,
                  largeur: 68,
                  hauteur: 58,
                  child: const ChevronGrave(haut: true),
                ),
              ),
              const SizedBox(height: 8),
              TouchFx(
                sens: const Offset(0, 1),
                child: BoutonCockpit(
                  onPressChanged: (down) => game.keyY = down ? 1 : 0,
                  largeur: 68,
                  hauteur: 58,
                  child: const ChevronGrave(haut: false),
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
        ],
        if (hud.phase == FlightPhase.cruising)
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 76,
                height: 76,
                child: CircularProgressIndicator(
                  value: hud.magnetReady.clamp(0, 1),
                  strokeWidth: 3,
                  color: ChachaColors.yellow,
                  backgroundColor: const Color(0x22FFFFFF),
                ),
              ),
              TouchFx(
                couleur: const Color(0xFFFF8A8A),
                child: BoutonCockpit(
                  onTap: game.useMagnet,
                  largeur: 70,
                  hauteur: 70,
                  rond: true,
                  couleur: const Color(0xFF1E4E9C),
                  lueur: const Color(0xFF7CC4FF),
                  allume: hud.magnetReady >= 1,
                  // L'aimant : pendant 3 secondes, il attire vers l'avion les médaillons, les bidons et les étoiles.
                  // Puis il se recharge en 10 secondes (le cercle jaune se remplit).
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(width: 24, height: 24, child: CustomPaint(painter: _MagnetIcon())),
                      SizedBox(height: 2),
                      Text('AIMANT', style: TextStyle(fontSize: 9, letterSpacing: 0.8)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        const SizedBox(width: 14),
        // TURBO est un bouton rond, à portée du pouce droit. Il s'allume en jaune quand la tour demande la ligne droite.
        // Gros, et il suffit de garder le pouce dessus : l'avion accélère tant qu'on appuie.
        _TurboCall(
          on: game.turboWanted,
          child: TouchFx(
            couleur: const Color(0xFFFFC400),
            actif: hud.boost,
            child: BoutonCockpit(
              onPressChanged: game.turboPress,
              largeur: 116,
              hauteur: 116,
              rond: true,
              // Vert bien vif quand il est actif ; un appui court le bloque, un autre l'arrête.
              couleur: hud.boost
                  ? const Color(0xFF12964A)
                  : (game.turboCall ? const Color(0xFFD9A400) : const Color(0xFFC01424)),
              allume: hud.boost || game.turboCall,
              lueur: hud.boost ? const Color(0xFF7CFFB0) : const Color(0xFFFFD34D),
              child: SizedBox(
                width: 112,
                height: 112,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.rocket_launch_rounded, color: Colors.white, size: 26),
                    const SizedBox(height: 1),
                    const Text(
                      'TURBO',
                      style: TextStyle(fontSize: 15, letterSpacing: 1.4, fontWeight: FontWeight.w900),
                    ),
                    Text(
                      game.turboLock
                          ? 'actif · touche\npour arrêter'
                          : (hud.boost ? 'actif · lâche\npour arrêter' : 'touche ou\nmaintiens'),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 10, height: 1.15, color: Colors.white.withValues(alpha: 0.9)),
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

/// Au sol, TURBO respire doucement pour montrer où appuyer.
class _TurboCall extends StatefulWidget {
  const _TurboCall({required this.on, required this.child});

  final bool on;
  final Widget child;

  @override
  State<_TurboCall> createState() => _TurboCallState();
}

class _TurboCallState extends State<_TurboCall> with SingleTickerProviderStateMixin {
  late final AnimationController _beat;

  @override
  void initState() {
    super.initState();
    _beat = AnimationController(vsync: this, duration: const Duration(milliseconds: 750))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _beat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.on) return widget.child;
    return AnimatedBuilder(
      animation: _beat,
      builder: (_, child) => Transform.scale(
        scale: 1 + 0.05 * _beat.value,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: ChachaColors.yellow.withValues(alpha: 0.25 + 0.55 * _beat.value),
                blurRadius: 12 + 22 * _beat.value,
                spreadRadius: 1 + 7 * _beat.value,
              ),
            ],
          ),
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}

/// Un aimant en fer à cheval : rouge, avec ses deux pôles argentés.
class _MagnetIcon extends CustomPainter {
  const _MagnetIcon();

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final arm = w * 0.26;
    final rect = Rect.fromLTWH(arm / 2, h * 0.12, w - arm, (w - arm) * 0.95);
    final red = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = arm
      ..color = const Color(0xFFE53935);
    // L'arc du bas et les deux bras qui montent
    canvas.drawArc(rect, 0, math.pi, false, red);
    final top = h * 0.14, mid = rect.center.dy;
    canvas.drawLine(Offset(rect.left, mid), Offset(rect.left, top + arm * 0.9), red);
    canvas.drawLine(Offset(rect.right, mid), Offset(rect.right, top + arm * 0.9), red);
    // Les pôles argentés
    final silver = Paint()..color = const Color(0xFFE0E4EA);
    canvas.drawRect(Rect.fromLTWH(rect.left - arm / 2, top - arm * 0.1, arm, arm), silver);
    canvas.drawRect(Rect.fromLTWH(rect.right - arm / 2, top - arm * 0.1, arm, arm), silver);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Pendant une guerre : le nom de la zone, la vague en cours et la traversée des années.
/// Un panneau qui se montre un instant, puis s'efface tout seul.
class _Brief extends StatefulWidget {
  const _Brief({super.key, required this.child});

  final Widget child;

  @override
  State<_Brief> createState() => _BriefState();
}

class _BriefState extends State<_Brief> {
  bool _shown = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 6), () {
      if (mounted) setState(() => _shown = false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !_shown,
    child: AnimatedOpacity(opacity: _shown ? 1 : 0, duration: const Duration(milliseconds: 600), child: widget.child),
  );
}

class _ZonePanel extends StatelessWidget {
  const _ZonePanel({required this.zone, required this.next});

  final ZoneHud zone;
  final String next;

  @override
  Widget build(BuildContext context) {
    const red = Color(0xFFFF7A7A);
    final z = zone.zone;
    return Glass(
      tint: const Color(0x55400008),
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.warning_amber_rounded, color: red, size: 16),
              const SizedBox(width: 6),
              Text(
                z.name.toUpperCase(),
                style: const TextStyle(color: red, fontSize: 10.5, fontWeight: FontWeight.w900, letterSpacing: 1),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 1; i <= zone.waves; i++)
                Container(
                  width: 9,
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(3),
                    color: i < zone.wave || (i == zone.wave && !zone.active && zone.progress >= 1)
                        ? const Color(0xFF7CF0A6)
                        : i == zone.wave
                        ? red
                        : const Color(0x33FFFFFF),
                  ),
                ),
              const SizedBox(width: 10),
              Text(
                zone.active ? 'Vague ${zone.wave} / ${zone.waves}' : 'Ciel libre',
                style: TextStyle(
                  color: zone.active ? Colors.white : const Color(0xFF7CF0A6),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          if (next.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                next,
                style: const TextStyle(color: ChachaColors.yellow, fontSize: 10.5, fontWeight: FontWeight.w800),
              ),
            ),
        ],
      ),
    );
  }
}

/// Un cadeau de l'arrivée : une tuile dorée en relief qui saute à l'écran, l'une après l'autre.
class _GiftTile extends StatelessWidget {
  const _GiftTile(this.icon, this.title, this.subtitle, {required this.delay});

  final IconData icon;
  final String title, subtitle;
  final int delay;

  @override
  Widget build(BuildContext context) => _Pop(
    delay: delay,
    child: GamePanel(
      colors: GamePanel.gold,
      edge: GamePanel.goldEdge,
      radius: 16,
      padding: const EdgeInsets.fromLTRB(7, 6, 12, 7),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GameBadge(icon, color: Colors.white, ink: const Color(0xFFD98000), size: 32),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14),
              ),
              Text(
                subtitle,
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// Fait sauter un élément à l'écran après un petit temps : il grossit, dépasse un peu, puis se pose.
class _Pop extends StatefulWidget {
  const _Pop({required this.child, this.delay = 0});

  final Widget child;
  final int delay;

  @override
  State<_Pop> createState() => _PopState();
}

class _PopState extends State<_Pop> with SingleTickerProviderStateMixin {
  late final AnimationController _a;

  @override
  void initState() {
    super.initState();
    _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _a.forward();
    });
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _a,
    builder: (_, child) => Opacity(
      opacity: (_a.value * 3).clamp(0.0, 1.0),
      child: Transform.scale(scale: Curves.elasticOut.transform(_a.value) * 0.9 + 0.1 * _a.value, child: child),
    ),
    child: widget.child,
  );
}

/// Le ruban en haut du bilan : « Mission accomplie » en or, ou « Crash » en rouge, avec ses deux pointes.
class _Ribbon extends StatelessWidget {
  const _Ribbon(this.text, {required this.win});

  final String text;
  final bool win;

  @override
  Widget build(BuildContext context) {
    final colors = win ? GamePanel.gold : GamePanel.war;
    final edge = win ? GamePanel.goldEdge : GamePanel.warEdge;
    Widget tail(bool left) => Transform.translate(
      offset: Offset(left ? 10 : -10, 10),
      child: ClipPath(
        clipper: _TailClip(left),
        child: Container(width: 30, height: 30, color: Color.lerp(colors.last, Colors.black, 0.25)),
      ),
    );
    return _Pop(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          tail(true),
          GamePanel(
            colors: colors,
            edge: edge,
            radius: 12,
            padding: const EdgeInsets.fromLTRB(22, 5, 22, 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(win ? Icons.star_rounded : Icons.warning_rounded, color: Colors.white, size: 22),
                const SizedBox(width: 8),
                Text(
                  text,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(win ? Icons.star_rounded : Icons.warning_rounded, color: Colors.white, size: 22),
              ],
            ),
          ),
          tail(false),
        ],
      ),
    );
  }
}

class _TailClip extends CustomClipper<Path> {
  const _TailClip(this.left);

  final bool left;

  @override
  Path getClip(Size s) => left
      ? (Path()
          ..moveTo(0, 0)
          ..lineTo(s.width, 0)
          ..lineTo(s.width, s.height)
          ..lineTo(0, s.height)
          ..lineTo(s.width * 0.35, s.height / 2)
          ..close())
      : (Path()
          ..moveTo(0, 0)
          ..lineTo(s.width, 0)
          ..lineTo(s.width * 0.65, s.height / 2)
          ..lineTo(s.width, s.height)
          ..lineTo(0, s.height)
          ..close());

  @override
  bool shouldReclip(_TailClip old) => old.left != left;
}

class _EndPanel extends StatefulWidget {
  const _EndPanel({required this.hud, required this.game, required this.checkpoint, required this.onRestart});

  final HudState hud;
  final ChachaGame game;
  final Checkpoint? checkpoint;
  final void Function(Checkpoint? from) onRestart;

  @override
  State<_EndPanel> createState() => _EndPanelState();
}

/// Le bilan tient en quelques lignes ; le reste (tes vols, les dates, le détail) s'ouvre avec « Détails ».
class _EndPanelState extends State<_EndPanel> {
  bool _more = false;

  @override
  Widget build(BuildContext context) {
    final hud = widget.hud, game = widget.game, checkpoint = widget.checkpoint, onRestart = widget.onRestart;
    final win = hud.phase == FlightPhase.finished;
    final earned = game.moneyEarned;
    // Après un crash, on reprend seulement si la réparation est payée (l'argent n'est pas en dette).
    final canResume = !win && checkpoint != null && checkpoint.money >= 0;
    final broke = !win && checkpoint != null && checkpoint.money < 0;
    const muted = TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700);
    final ring = win ? const Color(0xFFF5A800) : const Color(0xFFD62839);
    final name = pilotName.value?.trim() ?? '';
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height - 16, maxWidth: 540),
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(top: 20, bottom: 6),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            GamePanel(
              padding: const EdgeInsets.fromLTRB(16, 30, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Le pilote : sa photo dans un anneau, son nom, et ce qui s'est passé.
                  Row(
                    children: [
                      ValueListenableBuilder(
                        valueListenable: pilotPhoto,
                        builder: (_, photo, _) => Container(
                          padding: const EdgeInsets.all(2.5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: ring,
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: [
                              BoxShadow(color: Color.lerp(ring, Colors.black, 0.5)!, offset: const Offset(0, 2.5)),
                            ],
                          ),
                          child: CircleAvatar(
                            radius: 21,
                            backgroundColor: const Color(0xFF0B2A7E),
                            backgroundImage: photo == null ? null : MemoryImage(photo),
                            child: photo == null
                                ? const Icon(Icons.person_rounded, color: Colors.white, size: 24)
                                : null,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              name.isEmpty ? 'PILOPILO' : 'PILOPILO ${name.toUpperCase()}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: ChachaColors.yellow,
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                              ),
                            ),
                            Text(
                              win
                                  ? 'Kinshasa, 30 juin 2027 · tu es un vrai PiloPilo'
                                  : game.failWhy.isNotEmpty
                                  ? game.failWhy
                                  : 'L\'avion est tombé en ${hud.year.floor()}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Les détails du vol s'ouvrent ici, sans prendre de place en bas.
                      GameRoundButton(
                        icon: _more ? Icons.expand_less_rounded : Icons.insights_rounded,
                        size: 36,
                        onTap: () => setState(() => _more = !_more),
                      ),
                      const SizedBox(width: 6),
                      GameRoundButton(icon: Icons.home_rounded, size: 36, onTap: () => Navigator.of(context).pop()),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Le bilan en quatre tuiles, qui sautent l'une après l'autre.
                  Row(
                    children: [
                      _EndStat('Année', '${hud.year.floor()}', delay: 150),
                      _EndStat('Temps', _clock(game.flightSeconds), delay: 300),
                      _EndStat(
                        'Points',
                        _points(hud.score),
                        note: hud.score > 0 && hud.score >= bestScore ? 'record' : null,
                        delay: 450,
                      ),
                      _EndStat(
                        earned >= 0 ? 'Gagné' : 'Dépensé',
                        '${_cash(earned.abs())} ${hud.currency}',
                        color: earned >= 0 ? const Color(0xFF128A40) : const Color(0xFFD62839),
                        delay: 600,
                        count: (k) => '${_cash((earned.abs() * k).round())} ${hud.currency}',
                      ),
                    ],
                  ),
                  if (game.quizRight > 0) ...[
                    const SizedBox(height: 10),
                    _BonsSavoirs(nom: name, justes: game.quizRight, posees: game.quizAsked),
                  ],
                  const SizedBox(height: 8),
                  // Le carnet de vol : ce vol et tous les autres, l'argent gagné, jusqu'où chacun est allé.
                  // À côté, le partage : une image du vol et le lien du jeu, pour les amis et les réseaux.
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _Pop(
                        delay: 750,
                        child: GlassButton(
                          onTap: () => Navigator.of(
                            context,
                          ).push(MaterialPageRoute<void>(builder: (_) => const FlightLogScreen(justNow: true))),
                          tint: const Color(0xFF2367E8),
                          radius: 999,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.menu_book_rounded, color: Colors.white, size: 17),
                              const SizedBox(width: 7),
                              Text(
                                'Mon carnet de vol · ${flights.value.length} vol${flights.value.length > 1 ? 's' : ''}',
                                style: const TextStyle(fontSize: 13.5),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (!kIsWeb)
                        _Pop(
                          delay: 880,
                          child: GlassButton(
                            onTap: () => showShare(
                              context,
                              ShareInfo.flight(
                                win: win,
                                year: hud.year.floor(),
                                score: hud.score,
                                seconds: game.flightSeconds,
                                medals: hud.medals,
                              ),
                            ),
                            tint: win ? const Color(0xFFF5A800) : const Color(0xFF22B45A),
                            radius: 999,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.share_rounded, color: Colors.white, size: 17),
                                const SizedBox(width: 7),
                                Text(
                                  win ? 'Partager ma victoire' : 'Partager mon vol',
                                  style: const TextStyle(fontSize: 13.5),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (!win && game.repairBill.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    // L'avion part au garage : on voit les mécaniciens le réparer, et ce que ça coûte.
                    RepairPanel(bill: game.repairBill, broke: broke),
                  ],
                  if (win) ...[
                    const SizedBox(height: 12),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.card_giftcard_rounded, color: ChachaColors.yellow, size: 16),
                        SizedBox(width: 6),
                        Text(
                          'TES CADEAUX',
                          style: TextStyle(
                            color: ChachaColors.yellow,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        _GiftTile(
                          Icons.workspace_premium_rounded,
                          hud.medals >= 30
                              ? 'Badge d\'or'
                              : hud.medals >= 15
                              ? 'Badge d\'argent'
                              : 'Badge de bronze',
                          'Vrai PiloPilo',
                          delay: 900,
                        ),
                        const _GiftTile(Icons.school_rounded, 'Diplôme', 'Histoire du Congo', delay: 1150),
                        const _GiftTile(Icons.flight_rounded, 'Tous les avions', 'Le hangar est ouvert', delay: 1400),
                      ],
                    ),
                    // Un championnat est ouvert : le pilote laisse son numéro pour recevoir le prix s'il gagne.
                    ValueListenableBuilder(
                      valueListenable: Telemetry.championship,
                      builder: (_, ch, _) =>
                          ch == null ? const SizedBox.shrink() : _MomoBox(ch, seconds: game.flightSeconds),
                    ),
                  ],
                  const SizedBox(height: 14),
                  // Deux boutons, de même largeur : le premier est le bon choix.
                  Row(
                    children: [
                      Expanded(
                        child: _EndButton(
                          canResume
                              ? 'Reprendre en ${checkpoint.year.floor()}'
                              : win
                              ? 'Rejouer · 1960'
                              : 'Recommencer en 1960',
                          icon: canResume ? Icons.play_arrow_rounded : Icons.replay_rounded,
                          primary: true,
                          onTap: () => onRestart(canResume ? checkpoint : null),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: canResume
                            ? _EndButton(
                                'Recommencer en 1960',
                                icon: Icons.replay_rounded,
                                onTap: () => onRestart(null),
                              )
                            : _EndButton('Accueil', icon: Icons.home_rounded, onTap: () => Navigator.of(context).pop()),
                      ),
                    ],
                  ),
                  if (_more) ...[
                    const SizedBox(height: 10),
                    Text(
                      '${hud.medals} médaillons · ${_cash(hud.money)} ${hud.currency} en caisse',
                      textAlign: TextAlign.center,
                      style: muted,
                    ),
                    const Text(
                      'Temps de vol enregistré dans le classement des pilotes',
                      textAlign: TextAlign.center,
                      style: muted,
                    ),
                    if (canResume)
                      Text(
                        'Tu peux reprendre en ${checkpoint.year.floor()}, là où tu étais.',
                        textAlign: TextAlign.center,
                        style: muted,
                      ),
                    const SizedBox(height: 8),
                    Center(
                      child: GlassButton(
                        onTap: () => Navigator.of(
                          context,
                        ).push(MaterialPageRoute<void>(builder: (_) => TimelineScreen(caught: {...game.caught}))),
                        tint: const Color(0xFF22B45A),
                        radius: 999,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                        child: const Text('Les dates à retenir', style: TextStyle(fontSize: 14)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Positioned(top: -20, child: _Ribbon(win ? 'MISSION ACCOMPLIE' : 'CRASH', win: win)),
          ],
        ),
      ),
    );
  }
}

/// Une tuile du bilan, blanche et en relief : une petite icône, un titre court, une grande valeur.
class _EndStat extends StatelessWidget {
  const _EndStat(this.label, this.value, {this.color = const Color(0xFF14233F), this.note, this.delay = 0, this.count});

  final String label;
  final String value;

  /// L'argent gagné : il compte de zéro jusqu'au total, comme une caisse qui se remplit.
  final String Function(double k)? count;
  final Color color;
  final String? note;
  final int delay;

  IconData get _icon => switch (label) {
    'Année' => Icons.calendar_month_rounded,
    'Temps' => Icons.timer_rounded,
    'Points' => Icons.star_rounded,
    'Gagné' => Icons.trending_up_rounded,
    _ => Icons.payments_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final record = note != null;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: _Pop(
          delay: delay,
          child: GamePanel(
            colors: record ? GamePanel.gold : GamePanel.white,
            edge: record ? GamePanel.goldEdge : GamePanel.whiteEdge,
            radius: 14,
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 7),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(_icon, size: 13, color: record ? Colors.white : const Color(0xFF1748C2)),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        record ? note!.toUpperCase() : label.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: record ? Colors.white : const Color(0xFF1748C2),
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                          shadows: record ? null : const [],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: count == null ? 1 : 0, end: 1),
                    duration: Duration(milliseconds: 1500 + delay),
                    curve: Interval(delay / (1500 + delay), 1, curve: Curves.easeOutCubic),
                    builder: (_, k, _) => Text(
                      count?.call(k) ?? value,
                      style: TextStyle(
                        color: record ? Colors.white : color,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        shadows: record ? null : const [],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Un des deux grands boutons du bilan.
class _EndButton extends StatelessWidget {
  const _EndButton(this.label, {required this.icon, required this.onTap, this.primary = false});

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return GlassButton(
      onTap: onTap,
      radius: 16,
      tint: primary ? const Color(0xFFD62839) : const Color(0xFF2367E8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 20),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }
}

/// Le championnat à la fin d'un vol gagné : le temps du pilote et son numéro Mobile Money pour le prix.
class _MomoBox extends StatefulWidget {
  const _MomoBox(this.championship, {required this.seconds});

  final Championship championship;
  final double seconds;

  @override
  State<_MomoBox> createState() => _MomoBoxState();
}

class _MomoBoxState extends State<_MomoBox> {
  final _field = TextEditingController();
  bool _sending = false, _sent = false, _bad = false;

  @override
  void initState() {
    super.initState();
    Telemetry.savedMomo().then((n) {
      if (n != null && mounted) setState(() => _field.text = n);
    });
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    setState(() => _sending = true);
    final ok = await Telemetry.sendMomo(_field.text.trim());
    if (mounted) setState(() => (_sending = false, _sent = ok, _bad = !ok));
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.championship;
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0x26F7D618),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x66F7D618)),
      ),
      child: Column(
        children: [
          Text(
            '🏆 ${c.title}${c.prize.isEmpty ? '' : ' · prix : ${c.prize}'}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: ChachaColors.yellow, fontSize: 15, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          Text(
            c.first
                ? 'Tu es arrivé en 2027 : le premier arrivé gagne.'
                : 'Ton temps de 1960 à 2027 : ${_clock(widget.seconds)}. Le plus rapide gagne.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
          const SizedBox(height: 10),
          if (_sent)
            const Text(
              '✓ Numéro enregistré : si tu gagnes, le prix t\'arrive par Mobile Money.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF7CF0A6), fontSize: 13, fontWeight: FontWeight.w800),
            )
          else
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _field,
                    keyboardType: TextInputType.phone,
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                    decoration: InputDecoration(
                      hintText: 'Ton numéro Mobile Money · ex. 0812345678',
                      errorText: _bad ? 'Numéro non valide, ou pas de réseau' : null,
                      filled: true,
                      fillColor: const Color(0x22FFFFFF),
                      isDense: true,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                    onSubmitted: (_) => _send(),
                    onTapOutside: (_) => FocusScope.of(context).unfocus(),
                  ),
                ),
                const SizedBox(width: 8),
                GlassButton(
                  onTap: _sending ? null : _send,
                  tint: const Color(0x55CE1021),
                  child: Text(_sending ? '…' : 'Envoyer'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

String _points(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ' ');

/// Une petite photo d'archive, discrète, avec sa légende et sa source.
class _Thumb extends StatelessWidget {
  const _Thumb({super.key, required this.photo});

  final ArchivePhoto photo;
  static const width = 64.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Un visage dans un rond doré ; un billet reste un rectangle.
          if (photo.isNote || photo.wide)
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: ColoredBox(
                color: photo.file.startsWith('logo') ? Colors.white : Colors.transparent,
                child: Image.asset(
                  photo.asset,
                  width: width,
                  height: photo.wide ? width * 0.7 : width * 0.5,
                  fit: photo.file.startsWith('logo') ? BoxFit.contain : BoxFit.cover,
                  cacheWidth: (width * 2.5).round(),
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            )
          else
            Container(
              width: width,
              height: width,
              padding: const EdgeInsets.all(2.5),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [Color(0xFFFFF1A8), Color(0xFFE0A100), Color(0xFFFFD34D)]),
              ),
              child: ClipOval(
                child: Image.asset(
                  photo.asset,
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, -0.5),
                  cacheWidth: (width * 2.5).round(),
                  errorBuilder: (_, _, _) => const ColoredBox(color: Color(0x33FFFFFF)),
                ),
              ),
            ),
          const SizedBox(height: 2),
          Text(
            photo.credit,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 8),
          ),
        ],
      ),
    );
  }
}

/// Deux photos d'un même moment : elles alternent toutes les quatre secondes, en fondu et avec un léger zoom.
class _Slides extends StatefulWidget {
  const _Slides({required this.photos});

  final List<ArchivePhoto> photos;

  @override
  State<_Slides> createState() => _SlidesState();
}

class _SlidesState extends State<_Slides> {
  late final Timer _timer;
  var _i = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => setState(() => _i = (_i + 1) % widget.photos.length));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 700),
    switchInCurve: Curves.easeOutCubic,
    switchOutCurve: Curves.easeInCubic,
    transitionBuilder: (child, a) => FadeTransition(
      opacity: a,
      child: ScaleTransition(scale: Tween(begin: 0.92, end: 1.0).animate(a), child: child),
    ),
    child: _Thumb(key: ValueKey(_i), photo: widget.photos[_i]),
  );
}

/// La fiche de l'avion : nom, constructeur, places, passagers à bord, compagnie.
class _PlaneCardView extends StatelessWidget {
  const _PlaneCardView({required this.card});

  final PlaneCard card;

  @override
  Widget build(BuildContext context) {
    final t = card.type;
    final fill = card.passengers / t.seats;
    return Glass(
      tint: const Color(0x55001A40),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: SizedBox(
        width: 230,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              card.title.toUpperCase(),
              style: const TextStyle(
                color: ChachaColors.yellow,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.3,
              ),
            ),
            Text(
              '${t.maker} ${t.name}',
              style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900),
            ),
            Text(card.airline, style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12)),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.airline_seat_recline_normal_rounded, color: Colors.white, size: 16),
                const SizedBox(width: 6),
                Text(
                  '${card.passengers} / ${t.seats} passagers',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 4),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: fill),
              duration: const Duration(milliseconds: 1200),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: v,
                  minHeight: 6,
                  backgroundColor: const Color(0x33FFFFFF),
                  valueColor: const AlwaysStoppedAnimation(ChachaColors.yellow),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'En service ${t.from.floor()} – ${t.to >= 2027 ? 'aujourd\'hui' : t.to.floor()}',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

/// La mission en cours, en haut à droite : d'où, vers où, combien, et les étoiles.
class _MissionChip extends StatelessWidget {
  const _MissionChip({required this.mission, required this.hud});

  final Mission mission;
  final HudState hud;

  @override
  Widget build(BuildContext context) {
    final m = mission;
    final y = hud.year;
    return Glass(
      tint: m.why.isNotEmpty && m.boarded ? const Color(0x55400008) : const Color(0x40001A40),
      padding: const EdgeInsets.fromLTRB(12, 7, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.groups_rounded, color: Color(0xFFFFB86B), size: 16),
              const SizedBox(width: 6),
              Text(
                m.boarded
                    ? '${m.count} passagers → ${m.to.cityAt(y)}'
                    : '${m.count} passagers attendent à ${m.from.cityAt(y)}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12.5),
              ),
            ],
          ),
          if (m.boarded)
            Text(
              '${'★' * m.stars}${'☆' * (3 - m.stars)}  ${m.why.isNotEmpty ? m.why : 'Protège tes passagers'}',
              style: TextStyle(
                color: m.why.isNotEmpty ? const Color(0xFFFF9A9A) : ChachaColors.yellow,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      ),
    );
  }
}

/// Grand tournant : le drapeau d'avant se transforme en celui d'après (la photo reste sur la fiche du moment).
class _TurningPointView extends StatelessWidget {
  const _TurningPointView({super.key, required this.point});

  final TurningPoint point;

  @override
  Widget build(BuildContext context) {
    final e = point.event;
    return Glass(
      tint: const Color(0x66401000),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 2200),
            curve: Curves.easeInOutCubic,
            builder: (_, v, _) => SizedBox(
              width: 96,
              height: 64,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: CustomPaint(painter: FlagPainter(point.before)),
                  ),
                  // Le nouveau drapeau monte comme une vague.
                  ClipRect(
                    clipper: _Rise(v),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: CustomPaint(painter: FlagPainter(point.after)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'UN GRAND TOURNANT',
                  style: TextStyle(
                    color: ChachaColors.yellow,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.4,
                  ),
                ),
                Text(
                  e.title,
                  style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900),
                ),
                Text(
                  '${e.date} · ${e.city}',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Rise extends CustomClipper<Rect> {
  _Rise(this.v);

  final double v;

  @override
  Rect getClip(Size s) => Rect.fromLTRB(0, s.height * (1 - v), s.width, s.height);

  @override
  bool shouldReclip(_Rise old) => old.v != v;
}

/// Le quiz du kérosène : une question d'histoire, trois réponses.
class _QuizView extends StatelessWidget {
  const _QuizView({super.key, required this.quiz, required this.game});

  final Quiz quiz;
  final ChachaGame game;

  @override
  Widget build(BuildContext context) {
    final photo = archivePhotos[quiz.photo];
    final body = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                quiz.photo != null ? Icons.school_rounded : Icons.local_gas_station_rounded,
                color: ChachaColors.yellow,
                size: 18,
              ),
              const SizedBox(width: 6),
              Text(
                quiz.header ?? 'PLUS DE KÉROSÈNE · RÉPONDS POUR LE PLEIN',
                style: TextStyle(
                  color: ChachaColors.yellow,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            quiz.question,
            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < quiz.options.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SizedBox(
                width: double.infinity,
                child: GlassButton(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    game.answerQuiz(i);
                  },
                  child: Text(quiz.options[i], style: const TextStyle(fontSize: 15)),
                ),
              ),
            ),
        ],
      ),
    );
    return Glass(
      tint: const Color(0x66001A40),
      padding: const EdgeInsets.fromLTRB(18, 14, 20, 14),
      child: photo == null
          ? body
          // La photo à regarder, à gauche de la question : tout tient sur un écran couché.
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(photo.asset, width: 150, height: 200, fit: BoxFit.cover, cacheWidth: 450),
                ),
                const SizedBox(width: 16),
                Flexible(child: body),
              ],
            ),
    );
  }
}

/// L'argent, affiché en grand comme dans le jeu.
String _cash(int v) => _money((v * ChachaGame.cashScale).round());

String _money(int v) {
  final s = v.abs().toString();
  final b = StringBuffer(v < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(' ');
    b.write(s[i]);
  }
  return b.toString();
}

/// Un petit billet dessiné, à la couleur de la monnaie de l'époque.
class _MiniNote extends StatelessWidget {
  const _MiniNote({required this.currency});

  final String currency;

  @override
  Widget build(BuildContext context) {
    final color = switch (currency) {
      'Z' => const Color(0xFF3E9B5B),
      'NZ' => const Color(0xFF7B6FC9),
      _ => const Color(0xFF4FA3D9),
    };
    final painted = Container(
      width: 26,
      height: 15,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 1),
      ),
      alignment: Alignment.center,
      child: Text(
        currency,
        style: const TextStyle(color: Colors.white, fontSize: 7.5, fontWeight: FontWeight.w900),
      ),
    );
    // Le vrai billet de l'époque quand on l'a ; sinon un petit billet dessiné.
    final file = switch (currency) {
      'NZ' => 'billet-1-nouveau-zaire-1993.jpg',
      'FC' => 'billet-1-franc-1997.jpg',
      _ => null,
    };
    if (file == null) return painted;
    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: Image.asset(
        'assets/notes/$file',
        width: 34,
        height: 17,
        fit: BoxFit.cover,
        cacheWidth: 100,
        errorBuilder: (_, _, _) => painted,
      ),
    );
  }
}

/// La cabine vue d'en haut : les sièges, le signal des ceintures, le chariot du repas.
class _CabinView extends StatelessWidget {
  const _CabinView({super.key, required this.cabin, required this.game});

  final CabinHud cabin;
  final ChachaGame game;

  @override
  Widget build(BuildContext context) {
    final c = cabin;
    final belts = c.mode == CabinMode.beltsAsk || c.mode == CabinMode.beltsFastening || c.mode == CabinMode.beltsDone;
    final done = c.mode == CabinMode.beltsDone || c.mode == CabinMode.served;
    // Le repas : pas de carte ni de menu, on regarde seulement à l'intérieur de l'avion.
    if (Vues3D.pret && (c.mode == CabinMode.serving || c.mode == CabinMode.served)) return _CabineOuverte(cabin: c);
    // Une petite carte de jeu, comme les autres messages : la cabine en miniature dessous.
    final (colors, edge) = c.mode == CabinMode.beltsAsk || c.mode == CabinMode.beltsPay
        ? (GamePanel.gold, GamePanel.goldEdge)
        : done
        ? (GamePanel.green, GamePanel.greenEdge)
        : (GamePanel.blue, GamePanel.blueEdge);
    return GamePanel(
      colors: colors,
      edge: edge,
      radius: 16,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
      child: SizedBox(
        width: 286,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _BeltSign(lit: c.mode != CabinMode.beltsAsk && belts, meal: !belts),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                          shadows: [Shadow(color: Color(0x55000000), offset: Offset(0, 1.5), blurRadius: 2)],
                        ),
                      ),
                      Text(
                        c.detail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (c.mode == CabinMode.beltsPay) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _PayButton(
                      label: 'Payer ${_cash(ChachaGame.beltsMoney)} ${game.hud.value?.currency ?? ''}',
                      enabled: game.money >= ChachaGame.beltsMoney,
                      onTap: () => game.payBelts(true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PayButton(
                      label: 'Payer ${ChachaGame.beltsPoints} points',
                      enabled: game.score >= ChachaGame.beltsPoints,
                      onTap: () => game.payBelts(false),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 6),
            SizedBox(
              height: Vues3D.pret ? 112 : 72,
              width: double.infinity,
              child: Vues3D.pret ? _CabinScene3D(cabin: c) : _CabinScene(cabin: c),
            ),
          ],
        ),
      ),
    );
  }
}

/// L'intérieur de l'avion pendant le service : l'image prend toute la place, le plat du jour est écrit en bas.
class _CabineOuverte extends StatelessWidget {
  const _CabineOuverte({required this.cabin});

  final CabinHud cabin;

  @override
  Widget build(BuildContext context) => Container(
    width: 340,
    height: 164,
    decoration: BoxDecoration(
      color: const Color(0xFF0B1B3A),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Colors.white, width: 2.5),
      boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 16, offset: Offset(0, 7))],
    ),
    clipBehavior: Clip.antiAlias,
    child: Stack(
      fit: StackFit.expand,
      children: [
        _CabinScene3D(cabin: cabin),
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
            decoration: const BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00000814), Color(0xD9000814)]),
            ),
            child: Text(
              cabin.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    ),
  );
}

class _PayButton extends StatelessWidget {
  const _PayButton({required this.label, required this.enabled, required this.onTap});

  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: enabled ? const Color(0xFFFFB86B) : const Color(0x33FFFFFF),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          enabled ? label : '$label · pas assez',
          style: TextStyle(
            color: enabled ? const Color(0xFF2A1600) : Colors.white54,
            fontSize: 12.5,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

/// Le voyant du plafond : une ceinture (ambre quand il faut l'allumer, vert une fois allumé), ou une assiette.
class _BeltSign extends StatelessWidget {
  const _BeltSign({required this.lit, required this.meal});

  final bool lit, meal;

  @override
  Widget build(BuildContext context) {
    final color = meal ? ChachaColors.yellow : (lit ? const Color(0xFF7CF0A6) : const Color(0xFFFFB86B));
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color, width: 1.5),
        boxShadow: [if (lit || meal) BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: 12)],
      ),
      child: Icon(meal ? Icons.restaurant_rounded : Icons.airline_seat_recline_normal_rounded, color: color, size: 17),
    );
  }
}

/// La première rangée de la cabine, en 3D : les ceintures se bouclent une à une, ou le repas arrive.
class _CabinScene3D extends StatefulWidget {
  const _CabinScene3D({required this.cabin});

  final CabinHud cabin;

  @override
  State<_CabinScene3D> createState() => _CabinScene3DState();
}

class _CabinScene3DState extends State<_CabinScene3D> with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();
  final _temps = Stopwatch()..start();

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(10),
    child: RepaintBoundary(
      child: CustomPaint(
        painter: VuePainter(
          (c, z) => Vues3D.rangee(c, z, _temps.elapsedMilliseconds / 1000, widget.cabin),
          repaint: _clock,
        ),
      ),
    ),
  );
}

/// La cabine vue de côté : les passagers illustrés à leur place ; celui qui n'est pas attaché tombe.
class _CabinScene extends StatefulWidget {
  const _CabinScene({required this.cabin});

  final CabinHud cabin;

  @override
  State<_CabinScene> createState() => _CabinSceneState();
}

class _CabinSceneState extends State<_CabinScene> {
  static const _people = PassengerKind.values;

  /// À chaque escale, d'autres passagers : l'ordre des sièges et les tenues changent.
  Widget _portrait(int seat, double size) {
    final crowd = ChachaGame.crowd;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: PassengerPainter(
          _people[(seat + crowd * 3) % _people.length],
          outfit: crowd == 0 ? 0 : 1 + (seat * 2 + crowd) % 6,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) {
      final c = widget.cabin;
      final w = box.maxWidth, h = box.maxHeight;
      final cols = math.max(5, (w / 46).floor());
      final cell = w / cols;
      final size = math.min(h * 0.9, cell * 1.05);
      final falling = c.mode == CabinMode.beltsPay;
      final shown = (falling ? c.seats + 1 : c.seats).clamp(1, cols);
      final faller = shown ~/ 2;
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(child: CustomPaint(painter: _CabinBackPainter(cols))),
            for (var i = 0; i < shown; i++)
              if (!falling || i != faller)
                Positioned(left: cell * (i + 0.5) - size / 2, bottom: -2, child: _portrait(i, size)),
            Positioned.fill(child: CustomPaint(painter: _CabinFrontPainter(c, cols, shown, size))),
            if (falling && c.progress < 1)
              // Celui qui n'était pas attaché : secoué vers le haut, puis il bascule dans l'allée.
              Positioned(
                left: cell * (faller + 0.5) - size / 2 + cell * 0.7 * c.progress,
                bottom:
                    -2 +
                    (c.progress < 0.22 ? c.progress * 70 : 15.4 - math.pow((c.progress - 0.22) / 0.78, 2) * h * 1.3),
                child: Transform.rotate(angle: c.progress * 2.5, child: _portrait(faller, size)),
              ),
          ],
        ),
      );
    },
  );
}

/// Le décor : les hublots, les sièges, le sol.
class _CabinBackPainter extends CustomPainter {
  _CabinBackPainter(this.cols);

  final int cols;

  @override
  void paint(Canvas c, Size s) {
    c.drawRect(
      Offset.zero & s,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF1EADB), Color(0xFFD5CBB6)],
        ).createShader(Offset.zero & s),
    );
    final cell = s.width / cols;
    for (var i = 0; i < cols; i++) {
      final w = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cell * i, s.height * 0.26), width: cell * 0.26, height: s.height * 0.26),
        const Radius.circular(8),
      );
      c.drawRRect(w, Paint()..color = const Color(0xFF7CC4F2));
      c.drawRRect(
        w,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0xFFB8AE98),
      );
    }
    c.drawRect(Rect.fromLTWH(0, s.height * 0.9, s.width, s.height * 0.1), Paint()..color = const Color(0xFF34404F));
    for (var i = 0; i < cols; i++) {
      final seat = Rect.fromCenter(
        center: Offset(cell * (i + 0.5), s.height * 0.62),
        width: cell * 0.8,
        height: s.height * 0.8,
      );
      c.drawRRect(
        RRect.fromRectAndRadius(seat, const Radius.circular(12)),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2A70BD), Color(0xFF143F75)],
          ).createShader(seat),
      );
    }
  }

  @override
  bool shouldRepaint(_CabinBackPainter old) => old.cols != cols;
}

/// Ce qui passe devant les passagers : les ceintures qui se bouclent, les plateaux, le chariot.
class _CabinFrontPainter extends CustomPainter {
  _CabinFrontPainter(this.cabin, this.cols, this.shown, this.size);

  final CabinHud cabin;
  final int cols, shown;
  final double size;

  @override
  void paint(Canvas c, Size s) {
    final mode = cabin.mode;
    final cell = s.width / cols;
    for (var i = 0; i < shown; i++) {
      final x = cell * (i + 0.5);
      final order = i / cols;
      if (mode == CabinMode.beltsFastening || mode == CabinMode.beltsDone) {
        final k = ((cabin.progress - order * 0.8) * 5).clamp(0.0, 1.0);
        if (k > 0.3) {
          final from = Offset(x - size * 0.34, s.height - size * 0.3);
          final to = Offset(x + size * 0.28, s.height - size * 0.01);
          c.drawLine(
            from,
            Offset.lerp(from, to, k)!,
            Paint()
              ..color = const Color(0xFF20262E)
              ..strokeWidth = size * 0.055,
          );
          if (k >= 1) {
            c.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromCenter(center: Offset.lerp(from, to, 0.62)!, width: size * 0.13, height: size * 0.075),
                const Radius.circular(2),
              ),
              Paint()..color = const Color(0xFFC9CED6),
            );
          }
        }
      }
      if ((mode == CabinMode.serving || mode == CabinMode.served) && order < cabin.progress) {
        // La tablette dépliée : un gobelet et une petite tasse fumante.
        final y = s.height * 0.86;
        final tray = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, y), width: cell * 0.62, height: s.height * 0.045),
          const Radius.circular(1.5),
        );
        c.drawRRect(tray, Paint()..color = const Color(0xFF8C95A3));
        final cup = Path()
          ..moveTo(x - cell * 0.2, y - s.height * 0.02)
          ..lineTo(x - cell * 0.17, y - s.height * 0.12)
          ..lineTo(x - cell * 0.07, y - s.height * 0.12)
          ..lineTo(x - cell * 0.04, y - s.height * 0.02)
          ..close();
        c.drawPath(cup, Paint()..color = Colors.white);
        c.drawRect(
          Rect.fromLTWH(x - cell * 0.165, y - s.height * 0.115, cell * 0.09, s.height * 0.03),
          Paint()..color = const Color(0xFF7CC4F2),
        );
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x + cell * 0.04, y - s.height * 0.09, cell * 0.13, s.height * 0.07),
            const Radius.circular(2),
          ),
          Paint()..color = const Color(0xFFF4EFE6),
        );
        c.drawCircle(
          Offset(x + cell * 0.19, y - s.height * 0.055),
          s.height * 0.022,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = const Color(0xFFF4EFE6),
        );
      }
    }
    if (mode == CabinMode.serving) _trolley(c, s, cabin.progress * s.width + size * 0.3);
  }

  /// Le chariot de l'hôtesse : un caisson en métal brossé, ses tiroirs, les bouteilles et la cafetière dessus.
  void _trolley(Canvas c, Size s, double x) {
    final h = s.height * 0.5, w = h * 0.62;
    final body = Rect.fromLTWH(x, s.height * 0.9 - h, w, h - s.height * 0.04);
    c.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(2.5)),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFE3E7EC), Color(0xFFAEB6C1), Color(0xFF8E97A3)],
          stops: [0, 0.55, 1],
        ).createShader(body),
    );
    final line = Paint()
      ..color = const Color(0xFF6F7884)
      ..strokeWidth = 0.8;
    for (var i = 1; i < 3; i++) {
      final y = body.top + body.height * i / 3;
      c.drawLine(Offset(body.left + 2, y), Offset(body.right - 2, y), line);
    }
    c.drawRect(Rect.fromLTWH(body.left, body.top, 2.5, body.height), Paint()..color = const Color(0xFFCE1021));
    for (final wx in [body.left + w * 0.2, body.right - w * 0.2]) {
      c.drawCircle(Offset(wx, s.height * 0.9), s.height * 0.035, Paint()..color = const Color(0xFF20262E));
    }
    // Dessus : une bouteille d'eau, la cafetière.
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(body.left + w * 0.14, body.top - h * 0.34, w * 0.2, h * 0.34),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xCC7CC4F2),
    );
    final pot = Path()
      ..moveTo(body.left + w * 0.5, body.top)
      ..lineTo(body.left + w * 0.56, body.top - h * 0.28)
      ..lineTo(body.left + w * 0.84, body.top - h * 0.28)
      ..lineTo(body.left + w * 0.9, body.top)
      ..close();
    c.drawPath(pot, Paint()..color = const Color(0xFF3A3F47));
    // La vapeur du café.
    final steam = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.7);
    c.drawArc(Rect.fromLTWH(body.left + w * 0.62, body.top - h * 0.5, w * 0.14, h * 0.2), 1.6, 3, false, steam);
  }

  @override
  bool shouldRepaint(_CabinFrontPainter old) => old.cabin != cabin || old.shown != shown || old.size != size;
}

/// Le repas à bord : on fait glisser les plats, on en choisit plusieurs, puis on sert.
class _MealView extends StatefulWidget {
  const _MealView({super.key, required this.offer, required this.game});

  final MealOffer offer;
  final ChachaGame game;

  @override
  State<_MealView> createState() => _MealViewState();
}

class _MealViewState extends State<_MealView> {
  final _food = <String>{};

  void _toggle(Set<String> set, String v) => setState(() {
    if (!set.remove(v)) set.add(v);
  });

  void _serve() {
    final food = _food.toList();
    widget.game.serveMeal(food.first, food.skip(1).join(', '));
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.offer;
    final items = o.food, chosen = _food;
    return Glass(
      tint: const Color(0xB3001A40),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${o.number == 1 ? 'REPAS À BORD' : '${o.number}E REPAS À BORD'} · ${o.passengers} PASSAGERS',
              style: const TextStyle(
                color: ChachaColors.yellow,
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              o.number == 1
                  ? 'Il est temps de servir vos passagers'
                  : 'C\'est l\'heure du ${o.number == 2 ? 'deuxième' : '${o.number}e'} repas : vos passagers ont faim',
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
            ),
            Text(
              o.short
                  ? 'Aujourd\'hui, on n\'a que ça · touche plusieurs plats pour les choisir'
                  : 'Fais glisser les images · touche plusieurs plats pour les choisir',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 150,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, i) => _MealCard(
                  name: items[i],
                  index: i,
                  selected: chosen.contains(items[i]),
                  onTap: () => _toggle(chosen, items[i]),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    chosen.isEmpty ? 'Rien de choisi pour le moment' : chosen.join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (o.canRefuse)
                  GlassButton(
                    onTap: widget.game.refuseMeal,
                    tint: const Color(0x33FFFFFF),
                    child: const Text('Boko lia te', style: TextStyle(fontSize: 15)),
                  ),
                const SizedBox(width: 8),
                GlassButton(
                  onTap: chosen.isEmpty ? null : _serve,
                  tint: const Color(0xCCCE1021),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.room_service_rounded, color: Colors.white, size: 18),
                      SizedBox(width: 8),
                      Text('Servir', style: TextStyle(fontSize: 15)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Une image du menu : elle arrive en glissant, grossit quand on la choisit.
class _MealCard extends StatelessWidget {
  const _MealCard({required this.name, required this.index, required this.selected, required this.onTap});

  final String name;
  final int index;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final photo = mealPhotos[name]!;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 300 + math.min(index, 6) * 70),
      curve: Curves.easeOutBack,
      builder: (_, v, child) => Transform.translate(offset: Offset((1 - v) * 40, 0), child: child),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedScale(
          scale: selected ? 1 : 0.92,
          duration: const Duration(milliseconds: 200),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 122,
            decoration: BoxDecoration(
              color: const Color(0xFF0D2547),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? ChachaColors.yellow : const Color(0x33FFFFFF),
                width: selected ? 3 : 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                Column(
                  children: [
                    Expanded(
                      child: Image.asset(
                        'assets/meals/$photo',
                        fit: BoxFit.cover,
                        width: double.infinity,
                        cacheWidth: 300,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                if (selected)
                  const Positioned(
                    top: 5,
                    right: 5,
                    child: CircleAvatar(
                      radius: 11,
                      backgroundColor: ChachaColors.yellow,
                      child: Icon(Icons.check_rounded, size: 16, color: Colors.black),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// La pause : le vol attend ; on règle la musique, les sons et les vibrations.
class _PauseView extends StatelessWidget {
  const _PauseView({
    required this.onResume,
    required this.onGuide,
    required this.onHome,
    this.standing,
    this.year = 1960,
    this.passed = 0,
  });

  final VoidCallback onResume, onGuide, onHome;

  /// Ma place au classement (pas en duel), l'année du vol en cours, et les pilotes déjà dépassés pendant ce vol.
  final Future<Standing?>? standing;
  final double year;
  final int passed;

  @override
  Widget build(BuildContext context) {
    Widget toggle(ValueNotifier<bool> which, IconData on, IconData off, String label) => ValueListenableBuilder(
      valueListenable: which,
      builder: (_, v, _) => GlassButton(
        onTap: () => saveSwitch(which, !v),
        tint: v ? const Color(0xFF22B45A) : const Color(0x22FFFFFF),
        radius: 999,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(v ? on : off, color: Colors.white, size: 18),
            const SizedBox(width: 6),
            Text(label, style: const TextStyle(fontSize: 13)),
          ],
        ),
      ),
    );
    final menu = GamePanel(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.pause_circle_rounded, color: ChachaColors.yellow, size: 30),
              SizedBox(width: 8),
              Text(
                'Pause',
                style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          Text(
            'Le vol t\'attend. Reprends quand tu veux.',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              toggle(musicOn, Icons.music_note_rounded, Icons.music_off_rounded, 'Musique'),
              toggle(soundsOn, Icons.volume_up_rounded, Icons.volume_off_rounded, 'Sons'),
              toggle(vibrationsOn, Icons.vibration_rounded, Icons.mobile_off_rounded, 'Vibrations'),
            ],
          ),
          const SizedBox(height: 14),
          GlassButton(
            onTap: onResume,
            tint: const Color(0xFF22B45A),
            radius: 999,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 11),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.play_arrow_rounded, color: Colors.white, size: 24),
                SizedBox(width: 6),
                Text('Reprendre le vol', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GlassButton(
                onTap: onGuide,
                radius: 999,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.menu_book_rounded, size: 18),
                    SizedBox(width: 6),
                    Text('Guide', style: TextStyle(fontSize: 13.5)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              GlassButton(
                onTap: onHome,
                radius: 999,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.home_rounded, size: 18),
                    SizedBox(width: 6),
                    Text('Accueil', style: TextStyle(fontSize: 13.5)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
    return ColoredBox(
      color: const Color(0x99000814),
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            menu,
            if (standing case final f?)
              FutureBuilder<Standing?>(
                future: f,
                builder: (_, snap) => snap.data == null || snap.data!.total == 0
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(left: 14),
                        child: _PlaceCard(standing: snap.data!, year: year, passed: passed),
                      ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Dans la pause : ma place au classement, les pilotes juste devant moi, et combien d'années pour les dépasser.
class _PlaceCard extends StatelessWidget {
  const _PlaceCard({required this.standing, required this.year, required this.passed});

  final Standing standing;
  final double year;
  final int passed;

  static String _place(int n) => n == 1 ? '1er' : '${n}e';

  static String _n(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ' ');

  @override
  Widget build(BuildContext context) {
    final s = standing;
    final now = year.floor();
    final ahead = s.ahead;
    // Le premier pilote pas encore dépassé pendant ce vol.
    final next = [
      for (final a in ahead)
        if (a.arrived || now <= a.year) a,
    ].firstOrNull;
    final mine = medalFor(s.bestYear, s.wins);
    return SizedBox(
      width: 250,
      child: GamePanel(
        colors: GamePanel.green,
        edge: GamePanel.greenEdge,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                MedalIcon(mine, size: 34),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'MA PLACE',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: _place(s.rank)),
                          TextSpan(text: ' / ${_n(s.total)}', style: const TextStyle(fontSize: 13)),
                        ],
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        height: 1.05,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                if (passed > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5A800),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: Text(
                      '+$passed ↑',
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900),
                    ),
                  ),
              ],
            ),
            if (ahead.isNotEmpty) ...[
              const SizedBox(height: 8),
              for (final a in ahead.reversed)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFF0A4D24),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          _place(a.place),
                          style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w900),
                        ),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          a.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900),
                        ),
                      ),
                      Text(
                        !a.arrived && now > a.year ? 'dépassé ✓' : (a.arrived ? '2027' : '${a.year}'),
                        style: TextStyle(
                          color: !a.arrived && now > a.year ? const Color(0xFFFFF3B0) : Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 8),
            Text(
              s.rank == 1
                  ? 'Tu es en tête : garde ta place !'
                  : next == null
                  ? (ahead.isEmpty
                        ? 'Vole plus loin pour monter au classement.'
                        : 'Tu as dépassé tout le monde devant toi. Continue !')
                  : next.arrived
                  ? 'Arrive à Kinshasa en 2027 pour dépasser ${next.name}.'
                  : 'Encore ${next.year + 1 - now} an${next.year + 1 - now > 1 ? 's' : ''} pour dépasser ${next.name} !',
              style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w800, height: 1.25),
            ),
          ],
        ),
      ),
    );
  }
}
