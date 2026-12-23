// Pour les essais : tous les avions du hangar, en 3D, qui tournent sur eux-mêmes.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../data/aircraft_types.dart';
import '../data/eras.dart';
import 'avion.dart';
import 'moteur.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Moteur3D.charge();
  runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: _Essai()));
}

const _an = {
  'dc3': 1962.0,
  'dc6': 1960.2,
  'b707': 1973.0,
  'caravelle': 1968.0,
  'dc10': 1975.0,
  'b747': 1974.0,
  'b737': 2025.0,
  'a320': 2016.0,
  'atr72': 2025.0,
  'l1011': 2000.0,
  'b767': 2008.0,
  'b787': 2026.0,
};

class _Essai extends StatefulWidget {
  const _Essai();
  @override
  State<_Essai> createState() => _EssaiState();
}

class _EssaiState extends State<_Essai> with SingleTickerProviderStateMixin {
  late final _tic = createTicker((_) => setState(() {}))..start();
  @override
  void initState() {
    super.initState();
    _tic.isActive;
  }

  @override
  void dispose() {
    _tic.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _P(MediaQuery.devicePixelRatioOf(context)), size: Size.infinite);
}

class _P extends CustomPainter {
  _P(this.dpr);
  final double dpr;
  static final cap = double.tryParse(const String.fromEnvironment('CAP')) ?? 0.45;
  @override
  void paint(Canvas canvas, Size s) {
    final m = Moteur3D.instance;
    if (m == null) {
      TextPainter(
          text: TextSpan(text: 'Panne : ${Moteur3D.panne}', style: const TextStyle(fontSize: 20)),
          textDirection: TextDirection.ltr,
        )
        ..layout(maxWidth: s.width)
        ..paint(canvas, const Offset(40, 40));
      return;
    }
    final (vue, oeil) = cameraDuJeu(s.width, s.height, ex: 0.5, ey: 0.6, recul: 2.4);
    final l = Lumiere();
    m.debut((s.width * dpr).round(), (s.height * dpr).round(), vue, oeil, l);
    m.ciel([
      0.0,
      0.31,
      0.71,
      1,
      0.0,
      0.5,
      1.0,
      1,
      0.75,
      0.89,
      1.0,
      1,
      0.8,
      0.2,
      0.05,
      s.width / s.height,
      1,
      0.96,
      0.82,
      1,
      0,
      0,
      0,
      0,
    ]);
    final t = DateTime.now().millisecondsSinceEpoch / 1000 % 10000;
    for (var i = 0; i < 12; i++) {
      final a = aircraftTypes[i], v = Avion3D.pret(a, airlineAt(_an[a.id]!).livery);
      final x = s.width * (0.14 + 0.24 * (i % 4)), y = s.height * (0.84 - 0.32 * (i ~/ 4));
      v?.dessine(
        m,
        placeAvion(x, y, 0, s.width * 0.2, cap: cap, tangage: 0.04, roulis: 0.06 * math.sin(t)),
        train: i.isEven ? 1 : 0,
        helice: t * 9,
      );
    }
    if (DateTime.now().millisecond < 20) print('appels ${m.appels} tri ${m.triangles} taille ${s} $dpr');
    final img = m.fin();
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      Offset.zero & s,
      Paint()..filterQuality = ui.FilterQuality.low,
    );
    SchedulerBinding.instance.scheduleFrame();
  }

  @override
  bool shouldRepaint(_P o) => true;
}
