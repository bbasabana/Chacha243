import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../trois_d/gpu.dart' as gpu;
import 'package:vector_math/vector_math.dart' as vm;

import '../data/aircraft_types.dart';
import '../app_state.dart';
import '../data/airports.dart';
import '../data/archive.dart';
import '../data/cabin_talk.dart';
import '../data/congo_quiz.dart';
import '../data/eras.dart';
import '../data/history_events.dart';
import '../data/traffic.dart';
import '../data/war_zones.dart';
import '../data/window_animals.dart';
import '../painting/aircraft_painter.dart';
import '../painting/cockpit.dart';
import '../painting/flag_painter.dart';
import '../theme/chacha_colors.dart';
import '../trois_d/avion.dart';
import '../trois_d/moteur.dart';
import '../trois_d/vues.dart';
import '../ui/flight_cam.dart';
import 'achievements.dart';
import 'ads.dart';
import 'checkpoint.dart';
import 'boulevard.dart';
import 'kinshasa_descent.dart';
import 'play_games.dart';
import 'scenery.dart';
import 'telemetry.dart';
import 'tilt_control.dart';

part 'scene_3d.dart';
part 'ville_3d.dart';

enum FlightPhase { ready, rolling, climbing, cruising, approach, ground, crashed, finished }

class HudState {
  const HudState({
    required this.phase,
    required this.year,
    required this.airline,
    required this.flag,
    required this.lives,
    required this.score,
    required this.fuel,
    required this.speed,
    required this.magnetReady,
    required this.medals,
    required this.tiltAvailable,
    required this.altitude,
    required this.speedKmh,
    required this.pitch,
    required this.condition,
    required this.inZone,
    required this.airport,
    required this.firstFlight,
    required this.passengers,
    required this.seats,
    required this.money,
    required this.currency,
    this.finale = false,
    this.scene = false,
    this.planeLow = false,
    this.planeHigh = false,
    this.quiet = false,
    this.cockpit = 1,
    this.showMission = false,
    this.refuel = 0,
    this.reserve = 0,
    this.flightSeconds = 0,
    this.stageSeconds = 0,
    this.stageName = '',
    this.nextStage = '',
    this.armor = 0,
    this.boost = false,
    this.stormRun = false,
    this.stormWave = 0,
    this.countdown = false,
  });

  final FlightPhase phase;
  final double year;
  final String airline;
  final FlagStyle flag;
  final int lives;
  final int score;
  final double fuel;
  final double speed;
  final double magnetReady;
  final int medals;
  final bool tiltAvailable;

  /// Tableau de bord : altitude en pieds, vitesse, assiette (radians), état de l'avion (0-100).
  final double altitude;
  final double speedKmh;
  final double pitch;
  final double condition;
  final bool inZone;

  /// L'aéroport où l'avion est posé (« Kisangani · Bangoka »).
  final String airport;
  final bool firstFlight;

  final int passengers;
  final int seats;

  /// L'argent gagné en vol, dans la monnaie de l'époque (F, Z, NZ, FC).
  final int money;
  final String currency;

  /// La dernière ligne droite : les mois défilent jusqu'au 30 juin 2027.
  final bool finale;

  /// Une scène se joue (la descente sur le boulevard) : le tableau de bord s'efface pour la regarder.
  final bool scene;

  /// L'avion passe derrière le tableau de bord (en bas) ou derrière l'année (en haut) :
  /// le panneau s'efface pour qu'on voie toujours l'avion.
  final bool planeLow, planeHigh, quiet, showMission;

  /// Le tableau de bord du bas : 1 en entier, pâle quand il repasse un instant, 0 caché.
  /// Le ciel calme et l'avion en forme, il laisse toute la place au pilote.
  final double cockpit;

  /// Le plein au sol : 0 aucun, 1 le camion arrive, 2 il remplit, 3 il repart.
  final int refuel;

  /// Le kérosène en réserve (0 à 100) : ce qui déborde du réservoir plein.
  final double reserve;

  /// Le temps passé en vol, et dans l'étape en cours (une zone de guerre, ou le ciel de paix).
  final double flightSeconds, stageSeconds;
  final String stageName;

  /// « Sortie en 1963 dans 1:20 », « Prochaine étape : Rébellions (1964) dans 2:30 ».
  final String nextStage;

  /// Le blindage des kits, de 0 à 0,5.
  final double armor;

  /// TURBO maintenu.
  final bool boost;

  /// La grande tempête de la fin : le pilote tient l'avion (les commandes restent), et la vague en cours (1 à 4).
  final bool stormRun;
  final int stormWave;

  /// Le calendrier J-… se montre quelques secondes au début de chaque mois, puis s'en va.
  final bool countdown;
}

/// Une pique en lingala, écrite à côté de l'avion comme un message de chat.
class Taunt {
  const Taunt(this.text);

  final String text;

  /// Les trois points d'abord, puis le texte lettre à lettre.
  static const dots = 0.9, perLetter = 0.035, stay = 3.2;
  double get seconds => dots + text.length * perLetter + stay;
}

/// Une conversation dans la cabine : deux ou trois répliques, en lingala et en français.
class CabinTalk {
  const CabinTalk(this.lines, {this.at});

  final List<TalkLine> lines;

  /// Où placer les bulles : sur notre avion par défaut, sur l'autre avion quand son pilote parle.
  final Offset Function()? at;
}

/// La fiche de l'avion, glissée à l'écran au départ et à chaque changement d'avion.
class PlaneCard {
  const PlaneCard(this.type, this.airline, this.passengers, this.title);

  final AircraftType type;
  final String airline;
  final int passengers;
  final String title;
}

/// Une mission : prendre des passagers dans une ville et les déposer dans une autre.
class Mission {
  Mission(this.from, this.to, this.count, this.why);

  final Airport from, to;
  final int count;

  /// Ce qui rend l'arrivée difficile (« Goma : guerre et volcan »), ou vide.
  final String why;
  bool boarded = false;
  int hits = 0;

  int get stars => (3 - hits).clamp(1, 3);
}

/// Une question d'histoire (ou sur un animal du Congo) contre du kérosène.
class Quiz {
  const Quiz(this.question, this.options, this.answer, this.event, {this.why, this.photo, this.header});

  /// La photo à regarder pour répondre, et le bandeau du haut (sinon : la panne de kérosène).
  final String? photo, header;

  final String question;
  final List<String> options;
  final int answer;

  /// Le moment d'histoire de la question ; aucun pour une question sur la nature.
  final HistoryEvent? event;

  /// Ce qu'il faut retenir, montré après la réponse.
  final String? why;
}

/// L'argent gagné pour une bonne réponse.
const quizMoney = 1500;

/// Ce qui se passe dans la cabine : le signal des ceintures, ou le service du repas.
enum CabinMode { beltsAsk, beltsPay, beltsFastening, beltsDone, serving, served }

class CabinHud {
  const CabinHud(this.mode, this.progress, this.seats, this.title, this.detail, {this.scared = false});

  /// L'avion vient d'être touché : les passagers lèvent les bras.
  final bool scared;

  final CabinMode mode;

  /// Avancement de l'animation (ceintures qui se bouclent, chariot qui passe), de 0 à 1.
  final double progress;
  final int seats;
  final String title, detail;
}

/// Le menu du repas à bord, proposé au pilote ; le vol attend son choix.
class MealOffer {
  const MealOffer(
    this.passengers, {
    this.canRefuse = false,
    this.number = 1,
    this.food = const [...mealBases, ...mealDishes],
  });

  /// Ce que le chariot propose aujourd'hui, dans l'ordre où on le fait glisser : jamais deux fois le même menu.
  final List<String> food;

  /// Un petit chariot : on n'a que ça aujourd'hui.
  bool get short => food.length <= 5;

  /// Le premier repas du vol, le deuxième…
  final int number;

  final int passengers;

  /// Dès le deuxième repas, le pilote peut aussi dire « Boko lia te » : aujourd'hui, pas de repas.
  final bool canRefuse;
}

/// Un grand tournant : le drapeau d'avant, celui d'après.
class TurningPoint {
  const TurningPoint(this.event, this.before, this.after);

  final HistoryEvent event;
  final FlagStyle before, after;
}

/// Un message de la tour de contrôle : la phrase en lingala, puis sa traduction.
class RadioCall {
  const RadioCall(this.speaker, this.lingala, this.french, {this.offer, this.fuelPrice});

  final String speaker;
  final String lingala;
  final String french;

  /// Une escale proposée : le nom de l'aéroport sur le bouton « Descendre ».
  final String? offer;

  /// Kérosène en alerte : le prix du plein en vol, sur le bouton « Acheter ».
  final String? fuelPrice;
}

/// Une étape : l'avion s'arrête, on lit une seule fois, puis on repart.
/// L'échange des billets : ce que le pilote avait en francs, et ce qu'il a maintenant en zaïres.
/// Un changement de monnaie : le montant passe de l'ancienne à la nouvelle, sous les yeux du joueur.
class MoneySwap {
  const MoneySwap(this.before, this.after, {this.from = 'F', this.to = 'Z'});

  final int before, after;
  final String from, to;

  String get title => 'Tes ${currencyName(from)} deviennent des ${currencyName(to)}';

  /// Le jour où les billets ont changé.
  String get date => switch (to) {
    'Z' => '24 juin 1967',
    'NZ' => 'octobre 1993',
    _ => '30 juin 1998',
  };

  /// La règle de l'échange, en une ligne courte.
  String get rate => switch (to) {
    'Z' => '1 zaïre = 1 000 francs',
    'NZ' => '1 nouveau zaïre = 3 millions de zaïres',
    _ => '1 franc congolais = 100 000 nouveaux zaïres · et une prime de pilote',
  };
}

/// La grande annonce au milieu de l'écran pendant la tempête de la fin : « VAGUE 2 · MUR D'ORAGES ».
class StormCall {
  const StormCall(this.kicker, this.title, this.line, {this.color = 0, this.low = false});

  final String kicker, title, line;

  /// 0 bleu, 1 rouge, 2 or, 3 vert.
  final int color;

  /// L'avion vole en haut : l'annonce passe plus bas, pour ne jamais le cacher.
  final bool low;
}

/// Une arche : l'avion passe dedans. En mai 2027, chacune compte les jours avant le 30 juin ; dans les moments
/// bonus d'avant, elle porte son numéro.
class _Ring {
  _Ring(this.x, this.y, this.text, this.style);

  double x;
  final double y;
  final String text;
  final int style;
  bool done = false, passed = false;

  /// Le moment où l'avion l'a traversée : l'arche grandit et s'efface.
  double at = -1;
  TextPainter? label;
}

class StagePause {
  const StagePause(
    this.kicker,
    this.title,
    this.text, {
    this.people = const [],
    this.acclaim = false,
    this.war = false,
    this.tribute,
  });

  final String kicker, title, text;

  /// Un hommage (Mobutu, Étienne Tshisekedi, Dikembe Mutombo) : la grande photo, puis le texte.
  final HistoryEvent? tribute;

  /// Les visages de l'étape.
  final List<HistoryEvent> people;

  /// Étape réussie : la foule acclame le commandant.
  final bool acclaim;
  final bool war;
}

/// Une réplique vue sur la caméra de la cabine, et le siège de celui qui parle.
class CabinCameraShot {
  const CabinCameraShot(this.line, this.seat);

  /// Sans réplique : on regarde seulement les passagers dans les secousses.
  final TalkLine? line;
  final int seat;
}

/// Qui parle dans une scène : sa bulle change de couleur, sans jamais écrire son nom (le 207, le roulage…).
enum SceneVoice { pilot, tower, cabin, street, bus, police }

/// Une réplique d'une scène (la descente sur le boulevard) : la phrase, sa traduction si elle est en lingala.
/// [duo] : le commandant et le copilote la disent ensemble.
class SceneLine {
  const SceneLine(this.voice, this.text, [this.french, this.duo = false]);

  final SceneVoice voice;
  final String text;
  final String? french;
  final bool duo;
}

/// Une descente sur le boulevard : ses répliques et leurs moments, puis quand on passe au pare-brise,
/// à la ville vue de haut, à la rue, à l'élan, au décollage et à la fin. [layout] dit comment la rue est disposée.
class _BScene {
  const _BScene(
    this.layout,
    this.lines,
    this.lineAt, {
    required this.cockpit,
    required this.aerial,
    required this.street,
    required this.elan,
    required this.lift,
    required this.end,
    this.boost = 0.9,
    this.outro = -1,
  });

  final int layout;
  final List<SceneLine> lines;
  final List<double> lineAt;
  final double cockpit, aerial, street, elan, lift, end;

  /// Après le décollage, on revient au pare-brise jusqu'à la fin (le Mondial) ; -1 sinon.
  final double outro;

  /// Ce que l'élan ajoute à la vitesse de la rue.
  final double boost;
}

/// L'escale au sol : le plein, l'entretien, les contrôles.
class StopoverHud {
  const StopoverHud(
    this.airport,
    this.fuel,
    this.repair,
    this.checks,
    this.step, {
    this.rescue = false,
    this.boarding,
    this.boardingLabel = '',
    this.fleet = const [],
    this.current,
    this.bill = '',
  });

  final String airport;
  final double fuel, repair, checks;
  final String step;
  final bool rescue;

  /// Embarquement ou débarquement des passagers d'une mission (null : pas de mission ici).
  final double? boarding;
  final String boardingLabel;

  /// Les avions de l'époque, au choix pendant l'escale.
  final List<AircraftType> fleet;
  final AircraftType? current;

  /// Ce que l'escale a coûté : droits d'atterrissage et kérosène.
  final String bill;
}

/// Une fiche d'histoire affichée pendant le vol.
class StoryCard {
  const StoryCard(this.event, {this.caught = true, this.label});

  final HistoryEvent event;
  final bool caught;

  /// Une étiquette à la place de « Moment marquant » (« Escale », « Nouvelle monnaie »).
  final String? label;
}

/// Une annonce courte en haut de l'écran (nouvelle compagnie, nouveau drapeau…).
class FlightBanner {
  const FlightBanner(this.title, this.subtitle, {this.color = ChachaColors.yellow, this.typed = false});

  final String title;
  final String subtitle;
  final Color color;

  /// La ligne s'écrit lettre après lettre, comme quelqu'un qui parle (le commandant au-dessus du fleuve).
  final bool typed;
}

/// La zone de turbulence en cours, pour le tableau de bord.
class ZoneHud {
  const ZoneHud(this.zone, this.wave, this.waves, this.jets, this.active, this.progress);

  final WarZone zone;

  /// La vague en cours (ou la prochaine, entre deux vagues), sur [waves] vagues, avec [jets] avions.
  final int wave, waves, jets;
  final bool active;
  final double progress;
}

/// Un avion de chasse noir : il arrive de face, annoncé par un signal rouge au bord de l'écran.
class _Jet {
  _Jet(
    this.x,
    this.y,
    this.wait,
    this.speed,
    this.drift, {
    this.missile = false,
    this.part = false,
    this.heli = false,
    this.shots = 0,
    this.stopX = 0,
    this.aimed = false,
    this.guide = false,
    this.roquette = false,
    this.modele = 'chasseur',
  });

  /// Un missile guidé : il corrige sa route vers toi, puis perd ta trace quand il est tout près.
  final bool guide;

  /// Une roquette : petite, elle vient par salves de trois.
  final bool roquette;

  /// Le type de l'avion de chasse : le Fouga Magister des années 60, le Mirage, le MiG-21, le Su-25…
  final String modele;

  /// Un missile tiré par un chasseur qui vole avec toi : il avance à sa seule vitesse, on a le temps de l'esquiver.
  final bool aimed;

  /// Un hélicoptère de combat : lent, il se tient au-dessus de toi et tire.
  final bool heli;

  /// Un chasseur qui s'arrête devant toi (ou un hélicoptère) : il cherche ta hauteur,
  /// tire ses missiles l'un après l'autre, puis s'en va.
  bool get hunter => shots > 0 || stopX > 0;
  int shots;
  final double stopX;
  double fireT = 1.2, age = 0, vy = 0, leaveT = 0;
  bool leaving = false;

  /// Il s'en va tout droit, plein gaz, et s'efface au loin : de 0 (là) à 1 (disparu).
  double gone = 0;

  /// Un avion de la crise dans la crise (le Sud-Kasaï) : bleu, avec une bande jaune.
  final bool part;

  double x, y;

  /// Un missile : petit, rapide, il file vers l'avion.
  final bool missile;

  /// Attente avant le signal, puis durée du signal.
  double wait, warn = 0.9;
  final double speed;
  final double drift;
  bool hit = false;
}

enum _PickupKind { medal, star, fuel, repair, ball }

class _Pickup {
  _Pickup(this.kind, this.x, this.y, {this.event, this.label, this.slow = false, this.ad});

  /// La marque qui offre ce bidon, s'il y en a une.
  final Ad? ad;

  /// Lumumba et Kasa-Vubu passent lentement : on a le temps de les voir et de les attraper.
  final bool slow;

  final _PickupKind kind;
  double x, y;
  final HistoryEvent? event;
  final TextPainter? label;
  bool taken = false;

  double get radius => switch (kind) {
    _PickupKind.medal => 34,
    _PickupKind.star => 18,
    _PickupKind.fuel => 20,
    _PickupKind.repair => 26,
    _PickupKind.ball => 22,
  };
}

/// Un avion d'une autre compagnie qui croise le nôtre, plus loin dans le ciel.
class _Traffic {
  _Traffic(this.airline, this.type, this.x, this.y, this.to, this.scale);

  final ForeignAirline airline;
  final AircraftType type;
  double x, y;
  final String to;
  final double scale;
  bool talked = false;
  TextPainter? label;
}

/// Un oiseau d'une volée : il bat des ailes et passe à côté de l'avion.
class _Bird {
  _Bird(this.x, this.y, this.phase);

  double x, y;
  final double phase;
  bool hit = false;
}

/// Ce qui s'envole vers un compteur quand on l'attrape : une pièce, une étoile, une goutte de kérosène.
enum _FlyKind { coin, star, drop }

class _Flyer {
  _Flyer(this.kind, this.from, this.ctrl, this.target, this.delay);

  final _FlyKind kind;
  final Offset from, ctrl;
  final String target;
  double delay;
  double age = 0;
  static const life = 0.72;
}

/// Les épreuves du ciel en temps de paix, à partir de 1975.
enum _HazardKind { strike, smoke, drone, twister, wall }

/// La foudre sous un nuage noir, une colonne de fumée de feu de brousse, ou un drone.
class _Hazard {
  _Hazard(this.kind, this.x, this.y, this.size, this.phase);

  final _HazardKind kind;
  double x, y;

  /// La foudre : la longueur de l'éclair sous le nuage. La fumée : la largeur de la colonne.
  final double size;
  final double phase;
  double age = 0;
  bool hit = false, passed = false;
}

class _Cloud {
  _Cloud(this.x, this.y, this.r, this.depth, {this.storm = false});

  double x, y;
  final double r, depth;
  final bool storm;
  double flash = 0;
}

/// Une grosse bulle : un malheur du quotidien congolais qui barre la route.
class _Bubble {
  _Bubble(this.x, this.y, this.r, this.label, this.phase);

  double x, y;
  final double r, phase;
  final TextPainter label;
}

/// Le passage d'une année : une ligne dorée que l'avion franchit.
class _YearGate {
  _YearGate(this.x, this.label);

  double x;
  final TextPainter label;
}

class _Particle {
  _Particle(
    this.x,
    this.y,
    this.vx,
    this.vy,
    this.life,
    this.color,
    this.size, {
    this.smoke = false,
    this.glow = false,
  });

  /// La fumée monte et grossit au lieu de tomber.
  final bool smoke;

  /// Une étincelle de feu : une petite boule lumineuse plutôt qu'un confetti.
  final bool glow;

  double x, y, vx, vy, life;
  final Color color;
  final double size;
  double age = 0;
  double rot = 0;
}

/// Une boule de feu qui monte du sol, puis éclate en étincelles aux couleurs d'un drapeau.
class _Shell {
  _Shell(this.x, this.y, this.vy, this.wait, this.fuse, this.colors);

  double x, y, vy, wait, age = 0;
  final double fuse;
  final List<Color> colors;
}

/// Un passage de la régie : un seul message à l'écran, puis un temps de silence avant le suivant.
class _Cue {
  _Cue(
    this.show,
    this.seconds, {
    this.hide,
    this.done,
    this.hold = false,
    this.urgent = false,
    this.still,
    this.story,
    this.at = 0,
  });

  /// L'année d'une fiche d'histoire : elle doit passer dans son année, avant les conseils ordinaires.
  final double? story;

  /// Le moment où le message a été mis dans la file.
  final double at;

  /// Encore vrai au moment de passer ? Un message périmé (« le kérosène va finir » après un plein) est sauté.
  final bool Function()? still;

  /// Passé devant les autres (une zone, l'Indépendance) : jamais jeté quand la file déborde.
  final bool urgent;

  final VoidCallback show;
  final VoidCallback? hide;
  final double seconds;

  /// Le message s'en va plus tôt dès que c'est fini (une escale acceptée, un repas servi).
  final bool Function()? done;

  /// Un moment qui attend le joueur : la régie patiente jusqu'à [done].
  final bool hold;
}

/// Le vol de 1960 à 2026 : décollage de Léopoldville, puis les années défilent.
class ChachaGame extends FlameGame {
  ChachaGame(this.type);

  /// L'avion change avec l'histoire : nouvelle compagnie, nouvel avion.
  AircraftType type;

  final hud = ValueNotifier<HudState?>(null);

  /// Les passagers changent à chaque escale : ce numéro change leurs tenues et leurs places.
  static int crowd = 0;

  /// Où sont les compteurs à l'écran (« points », « money », « fuel ») : ce qu'on attrape y vole.
  final anchors = <String, Offset>{};

  /// L'espace de l'écran de jeu, pour placer les compteurs dans le même repère que le jeu.
  RenderBox? Function()? space;

  /// Un compteur qui reçoit une pièce, une étoile ou une goutte sautille.
  final bumpMoney = ValueNotifier<int>(0), bumpPoints = ValueNotifier<int>(0), bumpFuel = ValueNotifier<int>(0);
  final _flyers = <_Flyer>[];
  final card = ValueNotifier<StoryCard?>(null);
  final banner = ValueNotifier<FlightBanner?>(null);
  final zoneHud = ValueNotifier<ZoneHud?>(null);
  final radio = ValueNotifier<RadioCall?>(null);
  final stopover = ValueNotifier<StopoverHud?>(null);

  /// Les médaillons attrapés pendant ce vol, pour la liste des dates.
  final caught = <String>{};

  /// Appelé une fois au 30 juin 2027, pour la musique.
  VoidCallback? onFinale;

  /// Appelé quand un moment a sa chanson (clé de momentSongs).
  void Function(String song, {double? level, bool loop})? onSong;

  final planeCard = ValueNotifier<PlaneCard?>(null);
  final mission = ValueNotifier<Mission?>(null);
  final quiz = ValueNotifier<Quiz?>(null);
  final turningPoint = ValueNotifier<TurningPoint?>(null);
  final cabin = ValueNotifier<CabinHud?>(null);
  final meal = ValueNotifier<MealOffer?>(null);
  final talk = ValueNotifier<CabinTalk?>(null);
  final taunt = ValueNotifier<Taunt?>(null);
  double _tauntUntil = 0;

  int _hitCount = 0;

  /// Premier missile, deuxième, troisième : chaque fois une autre parole.
  void _teaseHit() {
    _tease(Lingala.hits[_hitCount++ % Lingala.hits.length]);
    if (_failWhy == 'Missile' && _vuesCabine < 2 && _missileCries < 1 && _camTalk == null && passengers > 0) {
      _vuesCabine++;
      _converse([missileTalks[_missileCries++]], first: true);
    }
  }

  int _missileCries = 0;

  void _tease(String text) {
    // La même pique encore à l'écran : elle reste, sans se réécrire.
    if (taunt.value?.text == text && t < _tauntUntil) {
      _tauntUntil = math.max(_tauntUntil, t + Taunt.stay);
      return;
    }
    final m = Taunt(text);
    taunt.value = m;
    _tauntUntil = t + m.seconds;
  }

  /// La caméra de la cabine : qui parle en ce moment (null : l'écran est rangé).
  final cabinCamera = ValueNotifier<CabinCameraShot?>(null);

  /// Le hublot : un animal du Congo passe derrière la vitre, quand le ciel est libre.
  final windowView = ValueNotifier<WindowAnimal?>(null);

  /// Une caméra de vol : l'avion vu de dehors, le radar, ou le poste de pilotage. Le vol attend pendant qu'on regarde.
  final flightCam = ValueNotifier<FlightCam?>(null);
  double _nextFlightCam = -1, _flightCamWait = 0, _cruiseSince = 0;
  int _flightCamCount = 0;
  Airport? _legFrom;

  /// L'étape à lire : le vol attend (null : on pilote).
  final stagePause = ValueNotifier<StagePause?>(null);
  final _pauses = <StagePause>[];
  double _pauseWait = 0;

  /// Vrai une fois l'avion posé à Kinshasa le 30 juin 2027 : l'écran joue la fête.
  final homecoming = ValueNotifier<bool>(false);

  /// Fait monter ou baisser la chanson en cours (niveau de 0 à 1, en secondes).
  void Function(double level, double seconds)? onSwell;

  /// Après un crash, l'avion se répare avant de reprendre : 1 500 dans la monnaie du moment.
  /// Sans assez d'argent ni de points, on ne peut pas reprendre : on recommence en 1960 pour récolter.
  static const repairFee = 1500;
  String repairBill = '';

  /// Les droits d'escale, toujours 1 000 dans la monnaie du moment ; le kérosène se paie en plus.
  static const landingFee = 1000;

  /// Le kérosène d'avion coûte cher : 30 par pourcent du réservoir, 3 000 pour un plein complet.
  static const fuelPrice = 30;

  /// Le portefeuille : on gagne en volant, en livrant des passagers, en attrapant des médaillons.
  int money = 3000;

  /// Pour les tests : poser tout de suite une question de kérosène.
  bool quizNow = false;

  /// Pour les captures : montrer tout de suite « fiche », « tournant » ou « quiz » après l'avance.
  String? showcase;

  /// Le dernier point de reprise posé pendant ce vol.
  final checkpoint = ValueNotifier<Checkpoint?>(null);

  final tilt = TiltControl();
  math.Random _rng = math.Random();

  /// Un duel entre amis : rien n'est enregistré (ni point de reprise, ni classement), et tous partent de la même graine.
  bool duel = false;

  set duelSeed(int seed) {
    _duel = true;
    _rng = math.Random(seed);
  }

  bool _duel = false;

  bool get _offRecord => autopilot || duel;

  /// Les pilotes juste devant moi au classement (nom, place, meilleure année), lus avant le vol.
  /// Quand l'avion dépasse leur année, on le dit : on voit qu'on monte.
  List<(String, int, int)> rivals = const [];
  final _passed = <int>{};

  /// Combien de pilotes du classement ce vol a déjà dépassés.
  int get rivalsPassed => _passed.length;

  void _passRivals() {
    if (_offRecord || _zone != null) return;
    for (final (name, place, best) in rivals) {
      if (year.floor() <= best || !_passed.add(place)) continue;
      _queueBanner(
        FlightBanner(
          'Tu dépasses $name au classement !',
          '$name volait jusqu\'en $best · tu prends la ${place == 1 ? '1re' : '${place}e'} place',
          color: const Color(0xFF7CF0A6),
        ),
        seconds: 5,
      );
      onSound?.call('etoile');
      return;
    }
  }

  // Entrées
  bool boost = false;

  /// TURBO bloqué : un appui court l'allume et il reste allumé ; un autre appui l'arrête.
  /// Garder le pouce dessus marche toujours : il s'arrête quand on lâche.
  bool turboLock = false;
  DateTime? _turboDownAt;
  bool _turboStopping = false;

  void turboPress(bool down) {
    if (down) {
      _turboDownAt = DateTime.now();
      _turboStopping = turboLock;
      boost = true;
    } else {
      final quick =
          _turboDownAt != null && DateTime.now().difference(_turboDownAt!) < const Duration(milliseconds: 300);
      if (_turboStopping) {
        turboLock = false;
        boost = false;
      } else if (quick && phase == FlightPhase.cruising) {
        // On ne bloque le TURBO qu'en vol : sur la piste, on le garde appuyé pour décoller.
        turboLock = true;
      } else {
        boost = false;
      }
    }
    _pushHud();
  }

  /// Mode démo (bande-annonce, tests) : l'avion se pilote seul.
  bool autopilot = false;
  double timeScale = 1;

  /// Pour les tests et les captures : commencer directement en vol à cette année.
  double? startYear;

  /// Pour les captures : simuler ces secondes de vol dès le chargement.
  double warmup = 0;
  int startScore = 0, startMedals = 0;

  /// L'argent qui restait au crash : à la reprise, on ne retrouve pas ce qu'on a dépensé.
  int? startMoney;

  /// Les aéroports dont le changement de nom a déjà été dit pendant ce vol.
  final _renameSaid = <String>{};

  /// La ville de l'aéroport du point de reprise.
  String? startAirport;

  /// Le temps de vol déjà fait avant la reprise.
  double startSeconds = 0;

  /// Pour les tests : kérosène au départ (0-100).
  double? startFuel;
  double keyX = 0, keyY = 0;
  Offset? touchTarget;

  // État du vol
  FlightPhase phase = FlightPhase.ready;
  double t = 0, phaseTime = 0;
  double year = 1960.5;
  double worldX = 0;
  double groundSpeed = 0;
  double climb = 0;
  double planeX = 0, planeY = 0, vy = 0, vx = 0, pitch = 0, gear = 1;
  double climbStartY = 0;
  int lives = 3, score = 0, medals = 0;
  double fuel = 100;
  double invulnerable = 0, shake = 0, flash = 0, slowMo = 0;
  double magnetTime = 0, magnetCooldown = 0;
  final _bubbles = <_Bubble>[];
  final _yearGates = <_YearGate>[];
  double _skyAt = -1, _pauseClosedAt = -100;

  /// Une question ne porte que sur ce que le joueur a déjà vu annoncé.
  final _told = <String>{};

  /// Les fiches déjà lues pendant ce voyage, gardées d'un crash à l'autre : un moment ne passe qu'une fois.
  final _seen = <String>{};
  int _gateYear = 0;

  double stormUntil = -1, _nextStorm = 0, _nextStar = 0, _nextFuel = 6;
  double _hudTimer = 0;
  int _nextEvent = 0;
  late AirlineEra _airline;
  late FlagEra _flag;

  final _clouds = <_Cloud>[];
  final _pickups = <_Pickup>[];
  final _particles = <_Particle>[];
  TextPainter? _truckLabel;
  final _trail = <Offset>[];
  final _jets = <_Jet>[];

  // Zones de turbulence
  WarZone? _zone;
  String _failWhy = '';

  // L'entretien en vol : un anneau bleu parcourt l'avion, l'état remonte jusqu'à 100 %.
  double _maintT = -1, _maintFrom = 100;
  static const _maintTime = 3.2;

  /// Après l'Indépendance, quelques secondes seulement avant d'annoncer la sécession du Katanga.
  static const _katangaWait = 1.0;
  double _indepDone = -1;
  // Seulement pour un vol parti du 30 juin 1960 : une reprise en 1961 ou 1962 retrouve la guerre tout de suite.
  bool get _katangaWaiting => _nextZone == 0 && _indepDone >= 0 && t - _indepDone < _katangaWait;

  /// Les guerres du Shaba et de l'AFDL sont dures : deux kits d'entretien y viennent toujours.
  static const _kitZones = [1977.2, 1996.8];

  // La ligne droite : la tour demande le TURBO dans un ciel dégagé, l'avion file sans obstacle.
  double _straightT = -1, _straightHeld = 0, _nextStraight = 70;
  static const _straightTime = 9.0;

  // Les ceintures oubliées : un signal d'alarme, puis la faute se paie dans les turbulences.
  bool _beltPenalty = false;

  /// Les ceintures s'attachent seules, une seule fois pour tout le voyage : un message, puis plus jamais.
  bool _beltsFastened = false;

  /// Après une faute de ceintures, le signal revient jusqu'à ce que les passagers soient attachés.
  double _beltsQueuedAt = -100;

  /// Le blindage gagné avec les kits : chaque kit retire 10 % des dégâts, jusqu'à 50 %.
  double armor = 0;
  double _hurt(double d) => d * (1 - armor);

  /// Traverser un nuage noir secoue et abîme l'avion, sans coûter une vie : on le voit tout de suite.
  /// Seul un avion à 0 % d'état finit par tomber.
  /// Ce que le pilote crie quand l'avion entre dans un nuage noir.
  final shout = ValueNotifier<String?>(null);

  /// L'échange des billets en cours (des francs aux zaïres), le temps de l'animation.
  final moneySwap = ValueNotifier<MoneySwap?>(null);

  /// L'entretien au hangar en cours : de 0 à 1, null quand il n'y en a pas.
  final maint = ValueNotifier<double?>(null);
  double _shoutUntil = 0, _nextShout = 0;
  int _shouts = 0;

  /// Ce que crie le pilote quand il cogne le nuage noir : en lingala, avec la traduction dessous.
  /// Jamais deux fois le même cri de suite : on tire dans un sac, et le sac se remplit quand il est vide.
  static const _cries = [
    ('Mama nanga !', 'Ma mère !'),
    ('Nzambe na ngai !', 'Mon Dieu !'),
    ('Yesu na ngai !', 'Mon Jésus !'),
    ('Tata na ngai !', 'Mon père !'),
    ('Yo, ezali makasi !', 'Ça, c\'est dur !'),
    ('Likambo nini oyo ?', 'C\'est quoi cette affaire ?'),
    ('Mbula ya makasi !', 'Quelle pluie !'),
    ('Nkake !', 'L\'éclair !'),
    ('Mopepe makasi !', 'Quel vent !'),
    ('Simba makasi, pilo !', 'Tiens bon, pilote !'),
    ('Bandeko, bokanga mikaba !', 'Les amis, attachez vos ceintures !'),
    ('Ekoleka !', 'Ça va passer !'),
  ];
  final _crySack = <int>[];

  void _cry() {
    if (t < _nextShout || stormCall.value != null) return;
    if (_crySack.isEmpty) {
      // « Mama nanga ! » ouvre toujours le premier sac ; ensuite, tout est mélangé.
      _crySack.addAll([for (var i = 1; i < _cries.length; i++) i]..shuffle(_rng));
      if (_shouts == 0) _crySack.insert(0, 0);
      if (_shouts > 0) _crySack.insert(_rng.nextInt(_crySack.length), 0);
    }
    final (lingala, french) = _cries[_crySack.removeAt(0)];
    _shouts++;
    shout.value = '$lingala\n$french';
    _shoutUntil = t + 1.8;
    _nextShout = t + 2.5;
  }

  void _stormHit([String what = 'Orage']) {
    if (_finaleT >= 0) return _finaleJolt(what);
    if (invulnerable > 0) return;
    if (what == 'Orage') _cry();
    final d = _hurt(10);
    condition = math.max(0, condition - d);
    invulnerable = 1.5;
    shake = math.max(shake, 0.35);
    _turbulence = math.max(_turbulence, 1.2);
    onBuzz?.call(160, 160);
    _wearArmor();
    _float('$what · −${d.round()} % état', planeX, planeY - 40 * _unit, const Color(0xFFFFB04A));
    _pushHud();
  }

  /// La protection des kits s'use : chaque choc en retire 5 points.
  void _wearArmor() {
    if (armor <= 0) return;
    armor = math.max(0, armor - 0.05);
    _float('Protection ${(armor * 100).round()} %', planeX, planeY + planeLength * 0.35, const Color(0xFF8FD0FF));
  }

  /// Les petits textes qui montent d'un objet attrapé (« +16 % en réserve »).
  final _floats = <(TextPainter, double, double, double)>[];

  /// L'argent dépensé est perdu pour de bon : le point de reprise garde ce qui reste.
  void _keepMoney() {
    if (_offRecord) return;
    final cp = checkpoint.value;
    if (cp == null) return;
    cp.money = money;
    cp.seconds = _flightT;
    cp.save();
  }

  int _flownMoney = 0;
  double _nextEarnFloat = 45;

  /// De l'argent gagné : il entre dans le portefeuille et s'affiche en vert au-dessus de l'avion.
  void _earn(int amount, String why) {
    if (amount <= 0) return;
    money += amount;
    _earnFloat(amount, why);
    _fly(_FlyKind.coin, planeX, planeY, 'money', n: (2 + amount ~/ 60).clamp(2, 8));
  }

  void _earnFloat(int amount, String why) {
    final y = math.max(_h * 0.2 + 22 * _unit, planeY - planeLength * 0.6);
    _float('+${_cash(amount)} ${currencyAt(year)} · argent gagné ($why)', planeX, y, const Color(0xFF7CF29A));
  }

  void _float(String text, double x, double y, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: 15 * _unit,
          fontWeight: FontWeight.w900,
          shadows: const [Shadow(color: Color(0xAA000000), blurRadius: 4)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    // Jamais hors de l'écran ni sous les panneaux du haut.
    // Un texte plus large que l'écran reste centré, sans faire tomber le jeu.
    final half = tp.width / 2 + 8;
    final fx = half * 2 >= _w ? _w / 2 : x.clamp(half, _w - half);
    _floats.add((tp, fx, y.clamp(_h * 0.2, _h * 0.8), 1.6));
  }

  void Function()? onHush;

  /// Le grondement de la guerre, en boucle sous la musique.
  void Function(bool on)? onSuspense;

  /// Le réservoir de secours : ce qui déborde du plein y va, on le verse quand le kérosène manque.
  double reserve = 0;
  bool _reserveSaid = false;

  /// Le temps en vol depuis le décollage, celui de l'étape en cours, celui depuis le dernier décollage.
  double _flightT = 0, _stageT = 0, _airT = 0, _zoneWarnT = -99;

  /// Le moment de l'Indépendance au premier vol : 0 pas encore, 1 en cours, 2 passé.
  int _indep = 0;
  double _indepT = 0, _indepShown = 1e9, _indepAt = 0;

  /// Le départ du 30 juin 1960, pas à pas : l'annonce, la bulle de l'Indépendance, les deux visages,
  /// l'objectif du commandant, les ceintures.
  int _indepStep = 0;

  /// Les pénuries : pendant ces mois-là, aucun bidon ne vient. Il faut tenir avec ses réserves.
  static const _shortages = [
    (1973.8, 1974.6, 'Choc pétrolier', 'Le prix du pétrole explose dans le monde'),
    (1991.7, 1992.3, 'Pillages de Kinshasa', 'Les dépôts de carburant sont vides'),
  ];
  int _shortageSaid = 0;
  (double, double, String, String)? get _shortage {
    for (final x in _shortages) {
      if (year >= x.$1 && year < x.$2) return x;
    }
    return null;
  }

  // Le camion-citerne au sol : il arrive, branche le tuyau, remplit, puis repart.
  double _truckT = -1, _fuelFrom = 0, _fuelTo = 0;

  // L'embarquement : la file monte à bord avant le premier décollage, et aux escales de mission.
  static const _boardTime = 13.0;

  /// La caméra se rapproche de la passerelle pendant que les passagers montent, puis recule.
  double _boardZoom = 0, _escaleZoom = 0;
  bool get boarding => _boardT >= 0 && phase == FlightPhase.ready;
  double _boardT = -1, _boardK = -1;

  /// Le moment où le bus et l'escalier sont partis : avant, pas de décollage.
  double _pisteLibre = -1e9;
  int _boardTarget = 0, _boardCount = 0;

  // La caméra de la cabine : une conversation à la fois, à la place de tout autre message.
  double _camNext = 0, _camLineEnd = 0, _busyAt = 0;
  StagePause? _partIntro;
  bool _camClosed = false;
  List<TalkLine>? _camTalk;
  int _camLine = 0, _camFrom = 0;
  final _camUsed = <int, int>{};
  static const _truckIn = 3.2, _truckPlug = 1.0, _truckOut = 3.0;
  double get _truckFill => math.max(2.5, (_fuelTo - _fuelFrom) / 100 * 9);
  int get _truckStep => _truckT < _truckIn + _truckPlug
      ? 1
      : _truckT < _truckIn + _truckPlug + _truckFill
      ? 2
      : 3;
  bool _startSent = false;
  int _yearSent = 0;
  bool _eightiesSaid = false;
  int _nextZone = 0, _wave = 0, _wavesCleared = 0, _decade = 0;

  /// Le temps passé dans la zone en cours, et le temps qu'elle dure : jamais plus de cinq minutes.
  double _zoneT = 0;
  double _zoneBudget(WarZone z) => math.min(300, 180 + z.waves * 20).toDouble();
  bool _waveActive = false;
  double _waveDelay = 0, _zoneFade = 0, _peace = 0;

  /// Une nouvelle compagnie au milieu d'une guerre (Air Congo en 1961) : le ciel reste calme jusque-là,
  /// le temps de sentir le changement d'avion. Les avions de chasse reviennent après.
  double _eraCalm = 0;
  bool _eraPending = false;

  // Escales
  double condition = 100;
  double _runwayOrigin = 0, _offerAt = 0, _nextOffer = 0, _nextKit = 6;
  bool _offerPending = false,
      _wrecked = false,
      _rescue = false,
      _cueGear = false,
      _cueRunway = false,
      _lowFuelSaid = false;
  Airport? _airport;
  int _airportIndex = 0, _takeoffs = 0;
  double _approachT = 0, _approachY0 = 0, _approachSpeed = 0, _prevShift = 0, _climbFrom = 0;
  /// L'embarquement qui s'achève : quand, où, dans quel sens ; le bus et la passerelle repartent ensuite.
  double _boardFin = -1e9, _boardX = 0, _boardDernier = 0;
  bool _boardOut = false;

  /// L'escale : la fin de l'entretien, l'endroit où l'avion s'est garé, et son écart à la piste pendant le grand tour.
  double _sFin = 4.5, _parkX = 0, _tourZ = 0;

  /// Quand l'avion commence à rouler, et combien de temps dure son tour par la voie de circulation.
  double get _depart => _sFin + 1 + (_rescue ? 2.5 : 0.0);
  static const _tourDure = 8.0;

  /// Le cap de l'avion pendant ce tour : un demi-tour, une ligne droite, un autre demi-tour.
  double get _capTour {
    final s = _service - _depart;
    return math.pi * (_smooth((s - 0.9) / 2.6) + _smooth((s - 4.5) / 2.6));
  }

  /// Sur le boulevard, l'avion a vraiment posé ses roues.
  bool _surChaussee = false;

  double _service = -1, _fuelAtLanding = 0, _conditionAtLanding = 0;

  // Passagers, missions, quiz, grands tournants
  int passengers = 0;
  int _quizCount = 0, _stopPurpose = 0; // 0 escale, 1 embarquement, 2 débarquement
  double _nextMission = 0, _nextQuiz = 50, _quizWait = 0, _boil = 0;
  double _missionSince = 0, _tutorial = 0;
  bool _gusty = false;
  final _askedQuiz = <String>{};

  // Cabine : ceintures, repas, argent
  double _nextBelts = 40,
      _nextMeal = 75,
      _cabinT = 0,
      _beltsDeadline = 0,
      _turbulence = 0,
      _moneyAcc = 0,
      _mealWait = 0;
  double _fuelTarget = 100;
  String _lastCurrency = 'F', _bill = '';

  // Volcan
  double _volcanoX = -1e9, _volcanoUntil = 0, _nextBomb = 0;

  /// La chaleur du volcan : trop bas, près du cratère, l'avion prend feu.
  double _heat = 0;
  bool _heatSaid = false;

  // Le fleuve Congo
  double _riverStart = -1e9, _riverUntil = 0, _nextRiver = 80, _riverFlow = 0, _riverSprayAt = 0;
  final _bombs = <_Particle>[];

  // Finale
  final _gifts = <_Particle>[];

  /// La dernière ligne droite commence en octobre 2026 : la grande tempête, pilotée jusqu'en mai,
  /// puis le pilote automatique descend vers Kinshasa pour le 30 juin 2027.
  static const _finaleFrom = 2026.75;

  /// Du Mondial 2026 à l'arrivée, le voyage touche à sa fin : plus d'escale ni de mission, le kérosène suit.
  static const _lastLegFrom = 2026.46;
  bool get _lastLeg => year >= _lastLegFrom;
  static const _homeYear = 2027.44;
  double _finaleT = -1, _finaleYear0 = 0, _gapY = 0, _wallX = -1e9;
  int _finaleStep = 0;
  bool _homeApproach = false;

  /// La grande tempête : d'octobre 2026 à la fin d'avril 2027, le pilote tient l'avion pendant [_stormLength]
  /// secondes (turbulences, murs d'orages, foudre, puis tout à la fois) ; en mai, le pilote automatique prend
  /// la main et ramène l'avion à N'djili en [_autoLength] secondes, sans traîner.
  static const _stormEnd = 2027.33, _stormLength = 58.0, _autoLength = 11.0;
  bool _autoHome = false, _wallCounted = true, _wallHit = false;
  double _autoT = 0, _rush = 1, _finaleRain = 0, _callUntil = 0;

  /// L'horloge de la tempête : elle s'arrête quand une fiche se lit, pour qu'un seul message passe à la fois.
  double _stormClock = 0;

  /// « La grande tempête » s'annonce une fois la fiche en cours lue.
  bool _stormSaid = false;
  int _stormWave = 0, _wallsPassed = 0, _stormHits = 0;

  /// Le mois du calendrier, et jusqu'à quand il reste à l'écran.
  int _finaleMonth = -1;
  double _countdownUntil = 0;

  /// Les arches de mai et juin, ou celles d'un moment bonus.
  final _rings = <_Ring>[];

  /// Les moments bonus d'avant 2027 : quelques années calmes, loin des guerres, une course à la Subway Surfers.
  /// 0 : les arches ; 1 : l'ouragan (turbulences, vitesse, un mur d'orages) ; 2 : les arches dans l'ouragan.
  static const _bonusYears = [1968.3, 1981.4, 1988.6, 2006.4, 2018.3];
  static const _bonusKinds = [0, 1, 0, 1, 2];
  int _bonusNext = 0, _bonusKind = 0, _bonusStep = 0;
  double _bonusT = -1;

  /// La prochaine grande annonce « Orage en vue » possible.
  double _nextStormCall = 0;

  /// L'annonce de la vague en cours, au milieu de l'écran.
  final stormCall = ValueNotifier<StormCall?>(null);

  // Cabine qui parle, louange des moments difficiles
  double _nextTalk = 0, _nextComfort = 0, _nextChat = 40;

  /// Plus le pays avance, plus le ciel est dur : de 0 en 1960 à 1 en 2027.
  double get _level => ((year - 1960) / 67).clamp(0.0, 1.0);

  /// On ne garde jamais plus de cinq vies : un crash reste toujours possible.
  static const _maxLives = 5;

  /// Après une épreuve, le ciel se calme : pas d'orage isolé jusqu'à [_calmUntil].
  double _calmUntil = 0, _nextSquall = 30, _dance = 0;

  // Le ciel vivant : autres avions, oiseaux, éclairs
  final _traffic = <_Traffic>[];
  String? _lastForeign;
  final _birds = <_Bird>[];

  /// Après 1975, hors des guerres, le ciel se durcit : foudre, fumée des feux de brousse, turbulences,
  /// puis les drones à partir de 2016. Ils se resserrent d'une décennie à l'autre.
  final _hazards = <_Hazard>[];
  double _nextHazard = 25, _turbUntil = 0, _turbPower = 0, _smokeVeil = 0;
  int _hazardStreak = 0;
  final _hazardSaid = <String>{};
  double _nextTraffic = 40, _nextBirds = 25, _bolt = 0, _boltX = 0;
  int _banterIndex = 0, _warnedZone = 0;
  double _nextFuelAlert = 0, _nextBuzz = 0;
  bool _halfFuelSaid = false, _refuelSaid = false, _wornSaid = false;

  /// Le dernier seuil d'usure annoncé (25, 20, 10 %) : chacun n'est dit qu'une fois, jusqu'à la réparation.
  int _wornAlert = 100;

  /// L'avion s'use : à 25, 20 puis 10 %, une alerte rouge passe avant tout le reste. Avec du kérosène plein,
  /// on peut quand même tomber si l'état arrive à zéro : il faut un kit bleu ou un entretien à l'aéroport.
  void _alertWorn() {
    if (_finaleT >= 0 || _maintT >= 0) return;
    final level = [10, 20, 25].firstWhere((l) => condition <= l, orElse: () => 100);
    if (level >= _wornAlert || level == 100) return;
    _wornAlert = level;
    _nextKit = math.min(_nextKit, t + 2);
    onBuzz?.call(260, 200);
    void show() => banner.value = FlightBanner(
      level == 10 ? 'Danger : avion à ${condition.round()} %' : 'État de l\'avion : ${condition.round()} %',
      level == 10
          ? 'Encore un choc et l\'avion tombe · attrape vite le kit BLEU avec une clé'
          : _zone == null
          ? 'Trop de chocs · attrape le kit BLEU avec une clé, ou touche ATTERRIR pour l\'entretien'
          : 'Trop de chocs · attrape le kit BLEU avec une clé ; après la guerre, atterris pour l\'entretien',
      color: ChachaColors.red,
    );
    // Elle passe tout de suite, avant le kit qu'elle annonce ; seule une fiche d'histoire la fait attendre.
    // Une alerte qui attend encore s'en va si l'avion a été réparé ou si un seuil plus bas a parlé.
    final c = _onStage;
    if (c == null || (c.story == null && !c.hold)) {
      _cueNow(show, 5.5, hide: () => banner.value = null);
    } else {
      _cue(show, 5.5, hide: () => banner.value = null, first: true, still: () => _wornAlert == level && _maintT < 0);
    }
  }

  int _fuelCans = 0;
  double _nextSponsor = 0, _sponsorAt = 0, _sponsorTop = 0.36, _nextTow = 20, _towAt = 0;
  String _sponsorLabel = '';
  Ad? _sponsor, _tow;

  void _showSponsor(Ad ad, String label, double top) {
    // Pas de pastille de pub dans le ciel pendant la dernière ligne droite.
    if (_finaleT >= 0) return;
    _sponsor = ad;
    _sponsorAt = t;
    _sponsorLabel = label;
    _sponsorTop = top;
  }

  bool _comfortOnStorm = false;
  bool _impact = false;

  /// Une vibration : durée en millisecondes, force de 1 à 255.
  void Function(int ms, int amplitude)? onBuzz;

  /// Arrête net toute vibration (le crash est fini).
  VoidCallback? onStill;
  bool _stilled = false;

  /// Le crash est fini (l'avion a touché le sol) : le bilan peut s'afficher.
  double _crashWait = 2.8;
  bool get crashShown => phase != FlightPhase.crashed || ((_wrecked || phaseTime > 2.8) && phaseTime >= _crashWait);

  /// Les visages des médaillons, chargés une fois au départ.
  final _portraits = <String, ui.Image>{};

  Future<void> _loadPortraits() async {
    final keys = {
      for (final e in independenceFaces) e.photo!,
      for (final e in historyEvents)
        if (e.photo != null && (e.kind == EventKind.life || e.kind == EventKind.glory)) e.photo!,
    };
    for (final k in keys) {
      final p = archivePhotos[k];
      if (p == null || !p.isPortrait) continue;
      try {
        final data = await rootBundle.load(p.asset);
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List(), targetWidth: 180);
        _portraits[k] = (await codec.getNextFrame()).image;
      } catch (_) {
        // Le fichier n'est pas là (il reste chez l'auteur) : le médaillon garde son année.
      }
    }
    // Les photos des panneaux du Mondial, sur le boulevard Triomphal.
    for (final (key, _, _) in Boulevard.mondialSlides) {
      final p = archivePhotos[key];
      if (p == null || Boulevard.photos.containsKey(key)) continue;
      try {
        final data = await rootBundle.load(p.asset);
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List(), targetWidth: 360);
        Boulevard.photos[key] = (await codec.getNextFrame()).image;
      } catch (_) {
        // Sans la photo, le panneau garde son fond bleu.
      }
    }
  }

  TextPainter? _fuelLabel;

  /// Pour les sons : « medaille », « kerosene », « kit », « etoile », « ceinture », « cri ».
  void Function(String sound)? onSound;

  /// Reprise après un crash : on repart d'un aéroport, et il faut d'abord faire le plein.
  bool resumed = false;

  /// Un grand tournant arrive dans les six mois : on lui laisse la place, pas d'escale juste avant.
  /// (Plus loin, il bloquerait les escales des années entières : de fin 2016 à 2019 avant Tshisekedi.)
  bool get _bigSoon {
    for (var i = _nextEvent; i < historyEvents.length && historyEvents[i].year < year + 0.5; i++) {
      if (historyEvents[i].big) return true;
    }
    return false;
  }

  bool get _eventSoon => _nextEvent < historyEvents.length && historyEvents[_nextEvent].year < year + 10 / _yearSeconds;

  // Le pilote automatique de la démo n'est pas parfait : il réagit avec un temps de retard
  // et se laisse parfois surprendre, comme un vrai pilote.
  double _apNext = 0, _apBlind = 0;
  Offset? _apTarget;

  static const _runwayStart = -400.0;
  static const _runwayEnd = 3600.0;
  // Dix-huit secondes par année : le joueur a le temps de lire, et des moments sans rien laissent respirer le vol.
  static const _yearSeconds = 18.0;
  static const _endYear = 2027.5;
  // L'approche prend son temps : la ville et la piste montent peu à peu, le train sort.
  static const _glideTime = 13.0;

  /// À Kinshasa, l'avion survole d'abord la ville vue d'en haut : le stade, le boulevard, N'djili.
  bool _kinView = false;
  int _kinSaid = 0;
  double get _aerialTime => _kinView ? KinshasaDescent.seconds : 0;
  double get _approachTime => _aerialTime + _glideTime;

  double get _w => size.x;
  double get _h => size.y;
  double get _unit => _h / 420;
  double get planeLength => math.min(_w * 0.31, _h * 0.7) * (0.62 + type.length * 0.38);
  double get _groundY0 => _h * 0.8;
  double get _groundShift => _h * 1.15 * math.pow(climb, 1.4).toDouble();
  double get groundY => _groundY0 + _groundShift;

  double get _planeOnGroundY => _groundY0 - (type.bodyHeight / 2 + 7.7) * planeLength / 100;

  @override
  Color backgroundColor() => ChachaColors.night;

  @override
  Future<void> onLoad() async {
    Decor3D.prepare();
    planeX = _w * 0.2;
    planeY = _planeOnGroundY;
    _loadPortraits();
    Scenery.loadSkyline();
    Ads.refresh();
    // Un nouveau voyage depuis 1960 oublie les fiches lues ; une reprise s'en souvient.
    if (startYear == null) _vuesCabine = 0;
    if (!duel && startYear != null) {
      _seen.addAll(await Checkpoint.loadSeen());
    } else if (!_offRecord) {
      Checkpoint.saveSeen(const {});
    }
    if (startYear != null && resumed && !autopilot) {
      // Après un crash, on repart d'un aéroport, le réservoir presque vide : d'abord le plein.
      year = startYear!;
      _takeoffs = 1;
      score = startScore;
      medals = startMedals;
      _airport = airports.where((a) => a.city == startAirport && a.openAt(year)).firstOrNull ?? _nearestAirport();
      fuel = 18;
      if (startMoney != null) money = startMoney!;
      _flightT = startSeconds;
      checkpoint.value = Checkpoint(year, score, medals, money: money, seconds: _flightT, airport: _airport?.city);
      _queueBanner(
        FlightBanner(
          'Reprise en ${year.floor()}',
          'À ${_airport!.cityAt(year)} · fais le plein, puis TURBO pour décoller',
        ),
      );
      while (_nextEvent < historyEvents.length && historyEvents[_nextEvent].year < year) {
        _nextEvent++;
      }
      // La chanson de l'époque revient dès le sol, si celle d'avant le crash s'est tue.
      _eraSongDue = true;
      _silentFor = 4;
    } else if (startYear != null) {
      _indep = 2;
      year = startYear!;
      climb = 1;
      gear = 0;
      planeY = _h * 0.45;
      groundSpeed = _scroll;
      phase = FlightPhase.cruising;
      _takeoffs = 1;
      score = startScore;
      medals = startMedals;
      _queueBanner(FlightBanner('Reprise en ${year.floor()}', '${Lingala.tokende} « Allons-y ! » On repart d\'ici'));
      while (_nextEvent < historyEvents.length && historyEvents[_nextEvent].year < year) {
        _nextEvent++;
      }
    }
    if (startFuel != null) fuel = startFuel!;
    if (!type.fliesIn(year)) type = aircraftById(airlineAt(year).flagship);
    passengers = (type.seats * 0.55).round();
    if (phase == FlightPhase.ready && _takeoffs == 0) {
      _boardTarget = _boardCount = passengers;
      passengers = 0;
      if (!_duel) {
        _boardT = 0;
        _boardK = 0;
        _boardZoom = 1;
      } else {
        passengers = _boardTarget;
      }
    }
    _lastCurrency = currencyAt(year);
    cashScale = scaleFor(_lastCurrency);
    _nextMission = 30;
    _airline = airlineAt(year);
    _flag = flagAt(year);
    _decade = (year / 10).floor();
    while (_nextZone < warZones.length && warZones[_nextZone].to <= year) {
      _nextZone++;
    }
    for (var i = 0; i < 9; i++) {
      _clouds.add(
        _Cloud(
          _rng.nextDouble() * _w * 1.4,
          _h * (0.08 + _rng.nextDouble() * 0.4),
          _unit * (18 + _rng.nextDouble() * 26),
          0.2 + _rng.nextDouble() * 0.5,
        ),
      );
    }
    tilt.start();
  }

  bool _started = false;

  /// L'avance et les captures, au premier pas du jeu : onLoad tourne pendant la construction
  /// des widgets, où l'on ne peut pas encore mettre à jour le tableau de bord.
  void _firstStep() {
    _started = true;
    for (var i = 0; i < warmup * 60; i++) {
      _tick(_step);
    }
    switch (showcase) {
      // Pour les captures : le paysage d'une ville.
      case 'goma' || 'kisangani' || 'lubumbashi':
        _airport = airports.firstWhere((a) => a.city.toLowerCase() == showcase);
      case 'fiche':
        _showPlaneCard('Ton avion');
      case 'tournant':
        _showCard(historyEvents.firstWhere((e) => e.big && e.year >= year - 0.5));
      case 'quiz':
        _askQuiz();
      case 'tornade' || 'mur':
        year = 2001.3;
        _calmUntil = t;
        _hazards.add(
          showcase == 'mur'
              ? _Hazard(_HazardKind.wall, _w * 1.9, _h * 0.46, _h * 0.36, 1)
              : _Hazard(_HazardKind.twister, _w * 1.9, _h * 0.48, _h * 0.05, 1),
        );
      case 'noyade':
        _riverStart = t - 3;
        _riverUntil = t + 22;
        planeY = _h * 0.7;
        invulnerable = 0;
        autopilot = false;
      case 'trafic':
        // Pour les captures : un avion étranger déjà dans le ciel, qui va parler.
        _clearStage();
        _nextTraffic = t;
        _calmUntil = 0;
        _nextEvent = historyEvents.indexWhere((e) => e.year > year + 1);
        _spawnSkyLife();
        if (_traffic.isNotEmpty) _traffic.last.x = _w * 0.84;
      case 'portrait':
        // Pour les captures : un médaillon avec un visage, juste devant l'avion.
        autopilot = false;
        final e = historyEvents.firstWhere((e) => e.photo == 'ldk');
        _pickups.add(
          _Pickup(_PickupKind.medal, _w * 2.5, _h * 0.7, event: e, label: _label('${e.yearLabel}', 15 * _unit)),
        );
      case 'dehors' || 'cockpit' || 'cabine' || 'secousse':
        // Pour les essais : une caméra de vol tout de suite.
        _clearStage();
        Decor3D.secousseEssai = showcase == 'secousse' ? 1 : 0;
        showFlightCam(switch (showcase) {
          'dehors' => FlightCamKind.exterior,
          'cockpit' => FlightCamKind.cockpit,
          _ => FlightCamKind.cabin,
        });
      case 'fleuve':
        _clearStage();
        _riverStart = t;
        _riverUntil = t + 22;
        _nextRiver = t + 120;
      case 'atterrir':
        _clearStage();
        requestLanding();
      case 'luano' || 'bukavu' || 'goma' || 'kisangani' || 'kananga':
        _clearStage();
        _airport = airports.firstWhere((a) => a.city.toLowerCase() == showcase, orElse: () => airports[1]);
        _startApproach();
        _descente = 0;
        flightCam.value = null;
      case 'retour':
        _clearStage();
        _beginHomecoming();
      case 'fete':
        _clearStage();
        _homeApproach = true;
        _airport = airports.first;
        autopilot = false;
        climb = 0;
        planeY = _planeOnGroundY;
        planeX = _w * 0.22;
        _runwayOrigin = worldX - _runwayStart * _unit - 200 * _unit;
        _arriveHome();
      case 'escale':
        // Pour les essais : l'avion vient de s'arrêter, l'équipe arrive.
        _clearStage(all: true);
        _airport = _nearestAirport();
        climb = 0;
        gear = 1;
        groundSpeed = 0;
        _runwayOrigin = worldX + planeX - _runwayStart * _unit - 300 * _unit;
        _setPhase(FlightPhase.ground);
        _service = -1;
      case 'boulevard' || 'rue':
        // Pour les captures et les essais : la descente sur le boulevard commence tout de suite.
        _bForce = true;
      case 'crash' || 'fauche':
        // Pour les captures : le bilan d'un crash, avec ou sans de quoi payer la réparation.
        autopilot = false;
        if (showcase == 'fauche') money = 200;
        _failWhy = 'Missile';
        lives = 0;
        _clearStage(all: true);
        _setPhase(FlightPhase.crashed);
        for (var i = 0; i < 4 * 60; i++) {
          _tick(_step);
        }
      case 'plein':
        // Pour les captures : le camion-citerne au milieu du plein.
        fuel = 30;
        buyFuel();
        if (_truckT >= 0) _truckT = _truckIn + _truckPlug;
      case 'orage':
        // Pour les essais : un orage tout de suite.
        stormUntil = year + 0.8;
        _nextStorm = 0;
      case 'chute':
        // Pour les essais : l'avion touché, qui tombe en feu.
        autopilot = false;
        _failWhy = 'Missile';
        lives = 0;
        _setPhase(FlightPhase.crashed);
      case 'repas':
        _offerMeal();
      case 'ceintures':
        _clearStage(all: true);
        _beltsFastened = false;
        _beltsQueuedAt = -1000;
        _askBelts('Turbulences droit devant : la sécurité s\'en charge');
      case 'service':
        _clearStage();
        serveMeal('Fufu', 'Poisson grillé');
    }
    _pushHud();
  }

  @override
  void onRemove() {
    tilt.stop();
    super.onRemove();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (phase == FlightPhase.ready || phase == FlightPhase.rolling) {
      planeX = _w * 0.2;
      planeY = _planeOnGroundY;
    }
  }

  // ---------------------------------------------------------------- actions

  void useMagnet() {
    if (phase != FlightPhase.cruising || magnetCooldown > 0) return;
    magnetTime = 3;
    magnetCooldown = 10;
  }

  static String _clock(double s) {
    final m = s ~/ 60, r = (s % 60).floor();
    return m > 0 ? '$m min ${r.toString().padLeft(2, '0')} s' : '$r s';
  }

  /// Un succès de plus. Play Jeux l'annonce lui-même ; sans compte Play Jeux, un petit mot doré le dit.
  void _achieve(Achievement a, [String? thing]) {
    if (_offRecord) return;
    Achievements.step(a, thing).then((won) {
      if (won && PlayGames.player.value == null) {
        _float('🏆 Succès · ${a.title}', planeX, planeY - planeLength * 0.4, ChachaColors.yellow);
      }
    });
  }

  /// Les médailles de bronze à platine, selon l'année atteinte.
  void _yearMedals() {
    for (final (a, y) in const [
      (Achievement.bronze, 1970),
      (Achievement.silver, 1990),
      (Achievement.gold, 2005),
      (Achievement.platinum, 2020),
    ]) {
      if (year >= y) _achieve(a);
    }
  }

  void _earnStage() {
    _achieve(Achievement.ceasefire);
    _achieve(Achievement.peacemaker);
  }

  void _report(String kind, [String detail = '']) {
    if (_offRecord) return;
    Telemetry.send(
      kind,
      year: year,
      score: score,
      stage: _zone?.name ?? _airline.name,
      detail: detail,
      seconds: _flightT,
    );
  }

  void _setPhase(FlightPhase p) {
    // Un TURBO bloqué s'arrête dès qu'on quitte le vol (approche, sol, crash).
    if (turboLock && p != FlightPhase.cruising) {
      turboLock = false;
      boost = false;
    }
    if (p == FlightPhase.cruising) {
      _hudAwakeUntil = t + 8;
      _cruiseSince = t;
      // La première caméra vient une fois l'avion bien installé en croisière.
      if (_nextFlightCam < 0) _nextFlightCam = t + 35;
    }
    if (p == FlightPhase.climbing) _legFrom = _airport;
    if (p == FlightPhase.rolling && !_startSent) {
      _startSent = true;
      _yearSent = year.floor();
      _report('start');
      _achieve(Achievement.takeoff);
    }
    if (p == FlightPhase.crashed || p == FlightPhase.finished) onSuspense?.call(false);
    if (p == FlightPhase.crashed && phase != p) _report('crash', _failWhy.isEmpty ? 'Plus de vies' : _failWhy);
    if (p == FlightPhase.finished && phase != p) {
      _report('win');
      _yearMedals();
      _achieve(Achievement.diamond);
    }
    if ((p == FlightPhase.crashed || p == FlightPhase.finished) && phase != p && !_offRecord) {
      Achievements.submit(Board.farthest, year.floor());
      Achievements.submit(Board.score, score);
    }
    if (p == FlightPhase.crashed && phase != p) {
      onBuzz?.call(700, 255);
      _impact = false;
      // La parole du crash s'écrit d'abord, seule à l'écran ; le bilan attend qu'on l'ait lue.
      _crashWait = 2.8;
      if (crashTaunt case final words?) {
        taunt.value = null;
        _tease(words);
        _crashWait = Taunt.dots + words.length * Taunt.perLetter + 2.0;
        _tauntUntil = t + _crashWait;
        if (Lingala.crashes.contains(words)) _crashes++;
      }
      if (!_offRecord) {
        saveFlight(_record(false));
        // On reprendra au dernier point de reprise, avec l'argent qui reste maintenant,
        // moins la réparation de l'avion : l'argent d'abord, puis les points du point de reprise.
        final cp = checkpoint.value;
        if (cp != null) {
          var owe = repairFee;
          final cash = math.min(math.max(0, money), owe);
          owe -= cash;
          final pts = math.min(cp.score, owe);
          owe -= pts;
          cp.score -= pts;
          money -= cash + owe;
          repairBill = [
            'Réparation de l\'avion : ${_cash(repairFee)} ${currencyAt(year)}',
            if (cash > 0) '${_cash(cash)} payés',
            if (pts > 0) '${_fmt(pts)} points',
            if (owe > 0) 'il manque ${_cash(owe)}',
          ].join(' · ');
          cp.money = money;
          cp.seconds = _flightT;
          // On reprendra depuis l'aéroport où l'on était au moment de l'échec.
          if (_airport != null && _airport!.openAt(cp.year)) cp.airport = _airport!.city;
          cp.save();
        }
      }
    }
    phase = p;
    phaseTime = 0;
    _pushHud();
  }

  // ---------------------------------------------------------------- régie

  // Tout ce qui s'affiche passe par la régie, comme à la télévision : un message à la fois,
  // le temps de le lire, puis un silence. Rien ne s'empile sur l'avion.
  final _cues = <_Cue>[];
  _Cue? _onStage;
  double _cueLeft = 0, _cueGap = 0, _stageBusyAt = -100, _storyEndAt = -100;

  /// Le silence entre deux messages : le vol respire.
  static const _breath = 2.5;

  void _cue(
    VoidCallback show,
    double seconds, {
    VoidCallback? hide,
    bool Function()? done,
    bool hold = false,
    bool first = false,
    bool Function()? still,
    double? story,
  }) {
    final c = _Cue(show, seconds, hide: hide, done: done, hold: hold, urgent: first, still: still, story: story, at: t);
    if (first) {
      // Derrière les autres messages urgents déjà en tête, pour garder leur ordre.
      final at = _cues.indexWhere((x) => !x.urgent);
      _cues.insert(at < 0 ? _cues.length : at, c);
    } else if (story != null) {
      // Une fiche d'histoire passe avant les conseils ordinaires, derrière les fiches déjà en attente.
      final at = _cues.indexWhere((x) => !x.urgent && x.story == null);
      _cues.insert(at < 0 ? _cues.length : at, c);
    } else {
      _cues.add(c);
    }
    // Quand l'histoire s'emballe, on jette les messages ordinaires les plus anciens, jamais les urgents ni l'histoire.
    while (_cues.length > 12) {
      final old = _cues.indexWhere((x) => !x.urgent && !x.hold && x.story == null);
      if (old < 0) break;
      _cues.removeAt(old);
    }
  }

  /// Un message qui ne peut pas attendre (approche, atterrissage) : il passe tout de suite.
  void _cueNow(VoidCallback show, double seconds, {VoidCallback? hide, bool Function()? done}) {
    _onStage?.hide?.call();
    final c = _onStage = _Cue(show, seconds, hide: hide, done: done);
    _cueLeft = seconds;
    c.show();
  }

  /// Un message sans bouton (la tour, une bannière, la fiche de l'avion) s'en va dès qu'on le touche.
  /// Les fiches d'histoire ont leur propre fin ([finishReading]), les choix attendent leur bouton.
  void skipMessage() {
    final c = _onStage;
    if (c == null || c.hold || c.story != null) return;
    _cueLeft = 0;
    _cueGap = math.min(_cueGap, 0.8);
  }

  /// Rien à l'écran, rien qui attend : on peut lancer un nouveau moment.
  bool get _quiet => _onStage == null && _cues.isEmpty && _cueGap <= 0;

  /// L'heure de la dernière escale proposée.
  double _lastStopAt = 0;

  /// Assez calme pour proposer une escale : le ciel est libre. Après une minute sans escale (hors 1960),
  /// les petites paroles de la cabine peuvent attendre : l'escale passe devant elles, mais jamais devant
  /// une fiche d'histoire ou un message urgent (sinon, de 2015 à 2018, la cabine parle sans arrêt et on ne descend plus).
  bool get _calmForStop =>
      _quiet ||
      year >= 1961 &&
          t - _lastStopAt > 60 &&
          _onStage?.story == null &&
          !(_onStage?.urgent ?? false) &&
          card.value == null &&
          !_cues.any((c) => c.story != null || c.urgent);

  void _runStage(double dt) {
    final c = _onStage;
    if (c != null) {
      _cueLeft -= dt;
      final finished = c.done?.call() ?? false;
      if (!finished && (_cueLeft > 0 || c.hold)) return;
      c.hide?.call();
      _onStage = null;
      _cueGap = homecoming.value ? 0.4 : _breath;
      _stageBusyAt = t;
      if (c.story != null) _storyEndAt = t;
    }
    if (_onStage != null || _camTalk != null) _stageBusyAt = t;
    _cueGap -= dt;
    // Les messages qui ne sont plus vrais s'en vont sans s'afficher.
    // Un conseil ordinaire qui attend depuis trop longtemps ne parle plus de ce qui se passe : il s'en va aussi.
    bool stale(_Cue c) => !(c.still?.call() ?? true) || (!c.urgent && !c.hold && c.story == null && t - c.at > 45);
    while (_cues.isNotEmpty && stale(_cues.first)) {
      _cues.removeAt(0);
    }
    if (_cueGap > 0 || _cues.isEmpty || _pauseComing != null) return;
    // Une fiche de 1991 ne s'affiche jamais en 1990 : elle attend que le calendrier arrive dans son année,
    // et laisse passer ce qui la suit (une fiche attrapée en retard ne doit pas bloquer la file).
    final at = _cues.indexWhere((c) => c.story == null || c.story!.floor() <= year.floor());
    if (at < 0) return;
    final head = _cues[at];
    // Deux moments d'histoire ne se suivent pas de près : on laisse le premier se poser.
    if (head.story != null && !autopilot && t < _storyEndAt + 4.5) return;
    // Une fiche attend la fin de l'attaque en cours : on ne lit pas en esquivant.
    if (head.story != null && _waveActive) return;
    final next = _onStage = _cues.removeAt(at);
    _cueLeft = next.seconds;
    next.show();
  }

  /// Fait place nette pour un message important. Les fiches d'histoire restent : elles passent après,
  /// sinon un moment (« Comprenez mon émotion ») disparaîtrait sans jamais s'afficher.
  void _clearStage({bool all = false}) {
    if (all || _onStage?.story == null) {
      _onStage?.hide?.call();
      _onStage = null;
    }
    if (all) taunt.value = null;
    _cues.removeWhere((c) => all || c.story == null);
    _cueGap = 0;
  }

  void _queueBanner(FlightBanner b, {bool first = false, double seconds = 4.5}) {
    if (_tooMuchText(b.title)) return;
    _cue(() => banner.value = b, seconds, hide: () => banner.value = null, first: first);
  }

  static const _vitalBanners = ['L\'avion ne tient plus', 'Panne sèche', 'Bonne réponse', 'Raté', 'Erreur de pilotage'];
  static const _idleBanners = [
    'Tu es dans une zone libre',
    'Réservoir plein',
    'Réserve versée',
    'Ta réserve est utilisée',
    'Points convertis',
    'Avion entretenu',
    'Kérosène +',
    'Bienvenue dans les années',
    'La guerre approche',
    'Ta mission',
  ];

  /// Le pilote regarde son avion : en guerre, seul l'essentiel ; ailleurs, plus de petits messages.
  bool _tooMuchText(String title) {
    if (_zone != null) return !_vitalBanners.any(title.startsWith);
    // En duel, on court : aucun petit message, même au sol.
    if (duel && _idleBanners.any(title.startsWith)) return true;
    return phase == FlightPhase.cruising && _idleBanners.any(title.startsWith);
  }

  /// La chanson d'une fiche se tait en guerre ; une fiche arrivée juste à l'entrée d'une zone, avant les premiers
  /// avions (le franc congolais, juste avant la guerre de 1998), garde la sienne.
  bool get _storySongOk => _zone == null || (_wavesCleared == 0 && !_waveActive);

  void _showCard(HistoryEvent e, {bool caught = true, String? label}) {
    // Leurs détails sont déjà passés au sol ; la guerre s'explique pendant la pause.
    if (e.war || independenceFaces.contains(e)) return;
    // Chaque fiche ne passe qu'une fois dans le voyage, même après un crash, sauf si la suite n'a pas été lue.
    if (_alreadyTold(e)) return;
    // Un hommage : le vol s'arrête un instant pour la grande photo ; la suite attend qu'il soit refermé.
    if (e.tribute && !_duel) {
      _cue(
        () {
          // La chanson d'un hommage part avec la grande photo, même en guerre : le vol est arrêté pour elle.
          if (e.song != null && (e.kind == EventKind.memory || _storySongOk)) _song(e.song!);
          _told.add(e.title);
          if (_seen.add(e.title) && !_offRecord) Checkpoint.saveSeen(_seen);
          _pause(StagePause('HOMMAGE', e.title, e.text, tribute: e));
        },
        1e9,
        hold: true,
        done: () => stagePause.value == null && _pauseComing == null,
        story: e.year,
      );
      return;
    }
    if (e.big && caught) {
      // Grand tournant : le ciel bout, le drapeau change, la fiche suit.
      _cue(
        () {
          if (e.song != null && e.kind != EventKind.memory && _storySongOk) _song(e.song!);
          _boil = 4.5;
          slowMo = math.max(slowMo, 3.5);
          shake = 0.3;
          final from = flagAt(e.year - 0.02).style, to = flagAt(e.year + 0.12).style;
          turningPoint.value = TurningPoint(e, from, to);
          if (from != to) _fireballs(from, to);
        },
        3.5,
        hide: () => turningPoint.value = null,
        story: e.year,
      );
    }
    _cue(
      () {
        if (e.song != null && e.kind != EventKind.memory && !(e.big && caught) && _storySongOk) _song(e.song!);
        _told.add(e.title);
        if (_seen.add(e.title) && !_offRecord) Checkpoint.saveSeen(_seen);
        card.value = StoryCard(e, caught: caught, label: label);
      },
      _readTime(e),
      hide: () => card.value = null,
      story: e.year,
    );
  }

  /// Un grand tournant : l'avion entre un court instant dans un nuage, le temps de voir ce qui se passe.
  /// Les fiches ordinaires ne ralentissent pas le vol.
  bool get _important =>
      phase == FlightPhase.cruising &&
      _finaleT < 0 &&
      (turningPoint.value != null || (card.value?.event.big == true && card.value?.caught == false));
  bool get _reading => _important && _readFor < _readLimit;
  double _readFor = 0;
  static const _readPace = 0.5, _readLimit = 4.0;
  double _cloudVeil = 0;

  /// Le pilote a fini de lire : il touche la fiche, et le vol reprend sans attendre.
  void finishReading() {
    if (card.value != null && _onStage?.story != null) _cueLeft = 0;
  }

  /// Quand l'histoire parle (une fiche, un grand tournant, des messages qui attendent), les années ralentissent :
  /// on lit, on apprend, puis le temps reprend.
  double get _storyPace {
    // Une fiche attend alors que son année est passée : le calendrier l'attend, pour qu'elle passe dans son année.
    if (_storyLate) return 0;
    if (turningPoint.value != null || card.value != null) return 0.6;
    final waiting = _cues.where((c) => !c.hold).length;
    return waiting >= 3 ? 0.5 : 1;
  }

  /// Un long trou sans rien dans le calendrier (ni fiche, ni guerre) : les années passent plus vite,
  /// pour que le ciel ne reste jamais vide longtemps.
  double get _gapBoost {
    if (_zone != null || year < 1961.2 || card.value != null || turningPoint.value != null) return 1;
    if (_onStage?.story != null || _cues.any((c) => c.story != null) || quiz.value != null) return 1;
    if (_pickups.any((p) => p.event != null) || _indep == 1 || _maintT >= 0) return 1;
    final event = _nextEvent < historyEvents.length ? historyEvents[_nextEvent].year : 1e9;
    final zone = _nextZone < warZones.length ? warZones[_nextZone].from : 1e9;
    return (math.min(event, zone) - year) * _yearSeconds > 12 ? 1.5 : 1;
  }

  /// Une fiche, une photo ou un médaillon d'histoire est encore dans le ciel ou dans la file.
  bool get _storyHeld =>
      card.value != null ||
      turningPoint.value != null ||
      _onStage?.story != null ||
      _cues.any((c) => c.story != null) ||
      _pickups.any((p) => p.event != null);

  /// Le calendrier attend une fiche en retard, et ne passe jamais à l'année suivante tant qu'un moment
  /// de l'année en cours (sa fiche, ou son médaillon encore dans le ciel) n'a pas été montré.
  bool get _storyLate {
    // Trois semaines de retard au plus : « fin août 1998 » ne se lit pas en octobre.
    bool late(double story) => story < year - 0.06 || year >= story.floor() + 0.985;
    if (_cues.any((c) => c.story != null && late(c.story!))) return true;
    if (_onStage?.story case final s? when late(s)) return true;
    // Sa date est arrivée mais elle attend la fiche d'avant (le 17 janvier 2001 pendant qu'on lit la mort de Mzee),
    // ou la fin de la conversation des passagers :
    // le calendrier l'attend, pour qu'elle passe à sa date et pas deux mois plus tard.
    if (_nextEvent < historyEvents.length) {
      final next = historyEvents[_nextEvent];
      if (!next.war && next.year <= year && next.year > 1960.6 && (_storyBefore(next.year) || _camTalk != null)) {
        return true;
      }
    }
    // On n'entre pas dans une guerre avant les fiches qui l'expliquent : en 1998, le franc de juin et la rupture
    // de juillet passent avant le 2 août. Le calendrier attend au seuil.
    if (_zone == null && _nextZone < warZones.length) {
      final from = warZones[_nextZone].from;
      final untold = _nextEvent < historyEvents.length && historyEvents[_nextEvent].year < from;
      if (year >= from - 0.01 && year < from + 0.1 && (untold || _storyBefore(from))) return true;
    }
    return _pickups.any((p) => !p.taken && p.kind == _PickupKind.medal && p.event != null && late(p.event!.year));
  }

  /// Le temps de lire une fiche : environ quatre mots par seconde, jamais moins de 6 secondes, au plus 13.
  /// Une image et un nom : on la voit sans quitter l'avion des yeux.
  /// Le temps de regarder la photo et de lire sans se presser ; en duel, le rythme reste rapide.
  double _readTime(HistoryEvent e) {
    final mots = e.text.split(' ').length;
    return _duel ? (mots / 3.6 + 2.5).clamp(7.0, 16.0).toDouble() : (mots / 2.8 + 4).clamp(10.0, 22.0).toDouble();
  }

  void _loseLife([String why = 'Touché en vol']) {
    if (invulnerable > 0 || phase != FlightPhase.cruising || _finaleT >= 0) return;
    _hudAwakeUntil = t + 5;
    _failWhy = why;
    lives -= 1;
    condition = math.max(0, condition - _hurt(20));
    _wearArmor();
    invulnerable = 2;
    final m = mission.value;
    if (m != null && m.boarded) m.hits++;
    shake = 0.5;
    HapticFeedback.heavyImpact();
    onBuzz?.call(320, 230);
    _burst(planeX, planeY, 26, const [Color(0xFFFFB04A), Color(0xFFFF3B3B), Colors.white]);
    // Touché mais encore en vol : une seule voix, en lingala, à côté de l'avion. L'autre pique attend le crash.
    if (lives > 0 && why != 'Panne sèche') _teaseHit();
    if (lives <= 0) {
      lives = 0;
      _clearStage(all: true);
      _setPhase(FlightPhase.crashed);
    }
    _pushHud();
  }

  void _burst(double x, double y, int n, List<Color> colors, {double speed = 260, double size = 4}) {
    for (var i = 0; i < n; i++) {
      final a = _rng.nextDouble() * math.pi * 2;
      final v = speed * (0.3 + _rng.nextDouble()) * _unit;
      _particles.add(
        _Particle(
          x,
          y,
          math.cos(a) * v,
          math.sin(a) * v,
          0.6 + _rng.nextDouble() * 0.8,
          colors[_rng.nextInt(colors.length)],
          size * _unit * (0.6 + _rng.nextDouble()),
        ),
      );
    }
  }

  final _shells = <_Shell>[];

  static List<Color> _flagColors(FlagStyle f) => switch (f) {
    FlagStyle.zaire1971 => const [ChachaColors.zaireGreen, ChachaColors.yellow, ChachaColors.red],
    FlagStyle.star1960 => const [Color(0xFF0B5CC9), ChachaColors.yellow, Colors.white],
    _ => const [ChachaColors.sky, ChachaColors.yellow, ChachaColors.red],
  };

  /// Le pays change de drapeau : des boules de feu montent et éclatent, d'abord aux couleurs d'avant,
  /// puis aux nouvelles (le Zaïre, puis le Congo).
  void _fireballs(FlagStyle from, FlagStyle to) {
    for (var i = 0; i < 9; i++) {
      final after = i >= 3;
      _shells.add(
        _Shell(
          _w * (0.12 + _rng.nextDouble() * 0.76),
          _h + 16 * _unit,
          -_h * (0.75 + _rng.nextDouble() * 0.3),
          (after ? 1.4 : 0) + i * 0.32 + _rng.nextDouble() * 0.15,
          0.8 + _rng.nextDouble() * 0.3,
          _flagColors(after ? to : from),
        ),
      );
    }
  }

  void _updateShells(double dt) {
    for (final s in _shells) {
      if ((s.wait -= dt) > 0) continue;
      s.age += dt;
      s.y += s.vy * dt;
      s.vy *= 1 - dt * 0.9;
      if (s.age < s.fuse) continue;
      for (var i = 0; i < 46; i++) {
        final a = i / 46 * math.pi * 2 + _rng.nextDouble() * 0.1;
        final v = (240 + _rng.nextDouble() * 90) * _unit;
        _particles.add(
          _Particle(
            s.x,
            s.y,
            math.cos(a) * v,
            math.sin(a) * v,
            1.3 + _rng.nextDouble() * 0.5,
            s.colors[i % s.colors.length],
            6.5 * _unit,
            glow: true,
          ),
        );
      }
      flash = math.max(flash, 0.15);
    }
    _shells.removeWhere((s) => s.wait <= 0 && s.age >= s.fuse);
  }

  void _confetti() {
    for (var i = 0; i < 90; i++) {
      _particles.add(
        _Particle(
          _rng.nextDouble() * _w,
          -20 - _rng.nextDouble() * _h * 0.3,
          (-40 + _rng.nextDouble() * 80) * _unit,
          (120 + _rng.nextDouble() * 160) * _unit,
          2.4 + _rng.nextDouble(),
          const [ChachaColors.sky, ChachaColors.red, ChachaColors.yellow, Colors.white][_rng.nextInt(4)],
          5 * _unit,
        )..rot = _rng.nextDouble() * 6,
      );
    }
  }

  TextPainter _label(String text, double size) => TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: const Color(0xFF5A3A00),
        fontSize: size,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.5,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  // ----------------------------------------------------------------- boucle

  double _pending = 0;

  /// Mesure du temps passé par image (vol de test lancé avec --dart-define=BENCH=…).
  static String bench = const String.fromEnvironment('BENCH');
  final _sw = Stopwatch();
  int _benchFrames = 0, _benchUpdate = 0, _benchRender = 0;
  double _benchT = 0;

  /// Écran éteint, verrouillé ou en train de tourner : la vue peut passer un instant à une taille nulle.
  /// Le jeu attend alors, au lieu de calculer (et de dessiner) dans un écran de zéro pixel.
  bool get _tiny => size.x < 120 || size.y < 120;

  @override
  // ignore: must_call_super
  void update(double dt) {
    if (_tiny) return;
    if (bench.isEmpty) return _update(dt);
    _sw
      ..reset()
      ..start();
    _update(dt);
    _benchUpdate += _sw.elapsedMicroseconds;
    _benchFrames++;
    _benchT += dt;
    if (_benchT >= 3) {
      debugPrint(
        'BENCH y=${year.toStringAsFixed(2)} fps=${(_benchFrames / _benchT).toStringAsFixed(0)} '
        'update=${_benchUpdate ~/ _benchFrames}µs render=${_benchRender ~/ _benchFrames}µs '
        'clouds=${_clouds.length} parts=${_particles.length} jets=${_jets.length} pick=${_pickups.length} '
        'storm=${year < stormUntil} zone=${_zone?.name}',
      );
      _benchFrames = _benchUpdate = _benchRender = 0;
      _benchT = 0;
    }
  }

  @override
  // ignore: must_call_super
  void render(Canvas canvas) {
    if (_tiny) return;
    if (bench.isEmpty) return _render(canvas);
    _sw
      ..reset()
      ..start();
    _render(canvas);
    _benchRender += _sw.elapsedMicroseconds;
  }

  void _update(double dt) {
    super.update(dt);
    // Flame appelle update(0) pendant la construction de son widget : rien à faire à ce moment-là.
    if (dt == 0) return;
    if (!_started) _firstStep();
    // Une étape à lire : l'avion est en pause.
    if (stagePause.value != null) {
      _pauseWait += dt;
      // L'avion se remet droit pendant qu'on lit : jamais figé en pleine montée.
      pitch *= math.max(0, 1 - dt * 5);
      vy = 0;
      // Un hommage se lit vite : il se referme seul au bout de quelques secondes.
      if (_pauseWait > (autopilot ? 0.3 : (stagePause.value?.tribute != null ? tributeSeconds + 1 : 20))) closePause();
      return;
    }
    // Une caméra de vol est un changement de plan : le vol continue et le joueur pilote pendant ce temps.
    // Elle coupe tout de suite si quelque chose arrive dans le ciel ou à l'écran.
    if (flightCam.value != null) {
      _flightCamWait += dt;
      if (_flightCamWait > flightCam.value!.duree || _flightCamCut) closeFlightCam();
    }
    // Une étape arrive : le vol ralentit jusqu'à l'arrêt. Après « Continuer », il reprend sa vitesse en douceur.
    if (phase == FlightPhase.crashed) _pauseComing = null;
    if (_pauseComing case final p?) {
      _pauseLead += dt;
      if (_pauseLead >= _pauseLeadTime) {
        _pauseComing = null;
        _openPause(p);
        return;
      }
      final k = _pauseLead / _pauseLeadTime;
      dt *= 1 - 0.9 * k * (2 - k);
      pitch *= 1 - k;
    } else if (_resumeT < _resumeTime) {
      _resumeT += dt;
      dt *= 0.2 + 0.8 * (_resumeT / _resumeTime).clamp(0.0, 1.0);
    }
    // Pendant une question, le vol attend la réponse.
    if (quiz.value != null) {
      if (autopilot && showcase != 'quiz' && (_quizWait += dt) > 1.2) answerQuiz(quiz.value!.answer);
      return;
    }
    if (meal.value != null) {
      if (autopilot && showcase != 'repas' && (_mealWait += dt) > 1.2) {
        serveMeal(mealBases[_rng.nextInt(mealBases.length)], mealDishes[_rng.nextInt(mealDishes.length)]);
      }
      return;
    }
    // Pas de temps fixe : le jeu avance à la même vitesse sur un téléphone lent ou rapide.
    _pending = math.min(_pending + dt * timeScale, 0.5 * math.max(1, timeScale));
    while (_pending >= _step) {
      _pending -= _step;
      _tick(_step);
    }
  }

  static const _step = 1 / 60;

  void _tick(double dt) {
    if (autopilot) _autopilot();
    t += dt;
    phaseTime += dt;
    _readFor = _important ? _readFor + dt : 0;
    final ts = _reading ? _readPace : (slowMo > 0 ? 0.45 : 1.0);
    slowMo = math.max(0, slowMo - dt);
    invulnerable = math.max(0, invulnerable - dt);
    if (taunt.value != null && t >= _tauntUntil) taunt.value = null;
    if (shout.value != null && (t >= _shoutUntil || phase != FlightPhase.cruising)) shout.value = null;
    _boardZoom += ((boarding && _boardK < 0.93 ? 1 : 0) - _boardZoom) * math.min(1, dt * 2.2);
    _escaleZoom += ((phase == FlightPhase.ground && _service >= 0 && _service < _depart + _tourDure - 1.5 ? 1 : 0) - _escaleZoom) * math.min(1, dt * 1.6);
    // Dans le nuage, rien ne touche l'avion : on lit sans avoir à esquiver.
    if (_reading) invulnerable = math.max(invulnerable, 0.4);
    _cloudVeil += ((_reading ? 1 : 0) - _cloudVeil) * math.min(1, dt * 2.5);
    shake = math.max(0, shake - dt);
    flash = math.max(0, flash - dt * 1.6);
    for (var i = _floats.length - 1; i >= 0; i--) {
      final f = _floats[i];
      final life = f.$4 - dt;
      life <= 0 ? _floats.removeAt(i) : _floats[i] = (f.$1, f.$2, f.$3 - 34 * _unit * dt, life);
    }
    _updateCamera();
    _updateWindow();
    _updateFlightCam();
    _updateRepaint(dt);
    _updateShells(dt);
    if (phase == FlightPhase.cruising) {
      _updateMaint(dt);
      _updateStraight(dt);
    }
    // Au sol après une reprise ou une escale (le plein, le roulage) : la musique continue aussi.
    if (_takeoffs > 0 &&
        (phase == FlightPhase.ready || phase == FlightPhase.rolling || phase == FlightPhase.climbing)) {
      _fillSilence(dt);
    }
    magnetTime = math.max(0, magnetTime - dt);
    magnetCooldown = math.max(0, magnetCooldown - dt);
    _boil = math.max(0, _boil - dt);

    switch (phase) {
      case FlightPhase.ready:
        _updateTruck(dt);
        _updateBoarding(dt);
        if (boost && _boardT >= 0) {
          if (!_refuelSaid) {
            _refuelSaid = true;
            _say('Tour de ${_airport?.cityAt(year) ?? 'contrôle'}', Lingala.zelaMoke, 'Les passagers montent à bord.');
          }
        } else if (boost && t < _pisteLibre) {
          if (!_refuelSaid) {
            _refuelSaid = true;
            _say('Tour de ${_airport?.cityAt(year) ?? 'contrôle'}', Lingala.zelaMoke, 'Le bus quitte la piste.');
          }
        } else if (boost && _truckT >= 0) {
          if (!_refuelSaid) {
            _refuelSaid = true;
            _say('Tour de ${_airport?.cityAt(year) ?? 'contrôle'}', Lingala.zelaMoke, 'Attends la fin du plein.');
          }
        } else if (boost && fuel < 50) {
          // Réservoir presque vide : pas de décollage sans le plein.
          if (!_refuelSaid) {
            _refuelSaid = true;
            _say(
              'Tour de ${_airport?.cityAt(year) ?? 'contrôle'}',
              Lingala.mafuta,
              'Réservoir vide : fais d\'abord le plein.',
              // Il cache le bouton du plein : court, et parti dès que le camion arrive.
              seconds: 2.6,
              done: () => _truckT >= 0 || fuel >= 50,
            );
          }
        } else if (boost) {
          _setPhase(FlightPhase.rolling);
        }
        if (!boost) _refuelSaid = false;
      case FlightPhase.rolling:
        _roll(dt);
      case FlightPhase.climbing:
        _climb(dt);
      case FlightPhase.cruising:
        _cruise(dt, ts);
      case FlightPhase.approach:
        _approach(dt);
      case FlightPhase.ground:
        _ground(dt);
      case FlightPhase.crashed:
        if (_wrecked) {
          groundSpeed = math.max(0, groundSpeed - _unit * 700 * dt);
          worldX += groundSpeed * dt;
          _smoke(dt);
        } else {
          // L'avion pique du nez, tombe en fumant, puis s'écrase en bas de l'écran.
          vy = _drowned ? _h * 0.10 : vy + _h * 0.9 * dt;
          planeY += vy * dt;
          pitch = math.min(0.75, pitch + dt * 0.5);
          worldX += groundSpeed * dt * 0.6;
          _smoke(dt);
          if (_impact && !_stilled && phaseTime > 2.6) {
            _stilled = true;
            onStill?.call();
          }
          if (!_impact && planeY > _h * 0.92) {
            _impact = true;
            shake = 0.8;
            flash = 0.6;
            onBuzz?.call(600, 255);
            HapticFeedback.heavyImpact();
            _burst(
              planeX,
              _h * 0.95,
              60,
              const [Color(0xFFFFB04A), Color(0xFFFF3B3B), Colors.white],
              speed: 380,
              size: 6,
            );
          }
        }
      case FlightPhase.finished:
        if (homecoming.value) {
          // Posé à N'djili : l'avion freine sur la piste pendant que la fête commence.
          groundSpeed = math.max(0, groundSpeed - _unit * 180 * dt);
          worldX += groundSpeed * dt;
          planeY = _planeOnGroundY + _groundShift;
          pitch += (0 - pitch) * math.min(1, dt * 4);
        } else {
          worldX += groundSpeed * dt;
          planeX += (_w * 0.5 - planeX) * dt;
          planeY += (_h * 0.45 - planeY) * dt;
        }
        if (phaseTime % 1.6 < dt) _confetti();
        // Les cadeaux descendent doucement sous leurs parachutes, en se balançant.
        if (phaseTime % 0.5 < dt) {
          _gifts.add(
            _Particle(
              _rng.nextDouble() * _w,
              -60 * _unit,
              0,
              (55 + _rng.nextDouble() * 45) * _unit,
              _rng.nextDouble() * 4,
              Colors.white,
              (11 + _rng.nextDouble() * 6) * _unit,
            )..rot = _rng.nextDouble() * 6,
          );
        }
    }

    _updateWorld(dt, ts);

    // Dans les turbulences, le téléphone vibre doucement, lentement.
    // Seulement quand l'avion est vraiment secoué : pas pendant toute une époque d'orages.
    if (_turbulence > 0 && phase == FlightPhase.cruising && t >= _nextBuzz) {
      _nextBuzz = t + 2.4 + _rng.nextDouble() * 0.8;
      onBuzz?.call(80, 90);
    }

    _runStage(dt);
    _montreSecousse();
    _hudTimer -= dt;
    if (_hudTimer <= 0) {
      // Le tableau de bord se met à jour 5 fois par seconde : assez pour l'œil, bien moins de travail.
      _hudTimer = 0.2;
      _pushHud();
    }
  }

  void _autopilot() {
    if (phase != FlightPhase.cruising) {
      boost = phase != FlightPhase.crashed && phase != FlightPhase.finished;
      touchTarget = null;
      return;
    }
    if (_offerPending && t - _offerAt > 1.5) acceptStopover();
    boost = (t % 8) < 3;
    if (_finaleT < 0) {
      if (t < _apNext && _apTarget != null) {
        touchTarget = _apTarget;
        return;
      }
      _apNext = t + 0.22 + _level * 0.25;
      if (_apBlind <= t && _rng.nextDouble() < 0.025 + _level * 0.06) _apBlind = t + 0.9 + _level;
    }
    final blind = t < _apBlind;
    _Pickup? goal;
    for (final p in _pickups) {
      if (p.x < planeX - 10) continue;
      final better =
          goal == null ||
          (p.kind == _PickupKind.medal && goal.kind != _PickupKind.medal) ||
          (p.kind == goal.kind && p.x < goal.x) ||
          (p.kind == _PickupKind.fuel && fuel < 55 && goal.kind == _PickupKind.star);
      if (better) goal = p;
    }
    var y = _rings.where((r) => !r.done).firstOrNull?.y ?? goal?.y ?? _h * 0.45;
    for (final c in _clouds) {
      if (blind || !c.storm || c.x < planeX - c.r || c.x > planeX + 420 * _unit) continue;
      if ((y - c.y).abs() < c.r * 2.4) y = c.y + (planeY > c.y ? 1 : -1) * c.r * 2.6;
    }
    for (final z in _hazards) {
      if (blind || z.x < planeX - 80 * _unit || z.x > planeX + 420 * _unit) continue;
      if (z.kind == _HazardKind.wall) y = _wallGap(z);
      if (z.kind == _HazardKind.twister) y = math.max(y, _twisterTip(z) + 50 * _unit);
    }
    for (final b in _bubbles) {
      if (blind || b.x < planeX - b.r || b.x > planeX + 420 * _unit) continue;
      if ((y - b.y).abs() < b.r * 1.5) y = b.y + (planeY > b.y ? 1 : -1) * b.r * 1.7;
    }
    // Les avions de chasse : choisir la hauteur la plus éloignée de ceux qui arrivent.
    final threats = [
      // Un chasseur arrêté qui vise n'est pas sur ton chemin : ce sont ses missiles qu'il faut éviter.
      // Pour ce qui file vers toi, on regarde aussi où il passera quand il arrivera à ta hauteur.
      for (final j in _jets)
        if (j.x > planeX - _jetLength * 0.5 && j.wait < 0.5 && !(j.hunter && !j.leaving)) ...[
          Offset(j.x, j.y),
          Offset(j.x, j.y + j.drift * ((j.x - planeX) / (j.speed + (j.aimed ? 0 : _scroll))).clamp(0.0, 3.0)),
        ],
      for (final b in _bombs)
        if (b.x > planeX - 40 * _unit && b.x < planeX + 500 * _unit) Offset(b.x, b.y + b.vy * 0.4),
    ];
    if (!blind && threats.any((j) => (j.dy - y).abs() < _h * 0.16)) {
      var best = y, bestGap = -1.0;
      for (var i = 0; i <= 12; i++) {
        final c = _h * (0.14 + i * 0.06);
        final gap = threats.map((j) => (j.dy - c).abs()).reduce(math.min) - (c - planeY).abs() * 0.15;
        if (gap > bestGap) {
          bestGap = gap;
          best = c;
        }
      }
      y = best;
    }
    // Le volcan en éruption : on monte. Le grand fleuve : on reste au-dessus de l'eau.
    if (_volcanoDanger) y = math.min(y, _h * 0.3);
    if (t < _riverUntil) y = math.min(y, _h * 0.56);
    touchTarget = _apTarget = Offset(_w * 0.26, y.clamp(_h * 0.14, _h * 0.86));
  }

  void _roll(double dt) {
    if (_takeoffs == 0 && _tutorial == 0 && groundSpeed > _unit * 300) {
      _tutorial = 1;
      _say('Tour de Léopoldville', Lingala.tokende, 'Garde TURBO : à la bonne vitesse, l\'avion décolle tout seul.');
    }
    final accel = boost ? 0.3 : -0.12;
    final v = (groundSpeed / (_unit * 560)).clamp(0.0, 1.0);
    final nv = (v + accel * dt).clamp(0.0, 1.0);
    groundSpeed = nv * _unit * 560;
    worldX += groundSpeed * dt;
    planeY = _planeOnGroundY;
    // Rotation : au bout de l'élan, ou en fin de piste pour ne jamais sortir
    final nearEnd = worldX - _runwayOrigin + planeX > _runwayEnd * _unit - planeLength * 1.5;
    if (nv >= 1 || nearEnd) {
      climbStartY = planeY;
      _climbFrom = climb;
      _setPhase(FlightPhase.climbing);
    }
  }

  void _climb(double dt) {
    climb = math.min(1, climb + dt / 5);
    final e = Curves.easeInOut.transform(((climb - _climbFrom) / (1 - _climbFrom)).clamp(0.0, 1.0));
    planeY = climbStartY + (_h * 0.45 - climbStartY) * e;
    pitch = -0.2 * math.sin(math.pi * math.min(1, climb * 1.15));
    gear = (1 - (climb - 0.12) / 0.3).clamp(0.0, 1.0);
    groundSpeed = _unit * (560 + 120 * climb);
    worldX += groundSpeed * dt;
    if (climb >= 1) {
      tilt.calibrate();
      _airT = 0;
      _setPhase(FlightPhase.cruising);
      _nextOffer = t + 20;
      // La cabine parle juste après le décollage, derrière les messages de la tour et de l'Indépendance.
      if (passengers > 0 && _takeoffs > 0) _talk(TalkMoment.takeoff, force: true);
      if (_takeoffs++ == 0) {
        // Le premier vol commence par l'Indépendance : le commandant donne la mission après.
        // Pendant ce temps, la tour explique les commandes, une chose à la fois.
        if (_indep == 0 && year < 1960.6) {
          _startIndependence();
        } else {
          _queueBanner(
            const FlightBanner('Ta mission : le 30 juin 2027', 'Ramène le Congo jusqu\'à ses 67 ans d\'indépendance'),
          );
        }
        _say(
          'Tour de Léopoldville',
          Lingala.elonga,
          tilt.available
              ? 'Tu voles ! ▲ pour monter, ▼ pour descendre, ou incline le téléphone.'
              : 'Tu voles ! ▲ pour monter, ▼ pour descendre, ou glisse le doigt.',
          seconds: 5.5,
        );
      } else if (_airport != null) {
        final m = mission.value;
        _queueBanner(
          FlightBanner(
            '${Lingala.tokende} De retour en vol',
            m != null && m.boarded
                ? '$passengers passagers à bord · cap sur ${m.to.cityAt(year)}'
                : 'Plein fait à ${_airport!.cityAt(year)} · avion révisé',
          ),
        );
        if (m != null && m.boarded) {
          _missionSince = t;
          _missionShownAt = t;
        }
      }
    }
  }

  /// TURBO fait avancer les années plus vite, sauf au début de l'histoire (1960 jusqu'après la mort de Lumumba) :
  /// l'Indépendance et la sécession se vivent lentement.
  double get _calendarBoost => boost && year >= 1961.2 ? 1.6 : 1;

  double get _scroll => _unit * 490 * (boost ? 1.6 : 1) * (0.8 + type.speed * 0.4);

  void _cruise(double dt, double ts) {
    if (stormCall.value != null && t >= _callUntil) stormCall.value = null;
    if (_finaleT >= 0) return _cruiseFinale(dt, ts);
    if (_bT >= 0) return _cruiseBoulevard(dt);
    // La descente sur le boulevard attend un ciel sans message : le calendrier s'arrête pour elle.
    final scene = _boulevardDue;
    if (scene >= 0 && _checkBoulevard(scene, dt)) return;
    // Pendant un moment bonus, l'avion file plus vite.
    final scroll = _scroll * ts * _rush;
    worldX += scroll * dt;
    for (final r in _rings) {
      r.x -= scroll * dt;
    }
    groundSpeed = scroll;
    _flightT += dt;
    _stageT += dt;
    _airT += dt;
    if (_zone == null) {
      // Juste après le décollage, le ciel est calme : l'histoire reprend après quelques secondes.
      year +=
          dt *
          ts /
          _yearSeconds *
          _calendarBoost *
          _storyPace *
          _gapBoost *
          // Une fiche est à l'écran : le calendrier ralentit, on a le temps de voir la photo et de lire.
          (card.value != null && !_duel ? 0.45 : 1) *
          (_indep == 1 || _maintT >= 0 || scene >= 0 || _bonusT >= 0
              ? 0
              : (_nextZone == 0 ? (_katangaWaiting ? 0.06 : 1) : (_airT < 14 ? 0.06 : 1)));
      if (_songHold case (final from, final y0, final until, final secs)) {
        final k = (t - from) / secs;
        if (k >= 1) {
          _songHold = null;
        } else {
          year = math.min(year, y0 + (until - y0) * k);
        }
      }
      _checkDecade();
    } else {
      _updateZone(dt * ts);
    }
    if (_indep == 1) _updateIndependence();
    // Après l'Indépendance, un court moment de calme avant l'annonce de la sécession du Katanga.
    if ((_nextZone == 0 ? !_katangaWaiting : _airT >= 10) && _indep != 1) _checkZone();
    if (_zone == null && year >= _finaleFrom && year < _homeYear) return _startFinale();
    _steer(dt);
    if (_dance > 0) {
      // L'avion danse : il balance ses ailes au rythme de la joie.
      _dance = math.max(0, _dance - dt);
      pitch += math.sin(t * 11) * 0.1 * math.min(1, _dance);
      if (phaseTime % 0.5 < dt) {
        _burst(planeX, planeY, 6, const [ChachaColors.yellow, ChachaColors.red, ChachaColors.sky], speed: 120, size: 3);
      }
    }
    _spawnSkyLife();
    if (_zone == null && t >= _nextChat && _quiet && !_eventSoon) {
      _nextChat = t + 40 + _rng.nextDouble() * 30;
    }

    // Carburant
    final maxVy = _h * (0.7 + type.handling * 0.6);
    double targetVy, targetVx;
    if (touchTarget != null) {
      targetVy = ((touchTarget!.dy - planeY) * 5).clamp(-maxVy, maxVy);
      targetVx = ((touchTarget!.dx.clamp(_w * 0.1, _w * 0.45) - planeX) * 3).clamp(-_w, _w);
    } else {
      final iy = (keyY + tilt.vertical).clamp(-1.0, 1.0);
      final ix = (keyX + tilt.horizontal).clamp(-1.0, 1.0);
      targetVy = iy * maxVy;
      targetVx = ix * _w * 0.4;
    }
    // Pendant l'entretien, les commandes sont bloquées : l'avion tient sa ligne le temps de la réparation.
    if (_maintT >= 0) targetVy = targetVx = 0;
    vy += (targetVy - vy) * math.min(1, dt * 8);
    vx += (targetVx - vx) * math.min(1, dt * 6);
    // Dans les turbulences, l'air pousse l'avion par à-coups : il faut tenir sa ligne.
    final gust = t < _turbUntil
        ? (math.sin(t * 5.3) + math.sin(t * 8.9 + 1.7) * 0.6) * _h * 0.16 * _turbPower * math.min(1, (_turbUntil - t))
        : 0.0;
    planeY = (planeY + (vy + gust) * dt).clamp(_h * 0.12, _h * 0.88);
    planeX = (planeX + vx * dt).clamp(_w * 0.1, _w * 0.45);
    // En guerre, le kérosène part bien plus vite.
    fuel -= dt * ts * (1.15 + (boost ? 1.3 : 0)) * (1.35 - type.tank * 0.6) * (_zone != null ? 1.8 : 1);
    condition = math.max(0, condition - _hurt(dt * ts * 0.15));
    if (_lastLeg) {
      // Sans escale jusqu'au bout, l'avion ne manque de rien.
      fuel = math.max(fuel, 60);
      condition = math.max(condition, 60);
    }
    if (fuel < 25 && !_lowFuelSaid) {
      _lowFuelSaid = true;
      _hudAwakeUntil = t + 8;
      onBuzz?.call(120, 140);
      _float(
        reserve >= 5 ? 'Kérosène 25 % · ta réserve prendra le relais' : 'Kérosène 25 % · vite, un bidon rouge !',
        planeX,
        planeY - 44 * _unit,
        const Color(0xFFFF8A65),
      );
    }
    if (fuel > 40) _lowFuelSaid = false;
    if (fuel > 70) _halfFuelSaid = false;
    // Trop de chocs : la tour demande l'entretien ; à zéro, l'avion ne tient plus et tombe.
    if (condition < 35 && !_wornSaid) {
      _wornSaid = true;
      _say(
        'Tour de contrôle',
        Lingala.keba,
        _zone == null
            ? 'Ton avion est abîmé à ${condition.round()} %. Que faire : attrape le rond BLEU avec une clé qui arrive '
                  'dans quelques secondes, il répare l\'avion. Ou touche ATTERRIR : à l\'aéroport, l\'entretien le remet à 100 %.'
            : 'Ton avion est abîmé à ${condition.round()} %. Que faire : attrape le rond BLEU avec une clé qui arrive '
                  'dans quelques secondes. Dès la fin de la zone, touche ATTERRIR pour l\'entretien.',
        first: true,
        still: () => condition < 40 && _maintT < 0,
      );
      _nextKit = math.min(_nextKit, t + 3);
    }
    if (condition > 60) {
      _wornSaid = false;
      _wornAlert = 100;
    }
    _alertWorn();
    if (condition <= 0 && _finaleT < 0) {
      _queueBanner(
        const FlightBanner('L\'avion ne tient plus', 'Trop de chocs sans entretien', color: ChachaColors.red),
        first: true,
      );
      lives = 0;
      _failWhy = 'État de l\'avion à 0 % : trop de chocs, sans kit ni entretien';
      _clearStage(all: true);
      _setPhase(FlightPhase.crashed);
      return;
    }
    if (!_lastLeg &&
        _bonusT < 0 &&
        _offerCalm &&
        !_offerPending &&
        _calmForStop &&
        t >= _nextOffer &&
        (fuel < 35 || condition < 30)) {
      _offerStopover();
    }
    _checkMission();
    _updateCabin(dt);
    if (fuel < 50 && !_halfFuelSaid) {
      // La jauge se rallume, un mot passe au-dessus de l'avion : rien ne coupe le vol.
      _halfFuelSaid = true;
      _hudAwakeUntil = t + 6;
      _float('Kérosène 50 % · attrape les bidons rouges', planeX, planeY - 44 * _unit, const Color(0xFFFFD54A));
    }
    // L'alerte ne vient que si la réserve ne suffit pas à tenir.
    // Pendant la chanson d'Ali et après le boulevard de 1990, la tour ne parle du kérosène qu'en cas d'urgence.
    if (fuel < (_listening ? 10 : 22) && fuel + reserve < 30 && t >= _nextFuelAlert && !_offerPending) _fuelAlert();
    // La question attend un moment sans message, dix secondes après une étape. À sec, elle n'attend plus.
    final calm = _onStage == null && _cues.isEmpty && cabin.value == null && t >= _pauseClosedAt + 10;
    if (_bonusT < 0 && (fuel < 25 && calm || fuel < 8 && t >= _pauseClosedAt + 4) && _quizCount < 3 && t >= _nextQuiz ||
        quizNow) {
      quizNow = false;
      _askQuiz();
    }
    // Les questions sur le Congo : quand le ciel est libre. Si elles attendent depuis longtemps, elles passent
    // devant les petites paroles de la cabine, mais jamais devant une fiche d'histoire ou un message urgent.
    final place = calm || t > _nextCongo + 25 && _onStage == null && cabin.value == null && !_cues.any((c) => c.story != null || c.urgent) && t >= _pauseClosedAt + 6;
    if (place && t >= _nextCongo && _bonusT < 0 && _skyFree && !_boulevardSoon && !_offerPending && year >= 1961 && year < 2026.5 && !_duel) {
      _askCongo();
    }
    // Le kit attend que la fiche d'histoire soit lue : on n'apprend pas en esquivant.
    if (t >= _nextKit &&
        (fuel < 55 || condition < 55) &&
        card.value == null &&
        turningPoint.value == null &&
        _bonusT < 0 &&
        stormCall.value == null) {
      _spawnKit();
    }
    // La réserve se verse toute seule quand le réservoir descend à 12 %.
    if (fuel < 12 && reserve >= 1) {
      useReserve(auto: true);
    } else if (fuel <= 0) {
      fuel = 45;
      _queueBanner(
        const FlightBanner('Panne sèche !', "Ravitaillement d'urgence : une vie en moins", color: ChachaColors.red),
      );
      _loseLife('Panne sèche');
    }
    if (year.floor() > _yearSent && _startSent) {
      _yearSent = year.floor();
      _report('year');
      _yearMedals();
      _passRivals();
    }
    // Chaque nouvelle année devient le point de reprise, guerre comprise : après un crash en 1962,
    // on reprend en 1962, au milieu de la sécession, avec les vagues déjà passées.
    if (year.floor() > (checkpoint.value?.year.floor() ?? 0) && phase == FlightPhase.cruising && _finaleT < 0) {
      _saveCheckpoint(year);
    }
    // On quitte les années 1970 : Zaïko Langa Langa ouvre les années 1980, dans un ciel sans obstacle.
    if (!_eightiesSaid && year >= 1980 && year < 1981 && _zone == null && phase == FlightPhase.cruising) {
      _eightiesSaid = true;
      _calmUntil = math.max(_calmUntil, t + 40);
      _queueBanner(
        const FlightBanner(
          'Bienvenue dans les années 1980',
          '♪ Zaïko Langa Langa · Ngwasuma · ciel calme, profite',
          color: ChachaColors.yellow,
        ),
        first: true,
      );
      _song('ngwasuma');
    }

    _spawnHistory();
    _spawnAmbient();
    _checkEras();
    _bonusT >= 0 ? _updateBonus(dt) : _checkBonus();
    // Une reprise entre 1997 et 2001 retrouve « Franc congolais ».
    if (year >= 1997.38 && year < 2001 && phase == FlightPhase.cruising && _finaleT < 0) _startFranc();

    if (year >= _endYear) {
      year = _endYear;
      _setPhase(FlightPhase.finished);
      if (!_offRecord) {
        Checkpoint.clear();
        saveFlight(_record(true));
      }
      _queueBanner(
        const FlightBanner('${Lingala.dipanda} 30 juin 2027', '67 ans d\'indépendance · Indépendance Cha Cha'),
      );
      _queueBanner(const FlightBanner('Des cadeaux pour toi !', 'Le Congo t\'a raconté son histoire, de 1960 à 2027'));
      _confetti();
      onFinale?.call();
    }
  }

  /// Pilotage : doigt, inclinaison ou flèches.
  void _steer(double dt) {
    final maxVy = _h * (0.7 + type.handling * 0.6);
    double targetVy, targetVx;
    if (touchTarget != null) {
      targetVy = ((touchTarget!.dy - planeY) * 5).clamp(-maxVy, maxVy);
      targetVx = ((touchTarget!.dx.clamp(_w * 0.1, _w * 0.45) - planeX) * 3).clamp(-_w, _w);
    } else {
      final iy = (keyY + tilt.vertical).clamp(-1.0, 1.0);
      final ix = (keyX + tilt.horizontal).clamp(-1.0, 1.0);
      targetVy = iy * maxVy;
      targetVx = ix * _w * 0.4;
    }
    // Pendant l'entretien, les commandes sont bloquées : l'avion tient sa ligne le temps de la réparation.
    if (_maintT >= 0) targetVy = targetVx = 0;
    vy += (targetVy - vy) * math.min(1, dt * 8);
    vx += (targetVx - vx) * math.min(1, dt * 6);
    planeY = (planeY + vy * dt).clamp(_h * 0.12, _h * 0.88);
    planeX = (planeX + vx * dt).clamp(_w * 0.1, _w * 0.45);
    pitch += ((vy / maxVy) * 0.28 - pitch) * math.min(1, dt * 6);
  }

  // ------------------------------------------------------------- finale

  void _startFinale() {
    _finaleT = 0;
    _finaleStep = 0;
    _finaleYear0 = year;
    _autoHome = false;
    _autoT = 0;
    _stormClock = 0;
    _rush = 1;
    _stormWave = _wallsPassed = _stormHits = 0;
    _finaleMonth = -1;
    _countdownUntil = 0;
    _rings.clear();
    _wallX = -1e9;
    _wallCounted = true;
    boost = turboLock = false;
    mission.value = null;
    cabin.value = null;
    _offerPending = false;
    _clearStage();
    _hazards.clear();
    _turbUntil = 0;
    // Seuls les obstacles de la tempête : plus d'orage au hasard, chaque vague est écrite.
    _nextSquall = t + 1e6;
    if (passengers == 0) passengers = (type.seats * 0.8).round();
    _song('moloto');
    _sponsor = _tow = null;
    _stormSaid = false;
    _pushHud();
  }

  void _call(String kicker, String title, String line, {int color = 0}) {
    // La grande annonce passe seule : pas de cri de passager par-dessus.
    shout.value = null;
    stormCall.value = StormCall(kicker, title, line, color: color, low: planeY < _h * 0.5);
    _callUntil = t + 1.9;
    onBuzz?.call(60, 120);
  }

  /// Un mur d'orages avec un seul passage, et une ligne d'étoiles qui montre le trou.
  void _stormWall() {
    final gaps = [_h * 0.25, _h * 0.5, _h * 0.72]..remove(_gapY);
    _gapY = gaps[_rng.nextInt(gaps.length)];
    _wallX = _w + 140 * _unit;
    _wallCounted = false;
    _wallHit = false;
    for (var y = _h * 0.12; y <= _h * 0.9; y += _h * 0.13) {
      if ((y - _gapY).abs() < _h * 0.15) continue;
      _clouds.add(
        _Cloud(
          _wallX + (_rng.nextDouble() - 0.5) * 40 * _unit,
          y,
          _unit * (30 + _rng.nextDouble() * 12),
          1,
          storm: true,
        ),
      );
    }
    for (var i = 0; i < 5; i++) {
      _pickups.add(_Pickup(_PickupKind.star, _wallX - (4 - i) * 46 * _unit, _gapY));
    }
  }

  /// Un éclair annoncé : le nuage noir s'allume au-dessus d'une colonne, puis la foudre tombe.
  void _stormStrike(double aimY, {double ahead = 80}) {
    final size = _h * 0.4;
    final y = (aimY - size * 0.55).clamp(_h * 0.06, _h * 0.58);
    _hazards.add(_Hazard(_HazardKind.strike, _w + ahead * _unit, y, size, _rng.nextDouble()));
  }

  /// Une rivière d'étoiles en vague : la ligne à suivre dans les turbulences.
  void _starWave() {
    for (var i = 0; i < 12; i++) {
      _pickups.add(
        _Pickup(
          _PickupKind.star,
          _w + (40 + i * 44) * _unit,
          _h * (0.5 + 0.28 * math.sin(i * 0.55 + _rng.nextDouble())),
        ),
      );
    }
  }

  /// Secoué par la tempête : un grand choc, des points perdus, mais jamais de chute si près du but.
  void _finaleJolt(String why) {
    if (invulnerable > 0 || _autoHome) return;
    invulnerable = 1.2;
    _stormHits++;
    _hazardStreak = 0;
    if ((_wallX - planeX).abs() < 160 * _unit) _wallHit = true;
    shake = math.max(shake, 0.6);
    flash = math.max(flash, 0.35);
    _turbulence = math.max(_turbulence, 1.0);
    vy += (_rng.nextBool() ? 1 : -1) * _h * 0.9;
    score = math.max(0, score - 100);
    condition = math.max(25, condition - 6);
    onBuzz?.call(220, 200);
    HapticFeedback.heavyImpact();
    _cry();
    _float('$why · secoué ! −100 points', planeX, planeY - 40 * _unit, const Color(0xFFFFB04A));
    _pushHud();
  }

  /// Le mur passé sans toucher un nuage : « Passage parfait ! ».
  void _checkWall() {
    if (_wallCounted || _wallX > planeX - 40 * _unit) return;
    _wallCounted = true;
    if (_wallHit) return;
    _wallsPassed++;
    _hazardStreak++;
    score += 100;
    _float('Passage parfait ! +100', planeX, planeY - planeLength * 0.45, ChachaColors.yellow);
    _burst(planeX, planeY, 20, const [ChachaColors.yellow, Colors.white, Color(0xFF7CF29A)], speed: 240, size: 3);
    _fly(_FlyKind.star, planeX, planeY, 'points', n: 3);
    onSound?.call('etoile');
    _pushHud();
  }

  /// Les vagues de la tempête, à l'heure dite.
  void _stormWaves() {
    final f = _stormClock;
    switch (_finaleStep) {
      case 0 when f >= 3:
        _stormWave = 1;
        _call('VAGUE 1 / 4', 'TURBULENCES', 'L\'air secoue l\'avion · tiens ta ligne');
        _turbUntil = t + 9;
        _turbPower = 0.75;
        _finaleRain = 0.5;
        _starWave();
        _finaleStep++;
      case 1 when f >= 12.5:
        _stormWave = 2;
        _call('VAGUE 2 / 4', 'MUR D\'ORAGES', 'Passe par le trou · suis les étoiles', color: 1);
        _finaleRain = 0.8;
        onSwell?.call(1, 5);
        _stormWall();
        _finaleStep++;
      case 2 when f >= 18:
        _stormWall();
        _finaleStep++;
      case 3 when f >= 24:
        _stormWave = 3;
        _call('VAGUE 3 / 4', 'LA FOUDRE', 'Le nuage s\'allume avant l\'éclair · ne reste pas dessous', color: 2);
        _stormStrike(planeY);
        _stormStrike(planeY < _h * 0.5 ? _h * 0.72 : _h * 0.3, ahead: 380);
        _finaleStep++;
      case 4 when f >= 29.5:
        _stormStrike(planeY);
        _stormStrike(_h * 0.5, ahead: 330);
        _finaleStep++;
      case 5 when f >= 35:
        _stormWave = 4;
        _call('VAGUE 4 / 4', 'LE CŒUR DE LA TEMPÊTE', 'Tout à la fois · accroche-toi !', color: 1);
        _rush = 1.22;
        _finaleRain = 1;
        _turbUntil = t + 15;
        _turbPower = 0.55;
        flash = 0.5;
        shake = math.max(shake, 0.4);
        _stormWall();
        _finaleStep++;
      case 6 when f >= 40.5:
        _stormWall();
        _stormStrike(_gapY < _h * 0.5 ? _h * 0.75 : _h * 0.25, ahead: 420);
        _finaleStep++;
      case 7 when f >= 46:
        _stormWall();
        slowMo = 1.2;
        _finaleStep++;
      case 8 when f >= 51:
        // Le calme après la tempête : le ciel s'ouvre, et la prime des passages réussis.
        _rush = 1;
        _finaleRain = 0;
        _turbUntil = 0;
        _peace = 6;
        _confetti();
        final bonus = _wallsPassed * 150 + (_stormHits == 0 ? 500 : 0);
        score += bonus;
        _call(
          _stormHits == 0 ? 'SANS UNE ÉGRATIGNURE' : '$_wallsPassed PASSAGES RÉUSSIS',
          'LE CIEL S\'OUVRE',
          bonus > 0 ? 'Bravo, pilote ! +$bonus points' : 'Bravo, tu as traversé la tempête',
          color: 3,
        );
        onSound?.call('etoile');
        _pushHud();
        _finaleStep++;
    }
  }

  void _cruiseFinale(double dt, double ts) {
    _finaleT += dt;
    if (stormCall.value != null && t >= _callUntil) stormCall.value = null;
    final scroll = _scroll * ts * _rush;
    worldX += scroll * dt;
    groundSpeed = scroll;
    _wallX -= scroll * dt;
    for (final r in _rings) {
      r.x -= scroll * dt;
    }
    fuel = math.min(100, fuel + dt * 4);
    // Un nouveau mois : le calendrier se montre, après l'annonce s'il y en a une.
    final month = (year * 12).floor();
    if (month != _finaleMonth) {
      _finaleMonth = month;
      if (!_autoHome) _countdownUntil = math.max(t, _callUntil) + 3;
    }

    if (!_autoHome) {
      // Une fiche à lire (ou son médaillon qui arrive) : la tempête attend, aucune vague ne s'annonce par-dessus.
      final reading =
          card.value != null ||
          banner.value != null ||
          radio.value != null ||
          planeCard.value != null ||
          _pickups.any((p) => p.event != null);
      if (!reading && !_stormSaid) {
        _stormSaid = true;
        _call('OCTOBRE 2026', 'LA GRANDE TEMPÊTE', 'Tiens l\'avion jusqu\'en mai 2027', color: 2);
      }
      if (!reading) _stormClock += dt;
      final k = (_stormClock / _stormLength).clamp(0.0, 1.0);
      year = math.max(year, _finaleYear0 + (_stormEnd - _finaleYear0) * k);
      if (autopilot) {
        // Le pilote automatique des démonstrations : il garde le cap et plonge vers le passage du mur.
        final wallAhead = _wallX > planeX - 60 * _unit && _wallX < planeX + 520 * _unit;
        final cruiseY = _h * (0.45 + 0.08 * math.sin(_finaleT * 0.7));
        touchTarget = Offset(_w * (wallAhead ? 0.3 : 0.24), wallAhead ? _gapY : cruiseY);
      }
      _steer(dt);
      // Dans les turbulences, l'air pousse l'avion par à-coups.
      if (t < _turbUntil) {
        final gust =
            (math.sin(t * 5.3) + math.sin(t * 8.9 + 1.7) * 0.6) *
            _h *
            0.16 *
            _turbPower *
            math.min(1, (_turbUntil - t));
        planeY = (planeY + gust * dt).clamp(_h * 0.12, _h * 0.88);
      }
      _stormWaves();
      _checkWall();
      if (_stormClock >= _stormLength && !reading) {
        // Mai 2027 : le pilote automatique prend la main. Plus aucune secousse : le ciel est à la fête.
        _autoHome = true;
        _stormWave = 0;
        touchTarget = null;
        boost = false;
        shake = 0;
        _turbulence = 0;
        _turbUntil = 0;
        _finaleRain = 0;
        _rush = 1.3;
        _spawnRings();
        _call('MAI 2027', 'PILOTE AUTOMATIQUE', 'L\'avion te ramène à Kinshasa pour le 30 juin', color: 2);
        _pushHud();
      }
    } else {
      _autoT += dt;
      year = _stormEnd + (_homeYear - _stormEnd) * (_autoT / _autoLength).clamp(0.0, 1.0);
      // L'avion vise la prochaine arche : il plonge et remonte de l'une à l'autre.
      final next = _rings.where((r) => !r.done).firstOrNull;
      touchTarget = Offset(_w * 0.26, next?.y ?? _h * (0.42 + 0.04 * math.sin(_autoT)));
      _steer(dt);
      _checkRings();
      if (_autoT >= _autoLength && !_homeApproach) _beginHomecoming();
    }
    _spawnHistory();
    _spawnAmbient();
    _checkEras();
  }

  /// Les arches de mai : une toutes les 1,15 seconde, en vague, chacune avec les jours qui restent quand
  /// l'avion la traverse.
  void _spawnRings() {
    _rings.clear();
    final speed = _scroll * _rush;
    for (var i = 0; i < 8; i++) {
      final at = 1.6 + i * 1.15;
      final y = _stormEnd + (_homeYear - _stormEnd) * (at / _autoLength);
      final days = math.max(1, ((2027.4945 - y) * 365).ceil());
      _rings.add(_Ring(planeX + speed * at, _h * (0.5 + 0.12 * math.sin(i * 1.25 + 0.6)), 'J-$days', i % 3));
    }
  }

  double get _ringRy => _h * 0.16;

  /// L'avion traverse une arche : des étincelles, un son, des points. Jamais de secousse.
  void _checkRings() {
    for (final r in _rings) {
      if (r.done || r.x > planeX) continue;
      r.done = true;
      if ((planeY - r.y).abs() > _ringRy * 0.75) continue;
      r.passed = true;
      r.at = t;
      score += 50;
      _float('${r.text} · +50', planeX + planeLength * 0.2, r.y - _ringRy - 8 * _unit, ChachaColors.yellow);
      _burst(
        r.x,
        r.y,
        22,
        const [ChachaColors.yellow, Colors.white, Color(0xFF3AA0FF), Color(0xFFE8343C)],
        speed: 260,
        size: 3,
      );
      onSound?.call('etoile');
      HapticFeedback.selectionClick();
      _pushHud();
    }
  }

  /// Une arche, vue un peu de côté : la moitié du fond passe derrière l'avion, celle de devant par-dessus.
  /// Un tube épais aux couleurs du drapeau, un liseré d'or, un reflet ; traversée, elle grandit et s'efface.
  void _drawRing(Canvas canvas, _Ring r, {required bool front, bool texteSeul = false}) {
    final pass = r.at < 0 ? 0.0 : ((t - r.at) / 0.45).clamp(0.0, 1.0);
    if (pass >= 1) return;
    final grow = 1 + 0.55 * Curves.easeOut.transform(pass);
    final fade = 1 - pass;
    final ry = _ringRy * grow, rx = ry * 0.36;
    final c = Offset(r.x, r.y);
    final rect = Rect.fromCenter(center: c, width: rx * 2, height: ry * 2);
    final (main, rim) = switch (r.style) {
      0 => (const Color(0xFF1E7BFF), ChachaColors.yellow),
      1 => (const Color(0xFFE8343C), ChachaColors.yellow),
      _ => (const Color(0xFFFFC21A), const Color(0xFF1E7BFF)),
    };
    final start = front ? -math.pi / 2 : math.pi / 2;
    final w = 17 * _unit;
    Color a(Color k, [double o = 1]) => k.withValues(alpha: k.a * o * fade);
    if (texteSeul && r.done) return;
    if (!texteSeul) {
    if (!front) {
      // Un halo derrière l'arche : on voit de loin où passer.
      canvas.drawOval(
        rect.inflate(w),
        Paint()..shader = ui.Gradient.radial(c, ry + w, [a(main, 0), a(main, 0.25), a(main, 0)], [0.55, 0.85, 1]),
      );
    }
    void arc(double width, Color color, {Offset shift = Offset.zero, Rect? on}) => canvas.drawArc(
      (on ?? rect).shift(shift),
      start,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
    // L'épaisseur du tube, son dessus, le liseré d'or, puis un reflet blanc.
    arc(w, a(Color.lerp(main, Colors.black, 0.5)!), shift: Offset(0, 4 * _unit));
    arc(w, a(front ? main : Color.lerp(main, Colors.black, 0.22)!));
    arc(w * 0.62, a(Color.lerp(main, Colors.white, front ? 0.28 : 0.12)!));
    arc(w * 0.2, a(rim), on: rect.deflate(w * 0.32));
    if (front) arc(w * 0.16, a(Colors.white, 0.75), on: rect.inflate(w * 0.22).shift(Offset(-w * 0.1, 0)));
    if (!front || r.done) return;
    // Des étincelles tournent autour de l'arche qui attend l'avion.
    for (var k = 0; k < 4; k++) {
      final ang = t * 2.4 + k * math.pi / 2;
      final p = c + Offset(math.cos(ang) * (rx + w * 0.7), math.sin(ang) * (ry + w * 0.7));
      canvas.drawCircle(p, 2.6 * _unit, Paint()..color = Colors.white);
      canvas.drawCircle(p, 5.5 * _unit, Paint()..color = ChachaColors.yellow.withValues(alpha: 0.35));
    }
    }
    // L'étiquette du jour, sur le côté de l'arche.
    final label = r.label ??= TextPainter(
      text: TextSpan(
        text: r.text,
        style: TextStyle(color: Colors.white, fontSize: 14 * _unit, fontWeight: FontWeight.w900),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final tag = Rect.fromCenter(
      center: Offset(r.x, r.y + ry + w * 0.5 + 13 * _unit),
      width: label.width + 18 * _unit,
      height: label.height + 6 * _unit,
    );
    final pill = RRect.fromRectAndRadius(tag, Radius.circular(tag.height / 2));
    canvas.drawRRect(pill.shift(Offset(0, 2.5 * _unit)), Paint()..color = const Color(0xFF8A4E00));
    canvas.drawRRect(pill, Paint()..color = const Color(0xFFF5A800));
    canvas.drawRRect(
      pill,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8 * _unit
        ..color = Colors.white,
    );
    label.paint(canvas, Offset(tag.left + 9 * _unit, tag.top + 3 * _unit));
  }

  /// Rien à lire, aucun avion, aucune guerre en vue : une grande annonce peut passer seule.
  bool get _calmForCall =>
      _zone == null &&
      _finaleT < 0 &&
      _bT < 0 &&
      _indep != 1 &&
      _maintT < 0 &&
      phase == FlightPhase.cruising &&
      _quiet &&
      card.value == null &&
      banner.value == null &&
      radio.value == null &&
      planeCard.value == null &&
      cabin.value == null &&
      stormCall.value == null &&
      !_offerPending &&
      _jets.isEmpty &&
      !_pickups.any((p) => p.event != null);

  /// Un moment bonus attend son année et un ciel calme ; s'il n'en trouve pas, il laisse passer cette année-là.
  void _checkBonus() {
    while (_bonusNext < _bonusYears.length && year > _bonusYears[_bonusNext] + 2.5) {
      _bonusNext++;
    }
    if (_bonusNext >= _bonusYears.length || year < _bonusYears[_bonusNext] || !_calmForCall) return;
    // Pas de guerre qui commence pendant la course.
    if (_nextZone < warZones.length && warZones[_nextZone].from - year < 1.2) return;
    _startBonus();
  }

  void _startBonus() {
    final y = _bonusYears[_bonusNext].floor();
    _bonusKind = _bonusKinds[_bonusNext++];
    _bonusT = 0;
    _bonusStep = 0;
    _rings.clear();
    _calmUntil = math.max(_calmUntil, t + 18);
    switch (_bonusKind) {
      case 0:
        _call('$y · MOMENT BONUS', 'LES ARCHES', 'Passe dans les cercles · +50 chacun', color: 2);
        _rush = 1.25;
        _bonusRings();
      case 1:
        _call('$y · ZONE DE TURBULENCE', 'L\'OURAGAN', 'L\'avion file · tiens ta ligne', color: 1);
        _rush = 1.35;
        _turbUntil = t + 9;
        _turbPower = 0.7;
        _finaleRain = 0.7;
        onSwell?.call(1, 4);
        _starWave();
      default:
        _call('$y · MOMENT BONUS', 'ARCHES DANS L\'OURAGAN', 'Tiens ta ligne · passe dans les cercles', color: 1);
        _rush = 1.3;
        _turbUntil = t + 9;
        _turbPower = 0.45;
        _finaleRain = 0.6;
        _bonusRings();
    }
    _pushHud();
  }

  /// Six arches en vague devant l'avion, une toutes les 1,2 seconde, après l'annonce.
  void _bonusRings() {
    final speed = _scroll * _rush;
    for (var i = 0; i < 6; i++) {
      final at = 2.2 + i * 1.2;
      _rings.add(_Ring(planeX + speed * at, _h * (0.5 + 0.14 * math.sin(i * 1.3 + 0.4)), '${i + 1}/6', i % 3));
    }
  }

  void _updateBonus(double dt) {
    _bonusT += dt;
    if (_rings.isNotEmpty) _checkRings();
    switch (_bonusStep) {
      case 0 when _bonusKind == 1 && _bonusT >= 4.5:
        // L'ouragan : un mur d'orages, un seul passage, les étoiles montrent le trou.
        _stormWall();
        _bonusStep = 1;
      case 0 || 1 when _bonusKind == 1 ? _bonusT >= 10 : _rings.every((r) => r.done) && _bonusT >= 2:
        _rush = 1;
        _finaleRain = 0;
        _turbUntil = math.min(_turbUntil, t + 0.5);
        final n = _rings.where((r) => r.passed).length;
        final perfect = n == _rings.length;
        final bonus = _bonusKind == 1 ? 200 : (perfect ? 300 : n * 20);
        score += bonus;
        _call(
          _bonusKind == 1 ? 'LE CALME REVIENT' : '$n / ${_rings.length} ARCHES',
          _bonusKind == 1 ? 'BIEN TENU !' : (perfect ? 'PARFAIT !' : 'BIEN JOUÉ !'),
          bonus > 0 ? '+$bonus points' : 'La prochaine fois, toutes !',
          color: 3,
        );
        _burst(planeX, planeY, 24, const [ChachaColors.yellow, Colors.white, Color(0xFF7CF29A)], speed: 260, size: 3);
        onSound?.call('etoile');
        _bonusStep = 2;
        _pushHud();
      case 2 when t >= _callUntil:
        _bonusT = -1;
        _rings.clear();
    }
  }

  /// Début juin 2027 : « Indépendance Cha Cha » prend le relais et l'avion descend vers N'djili.
  void _beginHomecoming() {
    _rings.clear();
    _homeApproach = true;
    _airport = airports.first;
    _stopPurpose = 0;
    _gusty = false;
    touchTarget = null;
    onFinale?.call();
    _startApproach();
  }

  void _arriveHome() {
    year = _endYear;
    vy = 0;
    pitch = 0;
    // Plus aucun autre message (l'enfant de l'orage, un conseil) : seuls les trois de l'arrivée passent.
    _clearStage(all: true);
    talk.value = null;
    _setPhase(FlightPhase.finished);
    homecoming.value = true;
    if (!_offRecord) Checkpoint.clear();
    if (!_offRecord) saveFlight(_record(true));
    _confetti();
    _burst(
      planeX - planeLength * 0.1,
      planeY + planeLength * 0.08,
      14,
      const [Color(0xFFB8B8B8), Color(0xFFE0E0E0)],
      speed: 120,
      size: 5,
    );
    _talk(TalkMoment.arrival, force: true, seconds: 18, first: true);
  }

  /// Une fête : des confettis aux couleurs du drapeau, appelée par l'écran à chaque « Vive… ».
  void cheer() {
    _confetti();
  }

  /// Les gens de la cabine parlent : une conversation tirée au hasard pour ce moment.
  void _talk(TalkMoment m, {bool force = false, double? seconds, bool first = false}) {
    // Les passagers parlent sur la caméra, dans le calme ; les bulles restent pour l'arrivée à Kinshasa.
    const home = [
      TalkMoment.finaleStart,
      TalkMoment.finaleStorm,
      TalkMoment.finaleCalm,
      TalkMoment.approachHome,
      TalkMoment.arrival,
    ];
    if (!home.contains(m)) return;
    if (!force && (t < _nextTalk || _finaleT >= 0)) return;
    final options = cabinTalks[m];
    if (options == null || options.isEmpty) return;
    // Chaque conversation passe une fois avant de revenir : on n'entend pas deux fois la même.
    final bag = _talkBags[m] ??= [];
    if (bag.isEmpty) bag.addAll(List.generate(options.length, (i) => i)..shuffle(_rng));
    final lines = options[bag.removeLast()];
    // Chacun parle à son tour : une seule bulle à l'écran, on la lit, elle s'en va, puis la réponse vient.
    for (final l in lines) {
      final each = seconds != null ? seconds / lines.length : _lineTime(l);
      _cue(() => talk.value = CabinTalk([l]), each, hide: () => talk.value = null, first: first);
    }
    _nextTalk = t + 20;
  }

  // Gardé d'un vol à l'autre : après un crash, la reprise ne répète pas la conversation qu'on vient d'entendre.
  static final _talkBags = <TalkMoment, List<int>>{};

  /// La part du voyage qui reste jusqu'au 30 juin 2027, en pour cent.
  int get tripLeft => ((2027.5 - year) / (2027.5 - 1960.5) * 100).clamp(0, 100).ceil();

  /// Le temps de lire une réplique, en lingala puis en français : six secondes au moins, dix au plus.
  double _lineTime(TalkLine l) => (3 + '${l.lingala} ${l.french}'.split(' ').length / 3.0).clamp(6.0, 10.0);

  /// Un moment difficile : une louange douce réconforte, sans revenir trop souvent.
  void _comfort() {
    if (t < _nextComfort || _finaleT >= 0) return;
    _nextComfort = t + 50;
    _song('louange');
  }

  /// Le ciel n'est pas vide : un avion étranger qui salue, une volée d'oiseaux.
  void _spawnSkyLife() {
    if (_zone == null && t >= _nextTraffic && t >= _calmUntil - 10 && _quiet && !_eventSoon) {
      _nextTraffic = t + 45 + _rng.nextDouble() * 35;
      // Une autre compagnie que la dernière croisée : le ciel change au fil des années.
      final open = [
        for (final a in foreignAirlines)
          if (year >= a.from && year <= a.to && a.name != _lastForeign) a,
      ];
      final types = [
        for (final ty in aircraftTypes)
          // Un avion qui a sa propre peinture (Hewa Bora, LAC) ne vole pas pour une autre compagnie.
          if (ty.fliesIn(year) && ty.livery == null) ty,
      ];
      if (open.isNotEmpty && types.isNotEmpty) {
        final a = open[_rng.nextInt(open.length)];
        _lastForeign = a.name;
        // Loin dans le ciel, au-dessus ou au-dessous de nous, il vient en face.
        final high = planeY > _h * 0.45;
        _traffic.add(
          _Traffic(
            a,
            types[_rng.nextInt(types.length)],
            _w + 200 * _unit,
            _h * (high ? 0.24 + _rng.nextDouble() * 0.06 : 0.52 + _rng.nextDouble() * 0.06),
            a.destinations[_rng.nextInt(a.destinations.length)],
            0.5 + _rng.nextDouble() * 0.12,
          ),
        );
      }
    }
    if (t >= _nextBirds && year >= stormUntil) {
      _nextBirds = t + 22 + _rng.nextDouble() * 18 - 8 * _level;
      final y0 = (planeY + (_rng.nextDouble() - 0.5) * _h * 0.5).clamp(_h * 0.15, _h * 0.85);
      final n = 4 + _rng.nextInt(5);
      for (var i = 0; i < n; i++) {
        _birds.add(
          _Bird(_w + (40 + i * 26) * _unit, y0 + ((i % 3) - 1) * 16 * _unit + i * 3 * _unit, _rng.nextDouble() * 6),
        );
      }
    }
  }

  /// Le pilote de l'autre avion parle d'abord, sa bulle sur son avion ; notre commandant répond ensuite.
  void _banter(_Traffic tr) {
    tr.talked = true;
    if (!_quiet) return;
    final b = pilotBanter[_banterIndex++ % pilotBanter.length];
    _cue(
      () => talk.value = CabinTalk([
        TalkLine('${tr.airline.name} · vers ${tr.to}', b.theirLingala, b.theirs),
      ], at: () => Offset(tr.x, tr.y)),
      6,
      hide: () => talk.value = null,
    );
    _cue(
      () => talk.value = CabinTalk([TalkLine('Commandant', b.oursLingala, b.ours.replaceAll('{to}', tr.to))]),
      6.5,
      hide: () => talk.value = null,
    );
    _nextTalk = t + 20;
  }

  /// Un moment de vie avec un visage : il est annoncé, et son médaillon passe lentement au milieu.
  bool _faceEvent(HistoryEvent e) =>
      (e.kind == EventKind.life || e.kind == EventKind.glory) &&
      (e.intro != null || (e.photo != null && (archivePhotos[e.photo]?.isPortrait ?? false)));

  /// Une fiche d'histoire d'une date plus ancienne attend encore, se lit en ce moment, ou son médaillon vole encore
  /// vers l'avion (un visage passe lentement : celui d'après ne le double pas).
  bool _storyBefore(double y) =>
      (_onStage?.story ?? 1e9) < y ||
      _cues.any((c) => (c.story ?? 1e9) < y) ||
      card.value != null ||
      _pickups.any((p) => (p.event?.year ?? 1e9) < y);

  /// Lue avant un crash, et sa suite aussi : elle ne revient pas. Mais si la suite n'a pas été lue (la mort de Mzee
  /// lue, le serment de Joseph Kabila pas encore), elle repasse : l'histoire ne saute jamais une marche.
  bool _alreadyTold(HistoryEvent e) {
    if (!_seen.contains(e.title)) return false;
    return historyEvents.every((n) => n.year <= e.year || n.year > e.year + 0.3 || _seen.contains(n.title));
  }

  void _spawnHistory() {
    final secondsToPlane = (_w + 60 - planeX) / _scroll;
    final lead = secondsToPlane / _yearSeconds * _calendarBoost;
    while (_nextEvent < historyEvents.length && historyEvents[_nextEvent].year <= year + lead) {
      // Déjà rappelés au début du vol du 30 juin 1960.
      if (_indep == 2 &&
          const ['Bralima et Marsavco', 'La Banque commerciale du Congo'].contains(historyEvents[_nextEvent].title)) {
        _nextEvent++;
        continue;
      }
      // Le 30 juin 1960 d'abord : rien d'autre (ni la sécession du Katanga) tant que l'Indépendance n'est pas finie.
      // Puis quelques secondes de vol libre avant que la sécession du Katanga s'annonce.
      if ((_indep == 1 || _katangaWaiting) && historyEvents[_nextEvent].year > 1960.5) break;
      // Rien de nouveau tant que les passagers parlent.
      if (_camTalk != null) break;
      // Pendant la tempête ou un moment bonus, une fiche attend que la grande annonce soit passée.
      if (stormCall.value != null || _bonusT >= 0) break;
      // La fiche d'une crise dans la crise attend son annonce, après les premiers avions.
      final part = (_zone ?? (_nextZone < warZones.length ? warZones[_nextZone] : null))?.part;
      if (part != null && !_partSaid && _wavesCleared < part.from && historyEvents[_nextEvent].title == part.name) {
        break;
      }
      // Chaque fiche attend que celle d'avant soit passée : Joseph Kabila après la mort de Mzee, l'Angola après
      // la rupture de 1998. On lit, ça disparaît, la suivante vient.
      if (_storyBefore(historyEvents[_nextEvent].year)) break;
      // Un souvenir n'a rien qui vole vers l'avion : sa fiche s'ouvre à sa date, pas avant.
      if (historyEvents[_nextEvent].kind == EventKind.memory && historyEvents[_nextEvent].year > year + 0.02) break;
      final e = historyEvents[_nextEvent++];
      // Un médaillon déjà lu avant le crash ne revient pas ; une épreuve (volcan, guerre) se rejoue, sans sa fiche.
      if (_alreadyTold(e) && (e.kind == EventKind.life || e.kind == EventKind.glory)) continue;
      // La mort de Mzee arrête « Franc congolais » ; Indépendance Cha Cha prend la suite.
      if (e.year >= 2001 && _francOn) {
        _francOn = false;
        _francDone = true;
      }
      switch (e.kind) {
        case EventKind.life:
        case EventKind.glory:
          // Un visage (Mobutu, Abala…) passe au milieu de l'écran, lentement, et on l'annonce avant.
          final face = _faceEvent(e);
          final y = face ? _h * (0.46 + _rng.nextDouble() * 0.08) : _h * (0.18 + _rng.nextDouble() * 0.64);
          // Pas d'annonce avant : le médaillon passe, puis une seule fiche raconte tout, avec sa musique.
          _pickups.add(
            _Pickup(
              _PickupKind.medal,
              _w + 60,
              y,
              event: e,
              label: _label(e.medal ?? '${e.yearLabel}', 15 * _unit),
              slow: face,
            ),
          );
          if (e.balls) {
            // Six ballons en arc de cercle devant le médaillon, comme une passe vers le but.
            for (var i = 0; i < 6; i++) {
              _pickups.add(
                _Pickup(
                  _PickupKind.ball,
                  _w + (120 + i * 140) * _unit,
                  (_h * 0.5 + math.sin(i / 5 * math.pi) * _h * -0.22 + (i.isEven ? 1 : -1) * _h * 0.02).clamp(
                    _h * 0.15,
                    _h * 0.85,
                  ),
                ),
              );
            }
          }
        case EventKind.obstacle:
          // Les guerres se traversent en vagues d'avions de chasse, les autres épreuves en orages.
          if (!e.war) {
            stormUntil = math.max(stormUntil, e.year + lead + 0.9);
            _nextStorm = t + secondsToPlane * 0.2;
            _talk(e.volcano ? TalkMoment.volcano : TalkMoment.storm);
            _comfortOnStorm = true;
          }
          if (e.volcano) {
            _volcanoX = _w * 1.05;
            _volcanoUntil = t + 18;
            _nextBomb = t + 2.5;
            _queueBanner(
              FlightBanner(
                e.title,
                '${e.date} · MONTE en altitude : trop bas, l\'avion prend feu et explose',
                color: const Color(0xFFFFA24A),
              ),
            );
          }
          _showCard(e);
        case EventKind.memory:
          slowMo = 4.5;
          _showCard(e);
          // Le souvenir arrive avec un bidon : on garde de quoi continuer le voyage.
          if (_shortage == null) {
            _pickups.add(_Pickup(_PickupKind.fuel, _w + 160 * _unit, _h * (0.3 + _rng.nextDouble() * 0.4)));
          }
          // Un hommage garde sa chanson pour le moment où sa grande photo s'ouvre.
          if (e.song != null && !(e.tribute && !_duel)) _song(e.song!);
      }
    }
  }

  static const _maxSkyGap = 18.0;

  List<String> get _bubbleWords => year < 1974
      ? const ['Mutinerie', 'Pénurie', 'Rumeurs']
      : year < 1990
      ? const ['Zaïrianisation', 'Inflation', 'Article 15', 'Corruption']
      : year < 2001
      ? const ['Pillages', 'Hyperinflation', 'Exode', 'Pénurie']
      : const ['Délestage', 'Embouteillage', 'Inondation', 'Vie chère'];

  void _addBubble(double x, double y) {
    final words = _bubbleWords;
    final r = _unit * (50 + _rng.nextDouble() * 20);
    final label = TextPainter(
      text: TextSpan(
        text: words[_rng.nextInt(words.length)],
        style: TextStyle(color: Colors.white, fontSize: 13 * _unit, fontWeight: FontWeight.w900),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    _bubbles.add(_Bubble(x, y, r, label, _rng.nextDouble() * 6));
  }

  /// Une volée d'oiseaux : ils battent des ailes et barrent le ciel sur trois rangées.
  void _addFlock(double x, double y) {
    final n = 7 + _rng.nextInt(5);
    for (var i = 0; i < n; i++) {
      _birds.add(_Bird(x + (i * 30 + (i % 3) * 14) * _unit, y + ((i % 4) - 1.5) * 22 * _unit, _rng.nextDouble() * 6));
    }
  }

  /// Jamais plus de 30 secondes sans obstacle : si le ciel est vide trop longtemps, il se remplit.
  void _guardSky() {
    final ahead =
        _zone != null ||
        _jets.isNotEmpty ||
        year < stormUntil ||
        _bubbles.any((b) => b.x > planeX - b.r) ||
        _clouds.any((c) => c.storm && c.x > planeX - c.r) ||
        _birds.any((b) => b.x > planeX) ||
        _hazards.any((h) => h.x > planeX - 40 * _unit) ||
        t < _turbUntil ||
        t < _riverUntil ||
        _volcanoDanger;
    if (ahead || _skyAt < 0) _skyAt = t;
    if (t - _skyAt < _maxSkyGap - 4 * _level || _straightT >= 0 || _finaleT >= 0) return;
    _skyAt = t;
    final n = 1 + (_level * 2.5 * _rng.nextDouble()).ceil();
    for (var i = 0; i < n; i++) {
      final y = (planeY + (_rng.nextDouble() - 0.5) * _h * 0.7).clamp(_h * 0.18, _h * 0.82);
      final x = _w + (120 + i * 170) * _unit;
      final roll = _rng.nextDouble();
      if (roll < 0.3) {
        _addFlock(x, y);
      } else if (roll < 0.65) {
        _addBubble(x, y);
      } else {
        _clouds.add(_Cloud(x, y, _unit * (34 + _rng.nextDouble() * 18), 1, storm: true));
      }
    }
  }

  void _spawnAmbient() {
    final d = _level;
    _guardSky();
    _spawnHazards();
    if (year < stormUntil && t >= _nextStorm && _straightT < 0) {
      if (_comfortOnStorm) {
        // La louange vient avec le premier nuage d'orage, quand l'obstacle est là.
        _comfortOnStorm = false;
        _comfort();
      }
      // Les orages se resserrent au fil des années, et viennent parfois à deux.
      _nextStorm = t + (1.0 - 0.45 * d) + _rng.nextDouble() * (0.8 - 0.3 * d);
      for (var i = 0; i < (_rng.nextDouble() < d * 0.8 ? 2 : 1); i++) {
        final y = (planeY + (_rng.nextDouble() - 0.5) * _h * 0.7).clamp(_h * 0.15, _h * 0.85);
        _clouds.add(
          _Cloud(_w + (120 + i * 160) * _unit, y, _unit * (34 + _rng.nextDouble() * 20 + d * 10), 1, storm: true),
        );
      }
    }
    // Hors des grands moments, un orage isolé surgit de temps en temps, de plus en plus souvent.
    if (year >= 1963 && _zone == null && t >= _nextSquall && t >= _calmUntil && year >= stormUntil) {
      _nextSquall = t + 22 - 13 * d + _rng.nextDouble() * 8;
      final n = 1 + (d * 3 * _rng.nextDouble()).floor();
      for (var i = 0; i < n; i++) {
        final y = (planeY + (_rng.nextDouble() - 0.5) * _h * 0.5).clamp(_h * 0.15, _h * 0.85);
        _clouds.add(_Cloud(_w + (120 + i * 140) * _unit, y, _unit * (30 + _rng.nextDouble() * 18), 1, storm: true));
      }
      if (n > 1) _talk(TalkMoment.storm);
      // Plusieurs orages d'un coup : la grande annonce, vite, si rien d'autre n'est à lire.
      if (n > 1 && t >= _nextStormCall && _calmForCall) {
        _nextStormCall = t + 150;
        _call('ATTENTION', 'ORAGE EN VUE', 'Esquive les nuages noirs', color: 1);
      }
    }
    if (t >= _nextStar) {
      _nextStar = t + 1.3 + _rng.nextDouble();
      _pickups.add(_Pickup(_PickupKind.star, _w + 40, _h * (0.15 + _rng.nextDouble() * 0.7)));
    }
    final short = _shortage;
    if (short != null && _shortageSaid < _shortages.indexOf(short) + 1) {
      _shortageSaid = _shortages.indexOf(short) + 1;
      // C'est le pays qui manque de carburant, pas ton avion : on le dit, avec ce qu'il te reste.
      _cue(
        () => banner.value = FlightBanner(
          'Pénurie dans le pays · ${short.$3} (${short.$1.floor()})',
          '${short.$4} : pas de bidon en vol un moment · ton avion : ${fuel.round()} %'
              '${reserve >= 1 ? ' + ${reserve.round()} % de réserve' : ''}',
          color: const Color(0xFFFFB04A),
        ),
        8,
        hide: () => banner.value = null,
        first: true,
      );
    }
    // Pas de banderole dans le ciel pendant la dernière ligne droite : seuls les panneaux de l'aéroport restent.
    if (t >= _nextTow && _finaleT < 0 && card.value == null && turningPoint.value == null) {
      _nextTow = t + 60;
      _tow = Ads.next('ciel', year);
      _towAt = t;
    }
    if (t >= _nextFuel && short == null) {
      _nextFuel = t + 7 + _rng.nextDouble() * 4;
      // Tant que le bidon n'est pas attrapé, le suivant porte encore une marque ; après une prise, 50 s de pause.
      final ad = t >= _nextSponsor ? Ads.next('kerosene', year) : null;
      _pickups.add(_Pickup(_PickupKind.fuel, _w + 40, _h * (0.2 + _rng.nextDouble() * 0.6), ad: ad));
    }
    final decor = _clouds.where((c) => !c.storm).length;
    if (decor < 10 && _rng.nextDouble() < 0.04) {
      _clouds.add(
        _Cloud(
          _w + 80,
          _h * (0.06 + _rng.nextDouble() * 0.85),
          _unit * (16 + _rng.nextDouble() * 30),
          0.2 + _rng.nextDouble() * 0.9,
        ),
      );
    }
  }

  // ------------------------------------------------------------- escales

  void _say(
    String speaker,
    String lingala,
    String french, {
    String? offer,
    String? fuelPrice,
    double seconds = 5.5,
    bool first = false,
    bool Function()? still,
    bool Function()? done,
  }) {
    // En guerre, seule la tour parle : le kérosène, l'état de l'avion.
    if (_zone != null && !speaker.startsWith('Tour')) return;
    void show() => radio.value = RadioCall(speaker, lingala, french, offer: offer, fuelPrice: fuelPrice);
    void hide() {
      radio.value = null;
      if (offer != null && _offerPending) {
        // Sans réponse, on continue et la tour rappellera.
        _offerPending = false;
        _nextOffer = t + 12;
      }
    }

    // À l'approche et au sol, la tour guide en direct : son message passe tout de suite.
    if (phase != FlightPhase.cruising && phase != FlightPhase.climbing) {
      return _cueNow(show, seconds, hide: hide, done: done);
    }
    _cue(show, seconds, hide: hide, done: offer == null ? null : () => !_offerPending, first: first, still: still);
  }

  /// Plus assez d'argent ni de points pour le kérosène en vol : la tour fait descendre l'avion.
  /// Au sol, le plein est fait à crédit ; la dette se rembourse avec l'argent gagné ensuite.
  void _mustLand() {
    if (_zone != null || !canLand || _offerPending) return;
    _airport = _nearestAirport();
    _stopPurpose = 0;
    _gusty = false;
    _offerPending = true;
    final city = _airport!.cityAt(year);
    _cue(
      () => radio.value = RadioCall(
        'Tour de $city',
        Lingala.kitaMalembe,
        'Tu n\'as plus assez d\'argent pour le kérosène (${_cash(math.max(0, money))} ${currencyAt(year)}). '
            'Tu dois descendre à $city : le plein te sera fait à crédit.',
      ),
      6,
      hide: () {
        radio.value = null;
        if (_offerPending && phase == FlightPhase.cruising && canLand) {
          _startApproach();
          _queueBanner(FlightBanner('Descente obligatoire', '${_airport!.titleAt(year)} · plein à crédit'));
        } else {
          _offerPending = false;
        }
      },
      first: true,
    );
  }

  /// En dette, l'argent gagné rembourse d'abord ce qui est dû ; on le voit une fois, quand c'est fini.
  bool _inDebt = false;
  void _watchDebt() {
    if (money < 0) {
      _inDebt = true;
    } else if (_inDebt) {
      _inDebt = false;
      _queueBanner(
        const FlightBanner('Dette remboursée', 'L\'argent gagné reste maintenant à toi', color: _peaceGreen),
      );
    }
  }

  /// Le prix du plein en vol, dans la monnaie du moment.
  int get fuelBill => ((100 - fuel).clamp(0, 100) * fuelPrice).round();

  /// Au sol, réservoir sous la moitié, et ni l'argent ni les points ne paient assez de kérosène pour décoller :
  /// le voyage s'arrête là, il faut recommencer en 1960.
  bool get stranded =>
      phase == FlightPhase.ready &&
      _truckT < 0 &&
      fuel < 50 &&
      math.max(0, money) + score < fuelPrice * (50 - fuel).clamp(5, 100);

  Airport _nearestAirport() {
    final open = [
      for (final a in airports)
        if (a.openAt(year)) a,
    ];
    return open[_airportIndex++ % open.length];
  }

  /// Kérosène en alerte : la tour propose d'acheter le plein en vol, ou d'atterrir.
  void _fuelAlert() {
    _nextFuelAlert = t + 30;
    if (_offerPending || phase != FlightPhase.cruising || _finaleT >= 0 || _lastLeg) return;
    // Pas de quoi payer même un peu de kérosène en vol : il faut descendre, l'aéroport fait crédit.
    if (money + score < fuelPrice * 10) return _mustLand();
    _airport = _nearestAirport();
    _stopPurpose = 0;
    _gusty = false;
    _offerPending = true;
    _offerAt = t;
    _clearStage();
    _say(
      'Tour de contrôle',
      Lingala.mafuta,
      'Kérosène : ${fuel.clamp(0, 100).round()} %. Achète le plein, ou pose-toi à ${_airport!.cityAt(year)}.',
      offer: _airport!.cityAt(year),
      fuelPrice: '${_cash(fuelBill)} ${currencyAt(year)}',
      seconds: 20,
      still: () => fuel < 30,
    );
    HapticFeedback.heavyImpact();
  }

  /// Acheter le plein : avec l'argent d'abord, puis en convertissant des points.
  /// Ajoute du kérosène ; au-delà du plein, il part en réserve.
  /// Le 30 juin 1960 : la fête d'abord, puis Lumumba et Kasa-Vubu passent devant l'avion.
  /// Les années et les zones attendent que les deux médaillons soient passés.
  void _startIndependence() {
    _indep = 1;
    _indepT = t;
    // La fête du 30 juin remplace le médaillon de l'Indépendance : « Indépendance Cha Cha » joue doucement
    // dès le décollage, et se tait quand la sécession du Katanga approche.
    _pickups.removeWhere((p) => p.event != null && p.event!.year <= 1960.5);
    while (_nextEvent < historyEvents.length && historyEvents[_nextEvent].year <= 1960.5) {
      _nextEvent++;
    }
    _song('chacha', level: 0.35, loop: true);
    // Le roulage a pu faire passer quelques jours : on revient au 30 juin, avant la sécession.
    year = math.min(year, 1960.51);
    _indepStep = 0;
    _indepAt = t;
  }

  /// Une fois en l'air : l'indépendance et ses deux pères, une seule fois. Ensuite, seulement leurs visages.
  void _independencePause() => _pause(
    const StagePause(
      '30 JUIN 1960',
      'Le Congo prend son indépendance',
      'Le Congo belge devient la République du Congo : Kasa-Vubu président, Lumumba Premier ministre. '
          'La monnaie : le franc congolais, héritier du franc du Congo belge. '
          'Il y avait déjà la Banque commerciale du Congo, Marsavco et Bralima.',
      people: independenceFaces,
    ),
  );

  void _independenceFaces() {
    _cue(
      () {
        final partner = Ads.next('independance', year);
        if (partner != null) _showSponsor(partner, 'Ce moment t\'est offert par', 0.2);
        for (var i = 0; i < independenceFaces.length; i++) {
          final e = independenceFaces[i];
          _pickups.add(
            _Pickup(
              _PickupKind.medal,
              // Ensemble, mais chacun sa place : l'un en haut, l'autre en bas.
              _w + 60,
              _h * (i.isEven ? 0.3 : 0.62),
              event: e,
              label: _label(e.medal!, 15 * _unit),
              slow: true,
            ),
          );
        }
        _indepShown = t;
      },
      6,
      // On attend que Lumumba et Kasa-Vubu aient quitté l'écran.
      hold: true,
      done: () => t > _indepShown + 6 && !_pickups.any((p) => independenceFaces.contains(p.event)),
      first: true,
    );
  }

  /// Le ciel est libre : la tour rappelle qu'on peut maintenir TURBO pour avancer plus vite.
  void _freeSky() => _queueBanner(
    const FlightBanner(
      'Tu es dans une zone libre',
      'Pas de guerre devant · maintiens TURBO pour accélérer et avancer plus vite',
      color: _peaceGreen,
    ),
  );

  void _updateIndependence() {
    final since = t - _indepAt;
    switch (_indepStep) {
      // Dix secondes de vol après le décollage : l'étape de l'indépendance, puis les deux visages.
      case 0 when since >= 8 && (_quiet || since >= 30):
        _independencePause();
        _independenceFaces();
        _indepStep = 2;
      // Les deux médaillons sont passés : les ceintures.
      case 2 when t > _indepShown + 6 && !_pickups.any((p) => independenceFaces.contains(p.event)) && _onStage == null:
        _indepStep = 4;
        _indepAt = t;
      case 4 when since >= 10 && _onStage == null:
        if (passengers > 0) _askBelts('Avant la guerre, la sécurité s\'en charge : rien à toucher', first: true);
        _indepStep = 5;
        _indepAt = t;
      // Les ceintures attachées : un mur de nuages pour apprendre à esquiver, et la guerre arrive.
      // Encore un peu de vol libre : on n'enchaîne pas les ceintures et la guerre.
      case 5 when since >= 12 && cabin.value == null && _onStage == null && !_cues.any((c) => c.hold):
        _stormWall();
        _indep = 2;
        _airT = 0;
        _indepDone = t;
    }
    // Un message a tout retardé trop longtemps : l'histoire reprend quand même.
    if (_indep == 1 && t > _indepT + 300) {
      _indep = 2;
      _indepDone = t;
    }
  }

  void _addFuel(double amount) {
    final room = 100 - fuel;
    if (amount <= room) {
      fuel += amount;
      return;
    }
    fuel = 100;
    final before = reserve;
    // La réserve se remplit moins vite que le réservoir, et ne dépasse pas 60 %.
    reserve = math.min(60, reserve + (amount - room) * 0.5);
    if (reserve > before) {
      _float(
        'Plein · +${(reserve - before).round()} % en RÉSERVE',
        planeX,
        planeY - planeLength * 0.25,
        ChachaColors.yellow,
      );
    } else if (reserve >= 60) {
      _float('Plein · réserve pleine', planeX, planeY - planeLength * 0.25, Colors.white);
    }
    if (reserve > before && !_reserveSaid) {
      _reserveSaid = true;
      _queueBanner(
        FlightBanner(
          'Réservoir plein',
          'Le reste part en réserve : ${reserve.round()} % · touche RÉSERVE quand il manquera',
          color: _peaceGreen,
        ),
      );
    }
  }

  /// Ce qui a fait tomber l'avion, et le temps de vol : le panneau du crash les affiche.
  String get failWhy => _failWhy;

  /// Ce qu'on dit au pilote sur le panneau du crash, en lingala : chaque crash a sa pique, jamais deux fois de suite la même.
  String? get crashTaunt => _failWhy == 'Panne sèche'
      ? null
      : _failWhy.startsWith('Passager')
      ? Lingala.okweyisi
      : Lingala.crashes[_crashes % Lingala.crashes.length];

  /// Le nombre de crashs depuis l'ouverture du jeu (toutes parties confondues), pour changer de pique.
  static int _crashes = math.Random().nextInt(Lingala.crashes.length);

  /// L'argent gagné (ou perdu) pendant ce vol, depuis le décollage ou la reprise.
  int get moneyEarned => money - (startMoney ?? 3000);

  /// Ce vol pour le carnet : où il s'est arrêté, ce qu'il a rapporté, combien de temps.
  FlightRecord _record(bool won) => FlightRecord(
    DateTime.now(),
    score,
    medals,
    money,
    currencyAt(year),
    won,
    year,
    earned: moneyEarned,
    seconds: _flightT,
    why: won ? '' : _failWhy,
  );
  double get flightSeconds => _flightT;

  bool get canUseReserve => reserve >= 1 && fuel < 90 && phase == FlightPhase.cruising;

  /// Verse la réserve dans le réservoir.
  void useReserve({bool auto = false}) {
    if (reserve < 1 || fuel >= 99) return;
    final put = math.min(reserve, 100 - fuel);
    reserve -= put;
    fuel += put;
    if (fuel >= 25) _lowFuelSaid = false;
    onSound?.call('kerosene');
    _queueBanner(
      FlightBanner(
        auto ? 'Ta réserve est utilisée' : 'Réserve versée',
        'Réservoir à ${fuel.round()} % · il reste ${reserve.round()} % en réserve',
        color: _peaceGreen,
      ),
      first: true,
    );
    _pushHud();
  }

  void buyFuel() {
    final price = fuelBill;
    if (price <= 0 || _truckT >= 0) return;
    final cur = currencyAt(year);
    var pay = price;
    if (money < price) {
      final missing = price - money;
      final converted = math.min(missing, score);
      if (converted > 0) {
        score -= converted;
        money += converted;
        _queueBanner(
          FlightBanner(
            'Points convertis',
            '${_fmt(converted)} points → ${_cash(converted)} $cur',
            color: ChachaColors.yellow,
          ),
        );
      }
      // Pas assez pour tout le plein : on achète ce qu'on peut payer.
      pay = math.min(price, money);
      if (pay < fuelPrice * 5) {
        if (phase == FlightPhase.cruising) _mustLand();
        return;
      }
    }
    money -= pay;
    _keepMoney();
    _float('−${_cash(pay)} ${currencyAt(year)}', _w * 0.5, _h * 0.42, const Color(0xFFFF8A8A));
    if (phase == FlightPhase.ready) {
      // Au sol, le kérosène arrive par le camion-citerne : le réservoir se remplit sous les yeux.
      if (_truckT >= 0) return;
      _fuelFrom = fuel;
      _fuelTo = math.min(100, fuel + pay / fuelPrice);
      _truckT = 0;
      _pushHud();
      return;
    }
    fuel = math.min(100, fuel + pay / fuelPrice);
    _offerPending = false;
    _lowFuelSaid = _halfFuelSaid = false;
    onSound?.call('kerosene');
    _queueBanner(
      FlightBanner('Kérosène acheté', 'Réservoir à ${fuel.round()} % · −${_cash(pay)} $cur', color: _peaceGreen),
    );
    _pushHud();
  }

  void _updateTruck(double dt) {
    if (_truckT < 0) return;
    _truckT += dt;
    final f0 = _truckIn + _truckPlug;
    if (_truckT >= f0) fuel = _fuelFrom + (_fuelTo - _fuelFrom) * ((_truckT - f0) / _truckFill).clamp(0.0, 1.0);
    if (_truckT >= f0 + _truckFill && fuel != _fuelTo) fuel = _fuelTo;
    if (_truckT >= f0 + _truckFill + _truckOut) {
      _truckT = -1;
      fuel = _fuelTo;
      _lowFuelSaid = _halfFuelSaid = false;
      onSound?.call('kerosene');
      _queueBanner(
        FlightBanner(
          fuel >= 50 ? 'Prêt à décoller' : 'Plein partiel',
          'Réservoir à ${fuel.round()} % · maintiens TURBO',
          color: _peaceGreen,
        ),
        first: true,
      );
      _pushHud();
    }
  }

  /// Le camion-citerne, rouge et blanc, avec son tuyau branché sous l'aile pendant le plein.
  /// La file des passagers, bagages à la main ou au dos, de l'enregistrement jusqu'à la porte.
  void _drawBoarding(Canvas canvas) {
    if (_boardK < 0 || _boardK >= 1 || (phase != FlightPhase.ready && phase != FlightPhase.ground)) return;
    final en3D = _d3 != null;
    final length = planeLength, u = length * 0.105;
    final door = Offset(planeX + length * 0.3, planeY + type.bodyHeight * length / 100 * 0.12);
    final base = groundY + u * 0.3;
    final foot = Offset(door.dx + (base - door.dy) * 1.05, base);
    final stair = (foot - door).distance;
    final people = math.min(7, math.max(3, _boardCount));
    // Assez d'espace entre deux passagers : sur l'escalier, chacun a sa marche, l'un après l'autre.
    final gap = u * 1.12, queue = (people - 1) * gap;
    final leaving = phase == FlightPhase.ground && _stopPurpose == 2;

    if (!en3D) {
    // Un point de l'avion (0 à 100 de la queue au nez, en hauteur depuis l'axe du fuselage) sur l'écran.
    Offset local(double x, double y) => Offset(planeX - length / 2 + x * length / 100, planeY + y * length / 100);
    final hh = type.bodyHeight / 2;
    // La soute arrière ouverte et son tapis : les valises du chariot montent dans l'avion (ou en descendent).
    _drawHold(canvas, local, hh, base, u, leaving);
    // Le tracteur à bagages arrive avec son chariot, puis s'arrête sous la soute.
    final arrive = leaving ? 0.0 : 1 - Curves.easeOutCubic.transform((_boardK / 0.14).clamp(0.0, 1.0));
    final cartAt = Offset(local(47, 0).dx - arrive * _w * 0.9, base);
    _drawBaggageCart(canvas, cartAt, u, leaving, handler: arrive > 0.05 ? null : Offset(local(35.5, 0).dx, base));
    _drawBaggageTug(canvas, cartAt.translate(u * 0.9 + u * 0.36, 0), u, moving: arrive > 0.01);
    _drawAirstair(canvas, door, foot, base, u);

    // Les potelets et leur cordon, derrière la file
    final post = Paint()
      ..color = const Color(0xFFC9A227)
      ..strokeWidth = u * 0.05
      ..strokeCap = StrokeCap.round;
    final rope = Paint()
      ..color = const Color(0xFFB3202A)
      ..strokeWidth = u * 0.035
      ..style = PaintingStyle.stroke;
    final posts = [for (var x = foot.dx + u * 0.9; x <= foot.dx + queue + u * 0.3; x += u * 1.3) x];
    for (var i = 0; i < posts.length; i++) {
      final top = Offset(posts[i], base - u * 0.52);
      canvas.drawLine(Offset(posts[i], base), top, post);
      canvas.drawCircle(top, u * 0.045, Paint()..color = const Color(0xFFE2BC3A));
      if (i > 0) {
        final from = Offset(posts[i - 1], base - u * 0.5);
        canvas.drawPath(
          Path()
            ..moveTo(from.dx, from.dy)
            ..quadraticBezierTo((from.dx + top.dx) / 2, from.dy + u * 0.16, top.dx, top.dy),
          rope,
        );
      }
    }

    // Le comptoir d'enregistrement et son agent, au bout de la file
    _drawCheckIn(canvas, Rect.fromLTWH(foot.dx + queue + u * 0.85, base - u * 0.62, u * 1.45, u * 0.62), base, u);

    // L'agent de piste, au pied de la passerelle, fait signe d'avancer
    _drawTraveller(canvas, Offset(door.dx - u * 0.5, base + u * 0.12), u, 2, true, crew: 1);

    // Les passagers avancent ensemble ; au débarquement, la file se déroule à l'envers.
    final k = leaving ? 1 - _boardK : _boardK;
    final travel = stair + queue;
    for (var i = people - 1; i >= 0; i--) {
      final d = stair + i * gap - travel * k;
      if (d <= 0) continue;
      // Sur l'escalier, on monte marche par marche : un pas, une marche, un léger temps.
      Offset at;
      if (d < stair) {
        const n = 10;
        final f = d / stair * n, step = f.floor();
        final e = Curves.easeInOut.transform(((f - step - 0.3) / 0.7).clamp(0.0, 1.0));
        at = Offset.lerp(door, foot, (step + e) / n)!;
      } else {
        at = Offset(foot.dx + d - stair, base);
      }
      // À la porte, le passager disparaît dans l'avion.
      final fade = (d / (u * 0.45)).clamp(0.0, 1.0);
      if (fade < 1) {
        canvas.saveLayer(
          Rect.fromCenter(center: at.translate(0, -u * 0.7), width: u * 2.4, height: u * 2.4),
          Paint()..color = Color.fromRGBO(255, 255, 255, fade),
        );
      }
      _drawTraveller(canvas, at, u, i + crowd * 5, leaving, shadow: d >= stair);
      if (fade < 1) canvas.restore();
    }
    }

    final done = (_boardCount * _boardK).round();
    final title = _label('${leaving ? 'Débarquement' : 'Embarquement'} · $done / $_boardCount passagers', u * 0.26);
    final at = en3D ? Offset(planeX + length * 0.56, base - length * 0.235) : Offset(foot.dx + u * 0.2, base - u * 2.2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(at.dx - u * 0.18, at.dy - u * 0.08, title.width + u * 0.36, title.height + u * 0.16),
        Radius.circular(u * 0.2),
      ),
      Paint()..color = const Color(0xF2FFFFFF),
    );
    title.paint(canvas, at);
  }

  /// La passerelle mobile : un escalier sur roues, avec ses marches et sa rampe.
  void _drawAirstair(Canvas canvas, Offset door, Offset foot, double base, double u) {
    final under = Offset(door.dx + u * 0.12, base - u * 0.16);
    canvas.drawPath(
      Path()
        ..moveTo(door.dx - u * 0.22, door.dy)
        ..lineTo(door.dx, door.dy)
        ..lineTo(foot.dx, foot.dy - u * 0.16)
        ..lineTo(under.dx, under.dy)
        ..lineTo(door.dx - u * 0.22, door.dy + u * 0.14)
        ..close(),
      Paint()..color = const Color(0xFFE9EEF5),
    );
    // La bande aux couleurs de la compagnie, le long du flanc
    canvas.drawLine(
      Offset.lerp(door, foot, 0.08)!.translate(0, u * 0.26),
      Offset.lerp(door, foot, 0.8)!.translate(0, u * 0.08),
      Paint()
        ..color = const Color(0xFF1D5FB8)
        ..strokeWidth = u * 0.09
        ..strokeCap = StrokeCap.round,
    );
    // Les marches
    const steps = 10;
    final tread = Path()..moveTo(door.dx, door.dy);
    for (var i = 1; i <= steps; i++) {
      final p = Offset.lerp(door, foot.translate(0, -u * 0.16), i / steps)!;
      final q = Offset.lerp(door, foot.translate(0, -u * 0.16), (i - 1) / steps)!;
      tread
        ..lineTo(p.dx, q.dy)
        ..lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      tread,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = u * 0.045
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFF6F7B8B),
    );
    // Le châssis et les roues
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(under.dx - u * 0.1, base - u * 0.2, foot.dx, base - u * 0.09),
        Radius.circular(u * 0.04),
      ),
      Paint()..color = const Color(0xFF4A5261),
    );
    for (final x in [under.dx + u * 0.2, foot.dx - u * 0.3]) {
      canvas.drawCircle(Offset(x, base - u * 0.06), u * 0.11, Paint()..color = const Color(0xFF16181D));
      canvas.drawCircle(Offset(x, base - u * 0.06), u * 0.045, Paint()..color = const Color(0xFFB8C0CC));
    }
    // La rampe et ses montants
    final rail = Paint()
      ..color = const Color(0xFFDDE3EA)
      ..strokeWidth = u * 0.055
      ..strokeCap = StrokeCap.round;
    final thin = Paint()
      ..color = const Color(0xFFB8C0CC)
      ..strokeWidth = u * 0.03;
    final top = door.translate(-u * 0.2, -u * 0.6), low = foot.translate(0, -u * 0.72);
    for (var i = 0; i <= 5; i++) {
      final p = Offset.lerp(door, foot.translate(0, -u * 0.16), i / 5)!;
      canvas.drawLine(p, Offset.lerp(door.translate(0, -u * 0.6), low, i / 5)!, thin);
    }
    canvas.drawLine(top, door.translate(0, -u * 0.6), rail);
    canvas.drawLine(door.translate(0, -u * 0.6), low, rail);
    canvas.drawLine(low, foot.translate(0, -u * 0.16), rail);
  }

  /// Le tracteur à bagages, jaune comme ceux des aéroports : capot, cabine ouverte sous son toit,
  /// le chauffeur en gilet orange, le gyrophare qui tourne. [hitch] est son crochet d'attelage, à l'arrière.
  void _drawBaggageTug(Canvas c, Offset hitch, double u, {required bool moving}) {
    final x0 = hitch.dx, base = hitch.dy;
    final len = u * 1.25, top = base - u * 0.42;
    c.drawOval(
      Rect.fromCenter(center: Offset(x0 + len / 2, base + u * 0.02), width: len * 1.15, height: u * 0.12),
      Paint()..color = const Color(0x33000000),
    );
    // Le châssis bas et le capot moteur à l'avant
    final body = Path()
      ..moveTo(x0, base - u * 0.1)
      ..lineTo(x0, top + u * 0.06)
      ..lineTo(x0 + len * 0.55, top + u * 0.06)
      ..lineTo(x0 + len * 0.6, top - u * 0.02)
      ..lineTo(x0 + len * 0.93, top + u * 0.02)
      ..quadraticBezierTo(x0 + len, top + u * 0.05, x0 + len, top + u * 0.14)
      ..lineTo(x0 + len, base - u * 0.1)
      ..close();
    final bodyRect = Rect.fromLTRB(x0, top - u * 0.02, x0 + len, base - u * 0.1);
    c.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFD84A), Color(0xFFF2B705), Color(0xFFB98500)],
        ).createShader(bodyRect),
    );
    // La bande noire et jaune du pare-chocs, la calandre, le phare
    c.drawRect(Rect.fromLTRB(x0, base - u * 0.17, x0 + len, base - u * 0.1), Paint()..color = const Color(0xFF23262C));
    for (var i = 0; i < 6; i++) {
      final bx = x0 + len * (0.08 + i * 0.16);
      c.drawLine(Offset(bx, base - u * 0.11), Offset(bx + u * 0.05, base - u * 0.16), Paint()
        ..color = const Color(0xFFFFD84A)
        ..strokeWidth = u * 0.025);
    }
    for (var i = 0; i < 3; i++) {
      c.drawLine(
        Offset(x0 + len * 0.97, top + u * (0.16 + i * 0.05)),
        Offset(x0 + len * 0.88, top + u * (0.16 + i * 0.05)),
        Paint()
          ..color = const Color(0x66000000)
          ..strokeWidth = u * 0.018,
      );
    }
    c.drawCircle(Offset(x0 + len * 0.985, top + u * 0.09), u * 0.035, Paint()..color = const Color(0xFFFFF6C8));
    // La cabine ouverte : deux montants et le toit
    final post = Paint()
      ..color = const Color(0xFF3A3F49)
      ..strokeWidth = u * 0.035
      ..strokeCap = StrokeCap.round;
    final roofY = top - u * 0.55;
    c.drawLine(Offset(x0 + len * 0.06, top + u * 0.06), Offset(x0 + len * 0.06, roofY), post);
    c.drawLine(Offset(x0 + len * 0.5, top + u * 0.02), Offset(x0 + len * 0.44, roofY), post);
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTRB(x0 - u * 0.03, roofY - u * 0.06, x0 + len * 0.52, roofY + u * 0.01), Radius.circular(u * 0.02)),
      Paint()..color = const Color(0xFFF2B705),
    );
    // Le gyrophare orange qui tourne
    final blink = (t * 2.2) % 1 < 0.5;
    final beacon = Offset(x0 + len * 0.24, roofY - u * 0.1);
    if (blink) c.drawCircle(beacon, u * 0.16, Paint()..color = const Color(0x55FF9A1F));
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: beacon, width: u * 0.09, height: u * 0.08), Radius.circular(u * 0.03)),
      Paint()..color = blink ? const Color(0xFFFFB347) : const Color(0xFFD9741A),
    );
    // Le volant et le chauffeur assis, gilet orange, casque antibruit
    final seat = Offset(x0 + len * 0.2, top + u * 0.02);
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(seat.dx - u * 0.12, seat.dy - u * 0.04, u * 0.22, u * 0.06), Radius.circular(u * 0.02)),
      Paint()..color = const Color(0xFF23262C),
    );
    c.drawLine(seat.translate(-u * 0.1, -u * 0.02), seat.translate(-u * 0.1, -u * 0.26), Paint()
      ..color = const Color(0xFF23262C)
      ..strokeWidth = u * 0.05
      ..strokeCap = StrokeCap.round);
    final chest = seat.translate(0, -u * 0.04);
    c.drawPath(
      Path()
        ..moveTo(chest.dx - u * 0.07, chest.dy)
        ..lineTo(chest.dx - u * 0.06, chest.dy - u * 0.24)
        ..quadraticBezierTo(chest.dx, chest.dy - u * 0.28, chest.dx + u * 0.06, chest.dy - u * 0.24)
        ..lineTo(chest.dx + u * 0.08, chest.dy)
        ..close(),
      Paint()..color = const Color(0xFFFF7A1A),
    );
    c.drawLine(chest.translate(-u * 0.06, -u * 0.12), chest.translate(u * 0.07, -u * 0.12), Paint()
      ..color = const Color(0xFFF4F1C9)
      ..strokeWidth = u * 0.02);
    c.drawLine(chest.translate(u * 0.03, -u * 0.2), Offset(x0 + len * 0.44, top - u * 0.08), Paint()
      ..color = const Color(0xFF5B3B28)
      ..strokeWidth = u * 0.035
      ..strokeCap = StrokeCap.round);
    c.drawLine(Offset(x0 + len * 0.42, top + u * 0.02), Offset(x0 + len * 0.46, top - u * 0.12), Paint()
      ..color = const Color(0xFF23262C)
      ..strokeWidth = u * 0.025);
    final head = chest.translate(u * 0.01, -u * 0.34);
    c.drawCircle(head, u * 0.075, Paint()..color = const Color(0xFF5B3B28));
    c.drawArc(Rect.fromCenter(center: head, width: u * 0.17, height: u * 0.17), math.pi * 1.05, math.pi * 0.9, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = u * 0.025
      ..color = const Color(0xFF23262C));
    c.drawCircle(head.translate(-u * 0.02, u * 0.01), u * 0.035, Paint()..color = const Color(0xFF23262C));
    // Les roues : elles tournent quand le tracteur roule
    for (final wx in [x0 + len * 0.2, x0 + len * 0.8]) {
      final wc = Offset(wx, base - u * 0.1);
      c.drawCircle(wc, u * 0.14, Paint()..color = const Color(0xFF16181D));
      c.drawCircle(wc, u * 0.06, Paint()..color = const Color(0xFFB8C0CC));
      final a = moving ? t * 9 : 0.0;
      c.drawLine(wc + Offset(math.cos(a), math.sin(a)) * u * 0.05, wc - Offset(math.cos(a), math.sin(a)) * u * 0.05, Paint()
        ..color = const Color(0xFF5A606B)
        ..strokeWidth = u * 0.02);
    }
  }

  /// Le chariot à bagages sous la soute : les valises montent à l'embarquement, descendent à l'arrivée.
  void _drawBaggageCart(Canvas canvas, Offset at, double u, bool leaving, {Offset? handler}) {
    final bed = Rect.fromLTWH(at.dx - u * 0.9, at.dy - u * 0.3, u * 1.8, u * 0.1);
    canvas.drawOval(
      Rect.fromCenter(center: at.translate(0, u * 0.02), width: u * 2.1, height: u * 0.12),
      Paint()..color = const Color(0x33000000),
    );
    // Les valises encore sur le plateau
    const bags = [Color(0xFF7A4A24), Color(0xFF8E2F2F), Color(0xFF2E5E8C), Color(0xFF55633A), Color(0xFFB98A3C)];
    final k = leaving ? 1 - _boardK : _boardK;
    final left = (bags.length * (1 - k)).ceil();
    for (var i = 0; i < left; i++) {
      final row = i ~/ 3, col = i % 3;
      final w = u * (0.42 + (i % 2) * 0.08), h = u * (0.26 + (i % 3) * 0.03);
      final r = Rect.fromLTWH(
        bed.left + u * 0.12 + col * u * 0.52 + row * u * 0.25,
        bed.top - h - row * u * 0.29,
        w,
        h,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, Radius.circular(u * 0.04)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color.lerp(bags[i], Colors.white, 0.2)!, bags[i], Color.lerp(bags[i], Colors.black, 0.25)!],
          ).createShader(r),
      );
      // La poignée sur le dessus, les deux sangles, l'étiquette de bagage
      canvas.drawArc(
        Rect.fromCenter(center: r.topCenter, width: w * 0.36, height: u * 0.1),
        math.pi,
        math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = u * 0.025
          ..color = const Color(0xFF23262C),
      );
      for (final x in [0.25, 0.75]) {
        canvas.drawLine(
          Offset(r.left + w * x, r.top),
          Offset(r.left + w * x, r.bottom),
          Paint()
            ..color = const Color(0x55000000)
            ..strokeWidth = u * 0.02,
        );
      }
      canvas.drawRect(Rect.fromLTWH(r.right - u * 0.08, r.top + u * 0.04, u * 0.05, u * 0.08), Paint()..color = const Color(0xFFF4F1E6));
    }
    canvas.drawRRect(RRect.fromRectAndRadius(bed, Radius.circular(u * 0.03)), Paint()..color = const Color(0xFF4A5261));
    canvas.drawLine(
      bed.centerRight,
      bed.centerRight.translate(u * 0.35, u * 0.05),
      Paint()
        ..color = const Color(0xFF4A5261)
        ..strokeWidth = u * 0.04,
    );
    for (final x in [bed.left + u * 0.3, bed.right - u * 0.3]) {
      canvas.drawCircle(Offset(x, at.dy - u * 0.1), u * 0.1, Paint()..color = const Color(0xFF16181D));
      canvas.drawCircle(Offset(x, at.dy - u * 0.1), u * 0.04, Paint()..color = const Color(0xFFB8C0CC));
    }
    // Le bagagiste, une valise à bout de bras
    _drawTraveller(canvas, (handler ?? at.translate(-u * 1.25, 0)).translate(0, u * 0.1), u, 4, true, crew: 3);
  }

  /// La soute arrière : sa porte relevée, l'intérieur éclairé, et le tapis roulant posé contre le seuil.
  void _drawHold(Canvas c, Offset Function(double, double) local, double hh, double base, double u, bool leaving) {
    final hole = Rect.fromPoints(local(20.5, hh * 0.08), local(27, hh * 0.86));
    final r = Radius.circular(u * 0.05);
    // La porte, relevée au-dessus de l'ouverture
    final panel = Rect.fromLTRB(hole.left - u * 0.03, hole.top - hole.height * 0.9, hole.right + u * 0.03, hole.top);
    c.drawRRect(
      RRect.fromRectAndRadius(panel, r),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF4F6F9), Color(0xFFC2CAD4)],
        ).createShader(panel),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(panel, r),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = u * 0.025
        ..color = const Color(0xFF8590A0),
    );
    c.drawLine(
      panel.bottomLeft,
      panel.bottomRight,
      Paint()
        ..color = const Color(0xFF4A5261)
        ..strokeWidth = u * 0.05,
    );
    // L'intérieur : sombre au fond, éclairé au plafond, les valises déjà rangées
    c.drawRRect(
      RRect.fromRectAndRadius(hole, r),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF5A6270), Color(0xFF20252D), Color(0xFF14181E)],
        ).createShader(hole),
    );
    final k = leaving ? 1 - _boardK : _boardK;
    const inside = [Color(0xFF7A4A24), Color(0xFF2E5E8C), Color(0xFF8E2F2F), Color(0xFF55633A)];
    for (var i = 0; i < (inside.length * k).ceil(); i++) {
      final w = hole.width * 0.3;
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            hole.left + u * 0.06 + (i % 3) * w * 0.95,
            hole.bottom - u * 0.08 - (1 + i ~/ 3) * u * 0.22,
            w,
            u * 0.2,
          ),
          Radius.circular(u * 0.03),
        ),
        Paint()..color = inside[i],
      );
    }
    c.drawRRect(
      RRect.fromRectAndRadius(hole, r),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = u * 0.035
        ..color = const Color(0xFF9AA4B2),
    );

    // Le tapis roulant : du sol, près du chariot, jusqu'au seuil de la soute
    final sill = Offset(hole.center.dx + hole.width * 0.15, hole.bottom - u * 0.02);
    final foot = Offset(local(34, 0).dx, base - u * 0.34);
    final along = sill - foot;
    final angle = math.atan2(along.dy, along.dx);
    final normal = Offset(math.sin(angle), -math.cos(angle));
    // Le châssis du véhicule, ses roues et le vérin qui lève le tapis
    final chassis = Rect.fromLTRB(
      foot.dx - u * 0.15,
      base - u * 0.3,
      Offset.lerp(foot, sill, 0.62)!.dx + u * 0.2,
      base - u * 0.12,
    );
    c.drawOval(
      Rect.fromCenter(center: Offset(chassis.center.dx, base + u * 0.02), width: chassis.width * 1.2, height: u * 0.1),
      Paint()..color = const Color(0x33000000),
    );
    c.drawLine(
      Offset(chassis.center.dx, chassis.top),
      Offset.lerp(foot, sill, 0.55)!,
      Paint()
        ..color = const Color(0xFF5B6473)
        ..strokeWidth = u * 0.07
        ..strokeCap = StrokeCap.round,
    );
    c.drawRRect(RRect.fromRectAndRadius(chassis, Radius.circular(u * 0.04)), Paint()..color = const Color(0xFFF0B400));
    for (final x in [chassis.left + u * 0.22, chassis.right - u * 0.22]) {
      c.drawCircle(Offset(x, base - u * 0.1), u * 0.11, Paint()..color = const Color(0xFF16181D));
      c.drawCircle(Offset(x, base - u * 0.1), u * 0.045, Paint()..color = const Color(0xFFB8C0CC));
    }
    // La bande de caoutchouc et ses rouleaux qui défilent
    c.drawLine(
      foot,
      sill,
      Paint()
        ..color = const Color(0xFF23262C)
        ..strokeWidth = u * 0.15
        ..strokeCap = StrokeCap.round,
    );
    final roll = Paint()
      ..color = const Color(0xFF4A505A)
      ..strokeWidth = u * 0.03;
    final len = along.distance;
    final shift = (t * (leaving ? -1 : 1) * u * 0.8) % (u * 0.25);
    for (var d = shift; d < len; d += u * 0.25) {
      final p = foot + along * (d / len);
      c.drawLine(p - normal * (u * 0.06), p + normal * (u * 0.06), roll);
    }
    c.drawLine(
      foot - normal * (u * 0.09),
      sill - normal * (u * 0.09),
      Paint()
        ..color = const Color(0xFFF0B400)
        ..strokeWidth = u * 0.045
        ..strokeCap = StrokeCap.round,
    );
    // Les valises qui montent (ou descendent) sur le tapis
    const moving = [Color(0xFF8E2F2F), Color(0xFF2E5E8C), Color(0xFFB98A3C)];
    for (var n = 0; n < moving.length; n++) {
      final s = (t * 0.32 + n / moving.length) % 1;
      final p = foot + along * (leaving ? 1 - s : s) + normal * (u * 0.16);
      c.save();
      c.translate(p.dx, p.dy);
      c.rotate(angle);
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: u * 0.36, height: u * 0.22),
          Radius.circular(u * 0.03),
        ),
        Paint()..color = moving[n],
      );
      c.drawLine(
        Offset(-u * 0.06, -u * 0.11),
        Offset(-u * 0.06, u * 0.11),
        Paint()
          ..color = const Color(0x55000000)
          ..strokeWidth = u * 0.025,
      );
      c.restore();
    }
  }

  /// Le comptoir d'enregistrement : le mur aux couleurs de la compagnie, le tableau des départs, l'agent en
  /// uniforme derrière son comptoir, l'ordinateur (ou le registre avant 1990) et la balance des bagages.
  void _drawCheckIn(Canvas c, Rect desk, double base, double u) {
    final livery = _airline.livery;
    // Le mur derrière le comptoir
    final wall = Rect.fromLTRB(desk.left - u * 0.55, base - u * 2.45, desk.right + u * 0.45, base);
    c.drawRRect(
      RRect.fromRectAndCorners(wall, topLeft: Radius.circular(u * 0.12), topRight: Radius.circular(u * 0.12)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(livery.stripe, Colors.white, 0.15)!, Color.lerp(livery.stripe, Colors.black, 0.25)!],
        ).createShader(wall),
    );
    // L'enseigne
    final sign = _label('ENREGISTREMENT', u * 0.17);
    final plate = Rect.fromLTWH(wall.left + u * 0.1, wall.top + u * 0.1, wall.width - u * 0.2, sign.height + u * 0.1);
    c.drawRRect(RRect.fromRectAndRadius(plate, Radius.circular(u * 0.05)), Paint()..color = ChachaColors.yellow);
    sign.paint(c, plate.center - Offset(sign.width / 2, sign.height / 2));
    // Le tableau des départs : à palettes avant 1995, un écran ensuite
    final board = Rect.fromLTWH(plate.left + u * 0.08, plate.bottom + u * 0.12, plate.width - u * 0.16, u * 0.55);
    final screen = year >= 1995;
    c.drawRRect(
      RRect.fromRectAndRadius(board, Radius.circular(u * 0.04)),
      Paint()..color = screen ? const Color(0xFF0D2A5C) : const Color(0xFF121418),
    );
    final line = Paint()
      ..color = screen ? const Color(0xCCFFFFFF) : const Color(0xFFF2C230)
      ..strokeWidth = u * 0.035
      ..strokeCap = StrokeCap.butt;
    for (var i = 0; i < 4; i++) {
      final y = board.top + u * 0.1 + i * u * 0.11;
      final w = board.width * (0.45 + ((i * 37 + crowd * 11) % 5) * 0.08);
      if (screen) {
        c.drawLine(Offset(board.left + u * 0.08, y), Offset(board.left + u * 0.08 + w * 0.7, y), line);
        c.drawLine(
          Offset(board.right - u * 0.25, y),
          Offset(board.right - u * 0.08, y),
          line..color = const Color(0xFF7CF0A6),
        );
        line.color = const Color(0xCCFFFFFF);
      } else {
        // Les palettes, une par lettre
        for (var x = board.left + u * 0.08; x < board.left + u * 0.08 + w; x += u * 0.07) {
          c.drawLine(Offset(x, y), Offset(x + u * 0.05, y), line);
        }
      }
    }
    // L'agent, derrière le comptoir
    _drawTraveller(c, Offset(desk.center.dx + u * 0.05, base), u, 0, false, crew: 2);
    // Le comptoir : le bois avant 1985, puis le stratifié aux couleurs de la compagnie
    final wood = year < 1985;
    c.drawRRect(
      RRect.fromRectAndRadius(desk, Radius.circular(u * 0.04)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: wood
              ? const [Color(0xFF9A6638), Color(0xFF5E3A1E)]
              : [const Color(0xFFF4F6F9), Color.lerp(livery.stripe, Colors.white, 0.55)!],
        ).createShader(desk),
    );
    c.drawRect(
      Rect.fromLTWH(desk.left, desk.top + desk.height * 0.42, desk.width, u * 0.07),
      Paint()..color = wood ? const Color(0xFF3B2412) : livery.stripe,
    );
    // Le plateau, plus clair, qui dépasse un peu
    final top = Rect.fromLTWH(desk.left - u * 0.06, desk.top - u * 0.06, desk.width + u * 0.12, u * 0.08);
    c.drawRRect(
      RRect.fromRectAndRadius(top, Radius.circular(u * 0.03)),
      Paint()..color = wood ? const Color(0xFFC9935B) : const Color(0xFFE3E8EF),
    );
    if (year >= 1990) {
      // L'écran de l'ordinateur, vu de dos
      final mon = Rect.fromLTWH(desk.center.dx - u * 0.05, top.top - u * 0.36, u * 0.42, u * 0.3);
      c.drawLine(
        Offset(mon.center.dx, mon.bottom),
        Offset(mon.center.dx, top.top),
        Paint()
          ..color = const Color(0xFF3A404A)
          ..strokeWidth = u * 0.05,
      );
      c.drawRRect(
        RRect.fromRectAndRadius(mon, Radius.circular(u * 0.04)),
        Paint()..color = year >= 2008 ? const Color(0xFF22262E) : const Color(0xFFD9D4C7),
      );
    } else {
      // Le registre ouvert et le tampon
      final book = Rect.fromLTWH(desk.center.dx - u * 0.2, top.top - u * 0.05, u * 0.42, u * 0.05);
      c.drawRect(book, Paint()..color = const Color(0xFFF7F2E4));
      c.drawLine(book.topCenter, book.bottomCenter, Paint()..color = const Color(0xFF9C8A62));
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(desk.right - u * 0.32, top.top - u * 0.16, u * 0.1, u * 0.16),
          Radius.circular(u * 0.02),
        ),
        Paint()..color = const Color(0xFF7A2A2A),
      );
    }
    // La balance des bagages, à gauche du comptoir, avec la valise du passager
    final scale = Rect.fromLTWH(desk.left - u * 0.62, base - u * 0.16, u * 0.56, u * 0.16);
    c.drawRRect(RRect.fromRectAndRadius(scale, Radius.circular(u * 0.03)), Paint()..color = const Color(0xFF5B6473));
    final bag = Rect.fromLTWH(scale.left + u * 0.06, scale.top - u * 0.3, u * 0.42, u * 0.3);
    c.drawRRect(
      RRect.fromRectAndRadius(bag, Radius.circular(u * 0.04)),
      Paint()..color = const [Color(0xFF2E5E8C), Color(0xFF8E2F2F), Color(0xFF55633A)][crowd % 3],
    );
    final display = Rect.fromLTWH(desk.left - u * 0.06, desk.top + u * 0.08, u * 0.0001 + u * 0.24, u * 0.14);
    if (year >= 1985) {
      c.drawRect(display.shift(Offset(-u * 0.22, 0)), Paint()..color = const Color(0xFF101214));
      final kg = TextPainter(
        text: TextSpan(
          text: '${18 + (crowd * 7) % 12}',
          style: TextStyle(color: const Color(0xFFFF4A3A), fontSize: u * 0.11, fontWeight: FontWeight.w900),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      kg.paint(c, display.shift(Offset(-u * 0.22, 0)).center - Offset(kg.width / 2, kg.height / 2));
    } else {
      c.drawCircle(display.shift(Offset(-u * 0.22, 0)).center, u * 0.09, Paint()..color = const Color(0xFFF7F2E4));
      c.drawLine(
        display.shift(Offset(-u * 0.22, 0)).center,
        display.shift(Offset(-u * 0.22, 0)).center.translate(u * 0.05, -u * 0.05),
        Paint()
          ..color = const Color(0xFFB3202A)
          ..strokeWidth = u * 0.02,
      );
    }
  }

  static const _travellerClothes = [
    Color(0xFFE8562A),
    Color(0xFF2B7BD6),
    Color(0xFFF2C230),
    Color(0xFF2E9E6B),
    Color(0xFFC13B7A),
    Color(0xFFEDEDED),
  ];
  static const _travellerSuits = [Color(0xFF27324A), Color(0xFF5A4636), Color(0xFF3F4A4F)];

  /// Les couleurs de chaque époque : sobres en 1960, le wax de l'authenticité, la sape des années 1990,
  /// puis le jean et le t-shirt.
  static const _eraClothes = [
    [Color(0xFFEDEDED), Color(0xFF8FA3B8), Color(0xFFC9B48A), Color(0xFF6E8B6B), Color(0xFFB5523B)],
    [Color(0xFFE8562A), Color(0xFFF2C230), Color(0xFF2E9E6B), Color(0xFFC13B7A), Color(0xFF8A4A1E)],
    [Color(0xFF7A2FB8), Color(0xFFE8312A), Color(0xFFF2C230), Color(0xFF13A3B8), Color(0xFFF07AB0)],
    [Color(0xFF2B7BD6), Color(0xFFEDEDED), Color(0xFF1E1E24), Color(0xFFE8562A), Color(0xFF2E9E6B)],
  ];

  /// Un mélange d'entier : deux voisins de la file donnent deux tirages sans rapport.
  static int _mix(int x) {
    x = (((x >> 16) ^ x) * 0x45d9f3b) & 0x7fffffff;
    x = (((x >> 16) ^ x) * 0x45d9f3b) & 0x7fffffff;
    return (x >> 16) ^ x;
  }

  /// L'abacost de l'authenticité (1972 – 1990) : pas de cravate, un col fermé.
  static const _abacost = [Color(0xFF6B6F5A), Color(0xFF2F3E52), Color(0xFF8A7A5E)];
  static const _travellerSkins = [Color(0xFF8A5433), Color(0xFF6E4126), Color(0xFFA0653E), Color(0xFF7A4829)];

  /// Un voyageur vu de profil, qui marche : costume et chapeau, pagne et foulard, valise, ballot, enfant à la main.
  /// [crew] : 1 l'agent de piste, 2 l'agent du comptoir, 3 le bagagiste — debout, en uniforme.
  void _drawTraveller(
    Canvas c,
    Offset at,
    double u,
    int i,
    bool leaving, {
    int crew = 0,
    double size = 1,
    bool shadow = true,
  }) {
    final h = u * 1.2 * size;
    final w = leaving ? 1.0 : -1.0; // le sens de la marche
    final still = crew != 0;
    // Chaque escale amène d'autres gens : le tirage de l'allure (homme ou femme, tenue, peau, coiffure, bagage)
    // dépend de la personne et de l'escale, pas seulement de sa place dans la file.
    final v = still ? i : _mix(i * 1000003 + crowd * 7919 + 12345);
    final woman = !still && v.isOdd;
    final kind = still ? -1 : (v ~/ 2) % 4;
    final suit = kind == 0 && size == 1 && !woman;
    final p = still ? 0.0 : t * 7.5 + i * 1.7;
    final amp = still ? 0.0 : 1.0;
    final skin = _travellerSkins[(v ~/ 8) % _travellerSkins.length];
    final era = year < 1972 ? 0 : (year < 1990 ? 1 : (year < 2006 ? 2 : 3));
    final palette = _eraClothes[era];
    final abacost = suit && era == 1;
    final clothes = switch (crew) {
      1 || 3 => const Color(0xFFFF7A1A),
      2 => const Color(0xFF1D3F7A),
      _ =>
        abacost
            ? _abacost[(v ~/ 4) % _abacost.length]
            : suit
            ? _travellerSuits[(v ~/ 4) % _travellerSuits.length]
            : palette[(v ~/ 32) % palette.length],
    };
    final second = _travellerClothes[(v ~/ 160) % _travellerClothes.length];
    // Les femmes ne portent pas toutes le pagne et le foulard : une robe d'une seule couleur, une jupe et un chemisier,
    // et, plus tard, le tailleur-pantalon.
    final dress = woman && (v ~/ 700) % 3 != 0 && era >= 1;
    final wrap = woman && (v ~/ 2100) % 3 == 0;
    final trousers = still || suit
        ? (abacost ? clothes : const Color(0xFF1F2A3D))
        : (era == 3 ? const Color(0xFF34507E) : const Color(0xFF3A3F4B));
    final bob = math.sin(p).abs() * h * 0.012 * amp;
    final hip = at.translate(0, -h * 0.47 - bob);
    final shoulder = at.translate(w * h * 0.01, -h * 0.795 - bob);
    final head = at.translate(w * h * 0.02, -h * 0.905 - bob);

    Paint stroke(Color color, double width) => Paint()
      ..color = color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    Paint fill(Color color) => Paint()..color = color;

    if (shadow) {
      c.drawOval(
        Rect.fromCenter(center: at.translate(0, h * 0.012), width: h * 0.36, height: h * 0.05),
        fill(const Color(0x38000000)),
      );
    }

    // L'enfant donne la main, un pas derrière
    if (kind == 3 && size == 1) {
      _drawTraveller(c, at.translate(-w * h * 0.27, 0), u, i + 3, leaving, size: 0.56, shadow: shadow);
    }

    /// Un bras : la manche, l'avant-bras, la main. [carry] fixe la main (elle porte quelque chose).
    Offset arm(double swing, {Offset? carry, bool sleeve = false}) {
      final from = shoulder.translate(0, h * 0.025);
      final Offset elbow, hand;
      if (carry != null) {
        hand = carry;
        final mid = Offset.lerp(from, carry, 0.5)!;
        elbow = mid.translate(-w * h * 0.03, carry.dy < from.dy ? h * 0.05 : h * 0.01);
      } else {
        elbow = from + Offset(w * math.sin(swing), math.cos(swing)) * (h * 0.15);
        hand = elbow + Offset(w * math.sin(swing + 0.4), math.cos(swing + 0.4)) * (h * 0.14);
      }
      c.drawLine(from, elbow, stroke(clothes, h * 0.07));
      c.drawLine(elbow, hand, stroke(sleeve ? clothes : skin, h * (sleeve ? 0.062 : 0.048)));
      c.drawCircle(hand, h * 0.03, fill(skin));
      return hand;
    }

    /// Une chaussure de profil : le talon sous la cheville, la pointe arrondie vers l'avant, la semelle.
    void shoe(Offset ankle, Color color, {double size = 1}) {
      final l = h * 0.13 * size, hgt = h * 0.05 * size;
      final sole = ankle.dy + h * 0.012;
      final heel = ankle.dx - w * l * 0.28, toe = ankle.dx + w * l * 0.72;
      final path = Path()
        ..moveTo(heel, sole)
        ..lineTo(toe - w * l * 0.12, sole)
        ..quadraticBezierTo(toe + w * l * 0.04, sole, toe, sole - hgt * 0.45)
        ..quadraticBezierTo(toe - w * l * 0.1, sole - hgt * 0.95, ankle.dx + w * l * 0.12, sole - hgt)
        ..lineTo(heel + w * l * 0.04, sole - hgt * 1.15)
        ..quadraticBezierTo(heel - w * l * 0.04, sole - hgt * 0.6, heel, sole)
        ..close();
      c.drawPath(path, fill(color));
      c.drawLine(
        Offset(heel, sole - h * 0.004),
        Offset(toe - w * l * 0.06, sole - h * 0.004),
        stroke(Color.lerp(color, const Color(0xFF8A8F99), 0.5)!, h * 0.012),
      );
    }

    void leg(double ph) {
      final a = 0.42 * math.sin(ph) * amp;
      final bend = (0.06 + 0.55 * math.max(0.0, math.cos(ph))) * amp;
      final knee = hip + Offset(w * math.sin(a), math.cos(a)) * (h * 0.235);
      final ankle = knee + Offset(w * math.sin(a - bend), math.cos(a - bend)) * (h * 0.235);
      c.drawLine(hip, knee, stroke(trousers, h * 0.085));
      c.drawLine(knee, ankle, stroke(trousers, h * 0.07));
      shoe(ankle, era == 3 && !still && !suit ? const Color(0xFFEDEDED) : const Color(0xFF17181C));
    }

    final longSleeve = suit || still;
    final swing = 0.5 * math.sin(p) * amp;

    // Le bras du fond
    if (kind == 3 && size == 1) {
      arm(0, carry: at.translate(-w * h * 0.2, -h * 0.5 - bob));
    } else if (crew == 3) {
      arm(0, carry: shoulder.translate(w * h * 0.2, -h * 0.02 + math.sin(t * 3) * h * 0.03), sleeve: true);
    } else {
      arm(-swing, sleeve: longSleeve);
    }

    // Le sac au dos, ou le sac de jute sur l'épaule avant 1985
    if (kind == 2) {
      if (year >= 1985) {
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: shoulder.translate(-w * h * 0.13, h * 0.14), width: h * 0.15, height: h * 0.27),
            Radius.circular(h * 0.05),
          ),
          fill(const Color(0xFF55633A)),
        );
      } else {
        // Avant 1985 : le sac de voyage en cuir à l'épaule, avec sa fermeture et ses deux anses.
        final leather = const [Color(0xFF6B3F22), Color(0xFF3E2A1C), Color(0xFF2C3A4E)][(v ~/ 17) % 3];
        c.drawLine(
          shoulder.translate(w * h * 0.03, -h * 0.01),
          shoulder.translate(-w * h * 0.14, h * 0.2),
          stroke(Color.lerp(leather, Colors.black, 0.35)!, h * 0.018),
        );
        final holdall = Rect.fromCenter(center: shoulder.translate(-w * h * 0.15, h * 0.3), width: h * 0.3, height: h * 0.16);
        c.drawRRect(
          RRect.fromRectAndRadius(holdall, Radius.circular(h * 0.06)),
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color.lerp(leather, Colors.white, 0.18)!, leather, Color.lerp(leather, Colors.black, 0.3)!],
            ).createShader(holdall),
        );
        c.drawLine(
          holdall.topLeft.translate(h * 0.05, h * 0.025),
          holdall.topRight.translate(-h * 0.05, h * 0.025),
          stroke(const Color(0xFFC9A227), h * 0.01),
        );
        for (final x in [0.3, 0.7]) {
          c.drawLine(
            Offset(holdall.left + holdall.width * x, holdall.top + h * 0.03),
            Offset(holdall.left + holdall.width * x, holdall.bottom - h * 0.02),
            stroke(Color.lerp(leather, Colors.black, 0.4)!, h * 0.012),
          );
        }
      }
    }

    // L'enfant porte son petit sac à dos de couleur.
    if (size < 1 && !still) {
      final kid = const [Color(0xFFE0483E), Color(0xFF2F7FD8), Color(0xFFF2B705), Color(0xFF8E44AD)][(v ~/ 5) % 4];
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: shoulder.translate(-w * h * 0.1, h * 0.13), width: h * 0.16, height: h * 0.24),
          Radius.circular(h * 0.06),
        ),
        fill(kid),
      );
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: shoulder.translate(-w * h * 0.13, h * 0.19), width: h * 0.08, height: h * 0.08),
          Radius.circular(h * 0.02),
        ),
        fill(Color.lerp(kid, Colors.white, 0.3)!),
      );
    }

    // Les jambes, ou le pagne long
    if (woman) {
      final sway = math.sin(p) * h * 0.02;
      for (final s in [1.0, -1.0]) {
        final ankle = at.translate(w * (math.sin(p) * s * h * 0.07 - h * 0.005), -h * 0.03);
        c.drawLine(ankle.translate(0, -h * 0.04), ankle, stroke(skin, h * 0.035));
        shoe(ankle, era >= 2 ? const Color(0xFF7A2A3A) : const Color(0xFF3B2412), size: 0.85);
      }
      final hem = at.dy - h * 0.06;
      final skirt = Path()
        ..moveTo(hip.dx - h * 0.085, hip.dy - h * 0.03)
        ..lineTo(hip.dx + h * 0.085, hip.dy - h * 0.03)
        ..quadraticBezierTo(hip.dx + h * 0.12, hip.dy + h * 0.2, at.dx + h * 0.12 + sway, hem)
        ..lineTo(at.dx - h * 0.12 + sway, hem)
        ..quadraticBezierTo(hip.dx - h * 0.12, hip.dy + h * 0.2, hip.dx - h * 0.085, hip.dy - h * 0.03)
        ..close();
      c.drawPath(skirt, fill(dress ? clothes : second));
      // Les motifs du wax, sauf sur la robe unie
      c.save();
      c.clipPath(skirt);
      for (var n = 0; n < (dress ? 0 : 6); n++) {
        c.drawCircle(
          Offset(hip.dx + ((n % 3) - 1) * h * 0.075 + (n ~/ 3) * h * 0.035, hip.dy + h * 0.07 + (n ~/ 3) * h * 0.17),
          h * 0.03,
          fill(clothes),
        );
        c.drawCircle(
          Offset(hip.dx + ((n % 3) - 1) * h * 0.075 + (n ~/ 3) * h * 0.035, hip.dy + h * 0.07 + (n ~/ 3) * h * 0.17),
          h * 0.012,
          fill(const Color(0xFFFFF4D6)),
        );
      }
      c.drawRect(Rect.fromLTWH(at.dx - h * 0.2, hem - h * 0.035, h * 0.4, h * 0.035), fill(const Color(0x33000000)));
      c.restore();
    } else {
      leg(p + math.pi);
      leg(p);
    }

    // Le buste : les épaules plus larges que la taille
    final low = hip.dy + (suit ? h * 0.06 : h * 0.01);
    final torso = Path()
      ..moveTo(shoulder.dx - h * 0.09, shoulder.dy + h * 0.035)
      ..quadraticBezierTo(shoulder.dx, shoulder.dy - h * 0.04, shoulder.dx + h * 0.09, shoulder.dy + h * 0.035)
      ..lineTo(hip.dx + h * 0.078, low)
      ..lineTo(hip.dx - h * 0.078, low)
      ..close();
    c.drawPath(torso, fill(clothes));
    if (abacost) {
      // L'abacost : le col fermé, deux poches de poitrine, pas de cravate
      c.drawLine(
        shoulder.translate(w * h * 0.01, -h * 0.005),
        shoulder.translate(w * h * 0.07, h * 0.02),
        stroke(Color.lerp(clothes, Colors.white, 0.25)!, h * 0.022),
      );
      for (final dy in [0.1, 0.12]) {
        c.drawLine(
          shoulder.translate(w * h * 0.0, h * dy),
          shoulder.translate(w * h * 0.055, h * dy),
          stroke(Color.lerp(clothes, Colors.black, 0.3)!, h * 0.012),
        );
      }
    } else if (suit) {
      // La chemise blanche et la cravate, dans l'ouverture de la veste
      c.drawPath(
        Path()
          ..moveTo(shoulder.dx + w * h * 0.02, shoulder.dy - h * 0.01)
          ..lineTo(shoulder.dx + w * h * 0.075, shoulder.dy + h * 0.03)
          ..lineTo(shoulder.dx + w * h * 0.05, shoulder.dy + h * 0.17)
          ..close(),
        fill(Colors.white),
      );
      c.drawLine(
        shoulder.translate(w * h * 0.055, h * 0.02),
        shoulder.translate(w * h * 0.052, h * 0.14),
        stroke(const Color(0xFFB3202A), h * 0.018),
      );
    } else if (crew == 1 || crew == 3) {
      // Les bandes réfléchissantes du gilet
      for (final dy in [0.14, 0.22]) {
        c.drawLine(
          Offset(shoulder.dx - h * 0.08, shoulder.dy + h * dy),
          Offset(shoulder.dx + h * 0.08, shoulder.dy + h * dy),
          stroke(const Color(0xFFF4F1C9), h * 0.022),
        );
      }
    } else if (woman) {
      // La ceinture du pagne
      c.drawLine(
        hip.translate(-h * 0.08, -h * 0.03),
        hip.translate(h * 0.08, -h * 0.03),
        stroke(Color.lerp(second, Colors.black, 0.25)!, h * 0.03),
      );
    }

    // Le cou et la tête, de profil
    c.drawLine(shoulder.translate(0, -h * 0.01), head.translate(-w * h * 0.005, h * 0.03), stroke(skin, h * 0.05));
    final hair = fill(const Color(0xFF17110E));
    // Les coiffures changent d'une personne à l'autre : courte, afro (années 1970), tresses, crâne rasé.
    final style = still ? 0 : (v ~/ 11) % 4;
    final afro = style == 1 && era <= 2 && !woman;
    c.drawOval(
      Rect.fromCenter(
        center: head.translate(-w * h * 0.012, afro ? -h * 0.03 : -h * 0.012),
        width: afro ? h * 0.2 : h * 0.15,
        height: afro ? h * 0.2 : (style == 3 && !woman ? h * 0.145 : h * 0.16),
      ),
      style == 3 && !woman ? fill(Color.lerp(skin, Colors.black, 0.35)!) : hair,
    );
    // Le visage, éclairé de face
    final face = Rect.fromCenter(center: head.translate(w * h * 0.012, h * 0.012), width: h * 0.125, height: h * 0.14);
    c.drawOval(
      face,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(w * 0.45, -0.3),
          radius: 0.9,
          colors: [Color.lerp(skin, Colors.white, 0.18)!, skin, Color.lerp(skin, Colors.black, 0.2)!],
        ).createShader(face),
    );
    // Le nez, l'œil (le blanc et la pupille), le sourcil, les lèvres, l'oreille
    c.drawCircle(head.translate(w * h * 0.072, h * 0.022), h * 0.015, fill(skin));
    c.drawOval(
      Rect.fromCenter(center: head.translate(w * h * 0.042, -h * 0.002), width: h * 0.03, height: h * 0.018),
      fill(const Color(0xFFF4EEE6)),
    );
    c.drawCircle(head.translate(w * h * 0.048, -h * 0.002), h * 0.007, fill(const Color(0xFF17110E)));
    c.drawLine(
      head.translate(w * h * 0.028, -h * 0.022),
      head.translate(w * h * 0.06, -h * 0.02),
      stroke(const Color(0xFF17110E), h * 0.008),
    );
    c.drawLine(
      head.translate(w * h * 0.052, h * 0.05),
      head.translate(w * h * 0.068, h * 0.048),
      stroke(Color.lerp(skin, const Color(0xFF5A1E1E), 0.55)!, h * 0.012),
    );
    c.drawCircle(head.translate(-w * h * 0.02, h * 0.012), h * 0.014, fill(Color.lerp(skin, Colors.black, 0.25)!));
    if (!woman && !still && (i + crowd) % 5 == 0) {
      // La barbe courte
      c.drawArc(
        Rect.fromCenter(center: head.translate(w * h * 0.025, h * 0.04), width: h * 0.11, height: h * 0.07),
        0.1,
        math.pi * 0.8,
        false,
        stroke(const Color(0xFF17110E), h * 0.016),
      );
    }
    if (!still && year >= 1995 && (i + crowd) % 6 == 1) {
      // Les lunettes
      c.drawCircle(head.translate(w * h * 0.045, -h * 0.002), h * 0.02, stroke(const Color(0xFF17110E), h * 0.008));
      c.drawLine(
        head.translate(w * h * 0.025, -h * 0.004),
        head.translate(-w * h * 0.015, h * 0.0),
        stroke(const Color(0xFF17110E), h * 0.006),
      );
    }
    if (wrap) {
      // Un foulard ajusté, noué derrière : il épouse la tête, il ne la charge pas.
      c.drawArc(
        Rect.fromCenter(center: head.translate(-w * h * 0.01, -h * 0.012), width: h * 0.17, height: h * 0.17),
        math.pi * 1.02,
        math.pi * 0.98,
        true,
        fill(second),
      );
      c.drawCircle(head.translate(-w * h * 0.085, -h * 0.02), h * 0.022, fill(Color.lerp(second, Colors.black, 0.2)!));
    } else if (woman) {
      // Les cheveux tirés en chignon, ou les tresses.
      c.drawCircle(head.translate(-w * h * 0.075, -h * 0.045), h * 0.035, hair);
      if (style.isEven) {
        for (var n = 0; n < 3; n++) {
          c.drawLine(
            head.translate(-w * h * (0.04 + n * 0.02), -h * 0.06),
            head.translate(-w * h * (0.07 + n * 0.02), h * 0.05),
            stroke(const Color(0xFF17110E), h * 0.012),
          );
        }
      }
    } else if (suit && era == 0) {
      // Le chapeau des années 1960
      final hat = fill(Color.lerp(clothes, Colors.black, 0.3)!);
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: head.translate(0, -h * 0.085), width: h * 0.13, height: h * 0.075),
          Radius.circular(h * 0.025),
        ),
        hat,
      );
      c.drawLine(
        head.translate(-h * 0.105, -h * 0.052),
        head.translate(h * 0.105, -h * 0.052),
        stroke(hat.color, h * 0.022),
      );
    } else if (crew == 2) {
      // La casquette de l'agent
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: head.translate(0, -h * 0.07), width: h * 0.14, height: h * 0.05),
          Radius.circular(h * 0.02),
        ),
        fill(const Color(0xFF1D3F7A)),
      );
      c.drawLine(
        head.translate(w * h * 0.02, -h * 0.05),
        head.translate(w * h * 0.11, -h * 0.045),
        stroke(const Color(0xFF11264D), h * 0.02),
      );
    }

    // Le bras de devant, et ce qu'il porte
    switch (kind) {
      case 0 when year >= 1990:
        // La valise à roulettes, tirée derrière
        final bag = Rect.fromLTWH(at.dx - w * h * 0.3 - h * 0.09, at.dy - h * 0.36, h * 0.18, h * 0.32);
        final hand = arm(0, carry: shoulder.translate(-w * h * 0.12, h * 0.3), sleeve: true);
        c.drawLine(hand, bag.topCenter, stroke(const Color(0xFF4A5261), h * 0.022));
        c.drawRRect(RRect.fromRectAndRadius(bag, Radius.circular(h * 0.035)), fill(const Color(0xFF8E2F2F)));
        c.drawCircle(bag.bottomCenter.translate(0, h * 0.02), h * 0.025, fill(const Color(0xFF15161A)));
      case 0:
        // La valise de cuir, à bout de bras
        final hand = arm(0, carry: shoulder.translate(w * h * 0.03, h * 0.33), sleeve: true);
        final bag = Rect.fromLTWH(hand.dx - h * 0.14, hand.dy + h * 0.035, h * 0.28, h * 0.19);
        c.drawArc(
          Rect.fromCenter(center: bag.topCenter, width: h * 0.1, height: h * 0.08),
          math.pi,
          math.pi,
          false,
          stroke(const Color(0xFF3B2412), h * 0.02),
        );
        c.drawRRect(RRect.fromRectAndRadius(bag, Radius.circular(h * 0.025)), fill(const Color(0xFF7A4A24)));
        for (final x in [0.25, 0.75]) {
          c.drawLine(
            Offset(bag.left + bag.width * x, bag.top),
            Offset(bag.left + bag.width * x, bag.bottom),
            stroke(const Color(0xFF3B2412), h * 0.018),
          );
        }
      case 1:
        // Le sac de voyage en bandoulière : la sangle en travers du buste, le sac contre la hanche.
        final bagColor = const [Color(0xFF5A3A24), Color(0xFF2F3E52), Color(0xFF6B6F5A)][(v ~/ 13) % 3];
        c.drawLine(
          shoulder.translate(w * h * 0.06, h * 0.01),
          hip.translate(-w * h * 0.07, h * 0.02),
          stroke(Color.lerp(bagColor, Colors.black, 0.3)!, h * 0.016),
        );
        final bag = RRect.fromRectAndRadius(
          Rect.fromCenter(center: hip.translate(-w * h * 0.09, h * 0.06), width: h * 0.2, height: h * 0.13),
          Radius.circular(h * 0.03),
        );
        c.drawRRect(bag, fill(bagColor));
        c.drawLine(
          bag.outerRect.topLeft.translate(h * 0.02, h * 0.04),
          bag.outerRect.topRight.translate(-h * 0.02, h * 0.04),
          stroke(Color.lerp(bagColor, Colors.white, 0.25)!, h * 0.008),
        );
        arm(0.25);
      case 3:
        // Le sac à main, au creux du coude
        final hand = arm(0.9);
        final bag = Rect.fromCenter(center: hand.translate(-w * h * 0.06, h * 0.1), width: h * 0.15, height: h * 0.11);
        c.drawArc(
          Rect.fromCenter(center: bag.topCenter, width: h * 0.1, height: h * 0.12),
          math.pi,
          math.pi,
          false,
          stroke(const Color(0xFF3B2412), h * 0.016),
        );
        c.drawRRect(RRect.fromRectAndRadius(bag, Radius.circular(h * 0.02)), fill(const Color(0xFF6B2F4A)));
      default:
        switch (crew) {
          case 1:
            // L'agent de piste fait signe d'avancer
            arm(0, carry: shoulder.translate(w * h * 0.2, -h * 0.1 + math.sin(t * 5) * h * 0.06), sleeve: true);
          case 3:
            // Le bagagiste soulève une valise
            final hand = arm(
              0,
              carry: shoulder.translate(w * h * 0.24, h * 0.02 + math.sin(t * 3) * h * 0.03),
              sleeve: true,
            );
            c.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromCenter(center: hand.translate(-w * h * 0.02, -h * 0.1), width: h * 0.28, height: h * 0.18),
                Radius.circular(h * 0.025),
              ),
              fill(const Color(0xFF2E5E8C)),
            );
          default:
            arm(swing, sleeve: longSleeve);
        }
    }
  }

  /// Où est le camion du plein pour la 3D : sa place, vers où il est tourné, et combien il avance vers nous.
  (double, double, double)? _camion;

  /// D'où sort le tuyau sur l'écran, en 3D.
  Offset? _enrouleur;

  /// Le niveau du fleuve à l'écran 3D et combien on le voit : les nuages bas s'écartent au-dessus de l'eau.
  (double, double)? _eau;

  void _drawTruck(Canvas canvas) {
    _camion = null;
    if (_truckT < 0 || phase != FlightPhase.ready) return;
    final u = _unit, len = planeLength * 0.42, h = len * 0.42;
    final stop = planeX + planeLength * 0.42;
    final f0 = _truckIn + _truckPlug, out0 = f0 + _truckFill;
    double ease(double x) => 1 - math.pow(1 - x.clamp(0.0, 1.0), 3).toDouble();
    // Il arrive en marche avant, cabine devant ; le plein fait, il fait demi-tour sur place
    // et repart toujours en marche avant, cabine devant : jamais en marche arrière.
    final double x;
    var facing = 1.0;
    var lift = 0.0;
    if (_truckT < _truckIn) {
      x = _w + len - (_w + len - stop) * ease(_truckT / _truckIn);
    } else if (_truckT < out0) {
      x = stop;
    } else {
      final k = ((_truckT - out0) / _truckOut).clamp(0.0, 1.0);
      const turn = 0.38;
      if (k < turn) {
        // Le demi-tour : il braque, avance un peu vers nous, et se retourne.
        final q = k / turn;
        facing = math.cos(math.pi * q);
        lift = math.sin(math.pi * q) * 10 * u;
        x = stop - math.sin(math.pi * q) * len * 0.15;
      } else {
        final q = (k - turn) / (1 - turn);
        facing = -1;
        x = stop + (_w + len * 2 - stop) * q * q;
      }
    }
    final base = groundY + 26 * u + lift;
    final moving = _truckT < _truckIn || _truckT > out0;
    // Le tuyau : il sort de l'enrouleur, rejoint l'aile, et le kérosène ambré y coule en continu.
    if (_truckT >= _truckIn && _truckT < out0 + 0.4) {
      final plug = ((_truckT - _truckIn) / _truckPlug).clamp(0.0, 1.0);
      final a = (_d3 != null ? _enrouleur : null) ?? Offset(x - len * 0.08, base - h * 0.42);
      final b = Offset(planeX + planeLength * 0.05, planeY + planeLength * 0.04);
      final end = Offset.lerp(a, b, plug)!;
      final mid = Offset((a.dx + end.dx) / 2, math.max(a.dy, end.dy) + 18 * u);
      final hose = Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(mid.dx, mid.dy, end.dx, end.dy);
      canvas.drawPath(
        hose,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.2 * u
          ..color = const Color(0xFF111214),
      );
      canvas.drawPath(
        hose,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2 * u
          ..color = const Color(0x33FFFFFF),
      );
      // Le pistolet accroché sous l'aile.
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: end, width: 9 * u, height: 6 * u), Radius.circular(1.5 * u)),
        Paint()..color = const Color(0xFFCE1021),
      );
      if (_truckStep == 2) {
        // Le kérosène coule : des gouttes ambrées et lumineuses filent dans le tuyau, jusqu'au réservoir.
        for (final m in hose.computeMetrics()) {
          for (var i = 0; i < 7; i++) {
            final p = m.getTangentForOffset(m.length * ((t * 1.1 + i / 7) % 1))?.position;
            if (p == null) continue;
            canvas.drawCircle(
              p,
              4 * u,
              Paint()
                ..color = const Color(0x55FFC21A)
                ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
            );
            canvas.drawCircle(p, 1.8 * u, Paint()..color = const Color(0xFFFFE27A));
          }
        }
        // Une lueur au raccord de l'aile : le plein se fait.
        canvas.drawCircle(
          end,
          (9 + 2 * math.sin(t * 8)) * u,
          Paint()
            ..color = const Color(0x44FFD34D)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
      }
    }
    if (_d3 != null) {
      _camion = (x, math.acos(facing.clamp(-1.0, 1.0)), lift);
      return;
    }
    canvas.save();
    canvas.translate(x, base);
    // Son ombre, qui reste au sol pendant le demi-tour.
    canvas.drawOval(
      Rect.fromCenter(center: Offset(0, 2 * u - lift * 0.4), width: len * (0.55 + 0.5 * facing.abs()), height: 7 * u),
      Paint()
        ..color = const Color(0x55000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    // Pendant le demi-tour, on le voit de trois quarts : il s'amincit puis s'élargit dans l'autre sens.
    canvas.scale(facing.abs() < 0.12 ? 0.12 * facing.sign : facing, 1);
    final wheelR = h * 0.17;
    // Le châssis et les ailes de roue.
    final chassis = RRect.fromRectAndRadius(
      Rect.fromLTRB(-len / 2, -wheelR * 1.6, len / 2, -wheelR * 0.6),
      Radius.circular(2 * u),
    );
    canvas.drawRRect(chassis, Paint()..color = const Color(0xFF26272B));
    // Les coffres latéraux, sous la citerne.
    for (var k = 0; k < 3; k++) {
      final box = Rect.fromLTWH(-len * 0.12 + k * len * 0.14, -wheelR * 1.55, len * 0.12, wheelR * 0.9);
      canvas.drawRRect(
        RRect.fromRectAndRadius(box, Radius.circular(1 * u)),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFD9DEE6), Color(0xFF8E96A3)],
          ).createShader(box),
      );
    }
    // La citerne : un cylindre d'aluminium éclairé par-dessus, sa passerelle et son échelle.
    final tank = RRect.fromRectAndRadius(
      Rect.fromLTRB(-len * 0.2, -h * 0.94, len / 2, -wheelR * 1.5),
      Radius.circular(h * 0.3),
    );
    canvas.drawRRect(
      tank,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFFFF), Color(0xFFF1F3F6), Color(0xFFC3C9D2), Color(0xFF8E96A3)],
          stops: [0, 0.3, 0.75, 1],
        ).createShader(tank.outerRect),
    );
    canvas.drawRect(Rect.fromLTRB(-len * 0.2, -h * 0.62, len / 2, -h * 0.5), Paint()..color = ChachaColors.red);
    canvas.drawRect(Rect.fromLTRB(-len * 0.2, -h * 0.5, len / 2, -h * 0.47), Paint()..color = const Color(0xFFF2C230));
    // Les cerclages de la citerne.
    for (final k in [0.05, 0.22, 0.39]) {
      canvas.drawLine(
        Offset(len * k, -h * 0.93),
        Offset(len * k, -wheelR * 1.5),
        Paint()
          ..color = const Color(0x338E96A3)
          ..strokeWidth = 1.2 * u,
      );
    }
    final rail = Paint()
      ..color = const Color(0xFF6F7884)
      ..strokeWidth = 0.9 * u;
    canvas.drawLine(Offset(-len * 0.14, -h * 1.03), Offset(len * 0.44, -h * 1.03), rail);
    for (var k = 0; k < 6; k++) {
      final rx = -len * 0.14 + k * len * 0.116;
      canvas.drawLine(Offset(rx, -h * 1.03), Offset(rx, -h * 0.93), rail);
    }
    for (var k = 0; k < 4; k++) {
      canvas.drawLine(
        Offset(len * 0.46, -h * (0.9 - k * 0.12)),
        Offset(len * 0.5, -h * (0.9 - k * 0.12)),
        rail..strokeWidth = 1.2 * u,
      );
    }
    // L'enrouleur du tuyau, à l'arrière de la cabine.
    canvas.drawCircle(Offset(-len * 0.08, -h * 0.42), h * 0.13, Paint()..color = const Color(0xFF2B2F35));
    canvas.drawCircle(Offset(-len * 0.08, -h * 0.42), h * 0.07, Paint()..color = const Color(0xFF111214));
    // Le nom sur la citerne : on garde l'écriture à l'endroit, même après le demi-tour.
    final label = _truckLabel ??= TextPainter(
      text: TextSpan(
        text: 'KÉROSÈNE',
        style: TextStyle(color: ChachaColors.red, fontSize: h * 0.16, fontWeight: FontWeight.w900, letterSpacing: 0.5),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(len * 0.15, -h * 0.78);
    if (facing < 0) canvas.scale(-1, 1);
    label.paint(canvas, Offset(-label.width / 2, -label.height / 2));
    canvas.restore();
    // La cabine, vers l'avant : peinte en rouge, éclairée par-dessus, avec sa calandre et son phare.
    final cab = Path()
      ..moveTo(-len / 2, -wheelR * 1.5)
      ..lineTo(-len / 2, -h * 0.6)
      ..quadraticBezierTo(-len * 0.49, -h * 0.68, -len * 0.42, -h * 0.84)
      ..lineTo(-len * 0.24, -h * 0.84)
      ..lineTo(-len * 0.24, -wheelR * 1.5)
      ..close();
    canvas.drawPath(
      cab,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFF4A55), Color(0xFFCE1021), Color(0xFF8A0A14)],
        ).createShader(cab.getBounds()),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-len * 0.475, -h * 0.6)
        ..lineTo(-len * 0.405, -h * 0.78)
        ..lineTo(-len * 0.28, -h * 0.78)
        ..lineTo(-len * 0.28, -h * 0.6)
        ..close(),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFDDF0FF), Color(0xFF7FA7C2), Color(0xFF2C4253)],
        ).createShader(Rect.fromLTWH(-len * 0.48, -h * 0.78, len * 0.2, h * 0.18)),
    );
    // La portière, la poignée, le rétroviseur.
    canvas.drawLine(
      Offset(-len * 0.27, -h * 0.58),
      Offset(-len * 0.27, -wheelR * 1.55),
      Paint()
        ..color = const Color(0x66000000)
        ..strokeWidth = 0.8 * u,
    );
    canvas.drawRect(
      Rect.fromLTWH(-len * 0.33, -h * 0.5, len * 0.035, 1.6 * u),
      Paint()..color = const Color(0xFFDADDE2),
    );
    canvas.drawRect(
      Rect.fromLTWH(-len * 0.52, -h * 0.72, len * 0.02, h * 0.1),
      Paint()..color = const Color(0xFF222222),
    );
    // La calandre, le pare-chocs et le phare.
    canvas.drawRect(
      Rect.fromLTWH(-len * 0.505, -h * 0.5, len * 0.02, h * 0.18),
      Paint()..color = const Color(0xFF2B2F35),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(-len * 0.52, -wheelR * 1.75, len * 0.1, wheelR * 0.4), Radius.circular(u)),
      Paint()..color = const Color(0xFFC9CED6),
    );
    canvas.drawCircle(
      Offset(-len * 0.495, -h * 0.28),
      2.2 * u,
      Paint()..color = moving ? const Color(0xFFFFF6C8) : const Color(0xFFE8E2C8),
    );
    // Le gyrophare orange sur le toit.
    final blink = (t * 3).floor().isEven;
    canvas.drawCircle(
      Offset(-len * 0.33, -h * 0.88),
      2.8 * u,
      Paint()..color = blink ? const Color(0xFFFFB020) : const Color(0xFF7A5200),
    );
    if (blink) {
      canvas.drawCircle(
        Offset(-len * 0.33, -h * 0.88),
        7 * u,
        Paint()
          ..color = const Color(0x44FFB020)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
    // Les roues : pneu sombre, jante claire et ses rayons qui tournent quand il roule.
    final spin = moving ? t * 12 : 0.0;
    for (final wx in [-len * 0.36, len * 0.18, len * 0.36]) {
      final c0 = Offset(wx, -wheelR);
      canvas.drawArc(
        Rect.fromCircle(center: c0, radius: wheelR * 1.25),
        math.pi,
        math.pi,
        true,
        Paint()..color = const Color(0xFF1A1B1F),
      );
      canvas.drawCircle(
        c0,
        wheelR,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0xFF3A3B40), Color(0xFF111214)],
          ).createShader(Rect.fromCircle(center: c0, radius: wheelR)),
      );
      canvas.drawCircle(c0, wheelR * 0.5, Paint()..color = const Color(0xFFB8BEC6));
      for (var k = 0; k < 3; k++) {
        final a = spin + k * math.pi * 2 / 3;
        canvas.drawLine(
          c0,
          c0 + Offset(math.cos(a), math.sin(a)) * wheelR * 0.45,
          Paint()
            ..color = const Color(0xFF6F7884)
            ..strokeWidth = 1.3 * u,
        );
      }
    }
    canvas.restore();
  }

  /// Le pilote demande lui-même à atterrir : là où l'attendent ses passagers, sinon au plus proche.
  void requestLanding() {
    if (phase != FlightPhase.cruising || _zone != null || _finaleT >= 0 || _bT >= 0) return;
    if (!_offerPending) {
      final m = mission.value;
      if (m != null) {
        _airport = m.boarded ? m.to : m.from;
        _stopPurpose = m.boarded ? 2 : 1;
        _gusty = m.boarded && m.why.isNotEmpty;
      } else {
        _airport = _nearestAirport();
        _stopPurpose = 0;
        _gusty = false;
      }
      _offerPending = true;
    }
    acceptStopover();
  }

  /// Pour les tests : atterrir tout de suite à [city].
  @visibleForTesting
  void landAt(String city) {
    _airport = airports.firstWhere((a) => a.city == city);
    _stopPurpose = 0;
    _gusty = false;
    _offerPending = true;
    acceptStopover();
  }

  /// On peut demander l'atterrissage : en vol, hors des guerres et de la dernière ligne droite.
  /// Au sol, tout est prêt : TURBO appelle le pouce.
  bool get turboWanted => phase == FlightPhase.ready && _boardT < 0 && _truckT < 0 && fuel >= 50 && !boost;

  bool get canLand => phase == FlightPhase.cruising && _zone == null && _finaleT < 0 && _bT < 0 && !_lastLeg;

  /// Le bouton ATTERRIR ne se montre que s'il sert : kérosène bas, avion abîmé, ou passagers à prendre ou à déposer.
  bool get landingUseful =>
      canLand &&
      (!_listening || fuel < 10) &&
      (fuel < 35 || condition < 45 || mission.value != null && (!mission.value!.boarded || t - _missionSince > 15));

  /// Le vol traverse une guerre en ce moment.
  bool get atWar => _zone != null;

  void _offerStopover() {
    _lastStopAt = t;
    final open = [
      for (final a in airports)
        if (a.openAt(year)) a,
    ];
    _airport = open[_airportIndex++ % open.length];
    _stopPurpose = 0;
    _gusty = false;
    _offerPending = true;
    _offerAt = t;
    _nextKit = math.max(_nextKit, t + 20);
    final km = 20 + _rng.nextInt(40);
    final why = fuel < 35 ? 'Kérosène bas' : "L'avion a besoin d'entretien";
    _say(
      'Tour de ${_airport!.cityAt(year)}',
      '${Lingala.mbote} ${Lingala.tokende}',
      '$why. Aéroport le plus proche : ${_airport!.titleAt(year)}, à $km km.',
      offer: _airport!.cityAt(year),
      seconds: 10,
      first: true,
    );
  }

  /// Le joueur accepte l'escale : on commence l'approche.
  void acceptStopover() {
    if (!_offerPending || phase != FlightPhase.cruising) return;
    _startApproach();
    _queueBanner(FlightBanner('Préparation de l\'atterrissage', _airport!.titleAt(year)));
    _say(
      'Tour de ${_airport!.cityAt(year)}',
      Lingala.kitaMalembe,
      _gusty
          ? 'Vent fort ! Fais descendre l\'avion avec ton doigt ou ▼, doucement, en suivant le couloir jaune.'
          : 'Fais descendre l\'avion avec ton doigt ou ▼, doucement, en suivant le couloir jaune.',
      seconds: 7,
    );
  }

  /// La louange de la paix : un extrait, puis l'autre la fois suivante.
  /// De la fin de la guerre de l'AFDL (1997) à la mort de Mzee (2001), seule « Franc congolais » joue.
  bool _francOn = false, _francDone = false;

  /// Les chansons des fiches d'histoire (Mario pour Franco, le chant pour Mobutu…).
  static final _storySongs = {
    for (final e in historyEvents)
      if (e.song != null && e.song != 'fond') e.song!,
  };

  /// Les chansons qu'on écoute jusqu'au bout : le calendrier n'atteint cette année qu'à la fin de la chanson
  /// (et quelques secondes de plus pour finir de lire la fiche).
  static const _songYears = {
    'bomaye': (1975.0, 0.0),
    'fally2026': (2026.74, 8.0),
    'zaiko': (1970.3, 4.0),
    // « Mokolo na kokufa » mène de Tabu Ley à l'Olympia jusqu'au Zaïre : le pays change quand elle finit.
    'tabuley': (1971.81, 0.0),
    // La musique de Papa Wemba : rien d'autre jusqu'à la fin, puis quelques secondes de calme avant le Kasaï.
    'wemba': (2016.36, 6.0),
    // La musique de Wenge Musica : rien d'autre jusqu'à la fin, puis quelques secondes de calme avant l'UDPS (février 1982).
    'wenge': (1981.95, 4.0),
    // Le gospel d'Alain Moloto : rien d'autre jusqu'à la fin, puis quelques secondes de calme avant la fin du M23.
    'chantre': (2013.7, 4.0),
  };

  /// Une chanson qui retient le calendrier : quand elle a commencé, l'année d'alors, l'année visée, sa durée.
  (double, double, double, double)? _songHold;

  /// L'heure de la dernière chanson d'histoire : on la laisse jouer avant de proposer une mission.
  double _storySongAt = -1e9;

  /// L'hymne a commencé : il ne recommence pas quand la fiche du Congo arrive juste après.
  double _anthemAt = -1e9;

  void _song(String key, {double? level, bool loop = false}) {
    // De 1997 à 2001, seuls l'hymne et la chanson de la monnaie interrompent la musique de l'époque.
    // La descente sur le boulevard a sa propre chanson, même en 1997.
    if (_francOn && key != 'franc' && key != 'congo' && key != 'monnaie' && key != 'boulevard') return;
    if (key == 'congo') {
      if (t - _anthemAt < 90) return;
      _anthemAt = t;
    }
    if (_storySongs.contains(key)) _storySongAt = t;
    // « Ali, boma ye ! » et « Chevalier du Léopard » se laissent écouter : le calendrier attend la fin de la chanson.
    if (_songYears[key] case (final until, final more) when year < until) {
      _songHold = (t, year, until, (momentSongs[key]?.seconds ?? 48) + more);
      // Pour Papa Wemba, Wenge Musica et Alain Moloto, le ciel reste calme pendant toute la chanson : ni orage, ni mission, ni repas.
      // (La question du kérosène peut encore venir : sans elle, un réservoir vide ferait tomber l'avion.)
      if (key == 'wemba' || key == 'wenge' || key == 'chantre') {
        final quiet = t + _songHold!.$4 + 4;
        _calmUntil = math.max(_calmUntil, quiet);
        _nextMission = math.max(_nextMission, quiet);
        _nextMeal = math.max(_nextMeal, quiet);
      }
    }
    onSong?.call(key, level: level, loop: loop);
  }

  /// Une zone de guerre fait taire la musique, sauf « Franc congolais », qui continue jusqu'en 2001.
  void _hush() {
    if (!_francOn && !(year >= 1997.38 && year < 2001 && !_francDone)) onHush?.call();
  }

  void _startFranc() {
    if (_francOn || _francDone) return;
    _francOn = true;
    _song('franc', loop: true);
  }

  int _peaceSongs = 0;
  void _peaceSong() {
    if (_zone == null) _song((_peaceSongs++).isEven ? 'paix1' : 'paix2');
  }

  /// On ne vole jamais sans musique : après 5 secondes de silence, une chanson revient
  /// (sauf si le joueur a coupé la musique : elle joue alors à volume zéro).
  /// Dans une guerre, c'est la louange qui réconforte ; après une reprise, la chanson de l'époque ;
  /// sinon « Indépendance Cha Cha », doucement, sous le vol.
  bool Function()? songBusy;
  double _silentFor = 0;
  bool _eraSongDue = false;
  int _flightSongs = 0;
  void _fillSilence(double dt) {
    final flying =
        phase == FlightPhase.cruising ||
        phase == FlightPhase.ready ||
        phase == FlightPhase.rolling ||
        phase == FlightPhase.climbing ||
        phase == FlightPhase.approach;
    if (_finaleT >= 0 || !flying || (songBusy?.call() ?? true)) {
      _silentFor = 0;
      return;
    }
    _silentFor += dt;
    if (_silentFor < 5) return;
    _silentFor = 0;
    _song(_fillerSong());
  }

  String _fillerSong() {
    if (_francOn) return 'franc';
    if (_zone != null) return _zone!.from >= 2021 ? 'm23' : 'louange';
    // Au sol et au décollage, toujours Indépendance Cha Cha.
    if (phase != FlightPhase.cruising) return 'fond';
    if (_eraSongDue) {
      _eraSongDue = false;
      return _eraSong();
    }
    // En vol, le Cha Cha et les tam-tams se relaient.
    _flightSongs++;
    if (year < 1961 || _flightSongs.isOdd) return 'fond';
    return _flightSongs % 4 == 0 ? 'vol2' : 'vol1';
  }

  /// La chanson du dernier moment passé (Franco en 1964, Ali bomaye en 1974…), pour retrouver l'époque.
  String _eraSong() {
    for (var i = _nextEvent - 1; i >= 0; i--) {
      final e = historyEvents[i];
      // Le chant pour Mobutu n'accompagne que sa fiche : il ne revient pas pour l'époque.
      if (e.song == 'desire' || e.song == 'congo' || e.song == 'monnaie') continue;
      // Après le passage au Zaïre, c'est la chanson de Franco qui revient, pas l'hymne.
      if (e.song == 'hymne') return 'zaire';
      if (e.song != null && e.kind != EventKind.memory && momentSongs.containsKey(e.song)) return e.song!;
    }
    return 'chacha';
  }

  void _startApproach() {
    // On descend vers l'aéroport avec la louange de la paix.
    _peaceSong();
    onSwell?.call(0.2, 4);
    _offerPending = false;
    cabin.value = null;
    _approachT = 0;
    _approachY0 = planeY;
    _approachSpeed = _unit * 420;
    _prevShift = _groundShift;
    _cueGear = _cueRunway = _earlySaid = false;
    _kinView = _homeApproach || _airport?.city == 'Kinshasa';
    _kinSaid = 0;
    // La piste commence sous l'avion juste avant la fin de la descente.
    _runwayOrigin = worldX + _approachSpeed * (_aerialTime + _glideTime * 0.84) + _w * 0.22 - _runwayStart * _unit;
    _setPhase(FlightPhase.approach);
    if (!autopilot || showcase == 'atterrir' || showcase == 'retour') _parleDescente();
  }

  /// Le temps qu'il reste au plan du cockpit, juste avant la descente : l'avion tient sa ligne pendant ce temps.
  double _descente = 0;

  /// Avant de descendre, on entre dans le cockpit : le commandant, le copilote et la tour se parlent.
  /// Le 30 juin 2027, un autre avion se pose d'abord : on patiente, puis la piste est à nous.
  void _parleDescente() {
    final city = _airport!.cityAt(year), nom = _airport!.nameAt(year);
    final lines = _homeApproach
        ? const [
            TalkLine('Tour de Kinshasa', 'Chacha 243, zela moke !', 'Veuillez patienter : un autre avion atterrit devant vous.'),
            TalkLine('Copilote', 'Mpepo ya Ethiopian ezali kokita liboso.', 'L\'avion d\'Ethiopian descend en premier.'),
            TalkLine('Tour de Kinshasa', 'Nzela efungwami. Boya malamu na ndako !', 'La piste est libre, vous pouvez atterrir. Bienvenue à la maison !'),
          ]
        : [
            TalkLine('Commandant', [
              'Tokomi pene. Tokita malembe.',
              'Bana mboka, tokokita sikoyo.',
              'Bopesa ngai nzela, tokokita.',
            ][_flightCamCount % 3], 'Nous approchons de $city. On descend vers l\'aéroport${nom == city ? '' : ' de $nom'}.'),
            const TalkLine('Copilote', 'Makolo ya mpepo ebimi. Nionso malamu !', 'Le train est sorti. Tout est en ordre !'),
          ];
    final duree = lines.length * 3.0 + 0.8;
    _descente = duree;
    showFlightCam(FlightCamKind.cockpit, lines: lines, duree: duree, vers: _airport);
  }

  void declineStopover() {
    if (!_offerPending) return;
    _offerPending = false;
    _nextOffer = t + 14;
    // On continue : ni repas, ni boissons tout de suite, la cabine laisse le pilote tranquille.
    _nextMeal = math.max(_nextMeal, t + 120);
    _nextDrinks = math.max(_nextDrinks, t + 120);
    _drinksDue = false;
    if (_stopPurpose == 2) _missionSince = t - 10;
    _say('Tour de contrôle', Lingala.matondo, 'Très bien, continue. Surveille ton kérosène.');
  }

  /// Combien de kits d'entretien sont venus pendant ce vol.
  int kitsOffered = 0;

  void _spawnKit() {
    kitsOffered++;
    _nextKit = t + 24 + _rng.nextDouble() * 10;
    // Le kit d'abord : la tour ne propose l'escale que s'il est manqué.
    _nextOffer = math.max(_nextOffer, t + 8);
    final kit = _Pickup(_PickupKind.repair, _w + 300 * _unit, _h * (0.25 + _rng.nextDouble() * 0.5));
    _pickups.add(kit);
    // Un seul message, et seulement tant que le kit est encore devant l'avion.
    _cue(
      () => banner.value = FlightBanner(
        'Kit d\'entretien en approche',
        'Le rond BLEU avec une clé : il répare l\'avion et refait le plein · avion à ${condition.round()} %',
        color: const Color(0xFF8FD0FF),
      ),
      5.5,
      hide: () => banner.value = null,
      first: true,
      still: () => !kit.taken && kit.x > planeX,
    );
  }

  /// Hauteur cible sur le couloir d'approche, [k] secondes après le début.
  double _glide(double k) {
    double smooth(double f) => f * f * (3 - 2 * f);
    // Pendant le survol de Kinshasa, l'avion se place haut dans le ciel, la ville bien visible dessous ;
    // c'est la ville qui se rapproche. Puis il descend vers la piste.
    final from = _kinView ? _h * 0.3 : _approachY0;
    if (k < _aerialTime) return _approachY0 + (from - _approachY0) * smooth((k / 3).clamp(0.0, 1.0));
    return from + (_planeOnGroundY - from) * smooth(((k - _aerialTime) / _glideTime).clamp(0.0, 1.0));
  }

  bool _earlySaid = false;

  void _approach(double dt) {
    if (_descente > 0) {
      _descente -= dt;
      worldX += _approachSpeed * dt;
      _runwayOrigin += _approachSpeed * dt;
      vy = 0;
      pitch += (0.03 - pitch) * math.min(1, dt * 3);
      return;
    }
    _approachT += dt;
    worldX += _approachSpeed * dt;
    groundSpeed = _approachSpeed;
    climb = (1 - _approachT / _approachTime).clamp(0.0, 1.0);
    gear = ((0.65 - climb) / 0.25).clamp(0.0, 1.0);
    planeX += (_w * 0.22 - planeX) * math.min(1, dt * 2);

    // L'atterrissage accepté, l'avion se pose tout seul : plus rien ne le fait remonter.
    final maxVy = _h * (0.7 + type.handling * 0.6);
    if (_homeApproach) year = _homeYear + (_endYear - 0.004 - _homeYear) * (_approachT / _approachTime).clamp(0.0, 1.0);
    final targetVyGlide = (_glide(_approachT + 0.25) - planeY) * 4;
    var targetVy = targetVyGlide;
    if (_gusty && _rng.nextDouble() < dt * 0.6) shake = 0.15;
    final prevY = planeY;
    // L'arrondi : près du sol, l'avion freine sa descente tout seul, même si on pique un peu trop.
    final aboveGround = _planeOnGroundY + _groundShift - planeY;
    if (aboveGround < _h * 0.18) targetVy = math.min(targetVy, _h * (0.12 + aboveGround / _h * 1.4));
    vy += (targetVy - vy) * math.min(1, dt * 6);
    planeY = math.max(_h * 0.1, planeY + vy * dt);
    pitch += ((vy / maxVy) * 0.28 - pitch) * math.min(1, dt * 6);

    if (_kinView) {
      // Une phrase de la tour par moment du survol : le stade, le boulevard, puis N'djili.
      final k = _approachT / _aerialTime;
      final line = switch (_kinSaid) {
        0 when k > 0.04 => (Lingala.mbote, KinshasaDescent.stadiumLine(year)),
        1 when k > 0.4 => (Lingala.kitaMalembe, KinshasaDescent.roadLine(year)),
        2 when k > 0.78 => (Lingala.kitaMalembe, KinshasaDescent.airportLine(year)),
        _ => null,
      };
      if (line != null) {
        _kinSaid++;
        _say('Tour de Kinshasa', line.$1, line.$2);
      }
    }
    if (_approachT > _aerialTime + _glideTime * 0.35 && !_cueGear) {
      _cueGear = true;
      if (!_homeApproach && !_kinView) {
        final city = _airport!.cityAt(year);
        _say('Tour de $city', Lingala.kitaMalembe, switch (_airport!.city) {
          'Goma' => 'Voici le volcan Nyiragongo : vous êtes à Goma.',
          'Kisangani' => 'Voici les chutes Wagenia et leurs pêcheurs : vous êtes à $city.',
          'Lubumbashi' =>
            'Voici la cheminée et le terril ${year < 1967 ? 'de l\'Union Minière' : 'de la Gécamines'} : vous êtes à $city.',
          _ => 'Train sorti. L\'avion descend vers la piste.',
        });
      }
    }
    if (_approachT > _aerialTime + _glideTime * 0.7 && !_cueRunway) {
      _cueRunway = true;
      // Au retour à Kinshasa, le survol a déjà tout dit : pas de message de plus avant la piste.
      if (!_homeApproach) _say('Tour de ${_airport!.cityAt(year)}', Lingala.tokende, 'Piste en vue : on se pose !');
    }

    final shift = _groundShift;
    final groundOnPlane = _planeOnGroundY + shift;
    if (planeY >= groundOnPlane) {
      final closing = ((planeY - prevY) - (shift - _prevShift)) / dt;
      final gx = worldX - _runwayOrigin;
      final onRunway = planeX > _runwayStart * _unit - gx && planeX < _runwayEnd * _unit - gx - planeLength;
      final early = planeX <= _runwayStart * _unit - gx;
      if (_homeApproach) {
        planeY = groundOnPlane;
        _arriveHome();
      } else if (early) {
        // Trop tôt, avant la piste : l'avion rase le sol et attend qu'elle arrive, sans s'écraser.
        planeY = groundOnPlane - 2;
        vy = math.min(vy, 0);
        if (!_earlySaid) {
          _earlySaid = true;
          _say('Tour de ${_airport!.cityAt(year)}', Lingala.kitaMalembe, 'L\'avion rase le sol, la piste arrive.');
        }
      } else if (!onRunway) {
        // Piste dépassée : on remet les gaz et on refait l'approche.
        planeY = groundOnPlane - 2;
        _approachT = _approachTime + 5;
      } else if (closing > _h * 0.95) {
        planeY = groundOnPlane;
        _crashLanding('Descente trop rapide');
      } else {
        planeY = groundOnPlane;
        _land();
      }
    }
    if (phase == FlightPhase.approach && _approachT > _approachTime + 4) {
      // Remise des gaz : on remonte et la tour reproposera l'escale.
      climbStartY = planeY;
      _climbFrom = climb;
      _setPhase(FlightPhase.climbing);
      _offerPending = false;
      _nextOffer = t + 3;
      _say('Tour de contrôle', Lingala.keba, 'Remise des gaz ! On refait l\'approche.');
    }
    _prevShift = shift;
  }

  void _land() {
    _setPhase(FlightPhase.ground);
    _achieve(Achievement.traveller, _airport!.city);
    _service = -1;
    vy = 0;
    pitch = 0;
    score += 200;
    _burst(
      planeX - planeLength * 0.1,
      planeY + planeLength * 0.08,
      14,
      const [Color(0xFFB8B8B8), Color(0xFFE0E0E0)],
      speed: 120,
      size: 5,
    );
    // Une ville ou un aéroport qui a changé de nom : on le dit une fois.
    final was = _airport!.changeAt(year);
    final change = was != null && _renameSaid.add(_airport!.city) ? was : null;
    _queueBanner(
      FlightBanner(
        'Bienvenue à l\'aéroport de ${_airport!.nameAt(year)}',
        change == null ? _airport!.cityAt(year) : '${_airport!.cityAt(year)} · $change',
      ),
    );
    // Une escale, d'autres passagers : certains descendent ici, d'autres montent pour la suite du voyage.
    crowd++;
    if (_stopPurpose == 0 && passengers > 0) {
      final down = (passengers * (0.35 + _rng.nextDouble() * 0.4)).round();
      final target = (type.seats * (0.55 + _rng.nextDouble() * 0.4)).round();
      final up = math.max(0, target - (passengers - down));
      passengers = math.min(type.seats, passengers - down + up);
      _queueBanner(
        FlightBanner(
          'Escale à ${_airport!.cityAt(year)}',
          '$down passager${down > 1 ? 's descendent' : ' descend'} · $up nouveau${up > 1 ? 'x montent' : ' monte'} à bord',
          color: const Color(0xFF8FD0FF),
        ),
      );
    }
    if (airportPostcards[_airport!.city] case (final photo, final text)) {
      _showCard(
        HistoryEvent(
          year,
          EventKind.life,
          'Escale',
          _airport!.cityAt(year),
          'Carte postale de ${_airport!.cityAt(year)}',
          text,
          photo: photo,
        ),
        label: 'ESCALE',
      );
    }
    final m = mission.value;
    _say(
      'Tour de ${_airport!.cityAt(year)}',
      Lingala.elonga,
      _stopPurpose == 1 && m != null
          ? 'Bel atterrissage ! Les ${m.count} passagers montent à bord.'
          : _stopPurpose == 2
          ? 'Bel atterrissage ! Tes passagers sont arrivés.'
          : 'Bel atterrissage ! Zela moke : l\'équipe arrive.',
    );
  }

  void _updateBoarding(double dt) {
    if (_boardT < 0) return;
    _boardT += dt;
    _boardK = math.min(1, _boardT / _boardTime);
    passengers = (_boardTarget * _boardK).round();
    if (_boardK >= 1) {
      _boardT = _boardK = -1;
      // Tout le monde est monté : le bus et l'escalier s'en vont, l'équipage range les sacs, et seulement après on décolle.
      _pisteLibre = t + 6.5;
      _say('Chef de cabine', 'Portes fermées, sacs rangés.', 'Le bus s\'éloigne : on attend que la piste soit libre.');
      passengers = _boardTarget;
      _pushHud();
    }
  }

  void _pause(StagePause p) {
    if (_duel) return;
    if (stagePause.value != null || _pauseComing != null) {
      _pauses.add(p);
      return;
    }
    if (autopilot) return _openPause(p);
    // Le vol ralentit d'abord : on sent l'étape arriver, dans la main et à l'oreille.
    _pauseComing = p;
    _pauseLead = 0;
    if (p.war) {
      shake = math.max(shake, 0.9);
      onBuzz?.call(700, 255);
      HapticFeedback.heavyImpact();
      onSuspense?.call(true);
    } else {
      onBuzz?.call(p.acclaim ? 260 : 160, 170);
      HapticFeedback.mediumImpact();
      // Un hommage arrive en silence : pas de son de médaille.
      if (!p.acclaim && p.tribute == null) onSound?.call('medaille');
    }
  }

  static const _pauseLeadTime = 0.8, _resumeTime = 0.9;

  /// Le temps d'un hommage, de la photo au texte.
  static const tributeSeconds = 20.0;
  StagePause? _pauseComing;
  double _pauseLead = 0, _resumeT = _resumeTime;

  void _openPause(StagePause p) {
    _pauseWait = 0;
    stagePause.value = p;
    if (p.acclaim) {
      onSuspense?.call(false);
      onSound?.call('acclamation');
    } else if (p.war) {
      onSuspense?.call(true);
    }
    _pushHud();
  }

  /// Le joueur a lu : la suite, ou le vol reprend. Ce message ne reviendra plus.
  void closePause() {
    final closed = stagePause.value;
    stagePause.value = null;
    // Après la grande photo d'un moment qui a sa question : on vérifie ce qu'on vient d'apprendre.
    if (closed?.tribute?.ask case final q? when !_duel && _askedQuiz.add(closed!.tribute!.title)) {
      _postQuiz(
        Quiz(q.question, q.options, q.answer, closed.tribute, why: q.why, photo: q.photo, header: 'QUESTION D\'HISTOIRE · GAGNE DU KÉROSÈNE'),
        fuelCall: false,
      );
    }
    _pauseClosedAt = t;
    if (_pauses.isNotEmpty) {
      _openPause(_pauses.removeAt(0));
    } else if (!autopilot) {
      // Le vol repart doucement, et le message suivant laisse le temps de reprendre les commandes.
      _resumeT = 0;
      _cueGap = math.max(_cueGap, 3.5);
    }
    _pushHud();
  }

  /// Le numéro de l'étape : le Katanga est la première, le Sud-Kasaï la deuxième.
  int _stageNumber(WarZone z) => warZones.indexOf(z) + (z == warZones.first ? 1 : 2);

  /// Quand l'avion est secoué, la caméra montre les gens à l'intérieur, puis se referme avec le calme.
  /// Jamais en plein combat, ni par-dessus un message : l'écran reste au pilote.
  void _montreSecousse() {
    final libre =
        !_waveActive &&
        year >= 1961 &&
        _camTalk == null &&
        banner.value == null &&
        radio.value == null &&
        card.value == null &&
        turningPoint.value == null &&
        cabin.value == null &&
        quiz.value == null &&
        stagePause.value == null;
    final secoue = phase == FlightPhase.cruising && _finaleT < 0 && passengers > 0 && (_turbulence > 0 || shake > 0.35);
    if (secoue) _calmeCabine = t + 2.6;
    if (secoue && libre && !_camClosed && _vuesCabine < 2 && cabinCamera.value == null && t >= _prochaineSecousse) {
      _secousseVue = true;
      _vuesCabine++;
      // La deuxième fois vient bien plus tard, dans une autre époque.
      _prochaineSecousse = t + 420;
      cabinCamera.value = CabinCameraShot(null, _decor.nextInt(12));
    } else if (_secousseVue && (t > _calmeCabine || !libre)) {
      _secousseVue = false;
      if (_camTalk == null) cabinCamera.value = null;
    }
  }

  /// Combien de fois un choc a montré l'intérieur, pour tout le voyage : reprendre après un crash ne recommence pas.
  /// Repart de zéro quand on redécolle en 1960.
  static int _vuesCabine = 0;
  bool _secousseVue = false;

  /// Le panneau des ceintures montre-t-il les passagers, cette fois ?
  bool cabinOuverte = true;
  double _calmeCabine = 0, _prochaineSecousse = 0;

  /// Range la caméra de la cabine jusqu'à la fin du vol.
  void closeCabinCamera() {
    _camClosed = true;
    _camTalk = null;
    cabinCamera.value = null;
    // La conversation laisse aussitôt sa place au message suivant.
    if (_onStage != null) _cueLeft = 0;
  }

  double _cameraLineTime(TalkLine l) => _lineTime(l);

  /// La caméra de la cabine passe un instant, sans bulles de conversation : le pilote garde les yeux sur le ciel.
  void _converse(List<TalkLine> lines, {bool first = false}) => _cue(
    () {
      // Un dialogue à trois voix passe en entier ; les autres laissent une seule phrase.
      _camTalk = lines.length >= 3 ? lines : lines.take(1).toList();
      _camLine = 0;
      _camFrom = _rng.nextInt(12);
      _showCameraLine();
    },
    lines.length >= 3 ? 5.5 * lines.length : 7,
    hide: () {
      _camTalk = null;
      cabinCamera.value = null;
      _camNext = t + 40;
    },
    first: first,
  );

  /// Le moment d'une descente : on pilote, plus aucun message depuis quelques secondes, pas de guerre en vue.
  bool get _offerCalm {
    final ahead = _nextZone < warZones.length ? warZones[_nextZone] : null;
    return t - _busyAt >= 3 && _zone == null && !_listening && (ahead == null || year < ahead.from - 1.2);
  }

  /// Personne ne demande au pilote de descendre : de 1974 à 1976, on écoute « Ali, boma ye ! » ;
  /// après la descente du boulevard de 1990, l'avion vient de prendre un choc, on ne redescend pas avant mi-1994.
  bool get _listening => (year >= 1974 && year < 1976) || (year >= 1990.9 && year < 1994.5);

  void _updateCamera() {
    // Des fiches attendent leur année dans la file : seul ce qui est à l'écran compte.
    if (_onStage != null || cabin.value != null || card.value != null || turningPoint.value != null) _busyAt = t;
    if (_camTalk case final lines?) {
      if (t >= _camLineEnd && _camLine + 1 < lines.length) {
        _camLine++;
        _showCameraLine();
      }
      return;
    }
    final ahead = _nextZone < warZones.length ? warZones[_nextZone] : null;
    if (_camClosed ||
        t < _camNext ||
        phase != FlightPhase.cruising ||
        passengers == 0 ||
        _indep != 2 ||
        _zone != null ||
        _finaleT >= 0 ||
        _onStage != null ||
        _cueGap > 0 ||
        cabin.value != null ||
        card.value != null ||
        turningPoint.value != null ||
        _pickups.any((p) => p.event != null) ||
        (ahead != null && year >= ahead.from - 1.2) ||
        (_nextEvent < historyEvents.length && historyEvents[_nextEvent].year < year + 0.5)) {
      return;
    }
    final decade = math.min((year / 10).floor() * 10, 2020);
    final talks = cameraTalks[decade];
    final used = _camUsed[decade] ?? 0;
    if (talks == null || used >= talks.length) return;
    _camUsed[decade] = used + 1;
    _converse(talks[used], first: true);
  }

  double _nextWindow = 30;
  int _windowCount = 0;

  /// Du ciel libre devant l'avion : ni nuage noir, ni bulle, ni oiseaux, ni volcan, ni fleuve, ni avion de chasse.
  bool get _skyFree =>
      _zone == null &&
      _jets.isEmpty &&
      year >= stormUntil &&
      t >= _riverUntil &&
      !_volcanoDanger &&
      !_bubbles.any((b) => b.x > planeX - b.r) &&
      !_clouds.any((c) => c.storm && c.x > planeX - c.r) &&
      !_birds.any((b) => b.x > planeX - 40 * _unit);

  /// Par le hublot : un animal de la forêt, de temps en temps, pas à tout moment.
  void _updateWindow() {
    if (t < _nextWindow ||
        phase != FlightPhase.cruising ||
        _indep != 2 ||
        _finaleT >= 0 ||
        _boulevardSoon ||
        _camTalk != null ||
        _cues.length > 2 ||
        _onStage?.story != null ||
        !_skyFree ||
        t < _calmUntil ||
        passengers == 0 ||
        cabin.value != null ||
        card.value != null ||
        turningPoint.value != null ||
        _pickups.any((p) => p.event != null) ||
        (_nextEvent < historyEvents.length && historyEvents[_nextEvent].year < year + 0.5)) {
      return;
    }
    final ahead = _nextZone < warZones.length ? warZones[_nextZone] : null;
    if (ahead != null && year >= ahead.from - 1.2) return;
    _nextWindow = t + 75 + _rng.nextDouble() * 45;
    final animal = WindowAnimal.values[_windowCount++ % WindowAnimal.values.length];
    _windowShown.add(animal);
    _achieve(Achievement.naturalist, animal.name);
    _cue(() => windowView.value = animal, 8, hide: () => windowView.value = null, still: () => _skyFree);
  }

  /// Ce qui retient la prochaine caméra de vol (pour les tests), ou null si elle peut venir.
  @visibleForTesting
  String? get flightCamHeldBy {
    final ahead = _nextZone < warZones.length ? warZones[_nextZone] : null;
    for (final (why, held) in [
      ('pas encore', _nextFlightCam < 0 || t < _nextFlightCam),
      ('duel', _duel),
      ('phase', phase != FlightPhase.cruising),
      ('décollage', t - _cruiseSince < 12),
      ('fin', _finaleT >= 0 || _bT >= 0 || _boulevardSoon),
      ('escale', _offerPending),
      ('cabine', _camTalk != null || cabin.value != null),
      ('messages', _cues.length > 1 || banner.value != null),
      ('danger', _hazards.isNotEmpty),
      // Pendant la chanson d'un moment (Tabu Ley, Papa Wemba…), le calendrier attend la musique : pas de caméra.
      ('chanson', _songHold != null || t - _storySongAt < 75),
      ('scène', _onStage?.story != null),
      ('ciel', !_skyFree),
      ('calme', t < _calmUntil || t < _pauseClosedAt + 5),
      ('pause', stagePause.value != null || _pauseComing != null),
      ('fenêtre', windowView.value != null || card.value != null || quiz.value != null || meal.value != null),
      ('tournant', turningPoint.value != null),
      ('moment', _pickups.any((p) => p.event != null)),
      ('histoire', _nextEvent < historyEvents.length && historyEvents[_nextEvent].year < year + 0.15),
      ('guerre', ahead != null && year >= ahead.from - 1.2),
    ]) {
      if (held) return why;
    }
    return null;
  }

  /// Les caméras de vol viennent de temps en temps, jamais pendant une guerre, un orage ou un message.
  void _updateFlightCam() {
    // Une reprise commence directement en croisière : la première caméra attend quand même un peu.
    if (_nextFlightCam < 0 && phase == FlightPhase.cruising) {
      _nextFlightCam = t + 35;
      _cruiseSince = t;
    }
    if (flightCamHeldBy != null) return;
    _nextFlightCam = t + 110 + _rng.nextDouble() * 50;
    // La cabine n'existe qu'en 3D.
    final vues = _d3 != null ? FlightCamKind.values : FlightCamKind.values.sublist(0, 3);
    showFlightCam(vues[_flightCamCount % vues.length]);
  }

  /// Depuis quand la caméra est ouverte (temps réel).
  final _camDepuis = Stopwatch();

  /// Une vue remplit l'écran : inutile de dessiner le ciel en 3D dessous, le téléphone respire.
  bool get _toutCouvert {
    final ms = _camDepuis.elapsedMilliseconds;
    return flightCam.value != null && ms > 700 && ms < FlightCam.seconds * 1000 - 900 || _cockpitZoom > 0.95;
  }

  /// Ouvre une caméra de vol tout de suite.
  void showFlightCam(FlightCamKind kind, {List<TalkLine> lines = const [], double duree = FlightCam.seconds, Airport? vers}) {
    final m = mission.value;
    final from = _legFrom ?? airports.first;
    var to = vers ?? (m == null ? null : (m.boarded ? m.to : m.from));
    if (vers == null && (to == null || to == from)) {
      final open = [for (final a in airports) if (a.openAt(year) && a != from) a];
      to = open[(_flightCamCount * 5 + year.floor()) % open.length];
    }
    final h = hud.value;
    final minutes = math.max(3, ((t - _cruiseSince) / 4 + 6).round());
    _camDepuis
      ..reset()
      ..start();
    flightCam.value = FlightCam(
      kind: kind,
      type: type,
      livery: liveryShown,
      year: year,
      airline: _airline.name,
      altitude: math.max(h?.altitude ?? 33000, 24000),
      speedKmh: math.max(h?.speedKmh ?? 820, 380),
      from: from,
      to: to!,
      lines: lines,
      duree: duree,
      progress: (0.2 + ((t - _cruiseSince) / 600)).clamp(0.2, 0.85),
      minutes: minutes,
      // Le ciel du jeu est celui du jour pendant la croisière : le poste de pilotage aussi.
      night: false,
      fill: passengers / math.max(1, type.seats),
    );
    // Pendant le plan, rien de nouveau n'arrive dans le ciel : pas d'oiseaux, pas d'orage, pas de danger.
    final quiet = t + FlightCam.seconds + 3;
    _nextBirds = math.max(_nextBirds, quiet);
    _nextHazard = math.max(_nextHazard, quiet);
    _flightCamCount++;
    _flightCamWait = 0;
    _pushHud();
  }

  /// Ce qui coupe la caméra : un danger, une fiche, un message, la fin de la croisière.
  bool get _flightCamCut =>
      _descente <= 0 &&
      (phase != FlightPhase.cruising ||
      _zone != null ||
      _jets.isNotEmpty ||
      _hazards.isNotEmpty ||
      _birds.any((b) => b.x > planeX - 40 * _unit) ||
      _clouds.any((c) => c.storm && c.x > planeX - c.r && c.x < _w * 1.3) ||
      _pauseComing != null ||
      stagePause.value != null ||
      card.value != null ||
      quiz.value != null ||
      meal.value != null ||
      turningPoint.value != null ||
      cabin.value != null ||
      _pickups.any((p) => p.event != null));

  /// Retour à la vue habituelle : le vol n'a jamais cessé.
  void closeFlightCam() {
    if (flightCam.value == null) return;
    flightCam.value = null;
    _cueGap = math.max(_cueGap, 2.5);
    _pushHud();
  }

  void _showCameraLine() {
    final l = _camTalk![_camLine];
    cabinCamera.value = CabinCameraShot(l, (_camFrom + _camLine * 5) % 12);
    _camLineEnd = t + _cameraLineTime(l);
  }

  void _crashLanding(String why) {
    _failWhy = why;
    lives -= 1;
    condition = 0;
    shake = 0.9;
    pitch = 0.12;
    vy = 0;
    _wrecked = true;
    _rescue = true;
    HapticFeedback.heavyImpact();
    _burst(planeX, planeY, 40, const [Color(0xFFFFB04A), Color(0xFFFF3B3B), Colors.white], speed: 300, size: 5);
    if (lives <= 0) {
      lives = 0;
      _setPhase(FlightPhase.crashed);
      return;
    }
    _setPhase(FlightPhase.ground);
    _service = -1;
    mission.value?.hits += 2;
    _queueBanner(FlightBanner('Crash à l\'atterrissage', '$why · une vie en moins', color: ChachaColors.red));
    _say('Tour de ${_airport!.cityAt(year)}', Lingala.keba, 'Les secours arrivent. Zela moke : patiente.');
  }

  void _ground(double dt) {
    planeY = _planeOnGroundY + _groundShift;
    pitch += ((_wrecked ? 0.12 : 0) - pitch) * math.min(1, dt * 4);
    if (_wrecked) _smoke(dt);
    if (_service < 0) {
      // Freinage sur la piste
      groundSpeed = math.max(0, groundSpeed - _unit * (_wrecked ? 700 : 260) * dt);
      worldX += groundSpeed * dt;
      if (groundSpeed == 0) {
        _service = 0;
        _parkX = worldX;
        _tourZ = 0;
        final m = mission.value;
        // Le temps que le bus dépose tout le monde et que chacun monte l'escalier.
        _sFin = m != null && (_stopPurpose == 2 || (_stopPurpose == 1 && !m.boarded)) ? 10.5 : 4.5;
        _fuelAtLanding = fuel;
        _conditionAtLanding = condition;
        _payStopover();
      }
      _pushStopover();
      return;
    }
    _service += dt;
    final r = _rescue ? 2.5 : 0.0;
    double span(double a, double b) => ((_service - a - r) / (b - a)).clamp(0.0, 1.0);
    fuel = _fuelAtLanding + (_fuelTarget - _fuelAtLanding) * span(1.5, 4);
    final m = mission.value;
    _boardK = m != null && (_stopPurpose == 2 || (_stopPurpose == 1 && !m.boarded)) ? span(1.5, _sFin) : -1;
    if (m != null) _boardCount = m.count;
    if (m != null && _stopPurpose == 1 && !m.boarded && span(1.5, _sFin) >= 1) {
      m.boarded = true;
      passengers = math.min(type.seats, passengers + m.count);
    }
    if (m != null && _stopPurpose == 2 && span(1.5, _sFin) >= 1) {
      passengers = math.max(0, passengers - m.count);
      final stars = m.stars;
      score += 300 * stars;
      _earn(m.count * 40, 'passagers déposés');
      mission.value = null;
      _nextMission = t + 35;
      _stopPurpose = 0;
      if (!autopilot) addMission();
      _queueBanner(
        FlightBanner(
          'Mission réussie ${'★' * stars}${'☆' * (3 - stars)}',
          '${m.count} passagers déposés à ${m.to.cityAt(year)} · +${_cash(m.count * 40)} ${currencyAt(year)} · ${pilotRank(missionsDone.value)}',
          color: const Color(0xFF7CF0A6),
        ),
      );
      _say('Passagers', Lingala.matondo, 'Merci commandant ${pilotName.value ?? ''} ! Nous sommes bien arrivés.');
    }
    condition = _conditionAtLanding + (100 - _conditionAtLanding) * span(2, 4.5);
    if (_wrecked && _service > r + _sFin) {
      _wrecked = false;
      _particles.removeWhere((p) => p.smoke);
    }
    if (_service >= _depart && _service - dt < _depart) {
      _say(
        'Tour de ${_airport!.cityAt(year)}',
        Lingala.tokende,
        'Contrôles faits. Roule jusqu\'à la piste, elle est libre.',
      );
    }
    // Roulage : il quitte la piste, prend la voie de circulation, puis revient s'aligner.
    final roule = _service - _depart;
    groundSpeed = roule <= 0
        ? 0
        : planeLength * 0.75 * math.min(1, roule / 0.9) * ((_tourDure - roule) / 0.9).clamp(0.0, 1.0);
    _tourZ -= groundSpeed * math.sin(_capTour) * dt;
    worldX += groundSpeed * dt * _facing;
    if (roule >= _tourDure) {
      // Aligné en bout de piste, prêt à redécoller.
      flash = 0.7;
      groundSpeed = 0;
      _tourZ = 0;
      climb = 0;
      _runwayOrigin = worldX + planeX - _runwayStart * _unit - 60 * _unit;
      stopover.value = null;
      _rescue = false;
      _setPhase(FlightPhase.ready);
      _say('Tour de ${_airport!.cityAt(year)}', Lingala.tokende, 'Aligné sur la piste. Maintiens TURBO pour décoller.');
      return;
    }
    // Pendant le grand tour, plus de panneau : on regarde l'avion rouler.
    roule > 2.2 ? stopover.value = null : _pushStopover();
  }

  /// Sens de l'avion au roulage : 1 vers la droite, -1 pendant le demi-tour.
  double get _facing {
    if (phase != FlightPhase.ground || _service < 0) return 1;
    return math.cos(_capTour);
  }

  void _pushStopover() {
    final r = _rescue ? 2.5 : 0.0;
    double span(double a, double b) => _service < 0 ? 0 : ((_service - a - r) / (b - a)).clamp(0.0, 1.0);
    final step = _service < 0
        ? 'Freinage…'
        : _service < r
        ? 'Les pompiers éteignent le feu'
        : _service < 1.5 + r
        ? 'Le camion de kérosène arrive'
        : _service < _sFin + r
        ? 'Plein de kérosène et entretien'
        : _service < _depart
        ? 'Contrôles avant le départ'
        : 'Roulage vers la piste';
    final m = mission.value;
    final boarding = m == null || _stopPurpose == 0 ? null : span(1.5, _sFin);
    stopover.value = StopoverHud(
      _airport!.titleAt(year),
      span(1.5, 4),
      span(2, _sFin),
      span(4.5, 5.5),
      _service >= _depart ? 'L\'avion roule vers la piste' : step,
      rescue: r > 0,
      boarding: boarding,
      boardingLabel: _stopPurpose == 1 ? 'Embarquement' : 'Débarquement',
      fleet: fleetAt(year),
      current: type,
      bill: _bill,
    );
  }

  void _smoke(double dt) {
    if (_rng.nextDouble() < dt * 30) {
      _particles.add(
        _Particle(
          planeX + (_rng.nextDouble() - 0.6) * planeLength * 0.4,
          planeY - planeLength * 0.02,
          0,
          -40 * _unit,
          1.6,
          _rng.nextBool() ? const Color(0xFF3A3A3A) : const Color(0xFFFF8A1E),
          10 * _unit,
          smoke: true,
        ),
      );
    }
  }

  /// Le volcan est en éruption et sous l'avion : voler bas, c'est voler dans son panache.
  bool get _volcanoDanger =>
      t < _volcanoUntil + 6 && _volcanoX < _w * 1.0 && _volcanoX > -_w * 0.1 && (_volcanoX - planeX).abs() < _w * 0.45;

  /// Trop bas près du cratère, la chaleur monte ; en altitude, elle retombe. Au bout, l'avion prend feu et explose.
  void _updateVolcanoHeat(double dt) {
    if (phase != FlightPhase.cruising || _finaleT >= 0 || !_volcanoDanger) {
      _heat = math.max(0, _heat - dt);
      if (_heat < 0.15) _heatSaid = false;
      return;
    }
    // Pendant l'entretien, les commandes sont bloquées : le volcan ne compte pas ce moment-là.
    final low = planeY > _h * 0.5 && _maintT < 0;
    _heat = (_heat + dt * (low ? 0.4 : -0.9)).clamp(0.0, 1.0);
    if (_heat > 0.3 && !_heatSaid) {
      _heatSaid = true;
      onBuzz?.call(300, 220);
      _float('🔥 Trop bas : monte, vite !', planeX, planeY - 50 * _unit, const Color(0xFFFF6A3A));
    }
    shake = math.max(shake, _heat * 0.35);
    if (_heat >= 1) _volcanoExplosion();
  }

  void _volcanoExplosion() {
    _heat = 0;
    _failWhy = 'Attiré par le Nyiragongo : l\'avion a pris feu';
    shake = 1;
    HapticFeedback.heavyImpact();
    onBuzz?.call(600, 255);
    for (var i = 0; i < 3; i++) {
      _burst(
        planeX + (i - 1) * 24 * _unit,
        planeY,
        40,
        const [Color(0xFFFFE27A), Color(0xFFFF7A1E), Color(0xFFFF3B3B), Colors.white],
        speed: 420,
        size: 6,
      );
    }
    lives = 0;
    _clearStage(all: true);
    _setPhase(FlightPhase.crashed);
  }

  // ------------------------------------------------------- boulevard Lumumba

  /// L'avion a pris un choc : il descend raser le boulevard Lumumba, à Kinshasa, pour reprendre de l'élan.
  /// Trois fois dans le voyage, chaque fois autrement : après les sécessions, après « Comprenez mon émotion »
  /// (le rond-point du robot roulage), puis après la guerre de l'AFDL. La quatrième est une fête : le 1er juillet
  /// 2026, un ballon des Léopards frappe l'avion, qui descend sur le boulevard Triomphal fêter le Mondial.
  static const boulevardYears = [1963.5, 1990.9, 1997.7, 2026.5];

  /// La réplique en cours : une bulle en haut de l'écran, une seule à la fois.
  final sceneLine = ValueNotifier<SceneLine?>(null);

  double _bT = -1, _bDist = 0, _bWait = 0;
  int _bWhich = 0, _bLine = -1, _bHonks = 0;

  /// Le Mondial : les coups du ballon sur l'avion, puis les sifflets et les klaxons de la rue.
  int _bBall = 0, _bToots = 0;
  double _bToot = 0;
  bool get _mondial => _bT >= 0 && _scene.layout == Boulevard.mondial;
  bool _bForce = false, _bCleared = false, _bLifted = false;

  /// La musique de la scène : 0 la chanson du boulevard, 1 elle s'éteint, 2 la chanson du vol repart bas, 3 elle monte.
  int _bMusic = 0;

  /// Le dernier coup de klaxon : la chanson se fait toute petite le temps qu'on l'entende.
  double _bHonkAt = -1;

  /// La descente se joue en ce moment.
  bool get onBoulevard => _bT >= 0;

  bool get _boulevardSoon => _bT >= 0 || _boulevardDue >= 0;

  /// Quelle descente attend son moment, sinon -1. En duel aussi, la même pour tous ; le pilote automatique la saute.
  int get _boulevardDue {
    if (_bForce) {
      var near = 0;
      for (var i = 1; i < boulevardYears.length; i++) {
        if ((boulevardYears[i] - year).abs() < (boulevardYears[near] - year).abs()) near = i;
      }
      return near;
    }
    if (_finaleT >= 0 || autopilot) return -1;
    for (var i = 0; i < boulevardYears.length; i++) {
      if (year >= boulevardYears[i] && year < boulevardYears[i] + 0.3 && !_seen.contains('boulevard $i')) return i;
    }
    return -1;
  }

  // Les répliques se suivent sans se presser : chacune reste à l'écran le temps de la lire.
  static const _bLineAt = [0.8, 6.6, 12.4, 18.6, 24.6, 30.6, 36.4, 42.2, 48.0, 53.8, 59.6, 65.4, 71.2];
  static const _bLineFor = 5.3;

  _BScene get _scene => _bScenes[_bWhich];

  static const _bScenes = [
    _BScene(0, _bLines1963, _bLineAt, cockpit: 17.6, aerial: 24.0, street: 29.6, elan: 65.4, lift: 70.2, end: 77.0),
    // 1990 : plus court. La tour refuse la piste, on descend tout de suite ; dans la rue, chacun dit son mot, puis le robot roulage.
    _BScene(
      1,
      _bLines1990,
      [0.8, 6.4, 12.2, 18.0, 23.8, 29.6, 35.4, 41.2, 47.0, 52.8, 58.6, 64.4],
      cockpit: 5.0,
      aerial: 11.4,
      street: 16.8,
      elan: 57.0,
      lift: 61.4,
      end: 69.0,
      // Malembe malembe : l'avion accélère moins, on voit venir le rond-point et son robot.
      boost: 0.35,
    ),
    _BScene(2, _bLines1997, _bLineAt, cockpit: 17.6, aerial: 24.0, street: 29.6, elan: 65.4, lift: 70.2, end: 77.0),
    // 2026 : le ballon, le brouillard du moment historique, le pare-brise, le stade vu d'en haut, puis la rue :
    // la cabine, les motards, le 207, la cabine encore. Le message du redécollage, et les pilotes pour finir.
    _BScene(
      Boulevard.mondial,
      _bLines2026,
      [9.8, 15.8, 21.6, 27.4, 33.2, 39.0, 44.8, 50.6, 56.4, 62.2, 68.0, 82.8, 88.6],
      cockpit: 9.2,
      aerial: 15.6,
      street: 21.0,
      elan: 74.4,
      lift: 79.0,
      outro: 82.0,
      end: 94.8,
      boost: 0.6,
    ),
  ];

  /// Le ballon frappe l'avion deux fois (pan !), puis le brouillard du moment historique couvre l'écran.
  static const _ballHits = [0.6, 1.45];
  static const _fogIn = 1.6, _fogOut = 9.0;

  /// Le message du redécollage, en bandeau, pendant que l'avion prend son élan.
  static const _byeFrom = 73.8, _byeTo = 78.8;

  // Les répliques en lingala du Mondial sont celles du concepteur ; leurs traductions sont à faire valider.
  static const _bLines2026 = [
    SceneLine(
      SceneVoice.pilot,
      'Mesdames et messieurs, un ballon des Léopards vient de nous toucher ! '
      'On descend fêter le Mondial sur le boulevard Triomphal.',
    ),
    SceneLine(SceneVoice.cabin, 'Fimbu Fimbu chicotte !', 'Le fouet, le fouet, la chicotte !'),
    SceneLine(SceneVoice.cabin, 'RDC eloko ya Makasi !', "La RDC, c'est du solide !"),
    SceneLine(
      SceneVoice.street,
      'Mondiale yoooo ! Ezo pese te Solo',
      "Le Mondial, yoooo ! Ce n'est pas donné à tout le monde !",
    ),
    SceneLine(SceneVoice.street, 'Bana mayiii eehhhh ! Bana Leopard Oooooh'),
    SceneLine(SceneVoice.street, 'Yo petit nani muana na yo !', 'Toi, petit, tu es le fils de qui ?!'),
    SceneLine(SceneVoice.bus, 'Tala butu ya Imana ! Face lokola NGIDI'),
    SceneLine(
      SceneVoice.bus,
      'To kende Mondial to beti na CR7 ! To silisi ye carrière.',
      'On va au Mondial, on joue contre CR7 ! On lui a fini sa carrière.',
    ),
    SceneLine(
      SceneVoice.bus,
      'Mais Cipenga aza monstre ! A pesi nga elengi ya Balé',
      'Mais Cipenga est un monstre ! Il m\'a donné le plaisir du but.',
    ),
    SceneLine(
      SceneVoice.cabin,
      'Eeeh Papa, yo ata bale ya mbula obeta te ! Tika biso to sepela.',
      "Eeeh Papa, toi, tu n'as pas marqué un seul but de l'année ! Laisse-nous fêter.",
    ),
    SceneLine(SceneVoice.street, 'Attention, okotuta moto Wewa !', 'Attention, tu vas cogner le Wewa !'),
    SceneLine(
      SceneVoice.pilot,
      'Leopard ba mondialiste, ba voisin bo surveille : Fleuve eza makambu eyaka !',
      'Les Léopards sont mondialistes ! Voisins, surveillez-vous : le Fleuve, ce sont les ennuis qui arrivent !',
      true,
    ),
    SceneLine(
      SceneVoice.pilot,
      'Toleka ! Fimbu… Na bosani ko tuta moto Wewa.',
      "On passe ! La chicotte… J'ai oublié de cogner le Wewa.",
      true,
    ),
  ];

  // Les répliques en lingala de 1990 sont celles du concepteur ; leurs traductions sont à faire valider.
  static const _bLines1990 = [
    SceneLine(
      SceneVoice.pilot,
      "Mesdames et messieurs, l'avion a pris un choc. Tour de Ndjili, ici pilo pilo : je descends !",
    ),
    SceneLine(
      SceneVoice.tower,
      "Négatif, pilo pilo ! La piste est occupée et vous êtes trop loin : vous n'y arriverez pas, ce serait le crash. "
      'Descendez sur le boulevard Lumumba !',
    ),
    SceneLine(
      SceneVoice.pilot,
      'Tozo kita na Boulevard Lumumba ! Malembe malembe…',
      'On descend sur le boulevard Lumumba ! Doucement, doucement…',
    ),
    SceneLine(
      SceneVoice.bus,
      'Oyo nini, Nzambe na nga ! Type K ya mibale',
      "C'est quoi ça, mon Dieu ! Un deuxième Type K !",
    ),
    SceneLine(
      SceneVoice.street,
      'Mboka oyo epumbuaka kaka ndeti avion oyo ! Eza normal te avion akita awa',
      "Dans ce pays, même les avions sautent ! Ce n'est pas normal qu'un avion descende ici.",
    ),
    SceneLine(
      SceneVoice.street,
      'Eeeh muana nga ! Mboka oyo epesa santa kindoki',
      "Eeeh mon enfant ! Ce pays, c'est de la sorcellerie !",
    ),
    SceneLine(SceneVoice.street, 'Eza te !', "Mais non, ce n'est pas ça !"),
    SceneLine(SceneVoice.police, 'Eeeeh ! Jésus Marie Joseph !'),
    SceneLine(
      SceneVoice.cabin,
      'Pilo pilo, kitisa nga awa na 12ème, na tala noko ba biso 🤪😂',
      'Pilo pilo, dépose-moi ici, à la 12e rue, que je rende visite à nos oncles ! 🤣',
    ),
    SceneLine(
      SceneVoice.pilot,
      'Soki oza na problème ya mutu, kende CNPP ! 😂',
      'Si tu as un problème dans la tête, va au CNPP !',
    ),
    SceneLine(SceneVoice.cabin, 'Ba ninga bazo sambela… 🙏', 'Les autres passagers prient…'),
    SceneLine(SceneVoice.pilot, 'Pouf ! Le robot roulage reste en bas. Merci, boulevard Lumumba !'),
  ];

  static const _bLines1963 = [
    SceneLine(
      SceneVoice.pilot,
      "Mesdames et messieurs, l'avion a pris un choc. Je dois le faire descendre immédiatement.",
    ),
    SceneLine(SceneVoice.pilot, "Tour de contrôle, ici pilo pilo ! L'avion est en mauvais état, je descends."),
    SceneLine(
      SceneVoice.tower,
      "Négatif, pilo pilo ! Vous êtes trop loin de Ndjili et la piste est occupée : vous n'y arriverez pas, ce serait le crash. "
      'Descendez sur le boulevard Lumumba !',
    ),
    SceneLine(
      SceneVoice.pilot,
      "Je vais descendre. On n'a pas le choix : il faut prendre l'élan pour remonter, sinon c'est le crash.",
    ),
    SceneLine(
      SceneVoice.cabin,
      'Nous vous demandons de bien vouloir retourner à vos sièges. On va effectuer une descente.',
    ),
    SceneLine(SceneVoice.pilot, 'Attention, le trou !'),
    SceneLine(SceneVoice.cabin, 'Keba 207, Esprit de mort !', "Attention au 207, l'Esprit de mort !"),
    SceneLine(SceneVoice.cabin, 'Attention, tu vas cogner un Wewa !'),
    SceneLine(
      SceneVoice.pilot,
      'Na tuta wewa oyo ! Ba yebaka ko kumba te',
      'Je cogne ce Wewa ! Ils ne savent pas conduire.',
    ),
    SceneLine(SceneVoice.cabin, 'Tuta ye Papa ! Ba wewa pardon', 'Cogne-le, Papa ! Ah, les Wewa, pardon…'),
    SceneLine(
      SceneVoice.street,
      'Oyo avion ! Makambo ya boye, kaka na Kinshasa !',
      "Un avion ! Des choses pareilles, on ne les voit qu'à Kinshasa !",
    ),
    SceneLine(SceneVoice.pilot, "Soyez calmes, je prends l'élan."),
    SceneLine(SceneVoice.pilot, 'Pouf ! On remonte. Merci, boulevard Lumumba !'),
  ];

  static const _bLines1997 = [
    SceneLine(SceneVoice.pilot, 'Ici votre commandant. Un moteur vient de lâcher : je dois descendre tout de suite.'),
    SceneLine(SceneVoice.pilot, "Tour de Ndjili, ici pilo pilo ! Un moteur en panne, je perds de l'altitude."),
    SceneLine(
      SceneVoice.tower,
      'La piste est trop loin pour vous. Descendez vers le boulevard Lumumba, il est juste devant !',
    ),
    SceneLine(SceneVoice.pilot, "J'ai pas le choix. Je rase le boulevard pour reprendre de l'élan, sinon on tombe."),
    SceneLine(SceneVoice.cabin, 'Tout le monde assis, ceintures attachées ! On descend sur la ville.'),
    SceneLine(SceneVoice.cabin, 'Le trou ! Attention au trou !'),
    SceneLine(SceneVoice.cabin, 'Keba 207, Esprit de mort !', "Attention au 207, l'Esprit de mort !"),
    SceneLine(SceneVoice.cabin, 'Pilo pilo, le Wewa ! Tu vas le cogner !'),
    SceneLine(
      SceneVoice.pilot,
      'Na tuta wewa oyo ! Ba yebaka ko kumba te',
      'Je cogne ce Wewa ! Ils ne savent pas conduire.',
    ),
    SceneLine(SceneVoice.cabin, 'Tuta ye Papa ! Ba wewa pardon', 'Cogne-le, Papa ! Ah, les Wewa, pardon…'),
    SceneLine(
      SceneVoice.street,
      'Oyo avion ! Makambo ya boye, kaka na Kinshasa !',
      "Un avion ! Des choses pareilles, on ne les voit qu'à Kinshasa !",
    ),
    SceneLine(SceneVoice.pilot, "Restez calmes. Je prends l'élan… accrochez-vous !"),
    SceneLine(SceneVoice.pilot, 'Pouf ! On vole. Kinshasa, on reviendra par la piste.'),
  ];

  /// La scène attend que rien d'autre ne se passe ; si le ciel ne se calme jamais, elle est abandonnée.
  bool _checkBoulevard(int which, double dt) {
    final calm =
        _zone == null &&
        _onStage == null &&
        card.value == null &&
        turningPoint.value == null &&
        quiz.value == null &&
        meal.value == null &&
        cabin.value == null &&
        _camTalk == null &&
        _maintT < 0 &&
        _straightT < 0 &&
        !_offerPending &&
        t >= _riverUntil + 1 &&
        t >= _volcanoUntil + 4 &&
        year >= stormUntil &&
        !_pickups.any((p) => p.event != null) &&
        (_airT > 6 || _bForce);
    if (!calm) {
      if (!_bForce && (_bWait += dt) > 45) {
        _bWait = 0;
        _seen.add('boulevard $which');
      }
      return false;
    }
    _bForce = false;
    _bWait = 0;
    _bWhich = which;
    _bT = 0;
    _bDist = 0;
    _bLine = -1;
    _bHonks = 0;
    _bCleared = _bLifted = false;
    _bMusic = 0;
    _bHonkAt = -1;
    _bBall = _bToots = 0;
    _bToot = _scene.street + 8;
    // Une seule chanson pendant toute la descente.
    _song('boulevard', loop: true);
    if (_seen.add('boulevard $which') && !_offRecord) Checkpoint.saveSeen(_seen);
    // Rien d'autre à l'écran tant que la scène dure : elle tient la régie.
    _clearStage();
    _onStage = _Cue(() {}, 1e9, hold: true, urgent: true, done: () => _bT < 0);
    _cueLeft = 1e9;
    touchTarget = null;
    _bubbles.clear();
    _birds.clear();
    _hazards.clear();
    _turbUntil = 0;
    _traffic.clear();
    _clouds.removeWhere((c) => c.storm);
    // Le Mondial : le choc viendra du ballon, un instant plus tard.
    if (_mondial) return true;
    // Le choc : l'avion tremble, un moteur crache.
    shake = 0.9;
    flash = 0.35;
    onBuzz?.call(380, 230);
    onSound?.call('choc');
    _burst(
      planeX - planeLength * 0.05,
      planeY + planeLength * 0.05,
      26,
      const [Color(0xFFFFB04A), Color(0xFF3A3A3A), Color(0xFFFF6A3A)],
      speed: 220,
      size: 5,
    );
    return true;
  }

  static double _smooth(double k) {
    k = k.clamp(0.0, 1.0);
    return k * k * (3 - 2 * k);
  }

  /// On avance jusqu'au pare-brise pendant que le commandant annonce la descente (et, au Mondial, à la fin).
  /// Les instruments des pilotes, préparés une fois pour la scène du boulevard.
  CockpitData? _posteScene;

  double get _cockpitZoom {
    if (_bT < 0) return 0;
    final sc = _scene;
    final first = _smooth(math.min((_bT - sc.cockpit) / 1.2, (sc.aerial + 0.4 - _bT) / 1.0));
    if (sc.outro < 0) return first;
    return math.max(first, _smooth(math.min((_bT - sc.outro) / 1.2, (sc.end - 0.2 - _bT) / 1.0)));
  }

  /// La hauteur de l'avion pendant la scène : il tient son cap, descend sur la ville, rase la chaussée,
  /// saute le trou, puis remonte.
  double _boulevardY(double at) {
    final sc = _scene, st = at - sc.street;
    if (_d3 != null) {
      // En 3D, les roues touchent la chaussée : il arrive en pente douce, se pose, roule, puis s'arrache.
      final pose = _h * Boulevard.planeLane - (Avion3D.pret(type, _airline.livery, _coteAvion)?.sol.abs() ?? 9.3) * planeLength / 100;
      if (at >= sc.lift) return pose + (_h * 0.40 - pose) * _smooth((at - sc.lift - 0.2) / 3.6);
      if (st > -1.2) {
        final k = ((st + 1.2) / 7.2).clamp(0.0, 1.0);
        return _h * 0.5 + (pose - _h * 0.5) * (1 - math.pow(1 - k, 2.2)) + (st > 6 ? 0.0012 * _h * math.sin(at * 17) : 0);
      }
    }
    if (at >= sc.lift) return _h * (0.69 - 0.29 * _smooth((at - sc.lift) / 3.8));
    if (st > -1.2) {
      final hole = sc.layout == Boulevard.mondial ? 0.0 : 0.1;
      final hop = math.exp(-math.pow((st - Boulevard.holeAt / Boulevard.speed) / 0.75, 2)) * hole;
      return _h * (0.5 + 0.19 * _smooth((st + 1.2) / 2.8) - hop + 0.005 * math.sin(at * 5));
    }
    if (at >= sc.aerial) return _h * (0.4 + 0.1 * _smooth((at - sc.aerial) / 4.4));
    return _h * (0.4 + 0.014 * math.sin(at * 2.6) + 0.007 * math.sin(at * 7.1));
  }

  void _cruiseBoulevard(double dt) {
    _bT += dt;
    // Pour les essais : aller droit à la rue.
    if (showcase == 'rue' && _bT < _scene.aerial - 1.5) _bT = _scene.aerial - 1.5;
    final sc = _scene, plan = Boulevard.plans[sc.layout];
    final at = _bT, st = at - sc.street;
    _flightT += dt;
    _stageT += dt;
    _airT += dt;
    // La chanson du boulevard joue seule, en boucle ; quand l'avion remonte dans les nuages, elle s'éteint
    // et la chanson du vol repart tout bas, puis grandit.
    if (_bMusic == 0 && _bHonkAt >= 0 && at >= _bHonkAt + 1) {
      _bHonkAt = -1;
      onSwell?.call(momentSongs['boulevard']?.level ?? 0.3, 0.8);
    } else if (_bMusic == 1 && at >= sc.lift + 2.4) {
      _bMusic = 2;
      final key = _francOn ? 'franc' : 'fond';
      _song(key, level: 0.08, loop: _francOn);
    } else if (_bMusic == 2 && at >= sc.lift + 3.6) {
      _bMusic = 3;
      onSwell?.call(momentSongs[_francOn ? 'franc' : 'fond']?.level ?? 0.4, 8);
    }
    if (_bMusic == 3) _fillSilence(dt);
    // La rue défile sous l'avion ; avec l'élan, elle file de plus en plus vite.
    final elan = _smooth((at - sc.elan) / (sc.lift - sc.elan));
    if (st > 0) _bDist += Boulevard.speed * _unit * (1 + sc.boost * elan) * dt;
    groundSpeed = _unit * 490 * (0.8 + type.speed * 0.4) * (1 + 0.6 * elan);
    worldX += groundSpeed * dt;

    // L'avion se pilote seul pendant la scène.
    final target = _boulevardY(at);
    final step = (target - planeY) * math.min(1, dt * 3.4);
    planeY += step;
    planeX += (_w * 0.3 - planeX) * math.min(1, dt * 1.6);
    vy = vx = 0;
    final shaken = at < sc.aerial ? 0.03 * math.sin(at * 9) : 0.0;
    pitch += ((step / dt / _h * 0.9).clamp(-0.3, 0.3) + shaken - pitch) * math.min(1, dt * 5);
    final wheels = at > sc.aerial + 2.5 && at < sc.lift + 1 ? 1.0 : 0.0;
    gear = (gear + (wheels - gear).sign * dt * 0.8).clamp(0.0, 1.0);
    // Le moteur abîmé fume jusqu'à ce que l'avion reprenne sa vitesse (pas au Mondial : le ballon ne casse rien).
    if (sc.layout != Boulevard.mondial && at < sc.lift && _rng.nextDouble() < dt * 14) {
      _particles.add(
        _Particle(
          planeX - planeLength * 0.08,
          planeY + planeLength * 0.06,
          -_unit * 120,
          -22 * _unit,
          1.3,
          const Color(0xFF4A4444),
          7 * _unit,
          smoke: true,
        ),
      );
    }
    // Le toucher des roues : la gomme fume, l'avion tressaute, puis il roule.
    final touche = _d3 != null && st > 5.4 && at < sc.lift + 0.4;
    if (touche && !_surChaussee) {
      shake = math.max(shake, 0.35);
      onBuzz?.call(120, 160);
      _burst(planeX - planeLength * 0.06, planeY + planeLength * 0.09, 22, const [Color(0xFFD8D8D8), Color(0xFFB8B4AC), Colors.white], speed: 150, size: 6);
    }
    _surChaussee = touche;
    if (!_bCleared && at >= sc.aerial) {
      // Au-dessus de la ville, plus rien à attraper : on regarde.
      _bCleared = true;
      _pickups.removeWhere((p) => p.event == null);
      _yearGates.clear();
    }
    // Le Wewa klaxonne quand l'avion arrive derrière lui, puis en se rabattant.
    if (_bHonks < 3 && st >= plan.honks[_bHonks]) {
      _bHonks++;
      onSound?.call('klaxon');
      if (_bMusic == 0) {
        _bHonkAt = at;
        onSwell?.call(0.08, 0.15);
      }
      // Le troisième coup de klaxon : le chauffeur a vu l'avion, il reste stupéfait.
      _float(
        _bHonks == 3 ? (sc.layout == Boulevard.mondial ? 'Fimbu !' : 'Kokamwa !') : 'Pip pip !',
        Boulevard.wewaX(_w, _unit, st, _bDist - Boulevard.speed * _unit * st, sc.layout),
        _h * 0.72,
        ChachaColors.yellow,
      );
    }
    if (sc.layout == Boulevard.mondial) _mondialBeats(at, st, sc);
    if (!_bLifted && at >= sc.lift) {
      // Pouf : les gaz à fond, l'avion s'arrache du boulevard.
      _bLifted = true;
      _bMusic = 1;
      onSwell?.call(0, 2.4);
      shake = 0.5;
      onBuzz?.call(260, 200);
      _burst(
        planeX - planeLength * 0.4,
        planeY + planeLength * 0.04,
        30,
        const [Colors.white, Color(0xFFD8D8D8), Color(0xFFFFE08A)],
        speed: 240,
        size: 6,
      );
    }
    // Les répliques, l'une après l'autre.
    final lines = sc.lines;
    if (_bLine + 1 < lines.length && at >= sc.lineAt[_bLine + 1]) {
      sceneLine.value = lines[++_bLine];
    } else if (_bLine >= 0 && sceneLine.value != null && at >= sc.lineAt[_bLine] + _bLineFor) {
      sceneLine.value = null;
    }
    if (at < sc.end) return;
    // Le vol reprend : un ciel calme, et des points pour le sang-froid.
    _bT = -1;
    sceneLine.value = null;
    gear = 0;
    score += 300;
    _float('+300 points · sang-froid', planeX, planeY - planeLength * 0.3, ChachaColors.yellow);
    _achieve(Achievement.boulevard);
    _calmUntil = math.max(_calmUntil, t + 14);
    _nextRiver = math.max(_nextRiver, t + 70);
    _nextStraight = math.max(_nextStraight, t + 40);
    // Après l'émotion, on souffle : le repas et les ceintures attendent un peu.
    _nextMeal = math.max(_nextMeal, t + 30);
    _nextBelts = math.max(_nextBelts, t + 25);
    _nextDrinks = math.max(_nextDrinks, t + 30);
    _airT = math.min(_airT, 8);
  }

  /// Le Mondial : les deux coups du ballon sur l'avion, puis, dans la rue, les sifflets et les klaxons des supporters.
  void _mondialBeats(double at, double st, _BScene sc) {
    if (_bBall < _ballHits.length && at >= _ballHits[_bBall]) {
      final hit = _ballAt(_ballHits[_bBall]), first = _bBall == 0;
      _bBall++;
      shake = first ? 0.75 : 0.45;
      flash = first ? 0.3 : 0.15;
      onBuzz?.call(first ? 300 : 160, first ? 220 : 160);
      onSound?.call('choc');
      _float(first ? 'PAN !' : 'pan !', hit.dx, hit.dy - planeLength * 0.18, Colors.white);
      _burst(hit.dx, hit.dy, 16, const [Colors.white, Color(0xFFFFE08A), ChachaColors.sky], speed: 200, size: 4);
    }
    if (st > 0 && at < sc.elan && at >= _bToot) {
      const toots = ['Piiiiip !', 'Pip pip !', 'Fimbu !', 'Piiip piiip !', 'Léopards !', 'Pip pip pip !'];
      const colors = [ChachaColors.yellow, Colors.white, ChachaColors.sky, ChachaColors.red];
      // Un coup sur deux s'entend, sifflet puis klaxon, pour laisser la place aux répliques.
      if (_bToots.isEven) onSound?.call(_bToots % 4 == 0 ? 'sifflet' : 'klaxon');
      _float(
        toots[_bToots % toots.length],
        _w * (0.42 + 0.5 * _rng.nextDouble()),
        _h * (0.6 + 0.16 * _rng.nextDouble()),
        colors[_bToots % colors.length],
      );
      _bToots++;
      _bToot = at + 2.1 + _rng.nextDouble() * 1.3;
    }
  }

  /// Où est le ballon du Mondial à ce moment de la scène : il arrive d'en haut à droite, frappe le nez, rebondit,
  /// retombe sur la queue, puis repart vers la gauche.
  Offset _ballAt(double time) {
    final l = planeLength;
    final start = Offset(_w * 1.08, _h * 0.02), nose = Offset(planeX + l * 0.3, planeY - l * 0.07);
    final tail = Offset(planeX - l * 0.2, planeY - l * 0.1), away = Offset(-_w * 0.12, _h * 0.5);
    if (time < _ballHits[0]) return Offset.lerp(start, nose, math.max(0.0, time) / _ballHits[0])!;
    if (time < _ballHits[1]) {
      final k = (time - _ballHits[0]) / (_ballHits[1] - _ballHits[0]);
      return Offset.lerp(nose, tail, k)!.translate(0, -l * 0.85 * 4 * k * (1 - k));
    }
    final k = (time - _ballHits[1]) / 1.2;
    return Offset.lerp(tail, away, k)!.translate(0, -l * 1.1 * 4 * k * (1 - k));
  }

  final _mTexts = <String, TextPainter>{};

  TextPainter _mText(String text, double size, Color color, {double spacing = 0}) =>
      _mTexts['$text|${size.toStringAsFixed(1)}'] ??= TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w900, letterSpacing: spacing),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();

  /// Le Mondial à l'écran : le ballon et ses traînées, le brouillard et le titre du moment historique,
  /// puis le bandeau du redécollage.
  void _drawMondial(Canvas canvas, Size s) {
    final at = _bT, u = _unit, r = planeLength * 0.07;
    if (at < _ballHits[1] + 1.3) {
      for (var i = 4; i >= 1; i--) {
        canvas.drawCircle(
          _ballAt(at - i * 0.04),
          r * (1 - i * 0.12),
          Paint()..color = Colors.white.withValues(alpha: 0.1 * (5 - i)),
        );
      }
      Scenery.football(canvas, _ballAt(at), r, at * 3);
    }
    for (final hit in _ballHits) {
      final age = at - hit;
      if (age < 0 || age > 0.4) continue;
      canvas.drawCircle(
        _ballAt(hit),
        r * (1.2 + 6 * age),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * u
          ..color = Colors.white.withValues(alpha: 1 - age / 0.4),
      );
    }

    void show(TextPainter tp, Offset centre, double from, double alpha) {
      final k = _smooth((at - from) / 0.8) * alpha;
      if (k <= 0) return;
      final fit = math.min(1.0, _w * 0.9 / tp.width), grow = fit * (1.05 - 0.05 * k);
      canvas.save();
      canvas.translate(centre.dx, centre.dy + 10 * u * (1 - k));
      canvas.scale(grow);
      final box = Rect.fromLTWH(-tp.width / 2, -tp.height / 2, tp.width, tp.height);
      canvas.saveLayer(box.inflate(4), Paint()..color = Colors.white.withValues(alpha: k));
      tp.paint(canvas, box.topLeft);
      canvas.restore();
      canvas.restore();
    }

    // Le brouillard monte, le titre apparaît mot à mot, puis tout se dissipe sur le pare-brise.
    final fog = _smooth((at - _fogIn) / 1.0) * (1 - _smooth((at - _fogOut + 1.1) / 1.1));
    if (fog > 0) {
      canvas.drawRect(Offset.zero & s, Paint()..color = Color.fromRGBO(238, 242, 247, 0.94 * fog));
      for (var i = 0; i < 7; i++) {
        final x = _w * (1.2 - ((at * (0.04 + 0.012 * i) + i * 0.23) % 1.0) * 1.6), y = _h * (0.1 + 0.14 * i);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, y), width: _w * 0.5, height: _h * 0.2),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.55 * fog)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, 30 * u),
        );
      }
      final cy = _h * 0.44;
      final title = _mText('Vous entrez dans un moment historique…', 26 * u, const Color(0xFF0E2340));
      show(_mText('MONDIAL 2026 · RDC', 11 * u, Boulevard.leopards, spacing: 3), Offset(_w / 2, cy - 34 * u), 2.6, fog);
      show(title, Offset(_w / 2, cy), 3.0, fog);
      // Le trait aux couleurs du drapeau s'allonge sous le titre.
      final bar = math.min(title.width, _w * 0.8) * _smooth((at - 3.6) / 0.8);
      if (bar > 0) {
        for (final (i, col) in const [Boulevard.leopards, Color(0xFFF7D618), Color(0xFFCE1021)].indexed) {
          canvas.drawRect(
            Rect.fromLTWH(_w / 2 - bar / 2 + bar * i / 3, cy + 20 * u, bar / 3, 3 * u),
            Paint()..color = col.withValues(alpha: fog),
          );
        }
      }
      show(
        _mText('Les Léopards sont au Mondial : vous devez descendre.', 14 * u, const Color(0xFFB3261E)),
        Offset(_w / 2, cy + 40 * u),
        4.6,
        fog,
      );
    }

    // « C'est l'ambiance du moment » : le bandeau entre par la gauche, sort par la droite.
    final come = _smooth((at - _byeFrom) / 0.6), go = _smooth((at - _byeTo + 0.6) / 0.6);
    if (come > 0 && go < 1) {
      final l1 = _mText("C'est l'ambiance du moment…", 18 * u, Colors.white);
      final l2 = _mText('Nous devons redécoller !', 14 * u, const Color(0xFFF7D618));
      final bw = math.max(l1.width, l2.width) + 44 * u, bh = l1.height + l2.height + 18 * u;
      final x = -bw + (_w / 2 + bw / 2) * come + _w * go, y = _h * 0.18;
      final band = Rect.fromLTWH(x, y, bw, bh);
      canvas.drawRRect(RRect.fromRectAndRadius(band, Radius.circular(8 * u)), Paint()..color = const Color(0xE60B1F3A));
      for (final (i, col) in const [Boulevard.leopards, Color(0xFFF7D618), Color(0xFFCE1021)].indexed) {
        canvas.drawRect(Rect.fromLTWH(x + 8 * u + i * 3 * u, y + 8 * u, 3 * u, bh - 16 * u), Paint()..color = col);
      }
      l1.paint(canvas, Offset(x + 26 * u, y + 8 * u));
      final k = _smooth((at - _byeFrom - 0.6) / 0.5);
      if (k > 0) {
        canvas.saveLayer(band, Paint()..color = Colors.white.withValues(alpha: k));
        l2.paint(canvas, Offset(x + 26 * u + 10 * u * (1 - k), y + 10 * u + l1.height));
        canvas.restore();
      }
    }
  }

  void _drawBoulevard(Canvas canvas, Size s, {required bool front}) {
    final sc = _scene, at = _bT, st = at - sc.street;
    if (st >= 0 && _d3 == null) {
      Boulevard.street(
        canvas,
        s,
        _unit,
        _bDist,
        st,
        t,
        front: front,
        plane: Offset(planeX, planeY),
        planeLength: planeLength,
        // Devant l'avion, les voitures sortent du nuage en douceur.
        fade: front ? (st / 0.9).clamp(0.0, 1.0) : 1,
        drop: (at - sc.lift - 0.3) / 4.4,
        layout: sc.layout,
      );
    }
    if (front) {
      if (sc.layout == Boulevard.mondial) _drawMondial(canvas, s);
      return;
    }
    final above = st >= 0 ? 0.0 : ((at - sc.aerial) / 1.0).clamp(0.0, 1.0);
    if (above > 0) {
      Boulevard.aerial(
        canvas,
        s,
        _unit,
        _smooth((at - sc.aerial - 0.2) / (sc.street - sc.aerial)),
        t,
        above,
        layout: sc.layout,
      );
    }
    // Un nuage bas, le temps de passer de la ville vue de haut à la rue.
    final veil = 1 - (st.abs() / 0.9).clamp(0.0, 1.0);
    if (veil > 0)
      canvas.drawRect(Offset.zero & s, Paint()..color = Color.fromRGBO(244, 247, 250, 0.96 * veil * (2 - veil)));
  }

  // ------------------------------------------------------------- fleuve Congo

  double get _riverFade {
    final age = t - _riverStart, left = _riverUntil - t;
    if (age < 0 || left < -1) return 0;
    return math.min(1.0, math.min(age / 2.5, (left + 1) / 2.5));
  }

  /// Un trou d'air : l'avion descend, le grand fleuve apparaît sous lui. Il faut monter pour ne pas le frôler.
  /// Où l'on survole le fleuve, à tour de rôle : la latitude et la ville la plus proche.
  static const _riverViews = [
    '0° de latitude, sur l\'équateur, près de Mbandaka',
    '0° 31′ de latitude nord, près de Kisangani',
    '4° 19′ de latitude sud, près de Kinshasa',
  ];
  int _riverCount = 0;

  void _updateRiver(double dt, double move) {
    _riverFlow += move;
    final calm =
        phase == FlightPhase.cruising &&
        _zone == null &&
        _indep != 1 &&
        !_boulevardSoon &&
        year >= 1961.5 &&
        _finaleT < 0 &&
        _cues.length <= 2 &&
        _onStage?.story == null &&
        card.value == null &&
        turningPoint.value == null &&
        quiz.value == null &&
        t >= _volcanoUntil + 4 &&
        !_eventSoon;
    if (calm && t >= _nextRiver && t >= _riverUntil) {
      _nextRiver = t + 120 + _rng.nextDouble() * 50;
      _riverStart = t;
      _riverUntil = t + 22;
      final where = _riverViews[_riverCount++ % _riverViews.length];
      onSound?.call('foret');
      _cue(
        () => banner.value = FlightBanner(
          'Le fleuve Congo',
          'Vous êtes à $where. Ce que vous voyez, c\'est le fleuve Congo.',
          color: const Color(0xFF7CC4F2),
          typed: true,
        ),
        10,
        hide: () => banner.value = null,
        first: true,
        still: () => _zone == null,
      );
    }
    if (t >= _riverUntil || phase != FlightPhase.cruising) return;
    final age = t - _riverStart;
    // L'avion descend doucement au-dessus de la forêt, pour voir le fleuve de près (sans toucher l'eau).
    if (age < 4 && _maintT < 0 && planeY < _h * 0.62) planeY = math.min(_h * 0.62, planeY + _h * 0.09 * dt);
    // Près de l'eau, l'avion est lourd : il est attiré vers le bas. Il faut remonter. Toucher l'eau, c'est la fin.
    if (_maintT < 0 && _riverFade > 0.95 && planeY > _h * 0.6) {
      final pres = ((planeY / _h - 0.6) / 0.24).clamp(0.0, 1.0);
      if (invulnerable <= 0) planeY += _h * (0.05 + 0.13 * pres) * dt;
      shake = math.max(shake, 0.12 * pres);
      if (!_waterSaid && pres > 0.25) {
        _waterSaid = true;
        onBuzz?.call(300, 220);
        _float('L\'eau attire l\'avion : monte, vite !', planeX, planeY - 50 * _unit, const Color(0xFF8FE0FF));
      }
      if (planeY > _h * 0.835 && invulnerable <= 0) return _drown();
    } else if (planeY < _h * 0.55) {
      _waterSaid = false;
    }
    // Frôler l'eau : des gerbes d'eau.
    if (planeY > _h * 0.76) {
      if (t >= _riverSprayAt) {
        _riverSprayAt = t + 0.12;
        _particles.add(
          _Particle(
            planeX - planeLength * 0.2 + _rng.nextDouble() * planeLength * 0.3,
            _h * 0.84,
            -60 * _unit,
            -140 * _unit - _rng.nextDouble() * 120 * _unit,
            0.7,
            const Color(0xCCD6E8F2),
            3.5 * _unit,
          ),
        );
      }
    }
  }

  bool _waterSaid = false, _drowned = false;

  /// L'avion a touché le fleuve : une grande gerbe d'eau, il coule. On reprend au dernier point.
  void _drown() {
    _failWhy = 'Tombé dans le fleuve Congo : l\'avion a coulé';
    _drowned = true;
    shake = 1;
    onBuzz?.call(600, 255);
    HapticFeedback.heavyImpact();
    for (var i = 0; i < 4; i++) {
      _burst(planeX + (i - 1.5) * planeLength * 0.25, _h * 0.84, 34, const [Color(0xFFE8F6FF), Color(0xFFA8D4EA), Colors.white], speed: 460, size: 6);
    }
    lives = 0;
    _clearStage(all: true);
    _setPhase(FlightPhase.crashed);
  }

  Offset get _volcanoCrater => Offset(_volcanoX, _h * 1.02 - _w * 0.5 * 0.42);

  // ------------------------------------------------- cabine, repas, argent

  /// L'argent s'affiche en grand : un portefeuille de pilote se compte en centaines de milliers.
  /// L'argent du jeu ne change pas ; l'écran le montre dans la monnaie de l'époque.
  /// En francs, 1 du jeu = 100 F ; en 1967, 1 zaïre vaut 1 000 francs : 1 du jeu = 0,1 Z.
  /// Depuis 1998, 1 du jeu = 5 FC : un pilote qui arrive en 2027 a des dizaines de milliers de francs congolais.
  static double cashScale = 100;
  static double scaleFor(String cur) => switch (cur) {
    'F' => 100,
    'FC' => 5,
    _ => 0.1,
  };
  static String _cash(int v) => _fmt((v * cashScale).round());

  static String _fmt(int v) {
    final s = v.abs().toString();
    final b = StringBuffer(v < 0 ? '-' : '');
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write('\u202f');
      b.write(s[i]);
    }
    return b.toString();
  }

  /// Au sol : on paie les droits d'escale, puis le kérosène qu'on peut se payer.
  void _payStopover() {
    if (_rescue) {
      _fuelTarget = 100;
      _bill = 'Atterrissage d\'urgence : les secours sont gratuits';
      return;
    }
    final cur = currencyAt(year);
    // L'aéroport fait toujours le plein. On paie avec l'argent, puis avec les points ;
    // ce qui manque devient une dette, remboursée ensuite avec l'argent gagné en volant.
    final want = ((100 - fuel) * fuelPrice).round();
    var left = landingFee + want;
    final cash = math.min(math.max(0, money), left);
    money -= cash;
    left -= cash;
    final pts = math.min(score, left);
    score -= pts;
    left -= pts;
    money -= left;
    _fuelTarget = 100;
    _bill = [
      'Droits ${_cash(landingFee)} $cur · kérosène ${_cash(want)} $cur',
      if (pts > 0) '${_fmt(pts)} points convertis',
      if (left > 0) 'dette ${_cash(left)} $cur',
    ].join(' · ');
    _keepMoney();
  }

  void _updateCabin(double dt) {
    // On gagne de l'argent en volant : un peu pour l'avion, un peu par passager.
    _moneyAcc += dt * (9 + passengers / 5);
    if (_moneyAcc >= 1) {
      money += _moneyAcc.floor();
      _flownMoney += _moneyAcc.floor();
      _moneyAcc -= _moneyAcc.floor();
    }
    _watchDebt();
    _fillSilence(dt);
    // Toutes les 45 secondes, on voit ce que le vol a rapporté.
    if (_flownMoney >= 200 && t >= _nextEarnFloat && phase == FlightPhase.cruising) {
      _nextEarnFloat = t + 45;
      _earnFloat(_flownMoney, 'gagnés en vol');
      _flownMoney = 0;
    }
    final cur = currencyAt(year);
    if (cur != _lastCurrency) {
      // Les francs deviennent des zaïres : l'écran montre l'échange, montant contre montant.
      // Puis, en 1998, les zaïres deviennent des francs congolais.
      if ((_lastCurrency == 'F' && cur == 'Z') || cur == 'NZ' || cur == 'FC') {
        moneySwap.value = MoneySwap(
          (money * cashScale).round(),
          (money * scaleFor(cur)).round(),
          from: _lastCurrency,
          to: cur,
        );
      }
      _lastCurrency = cur;
      cashScale = scaleFor(cur);
      // Le changement de billets : la fiche montre le nouveau billet. Quand l'histoire a déjà sa fiche avec le billet
      // (le zaïre en 1967, le nouveau zaïre, le franc congolais), une seule fiche pour ce moment : la sienne.
      final told = historyEvents.any((e) => (e.year - year).abs() < 0.2 && (e.photo?.startsWith('billet') ?? false));
      if (!told) {
        _showCard(
          HistoryEvent(
            year,
            EventKind.life,
            '${year.floor()}',
            'Banque centrale',
            'Place aux ${currencyName(cur)} ($cur)',
            'Ton portefeuille passe en ${currencyName(cur)} : les anciens billets sont échangés contre les nouveaux.',
            photo: switch (cur) {
              'NZ' => 'billetnz',
              'FC' => 'billet1f',
              _ => null,
            },
          ),
          label: 'NOUVELLE MONNAIE',
        );
      }
    }

    final c = cabin.value;
    if (c != null) {
      _cabinT += dt;
      switch (c.mode) {
        case CabinMode.beltsAsk:
          // Le système de sécurité attache les ceintures lui-même : le pilote n'a rien à toucher.
          if (_cabinT > 1.8 && showcase != 'ceintures') fastenBelts();
        case CabinMode.beltsPay:
          // Sans réponse, on paie avec l'argent, sinon avec les points ; sans les deux, c'est le crash.
          if (_cabinT < 2) {
            cabin.value = CabinHud(CabinMode.beltsPay, (_cabinT / 1.4).clamp(0.0, 1.0), c.seats, c.title, c.detail);
          }
          if (autopilot && _cabinT > 1) payBelts(true);
          if (t > _beltsDeadline) {
            if (!payBelts(true) && !payBelts(false)) _beltsCrash();
          }
        case CabinMode.beltsFastening:
          final p = math.min(1.0, _cabinT / 2.2);
          cabin.value = CabinHud(CabinMode.beltsFastening, p, c.seats, c.title, c.detail);
          if (p >= 1) {
            _cabinT = 0;
            cabin.value = CabinHud(
              CabinMode.beltsDone,
              1,
              c.seats,
              'Ceintures attachées',
              'Les ${c.seats} passagers sont bouclés',
            );
          }
        case CabinMode.serving:
          final p = math.min(1.0, _cabinT / 6);
          cabin.value = CabinHud(CabinMode.serving, p, c.seats, c.title, c.detail);
          if (p >= 1 && _snackOnly) {
            _cabinT = 0;
            _snackOnly = false;
            score += 50;
            cabin.value = CabinHud(
              CabinMode.served,
              1,
              c.seats,
              'La collation est servie',
              'Les passagers se reposent',
            );
          } else if (p >= 1) {
            _cabinT = 0;
            score += 100;
            _earn(_sales, 'repas servis à bord');
            cabin.value = CabinHud(
              CabinMode.served,
              1,
              c.seats,
              'Les ${c.seats} passagers sont servis',
              'La cabine te remercie : +${_cash(_sales)} ${currencyAt(year)}',
            );
          }
        case CabinMode.beltsDone:
        case CabinMode.served:
          if (_cabinT > 2.6) cabin.value = null;
      }
    }
    if (_turbulence > 0) {
      _turbulence -= dt;
      if (_rng.nextDouble() < dt * 2.5) shake = math.max(shake, 0.12);
      vy += (_rng.nextDouble() - 0.5) * _h * dt * 3;
    }
    // Le chariot vient de passer : pas de second service tout de suite.
    if (_drinksDue && t < _nextDrinks) _drinksDue = false;
    if (_drinksDue &&
        !duel &&
        !_crowdedYears &&
        _camTalk == null &&
        _zone == null &&
        cabin.value == null &&
        meal.value == null &&
        quiz.value == null &&
        passengers > 0 &&
        !(_nextZone == 0 && _zone == null) &&
        !_waveActive) {
      _drinksDue = false;
      _serveSnack();
    }

    final free =
        _indep != 1 &&
        _quiet &&
        cabin.value == null &&
        quiz.value == null &&
        _zone == null &&
        !_offerPending &&
        passengers > 0;
    if (free && t >= _nextBelts) {
      _askBelts('Turbulences droit devant : la sécurité s\'en charge');
    }
    if (_indep != 1 &&
        !duel &&
        !_katangaWaiting &&
        t >= _nextMeal &&
        _mealTime >= 0 &&
        _mealTime != _mealServed &&
        !_crowdedYears &&
        _turbulence <= 0 &&
        cabin.value == null &&
        meal.value == null &&
        quiz.value == null &&
        _zone == null &&
        !_offerPending &&
        passengers > 0 &&
        (_cues.length <= 2 || t > _nextMeal + 40 && !_cues.any((c) => c.urgent))) {
      // Le repas ne demande pas un ciel vide de messages : il prend sa place dans la file, entre deux fiches.
      // En retard de 40 s (les escales et la cabine bavarde), il passe même si la file est longue.
      _offerMeal();
    }
  }

  /// En 2025 et à la fin du voyage, les fiches se suivent de près : pas de repas.
  /// Des guerres du Shaba à 1983 non plus : le pays est en guerre, puis en crise ; on ne mange pas.
  bool get _crowdedYears => (year >= 2025 && year < 2026) || year >= 2026.45 || (year >= 1977 && year < 1983);

  /// La tour annonce des turbulences : le pilote doit allumer le signal des ceintures.
  void _askBelts(String why, {bool first = false}) {
    if (cabin.value?.mode == CabinMode.beltsAsk || passengers == 0) return;
    // Une seule fois par vol : une fois bouclés, les passagers le restent jusqu'à l'atterrissage.
    if (_beltsFastened || t < _beltsQueuedAt + 90) return;
    _beltsQueuedAt = t;
    _nextBelts = t + 100 + _rng.nextDouble() * 50;
    _cue(
      () {
        // Rien à toucher : la sécurité boucle tout le monde, et un seul message le dit.
        _beltsFastened = true;
        _cabinT = 0;
        // L'intérieur ne se montre qu'une ou deux fois par voyage ; ensuite, le message suffit.
        if (cabinOuverte = _vuesCabine < 2) _vuesCabine++;
        onSound?.call('ceinture');
        cabin.value = CabinHud(
          CabinMode.beltsDone,
          1,
          passengers,
          'Ceintures bouclées',
          'Tous les passagers sont attachés',
        );
      },
      0,
      hold: true,
      done: () => cabin.value == null,
      first: first,
    );
  }

  void fastenBelts() {
    final c = cabin.value;
    if (c == null || c.mode != CabinMode.beltsAsk) return;
    _beltsFastened = true;
    onSound?.call('ceinture');
    _cabinT = 0;
    // Un seul message après le clic : les ceintures sont attachées.
    cabin.value = CabinHud(
      CabinMode.beltsDone,
      1,
      c.seats,
      'Ceintures attachées',
      'Le système de sécurité a bouclé les ${c.seats} passagers',
    );
  }

  static const beltsMoney = 600, beltsPoints = 400;

  /// Payer avec l'argent ([withMoney]) ou avec les points ; faux s'il n'y en a pas assez.
  bool payBelts(bool withMoney) {
    final c = cabin.value;
    if (c == null || c.mode != CabinMode.beltsPay) return false;
    if (withMoney) {
      if (money < beltsMoney) return false;
      money -= beltsMoney;
      _keepMoney();
      _float('−${_cash(beltsMoney)} ${currencyAt(year)}', planeX, planeY - planeLength * 0.3, const Color(0xFFFF8A8A));
    } else {
      if (score < beltsPoints) return false;
      score -= beltsPoints;
      _float('−$beltsPoints points', planeX, planeY - planeLength * 0.3, const Color(0xFFFF8A8A));
    }
    onSound?.call('ceinture');
    _cabinT = 0;
    cabin.value = CabinHud(CabinMode.beltsDone, 1, c.seats, 'Ceintures attachées', 'Le passager est soigné');
    _pushHud();
    return true;
  }

  void _beltsCrash() {
    cabin.value = null;
    lives = 0;
    _failWhy = 'Passager tombé : ceintures non attachées';
    _clearStage(all: true);
    _setPhase(FlightPhase.crashed);
  }

  /// Ceintures pas mises dans les turbulences : des passagers blessés quittent le vol, on les rembourse,
  /// et l'erreur de pilotage coûte aussi du kérosène.
  void _payBelts() {
    if (!_beltPenalty) return;
    _beltPenalty = false;
    final hurt = passengers == 0 ? 0 : math.max(1, math.min(passengers, (passengers * 0.12).round()));
    final refund = math.min(money, hurt * 180);
    passengers -= hurt;
    money -= refund;
    fuel = math.max(3, fuel - 15);
    condition = math.max(0, condition - 10);
    shake = 0.7;
    onBuzz?.call(500, 255);
    HapticFeedback.heavyImpact();
    _keepMoney();
    final cur = currencyAt(year);
    _float('−${_cash(refund)} $cur · −15 % kérosène', planeX, planeY - planeLength * 0.3, const Color(0xFFFF8A8A));
    _queueBanner(
      FlightBanner(
        'Erreur de pilotage : ceintures non attachées',
        '$hurt passager${hurt > 1 ? 's' : ''} blessé${hurt > 1 ? 's quittent' : ' quitte'} le vol · remboursé ${_cash(refund)} $cur · kérosène −15 %',
        color: const Color(0xFFFF7A7A),
      ),
      first: true,
    );
  }

  void _updateMaint(double dt) {
    if (_maintT < 0) return;
    _maintT += dt;
    condition = _maintFrom + (100 - _maintFrom) * math.min(1.0, _maintT / _maintTime);
    maint.value = math.min(1.0, _maintT / _maintTime);
    if (_maintT >= _maintTime) {
      _maintT = -1;
      maint.value = null;
      condition = 100;
      _float('✓ Entretien fait · avion à 100 %', planeX, planeY - planeLength * 0.3, const Color(0xFF8FD0FF));
      _queueBanner(
        FlightBanner(
          'Avion entretenu et renforcé pour ta sécurité',
          'État 100 %, réservoir plein · protection ${(armor * 100).round()} % · chaque choc l\'use un peu',
          color: const Color(0xFF8FD0FF),
        ),
        first: true,
      );
    }
  }

  /// La tour demande le TURBO dans un ciel dégagé : pas d'obstacle, l'avion file droit.
  void _updateStraight(double dt) {
    if (_straightT < 0) {
      if (_takeoffs > 0 &&
          t >= _nextStraight &&
          _airT > 25 &&
          _zone == null &&
          year >= stormUntil &&
          t > _volcanoUntil &&
          _finaleT < 0 &&
          !_boulevardSoon &&
          _cues.length < 2) {
        _straightT = 0;
        _straightHeld = 0;
        _queueBanner(
          const FlightBanner(
            'Ligne droite : TURBO !',
            'Ciel dégagé · maintiens TURBO et garde l\'avion bien droit',
            color: ChachaColors.yellow,
          ),
          first: true,
        );
      }
      return;
    }
    _straightT += dt;
    if (boost && vy.abs() < _h * 0.3) _straightHeld += dt;
    if (_straightT < _straightTime) return;
    _straightT = -1;
    _nextStraight = t + 110 + _rng.nextDouble() * 40;
    if (_straightHeld >= 5) {
      score += 400;
      _confetti();
      _float('+400 points', planeX, planeY - planeLength * 0.3, ChachaColors.yellow);
      _queueBanner(
        const FlightBanner('Ligne droite parfaite', 'TURBO tenu, avion droit · +400 points', color: _peaceGreen),
      );
    } else {
      _queueBanner(
        const FlightBanner('Ligne droite manquée', 'Quand la tour le demande, maintiens TURBO et file droit'),
      );
    }
  }

  /// Une ligne droite est demandée : le bouton TURBO s'allume.
  bool get turboCall => _straightT >= 0;

  void _drawMaint(Canvas canvas) {
    if (_maintT < 0) return;
    final len = planeLength, k = _maintT / _maintTime;
    // Deux passages d'un anneau bleu, de la queue au nez.
    final x = planeX - len * 0.5 + len * ((k * 2) % 1);
    final glow = Paint()
      ..shader = LinearGradient(
        colors: const [Color(0x005AB4FF), Color(0xAA5AB4FF), Color(0x005AB4FF)],
      ).createShader(Rect.fromLTWH(x - 18 * _unit, planeY - len * 0.2, 36 * _unit, len * 0.4));
    canvas.drawRect(Rect.fromLTWH(x - 18 * _unit, planeY - len * 0.2, 36 * _unit, len * 0.4), glow);
    canvas.drawLine(
      Offset(x, planeY - len * 0.17),
      Offset(x, planeY + len * 0.17),
      Paint()
        ..color = const Color(0xFFBFE4FF)
        ..strokeWidth = 2 * _unit,
    );
    // Des étincelles de clé autour de l'avion
    for (var i = 0; i < 5; i++) {
      final a = t * 4 + i * 1.256;
      final p = Offset(planeX + math.cos(a) * len * 0.42, planeY + math.sin(a) * len * 0.14);
      canvas.drawCircle(p, 2.6 * _unit, Paint()..color = const Color(0xFF8FD0FF));
    }
  }

  void _drawFloats(Canvas canvas) {
    for (final f in _floats) {
      final a = (f.$4 / 0.5).clamp(0.0, 1.0);
      final at = Offset(f.$2 - f.$1.width / 2, f.$3);
      if (a >= 1) {
        f.$1.paint(canvas, at);
        continue;
      }
      canvas.saveLayer((at & f.$1.size).inflate(6), Paint()..color = Color.fromRGBO(0, 0, 0, a));
      f.$1.paint(canvas, at);
      canvas.restore();
    }
  }

  bool _drinksDue = false, _snackOnly = false;

  /// Le chariot d'eau ne passe qu'après une guerre, et jamais deux fois à moins de trois minutes d'écart.
  double _nextDrinks = 0;

  /// La collation offerte après une turbulence ou au calme d'une guerre : pas de choix, l'hôtesse passe.
  void _serveSnack({bool quiet = false}) {
    _nextDrinks = t + 200;
    _snackOnly = true;
    _sales = 0;
    _cabinT = 0;
    const plats = ['Mikate et bananes mûres', 'Beignets et arachides', 'Pain et madesu', 'Maïs grillé et safous'];
    cabin.value = CabinHud(
      CabinMode.serving,
      0,
      math.max(1, passengers),
      quiet || _zone != null ? 'Collation pour la cabine' : 'La guerre est finie : une collation',
      'Aujourd\'hui, on a : ${plats[_rng.nextInt(plats.length)].toLowerCase()}',
    );
    _pushHud();
  }

  /// Le chariot change à chaque repas : d'autres plats, dans un autre ordre ;
  /// parfois il y a de tout, parfois on n'a que quelques plats.
  static final _menuRng = math.Random();
  static String? _lastMenu;
  @visibleForTesting
  static List<String> mealMenu() => _mealMenu();
  static List<String> _mealMenu() {
    final r = _menuRng;
    List<String> pick(List<String> from, int min, int max) =>
        ([...from]..shuffle(r)).take(min + r.nextInt(max - min + 1)).toList();
    for (var tries = 0; ; tries++) {
      final full = r.nextDouble() < 0.4;
      final food = [
        ...pick(mealBases, full ? 2 : 1, 3),
        ...pick(mealDishes, full ? 6 : 2, full ? mealDishes.length : 5),
      ]..shuffle(r);
      final key = food.join();
      if (key != _lastMenu && (_lastMenu == null || !_lastMenu!.startsWith(food.take(3).join())) || tries > 8) {
        _lastMenu = key;
        return food;
      }
    }
  }

  /// Les époques où l'on sert à bord : une fois dans les années 70, une fois dans les années 80, une fois en 2026.
  static const _mealTimes = [(1971.0, 1977.0), (1984.0, 1990.0), (2026.0, 2026.45)];
  int get _mealTime => _mealTimes.indexWhere((e) => year >= e.$1 && year < e.$2);

  /// L'époque du dernier repas servi : on ne sert jamais deux fois dans la même.
  int _mealServed = -1;

  void _offerMeal() {
    _mealServed = _mealTime;
    _nextMeal = t + 60;
    final food = _mealMenu();
    final base = food.firstWhere(mealBases.contains), dish = food.firstWhere(mealDishes.contains);
    // Pas de menu à remplir : la caméra montre l'intérieur, l'hôtesse passe avec son chariot.
    _cue(() => serveMeal(base, dish), 0, hold: true, done: () => cabin.value == null);
  }

  /// Le pilote choisit le plat du jour, le même pour tout le monde. Puis le chariot passe dans l'allée.
  void serveMeal(String base, String dish) {
    meal.value = null;
    _achieve(Achievement.crew);
    final served = math.max(1, passengers);
    _sales = served * 60;
    _cabinT = 0;
    cabin.value = CabinHud(
      CabinMode.serving,
      0,
      served,
      'Au menu : ${dish.isEmpty ? base : '$base, $dish'}',
      'L\'hôtesse sert les $served passagers',
    );
    _pushHud();
  }

  int _sales = 0;

  /// « Boko lia te » : le pilote refuse le repas, le menu se ferme et personne ne mange aujourd'hui.
  void refuseMeal() {
    if (meal.value?.canRefuse != true) return;
    meal.value = null;
    _say('Hôtesse', Lingala.bokoliate, 'Aujourd\'hui, les passagers ne mangeront pas.', first: true);
    _pushHud();
  }

  // ------------------------------------------------- avion, missions, quiz

  /// On regarde dans la cabine : trois fois au plus par voyage, à des années d'écart, pour ne pas charger l'écran.
  void _showPlaneCard(String title) {
    _cue(
      () => planeCard.value = PlaneCard(type, type.operator ?? _airline.name, passengers, title),
      3.5,
      hide: () => planeCard.value = null,
    );
  }

  /// Change d'avion (nouvelle époque, ou choix du joueur pendant une escale).
  void changeAircraft(AircraftType t) {
    if (phase != FlightPhase.ground || !t.fliesIn(year) || t == type) return;
    _swapAircraft(t);
    _queueBanner(
      FlightBanner(
        'Nouvel avion · ${t.maker} ${t.name}',
        'En ${year.floor()}, ${type.operator ?? _airline.name} vole en ${t.maker} ${t.name} · ${t.seats} places',
        color: ChachaColors.skyLight,
      ),
      seconds: 5,
    );
  }

  /// L'avion de la compagnie s'il vole encore cette année-là, sinon celui de l'époque le plus proche en taille.
  AircraftType _planeFor(AirlineEra a) {
    final flag = aircraftById(a.flagship);
    if (flag.fliesIn(year)) return flag;
    final open = aircraftTypes.where((x) => x.fliesIn(year)).toList();
    if (open.isEmpty) return type;
    open.sort((x, y) => (x.seats - type.seats).abs().compareTo((y.seats - type.seats).abs()));
    return open.first;
  }

  /// L'avion de l'époque arrive : le message et le nouvel avion paraissent ensemble.
  bool _planeDue = false;
  void _changeAircraft(AircraftType t) {
    _planeDue = true;
    _cue(
      () {
        _planeDue = false;
        _swapAircraft(t);
        banner.value = FlightBanner(
          'Nouvel avion · ${t.maker} ${t.name}',
          'En ${year.floor()}, ${type.operator ?? _airline.name} vole en ${t.maker} ${t.name} · ${t.seats} places',
          color: ChachaColors.skyLight,
        );
      },
      5,
      hide: () => banner.value = null,
      first: true,
    );
  }

  void _swapAircraft(AircraftType t) {
    type = t;
    passengers = math.min(passengers, t.seats);
    flash = math.max(flash, 0.5);
    // Le ciel ralentit un instant : on voit le nouvel avion arriver.
    if (phase == FlightPhase.cruising) slowMo = math.max(slowMo, 2.5);
    if (phase == FlightPhase.ground) _pushStopover();
  }

  /// Les villes difficiles de chaque époque, où les passagers doivent arriver quand même.
  (Airport, String)? _hardCity() {
    Airport city(String name) => airports.firstWhere((a) => a.city == name);
    if (year >= 2016.6 && year < 2017.9) return (city('Kananga'), 'Kasaï : violences de Kamuina Nsapu');
    if (year >= 2007.0 && year < 2008.5) return (city('Matadi'), 'Bas-Congo : affrontements de Bundu dia Kongo');
    if ((year >= 2002.0 && year < 2002.6) || (year >= 2021.4 && year < 2021.7)) {
      return (city('Goma'), 'Goma : le Nyiragongo en éruption');
    }
    if ((year >= 2012.88 && year < 2013.9) || (year >= 2021.9 && year < 2025.08)) {
      return (city('Goma'), 'Goma : la guerre est proche');
    }
    return null;
  }

  void _checkMission() {
    final m = mission.value;
    // Plus de mission pour la fin du voyage : ceux qui sont à bord vont jusqu'à Kinshasa.
    if (_lastLeg && m != null && phase == FlightPhase.cruising && !_offerPending) mission.value = null;
    // En duel, pas de mission : on court, on ne fait pas le taxi.
    if (year < 1962 || duel || _lastLeg || !_offerCalm || _offerPending || !_calmForStop) return;
    if (m == null) {
      // Pas d'escale juste avant un grand tournant (Mobutu, le Zaïre…) : on le vit en vol, puis on descend.
      // Le repas est servi d'abord : une mission attend jusqu'à 30 s qu'il trouve sa place.
      final mealFirst = t >= _nextMeal && t < _nextMeal + 30 && passengers > 0;
      if (t < _nextMission || _bigSoon || t - _storySongAt < 40 || mealFirst) return;
      final open = [
        for (final a in airports)
          if (a.openAt(year)) a,
      ];
      final hard = _hardCity();
      final to = hard?.$1 ?? open[_rng.nextInt(open.length)];
      var from = open[_rng.nextInt(open.length)];
      while (from == to) {
        from = open[_rng.nextInt(open.length)];
      }
      final room = type.seats - passengers;
      if (room < 10) {
        _nextMission = t + 20;
        return;
      }
      final count = math.max(8, (room * (0.4 + _rng.nextDouble() * 0.5)).round());
      final next = Mission(from, to, count, hard?.$2 ?? '');
      mission.value = next;
      _missionShownAt = t;
      _airport = from;
      _stopPurpose = 1;
      _openOffer(
        Lingala.mbote,
        'Mission : $count passagers attendent à ${from.cityAt(year)}. Destination : ${to.cityAt(year)}.',
        from.cityAt(year),
      );
    } else if (m.boarded && t - _missionSince > 22) {
      _airport = m.to;
      _stopPurpose = 2;
      _gusty = m.why.isNotEmpty;
      _openOffer(
        m.why.isNotEmpty ? Lingala.keba : Lingala.tokende,
        m.why.isNotEmpty
            ? 'Approche de ${m.to.cityAt(year)}. ${m.why}. Tes passagers comptent sur toi.'
            : 'Approche de ${m.to.cityAt(year)} : tes ${m.count} passagers arrivent.',
        m.to.cityAt(year),
      );
    } else if (!m.boarded && t >= _nextOffer) {
      _airport = m.from;
      _stopPurpose = 1;
      _openOffer(
        Lingala.mbote,
        'Les ${m.count} passagers attendent toujours à ${m.from.cityAt(year)}.',
        m.from.cityAt(year),
      );
    }
  }

  void _openOffer(String lingala, String french, String city) {
    _lastStopAt = t;
    _offerPending = true;
    _offerAt = t;
    _nextKit = math.max(_nextKit, t + 15);
    _say('Tour de $city', lingala, french, offer: city, seconds: 18, first: true);
  }

  /// Les animaux déjà vus par le hublot : leurs questions « vrai ou faux » peuvent venir.
  final _windowShown = <WindowAnimal>{};

  @visibleForTesting
  void sawThroughWindow(WindowAnimal a) => _windowShown.add(a);

  /// Une question sur le Congo, dans un moment calme : jamais deux fois la même pendant un vol.
  bool _askCongo() {
    final bank = [
      for (final q in congoQuizzes)
        if (q.from <= year && !_askedQuiz.contains(q.question)) q,
    ];
    if (bank.isEmpty) return false;
    // D'abord les plus proches de l'année qu'on vit.
    bank.sort((a, b) => b.from.compareTo(a.from));
    final q = bank[_rng.nextInt(math.min(8, bank.length))];
    _askedQuiz.add(q.question);
    _nextCongo = t + 70;
    _nextQuiz = math.max(_nextQuiz, t + 40);
    final options = [...q.options]..shuffle(_rng);
    _postQuiz(
      Quiz(q.question, options, options.indexOf(q.options.first), null, why: q.why, header: 'CONNAIS-TU LE CONGO ? · GAGNE DU KÉROSÈNE ET DE L\'ARGENT'),
      fuelCall: false,
    );
    return true;
  }

  double _nextCongo = 75;

  void _askQuiz() {
    // Un animal vu par le hublot : de temps en temps, une question sur lui plutôt que sur l'histoire.
    final nature = [
      for (final n in natureQuizzes)
        if (_windowShown.contains(n.animal) && !_askedQuiz.contains(n.question)) n,
    ];
    // Une question sur l'année qu'on vit, jamais sur un moment déjà loin : en 1976, on ne reparle pas d'Ali.
    final past = [
      for (final e in historyEvents)
        if (e.year.floor() == year.floor() &&
            e.year < year &&
            !e.war &&
            _told.contains(e.title) &&
            !_askedQuiz.contains(e.title))
          e,
    ];
    if (nature.isNotEmpty && (past.isEmpty || _rng.nextDouble() < 0.4)) {
      final n = nature[_rng.nextInt(nature.length)];
      _askedQuiz.add(n.question);
      _quizCount++;
      _nextQuiz = t + 70;
      _quizWait = 0;
      return _postQuiz(Quiz(n.question, const ['Vrai', 'Faux'], n.isTrue ? 0 : 1, null, why: n.why));
    }
    if (past.isEmpty) return;
    _quizCount++;
    _nextQuiz = t + 70;
    _quizWait = 0;
    final e = past[_rng.nextInt(past.length)];
    _askedQuiz.add(e.title);
    // L'année en cours se lit sur l'écran : on demande donc ce qui s'est passé, pas en quelle année.
    final others = [
      for (final o in historyEvents)
        if (o.title != e.title && (o.year - e.year).abs() > 2) o,
    ]..shuffle(_rng);
    final options = [e.title, others[0].title, others[1].title]..shuffle(_rng);
    final on = RegExp(r'^\d').hasMatch(e.date) ? 'le' : (e.date.startsWith('années') ? 'dans les' : 'en');
    final question = 'Que s\'est-il passé $on ${e.date} ?';
    _postQuiz(Quiz(question, options, options.indexOf(e.title), e));
  }

  void _postQuiz(Quiz q, {bool fuelCall = true}) {
    final e = q.event;
    // Le kérosène ne peut pas attendre : la question passe juste après le message en cours.
    _cue(
      () {
        // La file a tout retardé : le moment est trop loin, la question tombe.
        if (e != null && year - e.year > 1.1) return;
        _quizWait = 0;
        quiz.value = q;
        _pushHud();
      },
      0,
      hold: true,
      done: () => quiz.value == null,
      first: true,
    );
    // Pendant une attaque, la question suffit : la tour se tait.
    if (_zone != null || !fuelCall) return;
    _say('Tour de contrôle', Lingala.mafuta, 'Plus de kérosène ! Réponds juste et un ravitaillement arrive.');
    final say = _cues.removeLast();
    _cues.insert(0, say);
  }

  /// Les questions du vol : combien posées, combien réussies. Le bilan félicite celui qui répond bien, même tombé.
  int quizAsked = 0, quizRight = 0;

  void answerQuiz(int i) {
    final q = quiz.value;
    if (q == null) return;
    quiz.value = null;
    quizAsked++;
    if (i == q.answer) {
      quizRight++;
      _addFuel(55);
      score += 150;
      _earn(quizMoney, 'bonne réponse');
      _confetti();
      _achieve(Achievement.quiz);
      if (q.event case final e? when e.song != null && e.year.floor() == year.floor()) _song(e.song!);
      _queueBanner(
        FlightBanner(
          'Bonne réponse !',
          '« ${q.options[q.answer]} »${q.why == null ? '' : ' · ${q.why}'} · +55 % de kérosène · +${_cash(quizMoney)} ${currencyAt(year)}',
          color: _peaceGreen,
        ),
        first: true,
        seconds: q.why == null ? 3 : 6.5,
      );
    } else {
      _addFuel(15);
      _queueBanner(
        FlightBanner(
          'Raté !',
          'C\'était « ${q.options[q.answer]} »${q.why == null ? '' : ' · ${q.why}'} · +15 % de kérosène',
          color: ChachaColors.red,
        ),
        first: true,
        seconds: q.why == null ? 3 : 6.5,
      );
      _nextFuelAlert = 0;
    }
    _pushHud();
  }

  // ------------------------------------------------------ zones de turbulence

  void _saveCheckpoint(double y) {
    final cp = Checkpoint(y, score, medals, money: money, seconds: _flightT, airport: _airport?.city);
    checkpoint.value = cp;
    if (!_offRecord) cp.save();
  }

  void _checkDecade() {
    final d = (year / 10).floor();
    if (d == _decade) return;
    _decade = d;
    _saveCheckpoint(year);
  }

  /// Une zone compte trois fois plus de vagues que son nombre d'avions au plus fort :
  /// on la traverse longtemps, un ou deux avions d'abord, puis de plus en plus.
  int _wavesOf(WarZone z) => z.part?.to ?? z.waves * 3;

  /// Combien d'avions de chasse dans la vague [k] (de 1 au total).
  /// La crise monte, culmine au milieu de la zone, puis retombe : peu d'avions au début et à la fin.
  int _jetsIn(WarZone z, int k) =>
      z.part != null && k <= 3 ? k + 1 : 1 + (z.waves * math.sin(math.pi * k / (_wavesOf(z) + 1))).round();

  /// Le cœur de la crise : le tiers du milieu des vagues.
  bool _peakWave(WarZone z, int k) => k > _wavesOf(z) / 3 && k <= _wavesOf(z) * 2 / 3 + 0.5;

  void _checkZone() {
    if (_zone != null || _nextZone >= warZones.length) return;
    final ahead = warZones[_nextZone];
    // La tour prévient de loin : la zone se voit venir, les ceintures s'attachent avant d'y entrer.
    if (_warnedZone < _nextZone + 1 && year >= ahead.from - 0.7 && year < ahead.to) {
      _warnedZone = _nextZone + 1;
      _zoneWarnT = t;
      // L'annonce passe avant tout le reste : elle doit arriver avant la zone. La musique se tait, le suspense monte.
      _hush();
      onSuspense?.call(true);
      // Les nuages noirs passent avant les avions.
      _stormWall();
      if (passengers > 0 && _nextZone > 0) _askBelts('La guerre approche : la sécurité s\'en charge');
    }
    // On entre dans la zone quelques secondes après l'annonce, le temps d'attacher les ceintures.
    if (year < ahead.from || t < _zoneWarnT + (_nextZone == 0 ? 3 : 9)) return;
    final z = warZones[_nextZone++];
    _zone = z;
    final waves = _wavesOf(z);
    final span = (z.to - z.from) / waves;
    // En reprenant au milieu d'une zone, les vagues déjà passées comptent.
    _wavesCleared = _wave = ((year - z.from) / span).floor().clamp(0, waves - 1);
    year = math.max(year, z.from);
    _zoneT = (year - z.from) / (z.to - z.from) * _zoneBudget(z);
    _partSaid = _justRead = false;
    _chaptersTold = _wavesCleared;
    _waveActive = false;
    // On lit l'annonce et la fiche ; les premiers avions arrivent juste après.
    _waveDelay = 1.5;
    _saveCheckpoint(math.max(year, z.from + span * _wavesCleared));
    shake = 0.35;
    // Repris au milieu d'une zone, ou arrivé sans prévenir : on prévient maintenant.
    if (_warnedZone < _nextZone) {
      _warnedZone = _nextZone;
      if (passengers > 0) _askBelts('La guerre approche : la sécurité s\'en charge');
    }
    _stageT = 0;
    _hush();
    onSuspense?.call(true);
    _payBelts();
    // L'avion s'arrête : le nom de la guerre, qui l'a faite. On le lit une fois, puis on se bat.
    final why = historyEvents.where((e) => e.war && z.contains(e.year) && e.title != z.part?.name).firstOrNull;
    // Repris en 2001 au milieu de la guerre de 1998 (le vol est parti après son début) : on n'y « entre » pas,
    // elle continue. On dit l'année où l'on reprend ; la fiche de son début (2 août 1998) appartient à 1998.
    if ((startYear ?? 0) > z.from + 0.02) {
      _pause(
        StagePause(
          'ÉTAPE ${_stageNumber(z)} · MOMENT DE GUERRE',
          'La guerre continue : ${z.name}',
          'Reprise en ${year.floor()}. Commencée en ${z.from.floor()}, elle n\'est pas finie. '
              'Ça va secouer : esquive les avions de chasse et leurs missiles.',
          war: true,
        ),
      );
      return;
    }
    _pause(
      StagePause(
        'ÉTAPE ${_stageNumber(z)} · MOMENT DE GUERRE',
        'Le Congo entre dans : ${z.name}',
        '${why == null ? '' : '${why.date} · '}${z.intro ?? '${z.place}.'} Ça va secouer : esquive les avions de chasse et leurs missiles.',
        war: true,
      ),
    );
  }

  void _updateZone(double dt) {
    final z = _zone!;
    final waves = _wavesOf(z);
    // Les années avancent avec le temps, pas avec les vagues : une zone dure au plus cinq minutes.
    final budget = _zoneBudget(z);
    // Dans une guerre aussi, une fiche en retard fait attendre les années.
    // Toutes les vagues sont passées : on ne traîne plus dans la zone.
    if (!_storyLate && t >= _eraCalm)
      _zoneT += dt * _calendarBoost * (_wavesCleared >= waves ? (z.part != null ? 4 : (_storyHeld ? 1 : 5)) : 1);
    year = math.max(year, z.from + (z.to - z.from) * math.min(1, _zoneT / budget));
    if (_waveActive) {
      if (_jets.isEmpty) {
        _waveActive = false;
        _wavesCleared++;
        score += 100 * _wavesCleared;
        // On s'en est sorti : quelques secondes pour souffler avant d'entendre parler de la guerre suivante.
        _waveDelay = z.part != null && _wavesCleared + 1 == z.part!.from ? 5.5 : 2.2;
      }
    } else {
      _waveDelay -= dt;
      if (_zoneT >= budget) return _exitZone();
      // Les avions de chasse viennent avec « La guerre arrive » ; seul un moment qui attend le joueur
      // (une question, les ceintures) les retient.
      if (_waveDelay > 0 || (_onStage?.hold ?? false) || _eraPending || t < _eraCalm) return;
      if (_partIntro case final intro?) {
        // Les passagers ont fini de parler, plus rien à l'écran depuis un moment : l'étape suivante peut s'annoncer.
        if (_camTalk != null || _onStage != null || _cues.isNotEmpty || _cueGap > 0) return;
        if (!autopilot && (t < _pauseClosedAt + 10 || t < _stageBusyAt + 4)) return;
        _partIntro = null;
        _stormWall();
        _pause(intro);
        _waveDelay = 1.5;
        return;
      }
      // Une crise dans la crise s'annonce : son nom, sa fiche, et seulement après ses avions.
      final part = z.part;
      if (part != null && !_partSaid && _wavesCleared + 1 == part.from) {
        // Le ciel s'est vidé : on attend que plus rien ne parle avant de dire bravo.
        if (_onStage != null || _camTalk != null) return;
        _partSaid = true;
        _earnStage();
        score += 300;
        _confetti();
        HistoryEvent? why;
        if (_nextEvent < historyEvents.length && historyEvents[_nextEvent].title == part.name) {
          why = historyEvents[_nextEvent++];
        }
        // L'étape finie : la foule acclame, puis on annonce la suivante.
        final won = _whyOf(z);
        _pause(
          StagePause(
            'BRAVO · ÉTAPE ${_stageNumber(z)} RÉUSSIE',
            '${z.name} : c\'est fini',
            '${won?.text ?? ''} ${z.peaceText}'.trim(),
            people: [?won],
            acclaim: true,
          ),
        );
        // Les passagers respirent, seuls à l'écran ; l'étape suivante attend qu'ils aient fini.
        if (!_camClosed && passengers > 0) _converse(independenceCameraTalk, first: true);
        // Repris après son début (en 1961, le Sud-Kasaï d'août 1960 est déjà derrière) : on n'y entre pas, elle continue.
        final began = historyEvents.where((e) => e.title == part.name).firstOrNull?.year ?? z.from;
        _partIntro = StagePause(
          'ÉTAPE ${_stageNumber(z) + 1} · MOMENT DE GUERRE',
          why == null ? 'La guerre continue : ${part.name}' : 'Le Congo entre dans : ${part.name}',
          why == null
              ? 'Commencée en ${began.floor()}, elle n\'est pas finie : ${part.place}. Ça va secouer encore : garde les yeux sur le ciel.'
              : '${why.date} · ${part.place}. Ça va secouer encore : garde les yeux sur le ciel.',
          war: true,
        );
        return;
      }
      // Une étape de l'histoire (la médiation, le refus…) : le jeu s'arrête le temps de la lire, puis la guerre reprend.
      final chapter = z.chapters.where((c) => c.after == _wavesCleared && c.after > _chaptersTold).firstOrNull;
      if (chapter != null && _wavesCleared < waves) {
        if (_onStage != null || _camTalk != null || card.value != null) return;
        if (chapter.song != null && (_maintT >= 0 || maint.value != null)) return;
        _chaptersTold = chapter.after;
        if (chapter.song != null && !_duel) {
          // Une étape avec sa chanson : la grande fiche, comme un hommage, pendant que la chanson joue.
          // Elle attend la fin d'un entretien en vol : rien ne passe devant la photo.
          _song(chapter.song!);
          _pause(
            StagePause(
              '${Lingala.boyebiKe} · ${chapter.date}',
              chapter.title,
              chapter.text,
              tribute: HistoryEvent(
                year,
                EventKind.life,
                chapter.date,
                chapter.city,
                chapter.title,
                chapter.text,
                photo: chapter.photo,
                medal: '${Lingala.boyebiKe} · la négociation',
              ),
            ),
          );
          _waveDelay = 1.5;
          _justRead = true;
          return;
        }
        _pause(
          StagePause(
            '${Lingala.boyebiKe} · ${chapter.date}',
            chapter.title,
            chapter.text,
            people: [
              if (chapter.photo != null)
                HistoryEvent(
                  year,
                  EventKind.life,
                  chapter.date,
                  '',
                  chapter.title,
                  '',
                  photo: chapter.photo,
                  medal: chapter.face,
                ),
            ],
          ),
        );
        _waveDelay = 1.5;
        _justRead = true;
        return;
      }
      // Une photo et sa description passent d'abord : on lit, on comprend, puis les avions arrivent aussitôt.
      final reading =
          card.value != null ||
          _onStage?.story != null ||
          _cues.any((c) => historyEvents.any((e) => e.war && e.year == c.story && z.contains(e.year)));
      if (reading) _justRead = true;
      final busy = reading || _onStage != null || cabin.value != null;
      // Un dialogue commencé dans la cabine va jusqu'au bout : les avions attendent qu'il soit fini.
      if (busy && (_waveHold += dt) < (reading || _camTalk != null ? 40 : 10)) return;
      _waveHold = 0;
      // Chaque vague a son moment dans la zone ; les dernières secondes restent calmes.
      // Pas de temps mort : les premières vagues s'enchaînent, les autres viennent après un court répit.
      final chained = part != null && _wavesCleared + 1 < part.from;
      if (_wavesCleared < waves &&
          (_justRead || chained || _waveDelay <= -4 || _zoneT >= budget * 0.85 * _wavesCleared / waves)) {
        _justRead = false;
        _launchWave();
      }
    }
  }

  double _waveHold = 0;
  bool _partSaid = false, _justRead = false;

  /// Les étapes racontées dans la zone : toutes celles d'avant la vague [_chaptersTold] sont passées.
  int _chaptersTold = 0;

  /// Le hasard de ce qui se voit seulement : jamais celui du ciel, qui doit rester le même pour deux joueurs en duel.
  final _decor = math.Random();

  /// Les avions de chasse de l'époque : chaque guerre a les siens.
  String _chasseurs() {
    final l = year < 1967
        ? const ['magister', 'magister', 'mirage']
        : year < 1990
        ? const ['mirage', 'mig21', 'magister']
        : year < 2010
        ? const ['mig21', 'su25', 'mirage']
        : const ['su25', 'chasseur', 'mig21'];
    return l[_decor.nextInt(l.length)];
  }

  void _launchWave() {
    _wave = _wavesCleared + 1;
    _waveActive = true;
    // La louange vient avec les premiers avions de chasse, pas avant.
    if (_wavesCleared == 0 || _peakWave(_zone!, _wave)) _comfort();
    final all = _wavesOf(_zone!);
    if (_kitZones.contains(_zone!.from) && (_wave == (all / 3).round() || _wave == (all * 2 / 3).round())) {
      _spawnKit();
    }
    final jets = _jetsIn(_zone!, _wave);
    final sub = _zone!.part;
    final part = sub != null && _wave >= sub.from && _wave <= sub.to;
    // Le Katanga frappe fort dès sa troisième vague, le Sud-Kasaï aussi : chasseurs qui tirent, hélicoptère, missiles.
    final strong = sub != null && (_wave == 3 || part);
    // Six couloirs : deux avions qui se suivent ne prennent jamais le même.
    final lanes = [for (var i = 0; i < 6; i++) _h * (0.17 + i * 0.13)];
    var last = -1, before = -1;
    for (var i = 0; i < jets; i++) {
      int lane;
      do {
        lane = _rng.nextInt(lanes.length);
      } while (lane == last || lane == before);
      before = last;
      last = lane;
      // Dès la troisième vague, certains avions dérivent vers toi.
      final drift = jets >= (_level > 0.5 ? 2 : 3) && _rng.nextBool()
          ? ((planeY - lanes[lane]) * 0.22).clamp(-_h * 0.12, _h * 0.12)
          : 0.0;
      // Les trois premiers arrivent presque ensemble ; les suivants derrière.
      final wait = i < 3 ? i * 0.12 : 0.9 + (i - 3) * 0.7;
      // Certains foncent, d'autres traînent : on ne devine pas le rythme d'avance.
      final pace = const [0.6, 0.8, 1.0, 1.0, 1.15, 1.3][_rng.nextInt(6)];
      _jets.add(
        _Jet(_w + _jetLength, lanes[lane], wait, _unit * (480 + 60 * jets + 140 * _level) * pace, drift, part: part, modele: _chasseurs()),
      );
    }
    // Dès la deuxième vague, un chasseur s'arrête devant toi et tire ; au cœur de la crise,
    // un hélicoptère de combat se tient au-dessus et tire aussi.
    final lastWait = jets < 3 ? 0.4 : 0.9 + (jets - 3) * 0.7;
    if (_wave >= 2 && (strong || (!part && (_wave.isEven || _rng.nextDouble() < 0.4)))) {
      _jets.add(
        _Jet(
          _w + _jetLength,
          lanes[_rng.nextInt(lanes.length)],
          lastWait + 1.2,
          _unit * 520,
          0,
          modele: _chasseurs(),
          shots: 2 + (_wave >= 4 ? _rng.nextInt(_level > 0.5 ? 3 : 2) : 0),
          stopX: _w * (0.68 + _rng.nextDouble() * 0.12),
        ),
      );
    }
    if (strong
        ? (_wave == 3 || _wave.isEven)
        : ((_peakWave(_zone!, _wave) || (_wave >= 3 && _rng.nextDouble() < 0.4)) && !part)) {
      _jets.add(
        _Jet(
          _w + _jetLength,
          _h * 0.14,
          lastWait + 2.6,
          _unit * 300,
          0,
          heli: true,
          shots: 2 + _rng.nextInt(2),
          stopX: _w * (0.55 + _rng.nextDouble() * 0.15),
        ),
      );
    }
    // Dès la deuxième vague, des missiles filent vers l'avion entre les avions de chasse.
    if (_wave == (_wavesOf(_zone!) / 3).floor() + 1) {
      _queueBanner(
        const FlightBanner('Le cœur de la crise', 'Les combats redoublent · tiens bon', color: _warRed),
        first: true,
      );
    } else if (_wave == (_wavesOf(_zone!) * 2 / 3).floor() + 1) {
      _queueBanner(
        const FlightBanner(
          'La crise faiblit',
          'Moins d\'avions de chasse · la sortie approche',
          color: ChachaColors.yellow,
        ),
        first: true,
      );
    }
    // Dès la deuxième vague, un missile guidé cherche l'avion ; plus tard, des roquettes partent par salves de trois.
    if (_wave >= 2 && !part) {
      final y = _h * (0.2 + _rng.nextDouble() * 0.6);
      _jets.add(_Jet(_w + _jetLength, y, lastWait + 2.2, _unit * (330 + 70 * _level), 0, missile: true, guide: true)..warn = 1.4);
    }
    if (_wave >= 3 && _wave.isOdd && !part) {
      final y = planeY.clamp(_h * 0.25, _h * 0.75);
      for (var i = 0; i < 3; i++) {
        _jets.add(
          _Jet(_w + _jetLength, y + (i - 1) * _h * 0.13, lastWait + 4.6 + i * 0.22, _unit * (560 + 120 * _level), 0, missile: true, roquette: true)..warn = 1.1,
        );
      }
    }
    // Une guerre plus dure (l'AFDL) : des missiles dès la deuxième vague, deux au cœur de la crise.
    final fierce = _zone!.fierce && (_wave >= 2 || _zone!.barrage);
    if (strong || fierce || _peakWave(_zone!, _wave)) {
      // Un message vient de s'afficher : les missiles attendent qu'on ait eu le temps de le lire.
      final lead = _onStage != null || _cues.isNotEmpty ? 3.0 : 1.0;
      final missiles =
          1 +
          (_level > 0.5 && _wave.isEven ? 1 : 0) +
          (fierce && _peakWave(_zone!, _wave) ? 1 : 0) +
          // Le Shaba : des missiles sans répit, deux de plus à chaque vague, trois au cœur.
          (_zone!.barrage ? (_peakWave(_zone!, _wave) ? 3 : 2) : 0);
      for (var i = 0; i < missiles; i++) {
        final y = _h * (0.18 + _rng.nextDouble() * 0.64);
        _jets.add(
          _Jet(
            _w + _jetLength,
            y,
            lead + i * 1.8 + _rng.nextDouble() * 0.4,
            // Certains missiles traînent, d'autres foncent.
            _unit * (700 + 180 * _level) * const [0.7, 1.0, 1.3][_rng.nextInt(3)],
            ((planeY - y) * 0.35).clamp(-_h * 0.2, _h * 0.2),
            missile: true,
          )..warn = 1.3,
        );
      }
    }
    _pushHud();
  }

  /// Ce qui a déclenché cette guerre : sa date à l'entrée, son histoire et son visage à la fin.
  HistoryEvent? _whyOf(WarZone z) =>
      historyEvents.where((e) => e.war && z.contains(e.year) && e.title != z.part?.name).firstOrNull;

  void _exitZone() {
    final z = _zone!;
    year = math.max(year, z.to);
    _report('stage', '${z.name} · ${_clock(_stageT)}');
    _earnStage();
    _stageT = 0;
    _zone = null;
    onSuspense?.call(false);
    _waveActive = false;
    lives = math.min(_maxLives, lives + 1);
    score += 500;
    _calmUntil = t + 16;
    _dance = 4;
    flash = 0.5;
    _peace = 7;
    _confetti();
    _saveCheckpoint(z.to);
    // La guerre finie, pas de chariot d'eau et de café : la fête suffit.
    final part = z.part;
    final done = part == null ? _stageNumber(z) : _stageNumber(z) + 1;
    final won = part == null ? _whyOf(z) : historyEvents.where((e) => e.title == part.name).firstOrNull;
    _pause(
      StagePause(
        'BRAVO · ÉTAPE $done RÉUSSIE',
        '${part?.name ?? z.name} : c\'est fini',
        '${won?.text ?? ''} ${part?.end ?? z.peaceText}'.trim(),
        people: [?won],
        acclaim: true,
      ),
    );
    // La guerre finie, la louange laisse la place : Indépendance pour le nouveau Congo, sinon le réveil des tam-tams.
    if (z.to > 1997 && z.to < 1998) {
      // Le Zaïre redevient le Congo : « Debout Congolais » chante, puis la musique de l'époque reprend.
      _francOn = true;
      _song('congo');
    } else {
      _song('victoire');
    }
    _freeSky();
    _pushHud();
  }

  static const _warRed = Color(0xFFFF7A7A);
  static const _peaceGreen = Color(0xFF7CF0A6);

  double get _jetLength => planeLength * 0.52;

  /// Une fiche d'histoire de cette date, ou d'avant, attend encore ou se lit.
  bool _storyUpTo(double y) =>
      (_onStage?.story ?? double.infinity) <= y || _cues.any((c) => (c.story ?? double.infinity) <= y);

  /// Le drapeau qui attend son message : la compagnie passe après lui (un message trop tard ne bloque plus rien).
  FlagEra? _flagToTell;
  double _flagAskedAt = 0;

  void _checkEras() {
    // Le pays change d'abord (la fiche et son hymne), puis le drapeau, puis la compagnie et son avion.
    final f = flagAt(year);
    if (!identical(f, _flag) && !_storyUpTo(f.from)) {
      _flag = f;
      // Le retour de la RD Congo (1997) change la compagnie en même temps : son annonce dit aussi le drapeau.
      // Un drapeau annoncé trop tard n'est plus montré.
      if (f.note != null || !airlineEras.any((a) => (a.from - f.from).abs() < 0.3)) {
        _flagToTell = f;
        _flagAskedAt = year;
        // Il suit la fiche de son moment, devant les fiches suivantes (la compagnie, elle, attend le drapeau).
        _cue(
          () {
            _flagToTell = null;
            banner.value = FlightBanner(
              '${f.from.floor()} · ${f.label}',
              f.note ?? 'Le drapeau change',
              color: ChachaColors.skyLight,
            );
          },
          f.note != null ? 5.5 : 4.5,
          hide: () => banner.value = null,
          first: true,
          still: () => year - _flagAskedAt < 0.5,
        );
      }
    }
    final flagWaits = _flagToTell != null && year - _flagAskedAt < 0.5;
    final a = airlineAt(year);
    // Pendant une vague d'avions de chasse, la nouvelle compagnie attend la fin de la vague : on ne mélange pas.
    // Mêmes couleurs, autre nom (Air Zaïre puis les compagnies zaïroises) : l'avion ne change pas, rien à annoncer.
    if (!identical(a, _airline) && identical(a.livery, _airline.livery) && _planeFor(a) == type) {
      _airline = a;
    } else if (!identical(a, _airline) && !(_zone != null && _waveActive) && !_storyUpTo(a.from) && !flagWaits) {
      final before = type.livery ?? _airline.livery;
      _airline = a;
      // La compagnie et son avion sont de l'histoire : ils passent dans leur année, jamais oubliés dans la file.
      // Aucune nouvelle vague tant que la compagnie n'est pas annoncée ; puis le temps de la lire, avec son avion.
      _eraPending = true;
      final next = _planeFor(a);
      final plane = next != type;
      // L'avion garde ses couleurs jusqu'à l'annonce : le message et le nouvel avion arrivent ensemble.
      // Même avion, nouvelle compagnie : la peinture neuve passe du nez à la queue sous les yeux du joueur.
      if (type.livery == null && phase != FlightPhase.ready) {
        _oldLivery = before;
        _repaint = -1;
      }
      _cue(
        () {
          _eraPending = false;
          _eraCalm = t + (plane ? 20 : 14);
          flash = 1;
          _burst(planeX, planeY, 40, const [Colors.white, ChachaColors.yellow, ChachaColors.skyLight], speed: 320);
          if (plane) {
            _oldLivery = null;
            _repaint = 1;
            _swapAircraft(next);
          } else if (_oldLivery != null) {
            _repaint = 0;
          }
          banner.value = FlightBanner(
            a.headline ?? '${a.from.floor()} · ${a.name}',
            plane ? '${a.note} · Ton avion : ${next.maker} ${next.name}, ${next.seats} places' : a.note,
          );
        },
        plane ? 8 : 7,
        hide: () => banner.value = null,
        first: true,
      );
    }
    // L'avion n'est plus en service : on passe une seule fois à un avion de l'époque (jamais au même),
    // au moment où le message paraît.
    if (!type.fliesIn(year) && phase == FlightPhase.cruising && identical(a, _airline) && !_eraPending && !_planeDue) {
      final next = _planeFor(a);
      if (next != type) _changeAircraft(next);
    }
  }

  void _updateWorld(double dt, double ts) {
    final move = groundSpeed * dt;
    // Nuages : plus ils sont proches, plus ils défilent vite
    for (final c in _clouds) {
      c.x -= move * (c.storm ? 1 : c.depth) + (phase == FlightPhase.ready ? 6 * _unit * dt : 0);
      if (c.storm) {
        c.flash = math.max(0, c.flash - dt * 3);
        if (_rng.nextDouble() < dt * 0.8) c.flash = 1;
        if (phase == FlightPhase.cruising && _hits(c.x, c.y, c.r * 0.85)) _stormHit();
      }
    }
    _clouds.removeWhere((c) => c.x < -c.r * 4);
    for (final b in _bubbles) {
      b.x -= move;
      b.y += math.sin(t * 1.4 + b.phase) * 22 * _unit * dt;
    }
    _bubbles.removeWhere((b) {
      if (b.x < -b.r * 2) return true;
      if (phase != FlightPhase.cruising || !_hits(b.x, b.y, b.r * 0.8)) return false;
      _stormHit(b.label.plainText);
      for (var i = 0; i < 18; i++) {
        final a = i / 18 * math.pi * 2;
        _particles.add(
          _Particle(
            b.x,
            b.y,
            math.cos(a) * 240 * _unit,
            math.sin(a) * 240 * _unit,
            0.5,
            const Color(0xCCBFE6FF),
            3 * _unit,
          ),
        );
      }
      return true;
    });
    if (phase == FlightPhase.cruising && year.floor() != _gateYear) {
      if (_gateYear != 0) {
        _yearGates.add(
          _YearGate(
            _w + 30 * _unit,
            TextPainter(
              text: TextSpan(
                text: '${year.floor()}',
                style: TextStyle(color: const Color(0xCCFFD54A), fontSize: 46 * _unit, fontWeight: FontWeight.w900),
              ),
              textDirection: TextDirection.ltr,
            )..layout(),
          ),
        );
      }
      _gateYear = year.floor();
    }
    for (final g in _yearGates) {
      g.x -= move;
    }
    _yearGates.removeWhere((g) => g.x < -g.label.width);

    for (final tr in _traffic) {
      // Il croise lentement : on a le temps de le voir, de lire la blague, et de s'écarter.
      tr.x -= move * 0.06 + _unit * 32 * dt;
      if (!tr.talked && tr.x < _w * 0.8 && phase == FlightPhase.cruising) _banter(tr);
    }
    _traffic.removeWhere((tr) => tr.x < -planeLength);

    for (final b in _birds) {
      b.x -= move + _unit * 90 * dt;
      b.y += math.sin(t * 3 + b.phase) * _unit * 12 * dt;
      if (!b.hit && phase == FlightPhase.cruising && _hits(b.x, b.y, 12 * _unit)) {
        // Un oiseau dans le moteur : l'avion s'abîme, sans perdre de vie.
        b.hit = true;
        if (invulnerable > 0) continue;
        condition = math.max(0, condition - _hurt(8));
        shake = math.max(shake, 0.2);
        _float('Oiseaux · −8 % état', planeX, planeY - 40 * _unit, const Color(0xFFFFB04A));
        _burst(b.x, b.y, 10, const [Colors.white, Color(0xFF8A7B6A)], speed: 120, size: 3);
        HapticFeedback.lightImpact();
      }
    }
    _birds.removeWhere((b) => b.x < -40 || b.hit);
    _updateHazards(dt, move);

    // La foudre tombe dans les orages et les zones de turbulence.
    _bolt = math.max(0, _bolt - dt * 4);
    final stormy = (year < stormUntil && phase == FlightPhase.cruising) || _zone != null || _finaleRain > 0.6;
    if (stormy && _bolt == 0 && _rng.nextDouble() < dt * 0.35) {
      _bolt = 1;
      _boltX = _w * (0.35 + _rng.nextDouble() * 0.6);
      flash = math.max(flash, 0.25);
    }

    final fired = <_Jet>[];
    for (final j in _jets) {
      if (j.wait > 0) {
        j.wait -= dt;
        continue;
      }
      if (j.warn > 0) {
        j.warn -= dt;
        continue;
      }
      if (j.hunter) {
        _huntStep(j, dt, move, fired);
      } else {
        j.x -= (j.aimed ? 0 : move) + j.speed * 0.94 * dt;
        if (j.guide && j.x > planeX + planeLength * 1.1) {
          // Il suit ta hauteur, moins vite que toi : change de cap au dernier moment et il passe.
          final v = ((planeY - j.y) * 1.6).clamp(-_h * 0.22, _h * 0.22);
          j.vy += (v - j.vy) * math.min(1, dt * 2.4);
        }
        j.y += (j.drift + (j.guide ? j.vy : 0)) * dt;
      }
      final reach = _jetLength * (j.missile ? (j.roquette ? 0.05 : 0.09) : (j.heli ? 0.2 : 0.16));
      if (!j.hit && !j.leaving && phase == FlightPhase.cruising && _hits(j.x, j.y, reach)) {
        j.hit = true;
        // Le choc perce le réservoir et coûte des points : on le voit tout de suite, au-dessus de l'avion.
        if (invulnerable <= 0 && _finaleT < 0) {
          final leak = j.missile ? 12.0 : 8.0, cost = j.missile ? 150 : 100;
          fuel = math.max(fuel > 5 ? 5 : fuel, fuel - leak);
          score = math.max(0, score - cost);
        }
        if (j.aimed) {
          // Le missile d'un chasseur qui te vise abîme l'avion sans te coûter une vie.
          if (invulnerable <= 0 && _finaleT < 0) {
            condition = math.max(0, condition - _hurt(15));
            _hudAwakeUntil = t + 5;
            _teaseHit();
            _wearArmor();
            invulnerable = 1.2;
            shake = 0.4;
            HapticFeedback.mediumImpact();
            _burst(planeX, planeY, 18, const [Color(0xFFFFB04A), Color(0xFFFF3B3B), Colors.white]);
            _pushHud();
          }
        } else {
          _loseLife(j.missile ? 'Missile' : 'Avion de chasse');
        }
      }
    }
    _jets
      ..addAll(fired)
      ..removeWhere((j) => j.x < -_jetLength * 1.7 || j.y < -_h * 0.4 || j.gone >= 1);
    _zoneFade = (_zoneFade + (_zone != null ? dt : -dt) * 0.8).clamp(0.0, 1.0);

    // Le volcan défile lentement, loin en bas, et crache des bombes de lave.
    _volcanoX -= move * 0.14;
    if (t < _volcanoUntil && t >= _nextBomb && _volcanoX < _w * 1.05 && _volcanoX > _w * 0.2) {
      _nextBomb = t + 0.45 + _rng.nextDouble() * 0.4;
      final crater = _volcanoCrater;
      _bombs.add(
        _Particle(
          crater.dx,
          crater.dy,
          (-140 - _rng.nextDouble() * 260) * _unit,
          -_h * (1.05 + _rng.nextDouble() * 0.5),
          6,
          const Color(0xFFFF7A1E),
          (7 + _rng.nextDouble() * 6) * _unit,
        ),
      );
    }
    for (final b in _bombs) {
      b.age += dt;
      b.x += (b.vx - move / dt * 0.14) * dt;
      b.y += b.vy * dt;
      b.vy += _h * 0.95 * dt;
      if (phase == FlightPhase.cruising && b.life > 0 && _hits(b.x, b.y, b.size)) {
        b.life = 0;
        _loseLife('Bombe');
      }
      if (_rng.nextDouble() < dt * 20) {
        _particles.add(_Particle(b.x, b.y, 0, -20 * _unit, 0.8, const Color(0xFF4A4040), b.size * 0.8, smoke: true));
      }
    }
    _bombs.removeWhere((b) => b.life <= 0 || b.y > _h + 40);
    for (final g in _gifts) {
      g.y += g.vy * dt;
      g.rot += dt * 1.6;
      g.x += math.cos(g.rot) * 14 * _unit * dt;
    }
    _gifts.removeWhere((g) => g.y > _h + 80 * _unit);
    _updateVolcanoHeat(dt);
    _updateRiver(dt, move);
    _peace = math.max(0, _peace - dt);

    final rx = planeLength * 0.42;
    for (final p in _pickups) {
      // Un médaillon d'histoire garde sa vitesse même en TURBO : il faut le temps de le voir et de l'attraper.
      final calm = p.event != null && boost ? move / 1.6 : move;
      p.x -= p.slow ? calm * (p.event != null && !independenceFaces.contains(p.event) ? 0.25 : 0.38) : calm;
      if (magnetTime > 0 && !p.taken) {
        final d = Offset(planeX - p.x, planeY - p.y);
        if (d.distance < 320 * _unit) {
          p.x += d.dx * dt * 4;
          p.y += d.dy * dt * 4;
        }
      }
      if (!p.taken && phase == FlightPhase.cruising && _hits(p.x, p.y, p.radius * _unit)) {
        p.taken = true;
        _collect(p);
      }
      if (!p.taken && p.x < -rx && p.kind == _PickupKind.medal) {
        p.taken = true;
        _showCard(p.event!, caught: false);
      }
    }
    // Un médaillon manqué ne s'en va qu'après avoir montré sa fiche (même quand l'avion est long).
    _pickups.removeWhere((p) => p.taken || (p.x < -100 && p.x < -rx));

    for (final p in _particles) {
      p.age += dt;
      p.x += p.vx * dt - (p.smoke ? move * 0.6 : 0);
      p.y += p.vy * dt;
      p.vy += (p.smoke ? -10 : 60) * _unit * dt;
      if (p.glow) {
        p.vx *= 1 - dt * 1.6;
        p.vy *= 1 - dt * 1.6;
      }
      p.rot += dt * 6;
    }
    _particles.removeWhere((p) => p.age > p.life);
    _updateFlyers(dt);
    // Jamais plus de 260 éclats ou fumées à la fois : au-delà, le téléphone peine pour rien.
    if (_particles.length > 260) _particles.removeRange(0, _particles.length - 260);

    // Traînée aux couleurs du drapeau quand on met les gaz
    for (var i = 0; i < _trail.length; i++) {
      _trail[i] = _trail[i].translate(-move, 0);
    }
    if (boost && (phase == FlightPhase.cruising || phase == FlightPhase.climbing)) {
      _trail.add(_tail());
    } else if (_trail.isNotEmpty) {
      _trail.removeAt(0);
    }
    while (_trail.length > 40) {
      _trail.removeAt(0);
    }
  }

  Offset _tail() {
    final back = Offset(-planeLength * 0.47, -planeLength * 0.01);
    final c = math.cos(pitch), s = math.sin(pitch);
    return Offset(planeX + back.dx * c - back.dy * s, planeY + back.dx * s + back.dy * c);
  }

  bool _hits(double x, double y, double r) {
    final rx = planeLength * 0.42 + r, ry = planeLength * 0.09 + r;
    final dx = x - planeX, dy = y - planeY;
    return (dx * dx) / (rx * rx) + (dy * dy) / (ry * ry) < 1;
  }

  void _collect(_Pickup p) {
    switch (p.kind) {
      case _PickupKind.medal:
        final e = p.event!;
        final glory = e.kind == EventKind.glory;
        onSound?.call('medaille');
        lives = math.min(_maxLives, lives + 1);
        // Chaque vie rapporte aussi un peu de kérosène ; un visage du pays en apporte un bidon entier.
        final fuelWas = fuel, reserveWas = reserve;
        _addFuel(_portraits.containsKey(e.photo) ? 32 : 15);
        // Lumumba et Kasa-Vubu font aussi un petit entretien de l'avion.
        // Lumumba et Kasa-Vubu font l'entretien complet de l'avion.
        if (independenceFaces.contains(e)) {
          condition = 100;
          _float('Entretien fait · état 100 %', planeX, planeY + planeLength * 0.3, _peaceGreen);
        }
        final gain = (fuel - fuelWas).round(), extra = (reserve - reserveWas).round();
        _float(
          [
            if (gain > 0) '+$gain % kérosène',
            if (extra > 0) '+$extra % réserve',
            '+${_cash(150)} ${currencyAt(year)}',
          ].join(' · '),
          planeX,
          math.max(_h * 0.2 + 22 * _unit, planeY - planeLength * 0.5),
          const Color(0xFFFFE27A),
        );
        if (reserve > 0) {
          _float(
            'Réserve : ${reserve.round()} %',
            planeX,
            math.max(_h * 0.2 + 22 * _unit, planeY - planeLength * 0.5) - 22 * _unit,
            Colors.white,
          );
        }
        score += glory ? 300 : 150;
        medals++;
        money += 150;
        _fly(_FlyKind.coin, p.x, p.y, 'money', n: 6);
        _fly(_FlyKind.star, p.x, p.y, 'points', n: 2);
        caught.add(e.title);
        _showCard(e);
        _burst(p.x, p.y, 30, const [ChachaColors.yellow, Colors.white, Color(0xFFFFE9A0)], speed: 300);
        if (glory) {
          _confetti();
          _dance = 3;
          _calmUntil = math.max(_calmUntil, t + 8);
          _talk(_rng.nextBool() ? TalkMoment.glory : TalkMoment.dance);
        }
      case _PickupKind.star:
        score += 10;
        onSound?.call('etoile');
        _fly(_FlyKind.star, p.x, p.y, 'points');
        _burst(p.x, p.y, 8, const [ChachaColors.yellow, Colors.white], speed: 140, size: 3);
      case _PickupKind.fuel:
        _addFuel(32);
        score += 20;
        _fly(_FlyKind.drop, p.x, p.y, 'fuel', n: 3);
        onSound?.call('kerosene');
        // Le premier bidon s'explique ; les suivants se voient sur la jauge.
        if (_fuelCans++ == 0) {
          _queueBanner(
            FlightBanner(
              'Kérosène +32 %',
              'Le bidon rouge remplit le réservoir · regarde la jauge',
              color: _peaceGreen,
            ),
          );
        }
        if (p.ad != null && _fuelCans > 1 && card.value == null && turningPoint.value == null) {
          _nextSponsor = t + 50;
          _showSponsor(p.ad!, 'Kérosène offert par', 0.36);
        }
        _burst(p.x, p.y, 10, const [ChachaColors.red, Colors.white], speed: 160, size: 3);
      case _PickupKind.ball:
        // Chaque ballon : un peu de kérosène, un peu d'entretien.
        _addFuel(10);
        condition = math.min(100, condition + 6);
        score += 40;
        _fly(_FlyKind.drop, p.x, p.y, 'fuel');
        onSound?.call('etoile');
        _float('⚽ +10 % kérosène · +6 % entretien', p.x, p.y - 30 * _unit, const Color(0xFFFFFFFF));
        _burst(p.x, p.y, 12, const [Colors.white, ChachaColors.yellow], speed: 170, size: 3);
      case _PickupKind.repair:
        _addFuel(100);
        score += 80;
        _maintT = 0;
        _maintFrom = condition;
        // Chaque kit renforce aussi l'avion : 10 % de dégâts en moins, jusqu'à la moitié.
        armor = math.min(0.5, armor + 0.1);
        invulnerable = math.max(invulnerable, _maintTime + 0.4);
        _burst(p.x, p.y, 24, const [Color(0xFF5AB4FF), Colors.white], speed: 220, size: 4);
        onSound?.call('kit');
        _float('Kit pris !', planeX, planeY - planeLength * 0.3, const Color(0xFF8FD0FF));
    }
    _pushHud();
  }

  /// Ce qui vient ensuite, et dans combien de temps : la sortie de la zone, ou la prochaine étape.
  String _nextStageText() {
    final z = _zone;
    if (z != null) {
      final left = math.max(0, _zoneBudget(z) - _zoneT) / _calendarBoost;
      return 'Sortie en ${z.to.floor()} dans ${_clock(left)}';
    }
    if (_finaleT >= 0) return '';
    if (_nextZone < warZones.length) {
      final n = warZones[_nextZone];
      final left = math.max(0, n.from - year) * _yearSeconds / _calendarBoost;
      return left < 2
          ? 'Prochaine étape : ${n.name} · droit devant'
          : 'Prochaine étape : ${n.name} (${n.from.floor()}) dans ${_clock(left)}';
    }
    final left = math.max(0, _finaleFrom - year) * _yearSeconds / _calendarBoost;
    return 'Arrivée : 30 juin 2027 dans ${_clock(left)}';
  }

  /// Le tableau de bord s'efface quand tout va bien, pour laisser le ciel à l'avion ;
  /// il revient après un choc, quand il manque quelque chose, et quelques secondes de temps en temps.
  double _hudAwakeUntil = 0, _missionShownAt = -100;
  bool get _hudQuiet =>
      phase == FlightPhase.cruising &&
      _finaleT < 0 &&
      t >= _hudAwakeUntil &&
      fuel >= 30 &&
      condition >= 45 &&
      t % 50 >= 5;

  /// Le tableau de bord se cache dans le calme, puis repasse six secondes toutes les quarante-cinq, bien lisible.
  /// Il revient en entier dès qu'il faut le lire : peu de kérosène, avion abîmé, décollage ou approche.
  double get _cockpitLook {
    final calm = phase == FlightPhase.cruising && _finaleT < 0 && t >= _hudAwakeUntil && fuel >= 30 && condition >= 45;
    if (!calm) return 1;
    return t % 45 < 6 ? 1 : 0;
  }

  void _pushHud() {
    hud.value = HudState(
      phase: phase,
      year: year,
      airline: _airline.name == 'Sabena' ? 'Premier avion · Sabena' : _airline.name,
      flag: _flag.style,
      lives: lives,
      score: score,
      fuel: fuel,
      speed: groundSpeed / (_unit * 560),
      magnetReady: 1 - magnetCooldown / 10,
      medals: medals,
      tiltAvailable: tilt.available,
      altitude: phase == FlightPhase.ground || phase == FlightPhase.ready || phase == FlightPhase.rolling
          ? 0
          : math.max(
              0,
              math.pow(climb, 1.4) * 30000 +
                  (groundY - planeY - (type.bodyHeight / 2 + 7.7) * planeLength / 100) / _h * 4000,
            ),
      // Le TURBO pousse l'avion, sans dépasser une vitesse de ligne crédible.
      speedKmh: () {
        final r = groundSpeed / (_unit * 560);
        return r <= 1 ? r * 820 : 820 + (r - 1) * 520;
      }(),
      pitch: pitch,
      condition: condition,
      inZone: _zone != null,
      airport: _airport == null ? "Léopoldville · N'djili" : _airport!.titleAt(year),
      firstFlight: _takeoffs == 0,
      passengers: passengers,
      seats: type.seats,
      money: money,
      currency: currencyAt(year),
      finale: _finaleT >= 0 && phase != FlightPhase.finished,
      scene: _bT >= 0,
      planeLow: planeY > _h * 0.6 && planeX < _w * 0.42,
      planeHigh: planeY < _h * 0.3 && planeX < _w * 0.42,
      quiet: _hudQuiet,
      cockpit: _cockpitLook,
      showMission: t - _missionShownAt < 7,
      refuel: _truckT < 0 ? 0 : _truckStep,
      reserve: reserve,
      flightSeconds: _flightT,
      stageSeconds: _stageT,
      stageName: _zone?.name ?? 'Ciel de paix',
      nextStage: _nextStageText(),
      armor: armor,
      boost: boost && phase == FlightPhase.cruising,
      stormRun: _finaleT >= 0 && !_autoHome && phase == FlightPhase.cruising,
      stormWave: _finaleT >= 0 && !_autoHome ? _stormWave : 0,
      countdown: _finaleT >= 0 && !_autoHome && phase == FlightPhase.cruising && t < _countdownUntil && t >= _callUntil,
    );
    final z = _zone;
    zoneHud.value = z == null
        ? null
        : ZoneHud(
            z,
            _waveActive ? _wave : math.min(_wavesOf(z), _wavesCleared + 1),
            _wavesOf(z),
            _waveActive ? _jetsIn(z, _wave) : 0,
            _waveActive,
            ((year - z.from) / (z.to - z.from)).clamp(0.0, 1.0),
          );
  }

  // ----------------------------------------------------------------- dessin

  /// L'échelle de l'écran avant les zooms du jeu : la 3D s'y accorde pour rester nette.
  Float64List _transfoBase = Float64List(16);

  void _render(Canvas canvas) {
    final s = Size(_w, _h);
    canvas.save();
    _transfoBase = canvas.getTransform();
    if (shake > 0) canvas.translate((_rng.nextDouble() - 0.5) * 14 * shake, (_rng.nextDouble() - 0.5) * 14 * shake);
    if (_boardZoom > 0.002) {
      // De près : la passerelle et la file au milieu de l'écran.
      final en3D = _d3 != null;
      final k = _boardZoom * _boardZoom * (3 - 2 * _boardZoom), scale = 1 + (en3D ? 1.25 : 0.75) * k;
      final focus = Offset(planeX + planeLength * (en3D ? 0.64 : 0.68), groundY - planeLength * (en3D ? 0.05 : 0.1));
      canvas.translate((_w * 0.5 - scale * focus.dx) * k, (_h * 0.66 - scale * focus.dy) * k);
      canvas.scale(scale);
    }
    if (_escaleZoom > 0.002 && _d3 != null) {
      // À l'escale : l'avion, la citerne et l'équipe au milieu de l'écran ; pendant le tour, on prend un peu de recul.
      final k = _escaleZoom * _escaleZoom * (3 - 2 * _escaleZoom);
      final roule = _smooth((_service - _depart + 0.5) / 1.6), scale = 1 + (0.55 - 0.25 * roule) * k;
      final focus = Offset(planeX + planeLength * (0.18 - 0.1 * roule), groundY - planeLength * 0.12);
      canvas.translate((_w * 0.5 - scale * focus.dx) * k, (_h * 0.60 - scale * focus.dy) * k);
      canvas.scale(scale);
    }
    final cockpit = _cockpitZoom;
    if (cockpit > 0) {
      // On avance jusqu'au pare-brise : l'image grossit autour du nez de l'avion.
      final scale = 1 + 3.6 * cockpit * cockpit;
      final nose = Offset(planeX + planeLength * 0.44, planeY - planeLength * 0.02);
      final to = Offset.lerp(nose, Offset(_w * 0.5, _h * 0.5), cockpit)!;
      canvas.translate(to.dx - scale * nose.dx, to.dy - scale * nose.dy);
      canvas.scale(scale);
    }

    final day = (phase.index >= FlightPhase.cruising.index || _takeoffs > 0) ? 1.0 : climb * 0.9;
    final stormy = math.max(
      math.max(year < stormUntil && phase == FlightPhase.cruising ? 1.0 : 0.0, _zoneFade * 0.75),
      _finaleRain * 0.85,
    );
    // Le même monde, en 3D quand le téléphone sait le faire. Certaines scènes au sol restent peintes dessous.
    final en3D = _d3 != null;
    final plein = en3D;
    if (plein && !_toutCouvert) _peins3D(canvas, s, day, stormy, plein: true);
    if (!plein) {
    Scenery.sky(canvas, s, day, stormy, slowMo > 0 ? math.min(1, slowMo) : 0);
    if (_zoneFade > 0) {
      // Ciel de guerre : une lueur rouge sombre monte de l'horizon.
      canvas.drawRect(
        Offset.zero & s,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.fromRGBO(60, 8, 12, 0.35 * _zoneFade),
              Color.fromRGBO(140, 24, 20, 0.42 * _zoneFade),
              Color.fromRGBO(230, 80, 20, 0.6 * _zoneFade),
            ],
          ).createShader(Offset.zero & s),
      );
    }
    }
    if (_peace > 0) _drawPeace(canvas, s);
    if (_boil > 0) _drawBoil(canvas, s);
    if (_cloudVeil > 0.01) _drawReadingCloud(canvas, s);
    if (!plein) {
    Scenery.sun(canvas, s, Offset(_w * 0.78, _groundY0 - _h * 0.12 + _groundShift * 0.25 - day * _h * 0.45), day);

    if (!en3D) {
      for (final c in _clouds.where((c) => !c.storm && c.depth < 0.6)) {
        Scenery.cloud(canvas, Offset(c.x, c.y), c.r);
      }
    }

    final hillBase = _groundY0 + _groundShift * 0.55;
    Scenery.hills(
      canvas,
      s,
      worldX * 0.15,
      hillBase - 10 * _unit,
      90 * _unit,
      Color.lerp(const Color(0xFF6A5A9A), const Color(0xFF7FA6D6), day)!,
      1.3,
    );
    Scenery.hills(
      canvas,
      s,
      worldX * 0.3,
      hillBase + 4 * _unit,
      60 * _unit,
      Color.lerp(const Color(0xFF43406E), const Color(0xFF5C8A6E), day)!,
      4.1,
    );

    if (_volcanoX > -_w && !en3D) {
      final fury = t < _volcanoUntil ? 1.0 : math.max(0.3, 1 - (t - _volcanoUntil) / 4);
      Scenery.volcano(canvas, Offset(_volcanoX, _h * 1.02), _w * 0.5, t, fury);
    }
    final riverFade = _riverFade;
    if (riverFade > 0) Scenery.river(canvas, s, _riverFlow, t, riverFade, _unit);
    if (_bT >= 0) _drawBoulevard(canvas, s, front: false);
    if (phase == FlightPhase.approach && _kinView) {
      // Le survol de Kinshasa s'efface dans la dernière seconde : la piste habituelle apparaît dessous.
      final k = _approachT / _aerialTime;
      KinshasaDescent.draw(canvas, s, k, t, ((1.06 - k) / 0.14).clamp(0.0, 1.0), year, 1 - day);
    }
    if (!en3D) {
      for (final b in _bombs) {
        Scenery.glow(canvas, Offset(b.x, b.y), b.size * 0.7, b.color);
      }
    }

    if (groundY < _h + 300 * _unit) {
      final dusk = 1 - day;
      final gx = worldX - _runwayOrigin;
      // Goma sous son volcan : le Nyiragongo rougeoie derrière la ville.
      final landmark = Offset(_w * 0.7 - gx * 0.42, groundY - 4 * _unit);
      if (_airport?.city == 'Goma') {
        Scenery.volcano(canvas, landmark.translate(0, 12 * _unit), _w * 0.62, t, 0.75);
      }
      Scenery.city(canvas, s, gx * 0.5, groundY - 8 * _unit, _unit, dusk, t);
      if (_airport?.city == 'Kisangani') Scenery.wagenia(canvas, landmark, _unit, t);
      if (_airport?.city == 'Lubumbashi') Scenery.gecamines(canvas, landmark, _unit, t);
      Scenery.tower(canvas, Offset(260 * _unit - gx * 0.85, groundY - 6 * _unit), _unit, t, dusk);
      _drawTerminal(canvas, Offset(330 * _unit - gx * 0.85, groundY - 6 * _unit), dusk);
      for (var i = 0; i < 26; i++) {
        final x = i * 230 * _unit + 80 * _unit - gx * 0.92;
        if (x > -60 && x < _w + 60) {
          Scenery.palm(canvas, Offset(x, groundY - 5 * _unit), (46 + (i * 37) % 30) * _unit, const Color(0xFF16261C));
        }
      }
      for (var i = 0; i < Ads.panelCount; i++) {
        final x = (800 + i * 520) * _unit - gx * 0.92;
        if (x > -120 * _unit && x < _w + 120 * _unit)
          Ads.board(canvas, Offset(x, groundY - 5 * _unit), _unit, t, i, year, dusk);
      }
      Scenery.runway(canvas, s, gx, groundY, _runwayStart * _unit, _runwayEnd * _unit, _unit, t);
      // Ombre de l'avion sur la piste
      final alt = (groundY - planeY) / _h;
      if (alt < 1.2) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(planeX, groundY + 10 * _unit),
            width: planeLength * (0.9 - alt * 0.4),
            height: 10 * _unit,
          ),
          Paint()
            ..color = Color.fromRGBO(0, 0, 0, (0.45 - alt * 0.35).clamp(0, 1))
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
        );
      }
    }

    }
    for (final tr in _traffic) {
      _drawTraffic(canvas, tr);
    }
    final rain = math.max(stormy, _zoneFade);
    if (rain > 0.2 && phase != FlightPhase.ground && !en3D) _drawRain(canvas, s, rain);
    if (_bolt > 0 && !en3D) _drawBolt(canvas, s);

    for (final g in _yearGates) {
      canvas.drawRect(Rect.fromLTWH(g.x - 1.5 * _unit, 0, 3 * _unit, _h), Paint()..color = const Color(0x55FFD54A));
      g.label.paint(canvas, Offset(g.x + 10 * _unit, _h * 0.16));
    }
    for (final c in _clouds.where((c) => c.storm && !en3D)) {
      Scenery.cloud(canvas, Offset(c.x, c.y), c.r, storm: true, flash: c.flash);
    }
    for (final b in _bubbles) {
      final at = Offset(b.x, b.y);
      if (!en3D) {
      canvas.drawCircle(
        at,
        b.r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.4),
            colors: const [Color(0x55E8F6FF), Color(0x884A7FB0), Color(0xCC8E3A4A)],
            stops: const [0, 0.65, 1],
          ).createShader(Rect.fromCircle(center: at, radius: b.r)),
      );
      canvas.drawCircle(
        at,
        b.r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5 * _unit
          ..color = const Color(0xDDFFFFFF),
      );
      canvas.drawCircle(at + Offset(-b.r * 0.4, -b.r * 0.45), b.r * 0.13, Paint()..color = const Color(0xCCFFFFFF));
      }
      b.label.paint(canvas, at - Offset(b.label.width / 2, b.label.height / 2));
    }
    if (!en3D) {
      for (final b in _birds) {
        _drawBird(canvas, b);
      }
    }
    _drawHazards(canvas, s);

    if (_tow != null) {
      final x = _w + 60 * _unit - (t - _towAt) * 150 * _unit;
      if (x < -420 * _unit) {
        _tow = null;
      } else {
        Ads.towed(canvas, x, _h * 0.3, _unit, _tow!, avion: !en3D);
      }
    }
    for (final p in _pickups) {
      final at = Offset(p.x, p.y);
      switch (p.kind) {
        case _PickupKind.medal:
          final face = _portraits[p.event!.photo];
          if (en3D && face == null) {
            p.label!.paint(canvas, at - Offset(p.label!.width / 2, p.label!.height / 2));
          } else {
            face == null
                ? Scenery.medal(canvas, at, p.radius * _unit, t, p.label!, glory: p.event!.kind == EventKind.glory)
                : _drawPortraitMedal(canvas, at, p.radius * _unit, face, p.label!, piece3D: en3D);
          }
        case _PickupKind.star:
          if (en3D) break;
          canvas.save();
          canvas.translate(at.dx, at.dy);
          canvas.rotate(t * 2 + p.y);
          Scenery.glow(canvas, Offset.zero, 2 * _unit, ChachaColors.yellow);
          canvas.drawPath(_star(p.radius * _unit), Paint()..color = ChachaColors.yellow);
          canvas.restore();
        case _PickupKind.fuel:
          if (!en3D) Scenery.fuelCan(canvas, at, p.radius * _unit);
          final label = _fuelLabel ??= TextPainter(
            text: TextSpan(
              text: 'KÉROSÈNE',
              style: TextStyle(
                color: Colors.white,
                fontSize: 9 * _unit,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.6,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          // L'étiquette dans une pastille rouge bordée de blanc, comme les boutons du jeu.
          final tag = Rect.fromLTWH(
            at.dx - label.width / 2 - 5 * _unit,
            at.dy + p.radius * _unit + 5 * _unit,
            label.width + 10 * _unit,
            label.height + 3 * _unit,
          );
          final pill = RRect.fromRectAndRadius(tag, Radius.circular(tag.height / 2));
          canvas.drawRRect(pill.shift(Offset(0, 1.5 * _unit)), Paint()..color = const Color(0xFF6E0812));
          canvas.drawRRect(pill, Paint()..color = const Color(0xFFD62839));
          canvas.drawRRect(
            pill,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2 * _unit
              ..color = Colors.white,
          );
          label.paint(canvas, Offset(tag.left + 5 * _unit, tag.top + 1.5 * _unit));
          if (p.ad != null) Ads.chip(canvas, at - Offset(0, (p.radius + 13) * _unit), 11 * _unit, p.ad!);
        case _PickupKind.ball:
          if (!en3D) Scenery.football(canvas, at, p.radius * _unit, t);
        case _PickupKind.repair:
          if (!en3D) Scenery.repairKit(canvas, at, p.radius * _unit, t);
      }
    }

    if (_sponsor != null) Ads.thanks(canvas, s, _unit, _sponsor!, t - _sponsorAt, _sponsorLabel, _sponsorTop);
    if (!en3D && (_bT < 0 || _bT < _scene.aerial)) _drawTrail(canvas);
    if (phase == FlightPhase.approach) _drawGlidePath(canvas);
    if (phase == FlightPhase.ground && !en3D) _drawCrew(canvas, behind: true);
    for (final r in _rings) {
      if (!en3D) _drawRing(canvas, r, front: false);
    }
    // Tant que la peinture 3D de l'avion se prépare (une fraction de seconde), on garde son dessin.
    if (!en3D || Avion3D.pret(type, _airline.livery, _coteAvion) == null) _drawPlane(canvas);
    for (final r in _rings) {
      _drawRing(canvas, r, front: true, texteSeul: en3D);
    }
    if (_bT >= 0) _drawBoulevard(canvas, s, front: true);
    if ((phase == FlightPhase.crashed || _wrecked) && !en3D) _drawPlaneFire(canvas);
    _drawMaint(canvas);
    _drawTruck(canvas);
    _drawBoarding(canvas);
    if (phase == FlightPhase.ground && !en3D) _drawCrew(canvas, behind: false);
    for (final j in _jets) {
      if (j.wait > 0) continue;
      if (en3D) {
        if (j.warn > 0) _drawWarning(canvas, j);
      } else if (j.gone > 0 && !j.leaving) {
        // Il s'éloigne dans la profondeur du ciel : plus petit, plus pâle, puis plus rien.
        final k = Curves.easeIn.transform(j.gone);
        canvas.save();
        canvas.translate(j.x, j.y);
        canvas.scale(1 - 0.6 * k);
        canvas.translate(-j.x, -j.y);
        canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, 1 - k));
        j.heli ? _drawHeli(canvas, j) : _drawJet(canvas, j);
        canvas.restore();
        canvas.restore();
      } else {
        j.warn > 0 ? _drawWarning(canvas, j) : (j.heli ? _drawHeli(canvas, j) : _drawJet(canvas, j));
      }
      // Le chasseur arrêté vise : un cercle rouge clignote sur son nez juste avant le tir.
      if (!j.heli && j.hunter && !j.leaving && j.shots > 0 && j.fireT < 0.6 && (t * 10).floor().isEven) {
        canvas.drawCircle(
          Offset(j.x - _jetLength * 0.45, j.y),
          _jetLength * 0.07,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5 * _unit
            ..color = const Color(0xFFFF3B3B),
        );
      }
    }

    for (final c in _clouds.where((c) => !c.storm && c.depth >= 0.6 && !en3D)) {
      Scenery.cloud(canvas, Offset(c.x, c.y), c.r * 1.2);
    }

    for (final g in _gifts) {
      if (!en3D) Scenery.gift(canvas, Offset(g.x, g.y), g.size, math.sin(g.rot) * 0.22, style: (g.life * 7).floor());
    }
    for (final sh in _shells) {
      if (sh.wait > 0) continue;
      // La boule de feu qui monte, et sa traînée.
      final r = 9 * _unit;
      canvas.drawLine(
        Offset(sh.x, sh.y),
        Offset(sh.x, sh.y + 46 * _unit),
        Paint()
          ..shader = ui.Gradient.linear(Offset(sh.x, sh.y), Offset(sh.x, sh.y + 46 * _unit), [
            sh.colors[1].withValues(alpha: 0.7),
            sh.colors[1].withValues(alpha: 0),
          ])
          ..strokeWidth = r * 0.7
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(
        Offset(sh.x, sh.y),
        r * 1.8,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(sh.x, sh.y),
            r * 1.8,
            [Colors.white, sh.colors[1], sh.colors[2].withValues(alpha: 0.5), sh.colors[2].withValues(alpha: 0)],
            const [0, 0.3, 0.6, 1],
          ),
      );
    }
    for (final p in _particles) {
      final a = (1 - p.age / p.life).clamp(0.0, 1.0);
      // En 3D, la fumée est faite de vraies volutes.
      if (p.smoke && en3D) continue;
      if (p.smoke) {
        canvas.drawCircle(
          Offset(p.x, p.y),
          p.size * (1 + p.age * 1.6),
          Paint()..color = p.color.withValues(alpha: a * 0.3),
        );
        continue;
      }
      if (p.glow) {
        canvas.drawCircle(Offset(p.x, p.y), p.size * 1.8, Paint()..color = p.color.withValues(alpha: a * 0.25));
        canvas.drawCircle(Offset(p.x, p.y), p.size * 0.7, Paint()..color = p.color.withValues(alpha: a));
        continue;
      }
      canvas.save();
      canvas.translate(p.x, p.y);
      canvas.rotate(p.rot);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.6),
        Paint()..color = p.color.withValues(alpha: a),
      );
      canvas.restore();
    }

    _drawFlyers(canvas);
    if (magnetTime > 0) {
      canvas.drawCircle(
        Offset(planeX, planeY),
        320 * _unit,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = Color.fromRGBO(255, 255, 255, 0.25 * magnetTime / 3),
      );
    }
    if (stagePause.value case final sp?) {
      // Une étape : tout l'écran se teinte, rouge pour la guerre, vert pour la victoire, d'un bord à l'autre.
      final k = Curves.easeOutCubic.transform((_pauseWait / 0.6).clamp(0.0, 1.0));
      final color = sp.tribute != null
          ? const Color(0xFFE9DDB8)
          : (sp.acclaim ? const Color(0xFF39C46E) : (sp.war ? const Color(0xFFE0262B) : const Color(0xFFFFC93C)));
      final full = Offset.zero & s;
      // L'hommage assombrit davantage le ciel : la photo prend toute la place.
      canvas.drawRect(
        full,
        Paint()..color = const Color(0xFF05070D).withValues(alpha: (sp.tribute != null ? 0.72 : 0.35) * k),
      );
      final pulse = sp.war ? 0.5 + 0.5 * math.sin(_pauseWait * 4) : 0.5;
      canvas.drawRect(
        full,
        Paint()
          ..shader = RadialGradient(
            radius: 0.95,
            colors: [
              color.withValues(alpha: (sp.war ? 0.16 : 0.06) * k),
              color.withValues(alpha: (sp.war ? 0.55 + 0.25 * pulse : 0.32) * k),
            ],
          ).createShader(full),
      );
    }
    if (_heat > 0.02) {
      // La chaleur du volcan monte du bas : l'écran rougeoie, et il faut prendre de l'altitude.
      final r = Rect.fromLTWH(0, s.height * 0.35, s.width, s.height * 0.65);
      canvas.drawRect(
        r,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [Color.fromRGBO(255, 70, 20, 0.75 * _heat), const Color(0x00FF4614)],
          ).createShader(r),
      );
    }
    if (flash > 0) canvas.drawRect(Offset.zero & s, Paint()..color = Color.fromRGBO(255, 255, 255, 0.6 * flash));
    _drawFloats(canvas);
    canvas.restore();
    if (cockpit > 0.3 && en3D) {
      final line = sceneLine.value;
      Vues3D.pilotes(
        canvas,
        s,
        t,
        Curves.easeInOut.transform(((cockpit - 0.3) / 0.6).clamp(0.0, 1.0)),
        _posteScene ??= FlightCam(
          kind: FlightCamKind.cockpit,
          type: type,
          livery: liveryShown,
          year: year,
          airline: _airline.name,
          altitude: 24000,
          speedKmh: 520,
        ).cockpit(),
        peau: _airline.livery.body,
        bande: _airline.livery.stripe,
        parle: line?.voice == SceneVoice.pilot ? 1 : 0,
        parle2: line?.duo == true ? 1 : 0,
      );
    } else if (cockpit > 0.3) {
      final line = sceneLine.value;
      Boulevard.cockpit(
        canvas,
        s,
        t,
        Curves.easeInOut.transform(((cockpit - 0.3) / 0.6).clamp(0.0, 1.0)),
        skin: _airline.livery.body,
        band: _airline.livery.stripe,
        talk: line?.voice == SceneVoice.pilot ? (0.5 + 0.5 * math.sin(t * 15)).abs() : 0,
        copilotTalk: line?.duo == true ? (0.5 + 0.5 * math.sin(t * 13 + 1)).abs() : 0,
        party: _mondial,
      );
    }
    super.render(canvas);
  }

  Path _star(double r) {
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final rr = i.isEven ? r : r * 0.42;
      final a = -math.pi / 2 + i * math.pi / 5;
      i == 0 ? p.moveTo(math.cos(a) * rr, math.sin(a) * rr) : p.lineTo(math.cos(a) * rr, math.sin(a) * rr);
    }
    return p..close();
  }

  void _drawTrail(Canvas canvas) {
    if (_trail.length < 2) return;
    final path = Path()..moveTo(_trail.first.dx, _trail.first.dy);
    for (final o in _trail.skip(1)) {
      path.lineTo(o.dx, o.dy);
    }
    path.lineTo(_tail().dx, _tail().dy);
    final b = path.getBounds();
    Shader fade(Color c) => LinearGradient(
      colors: [c.withValues(alpha: 0), c],
    ).createShader(Rect.fromLTRB(b.left, b.top - 1, b.right + 1, b.bottom + 1));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = planeLength * 0.11
        ..shader = fade(ChachaColors.yellow),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = planeLength * 0.075
        ..shader = fade(ChachaColors.red),
    );
  }

  /// Ébullition : le ciel bout aux grands tournants de l'histoire.
  void _drawBoil(Canvas canvas, Size s) {
    final a = math.min(1.0, _boil / 1.5) * math.min(1.0, (4.5 - _boil) * 2);
    for (var i = 0; i < 6; i++) {
      final r = ((t * 0.6 + i / 6) % 1) * _w * 0.9;
      canvas.drawCircle(
        Offset(_w * 0.5, _h * 0.55),
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = _h * 0.1
          ..color = Color.lerp(
            ChachaColors.red,
            ChachaColors.yellow,
            i / 6,
          )!.withValues(alpha: 0.18 * a * (1 - r / (_w * 0.9))),
      );
    }
    canvas.drawRect(Offset.zero & s, Paint()..color = Color.fromRGBO(255, 120, 40, 0.12 * a));
  }

  /// Le couloir d'approche : des anneaux jaunes jusqu'à la piste.
  void _drawGlidePath(Canvas canvas) {
    if (_approachT < _aerialTime) return;
    for (var k = 1; k <= 7; k++) {
      final dt = k * 0.55;
      if (_approachT + dt > _approachTime) break;
      final x = planeX + _approachSpeed * dt;
      final y = _glide(_approachT + dt);
      final r = (26 - k * 1.5) * _unit;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: r * 0.8, height: r * 2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * _unit
          ..color = ChachaColors.yellow.withValues(alpha: 0.75 - k * 0.08),
      );
    }
  }

  /// L'équipe au sol : camion de kérosène, mécaniciens, pompiers après un crash.
  void _drawCrew(Canvas canvas, {required bool behind}) {
    if (_service < 0) return;
    final ground = groundY - 4 * _unit;
    final r = _rescue ? 2.5 : 0.0;
    final leave = ((_service - _depart) / 1.5).clamp(0.0, 1.0);
    if (behind) {
      final arrive = Curves.easeOut.transform(((_service - r) / 1.5).clamp(0.0, 1.0));
      final truckX = _w + 200 * _unit + (planeX + planeLength * 0.3 - _w - 200 * _unit) * arrive + leave * _w;
      Scenery.fuelTruck(canvas, Offset(truckX, ground), _unit, hose: _service > 1.5 + r && _service < 4.2 + r ? 1 : 0);
      if (r > 0 && _service < r + 2) {
        final fx =
            _w +
            200 * _unit +
            (planeX + planeLength * 0.55 - _w - 200 * _unit) *
                Curves.easeOut.transform((_service / 1.2).clamp(0.0, 1.0));
        Scenery.fireTruck(canvas, Offset(fx, ground), _unit, t);
      }
      return;
    }
    if (_service < 1.2 + r || leave >= 1) return;
    Scenery.crew(canvas, Offset(planeX - planeLength * 0.12, ground), _unit, t * 6);
    Scenery.crew(canvas, Offset(planeX + planeLength * 0.18, ground), _unit, t * 4 + 1, vest: const Color(0xFFF7D618));
    if (_service > _sFin + r) {
      Scenery.crew(canvas, Offset(planeX + planeLength * 0.45, ground), _unit, t * 8, vest: const Color(0xFF7CF0A6));
    }
  }

  /// L'étape de paix : un arc aux couleurs du drapeau se lève dans le ciel.
  void _drawPeace(Canvas canvas, Size s) {
    final a = math.min(1.0, _peace / 2) * math.min(1.0, (7 - _peace) * 1.5);
    final c = Offset(_w * 0.62, _h * 1.05);
    for (final (i, col) in [ChachaColors.red, ChachaColors.yellow, ChachaColors.sky].indexed) {
      canvas.drawCircle(
        c,
        _h * (0.78 - i * 0.05),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = _h * 0.045
          ..color = col.withValues(alpha: 0.3 * a),
      );
    }
  }

  void _drawWarning(Canvas canvas, _Jet j) {
    final pulse = 0.55 + 0.45 * math.sin(j.warn * 22);
    final at = Offset(_w - 34 * _unit, j.y);
    canvas.drawCircle(at, 22 * _unit, Paint()..color = Color.fromRGBO(206, 16, 33, 0.35 * pulse));
    final tri = Path()
      ..moveTo(at.dx - 14 * _unit, at.dy)
      ..lineTo(at.dx + 6 * _unit, at.dy - 12 * _unit)
      ..lineTo(at.dx + 6 * _unit, at.dy + 12 * _unit)
      ..close();
    canvas.drawPath(tri, Paint()..color = Color.fromRGBO(255, 122, 122, pulse));
  }

  /// Un médaillon avec un visage : la photo dans un rond doré, l'année dessous,
  /// et le bidon de kérosène que la personne t'apporte.
  void _drawPortraitMedal(Canvas canvas, Offset at, double r, ui.Image face, TextPainter label, {bool piece3D = false}) {
    final pulse = 1 + 0.06 * math.sin(t * 5);
    if (!piece3D) canvas.drawCircle(
      at,
      r * 1.9 * pulse,
      Paint()
        ..shader = RadialGradient(
          colors: [const Color(0xFFFFD34D).withValues(alpha: 0.55), const Color(0x00FFD34D)],
        ).createShader(Rect.fromCircle(center: at, radius: r * 1.9 * pulse)),
    );
    final circle = Rect.fromCircle(center: at, radius: r);
    final side = math.min(face.width, face.height).toDouble();
    // Le visage est souvent en haut de la photo : on cadre un peu plus haut que le centre.
    final src = Rect.fromLTWH((face.width - side) / 2, math.max(0, (face.height - side) * 0.25), side, side);
    canvas.save();
    canvas.clipPath(Path()..addOval(circle));
    canvas.drawImageRect(face, src, circle, Paint()..filterQuality = FilterQuality.medium);
    canvas.restore();
    if (!piece3D) canvas.drawCircle(
      at,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4 * _unit
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF1A8), Color(0xFFE0A100), Color(0xFFFFD34D)],
        ).createShader(circle),
    );
    // L'année, sur une petite plaque dorée sous le visage.
    final plate = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: at + Offset(0, r * 0.98),
        width: label.width + 12 * _unit,
        height: label.height + 2 * _unit,
      ),
      Radius.circular(8 * _unit),
    );
    canvas.drawRRect(plate, Paint()..color = const Color(0xFFFFD34D));
    label.paint(canvas, plate.center - Offset(label.width / 2, label.height / 2));
    if (!piece3D) Scenery.fuelCan(canvas, at + Offset(r * 0.95, -r * 0.55), r * 0.36);
  }

  /// Un missile gris à pointe rouge, avec sa traînée de feu.
  /// Le chasseur qui s'arrête, ou l'hélicoptère : il cherche ta hauteur, tire, puis s'en va.
  void _huntStep(_Jet j, double dt, double move, List<_Jet> fired) {
    j.age += dt;
    if (j.leaving) {
      // Ses tirs finis, il met plein gaz et passe : il croise ton avion, le dépasse et sort de l'écran
      // par la gauche, comme un vrai appareil. Il ne touche plus personne.
      final push = math.min(1.0, j.leaveT += dt);
      j.x -= (j.heli ? _w * 0.38 : _w * 0.9) * dt * (0.35 + push);
      // L'hélicoptère passe au-dessus de toi, le chasseur reprend un peu d'altitude en s'éloignant.
      final lift = j.heli ? (planeY - _h * 0.22).clamp(_h * 0.06, _h * 0.4) : j.y - _h * 0.05;
      j.y += ((lift - j.y) * 1.2).clamp(-_h * 0.25, _h * 0.25) * dt;
      return;
    }
    if (j.x > j.stopX) {
      j.x = math.max(j.stopX, j.x - (move + j.speed * 0.94 * dt));
    }
    // L'hélicoptère reste au-dessus de toi ; le chasseur se met à ta hauteur, sans jamais être exact.
    final aim = j.heli ? (planeY - _h * 0.3).clamp(_h * 0.1, _h * 0.42) : planeY.clamp(_h * 0.12, _h * 0.88);
    final speed = _h * (j.heli ? 0.18 : 0.3);
    j.vy = ((aim - j.y) * 2).clamp(-speed, speed);
    j.y += j.vy * dt;
    if (j.x > j.stopX + 1) return;
    j.fireT -= dt;
    if (j.fireT <= 0 && j.shots > 0) {
      j.shots--;
      j.fireT = j.heli ? 2.0 : 1.7;
      final from = Offset(j.x - _jetLength * 0.3, j.y + (j.heli ? _jetLength * 0.1 : 0));
      final speedM = _unit * (j.heli ? 280 : 350);
      // Le missile vise là où tu es au moment du tir : il faut bouger pour l'éviter.
      final arrive = math.max(0.6, (from.dx - planeX) / speedM);
      final drift = ((planeY - from.dy) / arrive).clamp(-_h * 0.5, _h * 0.5);
      fired.add(_Jet(from.dx, from.dy, 0, speedM, drift, missile: true, aimed: true)..warn = 0);
      _burst(from.dx, from.dy, 8, const [Color(0xFFFFE0A0), Color(0xFFB0B0B0)], speed: 90, size: 3);
    } else if (j.shots == 0 && j.fireT <= 0.4 || j.age > 14) {
      j.leaving = true;
    }
  }

  /// L'hélicoptère de combat, vu de côté, nez à gauche, en relief comme les avions : fuselage éclairé par-dessus,
  /// verrière en tandem, moteurs, ailettes avec paniers de roquettes, canon sous le nez, train, poutre de queue,
  /// rotor de queue et grand rotor flous de vitesse. Aucune marque, aucun camp.
  void _drawHeli(Canvas canvas, _Jet j) {
    final l = _jetLength * 1.05;
    canvas.save();
    canvas.translate(j.x, j.y);
    // En vol stationnaire il penche le nez ; en partant, il le baisse franchement pour filer.
    canvas.rotate(j.leaving ? 0.16 : 0.05 + math.sin(t * 1.3 + j.y * 0.01) * 0.025);
    const hull = [Color(0xFF8C977C), Color(0xFF56604A), Color(0xFF353C2D), Color(0xFF1C2118)];
    Paint shade(Rect r, [List<Color> colors = hull]) => Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: colors,
        stops: colors.length == 4 ? const [0, 0.35, 0.72, 1] : null,
      ).createShader(r);
    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = l * 0.006
      ..color = const Color(0x66101410);

    // Ombre portée douce sous l'appareil.
    canvas.drawOval(
      Rect.fromCenter(center: Offset(-l * 0.02, l * 0.27), width: l * 0.62, height: l * 0.05),
      Paint()
        ..color = const Color(0x22000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // Poutre de queue : elle s'affine vers l'arrière.
    final boom = Path()
      ..moveTo(l * 0.12, -l * 0.07)
      ..lineTo(l * 0.62, -l * 0.045)
      ..lineTo(l * 0.62, -l * 0.01)
      ..lineTo(l * 0.12, l * 0.04)
      ..close();
    canvas.drawPath(boom, shade(boom.getBounds()));
    canvas.drawPath(boom, ink);
    // Dérive et petit empennage horizontal.
    final fin = Path()
      ..moveTo(l * 0.56, -l * 0.04)
      ..lineTo(l * 0.6, -l * 0.17)
      ..lineTo(l * 0.67, -l * 0.18)
      ..lineTo(l * 0.66, -l * 0.01)
      ..close();
    canvas.drawPath(fin, shade(fin.getBounds()));
    canvas.drawPath(fin, ink);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(l * 0.47, -l * 0.02, l * 0.11, l * 0.022), Radius.circular(l * 0.01)),
      Paint()..color = const Color(0xFF3A4232),
    );
    // Rotor de queue : un disque flou qui tourne, deux pales qui passent.
    final tail = Offset(l * 0.64, -l * 0.115);
    canvas.drawCircle(
      tail,
      l * 0.075,
      Paint()
        ..shader = RadialGradient(
          colors: [const Color(0x55222A1C), const Color(0x22222A1C), const Color(0x00222A1C)],
        ).createShader(Rect.fromCircle(center: tail, radius: l * 0.075)),
    );
    final ta = t * 55;
    final tailBlade = Paint()
      ..color = const Color(0x99151A12)
      ..strokeWidth = l * 0.012
      ..strokeCap = StrokeCap.round;
    for (final a in [ta, ta + math.pi / 2]) {
      canvas.drawLine(
        tail + Offset(math.cos(a), math.sin(a)) * l * 0.07,
        tail - Offset(math.cos(a), math.sin(a)) * l * 0.07,
        tailBlade,
      );
    }
    canvas.drawCircle(tail, l * 0.012, Paint()..color = const Color(0xFF151A12));

    // Fuselage : nez effilé, ventre arrondi, dos qui monte vers les moteurs.
    final body = Path()
      ..moveTo(-l * 0.42, l * 0.03)
      ..quadraticBezierTo(-l * 0.43, -l * 0.02, -l * 0.36, -l * 0.04)
      ..lineTo(-l * 0.2, -l * 0.1)
      ..quadraticBezierTo(-l * 0.08, -l * 0.16, l * 0.04, -l * 0.15)
      ..lineTo(l * 0.16, -l * 0.12)
      ..quadraticBezierTo(l * 0.2, -l * 0.08, l * 0.17, l * 0.03)
      ..quadraticBezierTo(l * 0.12, l * 0.1, -l * 0.04, l * 0.11)
      ..lineTo(-l * 0.3, l * 0.09)
      ..quadraticBezierTo(-l * 0.4, l * 0.08, -l * 0.42, l * 0.03)
      ..close();
    canvas.drawPath(body, shade(body.getBounds()));
    // Un reflet de lumière le long du dos.
    canvas.drawPath(
      Path()
        ..moveTo(-l * 0.3, -l * 0.07)
        ..quadraticBezierTo(-l * 0.08, -l * 0.15, l * 0.12, -l * 0.115),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = l * 0.014
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x40FFFFFF),
    );
    canvas.drawPath(body, ink);
    // Panneaux et trappes : quelques lignes fines.
    final panel = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = l * 0.004
      ..color = const Color(0x55101410);
    canvas.drawLine(Offset(-l * 0.02, -l * 0.14), Offset(-l * 0.02, l * 0.105), panel);
    canvas.drawLine(Offset(l * 0.1, -l * 0.13), Offset(l * 0.1, l * 0.08), panel);

    // Verrière en tandem : le tireur devant, plus bas ; le pilote derrière, plus haut.
    for (final (x0, x1, top) in [(-l * 0.36, -l * 0.22, -l * 0.085), (-l * 0.22, -l * 0.08, -l * 0.135)]) {
      final glass = Path()
        ..moveTo(x0, -l * 0.035)
        ..quadraticBezierTo(x0 + (x1 - x0) * 0.25, top, x1, top + l * 0.005)
        ..lineTo(x1, -l * 0.03)
        ..close();
      canvas.drawPath(
        glass,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFE6F4FF), Color(0xFF7FA7C2), Color(0xFF2C4253)],
          ).createShader(glass.getBounds()),
      );
      canvas.drawPath(
        glass,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = l * 0.008
          ..color = const Color(0xFF2A3124),
      );
    }
    // Un éclat de soleil sur la vitre.
    canvas.drawLine(
      Offset(-l * 0.31, -l * 0.07),
      Offset(-l * 0.27, -l * 0.08),
      Paint()
        ..strokeWidth = l * 0.008
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xCCFFFFFF),
    );

    // Les moteurs sur le dos, et leurs tuyères chaudes.
    final engine = RRect.fromRectAndRadius(
      Rect.fromLTWH(-l * 0.06, -l * 0.2, l * 0.22, l * 0.065),
      Radius.circular(l * 0.03),
    );
    canvas.drawRRect(engine, shade(engine.outerRect));
    canvas.drawRRect(engine, ink);
    canvas.drawOval(
      Rect.fromLTWH(-l * 0.065, -l * 0.193, l * 0.03, l * 0.05),
      Paint()..color = const Color(0xFF14180F),
    );
    final exhaust = Rect.fromLTWH(l * 0.15, -l * 0.19, l * 0.05, l * 0.045);
    canvas.drawRRect(
      RRect.fromRectAndRadius(exhaust, Radius.circular(l * 0.01)),
      Paint()..shader = const LinearGradient(colors: [Color(0xFF2A2A28), Color(0xFF6B4A30)]).createShader(exhaust),
    );
    // La chaleur qui sort : une brume qui tremble derrière.
    canvas.drawOval(
      Rect.fromLTWH(l * 0.2, -l * 0.2, l * (0.1 + 0.02 * math.sin(t * 20)), l * 0.06),
      Paint()
        ..color = const Color(0x22C8C0B0)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );

    // Mât et tête du grand rotor.
    canvas.drawRect(Rect.fromLTWH(l * 0.02, -l * 0.25, l * 0.035, l * 0.06), Paint()..color = const Color(0xFF22281C));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(-l * 0.01, -l * 0.27, l * 0.1, l * 0.03), Radius.circular(l * 0.01)),
      Paint()..color = const Color(0xFF151A12),
    );

    // Ailettes avec deux paniers de roquettes, et le canon sous le nez.
    final wing = Path()
      ..moveTo(-l * 0.1, l * 0.02)
      ..lineTo(l * 0.08, l * 0.02)
      ..lineTo(l * 0.06, l * 0.05)
      ..lineTo(-l * 0.12, l * 0.05)
      ..close();
    canvas.drawPath(wing, Paint()..color = const Color(0xFF3B4332));
    for (final px in [-l * 0.13, l * 0.0]) {
      final pod = RRect.fromRectAndRadius(Rect.fromLTWH(px, l * 0.05, l * 0.12, l * 0.04), Radius.circular(l * 0.02));
      canvas.drawRRect(pod, shade(pod.outerRect, const [Color(0xFF7A8070), Color(0xFF3E4438), Color(0xFF22261E)]));
      canvas.drawCircle(Offset(px + l * 0.01, l * 0.07), l * 0.012, Paint()..color = const Color(0xFF111111));
    }
    final gun = Paint()
      ..color = const Color(0xFF1A1E16)
      ..strokeWidth = l * 0.016
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(Offset(-l * 0.33, l * 0.095), l * 0.022, Paint()..color = const Color(0xFF2A3024));
    canvas.drawLine(Offset(-l * 0.33, l * 0.1), Offset(-l * 0.42, l * 0.11), gun);

    // Le train : deux jambes et leurs roues.
    final leg = Paint()
      ..color = const Color(0xFF22281C)
      ..strokeWidth = l * 0.012;
    for (final (x, top, foot, r) in [
      (-l * 0.24, l * 0.08, l * 0.16, l * 0.03),
      (l * 0.08, l * 0.08, l * 0.16, l * 0.033),
      (l * 0.6, -l * 0.015, l * 0.035, l * 0.015),
    ]) {
      canvas.drawLine(Offset(x, top), Offset(x - l * 0.01, foot), leg);
      canvas.drawCircle(Offset(x - l * 0.01, foot + r * 0.4), r, Paint()..color = const Color(0xFF14161A));
      canvas.drawCircle(Offset(x - l * 0.01, foot + r * 0.4), r * 0.45, Paint()..color = const Color(0xFF5A5E66));
    }

    // Le grand rotor : un disque à peine visible, et deux pales qui passent devant et derrière.
    final hub = Offset(l * 0.04, -l * 0.265);
    canvas.drawOval(
      Rect.fromCenter(center: hub, width: l * 1.5, height: l * 0.06),
      Paint()
        ..shader = RadialGradient(
          colors: const [Color(0x40141A10), Color(0x22141A10), Color(0x00141A10)],
          stops: const [0, 0.75, 1],
        ).createShader(Rect.fromCenter(center: hub, width: l * 1.5, height: l * 0.06)),
    );
    final blade = Paint()
      ..strokeWidth = l * 0.018
      ..strokeCap = StrokeCap.round;
    for (var b = 0; b < 2; b++) {
      final a = t * 24 + b * math.pi;
      final reach = math.cos(a) * l * 0.75;
      final depth = math.sin(a);
      blade.color = Color.fromRGBO(20, 25, 16, 0.55 + 0.3 * depth.abs());
      canvas.drawLine(hub, hub + Offset(reach, depth * l * 0.018), blade);
    }

    // Il vise : une petite lumière rouge clignote sous le nez juste avant le tir.
    if (!j.leaving && j.shots > 0 && j.fireT < 0.6 && (t * 10).floor().isEven) {
      canvas.drawCircle(Offset(-l * 0.42, l * 0.1), l * 0.026, Paint()..color = const Color(0xFFFF3B3B));
    }
    canvas.restore();
  }

  /// Un missile en relief : corps cylindrique éclairé par-dessus, ogive rouge, ailerons, flamme et fumée.
  void _drawMissile(Canvas canvas, _Jet j) {
    final l = _jetLength * 0.46;
    canvas.save();
    canvas.translate(j.x, j.y);
    canvas.rotate(math.atan2(-j.drift, j.speed));
    // La fumée blanche reste derrière lui, en boules de plus en plus grandes et pâles.
    for (var i = 0; i < 7; i++) {
      final k = i / 6;
      final x = l * (0.55 + k * 1.5);
      final wob = math.sin(t * 9 + j.y * 0.05 + i * 1.3) * l * 0.03 * k;
      canvas.drawCircle(
        Offset(x, wob),
        l * (0.05 + k * 0.11),
        Paint()..color = Color.fromRGBO(225, 228, 233, 0.42 * (1 - k)),
      );
    }
    // La flamme : un halo orange, puis un cœur blanc-jaune.
    final flicker = 0.75 + 0.25 * math.sin(t * 70 + j.y);
    final flame = Rect.fromLTWH(l * 0.44, -l * 0.075, l * 0.62 * flicker, l * 0.15);
    canvas.drawOval(
      flame,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.6, 0),
          colors: [Color(0xFFFFF6D0), Color(0xEEFFB54A), Color(0x00FF5A1A)],
          stops: [0, 0.35, 1],
        ).createShader(flame)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    // Ailerons de queue (derrière le corps)
    final finRect = Rect.fromLTRB(l * 0.22, -l * 0.17, l * 0.46, l * 0.17);
    final fin = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF9AA3B0), Color(0xFF4A515C)],
      ).createShader(finRect);
    for (final sgn in const [-1.0, 1.0]) {
      canvas.drawPath(
        Path()
          ..moveTo(l * 0.24, sgn * l * 0.05)
          ..lineTo(l * 0.44, sgn * l * 0.17)
          ..lineTo(l * 0.46, sgn * l * 0.05)
          ..close(),
        fin,
      );
    }
    // Le corps : un cylindre, clair en haut, sombre en bas.
    final bodyRect = Rect.fromLTRB(-l * 0.36, -l * 0.065, l * 0.46, l * 0.065);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bodyRect, Radius.circular(l * 0.02)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFFFF), Color(0xFFCDD3DB), Color(0xFF8A929E), Color(0xFF4B525C)],
          stops: [0, 0.3, 0.75, 1],
        ).createShader(bodyRect),
    );
    // Bagues et marques sur le corps
    final ring = Paint()..color = const Color(0x55333A44);
    canvas.drawRect(Rect.fromLTWH(-l * 0.18, -l * 0.065, l * 0.018, l * 0.13), ring);
    canvas.drawRect(Rect.fromLTWH(l * 0.12, -l * 0.065, l * 0.018, l * 0.13), ring);
    canvas.drawRect(Rect.fromLTWH(-l * 0.1, -l * 0.065, l * 0.12, l * 0.03), Paint()..color = const Color(0xFFE8C547));
    // Ailettes avant
    for (final sgn in const [-1.0, 1.0]) {
      canvas.drawPath(
        Path()
          ..moveTo(-l * 0.22, sgn * l * 0.055)
          ..lineTo(-l * 0.14, sgn * l * 0.12)
          ..lineTo(-l * 0.1, sgn * l * 0.055)
          ..close(),
        fin,
      );
    }
    // L'ogive rouge, en relief
    final nose = Path()
      ..moveTo(-l * 0.56, 0)
      ..quadraticBezierTo(-l * 0.46, -l * 0.065, -l * 0.36, -l * 0.065)
      ..lineTo(-l * 0.36, l * 0.065)
      ..quadraticBezierTo(-l * 0.46, l * 0.065, -l * 0.56, 0)
      ..close();
    canvas.drawPath(
      nose,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFF6B6B), Color(0xFFCE1021), Color(0xFF6E0710)],
        ).createShader(Rect.fromLTRB(-l * 0.56, -l * 0.065, -l * 0.36, l * 0.065)),
    );
    // Reflet de lumière sur le dessus
    canvas.drawLine(
      Offset(-l * 0.42, -l * 0.035),
      Offset(l * 0.38, -l * 0.035),
      Paint()
        ..color = const Color(0x99FFFFFF)
        ..strokeWidth = l * 0.012
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  /// Un avion de chasse en relief, nez à gauche, sans aucune marque : gris de combat éclairé par-dessus,
  /// verrière vitrée, entrée d'air, missiles sous l'aile, tuyère et postcombustion.
  void _drawJet(Canvas canvas, _Jet j) {
    if (j.missile) return _drawMissile(canvas, j);
    final l = _jetLength * 1.08;
    canvas.save();
    canvas.translate(j.x, j.y);
    // Un chasseur qui s'en va garde le nez droit : il file devant lui.
    canvas.rotate(j.leaving ? 0 : math.atan2(-j.drift, j.speed) * 0.5);
    final hull = j.part
        ? const [Color(0xFF8DB7E6), Color(0xFF3F6EA3), Color(0xFF1C3A60), Color(0xFF0C1C33)]
        : const [Color(0xFFB4BCC8), Color(0xFF6E7887), Color(0xFF3B4350), Color(0xFF1B2028)];
    Paint shade(Rect r, {List<Color>? colors}) => Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: colors ?? hull,
        stops: const [0, 0.35, 0.72, 1],
      ).createShader(r);

    // Postcombustion : un long cône bleu-blanc puis orange, qui palpite.
    final flicker = 0.8 + 0.2 * math.sin(t * 60 + j.y);
    final burn = Rect.fromLTWH(l * 0.49, -l * 0.04, l * 0.34 * flicker, l * 0.08);
    canvas.drawOval(
      burn.inflate(l * 0.02),
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.7, 0),
          colors: [Color(0xCCFFB24A), Color(0x55FF5A1A), Color(0x00FF3B00)],
        ).createShader(burn.inflate(l * 0.02))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawOval(
      Rect.fromLTWH(l * 0.49, -l * 0.022, l * 0.16 * flicker, l * 0.044),
      Paint()..color = const Color(0xEEFFF4D6),
    );

    // Aile et empennage lointains, plus sombres
    final farWing = Path()
      ..moveTo(-0.02 * l, -0.012 * l)
      ..lineTo(0.3 * l, -0.012 * l)
      ..lineTo(0.38 * l, -0.1 * l)
      ..lineTo(0.27 * l, -0.1 * l)
      ..close();
    canvas.drawPath(farWing, Paint()..color = const Color(0xFF2A303A));

    // La dérive, éclairée côté avant
    final fin = Path()
      ..moveTo(0.24 * l, -0.04 * l)
      ..lineTo(0.37 * l, -0.235 * l)
      ..lineTo(0.455 * l, -0.235 * l)
      ..lineTo(0.47 * l, -0.04 * l)
      ..close();
    final finBox = Rect.fromLTRB(0.24 * l, -0.235 * l, 0.47 * l, -0.04 * l);
    canvas.drawPath(fin, Paint()..shader = LinearGradient(colors: [hull[0], hull[2]]).createShader(finBox));
    canvas.drawLine(
      Offset(0.375 * l, -0.225 * l),
      Offset(0.26 * l, -0.05 * l),
      Paint()
        ..color = const Color(0x55FFFFFF)
        ..strokeWidth = l * 0.006,
    );

    // Le fuselage
    final body = Path()
      ..moveTo(-0.52 * l, 0.012 * l)
      ..cubicTo(-0.45 * l, -0.015 * l, -0.38 * l, -0.035 * l, -0.3 * l, -0.04 * l)
      ..lineTo(-0.06 * l, -0.052 * l)
      ..cubicTo(0.1 * l, -0.055 * l, 0.3 * l, -0.05 * l, 0.46 * l, -0.04 * l)
      ..lineTo(0.5 * l, -0.03 * l)
      ..lineTo(0.5 * l, 0.032 * l)
      ..lineTo(0.42 * l, 0.05 * l)
      ..lineTo(-0.06 * l, 0.062 * l)
      ..cubicTo(-0.2 * l, 0.06 * l, -0.32 * l, 0.045 * l, -0.42 * l, 0.03 * l)
      ..close();
    canvas.drawPath(body, shade(Rect.fromLTRB(-0.52 * l, -0.055 * l, 0.5 * l, 0.062 * l)));
    // Reflet le long du dos : la lumière du soleil
    canvas.drawPath(
      Path()
        ..moveTo(-0.38 * l, -0.03 * l)
        ..cubicTo(-0.1 * l, -0.046 * l, 0.2 * l, -0.044 * l, 0.44 * l, -0.034 * l),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = l * 0.01
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x66FFFFFF)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1),
    );
    // Lignes de tôle, discrètes
    final panel = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = const Color(0x33000000);
    for (final x in const [-0.18, 0.08, 0.3]) {
      canvas.drawLine(Offset(x * l, -0.05 * l), Offset(x * l, 0.058 * l), panel);
    }
    // L'entrée d'air, sous la verrière
    final intake = Path()
      ..moveTo(-0.16 * l, 0.004 * l)
      ..lineTo(-0.02 * l, 0.0)
      ..lineTo(-0.02 * l, 0.058 * l)
      ..lineTo(-0.12 * l, 0.058 * l)
      ..close();
    canvas.drawPath(
      intake,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF05070A), Color(0xFF2A303A)],
        ).createShader(Rect.fromLTRB(-0.16 * l, 0, -0.02 * l, 0.058 * l)),
    );
    // La verrière : du verre fumé qui reflète le ciel
    final canopy = Path()
      ..moveTo(-0.36 * l, -0.032 * l)
      ..cubicTo(-0.3 * l, -0.1 * l, -0.16 * l, -0.105 * l, -0.08 * l, -0.05 * l)
      ..close();
    final canopyBox = Rect.fromLTRB(-0.36 * l, -0.105 * l, -0.08 * l, -0.03 * l);
    canvas.drawPath(
      canopy,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFBFE2FF), Color(0xFF3D6F9E), Color(0xFF0E2236)],
          stops: [0, 0.4, 1],
        ).createShader(canopyBox),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-0.3 * l, -0.06 * l)
        ..quadraticBezierTo(-0.24 * l, -0.088 * l, -0.17 * l, -0.084 * l),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = l * 0.008
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xCCFFFFFF),
    );
    // La tuyère, en métal brûlé
    final nozzle = Rect.fromLTRB(0.455 * l, -0.033 * l, 0.505 * l, 0.034 * l);
    canvas.drawRect(
      nozzle,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF9C8F80), Color(0xFF4E453C), Color(0xFF1E1A16)],
        ).createShader(nozzle),
    );
    // Missiles sous l'aile
    for (final dy in const [0.098, 0.128]) {
      final m = Rect.fromLTRB(0.0, dy * l, 0.22 * l, (dy + 0.022) * l);
      canvas.drawRRect(
        RRect.fromRectAndRadius(m, Radius.circular(l * 0.01)),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF4F6F8), Color(0xFFA9B0BA), Color(0xFF59616C)],
          ).createShader(m),
      );
      canvas.drawPath(
        Path()
          ..moveTo(-0.035 * l, (dy + 0.011) * l)
          ..lineTo(0.0, dy * l)
          ..lineTo(0.0, (dy + 0.022) * l)
          ..close(),
        Paint()..color = const Color(0xFFCE1021),
      );
    }
    // L'aile proche, en flèche, avec son ombre
    final wing = Path()
      ..moveTo(-0.1 * l, 0.03 * l)
      ..lineTo(0.27 * l, 0.034 * l)
      ..lineTo(0.37 * l, 0.105 * l)
      ..lineTo(0.2 * l, 0.105 * l)
      ..close();
    canvas.drawPath(
      wing,
      shade(Rect.fromLTRB(-0.1 * l, 0.03 * l, 0.37 * l, 0.105 * l), colors: [hull[1], hull[2], hull[3], hull[3]]),
    );
    canvas.drawLine(
      Offset(-0.08 * l, 0.032 * l),
      Offset(0.26 * l, 0.036 * l),
      Paint()
        ..color = const Color(0x55FFFFFF)
        ..strokeWidth = l * 0.006,
    );
    // L'empennage horizontal
    canvas.drawPath(
      Path()
        ..moveTo(0.34 * l, 0.02 * l)
        ..lineTo(0.5 * l, 0.03 * l)
        ..lineTo(0.5 * l, 0.075 * l)
        ..lineTo(0.43 * l, 0.075 * l)
        ..close(),
      Paint()..color = hull[2],
    );
    if (j.part) {
      // La bande jaune des avions du Sud-Kasaï.
      canvas.drawRect(Rect.fromLTRB(0.02 * l, -0.05 * l, 0.12 * l, 0.06 * l), Paint()..color = ChachaColors.yellow);
    }
    // Feu clignotant rouge en haut de la dérive
    if ((t * 2 + j.y) % 1 < 0.3) {
      Scenery.glow(canvas, Offset(0.44 * l, -0.235 * l), 2 * _unit, const Color(0xFFFF3B3B));
    }
    canvas.restore();
  }

  void _drawTraffic(Canvas canvas, _Traffic tr) {
    final len = planeLength * tr.scale;
    if (_d3 == null) _drawTrafficPlane(canvas, tr, len);
    final label = tr.label ??= TextPainter(
      text: TextSpan(
        text: tr.airline.name,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.85),
          fontSize: 11 * _unit,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(canvas, Offset(tr.x - label.width / 2, tr.y + len * 0.2));
  }

  void _drawTrafficPlane(Canvas canvas, _Traffic tr, double len) {
    canvas.save();
    canvas.translate(tr.x, tr.y);
    // Il vient en face : on le dessine tourné vers la gauche, un peu voilé par la distance.
    canvas.scale(-1, 1);
    canvas.translate(-len / 2, -len / 4);
    canvas.saveLayer(
      Rect.fromLTWH(-len * 0.1, -len * 0.1, len * 1.2, len * 0.7),
      Paint()..color = const Color(0xD9FFFFFF),
    );
    AircraftPainter.paint(canvas, Size(len, len / 2), tr.type, tr.airline.livery, propPhase: t * 40, blink: t);
    canvas.restore();
    canvas.restore();
  }

  /// L'aérogare et son enseigne sur le toit : « Bienvenue à l'aéroport de Luano », avec la ville dessous.
  TextPainter? _signText;
  String? _signFor;

  void _drawTerminal(Canvas canvas, Offset base, double dusk) {
    final u = _unit;
    final w = 360 * u, h = 64 * u;
    if (base.dx > _w + 40 * u || base.dx + w < -40 * u) return;
    final name = _airport?.nameAt(year) ?? "N'djili";
    final city = _airport?.cityAt(year) ?? (year < 1966.4 ? 'Léopoldville' : 'Kinshasa');
    final key = '$name|$city|$u';
    if (_signFor != key) {
      _signFor = key;
      _signText = TextPainter(
        text: TextSpan(
          children: [
            TextSpan(
              text: 'Bienvenue à l\'aéroport de $name\n',
              style: TextStyle(color: const Color(0xFF0B2A7E), fontSize: 13 * u, fontWeight: FontWeight.w900),
            ),
            TextSpan(
              text: city.toUpperCase(),
              style: TextStyle(
                color: const Color(0xFFCE1021),
                fontSize: 10 * u,
                fontWeight: FontWeight.w900,
                letterSpacing: 2 * u,
              ),
            ),
          ],
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();
    }
    final body = Rect.fromLTWH(base.dx, base.dy - h, w, h);
    canvas.drawRect(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF3F5F8), Color(0xFFC3CBD6)],
        ).createShader(body),
    );
    // La grande baie vitrée, éclairée le soir
    final glass = Rect.fromLTWH(base.dx + 12 * u, base.dy - h + 14 * u, w - 24 * u, 28 * u);
    canvas.drawRect(
      glass,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(const Color(0xFF8CC2EE), const Color(0xFFFFE2A0), dusk)!,
            Color.lerp(const Color(0xFF2B5C8E), const Color(0xFFE0A24A), dusk)!,
          ],
        ).createShader(glass),
    );
    final mullion = Paint()
      ..color = const Color(0xFF55606E)
      ..strokeWidth = 1.4 * u;
    for (var x = glass.left; x <= glass.right; x += 22 * u) {
      canvas.drawLine(Offset(x, glass.top), Offset(x, glass.bottom), mullion);
    }
    // Les portes d'entrée
    for (final dx in const [0.3, 0.62]) {
      canvas.drawRect(
        Rect.fromLTWH(base.dx + w * dx, base.dy - 18 * u, 26 * u, 18 * u),
        Paint()..color = const Color(0xFF34404F),
      );
    }
    // Le toit
    canvas.drawRect(
      Rect.fromLTWH(base.dx - 10 * u, base.dy - h - 7 * u, w + 20 * u, 8 * u),
      Paint()..color = const Color(0xFF7D8896),
    );
    // L'enseigne, sur deux poteaux
    final sign = _signText!;
    final board = Rect.fromCenter(
      center: Offset(base.dx + w / 2, base.dy - h - 7 * u - 12 * u - (sign.height + 12 * u) / 2),
      width: sign.width + 44 * u,
      height: sign.height + 12 * u,
    );
    final post = Paint()..color = const Color(0xFF55606E);
    for (final x in [board.left + 18 * u, board.right - 18 * u]) {
      canvas.drawRect(Rect.fromLTWH(x - 2 * u, board.bottom, 4 * u, 12 * u), post);
    }
    final plate = RRect.fromRectAndRadius(board, Radius.circular(6 * u));
    canvas.drawRRect(plate.shift(Offset(0, 2.5 * u)), Paint()..color = const Color(0x55000000));
    canvas.drawRRect(plate, Paint()..color = Colors.white);
    canvas.drawRRect(
      plate,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 * u
        ..color = const Color(0xFF1748C2),
    );
    // Le drapeau du pays de l'époque, au bout de l'enseigne
    FlagPainter.paintFlag(
      canvas,
      Rect.fromLTWH(board.left + 7 * u, board.center.dy - 6 * u, 18 * u, 12 * u),
      flagAt(year).style,
    );
    sign.paint(canvas, Offset(board.center.dx - sign.width / 2 + 9 * u, board.center.dy - sign.height / 2));
    if (dusk > 0.3) {
      canvas.drawRRect(plate, Paint()..color = Color.fromRGBO(255, 240, 200, 0.12 * dusk));
    }
  }

  // ------------------------------------------------------------- pièces qui volent vers les compteurs

  /// Ce qu'on attrape s'envole en arc jusqu'à son compteur, qui sautille en le recevant.
  void _fly(_FlyKind kind, double x, double y, String target, {int n = 1}) {
    final to = anchors[target];
    if (to == null || _flyers.length > 48) return;
    for (var i = 0; i < n; i++) {
      final from = Offset(
        x + (n > 1 ? (_rng.nextDouble() - 0.5) * 34 * _unit : 0),
        y + (n > 1 ? (_rng.nextDouble() - 0.5) * 24 * _unit : 0),
      );
      final ctrl =
          Offset.lerp(from, to, 0.3)! +
          Offset((_rng.nextDouble() - 0.5) * 120 * _unit, -(70 + _rng.nextDouble() * 60) * _unit);
      _flyers.add(_Flyer(kind, from, ctrl, target, i * 0.06));
    }
  }

  void _updateFlyers(double dt) {
    for (final f in _flyers) {
      if (f.delay > 0) {
        f.delay -= dt;
        continue;
      }
      f.age += dt;
      if (f.age >= _Flyer.life) {
        switch (f.target) {
          case 'money':
            bumpMoney.value++;
          case 'points':
            bumpPoints.value++;
          case 'fuel':
            bumpFuel.value++;
        }
      }
    }
    _flyers.removeWhere((f) => f.age >= _Flyer.life);
  }

  void _drawFlyers(Canvas canvas) {
    for (final f in _flyers) {
      if (f.delay > 0) continue;
      final to = anchors[f.target];
      if (to == null) continue;
      final k = Curves.easeInOutCubic.transform((f.age / _Flyer.life).clamp(0.0, 1.0));
      final p = Offset.lerp(Offset.lerp(f.from, f.ctrl, k)!, Offset.lerp(f.ctrl, to, k)!, k)!;
      final scale = (1 + math.sin(k * math.pi) * 0.55) * (1 - k * 0.3);
      // Une petite traînée lumineuse derrière la pièce.
      canvas.drawCircle(p, 12 * _unit * scale, Paint()..color = const Color(0x33FFF3B0));
      switch (f.kind) {
        case _FlyKind.coin:
          _drawCoin(canvas, p, 9 * _unit * scale, f.age);
        case _FlyKind.star:
          _drawStarShape(canvas, p, 9 * _unit * scale);
        case _FlyKind.drop:
          _drawDrop(canvas, p, 9 * _unit * scale);
      }
    }
  }

  /// Une pièce d'or qui tourne sur elle-même.
  void _drawCoin(Canvas canvas, Offset c, double r, double age) {
    final spin = math.cos(age * 14).abs() * 0.75 + 0.25;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(spin, 1);
    final box = Rect.fromCircle(center: Offset.zero, radius: r);
    canvas.drawCircle(Offset.zero, r, Paint()..color = const Color(0xFFB7791F));
    canvas.drawCircle(
      Offset.zero,
      r * 0.86,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.4),
          colors: [Color(0xFFFFF6B8), Color(0xFFFFD233), Color(0xFFE2A100)],
          stops: [0, 0.45, 1],
        ).createShader(box),
    );
    canvas.drawCircle(
      Offset.zero,
      r * 0.58,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.12
        ..color = const Color(0x99B7791F),
    );
    canvas.drawCircle(Offset(-r * 0.32, -r * 0.36), r * 0.18, Paint()..color = const Color(0xDDFFFFFF));
    canvas.restore();
  }

  void _drawStarShape(Canvas canvas, Offset c, double r) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final rr = i.isEven ? r : r * 0.45;
      final pt = c + Offset(math.cos(a) * rr, math.sin(a) * rr);
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFB77B00));
    canvas.drawPath(
      path.shift(Offset(0, -r * 0.08)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFF7C2), Color(0xFFFFD233)],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }

  /// Une goutte de kérosène, rouge orangé, qui file vers la jauge.
  void _drawDrop(Canvas canvas, Offset c, double r) {
    final path = Path()
      ..moveTo(c.dx, c.dy - r * 1.3)
      ..quadraticBezierTo(c.dx + r * 1.1, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - r * 1.1, c.dy, c.dx, c.dy - r * 1.3)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFC27A), Color(0xFFFF5A3C), Color(0xFFB3122B)],
        ).createShader(Rect.fromCircle(center: c, radius: r * 1.3)),
    );
    canvas.drawCircle(c + Offset(-r * 0.3, -r * 0.1), r * 0.22, Paint()..color = const Color(0xCCFFFFFF));
  }

  // ------------------------------------------------------------- épreuves de paix (1975 – 2026)

  /// Un nouvel obstacle de temps en temps, plus souvent d'une décennie à l'autre : en 1975 toutes les 16 à 22 s,
  /// en 2026 toutes les 7 à 11 s. Jamais pendant une guerre, un orage d'événement, l'entretien ou l'arrivée.
  void _spawnHazards() {
    if (year < 1975 || phase != FlightPhase.cruising || _zone != null || year < stormUntil) return;
    if (_straightT >= 0 || _finaleT >= 0 || _maintT >= 0 || t < _calmUntil || t < _turbUntil) return;
    if (_hazards.isNotEmpty || t < _nextHazard) return;
    final k = ((year - 1975) / 51).clamp(0.0, 1.0);
    _nextHazard = t + 16 - 9 * k + _rng.nextDouble() * (6 - 2 * k);
    // La saison sèche (juin à septembre) : les feux de brousse reviennent plus souvent.
    final dry = year % 1 > 0.42 && year % 1 < 0.78;
    final kinds = <_HazardKind?>[
      _HazardKind.strike,
      _HazardKind.strike,
      _HazardKind.smoke,
      if (dry) _HazardKind.smoke,
      if (year >= 1980) null,
      if (year >= 1978) _HazardKind.twister,
      if (year >= 1985) _HazardKind.wall,
      if (year >= 2000) ...[_HazardKind.twister, _HazardKind.wall],
      if (year >= 2016) ...[_HazardKind.drone, _HazardKind.drone],
    ];
    final pick = kinds[_rng.nextInt(kinds.length)];
    switch (pick) {
      case null:
        _turbUntil = t + 6 + 3 * k;
        _turbPower = 0.55 + 0.5 * k;
        _hazardIntro('Turbulences', 'L\'air secoue l\'avion · tiens bien ta ligne');
      case _HazardKind.strike:
        final n = 1 + (k > 0.35 && _rng.nextDouble() < k ? 1 : 0);
        for (var i = 0; i < n; i++) {
          final size = _h * (0.32 + 0.12 * k);
          final aim = i == 0 ? planeY : (planeY < _h * 0.5 ? _h * 0.7 : _h * 0.3);
          final y = (aim - size * 0.55 + (_rng.nextDouble() - 0.5) * _h * 0.15).clamp(_h * 0.06, _h * 0.58);
          _hazards.add(_Hazard(_HazardKind.strike, _w + (80 + i * 300) * _unit, y, size, _rng.nextDouble()));
        }
        _hazardIntro('Foudre !', 'Le nuage noir s\'allume avant l\'éclair · ne reste pas dessous');
      case _HazardKind.twister:
        // La tornade pend sous un nuage noir : sa pointe monte et descend. On passe dessous.
        _hazards.add(_Hazard(_HazardKind.twister, _w + 150 * _unit, _h * (0.46 + 0.08 * k), _h * 0.05, _rng.nextDouble() * 6));
        _hazardIntro('Tornade !', 'Elle pend sous le nuage noir · passe en dessous');
      case _HazardKind.wall:
        // Deux masses noires, un seul passage clair entre elles, qui bouge doucement.
        _hazards.add(
          _Hazard(_HazardKind.wall, _w + 170 * _unit, _h * (0.36 + _rng.nextDouble() * 0.24), _h * (0.40 - 0.07 * k), _rng.nextDouble() * 6),
        );
        _hazardIntro('Mur d\'orage', 'Un seul passage clair · vise le milieu');
      case _HazardKind.smoke:
        final n = 1 + (_rng.nextDouble() < k ? 1 : 0);
        for (var i = 0; i < n; i++) {
          final top = _h * (0.62 - 0.2 * k - _rng.nextDouble() * 0.12);
          _hazards.add(
            _Hazard(_HazardKind.smoke, _w + (70 + i * 280) * _unit, top, (64 + 20 * k) * _unit, _rng.nextDouble() * 6),
          );
        }
        _hazardIntro('Feux de brousse', 'La fumée abîme l\'avion · passe au-dessus');
      case _HazardKind.drone:
        final n = 1 + _rng.nextInt(year >= 2020 ? 3 : 2);
        for (var i = 0; i < n; i++) {
          final base = (planeY + (i - (n - 1) / 2) * _h * 0.22 + (_rng.nextDouble() - 0.5) * _h * 0.1).clamp(
            _h * 0.15,
            _h * 0.85,
          );
          _hazards.add(_Hazard(_HazardKind.drone, _w + (50 + i * 110) * _unit, base, base, _rng.nextDouble() * 6));
        }
        _hazardIntro('Des drones dans le ciel', 'Depuis 2016, ils volent partout · évite-les');
    }
  }

  /// La première fois, on explique l'obstacle en une ligne.
  void _hazardIntro(String title, String line) {
    if (!_hazardSaid.add(title)) return;
    _queueBanner(FlightBanner(title, line, color: const Color(0xFFFFD34D)), first: true);
  }

  void _updateHazards(double dt, double move) {
    _smokeVeil = math.max(0, _smokeVeil - dt * 0.6);
    if (t < _turbUntil && phase == FlightPhase.cruising) shake = math.max(shake, 0.05 * _turbPower);
    final flying = phase == FlightPhase.cruising;
    for (final h in _hazards) {
      h.age += dt;
      switch (h.kind) {
        case _HazardKind.strike:
          h.x -= move;
          final cyc = (h.age + h.phase) % 1.2;
          if (cyc > 0.95 && cyc - dt <= 0.95) flash = math.max(flash, 0.2);
          final inside = (planeX - h.x).abs() < 24 * _unit + planeLength * 0.3 && planeY > h.y && planeY < h.y + h.size;
          if (cyc > 0.95 && !h.hit && inside && flying && invulnerable <= 0) {
            h.hit = true;
            flash = math.max(flash, 0.6);
            _hazardHit('Foudre');
          }
        case _HazardKind.smoke:
          h.x -= move;
          final inside = (planeX - h.x).abs() < h.size * 0.5 + planeLength * 0.3 && planeY > h.y;
          if (!h.hit && inside && flying && invulnerable <= 0) {
            h.hit = true;
            _hazardStreak = 0;
            _smokeVeil = 1;
            condition = math.max(0, condition - _hurt(10));
            shake = math.max(shake, 0.2);
            _float('Fumée des feux de brousse · −10 % état', planeX, planeY - 40 * _unit, const Color(0xFFFFB04A));
            HapticFeedback.lightImpact();
          }
        case _HazardKind.twister:
          h.x -= move * 0.92;
          final tip = _twisterTip(h);
          shake = math.max(shake, 0.10 * (1 - ((h.x - planeX).abs() / (_w * 0.35)).clamp(0.0, 1.0)));
          if (!h.hit && (planeX - h.x).abs() < 20 * _unit + planeLength * 0.3 && planeY < tip && flying && invulnerable <= 0) {
            h.hit = true;
            _turbulence = math.max(_turbulence, 1.6);
            _hazardHit('Tornade');
          }
        case _HazardKind.wall:
          h.x -= move * 0.95;
          final mid = _wallGap(h);
          if (!h.hit && (planeX - h.x).abs() < 34 * _unit + planeLength * 0.3 && (planeY - mid).abs() > h.size / 2 && flying && invulnerable <= 0) {
            h.hit = true;
            flash = math.max(flash, 0.6);
            _hazardHit('Mur d\'orage');
          }
        case _HazardKind.drone:
          h.x -= move + 110 * _unit * dt;
          h.y = h.size + math.sin(h.age * 2.6 + h.phase) * 40 * _unit;
          if (!h.hit && flying && invulnerable <= 0 && _hits(h.x, h.y, 14 * _unit)) {
            h.hit = true;
            _burst(h.x, h.y, 16, const [Color(0xFF2A2F38), Color(0xFFFFB04A), Colors.white], speed: 220, size: 3);
            _hazardHit('Drone');
          }
      }
      if (!h.passed && h.x < planeX - planeLength * 0.5) {
        h.passed = true;
        if (!h.hit && flying) _hazardPassed(h);
      }
    }
    _hazards.removeWhere((h) => h.x < -140 * _unit || (h.kind == _HazardKind.drone && h.hit));
  }

  /// La hauteur de la pointe de la tornade, et le milieu du passage dans le mur d'orage.
  double _twisterTip(_Hazard h) => h.y + math.sin(h.age * 1.3 + h.phase) * h.size;
  double _wallGap(_Hazard h) => h.y + math.sin(h.age * 0.8 + h.phase) * _h * 0.05;

  void _hazardHit(String why) {
    if (_finaleT >= 0) return _finaleJolt(why);
    _hazardStreak = 0;
    _loseLife(why);
    HapticFeedback.mediumImpact();
  }

  /// Un obstacle passé sans le toucher. Frôlé de près : « Pilo ! ». Cinq de suite : une prime.
  void _hazardPassed(_Hazard h) {
    _hazardStreak++;
    final close = switch (h.kind) {
      _HazardKind.drone => (h.y - planeY).abs() < 70 * _unit,
      _HazardKind.strike => (planeY - h.y).abs() < 60 * _unit || (planeY - (h.y + h.size)).abs() < 60 * _unit,
      _HazardKind.smoke => (planeY - h.y).abs() < 50 * _unit,
      _HazardKind.twister => (planeY - _twisterTip(h)).abs() < 50 * _unit,
      _HazardKind.wall => true,
    };
    if (close) {
      score += 50;
      _float('Pilo ! +50 points', planeX, planeY - planeLength * 0.4, ChachaColors.yellow);
    }
    if (_hazardStreak % 5 == 0) {
      score += 150;
      money += 40;
      _float(
        'Série de $_hazardStreak · +150 points · +${_cash(40)} ${currencyAt(year)}',
        planeX,
        planeY - planeLength * 0.75,
        const Color(0xFF7CF29A),
      );
      _burst(planeX, planeY, 18, const [ChachaColors.yellow, Colors.white, Color(0xFF7CF29A)], speed: 220, size: 3);
      _fly(_FlyKind.coin, planeX, planeY, 'money', n: 4);
      onSound?.call('etoile');
    }
    if (close) _fly(_FlyKind.star, planeX, planeY, 'points', n: 2);
    _pushHud();
  }

  void _drawHazards(Canvas canvas, Size s) {
    for (final h in _hazards) {
      if (_d3 != null) break;
      switch (h.kind) {
        case _HazardKind.strike:
          _drawStrike(canvas, h);
        case _HazardKind.smoke:
          _drawSmoke(canvas, h);
        case _HazardKind.drone:
          _drawDrone(canvas, h);
        case _HazardKind.twister:
          final tip = _twisterTip(h);
          for (var i = 0; i < 16; i++) {
            final k = i / 15, w = (12 + 70 * (1 - k)) * _unit;
            canvas.drawOval(
              Rect.fromCenter(center: Offset(h.x + math.sin(h.age * 5 + i * 0.6) * 9 * _unit, tip * k), width: w, height: 18 * _unit),
              Paint()..color = Color.fromRGBO(70, 74, 84, 0.55),
            );
          }
        case _HazardKind.wall:
          final mid = _wallGap(h), p = Paint()..color = const Color(0xDD23262E);
          for (var i = 0; i < 9; i++) {
            final up = i.isEven, y = mid + (up ? -1 : 1) * (h.size / 2 + (30 + (i ~/ 2) * 46) * _unit);
            canvas.drawCircle(Offset(h.x + math.sin(i * 2.3) * 22 * _unit, y), 46 * _unit, p);
          }
      }
    }
    if (_smokeVeil > 0) {
      canvas.drawRect(Offset.zero & s, Paint()..color = Color.fromRGBO(58, 52, 48, 0.5 * _smokeVeil));
    }
    // Les turbulences : le vent passe en traits rapides.
    if (t < _turbUntil) {
      final k = math.min(1.0, _turbUntil - t);
      final wind = Paint()
        ..color = Color.fromRGBO(255, 255, 255, 0.28 * k)
        ..strokeWidth = 1.6 * _unit
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 16; i++) {
        final span = _w + 240 * _unit;
        final x = _w + 120 * _unit - (t * 1100 * _unit + i * 263 * _unit) % span;
        final y = ((i * 0.618) % 1) * _h + math.sin(t * 3 + i) * 10 * _unit;
        canvas.drawLine(Offset(x, y), Offset(x + (50 + i % 4 * 18) * _unit, y - 4 * _unit), wind);
      }
    }
  }

  void _drawStrike(Canvas canvas, _Hazard h) {
    final r = 46 * _unit;
    final cyc = (h.age + h.phase) % 1.2;
    final on = cyc > 0.95;
    final warn = on ? 1.0 : cyc / 0.95;
    final top = h.y + r * 0.45, bottom = h.y + h.size;
    final col = Rect.fromLTRB(h.x - 24 * _unit, top, h.x + 24 * _unit, bottom);
    // La zone dangereuse s'allume de plus en plus fort avant chaque éclair.
    canvas.drawRRect(
      RRect.fromRectAndRadius(col, Radius.circular(24 * _unit)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.fromRGBO(255, 226, 110, 0.12 + 0.32 * warn * warn),
            Color.fromRGBO(255, 226, 110, 0.04 + 0.1 * warn),
            const Color.fromRGBO(255, 226, 110, 0),
          ],
        ).createShader(col),
    );
    if (on) {
      final path = Path()..moveTo(h.x, top);
      var y = top;
      var i = 0;
      while (y < bottom) {
        y = math.min(bottom, y + 16 * _unit);
        i++;
        path.lineTo(h.x + (i.isEven ? 1 : -1) * (5 + (h.phase * 13 + i * 3) % 6) * _unit, y);
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 12 * _unit
          ..color = const Color(0x667FA8FF)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2 * _unit
          ..strokeJoin = StrokeJoin.round
          ..color = Colors.white,
      );
    }
    Scenery.cloud(canvas, Offset(h.x, h.y), r, storm: true, flash: on ? 1 : 0.15 * warn);
  }

  void _drawSmoke(Canvas canvas, _Hazard h) {
    final w = h.size;
    // Le feu au sol, puis la colonne de fumée qui monte en volutes.
    final fire = Rect.fromCenter(center: Offset(h.x, _h), width: w * 1.6, height: 70 * _unit);
    canvas.drawOval(
      fire,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xDDFFC04A), Color(0x99FF6A1A), Color(0x00FF4A10)],
        ).createShader(fire),
    );
    for (var i = 0; i < 10; i++) {
      final k = (h.age * 0.32 + i / 10) % 1;
      final y = _h - (_h - h.y) * k;
      final r = w * (0.32 + 0.34 * k);
      final x = h.x + math.sin(h.phase + k * 5 + t * 0.8) * w * 0.16 * k;
      final shade = (1 - k) * 0.25;
      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()..color = Color.fromRGBO((62 + 40 * shade).round(), 58, 56, 0.62 * (1 - k * 0.45)),
      );
      canvas.drawCircle(
        Offset(x - r * 0.3, y - r * 0.32),
        r * 0.5,
        Paint()..color = Color.fromRGBO(150, 144, 138, 0.18 * (1 - k * 0.5)),
      );
    }
  }

  void _drawDrone(Canvas canvas, _Hazard h) {
    final u = _unit;
    canvas.save();
    canvas.translate(h.x, h.y);
    canvas.rotate(math.cos(h.age * 2.6 + h.phase) * 0.14);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(0, 16 * u), width: 30 * u, height: 5 * u),
      Paint()
        ..color = const Color(0x33000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    final arm = Paint()
      ..color = const Color(0xFF2A2F38)
      ..strokeWidth = 3 * u
      ..strokeCap = StrokeCap.round;
    for (final sx in const [-1.0, 1.0]) {
      canvas.drawLine(Offset.zero, Offset(sx * 22 * u, -6 * u), arm);
      canvas.drawRect(
        Rect.fromCenter(center: Offset(sx * 22 * u, -8 * u), width: 3.5 * u, height: 5 * u),
        Paint()..color = const Color(0xFF15181D),
      );
      final spin = 0.55 + 0.45 * math.sin(t * 55 + sx).abs();
      canvas.drawOval(
        Rect.fromCenter(center: Offset(sx * 22 * u, -11 * u), width: 28 * u * spin, height: 3.5 * u),
        Paint()..color = const Color(0xA0D5DEE8),
      );
    }
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 24 * u, height: 11 * u),
      Radius.circular(5.5 * u),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF8A93A3), Color(0xFF353B46), Color(0xFF14171C)],
        ).createShader(body.outerRect),
    );
    canvas.drawRRect(body.shift(Offset(0, -2.5 * u)).deflate(3 * u), Paint()..color = const Color(0x33FFFFFF));
    canvas.drawCircle(Offset(-6 * u, 6.5 * u), 3.4 * u, Paint()..color = const Color(0xFF0E1014));
    canvas.drawCircle(Offset(-6.8 * u, 5.7 * u), 1.2 * u, Paint()..color = const Color(0xFF7FB2FF));
    if ((t * 3 + h.phase) % 1 < 0.5) Scenery.glow(canvas, Offset(-11 * u, 0), 2 * u, const Color(0xFFFF3B3B));
    Scenery.glow(canvas, Offset(11 * u, 0), 1.6 * u, const Color(0xFF3BFF7A));
    canvas.restore();
  }

  void _drawBird(Canvas canvas, _Bird b) {
    final flap = math.sin(t * 14 + b.phase) * 8 * _unit;
    final w = 16 * _unit;
    final path = Path()
      ..moveTo(b.x - w, b.y - flap)
      ..quadraticBezierTo(b.x - w * 0.4, b.y - flap * 0.2, b.x, b.y)
      ..quadraticBezierTo(b.x + w * 0.4, b.y - flap * 0.2, b.x + w, b.y - flap);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4 * _unit
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF2A2A35),
    );
  }

  /// La pluie tombe en bas, sous les nuages d'orage.
  /// L'avion vole au-dessus des nuages : la pluie tombe sous lui, depuis la couche grise d'en bas.
  double get _rainTop => math.max(_h * 0.62, planeY + planeLength * 0.3);

  void _drawRain(Canvas canvas, Size s, double amount) {
    final top = _rainTop;
    // La couche de nuages gris d'où tombe la pluie.
    // Un dégradé doux plutôt qu'un flou : le même nuage, bien moins de travail pour le téléphone.
    final grey = Color.fromRGBO(70, 80, 105, 0.55 * amount);
    for (var i = 0; i < 9; i++) {
      final x = ((i * 150 * _unit - worldX * 0.5) % (_w + 300 * _unit)) - 150 * _unit;
      final c = Offset(x, top + (i % 3) * 8 * _unit);
      final r = (60 + (i * 23) % 30) * _unit * 1.25;
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              grey,
              grey.withValues(alpha: grey.a * 0.6),
              grey.withValues(alpha: 0),
            ],
            stops: const [0, 0.6, 1],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }
    final paint = Paint()
      ..strokeWidth = 1.4 * _unit
      ..color = Color.fromRGBO(200, 215, 240, 0.4 * amount);
    final n = (60 * amount).round();
    final fall = _h - top + 20 * _unit;
    for (var i = 0; i < n; i++) {
      final seed = i * 97.31;
      final x = ((seed * 13.7 + worldX * 0.6) % (_w + 60)) - 30;
      final y = top + 20 * _unit + ((seed * 7.9 + t * 900 * _unit) % fall);
      canvas.drawLine(Offset(x, y), Offset(x - 6 * _unit, y + 18 * _unit), paint);
    }
  }

  void _drawBolt(Canvas canvas, Size s) {
    final r = math.Random((_boltX * 1000).round());
    final path = Path()..moveTo(_boltX, _rainTop);
    var x = _boltX, y = _rainTop;
    for (var i = 0; i < 40 && y < _h; i++) {
      y += _h * (0.04 + r.nextDouble() * 0.04);
      x += (r.nextDouble() - 0.5) * 40 * _unit;
      path.lineTo(x, y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7 * _unit
        ..color = Color.fromRGBO(170, 200, 255, 0.35 * _bolt),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2 * _unit
        ..color = Color.fromRGBO(255, 255, 255, _bolt),
    );
  }

  /// Le feu de l'avion touché à mort : une flamme sur l'aile, une sur la queue,
  /// et le brasier au sol après l'impact. Des flammes dessinées, sans flou : c'est léger.
  void _drawPlaneFire(Canvas canvas) {
    final len = planeLength;
    final c = math.cos(pitch), s = math.sin(pitch);
    Offset along(double k) => Offset(planeX + c * len * k * _facing, planeY + s * len * k);
    final grow = phase == FlightPhase.crashed ? math.min(1.0, phaseTime * 1.5 + 0.3) : 0.7;
    _flame(canvas, along(0.02), len * 0.2 * grow, 0);
    _flame(canvas, along(-0.3), len * 0.14 * grow, 1.7);
    if (_impact || _wrecked) {
      _flame(canvas, Offset(planeX - len * 0.25, planeY + len * 0.12), len * 0.3, 3.1);
      _flame(canvas, Offset(planeX + len * 0.2, planeY + len * 0.14), len * 0.24, 4.4);
    }
  }

  void _flame(Canvas canvas, Offset at, double size, double seed) {
    const colors = [Color(0xE6D7261E), Color(0xF2FF7A1E), Color(0xFFFFD34D), Color(0xFFFFF5C8)];
    for (var i = 0; i < colors.length; i++) {
      final k = 1 - i * 0.22;
      final flick = 1 + 0.18 * math.sin(t * (13 + i * 3) + seed * 5) + 0.08 * math.sin(t * 31 + seed);
      final w = size * 0.55 * k, h = size * 1.25 * k * flick;
      final sway = math.sin(t * 7 + seed + i) * size * 0.12;
      final base = at.translate(0, size * 0.25 - i * size * 0.04);
      canvas.drawPath(
        Path()
          ..moveTo(base.dx - w / 2, base.dy)
          ..quadraticBezierTo(base.dx - w * 0.6, base.dy - h * 0.55, base.dx + sway, base.dy - h)
          ..quadraticBezierTo(base.dx + w * 0.6, base.dy - h * 0.55, base.dx + w / 2, base.dy)
          ..quadraticBezierTo(base.dx, base.dy + w * 0.35, base.dx - w / 2, base.dy)
          ..close(),
        Paint()..color = colors[i],
      );
    }
  }

  /// Le nuage de lecture : un voile clair et de grosses masses blanches qui passent lentement.
  void _drawReadingCloud(Canvas canvas, Size s) {
    canvas.drawRect(Offset.zero & s, Paint()..color = Color.fromRGBO(235, 242, 250, 0.42 * _cloudVeil));
    final puff = Paint()
      ..color = Color.fromRGBO(255, 255, 255, 0.5 * _cloudVeil)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 34);
    for (var i = 0; i < 9; i++) {
      final x = (i * 0.17 + 0.05 - t * 0.012) % 1.3 - 0.15;
      final y = i.isEven ? 0.08 + i * 0.012 : 0.92 - i * 0.012;
      canvas.drawCircle(Offset(x * s.width, y * s.height), s.height * (0.2 + (i % 3) * 0.05), puff);
    }
  }

  /// Les couleurs d'avant, le temps que la nouvelle compagnie repeigne l'avion ([_repaint] : -1 en attente, puis 0 → 1).
  Livery? _oldLivery;
  double _repaint = 1;

  /// La compagnie de l'avion et la peinture qu'on voit (l'ancienne tant que la neuve n'a pas passé la moitié).
  @visibleForTesting
  AirlineEra get airlineNow => _airline;
  @visibleForTesting
  Livery get liveryShown => type.livery ?? (_oldLivery != null && _repaint < 0.5 ? _oldLivery! : _airline.livery);

  void _updateRepaint(double dt) {
    if (_oldLivery == null || _repaint < 0) return;
    _repaint += dt / 2.6;
    if (_repaint >= 1) _oldLivery = null;
  }

  void _drawPlane(Canvas canvas) {
    if (invulnerable > 0 && !_reading && (t * 10).floor().isEven) return;
    final len = planeLength;
    canvas.save();
    if (_wrecked) {
      // L'avion accidenté : noirci, fumant.
      canvas.saveLayer(null, Paint()..colorFilter = const ColorFilter.mode(Color(0x99201410), BlendMode.srcATop));
    }
    canvas.translate(planeX, planeY);
    canvas.rotate(pitch);
    final f = _facing;
    if (f != 1) canvas.scale(f.abs() < 0.08 ? 0.08 * f.sign : f, 1);
    canvas.translate(-len / 2, -len / 4);
    void paint(Livery l) => AircraftPainter.paint(
      canvas,
      Size(len, len / 2),
      type,
      l,
      propPhase: t * 40,
      gear: gear,
      landingLight:
          phase == FlightPhase.rolling || phase == FlightPhase.ready || (phase == FlightPhase.climbing && climb < 0.5),
      blink: t,
    );
    final old = _oldLivery;
    if (old == null) {
      paint(_airline.livery);
    } else {
      // La peinture neuve avance du nez (à droite) vers la queue, avec un liseré de lumière sur le bord.
      final edge = len * (1 - Curves.easeInOut.transform(_repaint.clamp(0.0, 1.0)));
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(-len, -len, edge, len));
      paint(old);
      canvas.restore();
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(edge, -len, len * 2, len));
      paint(_airline.livery);
      canvas.restore();
      if (_repaint > 0) {
        final glow = Rect.fromLTRB(edge - len * 0.03, len * 0.17, edge + len * 0.03, len * 0.31);
        canvas.drawRRect(
          RRect.fromRectAndRadius(glow, Radius.circular(len * 0.03)),
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = const LinearGradient(
              colors: [Color(0x00FFFFFF), Color(0x88FFF2B0), Color(0x00FFFFFF)],
            ).createShader(glow),
        );
      }
    }
    if (_wrecked) canvas.restore();
    canvas.restore();
  }
}
