import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../data/aircraft_types.dart';
import '../data/eras.dart';
import '../game/chacha_game.dart';
import '../painting/cockpit.dart';
import 'avion.dart';
import 'moteur.dart';

/// Les autres places de la caméra, en 3D : le poste de pilotage, la cabine et ses passagers, l'avion vu de dehors,
/// et les pilotes vus à travers le pare-brise.
abstract final class Vues3D {
  static bool get pret => Decor3D.actif && Decor3D.instance != null;
  static double get _dpr => (ui.PlatformDispatcher.instance.views.first.devicePixelRatio).clamp(1.0, 2.5);

  static vm.Matrix4 _place(double x, double y, double z, [double taille = 1, double cap = 0]) =>
      vm.Matrix4.translation(vm.Vector3(x, y, z))
        ..rotateY(cap)
        ..scaleByVector3(vm.Vector3.all(taille));

  static void _debut(Decor3D d, String lieu, Size s, vm.Matrix4 vue, vm.Vector3 oeil, Lumiere l, double t) {
    d.m.temps = t;
    d.m.debut((s.width * _dpr).round().clamp(64, 2200), (s.height * _dpr).round().clamp(64, 1100), vue, oeil, l, lieu: lieu);
  }

  static void _fin(Canvas c, Decor3D d, Size s) {
    final img = d.m.fin();
    c.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      Offset.zero & s,
      Paint()..filterQuality = ui.FilterQuality.low,
    );
  }

  static void _personne(Decor3D d, String nom, String geste, vm.Matrix4 place) {
    final (p, image) = d.geste(nom, geste);
    if (p != null) d.m.dessine(p, place, image: image);
  }

  /// Une plaque peinte : [cap] la tourne, [penche] l'incline vers l'arrière.
  static void _plaque(Decor3D d, Image3D? gpuTexture, double x, double y, double z, double l, double h, double cap, [double penche = 0]) {
    if (gpuTexture == null) return;
    d.m.dessine(
      d.ecran,
      vm.Matrix4.translation(vm.Vector3(x, y, z))
        ..rotateY(cap)
        ..rotateX(penche)
        ..scaleByVector3(vm.Vector3(l, h, 1)),
      image: gpuTexture,
    );
  }

  // ------------------------------------------------------------------ le poste de pilotage

  static void _poste(Decor3D d, CockpitData c, {double parle = 0, double parle2 = 0, double t = 0, bool deFace = false}) {
    final m = d.m, id = identityHashCode(c);
    d.pose('poste', vm.Matrix4.identity());
    // À gauche le commandant et sa casquette, à droite le copilote et son casque radio.
    for (final (nom, z, voix) in [('pilote', -0.52, parle), ('copilote', 0.52, parle2)]) {
      // Le bassin reste au siège, les mains restent au manche ; la tête bouge à peine quand il parle.
      _personne(d, nom, 'vole', _place(0, 0.004 * voix * math.sin(t * 9), z));
    }
    // De l'avant, on ne voit que le dos des instruments.
    if (deFace) return;
    _plaque(d, d.peinture('tableau-$id', 720, 180, (k) => CockpitPainter.tableau(k, c, const Size(720, 590), 0.555), fin: 2.4),
        1.025, 0.150, 0, 1.60, 0.46, -math.pi / 2, -0.02);
    _plaque(d, d.peinture('auvent-$id', 280, 58, (k) => CockpitPainter.auvent(k, c, const Size(720, 590)), fin: 2.4),
        0.872, 0.605, 0, 0.62, 0.11, -math.pi / 2, -0.10);
    final plafond = d.peinture('plafond-$id', 240, 150, (k) => CockpitPainter.plafond(k, c.night), fin: 2);
    if (plafond != null) {
      m.dessine(
        d.ecran,
        vm.Matrix4.translation(vm.Vector3(0.62, 1.30, 0))
          ..rotateY(-math.pi / 2)
          ..rotateX(1.25)
          ..scaleByVector3(vm.Vector3(0.62, 0.55, 1)),
        image: plafond,
      );
    }
  }

  static void _poseA(Decor3D d, String nom, double x, double y, double z, double taille, [double cap = 0]) =>
      d.pose(nom, _place(x, y, z, taille, cap));

  static Lumiere _interieur(Decor3D d, {double jour = 1}) => d.lumiere
    ..soleil = (vm.Vector3(-0.25, 0.80, 0.42)..normalize())
    ..force = 0.75 * jour + 0.04
    ..couleur = vm.Vector3(1.0, 0.96, 0.90)
    ..haut = vm.Vector3(0.50, 0.54, 0.60) * (0.16 + 0.84 * jour)
    ..bas = vm.Vector3(0.36, 0.35, 0.34) * (0.16 + 0.84 * jour)
    ..brume = vm.Vector3(0.8, 0.88, 0.95)
    ..loin = 100000;

  /// Le poste vu de derrière les deux pilotes : leurs mains sont au manche, le pays défile devant.
  static void cockpit(Canvas canvas, Size s, double t, CockpitData c, double pitch) {
    final d = Decor3D.instance!;
    CockpitPainter(c, t, pitch: pitch).dehors(canvas, s);
    final secoue = Decor3D.secousse, dx = math.sin(t * 0.5) * 0.05, sx = secoue * 0.012 * math.sin(t * 31);
    final oeil = vm.Vector3(-1.38 + 0.02 * t, 1.04 + 0.008 * math.sin(t * 1.3) + sx, dx);
    final vue = cameraLibre(oeil, vm.Vector3(1.2, 0.47, dx * 0.3), 0.64, s.width / s.height, pres: 0.08, loin: 60);
    _debut(d, 'vue', s, vue, oeil, _interieur(d, jour: c.night ? 0.06 : 1), t);
    _poste(d, c, t: t);
    _fin(canvas, d, s);
  }

  /// Les deux pilotes vus de l'avant, à travers le pare-brise : ils parlent à la tour et tiennent l'avion.
  static void pilotes(Canvas canvas, Size s, double t, double fondu, CockpitData c,
      {required Color peau, required Color bande, double parle = 0, double parle2 = 0}) {
    final d = Decor3D.instance!, m = d.m;
    final k = 1 - Curves.easeOut.transform(fondu), dx = 0.10 * math.sin(t * 0.4);
    final oeil = vm.Vector3(3.5 + 1.6 * k + 0.006 * math.sin(t * 23), 1.16 + 0.008 * math.sin(t * 31), dx);
    final vue = cameraLibre(oeil, vm.Vector3(0.2, 0.755, 0), 0.325, s.width / s.height, pres: 0.3, loin: 80);
    if (fondu < 1) canvas.saveLayer(Offset.zero & s, Paint()..color = Color.fromRGBO(255, 255, 255, fondu.clamp(0.0, 1.0)));
    final l = _interieur(d)..soleil = (vm.Vector3(0.62, 0.62, 0.45)..normalize());
    l.force = 1.0;
    _debut(d, 'vue', s, vue, oeil, l, t);
    m.ciel(_ciel(s, soleil: const Offset(-1, -1)), horizon: 0.9);
    _poste(d, c, parle: parle, parle2: parle2, t: t, deFace: true);
    final nez = m.modeleOuNull('nez');
    if (nez != null) {
      m.dessine(nez['peau'], vm.Matrix4.identity(), teinte: vm.Vector3(peau.r, peau.g, peau.b));
      m.dessine(nez['fond'], vm.Matrix4.identity());
      m.dessine(nez['bande'], vm.Matrix4.identity(), teinte: vm.Vector3(bande.r, bande.g, bande.b));
    }
    _fin(canvas, d, s);
    // La vitre : deux reflets de ciel qui glissent.
    canvas.clipRect(Offset.zero & s);
    for (final (x, l) in const [(0.30, 0.05), (0.38, 0.018), (0.66, 0.05)]) {
      final a = s.width * (x + 0.02 * math.sin(t * 0.6));
      canvas.drawPath(
        Path()
          ..moveTo(a, s.height * 0.22)
          ..lineTo(a + s.width * l, s.height * 0.22)
          ..lineTo(a + s.width * (l - 0.07), s.height * 0.60)
          ..lineTo(a - s.width * 0.07, s.height * 0.60)
          ..close(),
        Paint()..color = const Color(0x14FFFFFF),
      );
    }
    if (fondu < 1) canvas.restore();
  }

  static List<double> _ciel(Size s, {Offset soleil = const Offset(0.8, 0.18)}) => [
    0.05, 0.30, 0.66, 1, //
    0.28, 0.61, 0.93, 1,
    0.83, 0.92, 0.98, 1,
    soleil.dx, soleil.dy, 0.05, s.width / s.height,
    1, 0.96, 0.84, 1,
    0.83, 0.91, 0.97, 0,
  ];

  // ------------------------------------------------------------------ la cabine

  static const _gens = [
    'femme0', 'homme1', 'femme2', 'cadre_', 'garcon', 'dormeuse', 'homme2', 'fille', 'vieux', 'client_f', 'homme0', 'dormeur', 'femme1', 'client_h', //
  ];

  /// Les six passagers de la première rangée, avec leurs ceintures qui se bouclent, ou leur repas sur la tablette.
  static void rangee(Canvas canvas, Size s, double t, CabinHud c) {
    final d = Decor3D.instance!, m = d.m, q = math.max(Decor3D.secousse, c.mode == CabinMode.beltsPay ? 0.5 : 0.0);
    final oeil = vm.Vector3(2.35, 1.42 + q * 0.02 * math.sin(t * 27), 0.10 * math.sin(t * 0.5));
    final vue = cameraLibre(oeil, vm.Vector3(0, 0.80, 0), 0.50, s.width / s.height, pres: 0.2, loin: 40);
    final l = _interieur(d)
      ..soleil = (vm.Vector3(0.62, 0.70, 0.30)..normalize())
      ..force = 0.85
      ..haut = vm.Vector3(0.72, 0.74, 0.78)
      ..bas = vm.Vector3(0.58, 0.57, 0.56);
    _debut(d, 'rangee', s, vue, oeil, l, t);
    m.ciel(_ciel(s, soleil: const Offset(-1, -1)), horizon: 0.55);
    const p = 0.84;
    for (var r = -1; r < 5; r++) {
      d.pose('travee', _place(-r * p, 0, 0));
    }
    d.pose('cloison', _place(-5 * p + p / 2, 0, 0));
    final attache = c.mode == CabinMode.beltsFastening || c.mode == CabinMode.beltsDone;
    final sert = c.mode == CabinMode.serving || c.mode == CabinMode.served;
    for (var r = 0; r < 4; r++) {
      for (var i = 0; i < 6; i++) {
        final z = (i < 3 ? -1.44 + 0.46 * i : 0.52 + 0.46 * (i - 3)), n = r * 6 + i;
        d.pose('fauteuil', _place(-r * p, 0, z));
        if (n >= c.seats) continue;
        final nom = _gens[(n * 5 + ChachaGame.crowd * 3) % _gens.length], libre = c.mode == CabinMode.beltsPay && n == 3;
        final petit = nom == 'fille' || nom == 'garcon';
        // Celui qui n'est pas attaché saute de son siège.
        final saut = libre ? 0.22 * math.sin(t * 5).abs() : 0.0;
        final h = 0.485 + 0.005 * math.sin(t * 1.4 + n) + q * 0.018 * math.sin(t * 24 + n) + saut;
        final place = _place(-r * p - 0.06 + saut, h, z, petit ? 1.06 : 1, 0.04 * math.sin(t * 0.5 + n * 1.7));
        _personne(d, nom, (q > 0.35 && n.isEven) || libre ? 'crie' : (r == 0 ? 'siege' : 'siege2'), place);
        if (r > 1) continue;
        final k = attache ? ((c.progress - i / 6 * 0.8) * 6).clamp(0.0, 1.0) : (sert ? 1.0 : 0.0);
        if (k > 0.02) d.pose('ceinture', place.clone()..scaleByVector3(vm.Vector3(petit ? 0.86 : 1.04, petit ? 0.86 : 1.02, (petit ? 0.86 : 1.04) * k)));
        if (sert && r == 0 && c.progress > (i + 1) / 7) d.pose('repas', _place(0.0, 0.52, z));
      }
    }
    if (c.mode == CabinMode.serving) {
      final x = -2.6 + 2.5 * c.progress;
      _personne(d, 'hotesse', 'sert', _place(x, 0, 0));
      d.pose('chariot', _place(x + 0.78, 0, 0));
    }
    _fin(canvas, d, s);
  }

  /// La cabine : les rangées, les passagers assis, et l'hôtesse qui sert avec son chariot.
  /// Dans les secousses, tout tremble, les bras se lèvent et l'hôtesse retourne s'asseoir.
  static void cabine(Canvas canvas, Size s, double t, {double plein = 1, bool grand = false, int parle = -1}) {
    final d = Decor3D.instance!, m = d.m, q = Decor3D.secousse;
    const p = 0.84, rangs = 9;
    final sy = q * (0.030 * math.sin(t * 27) + 0.018 * math.sin(t * 41)), sz = q * 0.020 * math.sin(t * 33);
    final avance = grand ? math.min(t, 8) * 0.10 : 0.0;
    final oeil = vm.Vector3(1.75 - avance, 1.66 + sy, 0.16 * math.sin(t * 0.25) + sz);
    final vue = cameraLibre(oeil, vm.Vector3(-3.2, 0.92 + sy * 0.4, -sz), grand ? 0.86 : 0.80, s.width / s.height, pres: 0.12, loin: 60);
    final l = _interieur(d)
      ..soleil = (vm.Vector3(0.45, 0.80, 0.30)..normalize())
      ..force = 0.80
      ..haut = vm.Vector3(0.72, 0.74, 0.78)
      ..bas = vm.Vector3(0.58, 0.57, 0.56);
    _debut(d, 'cabine', s, vue, oeil, l, t);
    m.ciel(_ciel(s, soleil: const Offset(-1, -1)), horizon: 0.55);
    for (var r = -2; r < rangs; r++) {
      d.pose('travee', _place(-r * p, 0, 0));
    }
    d.pose('cloison', _place(-rangs * p + p / 2, 0, 0));
    // Le service avance dans l'allée, s'arrête à chaque rangée, puis revient.
    final sert = (1 - q * 3).clamp(0.0, 1.0), tour = (t * 0.10) % 1, va = tour < 0.5 ? tour * 2 : 2 - tour * 2;
    final rang = 1.0 + 5.0 * va, arret = Curves.easeInOut.transform(((rang % 1) / 0.45).clamp(0.0, 1.0));
    final x = -(rang.floor() + arret) * p + 0.1 - (1 - sert) * 5, bouge = arret > 0.02 && arret < 0.98;
    for (var r = 0; r < rangs; r++) {
      for (var i = 0; i < 6; i++) {
        final z = (i < 3 ? -1 : 1) * (0.52 + 0.46 * (i % 3)), n = r * 6 + i;
        d.pose('fauteuil', _place(-r * p, 0, z));
        if (((n * 7 + ChachaGame.crowd) % 20) / 20 >= plein.clamp(0.35, 0.95)) continue;
        final nom = _gens[(n * 5 + r * 2 + ChachaGame.crowd * 3) % _gens.length], enfant = nom == 'fille' || nom == 'garcon';
        final crie = q > 0.35 && (n * 3) % 5 < 3, cause = n == parle % 18;
        final h = 0.485 + 0.006 * math.sin(t * 1.4 + n) + q * 0.03 * math.sin(t * 24 + n) + (cause ? 0.012 * math.sin(t * 9).abs() : 0);
        _personne(d, nom, crie ? 'crie' : (r < 2 ? 'siege' : 'siege2'),
            _place(-r * p - 0.06, h, z, enfant ? 1.06 : 1, 0.05 * math.sin(t * 0.5 + n * 1.7)));
        if (r < 3) d.pose('ceinture', _place(-r * p - 0.06, h, z, enfant ? 0.88 : 1.03));
      }
    }
    if (sert > 0.05) {
      final h = 0.0;
      d.pose('chariot', _place(x + 0.78, h, 0, 1));
      _personne(d, 'hotesse', bouge ? 'm${(t * 7).floor() % 8}' : 'sert', _place(x, h, 0, 1, bouge ? 0 : 0.55 * math.sin(t * 1.1)));
    }
    _fin(canvas, d, s);
    if (q > 0.05) canvas.drawRect(Offset.zero & s, Paint()..color = Color.fromRGBO(255, 40, 20, 0.10 * q * (0.5 + 0.5 * math.sin(t * 8))));
  }

  // ------------------------------------------------------------------ l'avion vu de dehors

  /// La caméra fait le tour de l'avion au-dessus de la forêt et du fleuve, au milieu des nuages qui filent.
  static void dehors(Canvas canvas, Size s, double t, AircraftType type, Livery livree, double pitch) {
    final d = Decor3D.instance!, m = d.m, w = s.width, h = s.height;
    final a = 0.70 + t * 2 * math.pi / 10.5, r = 168 - 22 * math.sin(t * 0.5);
    final oeil = vm.Vector3(math.sin(a) * r, 26 + 22 * math.sin(t * 0.55 + 0.4), math.cos(a) * r);
    final vue = cameraLibre(oeil, vm.Vector3(0, 2, 0), 0.50, w / h, pres: 6, loin: 60000);
    final l = d.lumiere
      ..soleil = (vm.Vector3(-0.40, 0.66, 0.60)..normalize())
      ..force = 1.2
      ..couleur = vm.Vector3(1.0, 0.94, 0.84)
      ..haut = vm.Vector3(0.34, 0.50, 0.80)
      ..bas = vm.Vector3(0.30, 0.38, 0.30)
      ..brume = vm.Vector3(0.83, 0.91, 0.97)
      ..loin = 22000;
    _debut(d, 'vue', s, vue, oeil, l, t);
    // L'horizon descend quand la caméra monte.
    final v = (vm.Vector3(0, 2, 0) - oeil)..normalize(), hz = 0.5 + math.tan(math.asin(v.y)) / math.tan(0.25) / 2;
    m.ciel(_ciel(s, soleil: const Offset(-1, -1)), horizon: hz.clamp(0.02, 1.0));
    const y = -1500.0;
    void sol(double lo, double la, double z, vm.Vector3 c1, vm.Vector3 c2, double genre, double taille, double cap, double dy) => m.sol(
      d.carre,
      vm.Matrix4.translation(vm.Vector3(0, y + dy, z))
        ..rotateY(cap)
        ..scaleByVector3(vm.Vector3(lo, 1, la)),
      d.grain,
      c1,
      c2,
      genre: genre,
      defile: t * 260,
      taille: taille,
      contraste: 0.9,
    );
    sol(90000, 90000, 0, vm.Vector3(0.14, 0.32, 0.15), vm.Vector3(0.28, 0.44, 0.20), 2, 1500, 0, 0);
    sol(90000, 1300, -2600, vm.Vector3(0.38, 0.38, 0.27), vm.Vector3(0.36, 0.52, 0.58), 1, 700, 0.22, 6);
    final nuees = <Panneau>[], direction = (oeil.clone()..scale(-1))..normalize();
    for (var i = 0; i < 46; i++) {
      double al(int k) => (math.sin(i * 127.1 + k * 311.7) * 43758.5453) % 1;
      const long = 5200.0;
      final x = long / 2 - ((al(1) * long + t * 260) % long), z = (al(2) - 0.5) * 5200, n = (al(3) * 8).floor();
      final yy = i < 8 ? -40 - 240 * al(4) : -420 - 420 * al(4), k = i < 8 ? 210 + 160 * al(5) : 520 + 520 * al(5);
      if (x * x + z * z < 260 * 260 && yy > -200) continue;
      final p = vm.Vector3(x, yy, z), loin = (p - oeil).dot(direction);
      if (loin < 40) continue;
      final bord = ((long / 2 - x.abs()) / 500).clamp(0.0, 1.0);
      nuees.add(Panneau(x, yy, z, k, k * 0.5, u0: n % 2 * 0.5, v0: n ~/ 2 * 0.25, u1: n % 2 * 0.5 + 0.5, v1: n ~/ 2 * 0.25 + 0.25,
          a: 0.94 * bord * ((loin - 40) / 200).clamp(0.0, 1.0), e2: (loin / 9000).clamp(0.0, 0.5), mode: i % 16 * 0.028));
    }
    nuees.sort((p, q) => (vm.Vector3(q.x, q.y, q.z) - oeil).length2.compareTo((vm.Vector3(p.x, p.y, p.z) - oeil).length2));
    Avion3D.pret(type, livree, Avion3D.finesse(w * _dpr * 0.62))?.dessine(
      m,
      placeAvion(0, 1.5 * math.sin(t * 0.9), 0, 100, tangage: -pitch * 0.8, roulis: 0.05 * math.sin(t * 0.7)),
      helice: t * 40,
    );
    m.panneaux(nuees, image: d.nuages);
    _fin(canvas, d, s);
  }
}

/// Un avion du film d'ouverture : lequel, sa peinture, et combien on le voit.
typedef AvionFilm = (AircraftType, Livery, double);

/// Le film d'ouverture et l'accueil : l'image est à la même place que le dessin d'avant, mais tout est en 3D.
abstract final class Ouverture3D {
  static double _al(num a, [num b = 0]) {
    final v = math.sin(a * 127.1 + b * 311.7) * 43758.5453;
    return v - v.floorToDouble();
  }

  static (Decor3D, vm.Vector3) _debut(Size z, double t, double jour) {
    final d = Decor3D.instance!;
    final (vue, oeil) = cameraDuJeu(z.width, z.height);
    final l = d.lumiere
      ..soleil = (vm.Vector3(0.45, 0.50 + 0.25 * jour, 0.62)..normalize())
      ..force = 1.15
      ..couleur = Color.lerp(const Color(0xFFFFC890), const Color(0xFFFFF4E0), jour)!.vecteur
      ..haut = Color.lerp(const Color(0xFF6A78B8), const Color(0xFF84A8E0), jour)!.vecteur
      ..bas = Color.lerp(const Color(0xFF7A5A4A), const Color(0xFF6A7A6A), jour)!.vecteur
      ..brume = Color.lerp(const Color(0xFFF7C08A), const Color(0xFFD6E8FA), jour)!.vecteur
      ..loin = z.height * 16;
    Vues3D._debut(d, 'vue', z, vue, oeil, l, t);
    return (d, oeil);
  }

  static void _nuages(Decor3D d, vm.Vector3 o, Size z, double file, double monte, double voile, {bool devant = false, double plafond = 1}) {
    final h = z.height, l = <Panneau>[];
    for (var i = 0; i < (devant ? 4 : 13); i++) {
      final p = devant ? h * (0.25 + 0.3 * _al(i, 9)) : -h * (0.5 + 3.4 * _al(i, 1)), k = (o.z - p) / o.z;
      final long = z.width * (k * 1.5 + 0.6), n = (_al(i, 2) * 8).floor();
      final x = o.x + long / 2 - ((_al(i, 3) * long + file * z.width * (devant ? 0.55 : 0.32)) % long);
      final sy = devant ? 0.98 + 0.5 * (1 - monte) + 0.12 * _al(i, 4) : (0.06 + 0.50 * _al(i, 4)) * plafond + 0.30 * monte * _al(i, 6);
      final r = h * (devant ? 0.50 : 0.34 + 0.30 * _al(i, 5)) * (devant ? 1 : k * 0.72);
      l.add(Panneau(x, o.y + (h * (1 - sy) - o.y) * k, p, r * 2, r, u0: n % 2 * 0.5, v0: n ~/ 2 * 0.25, u1: n % 2 * 0.5 + 0.5, v1: n ~/ 2 * 0.25 + 0.25,
          a: voile * 0.95, e2: devant ? 0 : 0.03 * k, mode: i % 16 * 0.028));
    }
    l.sort((a, b) => a.z.compareTo(b.z));
    d.m.panneaux(l, image: d.nuages);
  }

  static void _avion(Decor3D d, AvionFilm a, Offset at, double len, Size z, double t, {double cap = 0, double tangage = 0, double roulis = 0, double train = 0}) {
    Avion3D.pret(a.$1, a.$2, Avion3D.finesse(len * Vues3D._dpr))?.dessine(
      d.m,
      placeAvion(at.dx, z.height - at.dy, 0, len, cap: cap, tangage: tangage, roulis: roulis),
      train: train,
      helice: t * 40,
      voile: a.$3,
    );
  }

  static bool avionsPrets(List<AvionFilm> l, double len) =>
      l.every((a) => Avion3D.pret(a.$1, a.$2, Avion3D.finesse(len * Vues3D._dpr)) != null);

  /// L'accueil : l'avion choisi monte dans les vrais nuages, devant l'étoile du drapeau.
  static void accueil(Canvas c, Size z, double t, AvionFilm avion, Offset at, double len, double angle, Offset etoile) {
    final (d, o) = _debut(z, t, 1);
    _nuages(d, o, z, t * 0.045, 0, 0.9, plafond: 0.62);
    d.pose('etoile', vm.Matrix4.translation(vm.Vector3(etoile.dx, z.height - etoile.dy, 0))
      ..rotateY(0.55 * math.sin(t * 0.9))
      ..scaleByVector3(vm.Vector3.all(z.height * 0.09)), teinte: vm.Vector3(1.15, 0.98, 0.35), lueur: 0.75);
    _avion(d, avion, at, len, z, t, cap: -0.34 + 0.12 * math.sin(t * 0.5), tangage: -angle, roulis: -0.10 + 0.06 * math.sin(t * 0.8));
    Vues3D._fin(c, d, z);
  }

  /// Une image du film : la piste et Kinshasa, puis le ciel, les époques, la guerre et l'arrivée.
  static void film(Canvas c, Size z, double s, {
    required double monte,
    required double file,
    required double jour,
    required List<AvionFilm> avions,
    required Offset at,
    required double len,
    required double pitch,
    required double train,
    required List<(Offset, double)> chasseurs,
  }) {
    final (d, o) = _debut(z, s, jour);
    final m = d.m, h = z.height, u = h / 420;
    final sol = h * 0.14 - monte * h * 3.0, defile = file * z.width * 0.9;
    vm.Vector3 v(int x) => Color(x).vecteur;
    void plat(double z0, double z1, double y, vm.Vector3 a, vm.Vector3 b, double contraste, double taille) => m.sol(
      d.carre,
      vm.Matrix4.translation(vm.Vector3(o.x, sol + y, (z0 + z1) / 2))..scaleByVector3(vm.Vector3(h * 400, 1, z1 - z0)),
      d.grain, a, b,
      defile: defile, taille: taille * u, contraste: contraste,
    );
    if (monte < 0.98) {
      plat(-h * 200, h * 1.4, -0.6 * u, v(0xFF7E8F56), v(0xFFA79A66), 0.7, 260);
      plat(-h * 0.24, h * 0.50, 0, v(0xFF3A3E46), v(0xFF444850), 0.35, 90);
      void ligne(double x, double zz, double l, double e, Color col) => m.dessine(
        d.carre,
        vm.Matrix4.translation(vm.Vector3(x, sol + 0.5 * u, zz))..scaleByVector3(vm.Vector3(l, 1, e)),
        teinte: col.vecteur,
      );
      for (final zz in [-h * 0.22, h * 0.47]) {
        ligne(o.x, zz, z.width * 3, 3.4 * u, const Color(0xFFF2F4F7));
      }
      final pas = z.width * 0.16, feux = <Panneau>[];
      for (var i = -2; i < 9; i++) {
        final x = i * pas - defile % pas;
        ligne(x, h * 0.16, pas * 0.55, 6 * u, const Color(0xFFF2F4F7));
        for (final zz in [-h * 0.26, h * 0.51]) {
          feux.add(Panneau(x, sol + 4 * u, zz, 22 * u, 22 * u, r: 1, g: 0.86, b: 0.55, a: 0.9 - 0.4 * jour, mode: 1));
        }
      }
      // Kinshasa derrière la piste : les immeubles, l'Échangeur, les manguiers, puis les quartiers.
      const ville = ['b_loggias', 'b_bout1', 'b_brise', 'b_bout2', 'b_verre', 'b_loggias2', 'b_bout3', 'b_brise2', 'b_bout1', 'b_bleue'];
      final zi = -h * 2.6, p = 330 * u, kv = (o.z - zi) / o.z, demi = z.width * kv * 0.6 + p;
      final dv = defile * 0.55;
      for (var i = ((o.x - demi + dv) / p).floor(); i * p - dv < o.x + demi; i++) {
        final r = _al(i, 17), nom = ville[(i * 3 + (r * 2).floor()) % ville.length];
        Vues3D._poseA(d, nom, i * p - dv + r * 70 * u, sol, zi - r * 200 * u, (nom == 'b_bleue' ? 6.5 : 8.5) * u);
        Vues3D._poseA(d, r < 0.5 ? 'palmier' : 'manguier', i * p - dv + 160 * u, sol, zi + 150 * u, 13 * u, r * 9);
        Vues3D._poseA(d, 'quartier${(r * 3).floor()}', i * p - dv, sol, zi - h * 1.5, p / 120, (r * 4).floor() * math.pi / 2);
      }
      final ze = -h * 5.5, ke = (o.z - ze) / o.z;
      Vues3D._poseA(d, 'echangeur', o.x + (z.width * 1.02 - defile * 0.06 % (z.width * 0.9) - o.x) * ke, sol, ze, h * 0.40 * ke / 214);
      // L'ombre de l'avion sur la piste.
      final haut = ((h - at.dy - sol) / (h * 0.45)).clamp(0.0, 1.0);
      m.dessine(
        d.carre,
        vm.Matrix4.translation(vm.Vector3(at.dx, sol + 1.0 * u, 0))..scaleByVector3(vm.Vector3(len * 1.05, 1, len * 0.45)),
        teinte: vm.Vector3.zero(), voile: 0.6 * (1 - haut), ombre: true,
      );
      m.panneaux(feux);
    }
    // Près du sol, les titres sont à l'écran : les nuages se font plus légers derrière eux.
    _nuages(d, o, z, file, monte, 0.40 + 0.60 * monte);
    final flammes = <Panneau>[];
    for (final (p, l) in chasseurs) {
      final y = h - p.dy;
      d.pose('chasseur', vm.Matrix4.translation(vm.Vector3(p.dx, y, 0))
        ..rotateY(math.pi + 0.25)
        ..rotateX(0.4 * math.sin(s * 2 + p.dy))
        ..scaleByVector3(vm.Vector3.all(l / 22)));
      flammes.add(Panneau(p.dx + l * 0.62, y, -l * 0.12, l * 0.5, l * 0.13, r: 1, g: 0.45, b: 0.12, a: 0.9, mode: 1));
    }
    for (final a in avions) {
      _avion(d, a, at, len, z, s, cap: -0.16 + 0.10 * math.sin(s * 0.6), tangage: -pitch, roulis: pitch * 0.9, train: train);
    }
    m.panneaux(flammes);
    _nuages(d, o, z, file, monte, 0.92, devant: true);
    Vues3D._fin(c, d, z);
  }
}

extension on Color {
  vm.Vector3 get vecteur => vm.Vector3(r, g, b);
}

/// Une vue 3D posée dans l'interface.
class VuePainter extends CustomPainter {
  VuePainter(this.dessin, {super.repaint});
  final void Function(Canvas, Size) dessin;

  @override
  void paint(Canvas canvas, Size size) => dessin(canvas, size);

  @override
  bool shouldRepaint(VuePainter old) => true;
}
