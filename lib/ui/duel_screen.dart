import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_state.dart';
import '../data/aircraft_types.dart';
import '../game/duel.dart';
import '../game/duel_history.dart';
import '../game/music.dart';
import '../game/telemetry.dart';
import '../theme/chacha_colors.dart';
import 'game_screen.dart';
import 'glass.dart';
import 'guide.dart';
import 'soft_dialog.dart';

const _guideKey = 'chacha243.guide';
const _termsKey = 'chacha243.duelTerms';
const _friendsKey = 'chacha243.friends';

/// Marque le guide du pilote comme lu : le duel ne s'ouvre qu'après.
Future<void> markGuideRead() async {
  try {
    (await SharedPreferences.getInstance()).setBool(_guideKey, true);
  } catch (_) {}
}

/// Une invitation reçue : par le Wi-Fi (une salle vue) ou en ligne (le numéro de l'organisateur).
class _Invite {
  _Invite.wifi(DuelRoom r) : room = r, number = '', host = r.host, rules = r.rules;
  _Invite.online(this.number, this.host, this.rules) : room = null;

  final DuelRoom? room;
  final String number, host;
  final DuelRules rules;

  String get key => room?.id ?? 'n$number';
}

/// Le duel entre amis : le guide lu, les règles acceptées d'un toucher, puis on crée une salle,
/// on accepte une invitation, ou on rejoint un ami.
class DuelScreen extends StatefulWidget {
  const DuelScreen({super.key, this.rematch, this.rematchOf = '', this.host = false, this.online = ''});

  /// La revanche d'un duel fini : l'organisateur rouvre une salle aux mêmes règles, les autres y entrent d'eux-mêmes.
  final DuelRules? rematch;
  final String rematchOf;
  final bool host;

  /// La revanche d'un duel en ligne : le numéro de la salle de l'organisateur.
  final String online;

  @override
  State<DuelScreen> createState() => _DuelScreenState();
}

enum _Step { loading, guide, terms, menu, create, join, lobby, countdown }

/// Les duels montrés dans « Mes duels ».
enum _Filter { all, mine, invited }

class _DuelScreenState extends State<DuelScreen> {
  _Step _step = _Step.loading;
  bool _busy = false, _wifi = true, _allRules = false;
  String? _error;
  DuelNet? _net;
  final _finder = DuelFinder();
  final _stake = TextEditingController(), _addr = TextEditingController(), _code = TextEditingController();
  final _friendNo = TextEditingController();

  /// Mon numéro de pilote, et les amis avec qui j'ai déjà joué en ligne (numéro, nom).
  String? _myNo;
  List<(String, String)> _friends = const [];

  /// Les duels déjà joués, et ceux que l'on montre.
  List<DuelRecord> _history = const [];
  _Filter _filter = _Filter.all;

  /// Les invitations reçues, la plus récente d'abord ; celles refusées ne reviennent pas.
  final _invites = <_Invite>[];
  final _refused = <String>{};
  Timer? _inbox;

  /// La salle que l'on prépare passe par Internet, pas par le Wi-Fi.
  bool _onlineRoom = false;
  Timer? _retry;
  DuelMode _mode = DuelMode.course;
  int _start = 1960, _target = 2027, _count = 3;
  Timer? _tick;
  bool _gone = false;

  /// Les pilotes déjà invités dans ma salle (identifiants Wi-Fi ou numéros en ligne).
  final _invited = <String>{};

  @override
  void initState() {
    super.initState();
    _onlineRoom = widget.online.isNotEmpty;
    if (widget.rematch case final r?) {
      _mode = r.mode;
      _start = r.start;
      _target = r.target;
      _stake.text = r.stake;
    }
    _finder
      ..onInvite = _invitedBy
      ..addListener(_onFinder);
    _load();
  }

  @override
  void dispose() {
    _gone = true;
    _tick?.cancel();
    _retry?.cancel();
    _inbox?.cancel();
    _friendNo.dispose();
    _finder.removeListener(_onFinder);
    _finder.dispose();
    _stake.dispose();
    _addr.dispose();
    _code.dispose();
    // Une salle laissée sans duel lancé se ferme ; un duel lancé continue dans l'écran de vol.
    if (_net != null && !_net!.started) _net!.close();
    super.dispose();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final read = p.getBool(_guideKey) ?? false;
    final terms = p.getInt(_termsKey) ?? 0;
    _friends = [
      for (final f in p.getStringList(_friendsKey) ?? const <String>[])
        if (f.split('|') case [final no, final name]) (no, name),
    ];
    Telemetry.pilotNumber().then((no) {
      if (mounted && no != null) setState(() => _myNo = no);
    });
    DuelHistory.load().then((h) {
      if (mounted) setState(() => _history = h);
    });
    _wifi = (await wifiAddresses()).isNotEmpty;
    if (!mounted) return;
    setState(() => _step = !read ? _Step.guide : (terms != duelTerms ? _Step.terms : _Step.menu));
    if (_step == _Step.menu) _online();
  }

  /// Le téléphone se signale sur le Wi-Fi, relève ses invitations en ligne, et voit qui d'autre a ouvert le duel.
  Future<void> _online() async {
    _finder.start(myId: await Telemetry.playerId(), myName: pilotName.value ?? 'Pilote');
    _inbox ??= Timer.periodic(const Duration(seconds: 5), (_) => _checkInbox());
    _checkInbox();
    if (!mounted) return;
    // La revanche : l'organisateur rouvre sa salle tout de suite, les autres la guettent.
    if (widget.rematch != null && widget.host && _net == null && !_busy) {
      _create();
    } else if (widget.rematch != null && !widget.host && widget.online.isNotEmpty && _step == _Step.menu) {
      // En ligne : on frappe à la porte de l'organisateur toutes les 3 secondes, pendant une minute et demie.
      _friendNo.text = widget.online;
      var tries = 0;
      _retry = Timer.periodic(const Duration(seconds: 3), (t) {
        if (_gone || _net != null || ++tries > 30) return t.cancel();
        if (!_busy) _joinOnline(widget.online, quiet: true);
      });
    } else if (widget.rematch != null && !widget.host && _step == _Step.menu) {
      setState(() => _step = _Step.join);
    }
  }

  /// Les invitations en ligne qui attendent mon numéro.
  Future<void> _checkInbox() async {
    if (_gone || _net != null) return;
    final list = await Telemetry.onlineInvites();
    if (!mounted || _net != null) return;
    var fresh = false;
    for (final (no, host, rules, _) in list) {
      final r = DuelRules.fromJson(rules);
      final inv = _Invite.online(no, host, r ?? const DuelRules());
      if (r == null || _refused.contains(inv.key) || _invites.any((x) => x.key == inv.key)) continue;
      _invites.insert(0, inv);
      fresh = true;
    }
    if (fresh) {
      HapticFeedback.mediumImpact();
      setState(() {});
    }
  }

  /// Une salle qui s'ouvre : si c'est la revanche de mon duel, j'y entre sans rien toucher.
  void _onFinder() {
    if (_gone || _net != null || _busy || widget.rematchOf.isEmpty) return;
    for (final r in _finder.rooms) {
      if (r.rematchOf == widget.rematchOf && r.count < duelMaxPlayers) {
        _joinRoom(r.address, r.port, r.code);
        return;
      }
    }
  }

  /// Un ami m'invite depuis sa salle, sur le Wi-Fi : l'invitation s'affiche en haut du menu.
  void _invitedBy(DuelRoom r, String from) {
    if (_gone || _net != null || _busy) return;
    if (r.rematchOf.isNotEmpty && r.rematchOf == widget.rematchOf) {
      _joinRoom(r.address, r.port, r.code);
      return;
    }
    final inv = _Invite.wifi(r);
    if (_refused.contains(inv.key)) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _invites
        ..removeWhere((x) => x.key == inv.key)
        ..insert(0, inv);
      if (_step == _Step.join) _step = _Step.menu;
    });
  }

  /// Accepter une invitation, c'est accepter ses règles : on entre tout de suite.
  void _acceptInvite(_Invite i) {
    setState(() => _invites.remove(i));
    if (i.room case final r?) {
      _joinRoom(r.address, r.port, r.code);
    } else {
      _joinOnline(i.number);
    }
  }

  void _refuseInvite(_Invite i) => setState(() {
    _invites.remove(i);
    _refused.add(i.key);
  });

  Future<void> _openGuide() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (c) => Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [ChachaColors.skyDeep, ChachaColors.night]),
            ),
            child: GuideView(onClose: () => Navigator.of(c).pop()),
          ),
        ),
      ),
    );
    await markGuideRead();
    _load();
  }

  Future<void> _accept() async {
    setState(() => _busy = true);
    try {
      (await SharedPreferences.getInstance()).setInt(_termsKey, duelTerms);
    } catch (_) {}
    // Le tableau de bord garde que ce pilote a accepté, avec la version des conditions.
    Telemetry.sendDuel({'kind': 'terms', 'v': duelTerms});
    if (!mounted) return;
    setState(() {
      _busy = false;
      _step = _Step.menu;
    });
    _online();
  }

  // ------------------------------------------------------------- créer

  Future<void> _create() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final id = await Telemetry.playerId();
    final rules = DuelRules(mode: _mode, start: _start, target: _target, stake: _stake.text.trim());
    final rematchOf = widget.host ? widget.rematchOf : '';
    DuelNet? net;
    if (_onlineRoom) {
      final no = _myNo ?? await Telemetry.pilotNumber();
      if (no == null) {
        if (!mounted) return;
        return setState(() {
          _busy = false;
          _error = 'Pas de réseau : ton numéro de pilote n\'est pas encore arrivé. Réessaie avec Internet.';
        });
      }
      _myNo = no;
      net = await DuelNet.hostOnline(
        myId: id,
        myName: pilotName.value ?? 'Pilote',
        rules: rules,
        number: no,
        rematchOf: rematchOf,
      );
    } else {
      net = await DuelNet.host(myId: id, myName: pilotName.value ?? 'Pilote', rules: rules, rematchOf: rematchOf);
    }
    if (!mounted) return net?.close();
    if (net == null) {
      return setState(() {
        _busy = false;
        _error = _onlineRoom
            ? 'Impossible d\'ouvrir la salle en ligne : vérifie Internet.'
            : 'Impossible d\'ouvrir la salle : vérifie le Wi-Fi.';
      });
    }
    _enter(net, host: true);
  }

  void _enter(DuelNet net, {required bool host}) {
    _net = net;
    _finder.room = net.announce;
    net.addListener(_onNet);
    // Le tableau de bord garde que ce pilote est entré dans ce duel.
    Telemetry.sendDuel({
      'kind': 'join',
      'duel': net.duelId,
      'host': host,
      'mode': net.rules.mode.index,
      'start': net.rules.start,
      'target': net.rules.target,
      'v': duelTerms,
    });
    setState(() {
      _busy = false;
      _step = _Step.lobby;
    });
  }

  void _onNet() {
    final net = _net;
    if (net == null || _gone) return;
    // Ma salle part avec ma présence sur le Wi-Fi, tant qu'elle attend ses pilotes.
    _finder.room = net.announce;
    if (net.started && _step == _Step.lobby) {
      _count = 3;
      // Le duel part : il s'inscrit dans « Mes duels », créé par moi ou sur invitation.
      DuelHistory.enter(net, host: net.isHost);
      setState(() => _step = _Step.countdown);
      _tick = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return t.cancel();
        if (_count <= 1) {
          t.cancel();
          net.removeListener(_onNet);
          Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(
              builder: (_) => GameScreen(type: aircraftById('dc6'), duel: net),
            ),
          );
          return;
        }
        setState(() => _count--);
      });
      Music.instance.stop();
      return;
    }
    // Le serveur refuse ma salle en ligne.
    if (net.isHost && net.online && !net.started && net.refusal != null) {
      net.removeListener(_onNet);
      net.close();
      setState(() {
        _net = null;
        _error = net.refusal;
        _step = _Step.menu;
      });
      return;
    }
    // L'organisateur est parti avant le départ.
    if (!net.isHost && !net.started && net.outcome != null) {
      net.removeListener(_onNet);
      net.close();
      setState(() {
        _net = null;
        _error = 'L\'organisateur a fermé la salle.';
        _step = _Step.menu;
      });
      return;
    }
    setState(() {});
  }

  // ------------------------------------------------------------ rejoindre

  void _openJoin() => setState(() {
    _step = _Step.join;
    _error = null;
  });

  Future<void> _joinRoom(String address, int port, String code) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final id = await Telemetry.playerId();
    final net = await DuelNet.join(
      myId: id,
      myName: pilotName.value ?? 'Pilote',
      address: address,
      port: port,
      code: code,
    );
    if (!mounted) return net?.close();
    if (net == null) {
      return setState(() {
        _busy = false;
        _error = 'Impossible d\'entrer dans la salle : même Wi-Fi, bon code ?';
      });
    }
    _enter(net, host: false);
  }

  /// J'entre dans la salle en ligne d'un ami, avec son numéro de pilote.
  Future<void> _joinOnline(String number, {bool quiet = false}) async {
    final no = number.replaceAll(RegExp(r'\D'), '');
    if (no.length != 6) {
      return setState(() => _error = 'Le numéro de pilote a 6 chiffres. Ton ami le voit en haut de son écran Duel.');
    }
    if (no == _myNo) return setState(() => _error = 'C\'est ton propre numéro : tape celui de ton ami.');
    setState(() {
      _busy = true;
      if (!quiet) _error = null;
    });
    final id = await Telemetry.playerId();
    final net = await DuelNet.joinOnline(myId: id, myName: pilotName.value ?? 'Pilote', number: no);
    if (!mounted) return net?.close();
    if (net == null) {
      return setState(() {
        _busy = false;
        if (!quiet) _error = DuelNet.lastRefusal ?? 'Impossible d\'entrer : vérifie Internet.';
      });
    }
    _retry?.cancel();
    // L'ami est gardé : la prochaine fois, un toucher sur son nom suffit.
    final host = net.players.where((p) => p.id != id).firstOrNull?.name ?? 'Pilote';
    _keepFriend(no, host);
    _enter(net, host: false);
  }

  Future<void> _keepFriend(String no, String name) async {
    _friends = [(no, name), ..._friends.where((f) => f.$1 != no)].take(8).toList();
    try {
      (await SharedPreferences.getInstance()).setStringList(_friendsKey, [for (final f in _friends) '${f.$1}|${f.$2}']);
    } catch (_) {}
  }

  Future<void> _forget((String, String) f) async {
    setState(() => _friends = _friends.where((x) => x.$1 != f.$1).toList());
    try {
      (await SharedPreferences.getInstance()).setStringList(_friendsKey, [for (final f in _friends) '${f.$1}|${f.$2}']);
    } catch (_) {}
  }

  void _manual() {
    final parts = _addr.text.trim().split(':');
    final port = parts.length == 2 ? int.tryParse(parts[1]) : null;
    if (parts.length != 2 || port == null || _code.text.trim().length != 4) {
      return setState(
        () =>
            _error = 'Écris l\'adresse comme sur l\'écran de l\'ami (ex. 192.168.1.5:40123) et son code à 4 chiffres.',
      );
    }
    _joinRoom(parts[0], port, _code.text.trim());
  }

  /// J'invite un ami en ligne, par son numéro : l'invitation l'attend dans son écran Duel.
  Future<void> _inviteOnline(DuelNet net, String no, String name) async {
    setState(() => _invited.add(no));
    final ok = await Telemetry.inviteOnline(
      room: net.code,
      to: no,
      name: pilotName.value ?? 'Pilote',
      rules: net.rules.toJson(),
    );
    if (!mounted) return;
    if (ok) {
      _keepFriend(no, name);
    } else {
      setState(() {
        _invited.remove(no);
        _error = 'L\'invitation n\'est pas partie : vérifie Internet et le numéro.';
      });
    }
  }

  static String _modeName(DuelMode m) => m == DuelMode.course ? 'Course' : 'Équipe';

  static String _trip(DuelRules r) => '${r.start} → ${r.target == 2027 ? 'Kinshasa 2027' : r.target}';

  // ------------------------------------------------------------------ écran

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [ChachaColors.skyDeep, ChachaColors.night],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GameRoundButton(onTap: _back, icon: Icons.arrow_back_rounded, size: 38),
                    const SizedBox(width: 12),
                    const Icon(Icons.sports_kabaddi_rounded, color: ChachaColors.yellow, size: 24),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        switch (_step) {
                          _Step.create => 'Créer un duel',
                          _Step.join => 'Rejoindre un ami',
                          _Step.lobby => 'La salle',
                          _Step.terms => 'Les règles du duel',
                          _ => 'Duel entre amis',
                        },
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900),
                      ),
                    ),
                    const Spacer(),
                    if (_step != _Step.guide && _step != _Step.terms && _step != _Step.loading) _myNumber(),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 620),
                      child: SingleChildScrollView(padding: const EdgeInsets.only(bottom: 16), child: _body()),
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

  /// Mon numéro de pilote, toujours en haut : je le donne à un ami pour qu'il m'invite ou me rejoigne.
  Widget _myNumber() => GamePanel(
    colors: GamePanel.gold,
    edge: GamePanel.goldEdge,
    radius: 14,
    padding: const EdgeInsets.fromLTRB(10, 4, 12, 5),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.badge_rounded, color: Colors.white, size: 18),
        const SizedBox(width: 6),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'MON NUMÉRO',
              style: TextStyle(color: Colors.white, fontSize: 8.5, fontWeight: FontWeight.w900, letterSpacing: 1),
            ),
            Text(
              _myNo == null ? '··· ···' : Telemetry.spaced(_myNo!),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ],
    ),
  );

  void _back() {
    switch (_step) {
      case _Step.create || _Step.join:
        setState(() {
          _step = _Step.menu;
          _error = null;
        });
      case _Step.lobby:
        _net?.removeListener(_onNet);
        _net?.close();
        _net = null;
        _finder.room = null;
        _invited.clear();
        setState(() => _step = _Step.menu);
      case _Step.countdown:
        break;
      default:
        Navigator.of(context).pop();
    }
  }

  Widget _body() => switch (_step) {
    _Step.loading => const Padding(
      padding: EdgeInsets.only(top: 60),
      child: Center(child: CircularProgressIndicator(color: ChachaColors.yellow)),
    ),
    _Step.guide => _guide(),
    _Step.terms => _terms(),
    _Step.menu => _menu(),
    _Step.create => _create_(),
    _Step.join => _join(),
    _Step.lobby => _lobby(),
    _Step.countdown => _countdown(),
  };

  Widget _text(String t, {double size = 14, Color? color, FontWeight? weight}) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      t,
      style: TextStyle(
        color: color ?? Colors.white.withValues(alpha: 0.92),
        fontSize: size,
        height: 1.35,
        fontWeight: weight,
      ),
    ),
  );

  Widget _section(String t, {Widget? trailing}) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 8, left: 2),
    child: Row(
      children: [
        Text(
          t,
          style: const TextStyle(
            color: ChachaColors.yellow,
            fontSize: 12,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.4,
          ),
        ),
        const Spacer(),
        ?trailing,
      ],
    ),
  );

  Widget _errorLine() => _error == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 10),
          child: GamePanel(
            colors: GamePanel.war,
            edge: GamePanel.warEdge,
            radius: 14,
            padding: const EdgeInsets.fromLTRB(10, 7, 12, 8),
            child: Row(
              children: [
                const Icon(Icons.info_rounded, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _error!,
                    style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        );

  /// Un bouton de jeu en relief, avec son icône : la couleur dit l'action (or : créer, vert : accepter…).
  Widget _action(String label, IconData icon, VoidCallback? onTap, {Color tint = const Color(0xFFCE1021)}) =>
      GlassButton(
        onTap: onTap,
        tint: tint,
        radius: 999,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 19),
            const SizedBox(width: 7),
            Text(label, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900)),
          ],
        ),
      );

  static const _green = Color(0xFF22B45A), _gold = Color(0xFFF5A800), _blue = Color(0xFF2367E8);

  Widget _guide() => GamePanel(
    padding: const EdgeInsets.all(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.menu_book_rounded, color: ChachaColors.yellow, size: 30),
            const SizedBox(width: 10),
            Expanded(child: _text('Lis d\'abord le guide du pilote', size: 18, weight: FontWeight.w900)),
          ],
        ),
        _text(
          'Avant un duel, chaque pilote doit connaître les symboles du ciel, les boutons et les monnaies. Ça prend deux minutes.',
        ),
        const SizedBox(height: 6),
        _action('Ouvrir le guide', Icons.menu_book_rounded, _openGuide),
      ],
    ),
  );

  /// Les règles en quatre lignes, un seul bouton pour accepter ; le détail s'ouvre si on veut le lire.
  Widget _terms() {
    Widget rule(IconData icon, Color color, String title, String sub) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 4, offset: Offset(0, 2))],
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900),
                ),
                Text(sub, style: TextStyle(color: Colors.white.withValues(alpha: 0.82), fontSize: 12.5)),
              ],
            ),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GamePanel(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              rule(
                Icons.balance_rounded,
                _green,
                'Tous à égalité',
                'Même départ, mêmes vies, même carburant, même argent.',
              ),
              rule(
                Icons.flag_rounded,
                _gold,
                'Course ou Équipe',
                'Course : le premier arrivé gagne. Équipe : tous doivent arriver.',
              ),
              rule(
                Icons.pan_tool_rounded,
                _blue,
                'Libre de refuser',
                'Rien ne t\'oblige à jouer. Une pause fait perdre du temps.',
              ),
              rule(
                Icons.gpp_good_rounded,
                const Color(0xFFD62839),
                'Pas de triche',
                appStoreRules
                    ? 'Les résultats sont comparés : un duel douteux est signalé.'
                    : 'Les résultats sont comparés. Un enjeu écrit reste entre vous.',
              ),
              GestureDetector(
                onTap: () => setState(() => _allRules = !_allRules),
                child: Row(
                  children: [
                    Icon(
                      _allRules ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                      color: ChachaColors.yellow,
                      size: 20,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _allRules ? 'Cacher le détail' : 'Lire toutes les règles',
                      style: const TextStyle(color: ChachaColors.yellow, fontSize: 13, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              if (_allRules) ...[
                const SizedBox(height: 8),
                _text(
                  '• Sur le même Wi-Fi, ou en ligne avec le numéro de pilote de ton ami. Entre deux et quatre pilotes.',
                  size: 12.5,
                ),
                _text(
                  '• Course : si tu échoues, tu sors ; les autres continuent. Le dernier en vol peut s\'arrêter et gagner.',
                  size: 12.5,
                ),
                _text('• Équipe : dès qu\'un seul échoue ou s\'arrête, le duel est perdu pour tous.', size: 12.5),
                _text(
                  '• En pause, le duel continue sans toi. Une minute de pause au total, puis le vol reprend.',
                  size: 12.5,
                ),
                if (!appStoreRules)
                  _text(
                    '• L\'enjeu (un repas, un gage, de l\'argent) est écrit par vous et reste entre vous : Chacha243 ne le gère pas, ne le garde pas et n\'en est pas responsable.',
                    size: 12.5,
                  ),
                _text('• Tricher (modifier le jeu, l\'horloge ou les messages) est interdit.', size: 12.5),
                _text(
                  '• Chacha243 garde seulement que tu as accepté ces règles, et le résultat final du duel (les pilotes, l\'année atteinte, le gagnant).',
                  size: 12.5,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: _action('J\'accepte et je joue', Icons.check_circle_rounded, _busy ? null : _accept, tint: _green),
        ),
      ],
    );
  }

  Widget _menu() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (_invites.isNotEmpty) ...[
        _section('INVITATIONS REÇUES · ${_invites.length}'),
        for (final i in _invites) _inviteCard(i),
      ],
      if (_invites.isEmpty) const SizedBox(height: 2),
      Row(
        children: [
          Expanded(
            child: _bigButton(
              Icons.add_circle_rounded,
              'Créer un duel',
              'Tu choisis le défi, tu invites tes amis',
              _gold,
              () => setState(() {
                _onlineRoom = !_wifi;
                _step = _Step.create;
                _error = null;
              }),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _bigButton(
              Icons.group_add_rounded,
              'Rejoindre un ami',
              'Par son numéro, ou sur le même Wi-Fi',
              _blue,
              _openJoin,
            ),
          ),
        ],
      ),
      _wifiNow(),
      _errorLine(),
      _historyList(),
    ],
  );

  /// Une invitation : qui m'invite, le défi en clair, et deux boutons. Accepter suffit pour entrer.
  Widget _inviteCard(_Invite i) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: GamePanel(
      colors: GamePanel.green,
      edge: GamePanel.greenEdge,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Row(
        children: [
          _avatar(i.host, const Color(0xFF0A4D24)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${i.host} t\'invite',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900),
                ),
                Text(
                  '${_modeName(i.rules.mode)} · ${_trip(i.rules)} · ${i.room == null ? 'en ligne' : 'Wi-Fi'}',
                  style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
                if (i.rules.stake.isNotEmpty && !appStoreRules)
                  Text(
                    'Enjeu : « ${i.rules.stake} »',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFFFFF3B0), fontSize: 12, fontWeight: FontWeight.w800),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GameRoundButton(
            onTap: () => _refuseInvite(i),
            icon: Icons.close_rounded,
            size: 36,
            iconColor: const Color(0xFFA3132A),
          ),
          const SizedBox(width: 8),
          GlassButton(
            onTap: _busy ? null : () => _acceptInvite(i),
            tint: _gold,
            radius: 999,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_rounded, size: 18),
                SizedBox(width: 4),
                Text('Accepter', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _avatar(String name, Color back) => Container(
    width: 38,
    height: 38,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: back,
      border: Border.all(color: Colors.white, width: 2),
    ),
    child: Text(
      name.isEmpty ? '?' : name.characters.first.toUpperCase(),
      style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
    ),
  );

  /// Qui a ouvert le duel sur ce Wi-Fi en ce moment : un toucher sur une salle, et on y entre.
  Widget _wifiNow() => ListenableBuilder(
    listenable: _finder,
    builder: (_, _) {
      final peers = _finder.peers;
      final rooms = [
        for (final p in peers)
          if (p.room case final r? when !_invites.any((i) => i.key == r.id)) (p, r),
      ];
      if (peers.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _section('SUR TON WI-FI'),
          for (final (p, r) in rooms) _roomRow(r, p.name),
          if (rooms.isEmpty)
            _text(
              '${peers.map((p) => p.name).join(', ')} ${peers.length > 1 ? 'sont' : 'est'} au menu du duel. Crée un duel et invite-${peers.length > 1 ? 'les' : 'le'}.',
              size: 12.5,
              color: Colors.white70,
            ),
        ],
      );
    },
  );

  /// Une salle ouverte : l'organisateur, le défi, la place, et « Entrer ».
  Widget _roomRow(DuelRoom r, String host) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: GamePanel(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      child: Row(
        children: [
          _avatar(host, const Color(0xFF0B2A7E)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Salle de $host',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900),
                ),
                Text(
                  '${_modeName(r.rules.mode)} · ${_trip(r.rules)} · ${r.count}/$duelMaxPlayers pilotes',
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          _action(
            'Entrer',
            Icons.login_rounded,
            _busy ? null : () => _joinRoom(r.address, r.port, r.code),
            tint: _gold,
          ),
        ],
      ),
    ),
  );

  Widget _bigButton(IconData icon, String title, String sub, Color tint, VoidCallback onTap) => GlassButton(
    onTap: onTap,
    tint: tint,
    radius: 22,
    padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
    child: Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0x33FFFFFF),
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: Icon(icon, size: 28),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
              const SizedBox(height: 2),
              Text(sub, maxLines: 2, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, height: 1.2)),
            ],
          ),
        ),
      ],
    ),
  );

  /// Mes duels : ceux que j'ai créés et ceux où j'étais invité, avec leur résultat.
  Widget _historyList() {
    final shown = [
      for (final r in _history)
        if (_filter == _Filter.all || (_filter == _Filter.mine) == r.host) r,
    ];
    final mine = _history.where((r) => r.host).length;
    Widget chip(_Filter f, String label) {
      final on = _filter == f;
      return Padding(
        padding: const EdgeInsets.only(left: 6),
        child: GestureDetector(
          onTap: () => setState(() => _filter = f),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: on ? ChachaColors.yellow : const Color(0x22FFFFFF),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: on ? Colors.white : const Color(0x44FFFFFF), width: 1.5),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: on ? ChachaColors.night : Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _section(
          'MES DUELS',
          trailing: _history.isEmpty
              ? null
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    chip(_Filter.all, 'Tous · ${_history.length}'),
                    chip(_Filter.mine, 'Créés · $mine'),
                    chip(_Filter.invited, 'Invité · ${_history.length - mine}'),
                  ],
                ),
        ),
        if (_history.isEmpty)
          GamePanel(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Row(
              children: [
                const Icon(Icons.emoji_events_rounded, color: ChachaColors.yellow, size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Pas encore de duel. Crée le premier, ou demande son numéro à un ami : vos duels s\'afficheront ici.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          )
        else if (shown.isEmpty)
          _text(
            _filter == _Filter.mine ? 'Tu n\'as pas encore créé de duel.' : 'Pas encore de duel sur invitation.',
            color: Colors.white70,
          )
        else
          for (final r in shown.take(12)) _historyRow(r),
      ],
    );
  }

  Widget _historyRow(DuelRecord r) {
    final (String label, Color color, IconData icon) = switch (r.result) {
      DuelResult.won => ('Gagné', const Color(0xFFF5A800), Icons.emoji_events_rounded),
      DuelResult.teamWon => ('Équipe arrivée', const Color(0xFFF5A800), Icons.emoji_events_rounded),
      DuelResult.draw => ('Égalité', const Color(0xFF2367E8), Icons.handshake_rounded),
      DuelResult.lost => ('Perdu', const Color(0xFFD62839), Icons.flight_land_rounded),
      DuelResult.teamLost => ('Équipe tombée', const Color(0xFFD62839), Icons.flight_land_rounded),
      DuelResult.cancelled => ('Annulé', const Color(0xFF6B7A90), Icons.wifi_off_rounded),
      DuelResult.pending => ('Pas fini', const Color(0xFF6B7A90), Icons.hourglass_bottom_rounded),
    };
    final others = r.players.where((p) => p != (pilotName.value ?? '')).toList();
    final d = r.at;
    final date = '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GamePanel(
        padding: const EdgeInsets.fromLTRB(10, 7, 10, 8),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: Icon(icon, color: Colors.white, size: 19),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    others.isEmpty ? _modeName(r.mode) : 'Contre ${others.join(', ')}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w900),
                  ),
                  Text(
                    '${r.host ? 'Créé par moi' : 'Invité par ${r.hostName}'} · ${_modeName(r.mode)} · ${r.start} → ${r.target} · $date',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: Text(
                r.year >= r.start ? '$label · ${r.year.floor()}' : label,
                style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _create_() {
    final targets = [
      for (final t in duelTargets)
        if (t > _start) t,
    ];
    if (!targets.contains(_target)) _target = targets.last;
    Widget choice(bool on, IconData icon, String title, String sub, VoidCallback onTap) => Expanded(
      child: GlassButton(
        onTap: onTap,
        tint: on ? _gold : const Color(0x22FFFFFF),
        radius: 18,
        padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
        child: Row(
          children: [
            Icon(on ? Icons.radio_button_checked_rounded : icon, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
                  Text(sub, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, height: 1.15)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _section('LE DÉFI'),
        Row(
          children: [
            choice(
              _mode == DuelMode.course,
              Icons.flag_rounded,
              'Course',
              'Le premier arrivé gagne',
              () => setState(() => _mode = DuelMode.course),
            ),
            const SizedBox(width: 10),
            choice(
              _mode == DuelMode.equipe,
              Icons.groups_rounded,
              'Équipe',
              'Tous doivent arriver',
              () => setState(() => _mode = DuelMode.equipe),
            ),
          ],
        ),
        _section('LE VOYAGE'),
        GamePanel(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
          child: Row(
            children: [
              Expanded(child: _pick('Départ', _start, duelStarts, (v) => setState(() => _start = v))),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: Icon(Icons.flight_rounded, color: ChachaColors.yellow),
              ),
              Expanded(child: _pick('Arrivée', _target, targets, (v) => setState(() => _target = v))),
            ],
          ),
        ),
        _section('MES AMIS JOUENT'),
        Row(
          children: [
            choice(
              !_onlineRoom,
              Icons.wifi_rounded,
              'Sur mon Wi-Fi',
              _wifi ? 'À côté de moi' : 'Pas de Wi-Fi détecté',
              () => setState(() => _onlineRoom = false),
            ),
            const SizedBox(width: 10),
            choice(
              _onlineRoom,
              Icons.public_rounded,
              'En ligne',
              'Partout, avec Internet',
              () => setState(() => _onlineRoom = true),
            ),
          ],
        ),
        if (!appStoreRules) ...[
          const SizedBox(height: 12),
          TextField(
            controller: _stake,
            maxLength: 80,
            style: const TextStyle(color: Colors.white),
            decoration: softField('Enjeu écrit (facultatif) : un repas, un gage…'),
          ),
        ],
        const SizedBox(height: 6),
        Center(
          child: _action(
            _busy ? 'Ouverture…' : 'Ouvrir la salle',
            Icons.meeting_room_rounded,
            _busy ? null : _create,
            tint: _gold,
          ),
        ),
        _errorLine(),
      ],
    );
  }

  Widget _pick(String label, int value, List<int> items, ValueChanged<int> on) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label.toUpperCase(),
        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1),
      ),
      DropdownButton<int>(
        value: value,
        isExpanded: true,
        underline: const SizedBox.shrink(),
        iconEnabledColor: Colors.white,
        dropdownColor: const Color(0xFF1748C2),
        style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
        items: [for (final y in items) DropdownMenuItem(value: y, child: Text(y == 2027 ? '2027 · Kinshasa' : '$y'))],
        onChanged: (v) => v == null ? null : on(v),
      ),
    ],
  );

  Widget _join() => ListenableBuilder(
    listenable: _finder,
    builder: (_, _) {
      final rooms = _finder.rooms;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _section('PAR SON NUMÉRO, PARTOUT'),
          GamePanel(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _friendNo,
                        keyboardType: TextInputType.number,
                        maxLength: 7,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          letterSpacing: 2,
                          fontWeight: FontWeight.w900,
                        ),
                        decoration: softField('Numéro de ton ami').copyWith(counterText: ''),
                        onSubmitted: (v) => _busy ? null : _joinOnline(v),
                        onTapOutside: (_) => FocusScope.of(context).unfocus(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _action(
                      _busy ? '…' : 'Entrer',
                      Icons.login_rounded,
                      _busy ? null : () => _joinOnline(_friendNo.text),
                      tint: _gold,
                    ),
                  ],
                ),
                if (_friends.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Tes amis : un toucher pour entrer dans sa salle',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final f in _friends)
                        GestureDetector(
                          onLongPress: () => _forget(f),
                          child: GlassButton(
                            onTap: _busy ? null : () => _joinOnline(f.$1),
                            tint: _green,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                            radius: 999,
                            child: Text('${f.$2} · ${Telemetry.spaced(f.$1)}', style: const TextStyle(fontSize: 13)),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          _section('SUR LE MÊME WI-FI'),
          if (rooms.isEmpty)
            GamePanel(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Row(
                children: [
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.rematchOf.isNotEmpty
                          ? 'J\'attends la revanche : dès que l\'organisateur rouvre sa salle, tu y entres.'
                          : _finder.peers.isEmpty
                          ? 'Je cherche les salles ouvertes sur ce Wi-Fi…'
                          : 'En ligne : ${_finder.peers.map((p) => p.name).join(', ')}. J\'attends qu\'une salle s\'ouvre…',
                      style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          for (final r in rooms) _roomRow(r, r.host),
          const SizedBox(height: 4),
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 4),
              iconColor: ChachaColors.yellow,
              collapsedIconColor: Colors.white70,
              title: const Text(
                'Rien ne s\'affiche ? Entrer l\'adresse à la main',
                style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w700),
              ),
              children: [
                TextField(
                  controller: _addr,
                  keyboardType: TextInputType.url,
                  style: const TextStyle(color: Colors.white),
                  decoration: softField('Adresse (192.168.1.5:40123)'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _code,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  style: const TextStyle(color: Colors.white),
                  decoration: softField('Code à 4 chiffres').copyWith(counterText: ''),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: SoftButton(_busy ? 'Connexion…' : 'Entrer', onTap: _busy ? null : _manual),
                ),
              ],
            ),
          ),
          _errorLine(),
        ],
      );
    },
  );

  Widget _lobby() {
    final net = _net!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GamePanel(
          colors: GamePanel.gold,
          edge: GamePanel.goldEdge,
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          child: Row(
            children: [
              Icon(
                net.rules.mode == DuelMode.course ? Icons.flag_rounded : Icons.groups_rounded,
                color: Colors.white,
                size: 30,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_modeName(net.rules.mode)} · ${_trip(net.rules)}',
                      style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900),
                    ),
                    Text(
                      net.rules.mode == DuelMode.course
                          ? 'Le premier arrivé gagne · mêmes vies, même carburant'
                          : 'Tous doivent arriver · mêmes vies, même carburant',
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    if (net.rules.stake.isNotEmpty && !appStoreRules)
                      Text(
                        'Enjeu : « ${net.rules.stake} »',
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        _section('LES PILOTES · ${net.players.length}/$duelMaxPlayers'),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final p in net.players)
              GamePanel(
                colors: GamePanel.green,
                edge: GamePanel.greenEdge,
                radius: 999,
                padding: const EdgeInsets.fromLTRB(5, 5, 14, 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _avatar(p.name, const Color(0xFF0A4D24)),
                    const SizedBox(width: 8),
                    Text(
                      p.id == net.myId ? '${p.name} (moi)' : p.name,
                      style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.check_circle_rounded, color: Colors.white, size: 16),
                  ],
                ),
              ),
            for (var i = net.players.length; i < 2; i++)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0x66FFFFFF), width: 1.5),
                ),
                child: const Text(
                  'En attente d\'un ami…',
                  style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
          ],
        ),
        if (net.isHost && net.online) _onlineInvites(net),
        if (net.isHost && !net.online) ...[
          _invites_(net),
          FutureBuilder(
            future: wifiAddresses(),
            builder: (_, snap) {
              final ip = snap.data?.firstOrNull?.address;
              final port = net.hostPort;
              return Padding(
                padding: const EdgeInsets.only(top: 6),
                child: _text(
                  ip == null || port == null
                      ? 'Code de la salle : ${net.code}'
                      : 'Un ami ne te voit pas ? Adresse $ip:$port · code ${net.code}',
                  size: 12,
                  color: Colors.white60,
                ),
              );
            },
          ),
        ],
        const SizedBox(height: 12),
        Center(
          child: net.isHost
              ? _action(
                  net.players.length < 2 ? 'En attente d\'un ami…' : 'Lancer le duel',
                  Icons.rocket_launch_rounded,
                  net.players.length < 2 ? null : net.launch,
                  tint: _green,
                )
              : _text('L\'organisateur lance quand tout le monde est là.', size: 13, color: Colors.white70),
        ),
        _errorLine(),
      ],
    );
  }

  /// Ma salle en ligne : mon numéro à donner, et mes amis à inviter d'un toucher.
  Widget _onlineInvites(DuelNet net) {
    final inside = {for (final p in net.players) p.name};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _section('INVITER EN LIGNE'),
        _text(
          'Donne ton numéro ${Telemetry.spaced(net.code)} à ton ami, ou invite-le d\'un toucher : l\'invitation arrive dans son écran Duel.',
          size: 12.5,
        ),
        if (_friends.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final f in _friends)
                if (!inside.contains(f.$2))
                  GlassButton(
                    onTap: _invited.contains(f.$1) ? null : () => _inviteOnline(net, f.$1, f.$2),
                    tint: _invited.contains(f.$1) ? const Color(0x22FFFFFF) : _green,
                    radius: 999,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    child: Text(
                      _invited.contains(f.$1) ? '${f.$2} · invité ✓' : 'Inviter ${f.$2}',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
            ],
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _friendNo,
                keyboardType: TextInputType.number,
                maxLength: 7,
                style: const TextStyle(color: Colors.white, fontSize: 16, letterSpacing: 1.5),
                decoration: softField('Numéro d\'un ami à inviter').copyWith(counterText: ''),
                onTapOutside: (_) => FocusScope.of(context).unfocus(),
              ),
            ),
            const SizedBox(width: 10),
            _action('Inviter', Icons.send_rounded, () {
              final no = _friendNo.text.replaceAll(RegExp(r'\D'), '');
              if (no.length != 6 || no == net.code) {
                return setState(() => _error = 'Le numéro de ton ami a 6 chiffres.');
              }
              _friendNo.clear();
              setState(() => _error = null);
              _inviteOnline(net, no, 'Pilote $no');
            }, tint: _green),
          ],
        ),
      ],
    );
  }

  /// Les pilotes sur mon Wi-Fi qui ne sont pas encore dans ma salle : un toucher, et l'invitation part chez eux.
  Widget _invites_(DuelNet net) => ListenableBuilder(
    listenable: _finder,
    builder: (_, _) {
      final inside = {for (final p in net.players) p.id};
      final out = [
        for (final p in _finder.peers)
          if (!inside.contains(p.id)) p,
      ];
      if (out.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _section('INVITER SUR CE WI-FI'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in out)
                GlassButton(
                  onTap: _invited.contains(p.id)
                      ? null
                      : () {
                          _finder.invite(p);
                          setState(() => _invited.add(p.id));
                        },
                  tint: _invited.contains(p.id) ? const Color(0x22FFFFFF) : _green,
                  radius: 999,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  child: Text(
                    _invited.contains(p.id) ? '${p.name} · invité ✓' : 'Inviter ${p.name}',
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
            ],
          ),
        ],
      );
    },
  );

  Widget _countdown() => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        children: [
          _text('Prépare-toi : le duel part !', size: 18, weight: FontWeight.w900),
          const SizedBox(height: 8),
          TweenAnimationBuilder<double>(
            key: ValueKey(_count),
            tween: Tween(begin: 1.6, end: 1),
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutBack,
            builder: (_, s, child) => Transform.scale(scale: s, child: child),
            child: GamePanel(
              colors: GamePanel.gold,
              edge: GamePanel.goldEdge,
              radius: 40,
              padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 6),
              child: Text(
                '$_count',
                style: const TextStyle(color: Colors.white, fontSize: 72, fontWeight: FontWeight.w900, height: 1.1),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
