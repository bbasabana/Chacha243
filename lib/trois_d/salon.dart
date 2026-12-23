import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../data/aircraft_types.dart';
import '../data/eras.dart';
import '../game/chacha_game.dart';
import 'avion.dart';
import 'moteur.dart';

/// Le hangar en 3D : les avions posés sur le tarmac, l'un après l'autre. [page] est la place du doigt entre deux
/// avions ; [grand] : 0 au hangar, 1 quand l'avion choisi est montré en grand.
class Salon3D extends CustomPainter {
  Salon3D(this.page, this.t, this.grand, this.types, this.livrees, this.annees, this.dpr, this.tour);

  final double page, t, grand, dpr;

  /// L'angle que le doigt a donné à l'avion.
  final double tour;
  final List<AircraftType> types;
  final List<Livery> livrees;
  final List<int> annees;

  static bool get pret => Decor3D.actif && Decor3D.instance != null;

  static double _doux(double k) => Curves.easeInOutCubic.transform(k.clamp(0.0, 1.0));

  @override
  void paint(Canvas canvas, Size s) {
    final d = Decor3D.instance!, m = d.m, w = s.width, h = s.height, g = _doux(grand);
    // La caméra tourne doucement autour de l'avion ; en grand, elle s'approche et descend.
    final a = 0.10 * math.sin(t * 0.16) * (0.4 + g), recul = 250 - 112 * g;
    final vers = vm.Vector3(0, 7 - 4 * g, 0);
    final oeil = vm.Vector3(math.sin(a) * recul, 21 - 9 * g + 2 * math.sin(t * 0.21), math.cos(a) * recul);
    final vue = cameraLibre(oeil, vers, 0.52, w / h, pres: 12, loin: 5200);
    // Au hangar, l'avion laisse la place à la fiche, en bas de l'écran.
    final cadre = vm.Matrix4.identity()..setEntry(1, 3, 0.40 * (1 - g) + 0.12 * g);
    final l = d.lumiere
      ..soleil = (vm.Vector3(-0.45, 0.62, 0.62)..normalize())
      ..force = 1.18
      ..couleur = vm.Vector3(1.0, 0.93, 0.82)
      ..haut = vm.Vector3(0.34, 0.50, 0.80)
      ..bas = vm.Vector3(0.36, 0.36, 0.36)
      ..brume = vm.Vector3(0.83, 0.91, 0.97)
      ..loin = 2600;
    m.temps = t;
    m.debut((w * dpr).round().clamp(64, 2600), (h * dpr).round().clamp(64, 1300), cadre * vue as vm.Matrix4, oeil, l);
    // L'horizon à l'écran, pour que le ciel et le sol se rejoignent.
    final loin = (cadre * vue as vm.Matrix4).transformed(vm.Vector4(0, oeil.y, -100000, 1));
    final hz = (1 - loin.y / loin.w) / 2;
    m.ciel([
      0.03,
      0.27,
      0.62,
      1,
      0.24,
      0.58,
      0.92,
      1,
      0.83,
      0.92,
      0.98,
      1,
      0.16,
      0.12,
      0.05,
      w / h,
      1,
      0.96,
      0.84,
      1,
      0.83,
      0.91,
      0.97,
      0,
    ], horizon: hz);

    final i0 = page.floor(),
        visibles = [
          for (var i = i0 - 1; i <= i0 + 2; i++)
            if (i >= 0 && i < types.length) i,
        ];
    // Chaque avion arrive en vol, sort son train et se pose ; celui qu'on quitte redécolle.
    vm.Matrix4 place(int i, Avion3D v, {bool miroir = false}) {
      final e = i - page, k = _doux(e.abs());
      final x = e * (205 + 10 * g), y = k * (26 + 14 * g), z = -k * 46;
      final cap = -0.42 + tour * (1 - k) + (e.abs() < 0.5 ? math.sin(t * 0.22) * 0.42 * (1 - k) : 0) + e * 0.5;
      final p = placeAvion(
        x,
        y - v.sol,
        z,
        100,
        cap: cap,
        tangage: 0.20 * k * (e > 0 ? 1 : 1.2),
        roulis: -0.35 * e.clamp(-1.0, 1.0) * k,
      );
      return miroir ? (vm.Matrix4.diagonal3Values(1, -1, 1) * p as vm.Matrix4) : p;
    }

    void avion(int i, {bool miroir = false}) {
      final v = Avion3D.pret(types[i], livrees[i], Avion3D.finesse(w * dpr * 0.62));
      if (v == null) return;
      final k = (i - page).abs().clamp(0.0, 1.0);
      v.dessine(
        m,
        place(i, v, miroir: miroir),
        train: 1 - _doux(k * 1.3),
        helice: t * (7 + 26 * k),
      );
    }

    // Le reflet dans le sol mouillé, puis le sol, puis les vrais avions.
    for (final i in visibles) {
      avion(i, miroir: true);
    }
    final sol = vm.Matrix4.identity()..scaleByVector3(vm.Vector3(9000, 1, 9000));
    m.sol(
      d.carre,
      sol,
      d.grain,
      vm.Vector3(0.56, 0.58, 0.60),
      vm.Vector3(0.50, 0.52, 0.55),
      taille: 60,
      contraste: 0.30,
      voile: 0.80,
    );
    // Au loin : l'aérogare, la tour, les arbres. Ils glissent quand on passe d'un avion à l'autre.
    void decor(String nom, double x, double z, double taille, [double cap = 0]) {
      final long = 2600.0, px = ((x - page * 90 + long * 10) % long) - long / 2;
      d.pose(
        nom,
        vm.Matrix4.translation(vm.Vector3(px, 0, z))
          ..rotateY(cap)
          ..scaleByVector3(vm.Vector3.all(taille)),
      );
    }

    decor('aerogare', 1180, -620, 2.3);
    decor('tour', 1480, -640, 2.3);
    for (var k = 0; k < 6; k++) {
      decor('drapeau', 1030 + k * 58, -540, 2.3);
    }
    for (var k = 0; k < 18; k++) {
      decor(
        const ['palmier', 'manguier', 'arbre1', 'arbre2'][k % 4],
        k * 146 + (k * 53) % 90,
        -720 - (k * 97) % 180,
        3.0 + (k * 31 % 10) * 0.13,
        k * 1.3,
      );
    }

    // L'année, immense, derrière l'avion : elle passe avec lui.
    final nuees = <Panneau>[];
    for (var k = 0; k < 13; k++) {
      final long = 2700.0, z = -700.0 - (k * 137) % 520, r = 62.0 + (k * 37) % 54;
      final x = ((k * 211.0 - t * (7 + k % 4) - page * 130 + long * 10) % long) - long / 2;
      nuees.add(
        Panneau(
          x,
          210 + (k * 71) % 210,
          z,
          r * 6.4,
          r * 3.2 * (1 + 0.05 * math.sin(t * 0.4 + k)),
          u0: (k % 2) * 0.5,
          v0: (k ~/ 2 % 4) * 0.25,
          u1: (k % 2) * 0.5 + 0.5,
          v1: (k ~/ 2 % 4) * 0.25 + 0.25,
          a: 0.95,
          e2: 0.12,
          mode: (k % 16) * 0.028,
        ),
      );
    }
    nuees.sort((p, q) => p.z.compareTo(q.z));
    m.panneaux(nuees, image: d.nuages);
    if (g > 0.01) {
      for (final i in visibles) {
        final e = i - page, k = e.abs().clamp(0.0, 1.0);
        final img = d.peinture('an-${annees[i]}', 400, 150, (c) {
          final tp = TextPainter(
            text: TextSpan(
              text: '${annees[i]}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 138,
                fontWeight: FontWeight.w900,
                letterSpacing: -4,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(c, Offset(200 - tp.width / 2, 75 - tp.height / 2));
        });
        if (img != null) {
          // Le sol passe devant : l'année se lève comme un panneau géant derrière les ailes.
          final y = 24 - 50 * _doux(k) + 1.2 * math.sin(t * 0.7);
          m.panneaux([Panneau(e * 260, y, -78, 160, 60, a: 0.92 * g * (1 - k), mode: 2)], image: img);
        }
      }
    }
    for (final i in visibles) {
      final v = Avion3D.pret(types[i], livrees[i], Avion3D.finesse(w * dpr * 0.62));
      if (v == null) continue;
      final k = _doux((i - page).abs()), p = place(i, v).getTranslation();
      m.dessine(
        d.carre,
        vm.Matrix4.translation(vm.Vector3(p.x, 0.15, p.z))
          ..rotateY(-0.42)
          ..scaleByVector3(vm.Vector3(112 + 30 * k, 1, 30 + 30 * k)),
        teinte: vm.Vector3.zero(),
        voile: 0.62 * (1 - 0.65 * k),
        ombre: true,
      );
      avion(i);
    }
    final img = m.fin();
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      Offset.zero & s,
      Paint()..filterQuality = ui.FilterQuality.low,
    );
  }

  @override
  bool shouldRepaint(Salon3D o) => true;
}
