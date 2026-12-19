import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart';

/// Les images satellite de la NASA (Blue Marble le jour, Black Marble la nuit) sur la région du Congo :
/// la carte du radar, et le sol vu du poste de pilotage.
///
/// Elles couvrent les longitudes 11° à 32,5° E et les latitudes 14° S à 6,5° N, en projection simple.
class Earth {
  Earth._();

  static const lon0 = 11.0, lon1 = 32.5, lat0 = -14.0, lat1 = 6.5;
  static const credit = 'Images satellite : NASA';

  static ui.Image? day, night;

  /// Les lumières des villes la nuit (NASA Black Marble, environ 500 m) : pour chaque point allumé,
  /// sa colonne et sa ligne sur une grille de [lightsW] × [lightsH], puis son éclat (0 à 255).
  static ByteData? lights;
  static const lightsW = 4300, lightsH = 4100;
  static Future<void>? _loading;

  /// Charge les deux images une seule fois (la première caméra de vol les demande).
  static Future<void> load() => _loading ??= () async {
    try {
      day = await _image('assets/maps/rdc-jour.jpg');
      night = await _image('assets/maps/rdc-nuit.jpg');
      lights = await rootBundle.load('assets/maps/rdc-lumieres.bin');
    } catch (_) {
      _loading = null;
    }
  }();

  static Future<ui.Image> _image(String path) async {
    final data = await rootBundle.load(path);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    return (await codec.getNextFrame()).image;
  }

  /// Le point de l'image (en pixels) d'une longitude et d'une latitude.
  static Offset pixel(ui.Image img, double lon, double lat) =>
      Offset((lon - lon0) / (lon1 - lon0) * img.width, (lat1 - lat) / (lat1 - lat0) * img.height);

  /// Le cap (en radians, 0 = nord, sens des aiguilles) pour aller de [a] à [b] (longitude, latitude).
  static double bearing(Offset a, Offset b) {
    final dx = (b.dx - a.dx) * math.cos((a.dy + b.dy) / 2 * math.pi / 180);
    final dy = b.dy - a.dy;
    return math.atan2(dx, dy);
  }

  /// La distance en kilomètres entre deux points (longitude, latitude).
  static double km(Offset a, Offset b) {
    final dx = (b.dx - a.dx) * 111.32 * math.cos((a.dy + b.dy) / 2 * math.pi / 180);
    final dy = (b.dy - a.dy) * 110.57;
    return math.sqrt(dx * dx + dy * dy);
  }

  /// Le point à [east] et [north] kilomètres de [p].
  static Offset move(Offset p, double east, double north) =>
      Offset(p.dx + east / (111.32 * math.cos(p.dy * math.pi / 180)), p.dy + north / 110.57);

  /// Le sol vu de l'avion : l'image satellite posée en perspective sous l'horizon.
  ///
  /// [at] : la position de l'avion (longitude, latitude) ; [heading] : son cap ; [altKm] : son altitude.
  /// [horizon] : la ligne d'horizon à l'écran ; [focal] : la focale en pixels ; [bottom] : le bas de la vue.
  static void paintGround(
    Canvas canvas,
    ui.Image img, {
    required Offset at,
    required double heading,
    required double altKm,
    required double centerX,
    required double horizon,
    required double focal,
    required double width,
    required double bottom,
    double farKm = 650,
    double opacity = 1,
  }) {
    final near = math.max(4.0, focal * altKm / math.max(1, bottom - horizon));
    const rows = 26, cols = 18;
    final pos = Float32List((rows + 1) * (cols + 1) * 2);
    final tex = Float32List((rows + 1) * (cols + 1) * 2);
    final fx = math.sin(heading), fy = math.cos(heading); // vers l'avant : est, nord
    final rx = math.cos(heading), ry = -math.sin(heading); // vers la droite
    var k = 0;
    for (var i = 0; i <= rows; i++) {
      // Les rangées se resserrent vers l'horizon.
      final d = near * math.pow(farKm / near, i / rows);
      final half = (width / 2 + 40) / focal * d;
      for (var j = 0; j <= cols; j++) {
        final e = -half + 2 * half * j / cols;
        final p = move(at, fx * d + rx * e, fy * d + ry * e);
        final px = pixel(img, p.dx, p.dy);
        pos[k] = centerX + focal * e / d;
        pos[k + 1] = horizon + focal * altKm / d;
        tex[k] = px.dx.clamp(0, img.width - 1).toDouble();
        tex[k + 1] = px.dy.clamp(0, img.height - 1).toDouble();
        k += 2;
      }
    }
    final idx = Uint16List(rows * cols * 6);
    var n = 0;
    for (var i = 0; i < rows; i++) {
      for (var j = 0; j < cols; j++) {
        final a = i * (cols + 1) + j, b = a + 1, c = a + cols + 1, d = c + 1;
        idx.setAll(n, [a, b, c, b, d, c]);
        n += 6;
      }
    }
    final vertices = ui.Vertices.raw(ui.VertexMode.triangles, pos, textureCoordinates: tex, indices: idx);
    final paint = Paint()
      ..shader = ImageShader(img, TileMode.clamp, TileMode.clamp, Matrix4.identity().storage, filterQuality: FilterQuality.medium)
      ..color = Color.fromRGBO(0, 0, 0, opacity);
    canvas.drawVertices(vertices, BlendMode.srcOver, paint);
    vertices.dispose();
  }
}
