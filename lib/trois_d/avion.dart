import 'dart:math' as math;
import 'dart:ui' as ui;

import 'gpu.dart' as gpu;
import 'package:vector_math/vector_math.dart' as vm;

import '../data/aircraft_types.dart';
import '../data/eras.dart';
import '../painting/aircraft_painter.dart';
import 'moteur.dart';

/// Un avion du hangar en 3D, peint aux couleurs de sa compagnie : la peinture est celle du jeu, posée sur le modèle.
class Avion3D {
  Avion3D._(this.type, this.modele, this.image);
  final AircraftType type;
  final Modele modele;
  final gpu.Texture image;

  static final _cache = <String, Avion3D>{};
  static final _enCours = <String>{};
  static String _cle(AircraftType t, Livery l, int cote) => '${t.id}/${identityHashCode(t.livery ?? l)}/$cote';

  /// La taille de la peinture suit celle de l'avion à l'écran : trop grande, ses lignes fines scintillent.
  static int finesse(double pixels) => ((pixels * 1.15 / 128).ceil() * 128).clamp(384, 1792);

  /// L'avion prêt à dessiner, ou null pendant qu'il se prépare (une fraction de seconde).
  static Avion3D? pret(AircraftType t, Livery l, [int cote = 1024]) {
    final k = _cle(t, l, cote), a = _cache[k];
    if (a == null && _enCours.add(k)) prepare(t, l, cote: cote);
    return a;
  }

  static Future<Avion3D> prepare(AircraftType t, Livery l, {int cote = 1024}) async {
    final k = _cle(t, l, cote), deja = _cache[k];
    if (deja != null) return deja;
    final m = Moteur3D.instance!, modele = await m.modele(t.id);
    final rec = ui.PictureRecorder(), c = ui.Canvas(rec)..scale(cote / 100);
    AircraftPainter.peinture(c, t, l);
    final img = await rec.endRecording().toImage(cote, cote);
    final tex = await m.depuisImage(img);
    img.dispose();
    // Une douzaine de peintures au plus en mémoire : les plus anciennes partent.
    if (_cache.length > 14) _enCours.remove(_cache.keys.first);
    if (_cache.length > 14) _cache.remove(_cache.keys.first);
    return _cache[k] = Avion3D._(t, modele, tex);
  }

  double get sol => (modele.meta['sol'] as num).toDouble();

  /// Dessine l'avion. [place] met le modèle (long de 100) dans la scène ; [train] : 1 sorti, 0 rentré.
  void dessine(
    Moteur3D m,
    vm.Matrix4 place, {
    double train = 0,
    double helice = 0,
    double noirci = 0,
    double voile = 1,
    double brume = 0,
    double eclair = 0,
    double? coupe,
    double coupeSens = 1,
    double roule = 0,
  }) {
    m.dessine(
      modele['corps'],
      place,
      image: image,
      noirci: noirci,
      voile: voile,
      brume: brume,
      eclair: eclair,
      coupeX: coupe,
      coupeSens: coupeSens,
      coupeLueur: coupe == null ? 0 : 1.6,
    );
    // Pendant qu'une peinture remplace l'autre, une seule des deux dessine le train et les hélices.
    if (coupe != null && coupeSens < 0) return;
    if (train > 0.02) {
      final t = place.clone()..translateByVector3(vm.Vector3(0, (1 - train) * -sol * 0.62, 0));
      m.dessine(modele['train'], t, image: image, noirci: noirci, voile: voile, brume: brume);
      final roue = modele.parties['roue'];
      if (roue != null) {
        for (final q in modele.meta['roues'] as List) {
          double g(int k) => (q[k] as num).toDouble();
          m.dessine(
            roue,
            t.clone()
              ..translateByVector3(vm.Vector3(g(0), g(1), g(2)))
              ..rotateZ(roule)
              ..scaleByVector3(vm.Vector3(g(3), g(3), g(4))),
            image: image,
            noirci: noirci,
            voile: voile,
            brume: brume,
          );
        }
      }
    }
    final tourne = modele.parties['tourne'];
    if (tourne == null) return;
    for (final cle in const ['helices', 'soufflantes']) {
      for (final (i, h) in (modele.meta[cle] as List).indexed) {
        double g(int k) => (h[k] as num).toDouble();
        final r = g(3);
        final t = place.clone()
          ..translateByVector3(vm.Vector3(g(0), g(1), g(2)))
          ..rotateX(helice * (cle == 'helices' ? 1 : 0.7) + i * 0.7)
          ..scaleByVector3(vm.Vector3.all(r));
        m.dessine(tourne, t, image: image, noirci: noirci, voile: voile, brume: brume);
      }
    }
  }
}

/// Place un modèle long de 100 : [x], [y] son centre, [longueur] à l'écran, puis cap, tangage et roulis en radians.
vm.Matrix4 placeAvion(
  double x,
  double y,
  double z,
  double longueur, {
  double cap = 0,
  double tangage = 0,
  double roulis = 0,
}) => vm.Matrix4.translation(vm.Vector3(x, y, z))
  ..rotateY(cap)
  ..rotateZ(tangage)
  ..rotateX(roulis)
  ..scaleByVector3(vm.Vector3.all(longueur / 100));

double entre(double a, double b, double k) => a + (b - a) * math.min(1, math.max(0, k));
