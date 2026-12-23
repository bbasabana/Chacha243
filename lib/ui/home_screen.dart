import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../app_state.dart';
import '../data/aircraft_types.dart';
import '../data/eras.dart';
import '../game/app_update.dart';
import '../game/checkpoint.dart';
import '../game/music.dart';
import '../game/scenery.dart';
import '../game/telemetry.dart';
import '../painting/aircraft_painter.dart';
import '../trois_d/vues.dart';
import '../painting/flag_painter.dart';
import '../theme/chacha_colors.dart';
import 'about_screen.dart';
import 'game_screen.dart';
import 'duel_screen.dart';
import 'glass.dart';
import 'hangar_screen.dart';
import '../game/screen_widget.dart';
import 'journey_screen.dart';
import 'ranking_screen.dart';
import 'share_card.dart';
import 'soft_dialog.dart';
import 'timeline_screen.dart';
import 'top_pilots.dart';
import 'widget_offer.dart';

/// L'accueil : l'avion dessine la diagonale du drapeau dans le ciel, comme sur l'icône.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(vsync: this, duration: const Duration(seconds: 30))..repeat();
  Checkpoint? _saved;

  /// Les dix meilleurs pilotes qui défilent à l'ouverture ; null quand ils sont passés.
  List<TopPilot>? _top;

  /// La place du pilote, qui reste affichée après les dix meilleurs.
  Standing? _me;

  @override
  void initState() {
    super.initState();
    _loadSaved();
    ScreenWidget.opened.addListener(_shortcut);
    if (ScreenWidget.opened.value != null) WidgetsBinding.instance.addPostFrameCallback((_) => _shortcut());
    // « Indépendance Cha Cha » à l'ouverture du jeu ; elle s'arrête au décollage.
    Music.instance.play('chacha', loop: true);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Une nouvelle version sur le Play Store : dès l'ouverture, Google l'installe sans quitter le jeu.
      // Si le pilote ferme l'écran de Google, il revient à la prochaine ouverture : tout le monde finit à jour.
      if (await AppUpdate.due() && mounted && !await AppUpdate.start() && mounted) await showUpdateDialog(context);
      if (pilotName.value == null) await _askName();
      if (mounted && !kIsWeb) await _showNews();
      // Puis les meilleurs pilotes défilent, pour donner envie de les battre.
      if (!mounted || kIsWeb) return;
      final best = Telemetry.top();
      final me = await Telemetry.standing();
      final top = await best;
      if (mounted && top.isNotEmpty) {
        setState(() {
          _top = top;
          _me = me;
        });
      }
    });
  }

  Future<void> _askName() async {
    final name = await showDialog<String>(
      context: context,
      barrierDismissible: pilotName.value != null,
      builder: (_) => const _NameDialog(),
    );
    if (name != null && name.isNotEmpty) {
      await savePilotName(name);
      // Le nouveau nom part aussi au classement.
      if (!kIsWeb) Telemetry.hello();
    }
  }

  /// Le message envoyé à tous les pilotes depuis le tableau de bord : le champion, les récompenses.
  Future<void> _showNews() async {
    final n = await Telemetry.news();
    if (n == null || !mounted) return;
    await showDialog<void>(context: context, builder: (_) => _NewsDialog(n));
    await Telemetry.newsSeen(n.id);
  }

  void _volume() => showDialog<void>(context: context, builder: (_) => const _VolumeDialog());

  Future<void> _loadSaved() async {
    final cp = await Checkpoint.load();
    if (mounted) setState(() => _saved = cp);
  }

  @override
  void dispose() {
    ScreenWidget.opened.removeListener(_shortcut);
    _clock.dispose();
    super.dispose();
  }

  /// Le joueur a ouvert le jeu par un raccourci de l'icône ou par le widget.
  Future<void> _shortcut() async {
    final what = ScreenWidget.opened.value;
    if (what == null || !mounted) return;
    // En plein vol, on ne coupe pas la partie.
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    ScreenWidget.opened.value = null;
    final cp = _saved ?? await Checkpoint.load();
    if (!mounted) return;
    switch (what) {
      case 'parcours':
        _saved = cp;
        await _journey();
      case 'decoller':
        await _play();
      case 'duel':
        await Navigator.of(context).push(_fade(const DuelScreen()));
      default:
        await _play(from: cp != null && cp.money >= 0 ? cp : null);
    }
  }

  /// L'année la plus loin atteinte : le point de reprise, ou le meilleur vol.
  double get _reached => _saved?.year ?? flights.value.fold<double>(1960, (m, f) => math.max(m, f.year));

  Future<void> _play({Checkpoint? from}) async {
    await Music.instance.stop();
    if (!mounted) return;
    final before = _reached;
    await Navigator.of(context).push(_fade(GameScreen(type: selectedAircraft.value, resume: from)));
    await _loadSaved();
    Music.instance.play('chacha', loop: true);
    // Après le premier vol, une seule fois : poser le widget du jeu sur l'écran d'accueil (Android).
    final offered = mounted && !kIsWeb && await offerHomeWidget(context, year: _saved?.year ?? 1960);
    // Après certains vols, le parcours s'ouvre tout seul pour montrer où l'on en est ; on le ferme d'un geste.
    if (!offered && mounted && await JourneyScreen.dueAfterFlight(before, _reached)) {
      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) await _journey(afterFlight: true);
    }
  }

  void _hangar() => Navigator.of(context).push(_fade(const HangarScreen()));

  /// Le parcours : où en est le pilote, de 1960 à 2027, et ce qu'il débloque en continuant.
  Future<void> _journey({bool afterFlight = false}) async {
    final seen = await Checkpoint.loadSeen();
    if (!mounted) return;
    final cp = _saved;
    final reached = _reached;
    await Navigator.of(context).push(
      _fade(
        JourneyScreen(
          reached: reached,
          seen: seen,
          afterFlight: afterFlight,
          onPlay: cp != null && cp.money >= 0
              ? () {
                  Navigator.of(context).pop();
                  _play(from: cp);
                }
              : null,
        ),
      ),
    );
  }

  static PageRoute<void> _fade(Widget page) => PageRouteBuilder(
    transitionDuration: const Duration(milliseconds: 600),
    pageBuilder: (_, _, _) => page,
    transitionsBuilder: (_, a, _, child) => FadeTransition(
      opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
      child: ScaleTransition(scale: Tween(begin: 1.04, end: 1.0).animate(a), child: child),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          ValueListenableBuilder(
            valueListenable: selectedAircraft,
            builder: (_, type, _) => AnimatedBuilder(
              animation: _clock,
              builder: (_, _) => CustomPaint(painter: _HomeSky(_clock.value * 30, type)),
            ),
          ),
          SafeArea(
            // Dessiné pour au moins 800 × 360 points : sur un écran plus petit (iPhone avec son îlot,
            // petit Android), l'accueil entier se réduit d'un bloc au lieu de déborder.
            child: LayoutBuilder(
              builder: (_, box) {
                final w = math.max(box.maxWidth, 800.0), h = math.max(box.maxHeight, 360.0);
                return FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.bottomLeft,
                  child: SizedBox(width: w, height: h, child: _content()),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _content() {
    return Stack(
      children: [
        Positioned.fill(child: _main()),
        // La fiche de l'avion en bas à droite : le haut reste au ciel et à l'avion, qui se voit en entier.
        Positioned(
          bottom: 24,
          right: 22,
          child: ValueListenableBuilder(
            valueListenable: selectedAircraft,
            builder: (_, type, _) => GestureDetector(
              onTap: _hangar,
              child: Glass(
                radius: 22,
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                child: SizedBox(
                  width: 190,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text('TON AVION', style: _label),
                          const Spacer(),
                          Icon(Icons.chevron_right_rounded, color: Colors.white.withValues(alpha: 0.6), size: 18),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${type.maker} ${type.name}',
                        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Au Congo : ${type.inCongo}',
                        style: const TextStyle(color: ChachaColors.yellow, fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${type.seats} passagers',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12.5),
                      ),
                      const SizedBox(height: 10),
                      _Bar('Vitesse', type.speed),
                      _Bar('Maniabilité', type.handling),
                      _Bar('Réservoir', type.tank),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_top case final top?)
          Positioned(
            top: 14,
            left: 22,
            child: TopPilotsTicker(
              top,
              me: _me,
              onOpen: () => Navigator.of(context).push(_fade(const RankingScreen())),
              onDone: () => setState(() => _top = null),
            ),
          ),
        Positioned(
          top: 14,
          right: 22,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Inviter un ami : une image du jeu, le numéro de duel du pilote et le lien du jeu.
              if (!kIsWeb) ...[
                _Pill(
                  icon: Icons.share_rounded,
                  iconColor: const Color(0xFF7CF0A6),
                  tooltip: 'Inviter un ami',
                  onTap: () => showShare(context, const ShareInfo.invite()),
                ),
                const SizedBox(width: 8),
              ],
              _Pill(
                icon: Icons.menu_book_rounded,
                tooltip: 'Les dates',
                onTap: () => Navigator.of(context).push(_fade(const TimelineScreen())),
              ),
              const SizedBox(width: 8),
              _Pill(
                icon: Icons.favorite_rounded,
                iconColor: const Color(0xFFFF8A9B),
                tooltip: 'À propos',
                onTap: () => Navigator.of(context).push(_fade(const AboutScreen())),
              ),
              const SizedBox(width: 8),
              ListenableBuilder(
                listenable: Listenable.merge([musicOn, soundsOn, vibrationsOn]),
                builder: (_, _) => _Pill(
                  icon: musicOn.value || soundsOn.value ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                  tooltip: 'Le son',
                  onTap: _volume,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _main() {
    return Padding(
      // À droite, la place de la fiche de l'avion : les boutons ne la touchent jamais.
      padding: const EdgeInsets.fromLTRB(32, 24, 260, 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ValueListenableBuilder(
                  valueListenable: pilotName,
                  builder: (_, name, _) => name == null
                      ? const SizedBox.shrink()
                      : GestureDetector(
                          onTap: _askName,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Glass(
                              radius: 14,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ValueListenableBuilder(
                                    valueListenable: pilotPhoto,
                                    builder: (_, photo, _) => photo == null
                                        ? const Icon(Icons.badge_rounded, color: ChachaColors.yellow, size: 18)
                                        : CircleAvatar(radius: 13, backgroundImage: MemoryImage(photo)),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      'PiloPilo $name · ${pilotRank(missionsDone.value)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  // Le nom et la photo se changent ici, à tout moment.
                                  const Icon(Icons.edit_rounded, color: Colors.white70, size: 16),
                                  const SizedBox(width: 3),
                                  const Text('Nom et photo', style: TextStyle(color: Colors.white70, fontSize: 12)),
                                ],
                              ),
                            ),
                          ),
                        ),
                ),
                // Un championnat ouvert depuis le tableau de bord : son nom, son prix, sa date de fin.
                ValueListenableBuilder(
                  valueListenable: Telemetry.championship,
                  builder: (_, ch, _) => ch == null
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Glass(
                            radius: 14,
                            tint: const Color(0x40F7D618),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            child: Text(
                              '🏆 ${ch.title}${ch.prize.isEmpty ? '' : ' · prix ${ch.prize}'} · '
                              '${ch.first ? 'le premier' : 'le plus rapide'} jusqu\'en 2027 gagne'
                              '${ch.ends == null ? '' : ' · jusqu\'au ${ch.ends!.day}/${ch.ends!.month}'}',
                              style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                ),
                const _Title(),
                const SizedBox(height: 10),
                Text(
                  "Pilote l'avion du Congo, de l'Indépendance à aujourd'hui.",
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontSize: 17,
                    fontWeight: FontWeight.w500,
                    shadows: const [Shadow(color: Color(0x40001433), blurRadius: 6)],
                  ),
                ),
                const SizedBox(height: 12),
                // Une seule rangée : les boutons de vol et le Menu. Touché, le Menu fait place au hangar,
                // au classement et au duel, à la même hauteur ; la croix ramène les boutons de vol.
                // Sur un écran plus étroit (ou une police de téléphone plus large), la rangée se réduit d'un bloc :
                // le bouton Menu reste toujours à côté des autres, jamais caché sous la fiche de l'avion.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: _Deck(
                    buttons: [
                      // Une reprise en dette n'est pas possible : il faut recommencer et récolter.
                      if (_saved case final cp? when cp.money >= 0)
                        _Pill(
                          icon: Icons.play_arrow_rounded,
                          label: 'Continuer',
                          sub: 'Reprendre en ${cp.year.floor()}',
                          primary: true,
                          onTap: () => _play(from: cp),
                        ),
                      _Pill(
                        icon: Icons.flight_takeoff_rounded,
                        label: _saved == null ? 'Décoller' : 'Recommencer',
                        sub: '30 juin 1960',
                        primary: _saved == null,
                        onTap: _play,
                      ),
                    ],
                    items: [
                      _Pill(
                        icon: Icons.route_rounded,
                        label: 'Parcours',
                        tall: true,
                        iconColor: const Color(0xFF7CF0A6),
                        onTap: _journey,
                      ),
                      _Pill(icon: Icons.warehouse_rounded, label: 'Hangar', tall: true, onTap: _hangar),
                      if (!kIsWeb)
                        _Pill(
                          icon: Icons.workspace_premium_rounded,
                          label: 'Classement',
                          tall: true,
                          iconColor: ChachaColors.yellow,
                          onTap: () => Navigator.of(context).push(_fade(const RankingScreen())),
                        ),
                      if (!kIsWeb)
                        _Pill(
                          icon: Icons.sports_score_rounded,
                          label: 'Duel',
                          tall: true,
                          accent: true,
                          onTap: () => Navigator.of(context).push(_fade(const DuelScreen())),
                        ),
                    ],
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

/// Un bouton de l'accueil en verre : un voile bleu nuit léger, un reflet clair et un liseré, sans aucune ombre.
/// Le principal reste rouge, plus franc qu'avant pour se lire aussi sur la bande rouge du drapeau.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.icon,
    this.label,
    this.sub,
    this.onTap,
    this.primary = false,
    this.accent = false,
    this.iconColor = Colors.white,
    this.tooltip,
    this.wide = true,
    this.tall = false,
  });

  final IconData icon;
  final String? label, sub, tooltip;
  final VoidCallback? onTap;
  final bool primary, accent;
  final Color iconColor;

  /// [wide] : un grand bouton garde sa largeur de bouton de vol. [tall] : un bouton rond, sans texte,
  /// aussi haut qu'un grand bouton pour s'aligner avec lui.
  final bool wide, tall;

  @override
  Widget build(BuildContext context) {
    final big = sub != null;
    // Dans le menu, l'icône au-dessus du mot : quatre boutons tiennent à côté de la fiche de l'avion.
    final stacked = tall && label != null;
    final button = GlassButton(
      onTap: onTap,
      tint: primary ? const Color(0xFFCE1021) : (accent ? ChachaColors.yellow : ChachaColors.glassFill),
      radius: stacked ? 20 : 999,
      padding: stacked
          ? const EdgeInsets.fromLTRB(14, 7, 14, 6)
          : tall
          ? const EdgeInsets.symmetric(horizontal: 14, vertical: 14)
          : EdgeInsets.symmetric(horizontal: label == null ? 12 : (big ? (wide ? 26 : 20) : 18), vertical: 9),
      child: stacked
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: iconColor, size: 24),
                const SizedBox(height: 2),
                Text(label!, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, height: 1.1)),
              ],
            )
          : ConstrainedBox(
              constraints: BoxConstraints(minWidth: big && wide ? 200 : 0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: iconColor, size: big || tall ? 26 : (label == null ? 22 : 20)),
                  if (label != null) ...[
                    SizedBox(width: big ? (wide ? 14 : 10) : 8),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label!,
                          style: TextStyle(fontSize: big ? 17 : 14.5, fontWeight: FontWeight.w900, height: 1.1),
                        ),
                        if (sub != null)
                          Text(
                            sub!,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

/// La rangée de boutons de l'accueil. Fermée : les boutons de vol et le Menu, comme Continuer et Recommencer.
/// Touché, le Menu chasse les boutons de vol vers la gauche ; à leur place jaillissent le hangar, le classement
/// et le duel, l'un après l'autre, avec un rebond. La croix fait le chemin inverse. Rien ne bouge autour :
/// la rangée garde sa hauteur, le titre et l'avion restent où ils sont.
class _Deck extends StatefulWidget {
  const _Deck({required this.buttons, required this.items});

  final List<Widget> buttons, items;

  @override
  State<_Deck> createState() => _DeckState();
}

class _DeckState extends State<_Deck> with SingleTickerProviderStateMixin {
  late final _open = AnimationController(vsync: this, duration: const Duration(milliseconds: 680));

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  void _toggle() => _open.isForwardOrCompleted ? _open.reverse() : _open.forward();

  @override
  Widget build(BuildContext context) {
    // Avec un seul bouton de vol, le Menu prend sa forme de grand bouton ; avec deux, il se fait rond.
    final roomy = widget.buttons.length < 2;
    return AnimatedBuilder(
      animation: _open,
      builder: (_, _) {
        final v = _open.value;
        final away = Curves.easeInCubic.transform((v / 0.4).clamp(0.0, 1.0));
        return Stack(
          alignment: Alignment.centerLeft,
          children: [
            if (away < 1)
              IgnorePointer(
                ignoring: v > 0,
                child: Opacity(
                  opacity: 1 - away,
                  child: Transform.translate(
                    offset: Offset(-36 * away, 0),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final b in widget.buttons) Padding(padding: const EdgeInsets.only(right: 12), child: b),
                        _Pill(
                          icon: Icons.apps_rounded,
                          label: roomy ? 'Menu' : null,
                          sub: roomy ? 'Hangar · Classement · Duel' : null,
                          wide: false,
                          tall: !roomy,
                          tooltip: roomy ? null : 'Hangar · Classement · Duel',
                          onTap: _toggle,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            if (v > 0)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // La croix arrive en tournant d'un quart de tour.
                  Opacity(
                    opacity: (v * 3).clamp(0.0, 1.0),
                    child: Transform.rotate(
                      angle: (1 - Curves.easeOutBack.transform(v)) * -math.pi / 2,
                      child: _Pill(
                        icon: Icons.close_rounded,
                        accent: true,
                        tall: true,
                        onTap: _toggle,
                        tooltip: 'Fermer',
                      ),
                    ),
                  ),
                  for (var i = 0; i < widget.items.length; i++) _item(i, v),
                ],
              ),
          ],
        );
      },
    );
  }

  /// Chaque bouton arrive de la droite, d'où était le Menu, un peu après le précédent, et se pose en rebondissant.
  Widget _item(int i, double v) {
    final start = 0.18 + i * 0.14, end = math.min(1.0, start + 0.52);
    final bounce = Interval(start, end, curve: Curves.easeOutBack).transform(v);
    final shown = Interval(start, end, curve: Curves.easeOut).transform(v);
    return Opacity(
      opacity: shown,
      child: Transform.translate(
        offset: Offset(90 * (1 - bounce), 0),
        child: Transform.scale(
          scale: 0.6 + 0.4 * bounce,
          child: Padding(padding: const EdgeInsets.only(left: 12), child: widget.items[i]),
        ),
      ),
    );
  }
}

/// Une jauge de l'avion : vitesse, maniabilité, réservoir.
class _Bar extends StatelessWidget {
  const _Bar(this.label, this.value);

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          SizedBox(
            width: 78,
            child: Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 11.5)),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Stack(
                children: [
                  Container(height: 6, color: const Color(0x33FFFFFF)),
                  FractionallySizedBox(
                    widthFactor: value.clamp(0.05, 1.0),
                    child: Container(
                      height: 6,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(colors: [ChachaColors.yellow, ChachaColors.red]),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

const _label = TextStyle(color: Color(0xCCFFFFFF), fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.6);

class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Text(
          'Chacha',
          style: TextStyle(
            color: Colors.white,
            fontSize: 64,
            height: 1,
            fontWeight: FontWeight.w900,
            letterSpacing: -2,
            shadows: [Shadow(color: Color(0x33001433), blurRadius: 8, offset: Offset(0, 2))],
          ),
        ),
        const SizedBox(width: 6),
        Glass(
          radius: 16,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          tint: const Color(0x66F7D618),
          child: const Text(
            '243',
            style: TextStyle(color: Colors.white, fontSize: 40, height: 1.1, fontWeight: FontWeight.w900),
          ),
        ),
      ],
    );
  }
}

class _HomeSky extends CustomPainter {
  _HomeSky(this.t, this.type);

  final double t;
  final AircraftType type;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [ChachaColors.skyLight, ChachaColors.sky, ChachaColors.skyDeep],
          stops: [0, 0.55, 1],
        ).createShader(rect),
    );
    final unit = h / 420;
    final en3D = Vues3D.pret && Ouverture3D.avionsPrets([(type, airlineAt(2025).livery, 1)], math.min(w * 0.36, h * 0.8));
    for (var i = 0; i < 7 && !en3D; i++) {
      final speed = 8 + i * 5.0;
      final x = (w + 300) - ((t * speed + i * 260) % (w + 600));
      Scenery.cloud(canvas, Offset(x, h * (0.12 + (i * 0.13) % 0.8)), unit * (14 + (i * 7) % 20));
    }

    // L'étoile du drapeau
    final star = Offset(w * 0.14, h * 0.2);
    Scenery.glow(canvas, star, h * 0.02, ChachaColors.yellow);
    if (!en3D) canvas.drawPath(FlagPainter.starPath(star, h * 0.09), Paint()..color = ChachaColors.yellow);

    // La traînée dessine la diagonale du drapeau jusqu'à l'avion
    final bob = math.sin(t * 1.2) * h * 0.015;
    final plane = Offset(w * 0.6, h * 0.36 + bob);
    final angle = -math.atan2(h * 0.62, w * 0.7);
    final from = Offset(plane.dx - w * 0.9, plane.dy + w * 0.9 * math.tan(-angle));
    for (final (color, width) in [(ChachaColors.yellow, h * 0.2), (ChachaColors.red, h * 0.15)]) {
      canvas.drawLine(
        from,
        plane,
        Paint()
          ..color = color
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.drawLine(
      from + Offset(0, -h * 0.045),
      plane + Offset(-h * 0.08, -h * 0.045),
      Paint()
        ..color = const Color(0x40FFFFFF)
        ..strokeWidth = h * 0.025
        ..strokeCap = StrokeCap.round,
    );

    final len = math.min(w * 0.36, h * 0.8);
    final centre = Offset(plane.dx + len * 0.2, plane.dy - len * 0.05);
    if (en3D) {
      Ouverture3D.accueil(canvas, size, t, (type, airlineAt(2025).livery, 1), centre, math.min(w * 0.36, h * 0.8), angle * 0.9, star);
    } else {
      canvas.save();
      canvas.translate(centre.dx, centre.dy);
      canvas.rotate(angle * 0.9);
      canvas.translate(-len / 2, -len / 4);
      AircraftPainter.paint(canvas, Size(len, len / 2), type, airlineAt(2025).livery, propPhase: t * 40, blink: t);
      canvas.restore();
    }

    // Reflet de verre sur tout l'écran
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.6, -0.8),
          radius: 1.2,
          colors: [Color(0x55FFFFFF), Color(0x00FFFFFF)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_HomeSky old) => old.t != t || old.type != type;
}

/// Le nom du pilote, demandé une fois.
class _NameDialog extends StatefulWidget {
  const _NameDialog();

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _field = TextEditingController(text: pilotName.value ?? '');
  final _number = Telemetry.pilotNumber();

  /// Sur un autre téléphone : le code pilote rend le nom, la photo et les missions.
  Future<void> _comeBack() async {
    final ok = await showDialog<bool>(context: context, builder: (_) => const _CodeDialog());
    if (ok == true && mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  bool _picking = false;

  Future<void> _pickPhoto(ImageSource from) async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final f = await ImagePicker().pickImage(source: from, maxWidth: 320, maxHeight: 320, imageQuality: 78);
      if (f != null) {
        final bytes = await f.readAsBytes();
        await savePilotPhoto(bytes);
        Telemetry.syncPhoto();
      }
    } catch (_) {}
    if (mounted) setState(() => _picking = false);
  }

  void _done() {
    final n = _field.text.trim();
    if (n.isNotEmpty) Navigator.of(context).pop(n.length > 18 ? n.substring(0, 18) : n);
  }

  @override
  Widget build(BuildContext context) {
    // Couché, la place manque : la photo à gauche, le nom à droite, et pas de clavier tant qu'on
    // ne touche pas le nom. Tout défile si le clavier prend de la place.
    final avatar = ValueListenableBuilder(
      valueListenable: pilotPhoto,
      builder: (_, photo, _) => GestureDetector(
        onTap: () => _pickPhoto(ImageSource.gallery),
        child: CircleAvatar(
          radius: 42,
          backgroundColor: const Color(0x33FFFFFF),
          backgroundImage: photo == null ? null : MemoryImage(photo),
          child: _picking
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                )
              : photo == null
              ? const Icon(Icons.add_a_photo_rounded, color: Colors.white, size: 30)
              : null,
        ),
      ),
    );
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: SingleChildScrollView(
          child: Glass(
            tint: const Color(0x66001A40),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    avatar,
                    const SizedBox(height: 10),
                    GlassButton(
                      onTap: () => _pickPhoto(ImageSource.gallery),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      child: const Text('Choisir une photo', style: TextStyle(fontSize: 12.5)),
                    ),
                    const SizedBox(height: 6),
                    GlassButton(
                      onTap: () => _pickPhoto(ImageSource.camera),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      child: const Text('Prendre un selfie', style: TextStyle(fontSize: 12.5)),
                    ),
                  ],
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pilotName.value == null
                            ? 'Mbote ! Comment t\'appelles-tu, PiloPilo ?'
                            : 'Ton nom et ta photo de pilote',
                        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Ils sont envoyés sur notre serveur pour le classement des pilotes et restent même si tu réinstalles le jeu. Détails dans À propos.',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12.5),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _field,
                        autofocus: false,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.done,
                        maxLength: 18,
                        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                        decoration: InputDecoration(
                          hintText: 'Ton nom de pilote',
                          labelText: pilotName.value == null
                              ? 'Ton nom de pilote'
                              : 'Nom de pilote · touche pour le changer',
                          labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 13),
                          counterText: '',
                          filled: true,
                          fillColor: const Color(0x22FFFFFF),
                          prefixIcon: const Icon(Icons.edit_rounded, color: Colors.white70, size: 20),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        // Le ✓ du clavier ferme le clavier : on revoit la fenêtre, puis on enregistre.
                        onSubmitted: (_) => FocusScope.of(context).unfocus(),
                        onTapOutside: (_) => FocusScope.of(context).unfocus(),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (pilotName.value != null) ...[
                            GlassButton(onTap: () => Navigator.of(context).pop(), child: const Text('Fermer')),
                            const SizedBox(width: 10),
                          ],
                          if (pilotName.value == null) ...[
                            GlassButton(onTap: _comeBack, child: const Text('J\'ai déjà un pilote')),
                            const SizedBox(width: 10),
                          ],
                          GlassButton(onTap: _done, tint: const Color(0x55CE1021), child: const Text('Enregistrer')),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Le numéro que l'on donne à un ami pour jouer en ligne avec lui.
                      FutureBuilder<String?>(
                        future: _number,
                        builder: (_, snap) => Row(
                          children: [
                            const Icon(Icons.badge_rounded, color: ChachaColors.yellow, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text.rich(
                                TextSpan(
                                  text: 'Ton numéro de pilote : ',
                                  style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13),
                                  children: [
                                    TextSpan(
                                      text: snap.connectionState != ConnectionState.done
                                          ? '…'
                                          : (snap.data == null
                                                ? 'il arrive dès que tu as du réseau'
                                                : Telemetry.spaced(snap.data!)),
                                      style: TextStyle(
                                        color: snap.data == null ? Colors.white60 : ChachaColors.yellow,
                                        fontSize: snap.data == null ? 12.5 : 16,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: snap.data == null ? 0 : 1.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Donne-le à un ami : dans « Duel », il le tape et vous jouez ensemble en ligne.',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 11.5),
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

/// Le pilote revient avec son code pilote, noté dans À propos sur son ancien téléphone.
class _CodeDialog extends StatefulWidget {
  const _CodeDialog();

  @override
  State<_CodeDialog> createState() => _CodeDialogState();
}

class _CodeDialogState extends State<_CodeDialog> {
  final _code = TextEditingController();
  bool _busy = false, _bad = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _bad = false;
    });
    final ok = await Telemetry.claimCode(_code.text);
    if (!mounted) return;
    if (ok) return Navigator.of(context).pop(true);
    setState(() {
      _busy = false;
      _bad = true;
    });
  }

  @override
  Widget build(BuildContext context) => SoftDialog(
    title: 'Ton code pilote',
    actions: [
      SoftButton('Annuler', quiet: true, onTap: () => Navigator.of(context).pop(false)),
      SoftButton(_busy ? 'Recherche…' : 'Retrouver', onTap: _busy ? null : _send),
    ],
    children: [
      Text(
        'Il est écrit dans À propos, sur ton ancien téléphone.',
        style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 14),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _code,
        textCapitalization: TextCapitalization.characters,
        style: const TextStyle(color: Colors.white, fontSize: 18, letterSpacing: 2),
        decoration: softField('K7M2-Q9XD').copyWith(errorText: _bad ? 'Code inconnu, ou pas de réseau' : null),
      ),
    ],
  );
}

String _duration(int s) => s >= 3600
    ? '${s ~/ 3600} h ${((s % 3600) ~/ 60).toString().padLeft(2, '0')}'
    : '${s ~/ 60} min ${(s % 60).toString().padLeft(2, '0')} s';

/// Le message du tableau de bord : un champion en photo, le texte, la récompense.
class _NewsDialog extends StatelessWidget {
  const _NewsDialog(this.news);

  final News news;

  @override
  Widget build(BuildContext context) {
    final n = news;
    return Dialog(
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 460, maxHeight: MediaQuery.sizeOf(context).height - 40),
        child: SingleChildScrollView(
          child: Glass(
            tint: const Color(0x77001A40),
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (n.champion != null) ...[
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(shape: BoxShape.circle, color: ChachaColors.yellow),
                    child: CircleAvatar(
                      radius: 40,
                      backgroundColor: ChachaColors.night,
                      backgroundImage: n.photo == null ? null : MemoryImage(n.photo!),
                      child: n.photo == null
                          ? const Icon(Icons.emoji_events_rounded, color: ChachaColors.yellow, size: 40)
                          : null,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '🏆 ${n.champion}${n.seconds > 0
                        ? ' · 1960 → 2027 en ${_duration(n.seconds)}'
                        : n.championYear != null
                        ? ' · arrivé en ${n.championYear}'
                        : ''}',
                    style: const TextStyle(color: ChachaColors.yellow, fontSize: 14, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 6),
                ],
                Text(
                  n.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900),
                ),
                if (n.body.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    n.body,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 14),
                  ),
                ],
                if (n.reward.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0x33F7D618),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0x66F7D618)),
                    ),
                    child: Text(
                      '🎁 Récompense : ${n.reward}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                GlassButton(
                  onTap: () => Navigator.of(context).pop(),
                  tint: const Color(0x55CE1021),
                  child: const Text('Mbote ! On décolle'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VolumeDialog extends StatelessWidget {
  const _VolumeDialog();

  Widget _row(String title, String sub, ValueNotifier<bool> which) => ValueListenableBuilder(
    valueListenable: which,
    builder: (_, on, _) => SwitchListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      activeThumbColor: ChachaColors.yellow,
      title: Text(
        title,
        style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w800),
      ),
      subtitle: Text(sub, style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12)),
      value: on,
      onChanged: (v) => saveSwitch(which, v),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([musicOn, soundsOn, vibrationsOn]),
      builder: (_, _) {
        final anyOn = musicOn.value || soundsOn.value || vibrationsOn.value;
        return SoftDialog(
          title: 'Le son',
          actions: [
            SoftButton(
              anyOn ? 'Tout couper' : 'Tout rallumer',
              quiet: true,
              onTap: () {
                saveSwitch(musicOn, !anyOn);
                saveSwitch(soundsOn, !anyOn);
                saveSwitch(vibrationsOn, !anyOn);
              },
            ),
            SoftButton('Fermer', onTap: () => Navigator.of(context).pop()),
          ],
          children: [
            _row('Musique', 'Les chansons de l\'histoire', musicOn),
            ValueListenableBuilder(
              valueListenable: musicVolume,
              builder: (_, v, _) => Row(
                children: [
                  const Icon(Icons.volume_mute_rounded, color: Colors.white70, size: 20),
                  Expanded(
                    child: Slider(
                      value: v,
                      onChanged: musicOn.value ? saveVolume : null,
                      activeColor: ChachaColors.yellow,
                    ),
                  ),
                  const Icon(Icons.volume_up_rounded, color: Colors.white70, size: 20),
                ],
              ),
            ),
            _row('Effets sonores', 'Médailles, kérosène, étoiles', soundsOn),
            _row('Vibrations', 'Les chocs et les crashs', vibrationsOn),
            Text(
              'Tes réglages sont gardés tout seuls.',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 12),
            ),
          ],
        );
      },
    );
  }
}
