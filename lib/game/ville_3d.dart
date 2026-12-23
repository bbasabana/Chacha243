part of 'chacha_game.dart';

/// Les lieux du Congo en 3D : le grand fleuve, Kinshasa survolée, le boulevard au ras du sol, l'embarquement.
/// Les moments, les places et les phrases sont ceux du jeu ; ici on ne fait que les dessiner.
extension Lieux3D on ChachaGame {
  static double _h1(num a, [num b = 0]) {
    final v = math.sin(a * 127.1 + b * 311.7 + 74.7) * 43758.5453;
    return v - v.floorToDouble();
  }

  static double _lisse01(double k) => Curves.easeInOut.transform(k.clamp(0.0, 1.0));

  /// Voit-on, à l'écran, un objet posé en x, z et large de [r] ?
  bool _vu3D(vm.Vector3 o, double x, double z, double r) {
    if (z > o.z * 0.85) return false;
    final k = o.z / (o.z - z), e = o.x + (x - o.x) * k;
    return e > -r * k - 30 && e < _w + r * k + 30;
  }

  /// La place dans la scène d'un point vu à [sx] sur l'écran, à la profondeur [z].
  double _mondeX(vm.Vector3 o, double sx, double z) => o.x + (sx - o.x) * (o.z - z) / o.z;

  void _pose3D(Decor3D d, String nom, double x, double y, double z, double taille,
      {double cap = 0, double voile = 1, vm.Vector3? teinte, gpu.Texture? affiche, double nuit = 0}) {
    d.pose(
      nom,
      vm.Matrix4.translation(vm.Vector3(x, y, z))
        ..rotateY(cap)
        ..scaleByVector3(vm.Vector3.all(taille)),
      voile: voile,
      teinte: teinte,
      affiche: affiche,
      nuit: nuit,
    );
  }

  /// Une personne : [geste] est le nom de sa pose, ou « marche » pour avancer d'un vrai pas.
  void _gens3D(Decor3D d, String nom, String geste, double x, double y, double z, double taille,
      {double cap = 0, double voile = 1, double pas = 0, double penche = 0}) {
    final (partie, image) = d.geste(nom, geste == 'marche' ? 'm${(pas * 8).floor() % 8}' : geste);
    if (partie == null) return;
    d.m.dessine(
      partie,
      vm.Matrix4.translation(vm.Vector3(x, y, z))
        ..rotateY(cap)
        ..rotateX(penche)
        ..scaleByVector3(vm.Vector3.all(taille)),
      image: image,
      voile: voile,
    );
  }

  void _ombre3D(Decor3D d, double x, double y, double z, double long, double large, [double a = 0.5]) => d.m.dessine(
    d.carre,
    vm.Matrix4.translation(vm.Vector3(x, y, z))..scaleByVector3(vm.Vector3(long, 1, large)),
    teinte: vm.Vector3.zero(),
    voile: a,
    ombre: true,
  );

  void _plat3D(Decor3D d, vm.Vector3 o, double y, double z0, double z1, Color a, Color b, double defile, double taille,
      {double genre = 0, double contraste = 0.5, double voile = 1}) {
    d.m.sol(
      d.carre,
      vm.Matrix4.translation(vm.Vector3(o.x, y, (z0 + z1) / 2))..scaleByVector3(vm.Vector3(_h * 520, 1, z1 - z0)),
      d.grain,
      _v3(a),
      _v3(b),
      genre: genre,
      defile: defile,
      taille: taille,
      contraste: contraste,
      voile: voile,
    );
  }

  /// Les quartiers de Kinshasa jusqu'à l'horizon : des rues de sable, des toits de tôle, des manguiers.
  /// [x0] : où est le mètre zéro. Au loin, les blocs sont plus grands : le téléphone respire.
  void _quartiers3D(Decor3D d, vm.Vector3 o, double x0, double g, double me, double pres, double loin, double voile,
      {bool Function(double x, double z, double r)? libre}) {
    var z = pres, rang = 0;
    while (z < loin) {
      final k = rang < 3 ? 1.0 : (rang < 6 ? 2.0 : 4.0), l = 120 * k, zc = -(z + l / 2) * me;
      final demi = _w * (o.z - zc) / o.z * 0.56 + l * me, i0 = ((o.x - demi - x0) / (l * me)).floor();
      for (var i = i0; x0 + i * l * me < o.x + demi; i++) {
        final x = x0 + i * l * me;
        if (!_vu3D(o, x, zc, l * me * 0.5) || !(libre?.call(i * l, z + l / 2, l / 2) ?? true)) continue;
        _pose3D(d, 'quartier${(_h1(i, rang) * 3).floor()}', x, g, zc, me * k,
            cap: (_h1(rang, i) * 4).floor() * math.pi / 2, voile: voile);
      }
      z += l;
      rang++;
    }
  }

  // ------------------------------------------------------------------ le fleuve

  /// Le fleuve Congo : l'eau brune qui brille, les baleinières, les pirogues, les îles et la grande forêt.
  void _fleuve3D(Decor3D d, vm.Vector3 o, double k, double day, double orage) {
    final u = _unit, h = _h, f = _riverFlow, e = _lisse01(k);
    // L'avion descend : l'eau monte vers lui.
    // Sous l'orage, il reste plus haut : les nuages noirs ne trempent pas dans l'eau.
    final y = h * (0.15 - 0.62 * _lisse01(orage)) - (1 - e) * h * 3.4, v = (k * 2.5).clamp(0.0, 1.0);
    _eau = (y, v);
    const rive = Color(0xFF2F5A2C), rive2 = Color(0xFF5E7F3E);
    _plat3D(d, o, y, -h * 200, h * 1.3, const Color(0xFF6B6A48), const Color(0xFF5F8794), f, h * 0.9,
        genre: 1, contraste: 0.8, voile: v);
    _plat3D(d, o, y + 3 * u, -h * 200, -h * 17, rive, rive2, f, h * 2.2, genre: 2, contraste: 0.9, voile: v);
    void bois(double x, double z, int n, double large, int cle) {
      for (var i = 0; i < n; i++) {
        final r = _h1(cle, i), q = _h1(i, cle + 7);
        final px = x + (i / n - 0.5) * large + r * 30 * u, pz = z - q * h * 0.6;
        if (!_vu3D(o, px, pz, 60 * u)) continue;
        _pose3D(d, const ['arbre1', 'palmier', 'arbre2', 'manguier'][(r * 4).floor()], px, y, pz, (9 + 7 * q) * u,
            cap: r * 6, voile: v);
      }
    }

    // La rive d'en face, puis des îles de forêt.
    final pas = 70 * u, z0 = -h * 17.2;
    final demi = _w * (o.z - z0) / o.z * 0.55;
    for (var i = ((o.x - demi + f) / (pas * 4)).floor(); i * pas * 4 - f < o.x + demi; i++) {
      final x = i * pas * 4 - f, r = _h1(i, 3);
      _pose3D(d, const ['arbre2', 'arbre1', 'palmier'][(r * 3).floor()], x + r * pas, y, z0 - r * h, (22 + 16 * r) * u,
          cap: r * 6, voile: v);
    }
    for (var i = ((f - h * 6) / (h * 9)).floor(); i * h * 9 - f < _w * 5; i++) {
      final r = _h1(i, 11), x = i * h * 9 - f + r * h * 3, z = -h * (5 + 4.5 * r);
      if (!_vu3D(o, x, z, h * 1.6)) continue;
      _pose3D(d, 'jacinthe', x, y, z + h * 0.3, 60 * u, voile: v);
      bois(x, z, 13, h * 2.2, i);
    }
    for (var i = ((f - h) / (h * 1.7)).floor(); i * h * 1.7 - f < _w * 2.4; i++) {
      final r = _h1(i, 23), x = i * h * 1.7 - f + r * h, z = h * (0.2 - 2.6 * _h1(i, 5));
      if (_vu3D(o, x, z, 60 * u)) _pose3D(d, 'jacinthe', x, y, z, (7 + 5 * r) * u, cap: r * 6, voile: v);
    }
    // Les bateaux : ils tanguent, certains remontent le courant, d'autres descendent.
    const flotte = [
      ('baleiniere', 1.5, 11.0, 26.0), ('pirogue', 0.75, 15.0, 12.0), ('barge', 3.4, 9.0, -14.0), //
      ('pirogue', 1.15, 15.0, -9.0), ('baleiniere', 2.5, 11.0, -22.0), ('pirogue', 2.0, 15.0, 8.0),
    ];
    final tour = _w * 4.2;
    for (final (i, (nom, loin, taille, vitesse)) in flotte.indexed) {
      final x = _w * 2.6 - ((f + tour * i / flotte.length - vitesse * u * t) % tour);
      final z = -h * loin;
      if (!_vu3D(o, x, z, 260 * u)) continue;
      final cap = (vitesse > 0 ? 0.0 : math.pi) + 0.25 * math.sin(i * 2.0), me = taille * u;
      d.pose(
        nom,
        vm.Matrix4.translation(vm.Vector3(x, y + 1.2 * u * math.sin(t * 1.3 + i), z))
          ..rotateY(cap)
          ..rotateX(0.03 * math.sin(t * 1.1 + i * 2))
          ..scaleByVector3(vm.Vector3.all(me)),
        voile: v,
      );
      if (nom == 'pirogue') {
        for (final (j, q) in const [-1.9, 0.2, 1.8].indexed) {
          final px = x + math.cos(cap) * q * me, pz = z - math.sin(cap) * q * me;
          _gens3D(d, const ['homme2', 'femme0', 'homme1'][(i + j) % 3], j == 0 ? 'd' : 'siege', px, y + (j == 0 ? 0.0 : 0.35) * me, pz, me,
              cap: cap, voile: v);
          if (j > 0) _gens3D(d, j.isOdd ? 'client_f' : 'client_h', 'siege', px, y + 0.42 * me, pz, me, cap: cap, voile: v);
        }
      }
      _ombre3D(d, x, y + 0.6 * u, z, me * (nom == 'pirogue' ? 9 : 22), me * 5, 0.28 * v);
    }
  }

  // ------------------------------------------------------------------ les véhicules

  static const _taxis = ['v_taxi0', 'v_taxi1', 'v_taxi2'], _autos = ['v_suvn', 'v_suvb', 'v_berg', 'v_bern', 'v_suvg', 'v_ford', 'v_suvr'];

  /// Les roues d'un véhicule, posées à leur place. [parcours] : le chemin fait en avant, en tours de roue (radians).
  /// À pleine vitesse, l'œil voit une roue tourner plus doucement : sinon elle semble reculer.
  void _roues3D(Decor3D d, String nom, vm.Matrix4 place, double parcours, {double cote = 0, double voile = 1}) {
    final x = d.m.modeleOuNull(nom), roues = x?.meta['roues'] as List?;
    final roue = d.m.modeleOuNull(x?.meta['moto'] == true ? 'roue_m' : 'roue_v')?.parties['corps'];
    if (roues == null || roue == null) return;
    final a = (parcours * 0.42) % (math.pi * 2);
    for (final q in roues) {
      double g(int k) => (q[k] as num).toDouble();
      if (cote != 0 && g(2) * cote < 0) continue;
      final m = place.clone()..translateByVector3(vm.Vector3(g(0), g(1), g(2)));
      if (g(2) < 0) m.rotateY(math.pi);
      m
        ..rotateZ(g(2) < 0 ? a : -a)
        ..scaleByVector3(vm.Vector3.all(g(1)));
      d.m.dessine(roue, m, voile: voile);
    }
  }

  /// Une voiture. [monde] : sa place le long de la route, quand la route défile sous elle.
  void _auto3D(Decor3D d, String nom, double x, double g, double z, double me,
      {bool retour = false, double voile = 1, double? monde, bool loin = false}) {
    final k = _camZ / (_camZ - z), e = _camX + (x - _camX) * k;
    if (z > _camZ * 0.85 || e < -8 * me * k || e > _w + 8 * me * k) return;
    _ombre3D(d, x, g + 0.5 * _unit, z, me * 5.4, me * 2.6, 0.55 * voile);
    final place = vm.Matrix4.translation(vm.Vector3(x, g, z))
      ..rotateY(retour ? math.pi : 0)
      ..scaleByVector3(vm.Vector3.all(me));
    final caisse = place.clone()
      ..translateByVector3(vm.Vector3(0, 0.012 * math.sin(t * 11 + x * 0.01), 0))
      ..rotateZ(0.004 * math.sin(t * 9 + z));
    d.pose(nom, caisse, voile: voile);
    _roues3D(d, nom, place, (monde ?? x) * (retour ? -1 : 1) / (0.32 * me), cote: loin ? (retour ? -1 : 1) : 0, voile: voile);
    // Le receveur, debout à la porte, une main au toit : il appelle les clients.
    final porte = d.m.modeleOuNull(nom)?.meta['porte'] as List?;
    if (porte != null && !retour && !loin) {
      final (p, image) = d.geste('receveur', 'porte');
      if (p != null) {
        d.m.dessine(
          p,
          caisse
            ..translateByVector3(vm.Vector3((porte[0] as num).toDouble(), (porte[1] as num).toDouble(), (porte[2] as num).toDouble()))
            ..rotateY(-math.pi / 2 + 0.15 * math.sin(t * 1.7)),
          image: image,
          voile: voile,
        );
      }
    }
  }

  double get _camX => _w * 0.46;
  double get _camZ => cameraDuJeu(_w, _h).$2.z;

  /// Le Wewa : la moto, son motard au guidon et ses clients serrés derrière lui.
  void _wewa3D(Decor3D d, double x, double g, double z, double me,
      {bool retour = false, int clients = 1, bool fans = false, double etonne = 0, double cri = 0, double penche = 0, double voile = 1, double? monde}) {
    _ombre3D(d, x, g + 0.5 * _unit, z, me * 2.4, me * 1.0, 0.5 * voile);
    final pose = vm.Matrix4.translation(vm.Vector3(x, g, z))
      ..rotateY(retour ? math.pi : 0)
      ..rotateX(-penche)
      ..scaleByVector3(vm.Vector3.all(me));
    _roues3D(d, 'moto', pose, (monde ?? x) * (retour ? -1 : 1) / (0.30 * me), voile: voile);
    final base = pose.clone()..translateByVector3(vm.Vector3(0, 0.014 * math.sin(t * 13 + x * 0.02).abs(), 0));
    d.pose('moto', base, voile: voile);
    void assis(String nom, String geste, double px, double py) {
      final (p, image) = d.geste(nom, geste);
      if (p != null) d.m.dessine(p, base.clone()..translateByVector3(vm.Vector3(px, py, 0)), image: image, voile: voile);
    }

    assis(fans ? 'motard_f' : 'motard', etonne > 0.5 ? 'bras' : 'roule', -0.16, 0.86);
    if (clients > 0) assis(clients == 2 || cri > 0 ? 'client_f' : 'client_h', cri > 0.5 ? 'crie' : 'assis', -0.50, 0.89);
    if (clients > 2) assis('client_h', fans ? 'crie' : 'assis', -0.80, 0.91);
  }

  // ------------------------------------------------------------------ Kinshasa survolée

  /// L'arrivée sur Kinshasa : le stade, le boulevard Lumumba, la passerelle, le saut-de-mouton, puis N'djili.
  void _survol3D(Decor3D d, vm.Vector3 o, double k, double day) {
    final u = _unit, me = _metre, v = math.min((k / 0.05).clamp(0.0, 1.0), ((1.06 - k) / 0.10).clamp(0.0, 1.0));
    final q = k.clamp(0.0, 1.0), alt = 165 - 88 * _lisse01(q), g = o.y - alt * me;
    // Le boulevard se rapproche de l'avion à mesure qu'il descend.
    final zb = (alt * 3.47 - o.z / me) * 1.30, cam = 2450 * q, x0 = o.x - cam * me;
    double px(double m) => x0 + m * me;
    double pz(double m) => -(zb + m) * me;
    final soir = 1 - day;
    _plat3D(d, o, g - 0.4 * u, -_h * 200, _h * 1.5, const Color(0xFFB49C76), const Color(0xFF7F9A5C), cam * me, 300 * u,
        contraste: 0.8, voile: v);
    final martyrs = year >= KinshasaDescent.martyrsFrom, neuf = year >= KinshasaDescent.terminalFrom;
    const xs = 430.0, zs = 190.0, xa = 760.0, xe = 1120.0, xn = 2420.0, zn = 215.0;
    final arene = year >= 2023.78;
    bool libre(double x, double z, double r) {
      if ((x - xs).abs() < 150 + r * 0.7 && z - r < zs + 128) return false;
      if (arene && (x - xa).abs() < 95 + r * 0.7 && z - r < zs + 80) return false;
      if ((x - xe).abs() < 34 + r * 0.6 && z - r < 130) return false;
      return x < xn - 190 - r * 0.6;
    }

    _quartiers3D(d, o, px(0), g, me, zb + 30, zb + 2300, v, libre: (x, z, r) => libre(x, z - zb, r));
    _quartiers3D(d, o, px(0), g, me, zb - 30 - 120, zb - 31, v, libre: (x, z, r) => x < xn - 200);
    // Les alentours du stade et de l'aéroport : terre battue, herbe, béton.
    void aire(double a, double b, double z1, double z2, Color c, Color c2) => d.m.sol(
      d.carre,
      vm.Matrix4.translation(vm.Vector3(px((a + b) / 2), g, pz((z1 + z2) / 2)))
        ..scaleByVector3(vm.Vector3((b - a) * me, 1, (z2 - z1) * me)),
      d.grain,
      _v3(c),
      _v3(c2),
      defile: cam * me,
      taille: 90 * u,
      contraste: 0.4,
      voile: v,
    );
    aire(xs - 175, arene ? xa + 110 : xs + 175, 27, 330, const Color(0xFFAFA28B), const Color(0xFF9C9078));
    aire(xn - 210, xn + 900, 27, 1400, const Color(0xFF8AA062), const Color(0xFFA6A269));
    aire(xn - 120, xn + 420, 90, 420, const Color(0xFFB4B4AE), const Color(0xFFA5A49D));
    for (var i = (cam / 120).floor() - 9; i < cam / 120 + 10; i++) {
      if (_vu3D(o, px(i * 120.0), pz(0), 70 * me)) {
        _pose3D(d, 'boulevard', px(i * 120.0), g + 0.6 * u, pz(0), me, cap: math.pi / 2, voile: v);
      }
    }
    void lieu(String nom, double x, double z, double r, {double taille = 1, double cap = 0, vm.Vector3? teinte}) {
      if (_vu3D(o, px(x), pz(z), r * me)) _pose3D(d, nom, px(x), g, pz(z), me * taille, cap: cap, voile: v, teinte: teinte, nuit: soir);
    }

    lieu('stade', xs, zs, 155, taille: martyrs ? 1 : 0.72, teinte: martyrs ? null : vm.Vector3(0.80, 0.78, 0.74));
    if (arene) {
      lieu('arena', xa, zs, 95);
      _grue3D(d, px(xa - 74), g, pz(zs - 20), me, v);
    }
    if (year >= 1974) lieu('echangeur', xe, 78, 40);
    if (year >= KinshasaDescent.footbridgeFrom) lieu('passerelle', 1480, 0, 45);
    if (year >= KinshasaDescent.flyoverFrom) lieu('saut', 1900, 0, 180, cap: math.pi / 2);
    if (neuf) {
      lieu('ndjili', xn, zn, 60);
    } else {
      lieu('aerogare', xn, zn, 90);
      lieu('tour', xn + 110, zn, 12);
    }
    for (var i = 0; i < 6; i++) {
      final a = Avion3D.pret(aircraftById(airlineAt(year).flagship), _airline.livery, 384), x = xn - 90 + i * 62.0, z = zn - 92;
      if (a == null || !_vu3D(o, px(x), pz(z), 40 * me)) continue;
      _ombre3D(d, px(x), g + 0.8 * u, pz(z), 40 * me, 36 * me, 0.45 * v);
      a.dessine(d.m, placeAvion(px(x), g - a.sol * 0.36 * me, pz(z), 36 * me, cap: -math.pi / 2 + 0.2), train: 1, voile: v);
    }
    // Le marché de Kingasani : les parasols et le monde, des deux côtés du boulevard.
    for (var i = 0; i < 56; i++) {
      final x = 1240 + i * 10.0, r = _h1(i, 1), z = (i.isEven ? 1 : -1) * (20.5 + 5 * r);
      if (!_vu3D(o, px(x), pz(z), 6 * me)) continue;
      _pose3D(d, 'parasol${i % 3}', px(x), g, pz(z), me * 1.5, voile: v);
      _gens3D(d, _foule[i % _foule.length], 'marche', px(x + 4 + 3 * math.sin(t * 0.3 + i)), g, pz(z + 2), me * 1.5,
          pas: t * 1.1 + r, cap: math.cos(t * 0.3 + i) > 0 ? 0 : math.pi, voile: v);
    }
    for (var i = 0; i < 40; i++) {
      final x = i * 64.0;
      if (_vu3D(o, px(x), pz(0), 10 * me)) _pose3D(d, 'lampadaire', px(x), g, pz(0), me * 1.1, voile: v);
    }
    // Les taxis et les taxis-bus : jaunes depuis la fin des années 2000 ; ils montent sur le saut-de-mouton.
    final jaune = year >= KinshasaDescent.yellowFrom, saut = year >= KinshasaDescent.flyoverFrom;
    const files = [5.0, 8.6, 12.4, 15.8];
    for (var i = 0; i < 72; i++) {
      final sens = i.isEven ? 1.0 : -1.0, voie = files[(i ~/ 2) % 4], r = _h1(i, 9);
      final x = cam - 620 + (i * 1240 / 72 + r * 9 + sens * t * (11 + 4 * r) - cam) % 1240, z = -sens * voie;
      if (!_vu3D(o, px(x), pz(z), 6 * me)) continue;
      var monte = 0.0;
      if (saut && voie < 9 && (x - 1900).abs() < 170) {
        final e = ((170 - (x - 1900).abs()) / 115).clamp(0.0, 1.0);
        monte = 6.8 * e * e * (3 - 2 * e);
      }
      final nom = r < 0.42
          ? (jaune ? const ['v_hiace', 'v_b207'][i ~/ 2 % 2] : 'v_b207')
          : r < 0.80
          ? (jaune ? _taxis[i % 3] : _autos[i % 7])
          : _autos[i % 7];
      _auto3D(d, nom, px(x), g + (0.12 + monte) * me, pz(z), me * 1.25, retour: sens < 0, voile: v, monde: x * me, loin: true);
    }
  }

  void _grue3D(Decor3D d, double x, double g, double z, double me, double v) {
    final n = d.m.modeleOuNull('grue');
    if (n == null) return;
    d.m.dessine(n['mat'], vm.Matrix4.translation(vm.Vector3(x, g, z))..scaleByVector3(vm.Vector3.all(me)), voile: v);
    d.m.dessine(
      n['fleche'],
      vm.Matrix4.translation(vm.Vector3(x, g + 61 * me, z))
        ..rotateY(0.6 + 0.7 * math.sin(t * 0.12))
        ..scaleByVector3(vm.Vector3.all(me)),
      voile: v,
    );
  }

  static const _foule = ['femme0', 'homme1', 'femme1', 'cadre_', 'garcon', 'homme0', 'femme2', 'vieux', 'fille', 'homme2'];

  // ------------------------------------------------------------------ le boulevard, au ras de la chaussée

  void _boulevard3D(Decor3D d, vm.Vector3 o, double day) {
    final sc = _scene, at = _bT, st = at - sc.street, h = _h, u = _unit, plan = Boulevard.plans[sc.layout];
    final fans = sc.layout == Boulevard.mondial;
    final vient = _lisse01((at - sc.aerial - 0.2) / (sc.street - sc.aerial + 0.6));
    final part = Curves.easeIn.transform(((at - sc.lift - 0.3) / 4.4).clamp(0.0, 1.0));
    final v = math.min(((at - sc.aerial) / 1.0).clamp(0.0, 1.0), ((1 - part) / 0.3).clamp(0.0, 1.0));
    if (v <= 0) return;
    // La chaussée monte vers l'avion qui descend, puis elle s'éloigne quand il repart.
    final bas = h * (1 - Boulevard.planeLane);
    final g = bas - h * 2.9 * (1 - vient) - h * 2.6 * part;
    final dist = st >= 0 ? _bDist : st * Boulevard.speed * u * 1.6;
    final me = 26 * u, recule = math.max(0.0, (o.y - g) * 3.47 - o.z) * 1.12;
    double fz(double m) => m * me - recule;
    // La séparation passe derrière l'avion ; il roule sur la voie du milieu.
    const sep = -11.6;
    final lead = dist - Boulevard.speed * u * st;
    double sx(double ecran, double z) => _mondeX(o, ecran, z);
    double fixe(double moment, double z, [double? ecran]) => sx(ecran ?? planeX, z) + Boulevard.speed * u * moment - dist;

    _plat3D(d, o, g - 0.6 * u, -h * 200, h * 1.4, const Color(0xFFBFAE8E), const Color(0xFFA7977A), dist, 200 * u,
        contraste: 0.6, voile: v);
    // Les quartiers derrière les immeubles, et le repère au loin.
    final mq = 10 * u;
    _quartiers3D(d, o, -dist, g, mq, (-fz(-46)) / mq + (fans ? 260 : 60), 1500 + recule / mq, v);
    final zl = fz(-40) - h * 4.4, kl = (o.z - zl) / o.z;
    if (fans) {
      final x = sx(_w * 0.86 - dist * 0.03, zl);
      _pose3D(d, 'stade', x, g, zl, 7.2 * u, cap: 0.2, voile: v);
      final xa = sx(_w * 0.30 - dist * 0.03, zl);
      _pose3D(d, 'arena', xa, g, zl, 7.2 * u, voile: v);
      _grue3D(d, xa - 74 * 7.2 * u, g, zl + 20 * u, 7.2 * u, v);
    } else if (year >= 1974) {
      _pose3D(d, 'echangeur', sx(_w * 0.98 - dist * 0.085, zl), g, zl, h * 0.47 * kl / 214, voile: v);
    }

    // Les immeubles du boulevard, bas dans les années 60, plus hauts ensuite.
    const hauts = ['b_loggias', 'b_brise', 'b_bout1', 'b_loggias2', 'b_verre', 'b_bout2', 'b_brise2', 'b_bout3', 'b_ivoire', 'b_bout1', 'b_bleue', 'b_chantier'];
    const petits = ['b_bout1', 'b_brise2', 'b_bout2', 'b_bout3', 'b_loggias2', 'b_bout1'];
    final zi = fz(-46), pasI = 500 * u, demi = _w * (o.z - zi) / o.z * 0.55 + pasI;
    if (!fans) {
      for (var i = ((o.x - demi + dist) / pasI).floor(); i * pasI - dist < o.x + demi; i++) {
        final r = _h1(i, 17), noms = year < 1970 ? petits : hauts;
        final nom = noms[(i * 5 + (r * 3).floor()) % noms.length];
        // À Kinshasa, les immeubles ne sont pas des gratte-ciel : les plus hauts gardent une taille raisonnable.
        _pose3D(d, nom, i * pasI - dist + r * 90 * u, g, zi - r * 160 * u, (const {'b_bleue': 8.4, 'b_ivoire': 7.6}[nom] ?? 12.5) * u, voile: v);
      }
    }
    for (var i = ((o.x - _w * 2 + dist) / (120 * me)).floor(); i * 120 * me - dist < o.x + _w * 3; i++) {
      _pose3D(d, 'boulevard', i * 120 * me - dist, g, fz(sep), me, cap: math.pi / 2, voile: v);
    }
    // Le trottoir d'en face : manguiers, parasols, vendeuses, passants ; les supporters en 2026.
    final zt = fz(sep - 22.5), pasT = 210 * u, demiT = _w * (o.z - zt) / o.z * 0.55 + pasT;
    for (var i = ((o.x - demiT + dist) / pasT).floor(); i * pasT - dist < o.x + demiT; i++) {
      final x = i * pasT - dist, r = _h1(i, 31);
      if (r < 0.42) _pose3D(d, r < 0.2 ? 'palmier' : 'manguier', x + 40 * u, g, zt - 60 * u, 17 * u, cap: r * 9, voile: v);
      if (r > 0.34) {
        _pose3D(d, 'parasol${i % 3}', x + 40 * u, g, zt, me * 0.95, voile: v);
        _gens3D(d, _foule[i * 2 % 3 == 1 ? 1 : i.abs() % 2 * 2], 'd', x + 58 * u, g, zt + 14 * u, me, cap: -math.pi / 2, voile: v);
      }
      for (var j = 0; j < 3; j++) {
        final q = _h1(i, 40 + j), droite = q > 0.5, marche = (t * 26 * u * (droite ? 1 : -1) + q * pasT) % (pasT * 1.0);
        final nom = fans ? const ['homme1', 'femme2', 'homme0'][j] : _foule[(i * 3 + j) % _foule.length];
        _gens3D(d, nom, 'marche', x + marche, g, zt + (30 + 22 * j) * u, me, cap: droite ? 0 : math.pi, pas: t * 1.05 + q, voile: v);
        if (fans && j < 2) _fanion3D(d, x + marche, g + 1.95 * me, zt + (30 + 22 * j) * u, me * 0.9, i + j, v);
      }
    }
    // Les écrans du boulevard : les marques, ou les matchs des Léopards.
    final zp = fz(sep - 26.5), pasP = 760 * u, demiP = _w * (o.z - zp) / o.z * 0.55 + pasP;
    for (var i = ((o.x - demiP + dist) / pasP).floor(); i * pasP - dist < o.x + demiP; i++) {
      _ecran3D(d, i * pasP - dist + 280 * u, g, zp, i.abs(), fans, v);
    }
    final zs = fz(sep);
    for (var i = ((o.x - _w * 2 + dist) / (620 * u)).floor(); i * 620 * u - dist < o.x + _w * 2; i++) {
      final x = i * 620 * u - dist;
      for (final c in const [0.0, math.pi]) {
        _pose3D(d, 'lampadaire', x, g, zs, me * 0.85, cap: c, voile: v);
      }
    }
    if (st < -1.2) return;

    // En face, la circulation vient vers nous.
    final kinds = const [
      [0, 1, 2, 3, 0, 2, 1, 3],
      [2, 0, 3, 2, 1, 0, 2, 3],
      [3, 2, 0, 1, 2, 3, 0, 2],
      [2, 1, 2, 2, 0, 2, 1, 2],
    ][sc.layout];
    for (var i = 0; i < kinds.length; i++) {
      final z = fz(sep - (i.isOdd ? 13.0 : 6.6)), span = _w * 4.4, vit = (Boulevard.speed * 1.35 + 60 * _h1(i, 51)) * u;
      final x = _w * 2.6 - ((dist + st * vit * 0.5 + _h1(i, 52) * span + i * span / kinds.length) % span);
      switch (kinds[i]) {
        case 0:
          _auto3D(d, _taxis[i % 3], x, g, z, me, retour: true, voile: v, monde: dist + x);
        case 1:
          _auto3D(d, (year < 1994 ? const ['v_b207', 'v_b207j', 'v_b207'] : const ['v_hiace', 'v_b207', 'v_b207j'])[i % 3], x, g, z, me, retour: true, voile: v, monde: dist + x);
        case 2:
          _wewa3D(d, x, g, z, me, retour: true, clients: 1 + i % 3, fans: fans, voile: v, monde: dist + x);
        default:
          _auto3D(d, _autos[i % 7], x, g, z, me, retour: true, voile: v, monde: dist + x);
      }
    }

    final zf = fz(sep + 5.6);
    // Le rond-point : le robot roulage lève un bras puis l'autre ; les voitures attendent et le contournent.
    if (plan.robotAt case final quand?) {
      final x = fixe(quand, zs);
      if (_vu3D(o, x, zs, 500 * u)) {
        _pose3D(d, 'ilot', x, g, zs, me, voile: v);
        final corps = vm.Matrix4.translation(vm.Vector3(x, g + 1.17 * me, zs))
          ..rotateY(0.55 * math.sin(t * 0.7))
          ..scaleByVector3(vm.Vector3.all(me * 1.12));
        d.pose('robot', corps, voile: v);
        for (final (i, e) in ((d.m.modeleOuNull('robot')?.meta['epaules'] as List?) ?? const []).indexed) {
          final leve = _lisse01(0.5 + 1.6 * math.sin(t * 0.7) * (i == 0 ? 1 : -1));
          d.pose(
            'robot_bras',
            corps.clone()
              ..translateByVector3(vm.Vector3((e[0] as num).toDouble(), (e[1] as num).toDouble(), (e[2] as num).toDouble()))
              ..rotateX(-0.12 - 1.38 * leve),
            voile: v,
          );
        }
        _auto3D(d, 'v_suvb', x + 260 * u, g, fz(sep - 6.6), me, retour: true, voile: v, monde: dist + x + 260 * u);
        _auto3D(d, 'v_taxi1', x - 250 * u, g, zf, me, voile: v, monde: dist + x - 250 * u);
        _auto3D(d, 'v_suvn', x - 410 * u, g, zf, me, voile: v, monde: dist + x - 410 * u);
        _auto3D(d, 'v_berb', x - 130 * u + (t * 30 * u) % (330 * u), g, zf, me, voile: v, monde: dist + x - 130 * u + (t * 30 * u) % (330 * u));
      }
      // Un Wewa attend son tour, au bord.
      _wewa3D(d, fixe(quand, fz(6.0)) - 320 * u, g, fz(6.0), me, clients: 2, voile: v, monde: dist + fixe(quand, fz(6.0)) - 320 * u);
    }
    // Le trou dans la voie de l'avion : la boue, l'eau, la branche et le vieux pneu.
    final trou = planeX + Boulevard.holeAt * u - dist;
    if (!fans && _vu3D(o, trou, 0, 160 * u)) {
      final img = d.peinture('trou', 240, 90, _trou);
      if (img != null) {
        d.m.dessine(
          d.carre,
          vm.Matrix4.translation(vm.Vector3(trou, g + 3.4 * u, 0))..scaleByVector3(vm.Vector3(240 * u, 1, 150 * u)),
          image: img,
          voile: 0.99 * v,
        );
        // La branche plantée dans le trou, comme on fait chez nous pour prévenir.
        _pose3D(d, 'arbre2', trou + 62 * u, g, -30 * u, 4.6 * u, cap: 0.6, voile: v);
      }
    }

    // La voie du fond : le 207 et son receveur, la jeep, le pick-up, les supporters.
    double file(double ecran, double z) => sx(ecran, z);
    switch (sc.layout) {
      case 1:
        _auto3D(d, 'v_b207', file(_w * 0.92 - 50 * u * st - lead, zf), g, zf, me, voile: v, monde: dist + file(_w * 0.92 - 50 * u * st - lead, zf));
      case 2:
        _auto3D(d, 'v_ford', file(_w * 1.1 - 44 * u * st - lead, zf), g, zf, me, voile: v, monde: dist + file(_w * 1.1 - 44 * u * st - lead, zf));
      case Boulevard.mondial:
        final x = file(_w * 0.95 - 40 * u * st - lead, zf);
        _auto3D(d, 'v_b207', x, g, zf, me, voile: v, monde: dist + x);
        _fanion3D(d, x - me, g + 2.9 * me, zf, me, 1, v);
        _wewa3D(d, file(_w * 1.6 - 52 * u * (st - 12) - lead, zf), g, zf, me, clients: 3, fans: true, voile: v, monde: dist + file(_w * 1.6 - 52 * u * (st - 12) - lead, zf));
        _wewa3D(d, file(_w * 1.6 - 48 * u * (st - 30) - lead, zf), g, zf, me, clients: 2, fans: true, voile: v, monde: dist + file(_w * 1.6 - 48 * u * (st - 30) - lead, zf));
      default:
        _auto3D(d, 'v_suvn', file(_w * 1.02 - 36 * u * st - lead, zf), g, zf, me, voile: v, monde: dist + file(_w * 1.02 - 36 * u * st - lead, zf));
    }

    // La voie de devant : le Wewa roule à côté de l'avion, s'en approche, puis son chauffeur le voit.
    final za = fz(6.0), wx = file(Boulevard.wewaX(_w, u, st, lead, sc.layout), za);
    final drift = plan.drift ? math.sin(((st - 12) / 12).clamp(0.0, 1.0) * math.pi) : 0.0;
    final vu = _lisse01((st - plan.amazedAt) / 0.6) * (1 - _lisse01((st - plan.amazedAt - plan.amazedFor) / 0.8));
    final serre = math.sin(((st - 7) / 6).clamp(0.0, 1.0) * math.pi) * 1.1 * me;
    final penche = 0.10 * drift + 0.06 * math.sin(st * 3) * vu;
    void wewa(double dx, double dz, int n, {double etonne = 0, double cri = 0}) =>
        _wewa3D(d, wx + dx * u, g, za - dz * me, me, clients: n, fans: fans, etonne: etonne, cri: cri, penche: dx == 0 ? penche : 0, voile: v, monde: dist + wx + dx * u);
    void devant(String nom, double ecran, [double recul = 0]) => _auto3D(d, nom, file(ecran - lead, za), g, za - recul, me, voile: v, monde: dist + file(ecran - lead, za));
    switch (sc.layout) {
      case 1:
        wewa(0, 1.5 * drift, 2, etonne: vu, cri: _lisse01((st - 12.8) / 0.5) * (1 - _lisse01((st - 18.3) / 0.6)));
        devant('v_taxi0', _w * 1.3 - 52 * u * (st - 20));
      case 2:
        devant('v_berg', _w * 0.9 - 40 * u * st);
        wewa(130, 0, 3);
        wewa(0, 1.5 * drift, 2, etonne: vu);
        devant('v_b207', -_w * 0.2 + 100 * u * (st - 3), serre);
        devant('v_taxi2', _w * 1.5 - 62 * u * (st - 38));
      case Boulevard.mondial:
        wewa(150, 0, 3);
        wewa(0, 0, 2, etonne: vu);
        final bus = math.min(-_w * 0.35 + 110 * u * (st - 20), _w * 0.7) - math.max(0.0, st - 41) * 130 * u;
        devant('v_b207', bus);
        _fanion3D(d, file(bus - lead, za), g + 2.9 * me, za, me, 4, v);
        final close = _lisse01((st - 44) / 2.5) * (1 - _lisse01((st - 52) / 2));
        final cx = math.max(_w * 1.15 - 80 * u * (st - 40), _w * 0.56) + math.max(0.0, st - 53) * 120 * u;
        _wewa3D(d, file(cx - lead, za), g, za - 2.4 * me * close, me, clients: 3, fans: true, etonne: close, penche: 0.12 * close, voile: v, monde: dist + file(cx - lead, za));
      default:
        wewa(0, 1.5 * drift, 1, etonne: vu);
        devant('v_taxi1', _w * 0.84 - 45 * u * st);
        devant('v_b207', _w * 1.14 - 84 * u * (st - 5), serre);
        devant('v_taxi0', _w * 1.5 - 62 * u * (st - 38));
    }
    // Les roulages, debout au bord du trottoir : un bras tendu, l'autre fait passer ; puis les mains sur la tête.
    final zr = fz(7.4);
    for (final (i, quand) in plan.roulages.indexed) {
      final x = fixe(quand, zr, _w * 0.5);
      if (!_vu3D(o, x, zr, 60 * u)) continue;
      final crie = i == 0 && plan.shout != null && st > plan.shout!.$1 && st < plan.shout!.$2;
      _ombre3D(d, x, g + 0.6 * u, zr, me * 1.3, me * 1.1, 0.5 * v);
      _gens3D(d, (year >= 2024 ? const ['agent_kin', 'roulage'] : const ['roulage', 'roulage2'])[i % 2], crie ? 'tete' : ((t * 1.6 + i) % 2 < 1 ? 'passe' : 'passe2'), x, g, zr, me * 1.05, cap: crie ? 2.6 : -1.2, voile: v);
    }
    // L'ombre de l'avion sur sa voie.
    final haut = ((_h - planeY - g) / (h * 0.4)).clamp(0.0, 1.0);
    _ombre3D(d, planeX, g + 0.9 * u, 0, planeLength * (1.05 - 0.3 * haut), planeLength * 0.34, (0.62 - 0.36 * haut) * v);
  }

  /// Le trou vu d'au-dessus : le bord cassé, la terre, puis l'eau qui dort au fond.
  static void _trou(Canvas c) {
    void tache(double k, Color couleur) {
      final p = Path();
      for (var i = 0; i < 26; i++) {
        final a = i / 26 * math.pi * 2, r = k * (0.80 + 0.24 * _h1(i, 61));
        final q = Offset(120 + math.cos(a) * 106 * r, 45 + math.sin(a) * 39 * r);
        i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
      }
      c.drawPath(p..close(), Paint()..color = couleur);
    }

    tache(1.0, const Color(0xFF8A6A48));
    tache(0.86, const Color(0xFF5B4027));
    tache(0.72, const Color(0xFF2E2016));
    tache(0.56, const Color(0xFF6F7F78));
    tache(0.34, const Color(0xFFA9C3CF));
  }

  /// Un petit drapeau du Congo agité à bout de bras.
  void _fanion3D(Decor3D d, double x, double y, double z, double me, int i, double v) {
    final img = d.peinture('drapeau-current2006', 120, 80, (c) {
      FlagPainter.paintFlag(c, const Rect.fromLTWH(0, 0, 120, 80), FlagStyle.current2006);
    });
    if (img == null) return;
    d.m.dessine(
      d.ecran,
      vm.Matrix4.translation(vm.Vector3(x, y, z))
        ..rotateZ(0.35 * math.sin(t * 5 + i * 1.7))
        ..scaleByVector3(vm.Vector3(0.95 * me, 0.62 * me, 1)),
      image: img,
      voile: v,
    );
  }

  void _ecran3D(Decor3D d, double x, double g, double z, int i, bool match, double v) {
    final u = _unit, l = match ? 330.0 : 300.0, ht = match ? 186.0 : 118.0;
    gpu.Texture? img;
    if (match) {
      final n = (t / 4.8).floor() + i * 2, s = Boulevard.mondialSlides[n % Boulevard.mondialSlides.length];
      img = d.peinture('match-${s.$1}-${Boulevard.photos[s.$1] != null}', 180, 101, (c) => Boulevard.affiche(c, const Rect.fromLTWH(0, 0, 180, 101), s));
    } else {
      final ad = Ads.annonce(i, year, t);
      if (ad == null) return;
      img = d.peinture('pub-${identityHashCode(ad)}-${ad.logo != null}', 168, 66, (c) => Ads.face(c, const Rect.fromLTWH(0, 0, 168, 66), ad));
    }
    void plaque(double dx, double y, double w, double h, double dz, vm.Vector3 c, [gpu.Texture? im]) => d.m.dessine(
      d.ecran,
      vm.Matrix4.translation(vm.Vector3(x + dx * u, g + y * u, z + dz * u))..scaleByVector3(vm.Vector3(w * u, h * u, 1)),
      teinte: im == null ? c : null,
      image: im,
      voile: v,
    );
    plaque(-l * 0.3, 0, 7, 76, -3, vm.Vector3(0.12, 0.13, 0.16));
    plaque(l * 0.3, 0, 7, 76, -3, vm.Vector3(0.12, 0.13, 0.16));
    plaque(0, 70, l + 8, ht + 8, -2, vm.Vector3(0.05, 0.06, 0.08));
    if (img != null) plaque(0, 74, l, ht, 0, vm.Vector3.zero(), img);
  }

  // ------------------------------------------------------------------ l'embarquement

  bool get _embarque3D => _boardK >= 0 && _boardK < 1 && (phase == FlightPhase.ready || phase == FlightPhase.ground);

  /// L'enregistrement se fait à l'aérogare, loin des avions : le comptoir, l'hôtesse, la file et ses billets.
  void _enregistrement3D(Decor3D d, double x, double sol, double z, double me, double voile, bool vu) {
    if (!vu) return;
    final titre = d.peinture('enregistrement', 130, 50, (c) {
      c.drawRect(const Rect.fromLTWH(0, 0, 130, 50), Paint()..color = const Color(0xFF0B1420));
      c.drawRect(const Rect.fromLTWH(0, 0, 130, 16), Paint()..color = const Color(0xFFF7D618));
      TextPainter(
        text: const TextSpan(text: 'ENREGISTREMENT', style: TextStyle(color: Color(0xFF0B1F3A), fontSize: 11.5, fontWeight: FontWeight.w900)),
        textDirection: TextDirection.ltr,
      )
        ..layout()
        ..paint(c, const Offset(11, 1));
      for (var i = 0; i < 4; i++) {
        c.drawRect(Rect.fromLTWH(8, 21.0 + i * 7, 70.0 + 9 * (i % 3), 3), Paint()..color = const Color(0xFFF7D618));
        c.drawRect(Rect.fromLTWH(104, 21.0 + i * 7, 16, 3), Paint()..color = const Color(0xFF6BE08A));
      }
    });
    if (titre != null) {
      d.m.dessine(
        d.ecran,
        vm.Matrix4.translation(vm.Vector3(x + 5 * me, sol + 3.0 * me, z - 1.6 * me))..scaleByVector3(vm.Vector3(9 * me, 3.4 * me, 1)),
        image: titre,
        voile: voile,
      );
    }
    for (var c = 0; c < 3; c++) {
      final xc = x + c * 5.0 * me;
      _pose3D(d, 'comptoir', xc, sol, z, me, voile: voile);
      _gens3D(d, 'hotesse', 'd', xc, sol, z - 1.0 * me, me, cap: -math.pi / 2, voile: voile);
      for (var i = 0; i < 3; i++) {
        final n = c * 3 + i;
        _gens3D(d, _foule[n % _foule.length], 'd', xc + (n.isEven ? 0.2 : -0.2) * me, sol, z + (1.4 + 1.3 * i) * me, me, cap: math.pi / 2, voile: voile);
        _pose3D(d, 'valise${n % 3}', xc + 0.6 * me, sol, z + (1.5 + 1.3 * i) * me, me * 0.85, cap: math.pi / 2, voile: voile);
      }
    }
  }

  /// Le bus de piste dépose les passagers ; billet en main, ils montent le long escalier un par un et entrent dans
  /// l'avion. Les bagages passent du chariot au tapis, puis à la soute.
  void _embarquement3D(Decor3D d, vm.Vector3 o, double sol) {
    // La fin : la passerelle et le bus s'en vont vraiment, ils ne disparaissent pas.
    final apres = _embarque3D ? 0.0 : t - _boardFin;
    if (_embarque3D) {
      _boardFin = t;
      _boardX = worldX;
      _boardOut = phase == FlightPhase.ground && _stopPurpose == 2;
      _boardDernier = _boardK;
    } else if (apres > 4.5 || _boardDernier < 0.5 || (phase != FlightPhase.ready && phase != FlightPhase.ground && phase != FlightPhase.rolling)) {
      return;
    }
    final length = planeLength, hc = type.bodyHeight * length / 100, rf = hc / 2, me = hc * 0.27, dx = worldX - _boardX;
    final py = _h - planeY, px = planeX + length * 0.354, haut = py - rf * 0.28 - sol, ze = rf * 0.96;
    final leaving = _boardOut, bk = _embarque3D ? _boardK : 1.0;
    // La porte, sur la courbe du fuselage.
    if (_embarque3D) {
      d.pose('porte_av', vm.Matrix4.translation(vm.Vector3(px, py, 0))..scaleByVector3(vm.Vector3.all(rf)));
    }
    final recule = _lisse01(apres / 3.5), larg = 0.95 * me / 0.30, z = ze + 0.17 * larg;
    final xm = px - dx + recule * length * 1.6, zm = z + recule * length * 0.10;
    const course = 1.95;
    d.pose('marches', vm.Matrix4.translation(vm.Vector3(xm, sol, zm))..scaleByVector3(vm.Vector3(haut, haut, larg)));
    _ombre3D(d, xm + haut * course / 2, sol + 0.5 * _unit, zm, haut * course * 1.2, larg * 0.6, 0.45);

    // La soute arrière : le tapis, les valises qui montent, le chariot et son tracteur.
    final soute = py - rf * 0.55 - sol, xs = planeX - length * 0.17, xt = xs + soute * 1.7;
    final arrive = (leaving ? 0.0 : 1 - Curves.easeOutCubic.transform((bk / 0.14).clamp(0.0, 1.0))) + recule;
    if (_embarque3D) {
      d.pose('tapis', vm.Matrix4.translation(vm.Vector3(xt, sol, z))..scaleByVector3(vm.Vector3(-(xt - xs), soute, me * 5.5)));
      for (var i = 0; i < 4; i++) {
        final k = ((t * 0.16 + i / 4) % 1), p = leaving ? 1 - k : k;
        _pose3D(d, 'valise${i % 3}', xt + (xs - xt) * p, sol + soute * (0.13 + 0.87 * p), z, me * 0.95, cap: math.pi / 2);
      }
      if (arrive < 0.05) _gens3D(d, 'agent', (t % 3) < 1.5 ? 'signe' : 'd', xt + 0.9 * me, sol, z + 0.6 * me, me, cap: 2.4);
    }
    final xb = xt - 0.6 * me - 11.4 * 0.8 * me - arrive * _w * 0.9 - dx;
    _pose3D(d, 'bagages', xb, sol, z + 1.9 * me, me * 0.8, cap: math.pi);
    _ombre3D(d, xb + 4 * me, sol + 0.5 * _unit, z + 1.9 * me, 11 * me, 1.8 * me, 0.45);

    // Le bus : il vient de l'aérogare, s'arrête porte ouverte, puis fait demi-tour et y retourne.
    final people = math.min(8, math.max(4, _boardCount)), gap = 1.55 * me, pied = px + haut * course;
    final sortie = pied + (people * 1.0 + 2.2) * gap, zb = z - 3.0 * me, ech = me * 0.95;
    final vient = leaving ? 0.0 : 1 - Curves.easeOutCubic.transform((bk / 0.16).clamp(0.0, 1.0));
    final repart = leaving ? _lisse01(apres / 4) : ((bk - 0.78) / 0.22).clamp(0.0, 1.0) * 0.55 + apres / 4.5 * 0.45;
    // À l'escale où l'on descend, le bus ne vient pas : chacun marche jusqu'à l'aérogare.
    if (repart < 1 && !leaving) {
      final a = math.pi * _lisse01(repart / 0.45), rayon = 7.5 * me, file = math.max(0.0, repart - 0.45) / 0.55;
      final x = sortie + vient * _w * 1.3 - rayon * math.sin(a) * 0.6 + file * file * _w * 1.2 - dx, zx = zb - rayon * (1 - math.cos(a)) / 2;
      final place = vm.Matrix4.translation(vm.Vector3(x, sol, zx))
        ..rotateY(math.pi - a)
        ..scaleByVector3(vm.Vector3(ech, ech, -ech));
      d.pose('bus_piste', place);
      _roues3D(d, 'bus_piste', place, x * (a > math.pi / 2 ? 1 : -1) / (0.46 * ech));
      _ombre3D(d, x, sol + 0.5 * _unit, zx, 12.5 * ech, 3.4 * ech, 0.5);
    }
    if (!_embarque3D) return;

    // Le cordon, et l'agent qui regarde les billets au pied de l'escalier.
    for (var x = pied + 1.4 * me; x <= pied + 5 * gap; x += 2.0 * me) {
      _pose3D(d, 'potelet', x, sol, z - 1.0 * me, me);
    }
    _gens3D(d, 'hotesse', 'sert', pied + 1.0 * me, sol, z - 0.95 * me, me, cap: -math.pi / 2 + 0.7);
    _gens3D(d, 'agent', (t % 2.4) < 1.2 ? 'signe' : 'd', pied + 0.2 * me, sol, z + 1.2 * me, me, cap: 0.4);

    // Le chemin de chacun, à l'envers depuis son siège : l'entrée, l'escalier, la piste, la porte du bus.
    final entree = 2.6 * me, marche = haut * course * 1.15, piste = sortie - pied, descend = leaving ? 20 * me : 2.4 * me;
    final total = entree + marche + piste + descend, travel = total + (people - 1) * gap;
    final k = leaving ? 1 - ((bk - 0.04) / 0.90).clamp(0.0, 1.0) : ((bk - 0.14) / 0.84).clamp(0.0, 1.0);
    for (var i = 0; i < people; i++) {
      final e = total + i * gap - travel * k;
      if (e <= 0 || e >= total) continue;
      final numero = i + ChachaGame.crowd * 5, nom = _foule[numero % _foule.length], enfant = nom == 'fille' || nom == 'garcon';
      var cap = leaving ? 0.0 : math.pi, x = px, y = sol, zq = z;
      if (e < entree) {
        // Sur le palier, il se tourne vers la porte et entre : c'est l'avion qui le cache.
        final q = e / entree;
        y = sol + haut;
        zq = z - (z - ze + 1.5 * me) * (1 - q);
        cap = leaving ? -math.pi / 2 : math.pi / 2;
      } else if (e < entree + marche) {
        const n = 16;
        final f = (e - entree) / marche * n, pas = f.floor(), a = Curves.easeInOut.transform(((f - pas - 0.25) / 0.75).clamp(0.0, 1.0));
        final q = (pas + a) / n;
        x = px + haut * course * q;
        y = sol + haut * (1 - q) * 0.985;
      } else if (e < entree + marche + piste) {
        x = pied + e - entree - marche;
        zq = z + (i.isEven ? 0.12 : -0.10) * me;
      } else {
        final q = (e - entree - marche - piste) / descend;
        x = sortie;
        zq = z - (leaving ? 20 : 3.0) * me * q;
        y = sol + (!leaving && q > 0.45 ? 0.36 * me : 0);
        cap = leaving ? math.pi / 2 : -math.pi / 2;
      }
      final auSol = e >= entree + marche;
      final pas = (leaving ? e : -e) / (1.35 * me) + i * 0.3;
      if (auSol) _ombre3D(d, x, sol + 0.6 * _unit, zq, me * 0.9, me * 0.8, 0.45);
      _gens3D(d, nom, 'marche', x, y, zq, me, cap: cap, pas: pas - pas.floorToDouble());
      if (e < entree) continue;
      // Sa valise à roulettes derrière lui, ou un petit sac à la main ; et son billet, qu'il montre.
      final arriere = leaving ? -1.0 : 1.0;
      if (!enfant && numero % 3 != 2) {
        _pose3D(d, 'valise${numero % 3}', x + arriere * 0.55 * me, y + (auSol ? 0 : 0.1) * me, zq + 0.28 * me, me * 0.85);
      } else {
        _pose3D(d, 'sac', x, y + (enfant ? 0.28 : 0.42) * me, zq + 0.28 * me, me * (enfant ? 0.8 : 1), cap: math.pi / 2);
      }
      if (!leaving && !enfant && auSol) {
        _pose3D(d, 'billet', x - 0.34 * me, y + 1.12 * me, zq + 0.24 * me, me * 1.5, cap: 0.2);
      }
    }
  }
}
