part of 'chacha_game.dart';

/// Les décors et les modèles 3D, chargés une fois pour toutes. Sans eux (téléphone trop ancien), le jeu garde ses
/// dessins : rien d'autre ne change.
class Decor3D {
  Decor3D._(this.m);
  final Moteur3D m;

  static Decor3D? instance;
  static Future<void>? _enCours;

  /// La finesse de l'image 3D : elle baisse toute seule sur un téléphone qui peine, puis la 3D s'éteint s'il le faut.
  static double finesse = 1;
  static bool actif = true;

  static Future<void> prepare() => _enCours ??= _charge();

  late final gpu.Texture grain, nuages, fenetres, feuilles, palme;
  late final Maillage carre, ecran, piste, collines, volcan, cheminee;
  final lumiere = Lumiere();

  static const _ciel = [
    'missile',
    'piece',
    'etoile',
    'anneau',
    'drone',
    'oiseau',
    'ballon',
    'caisse',
    'cadeau',
    'bidon',
  ];
  static const _guerre = ['helico', 'rotor', 'rotor_queue', 'chasseur', 'mirage', 'mig21', 'su25', 'magister', 'missile2'];
  static const _sol = [
    'aerogare',
    'aero_bukavu', 'aero_goma', 'aero_kisangani', 'aero_mbujimayi', 'aero_kananga', 'aero_mbandaka', 'aero_kolwezi', 'aero_matadi',
    'aero_bunia', 'aero_kalemie', 'aero_kindu', 'aero_gemena', 'aero_kikwit', 'aero_likasi',
    'bat_bureaux', 'bat_regie', 'bat_hangar', 'bat_fret', 'bat_caserne',
    'tour',
    'drapeau',
    'palmier',
    'manguier',
    'arbre1',
    'arbre2',
    'citerne',
    'pompier',
    'escalier',
    'bagages', //
    'b_loggias',
    'b_brise',
    'b_loggias2',
    'b_verre',
    'b_brise2',
    'b_bout1',
    'b_bout2',
    'b_bout3',
    'b_ivoire',
    'b_bleue', //
    'b_chantier', 'v_suvb', 'v_suvg', 'v_taxi0', 'v_b207',
    // les gens, puis la ville et le fleuve
    'homme0', 'homme1', 'homme2', 'vieux', 'femme0', 'femme1', 'femme2', 'fille', 'garcon', 'hotesse', 'agent', 'cadre_', 'dormeur', 'dormeuse', 'copilote', 'roulage2', 'agent_kin', 'receveur', //
    'valise0', 'valise1', 'valise2', 'sac', 'marches', 'porte_av', 'billet', 'bus_piste', 'tapis', 'comptoir', 'potelet', //
    'quartier0', 'quartier1', 'quartier2', 'boulevard', 'saut', 'stade', 'arena', 'grue', 'ndjili', 'echangeur', //
    'passerelle', 'wagenia', 'lampadaire', 'robot', 'robot_bras', 'ilot', 'moto', 'roue_v', 'roue_m', 'v_hiace', 'foret', 'village', 'champs', 'mine', 'lac', 'usine', 'luano', 'motard', 'motard_f', 'client_f', 'client_h', 'roulage', //
    'parasol0', 'parasol1', 'parasol2', 'v_b207j', 'v_b207g', 'v_taxi1', 'v_taxi2', 'v_suvn', 'v_suvr', 'v_berb', //
    'v_berg', 'v_bern', 'v_ford', 'baleiniere', 'pirogue', 'barge', 'jacinthe', //
    // la cabine et le poste de pilotage
    'poste', 'nez', 'pilote', 'travee', 'fauteuil', 'chariot', 'cloison', 'ceinture', 'repas',
  ];

  static Future<void> _charge() async {
    final m = await Moteur3D.charge();
    if (m == null) return;
    try {
      final d = Decor3D._(m);
      m.bruit = d.grain = await m.image('grain.png', droite: true);
      d.nuages = await m.image('nuages.png', droite: false);
      d.fenetres = await m.image('fenetres.png');
      d.feuilles = await m.image('feuilles.png');
      d.palme = await m.image('palme.png');
      d._maillages();
      for (final n in [..._ciel, ..._guerre, ..._sol]) {
        final x = await m.modele(n);
        for (final f in ((x.meta['images'] as Map?) ?? const {}).values) {
          await m.image(f as String);
        }
        // Le téléphone respire entre deux modèles : l'écran d'accueil ne se fige pas.
        await Future<void>.delayed(Duration.zero);
      }
      instance = d;
      WidgetsBinding.instance.addTimingsCallback(_surveille);
    } catch (e) {
      Moteur3D.panne = '$e';
      debugPrint('Décor 3D indisponible : $e');
    }
  }

  static int _images = 0;
  static double _somme = 0;
  static bool enVol = false;

  /// Deux secondes d'images trop lentes : on baisse d'un cran. Au plus bas et toujours trop lent : retour aux dessins.
  static void _surveille(List<ui.FrameTiming> l) {
    if (!enVol || !kReleaseMode) return;
    for (final f in l) {
      _somme += math.max(f.buildDuration.inMicroseconds, f.rasterDuration.inMicroseconds) / 1000;
      _images++;
    }
    if (_images < 90) return;
    final moyenne = _somme / _images;
    _images = 0;
    _somme = 0;
    if (moyenne > 34 && finesse <= 0.65) actif = false;
    if (moyenne > 21) {
      finesse = math.max(0.65, finesse - 0.12);
    } else if (moyenne < 12 && finesse < 1) {
      // Le téléphone respire : l'image redevient nette.
      finesse = math.min(1, finesse + 0.06);
    }
  }

  // ------------------------------------------------------------- les formes simples

  static const _mat = 0.0, _emis = 1.0;

  Maillage _fait(List<double> v, List<int> i) {
    final large = v.length ~/ 12 > 65535;
    final n = i.length * (large ? 4 : 2), b = ByteData(n + (4 - n % 4) % 4);
    for (var k = 0; k < i.length; k++) {
      large ? b.setUint32(k * 4, i[k], Endian.little) : b.setUint16(k * 2, i[k], Endian.little);
    }
    return m.maillage(Float32List.fromList(v), b, v.length ~/ 12, i.length, large);
  }

  void _maillages() {
    List<double> s(
      double x,
      double y,
      double z,
      double nx,
      double ny,
      double nz,
      Color c,
      double u,
      double v, [
      double a = _mat,
    ]) => [x, y, z, nx, ny, nz, c.r, c.g, c.b, a, u, v];
    const blanc = Colors.white;
    // Un carré posé au sol (x, z de -0,5 à 0,5), découpé : la brume et la lumière y restent justes de près.
    final v = <double>[], i = <int>[];
    const n = 12;
    for (var a = 0; a <= n; a++) {
      for (var b = 0; b <= n; b++) {
        v.addAll(s(a / n - 0.5, 0, b / n - 0.5, 0, 1, 0, blanc, a / n, b / n, 0.25));
        if (a < n && b < n) {
          final k = a * (n + 1) + b;
          i.addAll([k, k + 1, k + n + 1, k + n + 1, k + 1, k + n + 2]);
        }
      }
    }
    carre = _fait(v, i);
    // Un écran debout, face à nous : les panneaux et les enseignes.
    ecran = _fait(
      [
        ...s(-0.5, 1, 0, 0, 0, 1, blanc, 0, 0, _emis),
        ...s(0.5, 1, 0, 0, 0, 1, blanc, 1, 0, _emis),
        ...s(-0.5, 0, 0, 0, 0, 1, blanc, 0, 1, _emis),
        ...s(0.5, 0, 0, 0, 0, 1, blanc, 1, 1, _emis),
      ],
      [0, 2, 1, 1, 2, 3],
    );
    piste = _marques(s);
    collines = _relief(s);
    volcan = _revolution(s, const [
      (0.0, 0.92, Color(0xFFFF7A1E)), (0.10, 0.93, Color(0xFFFF5A12)), (0.13, 1.0, Color(0xFF5A3A30)), //
      (0.20, 0.90, Color(0xFF4A3B36)), (0.34, 0.66, Color(0xFF4F463E)), (0.52, 0.42, Color(0xFF55583F)), //
      (0.76, 0.19, Color(0xFF4F6A3C)), (1.05, 0.05, Color(0xFF55783F)), (1.35, 0.0, Color(0xFF5C8045)), //
    ], bruit: 0.10);
    cheminee = _revolution(s, const [
      (0.0, 1.0, Color(0xFF2A2522)), (0.034, 1.0, Color(0xFF8F8A84)), (0.036, 0.94, Color(0xFFA7A29B)), //
      (0.042, 0.6, Color(0xFFB4AEA6)), (0.052, 0.25, Color(0xFFA9A39B)), (0.062, 0.0, Color(0xFF8D877F)), //
    ]);
  }

  /// Les marques blanches de la piste, en mètres : seuils, axe, bords, zones de toucher ; et l'axe jaune du parking.
  Maillage _marques(
    List<double> Function(double, double, double, double, double, double, Color, double, double, [double]) s,
  ) {
    final v = <double>[], i = <int>[];
    void bande(double x0, double x1, double z0, double z1, [Color c = const Color(0xFFE9E9E4)]) {
      final k = v.length ~/ 12;
      v.addAll([
        ...s(x0, 0, z0, 0, 1, 0, c, 0, 0),
        ...s(x1, 0, z0, 0, 1, 0, c, 0, 0),
        ...s(x0, 0, z1, 0, 1, 0, c, 0, 0),
        ...s(x1, 0, z1, 0, 1, 0, c, 0, 0),
      ]);
      i.addAll([k, k + 2, k + 1, k + 1, k + 2, k + 3]);
    }

    const l = longueurPiste, d = demiPiste;
    for (final bout in const [0, 1]) {
      double x(double a) => bout == 0 ? a : l - a;
      for (var k = 0; k < 6; k++) {
        for (final c in const [-1.0, 1.0]) {
          final z = c * (2.2 + k * 3.3);
          bande(math.min(x(4), x(32)), math.max(x(4), x(32)), z - 0.85, z + 0.85);
        }
      }
      for (var g = 0; g < 3; g++) {
        for (final c in const [-1.0, 1.0]) {
          for (var j = 0; j < 3 - g; j++) {
            final z = c * (6.5 + j * 3.0);
            final a = x(95.0 + g * 62), b = x(118.0 + g * 62);
            bande(math.min(a, b), math.max(a, b), z - 0.9, z + 0.9);
          }
        }
      }
    }
    for (var x = 46.0; x < l - 60; x += 32) {
      bande(x, x + 17, -0.45, 0.45);
    }
    for (final c in const [-1.0, 1.0]) {
      bande(2, l - 2, c * (d - 1.3) - 0.45, c * (d - 1.3) + 0.45);
    }
    const jaune = Color(0xFFF2B705);
    bande(-60, l * 0.9, -82.2, -81.8, jaune);
    for (final x in const [150.0, 210.0, 270.0, 330.0]) {
      bande(x - 0.2, x + 0.2, -128, -82, jaune);
      bande(x - 6, x + 6, -128.3, -127.9, jaune);
    }
    return _fait(v, i);
  }

  /// Les collines à l'horizon : une bande qui se répète sans couture tous les 10 de large, haute de 1.
  Maillage _relief(
    List<double> Function(double, double, double, double, double, double, Color, double, double, [double]) s,
  ) {
    const nx = 200, nz = 14;
    double h(double x, double z) {
      final a = x / 10 * math.pi * 2;
      var y = 0.0;
      for (final (k, p, q) in const [
        (3, 0.6, 1.0),
        (5, 2.1, 0.7),
        (8, 4.0, 0.5),
        (13, 1.2, 0.34),
        (21, 5.1, 0.22),
        (34, 0.3, 0.12),
      ]) {
        y += q * math.sin(a * k + p + z * 1.7) * math.cos(z * 2.3 + p * 2);
      }
      return math.max(0, 0.42 + y * 0.26) *
          math.sin(math.min(1, z / 1.6) * math.pi * 0.5) *
          math.cos(math.max(0, z - 2.2) * 0.9);
    }

    final v = <double>[], i = <int>[];
    for (var a = 0; a <= nx; a++) {
      for (var b = 0; b <= nz; b++) {
        final x = a / nx * 10, z = b / nz * 3.2, y = h(x, z);
        final gx = (h(x + 0.05, z) - y) / 0.05, gz = (h(x, z + 0.05) - y) / 0.05;
        final l = math.sqrt(gx * gx + gz * gz + 1);
        final c = Color.lerp(
          const Color(0xFF4F7A3E),
          const Color(0xFF8A8F52),
          (y * 1.3 + 0.2 * math.sin(x * 9 + z * 7)).clamp(0.0, 1.0),
        )!;
        v.addAll(s(x - 5, y, -z, -gx / l, 1 / l, gz / l, c, 0, 0));
        if (a < nx && b < nz) {
          final k = a * (nz + 1) + b;
          i.addAll([k, k + nz + 1, k + 1, k + 1, k + nz + 1, k + nz + 2]);
        }
      }
    }
    return _fait(v, i);
  }

  /// Une forme tournée autour de sa hauteur : le volcan, une cheminée.
  Maillage _revolution(
    List<double> Function(double, double, double, double, double, double, Color, double, double, [double]) s,
    List<(double, double, Color)> profil, {
    double bruit = 0,
  }) {
    const n = 48;
    final v = <double>[], i = <int>[], p = profil.length;
    for (var a = 0; a <= n; a++) {
      final t = a / n * math.pi * 2;
      for (var b = 0; b < p; b++) {
        final (r0, y, c) = profil[b];
        final ride = 1 + bruit * (math.sin(t * 7 + y * 4) * 0.6 + math.sin(t * 13 + y * 9) * 0.4) * (r0 > 0.12 ? 1 : 0);
        final r = r0 * ride;
        final (r1, y1, _) = profil[math.min(p - 1, b + 1)];
        final (r2, y2, _) = profil[math.max(0, b - 1)];
        final dr = r1 - r2, dy = y1 - y2, l = math.max(1e-6, math.sqrt(dr * dr + dy * dy));
        final pli = bruit * 1.6 * math.cos(t * 7 + y * 4);
        var nx = -dy / l * math.cos(t) + pli * math.sin(t), nz = -dy / l * math.sin(t) - pli * math.cos(t), ny = dr / l;
        final q = math.sqrt(nx * nx + ny * ny + nz * nz);
        v.addAll(
          s(r * math.cos(t), y, r * math.sin(t), nx / q, ny / q, nz / q, c, 0, 0, bruit > 0 && b < 2 ? _emis : _mat),
        );
        if (a < n && b < p - 1) {
          final k = a * p + b;
          i.addAll([k, k + p, k + 1, k + 1, k + p, k + p + 1]);
        }
      }
    }
    return _fait(v, i);
  }

  /// La piste du jeu mesure 4000 unités ; un mètre vaut 6 unités.
  static const metre = 6.0, longueurPiste = 4000 / metre, demiPiste = 22.0;

  /// Le corps d'une personne dans ce geste, et l'image de sa peau et de ses habits.
  (Maillage?, gpu.Texture?) geste(String nom, String geste) {
    final x = m.modeleOuNull(nom);
    return (x?.parties[geste], m.textures[(x?.meta['images'] as Map?)?[geste]]);
  }

  /// Dessine un modèle du décor avec toutes ses parties.
  void pose(
    String nom,
    vm.Matrix4 place, {
    double voile = 1,
    double brume = 0,
    vm.Vector3? teinte,
    double nuit = 0,
    double lueur = 0,
    gpu.Texture? affiche,
  }) {
    final x = m.modeleOuNull(nom);
    if (x == null) return;
    final images = x.meta['images'] as Map?;
    for (final MapEntry(:key, :value) in x.parties.entries) {
      final img = switch (key) {
        'fenetres' => fenetres,
        'feuille' => nom == 'palmier' ? palme : feuilles,
        _ => images?[key] == null ? null : affiche ?? m.textures[images![key]],
      };
      m.dessine(
        value,
        place,
        image: img,
        voile: voile,
        brume: brume,
        teinte: key == 'corps' ? teinte : null,
        lueur: key == 'fenetres' ? nuit * 1.6 : lueur,
        repete: key == 'fenetres',
      );
    }
  }

  // Les panneaux publicitaires : l'image de chaque marque, peinte une fois, puis posée sur l'écran 3D.
  final _pubs = <String, gpu.Texture>{};
  final _pubsEnCours = <String>{};
  /// La force des secousses (0 à 1), pour la cabine et le poste de pilotage.
  static double secousse = 0, secousseEssai = 0;

  /// L'angle des roues de l'avion, et l'instant où on l'a calculé.
  double roule = 0, rouleA = 0, rouleV = 0;

  gpu.Texture? peinture(String cle, double w, double h, void Function(Canvas c) dessin, {double fin = 3}) {
    final deja = _pubs[cle];
    if (deja != null) return deja;
    if (_pubsEnCours.add(cle)) {
      final rec = ui.PictureRecorder(), c = Canvas(rec)..scale(fin);
      dessin(c);
      final pic = rec.endRecording();
      pic.toImage((w * fin).round(), (h * fin).round()).then((i) async {
        if (_pubs.length > 30) {
          final vieux = _pubs.keys.first;
          _pubs.remove(vieux);
          _pubsEnCours.remove(vieux);
        }
        _pubs[cle] = await m.depuisImage(i);
        i.dispose();
        pic.dispose();
      });
    }
    return null;
  }
}

vm.Vector3 _v3(Color c) => vm.Vector3(c.r, c.g, c.b);
vm.Vector3 _lin(Color c) => vm.Vector3(c.r * c.r, c.g * c.g, c.b * c.b);

/// Le même jeu, dessiné en 3D : chaque objet garde la place, la taille et le mouvement que les règles lui donnent.
extension Vol3D on ChachaGame {
  Decor3D? get _d3 => Decor3D.actif ? Decor3D.instance : null;

  /// Les pixels 3D par point du jeu : ceux de l'écran, sans dépasser ce que l'œil distingue en plein vol.
  double get _pixels =>
      math.min(2.5, _transfoBase[0].abs() * ui.PlatformDispatcher.instance.views.first.devicePixelRatio) * Decor3D.finesse;

  int get _coteAvion => Avion3D.finesse(planeLength * _pixels);

  double get _metre => Decor3D.metre * _unit;

  /// La hauteur du sol sous les roues, dans la scène (vers le haut).
  double _sol3D(Avion3D? a) => _h - (_planeOnGroundY + _groundShift) + (a?.sol ?? -9.3) * planeLength / 100;

  /// Dessine la scène. [plein] : le ciel et le sol sont en 3D ; sinon ils sont déjà peints dessous.
  void _peins3D(Canvas canvas, Size s, double day, double stormy, {required bool plein}) {
    final d = _d3!, m = d.m, u = _unit;
    Decor3D.enVol = true;
    // Les turbulences se sentent aussi dans la cabine.
    final force = math.max(Decor3D.secousseEssai, _turbulence > 0 || shake > 2 ? 1.0 : 0.0);
    Decor3D.secousse += (force - Decor3D.secousse) * 0.06;
    // Ce que l'écran montre vraiment, quand le jeu zoome ou tremble : la 3D est calculée juste là, nette.
    final z = canvas.getTransform();
    final base = _transfoBase;
    final kx = z[0] / base[0], tx = (z[12] - base[12]) / base[0], ty = (z[13] - base[13]) / base[5];
    var x0 = -tx / kx, y0 = -ty / kx, x1 = (s.width - tx) / kx, y1 = (s.height - ty) / kx;
    final marge = shake > 0 ? 8 / kx : 0.0;
    x0 -= marge;
    y0 -= marge;
    x1 += marge;
    y1 += marge;
    final cadre = Rect.fromLTRB(x0, y0, x1, y1);

    final monte = Curves.easeInOut.transform(climb.clamp(0.0, 1.0));
    // Au sol, l'œil est bas, au bord de la piste. En vol, il monte au-dessus de l'avion et voit la mer de nuages.
    final ey = 0.455 + 0.035 * monte + 0.02 * math.sin(t * 0.23) * monte;
    final (vue, oeil) = cameraDuJeu(
      _w,
      _h,
      ex: 0.44 + 0.05 * math.sin(t * 0.17) * monte,
      ey: ey,
      cadre: (x0, _h - y1, x1, _h - y0),
    );

    final l = d.lumiere;
    final nuit = slowMo > 0 ? math.min(1.0, slowMo) * 0.35 : 0.0;
    final sombre = (0.52 * stormy + nuit).clamp(0.0, 0.85);
    Color mix(Color a, Color b, double k) => Color.lerp(a, b, k.clamp(0.0, 1.0))!;
    final top = mix(mix(const Color(0xFF1A2766), const Color(0xFF0060E0), day), const Color(0xFF1F2C48), sombre);
    final mid = mix(mix(const Color(0xFFF0803C), const Color(0xFF2E9BFF), day), const Color(0xFF465672), sombre);
    var low = mix(mix(const Color(0xFFFFD080), const Color(0xFFBFE4FF), day), const Color(0xFF7288A6), sombre);
    low = mix(low, const Color(0xFFD9622A), 0.65 * _zoneFade);
    final midG = mix(mid, const Color(0xFF7A2420), 0.5 * _zoneFade),
        topG = mix(top, const Color(0xFF2A1018), 0.5 * _zoneFade);
    l
      ..soleil = (vm.Vector3(0.30 + 0.2 * (1 - day), 0.42 + 0.32 * day, 0.62)..normalize())
      ..force = 1.12 * (1 - 0.62 * sombre)
      ..couleur = _lin(mix(const Color(0xFFFFB068), const Color(0xFFFFF6E6), day))
      ..haut = _lin(mix(top, mid, 0.55)) * 1.15 + vm.Vector3.all((0.10 + 0.20 * (1 - day)) * (1 - sombre))
      ..bas = _lin(mix(low, const Color(0xFF8A8F86), 0.5)) * 0.62
      ..brume = _v3(low)
      ..loin = _h * (30 + 65 * monte) * (1 - 0.3 * stormy);

    final dpr = _pixels;
    final pw = (s.width * dpr).round().clamp(64, 2600), ph = (s.height * dpr).round().clamp(64, 1300);
    m.temps = t;
    m.debut(pw, ph, vue, oeil, l);

    // Le soleil descend vers l'horizon au départ, et monte avec l'avion.
    final soleil = Offset(_w * 0.72, _h * ((1 - ey) - 0.05 - 0.21 * day));
    if (plein) {
      List<double> c(Color a) => [a.r, a.g, a.b, 1];
      // L'horizon de la caméra est à la hauteur de l'œil : le dégradé du ciel s'y termine.
      final hz = ((1 - ey) * _h - y0) / (y1 - y0);
      m.ciel([
        ...c(topG),
        ...c(midG),
        ...c(low),
        (soleil.dx - x0) / (x1 - x0), (soleil.dy - y0) / (y1 - y0), (0.085 - day * 0.03) * _h / (y1 - y0), _w / _h, //
        ..._v3(mix(const Color(0xFFFFB25C), const Color(0xFFFFF6D0), day)).storage, (1 - 0.85 * sombre), //
        low.r, low.g, low.b, 0,
      ], horizon: hz);
      final enBas = phase == FlightPhase.approach && _kinView && _approachT < _aerialTime * 1.06;
      _terre3D(d, oeil, day, monte);
      if (_riverFade > 0) _fleuve3D(d, oeil, _riverFade, day, math.max(stormy, _zoneFade));
      if (_bT >= 0) _boulevard3D(d, oeil, day);
      if (enBas) _survol3D(d, oeil, _approachT / _aerialTime, day);
    }

    final avion = Avion3D.pret(type, _airline.livery, _coteAvion);
    final sol = _sol3D(avion);
    final transparents = <(double, void Function())>[];
    final nuees = <Panneau>[], lueurs = <Panneau>[];

    // En venant du survol de Kinshasa, l'aéroport n'apparaît qu'à la toute fin, en fondu.
    final arrivee = phase == FlightPhase.approach && _kinView ? ((_approachT / _aerialTime - 0.93) / 0.13).clamp(0.0, 1.0) : 1.0;
    if (plein && groundY < _h * 1.75 && arrivee > 0) {
      m.fondu = arrivee;
      _aeroport3D(d, oeil, sol, day, arrivee < 1 ? <Panneau>[] : lueurs);
      m.fondu = 1;
    }
    if (_volcanoX > -_w) _volcan3D(d, oeil, lueurs, nuees);

    // --- les objets du ciel, à leur place exacte
    for (final tr in _traffic) {
      final a = Avion3D.pret(tr.type, tr.airline.livery, 512);
      a?.dessine(
        m,
        placeAvion(tr.x, _h - tr.y, -30 * u, planeLength * tr.scale, cap: math.pi + 0.28),
        helice: t * 40,
        brume: 0.12,
      );
    }
    // Le 30 juin 2027 : un avion d'Ethiopian se pose avant nous. Il descend devant, puis disparaît vers la piste.
    if (_homeApproach && phase == FlightPhase.approach && _approachT < 9) {
      final k = _approachT / 9, a = Avion3D.pret(aircraftById('b787'), foreignAirlines.first.livery, 512);
      a?.dessine(
        m,
        placeAvion(_w * (0.62 + 0.55 * k), _h * (0.62 - 0.30 * k), -_h * (0.8 + 3.2 * k), planeLength * 0.95, cap: 0.35, tangage: -0.05),
        helice: t * 40,
        brume: 0.12 + 0.35 * k,
      );
    }
    if (_tow != null) {
      // L'avion publicitaire : un vrai petit avion à hélices tire la banderole.
      final x = _w + 60 * u - (t - _towAt) * 150 * u, a = Avion3D.pret(aircraftById('dc3'), airlineAt(1960).livery, 384);
      a?.dessine(m, placeAvion(x + 12 * u, _h * 0.7 + 1.5 * u * math.sin(t * 2), 0, 54 * u, cap: math.pi), helice: t * 40);
    }
    _obstacles3D(d, lueurs, nuees);
    _cadeaux3D(d, lueurs);
    _chasse3D(d, lueurs, nuees);
    if (_bT < 0 || _bT < _scene.aerial) _trainee3D(lueurs);
    _avion3D(d, avion, sol, day, lueurs);
    _equipe3D(d, sol);
    _embarquement3D(d, oeil, sol);

    for (final b in _bombs) {
      final y = _h - b.y;
      lueurs
        ..add(Panneau(b.x, y, 0, b.size * 5, b.size * 5, r: 1, g: 0.35, b: 0.08, a: 0.8, mode: 1))
        ..add(Panneau(b.x, y, 1, b.size * 2.2, b.size * 2.2, r: 1, g: 0.85, b: 0.5, a: 1, e0: 0.9, mode: 1));
    }

    _nuages3D(oeil, plein, monte, stormy, nuees);
    final pluie = math.max(stormy, _zoneFade);
    if (pluie > 0.2 && phase != FlightPhase.ground) _pluie3D(pluie, nuees, lueurs);
    if (_bolt > 0) {
      _eclair3D(
        lueurs,
        Offset(_boltX, _rainTop - _h * 0.1),
        Offset(_boltX + 40 * u, _h * 1.05),
        -_h * 0.6,
        _bolt,
        (_boltX * 10).round(),
        4 * u,
      );
    }

    _feu3D(lueurs, nuees);
    nuees.sort((a, b) => a.z.compareTo(b.z));
    m.panneaux(nuees, image: d.nuages);
    for (final (_, f) in transparents) {
      f();
    }
    m.panneaux(lueurs);
    for (final b in _bubbles) {
      m.panneaux([Panneau(b.x, _h - b.y, 2, b.r * 2.06, b.r * 2.06, r: 0.62, g: 0.30, b: 0.42, a: 0.72, mode: 3)]);
    }
    final img = m.fin();
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      cadre,
      Paint()..filterQuality = FilterQuality.low,
    );
  }

  /// Met un point de l'écran à la profondeur [z] sans qu'il bouge à l'écran, et rend son échelle.
  (double, double, double) _profond(vm.Vector3 oeil, double x, double yHaut, double z) {
    final k = (oeil.z - z) / oeil.z;
    return (oeil.x + (x - oeil.x) * k, oeil.y + (yHaut - oeil.y) * k, k);
  }

  // ------------------------------------------------------------------ la terre vue de haut

  void _terre3D(Decor3D d, vm.Vector3 oeil, double day, double monte) {
    final m = d.m, g = _h * 5.4 * monte + 0.0;
    if (monte < 0.35) return;
    // Loin sous les nuages, le pays. Chaque décennie a son paysage : la terre, ses couleurs, ce qu'on y voit.
    final (sombre, clair, contraste) = _terroir(year);
    final k = ((monte - 0.35) / 0.35).clamp(0.0, 1.0), y = oeil.y - _h * 0.6 - g;
    Color soir(Color c) => Color.lerp(const Color(0xFF3F4650), c, 0.35 + 0.65 * day)!;
    m.sol(
      d.carre,
      vm.Matrix4.translation(vm.Vector3(oeil.x, y, -_h * 195))..scaleByVector3(vm.Vector3(_h * 520, 1, _h * 400)),
      d.grain,
      _v3(soir(sombre)),
      _v3(soir(clair)),
      genre: 2,
      defile: worldX * 0.9,
      taille: _h * 2.6,
      contraste: contraste,
      voile: k,
    );
    if (_riverFade < 0.6 && _bT < 0) _pays3D(d, oeil, y, k);
  }

  /// Les couleurs de la terre, décennie après décennie : on passe doucement de l'une à l'autre.
  static (Color, Color, double) _terroir(double an) {
    const t = [
      (Color(0xFF2C5A30), Color(0xFF5E8A48), 0.85), // 1960 : la grande forêt
      (Color(0xFF7D8B3E), Color(0xFFC0A95C), 0.75), // 1970 : la savane dorée
      (Color(0xFF8A5B3C), Color(0xFF8C9150), 0.80), // 1980 : la terre rouge du Katanga
      (Color(0xFF2F6B4C), Color(0xFF7FA95A), 0.90), // 1990 : les collines vertes du Kivu
      (Color(0xFF3B6236), Color(0xFF93985A), 0.80), // 2000 : forêt et cultures
      (Color(0xFF6E8A48), Color(0xFFB79E70), 0.70), // 2010 : les villes grandissent
      (Color(0xFF9A8662), Color(0xFF7E9A5A), 0.65), // 2020 : la grande ville
    ];
    final q = ((an - 1960) / 10).clamp(0.0, 6.0), i = q.floor(), r = ((q - i - 0.85) / 0.15).clamp(0.0, 1.0);
    final a = t[i], b = t[math.min(6, i + 1)];
    return (Color.lerp(a.$1, b.$1, r)!, Color.lerp(a.$2, b.$2, r)!, a.$3 + (b.$3 - a.$3) * r);
  }

  /// Ce qu'on survole : villages, champs, lacs, mines, volcans, puis des villes de plus en plus grandes.
  void _pays3D(Decor3D d, vm.Vector3 o, double y, double voile) {
    const vues = [
      ['foret', 'foret', 'village', 'foret', 'lac', 'foret', 'foret', 'village'],
      ['village', 'bosquet', 'champs', 'bosquet', 'village', 'lac', 'bosquet', 'ville'],
      ['mine', 'bosquet', 'usine', 'village', 'mine', 'ville', 'bosquet', 'champs'],
      ['volcan', 'lac', 'champs', 'volcan', 'foret', 'lac', 'village', 'ville'],
      ['foret', 'champs', 'village', 'ville', 'foret', 'lac', 'ville', 'champs'],
      ['ville', 'champs', 'ville', 'usine', 'ville', 'bosquet', 'lac', 'ville'],
      ['ville', 'ville', 'tours', 'ville', 'usine', 'ville', 'tours', 'lac'],
    ];
    // En haut, la ville du départ accompagne d'abord l'avion : routes, maisons, immeubles, et la tour de l'Échangeur.
    final q = (year - 1960) / 10, dec = q.floor().clamp(0, 6), passe = q - q.floor();
    final fondu = voile * (passe > 0.96 && dec < 6 ? (1 - passe) / 0.04 : passe < 0.04 && year > 1962 ? passe / 0.04 : 1.0);
    if (fondu < 0.02) return;
    final me = _h * 0.036, defile = worldX * 0.9, pres = (o.y - y) * 3.3, soir = Decor3D.enVol ? 0.0 : 0.0;
    void pose(String nom, double x, double z, double taille, double cap) => d.pose(
      nom,
      vm.Matrix4.translation(vm.Vector3(x, y, z))
        ..rotateY(cap)
        ..scaleByVector3(vm.Vector3.all(taille)),
      voile: fondu,
      nuit: soir,
      brume: 0.10 + 0.25 * (z.abs() / (pres * 4)).clamp(0.0, 1.0),
    );
    // La route : de la terre rouge, puis du goudron. Elle suit l'avion, avec ses croisements.
    final route = year < 2004 ? const Color(0xFFB0633C) : const Color(0xFF55585C);
    for (final (zr, large) in [(pres * 1.16, 0.34), (pres * 2.1, 0.5)]) {
      d.m.sol(
        d.carre,
        vm.Matrix4.translation(vm.Vector3(o.x, y + 0.01 * _h, o.z - zr))..scaleByVector3(vm.Vector3(_h * 260, 1, large * _h)),
        d.grain,
        _v3(route),
        _v3(route),
        defile: defile,
        taille: _h,
        contraste: 0.15,
        voile: fondu * 0.95,
      );
    }
    final pas = 7.6 * _h;
    for (var rang = 0; rang < (Decor3D.finesse < 0.85 ? 3 : 4); rang++) {
      final z = o.z - pres * (1.02 + 0.34 * rang + 0.06 * rang * rang), demi = _w * (o.z - z) / o.z * 0.55 + pas;
      if (rang.isOdd) {
        // Un chemin entre deux rangées.
        final x0 = ((defile + o.x) / (pas * 3)).round() * pas * 3 - defile;
        for (final dx in [-pas * 3, 0.0, pas * 3]) {
          d.m.sol(d.carre, vm.Matrix4.translation(vm.Vector3(x0 + dx + pas / 2, y + 0.008 * _h, z))..scaleByVector3(vm.Vector3(0.22 * _h, 1, pas * 2.4)), d.grain,
              _v3(route), _v3(route), taille: _h, contraste: 0.1, voile: fondu * 0.8);
        }
      }
      for (var i = ((o.x - demi + defile) / pas).floor(); i * pas - defile < o.x + demi; i++) {
        final r = _hasard(i * 3.7 + rang * 17.3), r2 = _hasard(i * 1.9 + rang * 5.1 + 8), x = (i + 0.5 + 0.3 * (r2 - 0.5)) * pas - defile;
        // Une même contrée dure un moment : les villes se touchent, les forêts aussi.
        final contree = _hasard((i ~/ 2) * 5.3 + (rang ~/ 2) * 3.1);
        final choix = vues[dec][((contree * 0.75 + r * 0.25) * 8).floor() % 8], z1 = z + (r - 0.5) * pas * 0.35;
        switch (choix) {
          case 'ville' || 'tours':
            pose('quartier${(r * 3).floor()}', x, z1, me * 1.55, (r2 * 4).floor() * math.pi / 2);
            const bas = ['b_bout1', 'b_brise2', 'b_bout2'], haut = ['b_verre', 'b_loggias', 'b_ivoire', 'b_brise', 'b_bleue', 'b_loggias2'];
            for (var j = 0; j < (choix == 'tours' ? 4 : year < 1990 ? 1 : 2); j++) {
              final f = _hasard(i * 7.1 + j * 2.3 + rang);
              pose(choix == 'tours' ? haut[(f * 6).floor()] : bas[(f * 3).floor()], x + (j % 2 - 0.5) * pas * 0.5, z1 + (f - 0.5) * pas * 0.7, me * (choix == 'tours' ? 1.15 : 0.95), f * 3);
            }
          case 'volcan':
            final img = d.volcan;
            d.m.dessine(img, vm.Matrix4.translation(vm.Vector3(x, y, z1 - pas * 0.4))..scaleByVector3(vm.Vector3(_h * (4 + 3 * r), _h * (1.8 + 1.8 * r2), _h * 4)),
                teinte: vm.Vector3(0.62, 0.95, 0.60), voile: fondu, brume: 0.2);
            pose('champs', x + pas * 0.3, z1 + pas * 0.35, me, r2);
          case 'bosquet':
            for (var j = 0; j < 5; j++) {
              final f = _hasard(i * 9.1 + j * 4.3 + rang);
              pose(const ['arbre1', 'manguier', 'arbre2'][j % 3], x + (f - 0.5) * pas, z1 + (_hasard(f * 91) - 0.5) * pas * 0.8, me * (1.6 + f), f * 6);
            }
          default:
            pose(choix, x, z1, me * (choix == 'foret' ? 1.35 : 1.0) * (0.9 + 0.3 * r), r2 * (choix == 'lac' ? 0.6 : 3));
        }
      }
    }
  }

  // ------------------------------------------------------------------ l'aéroport

  void _aeroport3D(Decor3D d, vm.Vector3 oeil, double sol, double day, List<Panneau> lueurs) {
    final m = d.m, u = _unit, me = _metre, gx = worldX - _runwayOrigin, soir = 1 - day;
    final fond = ((_h * 1.75 - groundY) / (_h * 0.35)).clamp(0.0, 1.0);
    if (sol > oeil.y - 4 * u) return;
    double ex(double unites) => unites * u - gx;
    vm.Matrix4 plat(double x0, double x1, double z0, double z1) =>
        vm.Matrix4.translation(vm.Vector3((x0 + x1) / 2, sol, (z0 + z1) / 2))
          ..scaleByVector3(vm.Vector3(x1 - x0, 1, z1 - z0));
    Color soirCol(Color c) => Color.lerp(c, const Color(0xFF9A6A50), 0.16 * soir)!;
    void surface(
      double x0,
      double x1,
      double z0,
      double z1,
      Color a,
      Color b,
      double taille,
      double contraste, {
      double voile = 1,
    }) => m.sol(
      d.carre,
      plat(x0, x1, z0, z1),
      d.grain,
      _v3(soirCol(a)),
      _v3(soirCol(b)),
      defile: gx,
      taille: taille,
      contraste: contraste,
      voile: voile * fond,
    );
    // La savane jusqu'à l'horizon, puis l'aire de l'aéroport.
    surface(
      oeil.x - _h * 60,
      oeil.x + _h * 60,
      -_h * 48,
      _h * 1.2,
      const Color(0xFF7E9A48),
      const Color(0xFFA39A58),
      260 * u,
      0.9,
    );
    final p0 = ex(ChachaGame._runwayStart), p1 = ex(ChachaGame._runwayEnd);
    const beton = Color(0xFFA9A9A4), bitume = Color(0xFF62666C);
    surface(p0 - 60 * me, p0 + 430 * me, -150 * me, -66 * me, beton, const Color(0xFF9B9A94), 90 * u, 0.35);
    for (final x in const [70.0, 390.0]) {
      surface(p0 + x * me, p0 + (x + 24) * me, -68 * me, -20 * me, bitume, const Color(0xFF585C62), 90 * u, 0.4);
    }
    surface(p0, p1, -Decor3D.demiPiste * me, Decor3D.demiPiste * me, bitume, const Color(0xFF53575E), 70 * u, 0.45);
    final marques = vm.Matrix4.translation(vm.Vector3(p0, sol + 0.4 * u, 0))..scaleByVector3(vm.Vector3.all(me));
    if (p1 > -_w && p0 < _w * 3) m.dessine(d.piste, marques, voile: 0.99 * fond, lueur: 0.15);

    bool vu(double x, double z, double large) {
      final k = oeil.z / (oeil.z - z), e = oeil.x + (x - oeil.x) * k;
      return e > -large * k - 20 && e < _w + large * k + 20;
    }

    void objet(
      String nom,
      double x,
      double z, {
      double cap = 0,
      double taille = 1,
      double large = 20,
      vm.Vector3? teinte,
      gpu.Texture? affiche,
    }) {
      if (!vu(x, z, large * me * taille)) return;
      d.pose(
        nom,
        vm.Matrix4.translation(vm.Vector3(x, sol, z))
          ..rotateY(cap)
          ..scaleByVector3(vm.Vector3.all(me * taille)),
        voile: fond,
        nuit: soir,
        teinte: teinte,
        affiche: affiche,
      );
    }

    // Les collines, la ville au loin.
    final per = _h * 46;
    for (var k = -1; k <= 1; k++) {
      final x = oeil.x - ((gx * 1.0 + 1e5 * per) % per) + (k + 0.5) * per;
      if (!vu(x, -_h * 24, per / 2)) continue;
      m.dessine(
        d.collines,
        vm.Matrix4.translation(vm.Vector3(x, sol, -_h * 24))..scaleByVector3(vm.Vector3(per / 10, _h * 2.1, _h * 3)),
        voile: fond,
      );
    }
    const immeubles = [
      'b_brise2',
      'b_bout1',
      'b_loggias2',
      'b_bout2',
      'b_chantier',
      'b_brise',
      'b_bout3',
      'b_loggias',
      'b_verre',
    ];
    const pas = 60.0;
    final n0 = ((gx + oeil.x - _w * 2.6) / (pas * me)).floor(), n1 = ((gx + oeil.x + _w * 2.6) / (pas * me)).ceil();
    for (var n = n0; n <= n1; n++) {
      final r = _hasard(n * 1.7), r2 = _hasard(n * 3.1 + 5);
      final x = n * pas * me - gx + (r - 0.5) * 24 * me;
      objet(immeubles[(r2 * 97).floor() % immeubles.length], x, -(310 + 120 * r) * me, cap: (r - 0.5) * 0.3, large: 20);
      if (r > 0.35)
        objet(
          const ['manguier', 'arbre1', 'arbre2', 'palmier'][n & 3],
          x + 26 * me,
          -(200 + 60 * r2) * me,
          cap: r * 6,
          taille: 1.1 + r2 * 0.7,
          large: 6,
        );
      if (n % 2 == 0) objet('palmier', x + 8 * me, -(158 + 10 * r) * me, cap: r2 * 6, taille: 1.0 + 0.5 * r, large: 5);
    }

    // En montant, on voit la ville : ses rues, ses maisons, le boulevard et ses voitures, le fleuve, l'Échangeur au loin.
    if (climb > 0.01) {
      final v = fond * (climb / 0.12).clamp(0.0, 1.0), kin = _airport == null || _airport!.city == 'Kinshasa';
      m.sol(
        d.carre,
        vm.Matrix4.translation(vm.Vector3(oeil.x, sol + 0.7 * u, -930 * me))..scaleByVector3(vm.Vector3(_h * 120, 1, 260 * me)),
        d.grain,
        vm.Vector3(0.42, 0.40, 0.29),
        vm.Vector3(0.40, 0.55, 0.62),
        genre: 1,
        defile: gx,
        taille: 90 * me,
        contraste: 0.8,
        voile: v,
      );
      // Les maisons des deux côtés du fleuve.
      _quartiers3D(d, oeil, -gx, sol, me, 330, 790, v);
      _quartiers3D(d, oeil, -gx, sol, me, 1090, 2050, v, libre: (x, z, r) => z - r > 1060);
      for (var i = ((gx + oeil.x - _w * 4) / (120 * me)).floor(); i * 120 * me - gx < oeil.x + _w * 4; i++) {
        final x = i * 120 * me - gx;
        if (!vu(x, -250 * me, 70 * me)) continue;
        d.pose('boulevard', vm.Matrix4.translation(vm.Vector3(x, sol + 0.8 * u, -250 * me))..rotateY(math.pi / 2)..scaleByVector3(vm.Vector3.all(me)), voile: v);
      }
      for (var i = 0; i < 26; i++) {
        final sens = i.isEven ? 1.0 : -1.0, r = _hasard(i * 2.7), tour = 900 * me;
        final x = oeil.x + ((i * tour / 26 + sens * t * (13 + 5 * r) * me - gx) % tour) - tour / 2;
        final nom = r < 0.45 ? 'v_b207' : r < 0.75 ? 'v_taxi${i % 3}' : 'v_suvb';
        _auto3D(d, nom, x, sol + 1.0 * u, (-250 - sens * (5 + 4 * (i ~/ 2 % 3))) * me, me * 1.3, retour: sens < 0, voile: v, loin: true, monde: x + gx);
      }
      if (kin && year >= 1974) {
        final x = p0 + 900 * me;
        d.pose('echangeur', vm.Matrix4.translation(vm.Vector3(x, sol, -620 * me))..scaleByVector3(vm.Vector3.all(me * 1.1)), voile: v);
      }
      if (kin && year >= KinshasaDescent.martyrsFrom) {
        d.pose('stade', vm.Matrix4.translation(vm.Vector3(p0 + 1450 * me, sol, -760 * me))..scaleByVector3(vm.Vector3.all(me)), voile: v);
      }
    }

    // L'aérogare et son enseigne, la tour, les drapeaux, les avions garés.
    final xa = p0 + 190 * me;
    // Le nom de la ville et le drapeau sont ceux de l'année : Léopoldville jusqu'en 1966, Kinshasa ensuite.
    final ville = (_airport?.cityAt(year) ?? (year < 1966.4 ? 'Léopoldville' : 'Kinshasa')).toUpperCase();
    final fronton = d.peinture('fronton-$ville', 512, 32, (c) {
      c.drawRect(const Rect.fromLTWH(0, 0, 512, 32), Paint()..color = const Color(0xFF1F2A3C));
      final tp = TextPainter(
        text: TextSpan(
          text: _airport == null ? '$ville · AÉROPORT DE N\'DJILI' : 'AÉROPORT DE $ville',
          style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: 1.5),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(c, Offset(256 - tp.width / 2, 16 - tp.height / 2));
    });
    final style = flagAt(year).style;
    final etoffe = d.peinture('drapeau-${style.name}', 120, 80, (c) {
      FlagPainter.paintFlag(c, const Rect.fromLTWH(0, 0, 120, 80), style);
    });
    // Chaque ville a son aéroport à elle : Kavumu, Goma, Bangoka… Kinshasa garde le sien.
    objet(_aerogares[_airport?.city] ?? 'aerogare', xa, -178 * me, large: 90, affiche: fronton);
    // Autour, le monde de l'aéroport : les bureaux, le hangar, le fret, les pompiers, jamais dans le même ordre.
    final ordre = (_airport?.city.codeUnits.fold(0, (a, b) => a + b) ?? 0);
    const autour = ['bat_bureaux', 'bat_regie', 'bat_hangar', 'bat_fret', 'bat_caserne'];
    for (final (k, (x, z)) in const [(-104.0, -182.0), (-158.0, -190.0), (-214.0, -180.0), (166.0, -186.0), (218.0, -194.0), (272.0, -182.0), (-80.0, -236.0), (52.0, -240.0)].indexed) {
      objet(autour[(k + ordre) % 5], xa + x * me, z * me, large: 28);
    }
    objet('tour', xa + 118 * me, -188 * me, large: 10);
    _enseigne3D(d, xa, sol + 22 * me, -150 * me, fond);
    for (var k = 0; k < 7; k++) {
      objet('drapeau', xa - 66 * me + k * 22 * me, -146 * me, large: 6, affiche: etoffe);
    }
    for (var k = 0; k < 4; k++) {
      objet(
        const ['v_suvb', 'v_taxi0', 'v_b207', 'v_suvg'][k],
        xa - 40 * me + k * 27 * me,
        -141 * me,
        cap: k.isEven ? 0 : math.pi,
        large: 4,
      );
    }
    _enregistrement3D(d, xa - 24 * me, sol, -136 * me, me * 1.5, fond, vu(xa - 24 * me, -136 * me, 40 * me));
    for (final (k, x) in const [210.0, 330.0].indexed) {
      final t2 = aircraftById(airlineAt(year).flagship);
      final a = Avion3D.pret(t2, _airline.livery, 384);
      final px = p0 + (x + 10) * me, long = 36 * me;
      if (a != null && vu(px, -108 * me, long)) {
        m.dessine(
          d.carre,
          vm.Matrix4.translation(vm.Vector3(px, sol + 0.5 * u, -108 * me))
            ..scaleByVector3(vm.Vector3(long * 1.1, 1, long)),
          teinte: vm.Vector3.zero(),
          voile: 0.5 * fond,
          ombre: true,
        );
        a.dessine(
          m,
          placeAvion(px, sol - a.sol * long / 100, -108 * me, long, cap: -math.pi / 2 + (k == 0 ? 0.25 : 0.1)),
          train: 1,
          voile: fond,
        );
      }
    }

    // Les panneaux de publicité, entre la piste et le parking : l'écran et ses marques, comme avant.
    for (var i = 0; i < Ads.panelCount; i++) {
      final x = ex((800 + i * 520).toDouble()), z = -46 * me;
      if (!vu(x, z, 26 * me)) continue;
      final ad = Ads.annonce(i, year, t);
      if (ad == null) continue;
      final image = d.peinture(
        'pub-${identityHashCode(ad)}-${ad.logo != null}',
        168,
        66,
        (c) => Ads.face(c, const Rect.fromLTWH(0, 0, 168, 66), ad),
      );
      final socle = vm.Matrix4.translation(vm.Vector3(x, sol, z))..scaleByVector3(vm.Vector3(1.6 * u, 34 * u, 1));
      for (final c in const [-1.0, 1.0]) {
        m.dessine(
          d.ecran,
          socle.clone()..setTranslationRaw(x + c * 62 * u, sol, z - 1),
          teinte: vm.Vector3(0.10, 0.11, 0.13),
          voile: fond,
        );
      }
      m.dessine(
        d.ecran,
        vm.Matrix4.translation(vm.Vector3(x, sol + 30 * u, z - 2 * u))..scaleByVector3(vm.Vector3(214 * u, 88 * u, 1)),
        teinte: vm.Vector3(0.05, 0.06, 0.08),
        voile: fond,
      );
      if (image != null) {
        m.dessine(
          d.ecran,
          vm.Matrix4.translation(vm.Vector3(x, sol + 33 * u, z))..scaleByVector3(vm.Vector3(208 * u, 82 * u, 1)),
          image: image,
          voile: fond,
        );
      }
    }

    // Les feux de la piste : blancs au bord, verts au seuil, rouges au bout, et la rampe qui court.
    if (fond > 0.5) {
      final fort = 0.45 + 0.55 * soir;
      void feu(double x, double z, double taille, Color c, [double a = 1]) {
        if (!vu(x, z, 10)) return;
        lueurs
          ..add(Panneau(x, sol + 2.2 * u, z, taille * u, taille * u, r: c.r, g: c.g, b: c.b, a: fort * a, mode: 1))
          ..add(
            Panneau(
              x,
              sol + 2.2 * u,
              z,
              taille * 0.3 * u,
              taille * 0.3 * u,
              r: 1,
              g: 1,
              b: 1,
              a: 0.9 * a,
              e0: 1,
              mode: 1,
            ),
          );
      }

      final z = (Decor3D.demiPiste + 1.4) * me;
      for (var k = 0; k <= 57; k++) {
        final x = p0 + (p1 - p0) * k / 57;
        feu(x, z, 11, const Color(0xFFFFEEC0));
        feu(x, -z, 11, const Color(0xFFFFEEC0));
      }
      for (var k = -3; k <= 3; k++) {
        feu(p0 - 2 * me, k * 6.4 * me, 12, const Color(0xFF2BFF70));
        feu(p1 + 2 * me, k * 6.4 * me, 12, const Color(0xFFFF2A35));
      }
      final court = ((t * 2.2) % 1) * 8;
      for (var k = 0; k < 8; k++) {
        final on = (k - court).abs() < 0.6;
        feu(p0 - (8 - k) * 9 * me, 0, on ? 26 : 10, Colors.white, on ? 1 : 0.4);
      }
    }
    if (_airport?.city == 'Goma') {
      final x = _w * 0.75 - gx * 0.2;
      m.dessine(
        d.volcan,
        vm.Matrix4.translation(vm.Vector3(oeil.x + (x - oeil.x) * 9, sol, -_h * 13.6))
          ..scaleByVector3(vm.Vector3(_h * 6.4, _h * 4.4, _h * 6.4)),
        voile: fond,
      );
      lueurs.add(
        Panneau(
          oeil.x + (x - oeil.x) * 9,
          sol + _h * 4.4,
          -_h * 13.6,
          _h * 4,
          _h * 3,
          r: 1,
          g: 0.3,
          b: 0.08,
          a: 0.6 + 0.15 * math.sin(t * 2),
          mode: 1,
        ),
      );
    }
    if (_airport?.city == 'Kisangani') {
      // Les chutes Wagenia : l'eau brune qui dévale, l'écume, les pêcheurs et leurs nasses géantes.
      final x = _w * 0.72 - gx * 0.42 * 1.6, z = -230 * me;
      m.sol(
        d.carre,
        vm.Matrix4.translation(vm.Vector3(oeil.x, sol + 1.0 * u, z))..scaleByVector3(vm.Vector3(_h * 60, 1, 120 * me)),
        d.grain,
        vm.Vector3(0.44, 0.40, 0.28),
        vm.Vector3(0.62, 0.66, 0.62),
        genre: 1,
        defile: gx * 0.42 * 1.6 + t * 60 * u,
        taille: 60 * me,
        contraste: 1,
        voile: fond,
      );
      for (var i = -1; i < 2; i++) {
        _pose3D(d, 'wagenia', x + i * 58 * me, sol, z + (i.isEven ? 14 : -16) * me, 1.7 * me, voile: fond);
        _gens3D(d, 'homme2', 'd', x + (i * 58 + 5) * me, sol + 11.1 * me, z + (i.isEven ? 14 : -16) * me, 1.7 * me, cap: 0.6, voile: fond);
        _pose3D(d, 'pirogue', x + (i * 58 + 34 + 4 * math.sin(t * 0.5 + i)) * me, sol, z + 40 * me, 1.5 * me, cap: 0.2 * i, voile: fond);
      }
      for (var i = 0; i < 26; i++) {
        final q = (_hasard(i * 3.0) * 240 + t * 14) % 240 - 120, r = _hasard(i * 7.0);
        lueurs.add(Panneau(x + q * me, sol + 1.6 * u, z + (r - 0.5) * 96 * me, (7 + 5 * r) * me, 2.2 * me, r: 0.95, g: 0.97, b: 0.95, a: 0.55 * fond, e0: 1, mode: 1));
      }
    }
    if (_airport?.city == 'Lubumbashi') {
      final x = p0 + 470 * me;
      m.dessine(
        d.cheminee,
        vm.Matrix4.translation(vm.Vector3(x, sol, -300 * me))..scaleByVector3(vm.Vector3.all(153 * me)),
        voile: fond,
      );
      m.dessine(
        d.volcan,
        vm.Matrix4.translation(vm.Vector3(x + 130 * me, sol - 6 * me, -330 * me))
          ..scaleByVector3(vm.Vector3(78 * me, 62 * me, 60 * me)),
        teinte: vm.Vector3(0.25, 0.24, 0.26),
        voile: fond,
      );
    }
  }

  static double _hasard(double a) {
    final v = math.sin(a * 127.1 + 311.7) * 43758.5453;
    return v - v.floorToDouble();
  }

  /// L'enseigne « Bienvenue à l'aéroport de … », sur le toit de l'aérogare.
  void _enseigne3D(Decor3D d, double x, double y, double z, double voile) {
    final nom = _airport?.nameAt(year) ?? "N'djili";
    final ville = _airport?.cityAt(year) ?? (year < 1966.4 ? 'Léopoldville' : 'Kinshasa');
    final image = d.peinture('enseigne-$nom-$ville', 300, 48, (c) {
      final r = RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 300, 48), const Radius.circular(3));
      c.drawRRect(r, Paint()..color = Colors.white);
      c.drawRRect(
        r.deflate(1.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFF0B2A7E),
      );
      // Un nom long se fait plus petit : l'enseigne tient toujours sur une ligne, puis la ville dessous.
      TextPainter texte(double taille) => TextPainter(
        text: TextSpan(
          children: [
            TextSpan(
              text: 'Bienvenue à l\'aéroport de $nom\n',
              style: TextStyle(color: const Color(0xFF0B2A7E), fontSize: taille, fontWeight: FontWeight.w900),
            ),
            TextSpan(
              text: ville.toUpperCase(),
              style: const TextStyle(
                color: Color(0xFFCE1021),
                fontSize: 13,
                fontWeight: FontWeight.w900,
                letterSpacing: 3,
              ),
            ),
          ],
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();
      var tp = texte(17);
      for (var k = 16.5; tp.width > 282 && k > 8; k -= 0.5) {
        tp = texte(k);
      }
      tp.paint(c, Offset(150 - tp.width / 2, 24 - tp.height / 2));
    });
    if (image == null) return;
    final me = _metre;
    d.m.dessine(
      d.ecran,
      vm.Matrix4.translation(vm.Vector3(x, y, z))..scaleByVector3(vm.Vector3(75 * me, 12 * me, 1)),
      image: image,
      voile: voile,
    );
  }

  // ------------------------------------------------------------------ l'avion du joueur

  void _avion3D(Decor3D d, Avion3D? a, double sol, double day, List<Panneau> lueurs) {
    if (a == null) return;
    final m = d.m, u = _unit, len = planeLength;
    final enAir = Curves.easeInOut.transform(climb.clamp(0.0, 1.0));
    // Au demi-tour de l'escale, il tourne vraiment sur ses roues.
    var cap = 0.30 * enAir;
    // Après l'entretien, il roule : un grand tour par la voie de circulation, puis il revient se placer sur la piste.
    if (phase == FlightPhase.ground && _service >= 0) cap = _capTour;
    final zt = phase == FlightPhase.ground ? _tourZ : 0.0;
    // Ses roues tournent à sa vitesse, en avant.
    final dt = (t - d.rouleA).clamp(0.0, 0.05);
    d.rouleA = t;
    final pose = _bT >= 0 ? _surChaussee : phase == FlightPhase.ground || phase == FlightPhase.ready || phase == FlightPhase.rolling;
    d.rouleV = pose ? math.min(11, groundSpeed / (len * 0.016)) : d.rouleV * 0.98;
    d.roule -= d.rouleV * dt;
    final roulis = (vy / _h * 0.42).clamp(-0.4, 0.4) * enAir + 0.025 * math.sin(t * 0.9) * enAir;
    final place = placeAvion(planeX, _h - planeY, zt, len, cap: cap, tangage: -pitch, roulis: roulis);
    final auSol = (_h - planeY + a.sol * len / 100 - sol) / _h;
    if (auSol < 1.1 && groundY < _h * 1.6 && _bT < 0) {
      final k = (1 - auSol * 0.8).clamp(0.0, 1.0);
      void ombre(double long, double large, double voile) => m.dessine(
        d.carre,
        vm.Matrix4.translation(vm.Vector3(planeX - 0.1 * auSol * _h, sol + 0.8 * u, zt))
          ..rotateY(cap)
          ..scaleByVector3(vm.Vector3(long, 1, large)),
        teinte: vm.Vector3.zero(),
        voile: voile * k,
        ombre: true,
      );
      ombre(len * 1.05, len * 0.22, 0.62);
      ombre(len * 0.34, len * ((a.modele.meta['envergure'] as num?) ?? 90) / 100, 0.5);
    }
    if (invulnerable > 0 && !_reading && (t * 10).floor().isEven) return;
    final noirci = !_drowned && (_wrecked || phase == FlightPhase.crashed) ? 0.6 : 0.0;
    final vieux = _oldLivery;
    final neuf = a;
    final ancien = vieux == null ? null : Avion3D.pret(type, vieux, _coteAvion);
    if (vieux == null || ancien == null) {
      neuf.dessine(m, place, train: gear, helice: t * 40, roule: d.roule, noirci: noirci, eclair: _bolt * 0.5);
    } else {
      // La peinture neuve avance du nez vers la queue, avec son liseré de lumière.
      final bord = 52 - 104 * Curves.easeInOut.transform(_repaint.clamp(0.0, 1.0));
      ancien.dessine(m, place, train: gear, helice: t * 40, roule: d.roule, noirci: noirci, coupe: bord, coupeSens: -1);
      neuf.dessine(m, place, train: gear, helice: t * 40, roule: d.roule, noirci: noirci, coupe: bord);
    }
    // Les feux : rouge et vert au bout des ailes, l'éclat blanc, et les phares près du sol.
    vm.Vector3 pt(double x, double y, double z) => place.transform3(vm.Vector3(x, y, z));
    void feu(vm.Vector3 p, double taille, Color c, double f) =>
        lueurs.add(Panneau(p.x, p.y, p.z + 1, len * taille, len * taille, r: c.r, g: c.g, b: c.b, a: f, mode: 1));
    final bout = a.modele.meta['bout'] as List?;
    if (bout != null) {
      final x = (bout[0] as num).toDouble(), y = (bout[1] as num).toDouble(), z = (bout[2] as num).toDouble();
      feu(pt(x, y, z), 0.045, const Color(0xFF30FF70), 0.6);
      feu(pt(x, y, -z), 0.035, const Color(0xFFFF3040), 0.6);
      final eclat = (t * 1.1) % 1;
      if (eclat < 0.07 || (eclat > 0.14 && eclat < 0.19)) {
        feu(pt(x, y, z), 0.10, Colors.white, 0.75);
        feu(pt(x, y, -z), 0.07, Colors.white, 0.6);
      }
    }
    if (gear > 0.5 && phase != FlightPhase.ground) {
      final nez = pt(30, -6, 3);
      feu(nez, 0.08, const Color(0xFFFFF3D0), 0.7);
      if (auSol < 0.4) {
        m.dessine(
          d.carre,
          vm.Matrix4.translation(vm.Vector3(planeX + len * 0.95, sol + 1.0 * u, 0))
            ..scaleByVector3(vm.Vector3(len * 0.9, 1, len * 0.4)),
          teinte: vm.Vector3(1, 0.95, 0.78),
          voile: 0.28 * (1 - auSol * 2.5) * (0.5 + 0.5 * (1 - day)),
          ombre: true,
        );
      }
    }
  }

  /// Le TURBO laisse derrière lui une traînée jaune et rouge, aux couleurs du drapeau.
  void _trainee3D(List<Panneau> lueurs) {
    final n = _trail.length;
    if (n < 2) return;
    final len = planeLength;
    for (var i = 1; i <= n; i++) {
      final a = _trail[i - 1], b = i == n ? _tail() : _trail[i], k = i / n;
      final dx = b.dx - a.dx, dy = a.dy - b.dy, l = math.sqrt(dx * dx + dy * dy) + len * 0.05, r = math.atan2(dy, dx);
      final x = (a.dx + b.dx) / 2, y = _h - (a.dy + b.dy) / 2;
      lueurs
        ..add(
          Panneau(
            x,
            y,
            -len * 0.04,
            l * 1.7,
            len * 0.17,
            r: 1,
            g: 0.80,
            b: 0.10,
            a: 0.55 * k,
            e0: 0.7,
            mode: 1,
            tourne: r,
          ),
        )
        ..add(
          Panneau(
            x,
            y,
            -len * 0.03,
            l * 1.6,
            len * 0.085,
            r: 0.95,
            g: 0.10,
            b: 0.12,
            a: 0.75 * k,
            e0: 0.9,
            mode: 1,
            tourne: r,
          ),
        );
    }
  }

  /// Le camion de kérosène et les pompiers, à l'escale.
  /// Le feu et la fumée : de vraies volutes qui roulent, et des flammes qui montent et partent dans le vent.
  void _feu3D(List<Panneau> lueurs, List<Panneau> nuees) {
    void volute(double x, double y, double z, double r, double gris, double a, int i, double tourne) {
      // De la fumée molle : un cœur sombre, puis des boules plus claires qui roulent autour.
      nuees.add(Panneau(x, y, z, r * 2.7, r * 2.4, r: gris, g: gris * 0.97, b: gris * 0.94, a: a, e0: 1, mode: 1));
      for (var j = 0; j < 3; j++) {
        final q = tourne * 0.8 + j * 2.1 + i, c = gris * (1.12 + 0.10 * j);
        nuees.add(
          Panneau(x + math.cos(q) * r * 0.55, y + math.sin(q) * r * 0.45, z + 0.5 + j, r * 1.7, r * 1.5, r: c, g: c * 0.98, b: c * 0.95, a: a * 0.8, e0: 1, mode: 1),
        );
      }
    }

    // La fumée que laissent les coups et l'épave.
    for (final (i, p) in _particles.indexed) {
      if (!p.smoke) continue;
      final k = (p.age / p.life).clamp(0.0, 1.0);
      volute(p.x, _h - p.y, planeLength * 0.05, p.size * (1.2 + 1.8 * k), 0.42, 0.85 * (1 - k), i, i * 1.3 + p.age);
    }
    if (_drowned || phase != FlightPhase.crashed && !_wrecked) return;
    final len = planeLength, c = math.cos(pitch), s = math.sin(pitch);
    final force = phase == FlightPhase.crashed ? math.min(1.0, phaseTime * 1.5 + 0.3) : 0.7;
    final pose = _impact || _wrecked, vent = pose ? 0.25 : 1.0;
    Offset sur(double k) => Offset(planeX + c * len * k * _facing, _h - planeY - s * len * k);
    final foyers = [
      (sur(0.02), len * 0.11 * force, 0.0),
      (sur(-0.3), len * 0.08 * force, 1.7),
      if (pose) ...[
        (Offset(planeX - len * 0.25, _h - planeY - len * 0.10), len * 0.15, 3.1),
        (Offset(planeX + len * 0.2, _h - planeY - len * 0.11), len * 0.12, 4.4),
      ],
    ];
    for (final (at, r, graine) in foyers) {
      final z = len * 0.09;
      lueurs.add(Panneau(at.dx, at.dy, z, r * 5, r * 4, r: 1, g: 0.35, b: 0.06, a: 0.45 + 0.1 * math.sin(t * 23 + graine), mode: 1));
      for (var i = 0; i < 16; i++) {
        final h = _hasard(i * 3.0 + graine), k = (t * (1.5 + h * 0.6) + i / 16) % 1, reste = 1 - k;
        lueurs.add(
          Panneau(
            at.dx - r * (vent * 3.6 * k * k + 0.4 * vent * k) + r * 0.5 * (h - 0.5) * (1 + k) + r * 0.16 * math.sin(t * 9 + i),
            at.dy + r * (0.1 + (2.6 - vent) * k),
            z + r * (h - 0.5),
            r * (0.45 + 0.9 * reste),
            r * (0.8 + 1.2 * reste),
            r: 1,
            g: 0.18 + 0.66 * reste * reste,
            b: 0.03 + 0.38 * reste * reste * reste,
            a: 0.85 * math.min(1, k * 8) * reste,
            e0: 0.45 + 0.5 * reste,
            mode: 1,
          ),
        );
      }
      for (var i = 0; i < 9; i++) {
        final k = (t * 0.55 + i / 9 + graine) % 1;
        volute(
          at.dx - r * (0.8 + 9 * k) * vent + r * 0.5 * math.sin(i * 2.4 + t),
          at.dy + r * (0.9 + (4.6 - 2 * vent) * k),
          -len * 0.04 - i,
          r * (0.7 + 2.2 * k),
          0.30 + 0.16 * k,
          0.9 * math.min(1, k * 6) * (1 - k * k),
          i,
          i * 1.1 + t * 0.5,
        );
      }
    }
  }

  void _equipe3D(Decor3D d, double sol) {
    // Un camion et ses roues, qui tournent quand il roule. Son nez est vers la gauche.
    void camion(String nom, double x, double z, double taille, double cap) {
      final place = vm.Matrix4.translation(vm.Vector3(x, sol, z))
        ..rotateY(cap)
        ..scaleByVector3(vm.Vector3.all(taille));
      d.pose(nom, place);
      _roues3D(d, nom, place, x * (cap > math.pi / 2 ? 1 : -1) / (0.52 * taille) * -1);
      _ombre3D(d, x, sol + 0.6 * _unit, z, taille * 10, taille * 3.4);
    }

    if (_camion case (final x, final cap, final avance)?) {
      final z = planeLength * 0.30 + avance * 2, taille = _metre * 1.35;
      camion('citerne', x, z, taille, cap);
      // Le tuyau part du flanc de la citerne, derrière la cabine.
      final o = cameraDuJeu(_w, _h).$2, k = (o.z - z - 1.3 * taille) / o.z;
      _enrouleur = Offset(o.x + (x - 0.2 * taille - o.x) / k, _h - (o.y + (sol + 2.1 * taille - o.y) / k));
      // Celui qui fait le plein, près de l'aile.
      _gens3D(d, 'agent', _truckStep == 2 ? 'd' : 'signe', planeX + planeLength * 0.16, sol, planeLength * 0.22, taille * 1.15, cap: 2.6);
    }
    if (phase != FlightPhase.ground || _service < 0) return;
    final me = _metre * 1.35, r = _rescue ? 2.5 : 0.0, part = _depart, dx = planeX - (worldX - _parkX);
    final arrive = Curves.easeOut.transform(((_service - r) / 1.5).clamp(0.0, 1.0));
    final loin = _w + 200 * _unit;
    // La citerne arrive, fait le plein, puis tourne et s'en va avant que l'avion bouge.
    final k = ((_service - part + 1.6) / 3.4).clamp(0.0, 1.0), stop = dx + planeLength * 0.42, zc = planeLength * 0.26;
    if (k < 1) {
      final tourne = _lisse(k / 0.42), a = math.pi * tourne, rayon = 5.0 * me, file = math.max(0.0, k - 0.42) / 0.58;
      camion(
        'citerne',
        (arrive < 1 ? loin + (stop - loin) * arrive : stop) - math.sin(a) * rayon + file * file * (_w * 1.4),
        zc + rayon * 0.8 * (1 - math.cos(a)) / 2,
        me,
        a,
      );
    }
    if (r > 0 && _service < r + 4) {
      final f = ((_service - r - 2) / 2).clamp(0.0, 1.0);
      camion(
        'pompier',
        loin + (dx + planeLength * 0.75 - loin) * Curves.easeOut.transform((_service / 1.2).clamp(0.0, 1.0)) + f * f * _w * 1.5,
        planeLength * 0.42,
        me,
        f > 0 ? math.pi : 0,
      );
    }
    if (_service < 1.2 + r) return;
    // L'équipe au sol : un contrôle le moteur, un guide, le dernier donne le départ. Quand l'avion roule, ils le saluent.
    final parti = _service > part;
    for (final (i, place) in [-0.12, 0.18, if (_service > part - 1) 0.62].indexed) {
      final x = dx + planeLength * place, z = planeLength * (parti ? 0.27 : 0.20);
      if (x < -_w || x > _w * 2) continue;
      _ombre3D(d, x, sol + 0.6 * _unit, z, me * 1.1, me * 0.9, 0.45);
      _gens3D(d, 'agent', (t * (1.4 + i * 0.3) + i) % 2 < 1 ? 'signe' : 'd', x, sol, z, me * 1.1, cap: parti ? math.pi / 2 : const [1.9, 2.6, math.pi][i]);
    }
  }

  static double _lisse(double k) => Curves.easeInOut.transform(k.clamp(0.0, 1.0));

  // ------------------------------------------------------------------ les menaces

  void _chasse3D(Decor3D d, List<Panneau> lueurs, List<Panneau> nuees) {
    final m = d.m;
    _bataille3D(lueurs, nuees);
    for (final j in _jets) {
      if (j.wait > 0 || j.warn > 0) continue;
      final y = _h - j.y;
      // Celui qui s'éloigne part vraiment dans la profondeur du ciel.
      final loin = j.gone > 0 && !j.leaving ? Curves.easeIn.transform(j.gone) : 0.0;
      if (j.missile) {
        final l = _jetLength * (j.guide ? 0.62 : j.roquette ? 0.30 : 0.5), a = math.atan2(j.drift + (j.guide ? j.vy : 0), j.speed);
        final place = vm.Matrix4.translation(vm.Vector3(j.x, y, 0))
          ..rotateZ(a)
          ..rotateX(t * 3)
          ..scaleByVector3(vm.Vector3.all(l));
        if (j.guide) {
          d.pose('missile2', place);
          // L'œil rouge du guidage clignote : ce missile-là te suit.
          if ((t * 5) % 1 < 0.5) lueurs.add(Panneau(j.x - l * 0.6 * math.cos(a), y - l * 0.6 * math.sin(a), 4, l * 0.5, l * 0.5, r: 1, g: 0.1, b: 0.08, a: 0.95, mode: 1));
        } else {
          m.dessine(m.modeleOuNull('missile')!['corps'], place);
        }
        final cx = math.cos(a), sy = math.sin(a);
        for (var i = 0; i < 11; i++) {
          final k = i / 10,
              x = l * (0.7 + k * 2.6),
              o = math.sin(t * 9 + i * 1.3 + j.y * 0.05) * l * 0.05 * k,
              r = l * (0.24 + k * 0.62);
          lueurs.add(
            Panneau(
              j.x + x * cx,
              y + x * sy + o,
              -4 - i.toDouble(),
              r,
              r,
              r: 0.86,
              g: 0.87,
              b: 0.90,
              a: 0.62 * (1 - k),
              e0: 1,
              mode: 1,
            ),
          );
        }
        final f = 0.8 + 0.2 * math.sin(t * 70 + j.y);
        lueurs
          ..add(
            Panneau(
              j.x + l * 0.80 * cx,
              y + l * 0.80 * sy,
              1,
              l * 1.1 * f,
              l * 0.42,
              r: 1,
              g: 0.45,
              b: 0.10,
              a: 0.95,
              mode: 1,
              tourne: a,
            ),
          )
          ..add(
            Panneau(
              j.x + l * 0.66 * cx,
              y + l * 0.66 * sy,
              2,
              l * 0.5 * f,
              l * 0.18,
              r: 1,
              g: 0.95,
              b: 0.75,
              a: 1,
              e0: 0.8,
              mode: 1,
              tourne: a,
            ),
          );
        continue;
      }
      if (j.heli) {
        final l = _jetLength * 1.25, k = l / 19;
        final place = vm.Matrix4.translation(vm.Vector3(j.x + 1.8 * k, y - 1.2 * k, -loin * _h * 2))
          ..rotateY(math.pi - 0.42)
          ..rotateZ(j.leaving ? -0.20 : -0.06 - math.sin(t * 1.3 + j.y * 0.01) * 0.03)
          ..rotateX(math.sin(t * 0.9 + j.age) * 0.05 + (j.vy / _h) * 0.5)
          ..scaleByVector3(vm.Vector3.all(k));
        d.pose('helico', place, voile: 1 - loin);
        // Le rotor tourne si vite qu'on voit ses pales et leur disque.
        final moyeu = place.clone()..translateByVector3(vm.Vector3(-0.2, 2.52, 0));
        m.dessine(
          d.carre,
          moyeu.clone()..scaleByVector3(vm.Vector3(17.5, 1, 17.5)),
          teinte: vm.Vector3(0.12, 0.13, 0.12),
          voile: 0.34 * (1 - loin),
          ombre: true,
        );
        d.pose('rotor', moyeu..rotateY(t * 38), voile: 1 - loin);
        final queue = place.clone()
          ..translateByVector3(vm.Vector3(-9.75, 2.55, 0.3))
          ..rotateX(math.pi / 2)
          ..rotateY(t * 60);
        d.pose('rotor_queue', queue, voile: 1 - loin);
        if ((t * 1.6) % 1 < 0.12) {
          final p = place.transform3(vm.Vector3(-9.7, 3.4, 0));
          lueurs.add(Panneau(p.x, p.y, p.z + 2, l * 0.16, l * 0.16, r: 1, g: 0.15, b: 0.1, a: 0.9, mode: 1));
        }
        continue;
      }
      final l = _jetLength * 1.12, k = l / 18.2;
      final penche = j.leaving ? 0.0 : math.atan2(j.drift, j.speed) * 0.5;
      final place = vm.Matrix4.translation(vm.Vector3(j.x - 1.5 * k, y - 1.2 * k, -loin * _h * 2.4))
        ..rotateY(math.pi - 0.36)
        ..rotateZ(-penche)
        ..rotateX((j.leaving ? -0.75 * math.min(1, j.leaveT * 1.6) : 0.0) + (j.vy / _h) * 1.2)
        ..scaleByVector3(vm.Vector3.all(k));
      d.pose(j.modele, place, voile: 1 - loin, teinte: j.part ? vm.Vector3(0.45, 0.72, 1.25) : null);
      final q = place.transform3(vm.Vector3(-10.9, 0.55, 0)), f = 0.85 + 0.15 * math.sin(t * 60 + j.y);
      final plein = j.leaving ? 1.6 : 1.0;
      lueurs
        ..add(
          Panneau(
            q.x + l * 0.13 * plein,
            q.y,
            q.z,
            l * 0.52 * f * plein,
            l * 0.13,
            r: 1,
            g: 0.42,
            b: 0.12,
            a: 0.85 * (1 - loin),
            mode: 1,
          ),
        )
        ..add(
          Panneau(
            q.x + l * 0.06 * plein,
            q.y,
            q.z + 1,
            l * 0.24 * f * plein,
            l * 0.065,
            r: 0.7,
            g: 0.85,
            b: 1,
            a: 1 - loin,
            e0: 0.4,
            mode: 1,
          ),
        );
    }
  }

  static const _aerogares = {
    'Lubumbashi': 'luano', 'Bukavu': 'aero_bukavu', 'Goma': 'aero_goma', 'Kisangani': 'aero_kisangani', 'Mbuji-Mayi': 'aero_mbujimayi',
    'Kananga': 'aero_kananga', 'Mbandaka': 'aero_mbandaka', 'Kolwezi': 'aero_kolwezi', 'Matadi': 'aero_matadi', 'Bunia': 'aero_bunia',
    'Kalemie': 'aero_kalemie', 'Kindu': 'aero_kindu', 'Gemena': 'aero_gemena', 'Kikwit': 'aero_kikwit', 'Likasi': 'aero_likasi',
  };

  /// La bataille autour de l'avion : la défense aérienne tire du sol, les obus éclatent, l'horizon brûle.
  void _bataille3D(List<Panneau> lueurs, List<Panneau> nuees) {
    if (_zone == null || _finaleT >= 0) return;
    final u = _unit, force = _waveActive ? 1.0 : 0.35, k0 = _zoneFade;
    // Les balles traçantes, par rafales, du sol vers le ciel.
    for (var i = 0; i < 4; i++) {
      final cycle = t * 0.55 + i * 0.27, n = cycle.floor(), q = cycle - n, x0 = _w * _hasard(n * 3.7 + i * 11.3) * 1.2;
      if (_hasard(n * 1.9 + i * 5.7) > 0.35 + 0.6 * force) continue;
      final a = 1.15 + 0.75 * _hasard(n * 7.7 + i), z = -_h * (0.6 + 1.4 * _hasard(n + i * 2.2));
      for (var b = 0; b < 7; b++) {
        final p = q * 1.9 - b * 0.075;
        if (p < 0 || p > 1) continue;
        lueurs.add(
          Panneau(x0 + math.cos(a) * p * _h * 2.2, -_h * 0.4 + math.sin(a) * p * _h * 2.2, z, 26 * u, 3.4 * u, r: 1, g: 0.72, b: 0.25, a: 0.95 * k0, e0: 0.6, mode: 1, tourne: a),
        );
      }
    }
    // Les obus qui éclatent loin derrière : un éclair, puis une boule de fumée noire qui se défait.
    for (var i = 0; i < 5; i++) {
      final cycle = t * 0.42 + i * 0.2, n = cycle.floor(), q = cycle - n;
      if (_hasard(n * 2.3 + i * 9.1) > 0.30 + 0.65 * force) continue;
      final z = -_h * (0.9 + 1.6 * _hasard(n * 4.1 + i)), ouvre = 1 - z / (_h * 3);
      final x = _w * (0.5 + (_hasard(n * 5.9 + i * 3) - 0.5) * ouvre) - q * 60 * u, y = _h * (0.5 + (_hasard(n * 8.3 + i * 7) - 0.45) * 0.8 * ouvre);
      if (q < 0.14) {
        final f = 1 - q / 0.14;
        lueurs
          ..add(Panneau(x, y, z + 2, 170 * u * (1.2 - f * 0.5), 150 * u * (1.2 - f * 0.5), r: 1, g: 0.55, b: 0.18, a: 0.9 * f * k0, mode: 1))
          ..add(Panneau(x, y, z + 3, 60 * u, 60 * u, r: 1, g: 0.95, b: 0.75, a: f * k0, mode: 1));
      }
      final r = (26 + 52 * math.sqrt(q)) * u;
      for (var b = 0; b < 4; b++) {
        final a = b * 1.7 + n;
        final (u0, v0) = _case((n + b * 3) % 8);
        nuees.add(
          Panneau(x + math.cos(a) * r * 0.4, y + math.sin(a) * r * 0.35, z, r * 2.1, r * 1.5, u0: u0, v0: v0, u1: u0 + 0.5, v1: v0 + 0.25, r: 0.20, g: 0.19, b: 0.20, a: 0.85 * (1 - q) * k0, e0: 0.7, tourne: a * 0.4),
        );
      }
    }
    // Les incendies à l'horizon.
    for (var i = 0; i < 5; i++) {
      final pas = _w * 0.9, x = ((i * pas - worldX * 0.10) % (pas * 5)) - pas, f = 0.8 + 0.2 * math.sin(t * 9 + i * 2);
      lueurs.add(Panneau(x, _h * 0.20, -_h * 3, 300 * u * f, 90 * u * f, r: 1, g: 0.36, b: 0.08, a: 0.5 * k0, mode: 1));
    }
  }

  void _obstacles3D(Decor3D d, List<Panneau> lueurs, List<Panneau> nuees) {
    final m = d.m, u = _unit;
    final oiseau = m.modeleOuNull('oiseau')!;
    for (final b in _birds) {
      final bat = math.sin(t * 14 + b.phase) * 0.62 + 0.12;
      final place = vm.Matrix4.translation(vm.Vector3(b.x, _h - b.y, 0))
        ..rotateY(-0.5)
        ..rotateX(0.35)
        ..scaleByVector3(vm.Vector3.all(21 * u));
      m.dessine(oiseau['corps'], place);
      m.dessine(oiseau['aile'], place.clone()..rotateX(-bat));
      m.dessine(
        oiseau['aile'],
        place.clone()
          ..scaleByVector3(vm.Vector3(1, 1, -1))
          ..rotateX(-bat),
      );
    }
    for (final h in _hazards) {
      switch (h.kind) {
        case _HazardKind.strike:
          final r = 46 * u, cyc = (h.age + h.phase) % 1.2, on = cyc > 0.95, warn = on ? 1.0 : cyc / 0.95;
          _orage3D(nuees, h.x, h.y, r, on ? 1 : 0.3 * warn * warn, (h.phase * 977).round());
          final haut = _h - (h.y + r * 0.45), bas = _h - (h.y + h.size), milieu = (haut + bas) / 2;
          // La colonne qui s'allume avant l'éclair : c'est elle qu'il faut éviter.
          lueurs.add(
            Panneau(
              h.x,
              milieu,
              0,
              74 * u,
              (haut - bas) * 1.25,
              r: 1,
              g: 0.86,
              b: 0.40,
              a: 0.16 + 0.36 * warn * warn,
              mode: 1,
            ),
          );
          if (on)
            _eclair3D(
              lueurs,
              Offset(h.x, h.y + r * 0.3),
              Offset(h.x, h.y + h.size),
              2,
              1,
              (h.phase * 977).round() + (h.age / 1.2).floor() * 7,
              3.6 * u,
            );
        case _HazardKind.smoke:
          final w = h.size;
          for (var i = 0; i < 12; i++) {
            final k = (h.age * 0.32 + i / 12) % 1;
            final y = _h - (_h - h.y) * k,
                r = w * (0.55 + 0.6 * k),
                x = h.x + math.sin(h.phase + k * 5 + t * 0.8) * w * 0.16 * k;
            final (u0, v0) = _case(i % 2 == 0 ? 0 : 7);
            nuees.add(
              Panneau(
                x,
                _h - y,
                (i % 3 - 1) * r * 0.4,
                r * 4.4,
                r * 2.9,
                u0: u0,
                v0: v0,
                u1: u0 + 0.5,
                v1: v0 + 0.25,
                r: 0.72,
                g: 0.62,
                b: 0.55,
                a: 0.95 * (1 - k * k * 0.75),
                e0: 0.72,
                tourne: i * 1.1 + t * 0.15,
              ),
            );
          }
          final f = 0.85 + 0.15 * math.sin(t * 17);
          lueurs
            ..add(Panneau(h.x, 6 * u, w * 0.5, w * 3.0 * f, w * 1.8 * f, r: 1, g: 0.42, b: 0.08, a: 0.9, mode: 1))
            ..add(Panneau(h.x, 0, w * 0.55, w * 1.3 * f, w * 1.0 * f, r: 1, g: 0.85, b: 0.4, a: 1, mode: 1));
        case _HazardKind.twister:
          // Un entonnoir de nuages noirs qui tourne sur lui-même, de l'orage jusqu'à sa pointe, avec ce qu'il a arraché.
          final tip = _h - _twisterTip(h), top = _h * 1.02, w0 = 78 * u;
          double axe(double k) => h.x + math.sin(h.age * 1.7 + h.phase + k * 3.2) * 16 * u * k;
          for (var i = 0; i < 26; i++) {
            final k = i / 25, y = top + (tip - top) * k, w = w0 * math.pow(1 - k, 1.35) + 9 * u;
            for (var j = 0; j < 2; j++) {
              final (u0, v0) = _case((i + j * 3) % 8);
              final a = h.age * (5 + 6 * k) + i * 0.9 + j * math.pi, c = 0.30 + 0.10 * math.cos(a);
              nuees.add(
                Panneau(
                  axe(k) + math.cos(a) * w * 0.34,
                  y,
                  math.sin(a) * w * 0.34,
                  w * 1.9,
                  w * 0.95 + 14 * u,
                  u0: u0,
                  v0: v0,
                  u1: u0 + 0.5,
                  v1: v0 + 0.25,
                  r: c,
                  g: c * 1.03,
                  b: c * 1.14,
                  a: 0.94,
                  e0: 0.8,
                  tourne: -a * 0.15,
                ),
              );
            }
          }
          for (var i = 0; i < 14; i++) {
            final k = 0.55 + 0.45 * _hasard(i * 3.1), a = h.age * (7 + 3 * _hasard(i * 1.7)) + i * 2.1, q = (26 + 30 * _hasard(i * 5.3)) * u;
            nuees.add(
              Panneau(axe(k) + math.cos(a) * q, top + (tip - top) * k + math.sin(a * 0.7) * 8 * u, math.sin(a) * q, 5 * u, 4 * u, r: 0.22, g: 0.16, b: 0.10, a: 0.95, e0: 1, tourne: a, mode: 1),
            );
          }
          _orage3D(nuees, h.x, _h * 0.02, 58 * u, (math.sin(h.age * 9) > 0.93) ? 0.8 : 0.1, 5);
        case _HazardKind.wall:
          // Deux murailles noires pleines d'éclairs ; entre elles, la lumière du passage.
          final mid = _wallGap(h), eclat = math.sin(h.age * 7 + h.phase) > 0.8;
          lueurs.add(Panneau(h.x, _h - mid, -30 * u, 210 * u, h.size * 1.5, r: 1, g: 0.90, b: 0.62, a: 0.30, mode: 1));
          for (var i = 0; i < 6; i++) {
            final haut = i.isEven, rang = i ~/ 2, y = mid + (haut ? -1 : 1) * (h.size / 2 + (44 + rang * 74) * u);
            if (y < -70 * u || y > _h + 90 * u) continue;
            _orage3D(nuees, h.x + math.sin(i * 2.3) * 16 * u, y, 58 * u, eclat && rang == 0 ? 0.9 : 0.12, i * 3 + 1);
          }
          if (eclat) {
            for (final sens in const [-1.0, 1.0]) {
              final y0 = mid + sens * (h.size / 2 + 40 * u);
              _eclair3D(lueurs, Offset(h.x - 40 * u, y0), Offset(h.x + 44 * u, y0 + sens * 60 * u), 40 * u, 1, (h.age * 7).floor() + (sens > 0 ? 3 : 0), 2.8 * u);
            }
          }
        case _HazardKind.drone:
          final x = m.modeleOuNull('drone')!;
          final place = vm.Matrix4.translation(vm.Vector3(h.x, _h - h.y, 0))
            ..rotateY(-0.5)
            ..rotateX(0.35)
            ..rotateZ(-math.cos(h.age * 2.6 + h.phase) * 0.14)
            ..scaleByVector3(vm.Vector3.all(34 * u));
          m.dessine(x['corps'], place);
          for (final (i, p) in (x.meta['helices'] as List).indexed) {
            final q = place.clone()
              ..translateByVector3(
                vm.Vector3((p[0] as num).toDouble(), (p[1] as num).toDouble(), (p[2] as num).toDouble()),
              );
            m.dessine(
              d.carre,
              q.clone()..scaleByVector3(vm.Vector3(1.0, 1, 1.0)),
              teinte: vm.Vector3(0.85, 0.88, 0.92),
              voile: 0.45,
              ombre: true,
            );
            m.dessine(x['helice'], q..rotateY(t * (i.isEven ? 47 : -47) + i));
          }
      }
    }
    // Les arches : l'avion passe vraiment au travers.
    final anneau = m.modeleOuNull('anneau')!;
    for (final r in _rings) {
      final pass = r.at < 0 ? 0.0 : ((t - r.at) / 0.45).clamp(0.0, 1.0);
      if (pass >= 1) continue;
      final ry = _ringRy * (1 + 0.55 * Curves.easeOut.transform(pass));
      final (main, bord) = switch (r.style) {
        0 => (const Color(0xFF1E7BFF), ChachaColors.yellow),
        1 => (const Color(0xFFE8343C), ChachaColors.yellow),
        _ => (const Color(0xFFFFC21A), const Color(0xFF1E7BFF)),
      };
      final place = vm.Matrix4.translation(vm.Vector3(r.x, _h - r.y, 0))
        ..rotateY(-0.22)
        ..rotateX(t * 0.8)
        ..scaleByVector3(vm.Vector3.all(ry));
      m.dessine(anneau['corps'], place, teinte: _v3(main), voile: 1 - pass, lueur: 0.25 + 1.5 * pass);
      m.dessine(anneau['bord'], place, teinte: _v3(bord), voile: 1 - pass, lueur: 0.3);
    }
  }

  // ------------------------------------------------------------------ ce qu'on attrape

  void _cadeaux3D(Decor3D d, List<Panneau> lueurs) {
    final m = d.m, u = _unit;
    void halo(double x, double y, double r, Color c, double a) =>
        lueurs.add(Panneau(x, y, -r * 0.6, r * 2, r * 2, r: c.r, g: c.g, b: c.b, a: a, mode: 1));
    for (final p in _pickups) {
      final x = p.x, y = _h - p.y, r = p.radius * u;
      final tour = math.sin(t * 1.8 + p.y * 0.05);
      vm.Matrix4 place(double cap, double taille, [double rz = 0]) => vm.Matrix4.translation(vm.Vector3(x, y, 0))
        ..rotateY(cap)
        ..rotateZ(rz)
        ..scaleByVector3(vm.Vector3.all(taille));
      switch (p.kind) {
        case _PickupKind.medal:
          final pulse = 1 + 0.08 * math.sin(t * 5);
          halo(x, y, r * 2.3 * pulse, const Color(0xFFFFD34D), 0.38);
          final portrait = _portraits[p.event!.photo] != null;
          m.dessine(
            m.modeleOuNull('piece')!['corps'],
            place(portrait ? 0 : 0.10 * tour, r * (portrait ? 1.17 : 1.08)),
            lueur: 0.35,
          );
          if (portrait) {
            final b = place(0, 1)..translateByVector3(vm.Vector3(r * 1.05, r * 0.6, r * 0.3));
            d.pose(
              'bidon',
              b
                ..rotateY(0.5 * tour)
                ..scaleByVector3(vm.Vector3.all(r * 0.42)),
              lueur: 0.3,
            );
          }
        case _PickupKind.star:
          halo(x, y, r * 2.4, const Color(0xFFFFE066), 0.4);
          m.dessine(m.modeleOuNull('etoile')!['corps'], place(0.95 * math.sin(t * 2.2 + p.y), r * 1.12, 0.12 * math.sin(t * 1.7)), lueur: 0.6);
        case _PickupKind.fuel:
          halo(x, y, r * 2.4, const Color(0xFFFF5A4A), 0.34);
          d.pose('bidon', place(0.55 * tour + 0.2, r * 1.12, 0.06 * math.sin(t * 2.3)), lueur: 0.3);
        case _PickupKind.ball:
          halo(x, y, r * 2, Colors.white, 0.24);
          m.dessine(m.modeleOuNull('ballon')!['corps'], place(t * 1.4, r, t * 3), lueur: 0.15);
        case _PickupKind.repair:
          halo(x, y, r * 2.1, const Color(0xFF7CF0A6), 0.32);
          m.dessine(m.modeleOuNull('caisse')!['corps'], place(0.5 + 0.35 * tour, r * 0.92), lueur: 0.25);
      }
    }
    const papiers = [Color(0xFFE8343C), Color(0xFF1E7BFF), Color(0xFF27AE60), Color(0xFF8E44AD), Color(0xFFFF8A1E)];
    for (final g in _gifts) {
      final c = papiers[(g.life * 7).floor() % papiers.length], x = m.modeleOuNull('cadeau')!;
      final p = vm.Matrix4.translation(vm.Vector3(g.x, _h - g.y, 4))
        ..rotateY(g.rot * 0.9)
        ..rotateX(0.35 + 0.2 * math.sin(g.rot))
        ..scaleByVector3(vm.Vector3.all(g.size * 0.62));
      m.dessine(x['corps'], p, teinte: _v3(c), lueur: 0.2);
      m.dessine(x['ruban'], p, lueur: 0.2);
    }
  }

  // ------------------------------------------------------------------ nuages, orages, pluie

  static (double, double) _case(int n) => ((n % 2) * 0.5, (n ~/ 2) * 0.25);

  void _nuage3D(
    List<Panneau> l,
    double x,
    double y,
    double z,
    double r,
    int n, {
    double a = 1,
    double noir = 0,
    double eclair = 0,
    double brume = 0,
  }) {
    final (u0, v0) = _case(n % 8);
    // Le miroir double les formes : on ne voit jamais deux fois le même nuage côte à côte.
    final m = (n ~/ 8).isOdd;
    // Il respire et se balance, chacun à son rythme.
    final vie = 1 + 0.045 * math.sin(t * 0.55 + n * 1.7), haut = 1 + 0.06 * math.sin(t * 0.43 + n * 2.9);
    l.add(
      Panneau(
        x + r * 0.06 * math.sin(t * 0.31 + n),
        y + r * 0.35,
        z,
        r * 6.4 * vie,
        r * 3.2 * haut,
        u0: m ? u0 + 0.5 : u0,
        v0: v0,
        u1: m ? u0 : u0 + 0.5,
        v1: v0 + 0.25,
        a: a,
        e0: noir,
        e1: eclair,
        e2: brume,
        mode: (n % 16) * 0.028,
        tourne: 0.035 * math.sin(t * 0.37 + n * 1.3),
      ),
    );
  }

  /// Un nuage d'orage : trois masses noires l'une dans l'autre, éclairées de l'intérieur par la foudre.
  void _orage3D(List<Panneau> l, double x, double yJeu, double r, double flash, int n) {
    // Les masses noires tournent lentement l'une autour de l'autre : l'orage gonfle et se tord.
    final y = _h - yJeu, o = t * 0.5 + n, dx = r * 0.16 * math.cos(o), dy = r * 0.12 * math.sin(o * 1.3);
    _nuage3D(l, x + r * 0.35 + dx, y + r * 0.55 + dy, -r * 1.2, r * 0.92, n + 3, noir: 0.92, eclair: flash * 0.8);
    _nuage3D(l, x, y - r * 0.05, 0, r * 0.95, n, noir: 1, eclair: flash);
    _nuage3D(l, x - r * 0.45 - dx, y - r * 0.35 - dy, r * 0.7, r * 0.62, n + 5, noir: 0.96, eclair: flash * 0.6);
  }

  void _nuages3D(vm.Vector3 oeil, bool plein, double monte, double stormy, List<Panneau> nuees) {
    final eau = _eau;
    _eau = null;
    for (final c in _clouds) {
      final n = identityHashCode(c) % 16;
      if (c.storm) {
        _orage3D(nuees, c.x, c.y, c.r, c.flash, n);
        continue;
      }
      final z = c.depth < 0.6 ? -(1 - c.depth) * _h * 5 : 30 * _unit;
      final (x, y, k) = _profond(oeil, c.x, _h - c.y, z);
      _nuage3D(
        nuees,
        x,
        y,
        z,
        c.r * k * (c.depth < 0.6 ? 1.15 : 1.25),
        n,
        noir: 0.75 * stormy,
        brume: c.depth < 0.6 ? 0.25 * (1 - c.depth) : 0,
      );
    }
    if (!plein) return;
    // La mer de nuages : au décollage on la traverse, en croisière on vole au-dessus.
    const nb = 34;
    for (var i = 0; i < nb; i++) {
      double h(double a) => _hasard(i * 7.3 + a);
      final loin = i / nb;
      final z = -_h * (14.5 * math.pow(1 - loin, 1.5) + 0.7);
      final champ = _w * (oeil.z - z) / oeil.z * 1.35 + _h * 3;
      final x = oeil.x + ((h(1) * champ - worldX * 0.95) % champ) - champ / 2;
      final r = _h * (0.20 + 0.26 * h(2)) * (1 + 1.5 * (1 - loin));
      final bas = oeil.y - _h * (0.75 + 0.9 * h(3)) - (oeil.z - z) * 0.13;
      final y = bas + (1 - monte) * _h * (2.0 + 5 * (1 - loin));
      if (y - r * 2 > oeil.y + (oeil.z - z) * 0.5) continue;
      // Au-dessus du fleuve, un nuage qui toucherait l'eau se dissipe au lieu d'être coupé par elle.
      final libre = eau == null ? 1.0 : 1 - eau.$2 * (1 - ((y - r * 1.2 - eau.$1) / (r * 0.8)).clamp(0.0, 1.0));
      if (libre < 0.02) continue;
      _nuage3D(
        nuees,
        x,
        y,
        z,
        r,
        (h(4) * 16).floor(),
        a: (monte * 1.6).clamp(0.0, 1.0) * libre,
        noir: 0.8 * stormy,
        brume: 0.42 * (1 - loin),
      );
    }
  }

  /// La pluie : une couche grise sous l'avion, et des gouttes à toutes les distances.
  void _pluie3D(double force, List<Panneau> nuees, List<Panneau> lueurs) {
    final haut = _h - _rainTop, u = _unit;
    for (var i = 0; i < 9; i++) {
      final long = _w + 700 * u, x = ((i * long / 9 - worldX * 0.5) % long) - 350 * u;
      _nuage3D(
        nuees,
        x,
        haut - (i % 3) * 22 * u,
        -(60 + (i % 4) * 50) * u,
        (58 + (i * 23) % 30) * u,
        i * 5,
        a: 0.92 * force,
        noir: 0.9,
        eclair: _bolt * 0.5,
      );
    }
    final n = (90 * force).round(), chute = haut + 20 * u;
    for (var i = 0; i < n; i++) {
      final z = (_hasard(i * 3.3) * 1.5 - 1.1) * _h, long = _w * 1.8;
      final x = ((_hasard(i * 9.1) * long - worldX * 0.6) % long) - _w * 0.4;
      final y = haut - ((_hasard(i * 5.7) * chute + t * 950 * u) % chute);
      lueurs.add(
        Panneau(x, y, z, 2.0 * u, 34 * u, r: 0.78, g: 0.85, b: 0.95, a: 0.5 * force, e0: 0.5, mode: 1, tourne: -0.28),
      );
    }
  }

  /// La foudre : un tracé brisé, un cœur blanc, un halo bleu et des branches.
  void _eclair3D(List<Panneau> l, Offset de, Offset vers, double z, double force, int graine, double trait) {
    final r = math.Random(graine);
    void branche(Offset a, Offset b, double t0, int n, double f) {
      var p = a;
      for (var i = 1; i <= n; i++) {
        final k = i / n;
        final q = i == n
            ? b
            : Offset.lerp(a, b, k)! +
                  Offset((r.nextDouble() - 0.5), (r.nextDouble() - 0.5) * 0.4) * ((b - a).distance * 0.16);
        final dx = q.dx - p.dx, dy = p.dy - q.dy, long = math.sqrt(dx * dx + dy * dy), an = math.atan2(dy, dx);
        final x = (p.dx + q.dx) / 2, y = _h - (p.dy + q.dy) / 2;
        l
          ..add(Panneau(x, y, z, long * 1.5 + t0 * 5, t0 * 11, r: 0.45, g: 0.60, b: 1, a: 0.6 * f, mode: 1, tourne: an))
          ..add(Panneau(x, y, z + 1, long * 1.55, t0 * 2.6, r: 1, g: 1, b: 1, a: f, e0: 1, mode: 1, tourne: an))
          ..add(Panneau(x, y, z + 1, long * 1.55, t0 * 2.6, r: 1, g: 1, b: 1, a: f, e0: 1, mode: 1, tourne: an));
        if (n > 6 && i > 1 && i < n && r.nextDouble() < 0.38) {
          branche(
            q,
            q +
                Offset((r.nextBool() ? 1 : -1) * (0.12 + 0.18 * r.nextDouble()), 0.14 + 0.1 * r.nextDouble()) *
                    (b - a).distance,
            t0 * 0.5,
            4,
            f * 0.8,
          );
        }
        p = q;
      }
    }

    branche(de, vers, trait, 11, force.clamp(0.0, 1.0));
  }

  void _volcan3D(Decor3D d, vm.Vector3 oeil, List<Panneau> lueurs, List<Panneau> nuees) {
    final fureur = t < _volcanoUntil ? 1.0 : math.max(0.3, 1 - (t - _volcanoUntil) / 4);
    final c = _volcanoCrater, z = -_h * 0.9;
    final (x, y, k) = _profond(oeil, c.dx, _h - c.dy, z);
    final haut = _w * 0.21 * k * 1.5;
    d.m.dessine(
      d.volcan,
      vm.Matrix4.translation(vm.Vector3(x, y - haut * 0.97, z))
        ..scaleByVector3(vm.Vector3(_w * 0.36 * k, haut, _w * 0.36 * k)),
    );
    final f = fureur * (0.85 + 0.15 * math.sin(t * 9));
    lueurs
      ..add(
        Panneau(
          x,
          y + 10,
          z + 20,
          _w * 0.42 * k * f,
          _w * 0.34 * k * f,
          r: 1,
          g: 0.32,
          b: 0.06,
          a: 0.85 * fureur,
          mode: 1,
        ),
      )
      ..add(
        Panneau(x, y + 10, z + 24, _w * 0.10 * k * f, _w * 0.20 * k * f, r: 1, g: 0.85, b: 0.45, a: fureur, mode: 1),
      );
    for (var i = 0; i < 9; i++) {
      final a = (t * 0.11 + i / 9) % 1, r = _h * (0.07 + 0.22 * a) * k;
      _nuage3D(
        nuees,
        x + a * a * _w * 0.24 * k,
        y + _h * 0.75 * a * k,
        z - 10,
        r,
        i * 3,
        a: (1 - a) * fureur,
        noir: 0.85,
        eclair: 0.12 * (1 - a) * fureur,
      );
    }
  }
}
