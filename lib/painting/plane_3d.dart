import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import '../data/aircraft_types.dart';
import '../data/eras.dart';

/// L'avion du joueur en vraie 3D, dessiné triangle par triangle sur le canvas :
/// le fuselage, les ailes, la dérive, les réacteurs (ou les hélices) et les hublots,
/// aux couleurs de la compagnie de l'époque. La caméra peut tourner tout autour.
///
/// Repère de l'avion : x vers le nez, y vers le haut, z vers l'aile droite. L'avion mesure 10 de long.
class Plane3D {
  Plane3D._(this.type, this._tris, this.length);

  final AircraftType type;
  final List<_Tri> _tris;
  final double length;

  static final _cache = <String, Plane3D>{};

  /// Le modèle d'un avion avec sa peinture (gardé en mémoire : il ne se construit qu'une fois).
  static Plane3D of(AircraftType type, Livery livery) =>
      _cache.putIfAbsent('${type.id}/${identityHashCode(livery)}', () => _Builder(type, livery).build());

  /// Dessine l'avion vu par une caméra qui tourne autour de lui.
  ///
  /// [yaw] : le tour de la caméra (0 = de face, π/2 = côté droit, π = de dos), [elevation] : la hauteur
  /// de la caméra (positive = vue d'au-dessus), [distance] en longueurs d'avion, [bank] : l'inclinaison des ailes.
  /// [spin] fait tourner les hélices et les soufflantes.
  void paint(
    Canvas canvas,
    Offset center,
    double focal, {
    required double yaw,
    double elevation = 0.12,
    double distance = 1.9,
    double bank = 0,
    double pitch = 0,
    double spin = 0,
    _V sun = const _V(0.35, 0.85, 0.4),
  }) {
    final light = sun.unit;
    final camDist = distance * length;
    final cam = _V(
      camDist * math.sin(yaw) * math.cos(elevation),
      camDist * math.sin(elevation),
      camDist * math.cos(yaw) * math.cos(elevation),
    );
    // La caméra regarde le centre de l'avion.
    final f = (-cam).unit;
    final r = const _V(0, 1, 0).cross(f).unit;
    final u = f.cross(r);
    final cb = math.cos(bank), sb = math.sin(bank), cp = math.cos(pitch), sp = math.sin(pitch);
    _V model(_V p) {
      // tangage (autour de z), puis roulis (autour de x)
      final x1 = p.x * cp - p.y * sp, y1 = p.x * sp + p.y * cp;
      return _V(x1, y1 * cb - p.z * sb, y1 * sb + p.z * cb);
    }

    final items = <(double, int)>[];
    final pos = <Offset>[];
    final col = <Color>[];
    var k = 0;
    for (final t in _tris) {
      if (t.spin != null) {
        // Les pales et la soufflante tournent autour de leur axe.
        if (t.spin!.skip(spin)) continue;
      }
      final a = model(t.spin?.turn(t.a, spin) ?? t.a), b = model(t.spin?.turn(t.b, spin) ?? t.b);
      final c = model(t.spin?.turn(t.c, spin) ?? t.c);
      var na = model(t.na), nb = model(t.nb), nc = model(t.nc);
      final mid = (a + b + c) * (1 / 3);
      final toCam = cam - mid;
      final facing = (na + nb + nc).dot(toCam);
      if (facing < 0) {
        if (!t.twoSided) continue;
        na = -na;
        nb = -nb;
        nc = -nc;
      }
      final da = a - cam, db = b - cam, dc = c - cam;
      final za = da.dot(f), zb = db.dot(f), zc = dc.dot(f);
      if (za < 0.1 || zb < 0.1 || zc < 0.1) continue;
      Offset proj(_V d, double z) => Offset(center.dx + focal * d.dot(r) / z, center.dy - focal * d.dot(u) / z);
      pos
        ..add(proj(da, za))
        ..add(proj(db, zb))
        ..add(proj(dc, zc));
      for (final (p, n) in [(a, na), (b, nb), (c, nc)]) {
        col.add(_shade(t.color, n.unit, light, (cam - p).unit, t.lit, t.shiny));
      }
      items.add(((za + zb + zc) / 3 - t.bias * length, k));
      k++;
    }
    // Du plus loin au plus proche : chaque triangle recouvre ceux qui sont derrière lui.
    items.sort((x, y) => y.$1.compareTo(x.$1));
    final p = Float32List(items.length * 6);
    final c = Int32List(items.length * 3);
    var i = 0;
    for (final (_, idx) in items) {
      for (var j = 0; j < 3; j++) {
        final o = pos[idx * 3 + j];
        p[i * 6 + j * 2] = o.dx;
        p[i * 6 + j * 2 + 1] = o.dy;
        c[i * 3 + j] = col[idx * 3 + j].toARGB32();
      }
      i++;
    }
    if (items.isEmpty) return;
    canvas.drawVertices(Vertices.raw(VertexMode.triangles, p, colors: c), BlendMode.dst, Paint()..isAntiAlias = true);
  }

  static Color _shade(Color base, _V n, _V light, _V view, bool lit, double shiny) {
    if (!lit) return base;
    final diff = math.max(0.0, n.dot(light));
    final ambient = 0.46 + 0.12 * n.y;
    final h = (light + view).unit;
    final spec = math.pow(math.max(0.0, n.dot(h)), 28).toDouble() * shiny;
    // Le bord de l'avion reflète le ciel bleu.
    final rim = math.pow(1 - n.dot(view).abs(), 3).toDouble() * 0.22;
    double ch(double v, double sky) => ((v * (ambient + 0.62 * diff) + spec + rim * sky).clamp(0.0, 1.0));
    return Color.from(alpha: base.a, red: ch(base.r, 0.62), green: ch(base.g, 0.8), blue: ch(base.b, 1.0));
  }
}

/// Un vecteur de l'espace.
class _V {
  const _V(this.x, this.y, this.z);
  final double x, y, z;
  _V operator +(_V o) => _V(x + o.x, y + o.y, z + o.z);
  _V operator -(_V o) => _V(x - o.x, y - o.y, z - o.z);
  _V operator -() => _V(-x, -y, -z);
  _V operator *(double k) => _V(x * k, y * k, z * k);
  double dot(_V o) => x * o.x + y * o.y + z * o.z;
  _V cross(_V o) => _V(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);
  double get len => math.sqrt(x * x + y * y + z * z);
  _V get unit {
    final l = len;
    return l < 1e-9 ? const _V(0, 1, 0) : this * (1 / l);
  }
}

/// Ce qui tourne : une pale d'hélice ou de soufflante, autour d'un axe parallèle à x.
class _Spin {
  const _Spin(this.cy, this.cz, this.speed, {this.blade = false});
  final double cy, cz, speed;

  /// Une pale d'hélice : à grande vitesse, on ne voit plus que le disque flou.
  final bool blade;
  bool skip(double s) => false;
  _V turn(_V p, double s) {
    final a = s * speed, ca = math.cos(a), sa = math.sin(a);
    final y = p.y - cy, z = p.z - cz;
    return _V(p.x, cy + y * ca - z * sa, cz + y * sa + z * ca);
  }
}

class _Tri {
  _Tri(this.a, this.b, this.c, this.na, this.nb, this.nc, this.color,
      {this.twoSided = false, this.lit = true, this.bias = 0, this.shiny = 0.35, this.spin});
  final _V a, b, c, na, nb, nc;
  final Color color;
  final bool twoSided, lit;
  final double bias, shiny;
  final _Spin? spin;
}

class _Builder {
  _Builder(this.type, this.livery);
  final AircraftType type;
  final Livery livery;
  final tris = <_Tri>[];

  static const L = 10.0;

  late final bool wide = type.seats >= 200;
  late final double R = L * (wide ? 0.068 : (type.hasPropellers ? 0.058 : 0.056));
  static const metal = Color(0xFFCCD3DC), dark = Color(0xFF151B26), glass = Color(0xFF1B2A44);

  // ---------- le fuselage ----------
  double _r(double s) {
    if (s > 0.86) {
      final k = (s - 0.86) / 0.14;
      return R * math.sqrt(math.max(0, 1 - math.pow(k, 2.2)));
    }
    if (s < 0.3) {
      final k = s / 0.3;
      return R * (0.1 + 0.9 * (1 - math.pow(1 - k, 2)));
    }
    return R;
  }

  double _yc(double s) {
    if (s < 0.3) return R * 0.62 * math.pow(1 - s / 0.3, 1.6);
    if (s > 0.86) return -R * 0.22 * (s - 0.86) / 0.14;
    return 0;
  }

  /// Le pont supérieur du 747 : le haut du fuselage se gonfle à l'avant.
  double _hump(double s) {
    if (!type.hump || s < 0.58 || s > 0.97) return 0;
    final k = (s - 0.58) / 0.39;
    return R * 0.5 * math.sin(math.pi * math.min(1, k * 1.25)).clamp(0.0, 1.0) * (k > 0.85 ? (1 - (k - 0.85) / 0.15) : 1);
  }

  _V _surf(double s, double th) {
    final r = _r(s);
    final up = math.sin(th);
    final y = _yc(s) + r * 1.04 * up + (up > 0 ? _hump(s) * up * up : 0);
    return _V(s * L - L / 2, y, r * math.cos(th));
  }

  _V _norm(double s, double th) {
    const e = 0.004;
    final p = _surf(s, th);
    final ds = _surf(math.min(1, s + e), th) - _surf(math.max(0, s - e), th);
    final dt = _surf(s, th + e) - _surf(s, th - e);
    var n = dt.cross(ds).unit;
    // vers l'extérieur
    final out = _V(0, p.y - _yc(s), p.z);
    if (n.dot(out) < 0) n = -n;
    return n;
  }

  Color _bodyColor(double s, double th) {
    final up = math.sin(th);
    if (livery.nose != null && s > 0.8 && up > -0.2) return livery.nose!;
    if (up < -0.42) return livery.belly;
    if (s > 0.07 && s < 0.9) {
      if (up > 0.1 && up < 0.3) return livery.stripe;
      if (up > -0.02 && up < 0.1) return livery.stripe2;
    }
    return livery.body;
  }

  void _quad(_V a, _V b, _V c, _V d, _V na, _V nb, _V nc, _V nd, Color col,
      {bool twoSided = false, double bias = 0, double shiny = 0.35, bool lit = true, _Spin? spin}) {
    tris.add(_Tri(a, b, c, na, nb, nc, col, twoSided: twoSided, bias: bias, shiny: shiny, lit: lit, spin: spin));
    tris.add(_Tri(a, c, d, na, nc, nd, col, twoSided: twoSided, bias: bias, shiny: shiny, lit: lit, spin: spin));
  }

  void _fuselage() {
    final ss = <double>{for (var i = 0; i <= 34; i++) i / 34, 0.07, 0.8, 0.9}.toList()..sort();
    final ups = [-0.42, -0.02, 0.1, 0.3];
    final ths = <double>{
      for (var j = 0; j < 30; j++) -math.pi / 2 + 2 * math.pi * j / 30,
      for (final v in ups) ...[math.asin(v), math.pi - math.asin(v)],
    }.toList()
      ..sort();
    ths.add(ths.first + 2 * math.pi);
    for (var i = 0; i < ss.length - 1; i++) {
      for (var j = 0; j < ths.length - 1; j++) {
        final s0 = ss[i], s1 = ss[i + 1], t0 = ths[j], t1 = ths[j + 1];
        final col = _bodyColor((s0 + s1) / 2, (t0 + t1) / 2);
        _quad(_surf(s0, t0), _surf(s1, t0), _surf(s1, t1), _surf(s0, t1), _norm(s0, t0), _norm(s1, t0), _norm(s1, t1),
            _norm(s0, t1), col,
            shiny: 0.42);
      }
    }
  }

  /// Une petite pièce posée sur le fuselage (hublot, pare-brise), un peu en avant de la peinture.
  void _patch(double s0, double s1, double t0, double t1, Color col, {double lift = 0.004}) {
    _V p(double s, double t) => _surf(s, t) + _norm(s, t) * (lift * L);
    _quad(p(s0, t0), p(s1, t0), p(s1, t1), p(s0, t1), _norm(s0, t0), _norm(s1, t0), _norm(s1, t1), _norm(s0, t1), col,
        bias: 0.01, shiny: 0.9);
  }

  void _windows() {
    final up0 = math.asin(0.34), up1 = math.asin(0.46);
    final rows = type.hump ? [(0.12, 0.86)] : [(0.13, 0.84)];
    final n = (type.seats / (wide ? 9 : 5)).clamp(14, 44).round();
    for (final (a, b) in rows) {
      for (var i = 0; i < n; i++) {
        final s = a + (b - a) * i / (n - 1);
        // une porte devant et une derrière
        if ((s - a) < 0.02 || (s > 0.58 && s < 0.6)) continue;
        final w = 0.0042;
        for (final side in [0.0, 1.0]) {
          final t0 = side == 0 ? up0 : math.pi - up1, t1 = side == 0 ? up1 : math.pi - up0;
          _patch(s - w, s + w, t0, t1, glass);
        }
      }
    }
    // Les vitres du poste de pilotage.
    // Le pare-brise : une bande sombre continue qui fait le tour du nez.
    final c0 = math.asin(0.2), c1 = math.pi - math.asin(0.2);
    for (var i = 0; i < 10; i++) {
      _patch(0.934, 0.962, c0 + (c1 - c0) * i / 10, c0 + (c1 - c0) * (i + 1) / 10, dark, lift: 0.003);
    }
    // Les portes : un liseré plus clair.
    for (final s in [0.86, 0.12]) {
      for (final side in [0.0, 1.0]) {
        final t0 = side == 0 ? math.asin(-0.2) : math.pi - math.asin(0.5), t1 = side == 0 ? math.asin(0.5) : math.pi - math.asin(-0.2);
        _patch(s - 0.006, s + 0.006, t0, t1, const Color(0xFFDDE2EA), lift: 0.002);
      }
    }
  }

  // ---------- les ailes et les empennages ----------
  void _wingPair({
    required double xRoot,
    required double chord,
    required double span,
    required double sweep,
    required double y,
    required double dihedral,
    required double taper,
    required double thick,
    required double zRoot,
    Color top = metal,
    Color? bottom,
  }) {
    for (final side in [1.0, -1.0]) {
      const seg = 5;
      for (var i = 0; i < seg; i++) {
        _V le(double k) => _V(xRoot + chord / 2 - sweep * k, y + dihedral * k, side * (zRoot + (span - zRoot) * k));
        double ch(double k) => chord * (1 - (1 - taper) * k);
        double th(double k) => thick * (1 - 0.7 * k);
        final k0 = i / seg, k1 = (i + 1) / seg;
        final l0 = le(k0), l1 = le(k1);
        final t0 = l0 - _V(ch(k0), 0, 0), t1 = l1 - _V(ch(k1), 0, 0);
        final up = _V(0, 1, 0), dn = _V(0, -1, 0), fwd = const _V(1, 0, 0);
        final u = _V(0, th(k0), 0), u1 = _V(0, th(k1), 0);
        // dessus, dessous, bord d'attaque
        _quad(l0 + u, l1 + u1, t1 + u1 * 0.3, t0 + u * 0.3, up, up, up, up, top, shiny: 0.55);
        _quad(l0 - u, t0 - u * 0.3, t1 - u1 * 0.3, l1 - u1, dn, dn, dn, dn, bottom ?? livery.belly, shiny: 0.2);
        _quad(l0 - u, l1 - u1, l1 + u1, l0 + u, fwd, fwd, fwd, fwd, const Color(0xFFB9C1CC), twoSided: true);
      }
      // Le saumon : le bout de l'aile, peint à la couleur de la dérive sur les avions récents.
    }
  }

  void _fin() {
    final s0 = 0.015, s1 = 0.17;
    final x0 = s0 * L - L / 2, x1 = s1 * L - L / 2;
    final base = _yc(0.09) + R * 0.75;
    final h = L * (wide ? 0.19 : 0.17) * (type.hasPropellers ? 0.85 : 1);
    final sweep = L * (type.hasPropellers ? 0.05 : 0.085);
    final topBack = x0 - L * 0.01 + sweep * 0.6, topFront = x0 + sweep + L * 0.045;
    final bands = livery.tailBands;
    const n = 6;
    for (var i = 0; i < n; i++) {
      final k0 = i / n, k1 = (i + 1) / n;
      _V back(double k) => _V(x0 + (topBack - x0) * k, base + h * k, 0);
      _V front(double k) => _V(x1 + (topFront - x1) * k, base + h * k, 0);
      Color col = livery.tail;
      if (bands.isNotEmpty) col = bands[(k0 * bands.length).floor().clamp(0, bands.length - 1)];
      if (livery.tailBase != null && k1 <= 0.34) col = livery.tailBase!;
      for (final side in [1.0, -1.0]) {
        final off = _V(0, 0, side * L * 0.006 * (1 - k0 * 0.6));
        final n0 = _V(0, 0, side);
        _quad(back(k0) + off, front(k0) + off, front(k1) + off, back(k1) + off, n0, n0, n0, n0, col, shiny: 0.5);
      }
    }
    // L'emblème : l'étoile d'Air Congo, ou le disque jaune du Zaïre, des deux côtés.
    final cx = (x0 + x1) / 2 + sweep * 0.45, cy = base + h * 0.55, rr = h * 0.2;
    final Color? em = switch (livery.emblem) {
      TailEmblem.star => const Color(0xFFFFD60A),
      TailEmblem.zaire => const Color(0xFFFFD60A),
      TailEmblem.disc => const Color(0xFFFFD60A),
      TailEmblem.roundel => const Color(0xFFFFFFFF),
      _ => null,
    };
    if (em != null) {
      for (final side in [1.0, -1.0]) {
        final z = side * L * 0.0085;
        final n0 = _V(0, 0, side);
        final pts = <_V>[];
        final star = livery.emblem == TailEmblem.star;
        final m = star ? 10 : 20;
        for (var j = 0; j < m; j++) {
          final a = -math.pi / 2 + 2 * math.pi * j / m;
          final rad = star && j.isOdd ? rr * 0.42 : rr;
          pts.add(_V(cx + rad * math.cos(a), cy - rad * math.sin(a), z));
        }
        final c = _V(cx, cy, z);
        for (var j = 0; j < m; j++) {
          tris.add(_Tri(c, pts[j], pts[(j + 1) % m], n0, n0, n0, em, bias: 0.012, shiny: 0.6));
        }
        if (livery.emblem == TailEmblem.zaire) {
          // la torche : une flamme rouge au centre du disque
          final fl = [_V(cx, cy + rr * 0.7, z * 1.05), _V(cx - rr * 0.3, cy - rr * 0.1, z * 1.05), _V(cx + rr * 0.3, cy - rr * 0.1, z * 1.05)];
          tris.add(_Tri(fl[0], fl[1], fl[2], n0, n0, n0, const Color(0xFFD61228), bias: 0.014));
          final arm = [_V(cx - rr * 0.12, cy - rr * 0.1, z * 1.05), _V(cx + rr * 0.12, cy - rr * 0.1, z * 1.05), _V(cx, cy - rr * 0.8, z * 1.05)];
          tris.add(_Tri(arm[0], arm[1], arm[2], n0, n0, n0, const Color(0xFF1C6B3A), bias: 0.014));
        }
      }
    }
    // Le bord d'attaque de la dérive
    final n1 = const _V(1, 0, 0);
    _quad(_V(x1, base, -L * 0.006), _V(x1, base, L * 0.006), _V(topFront, base + h, L * 0.003), _V(topFront, base + h, -L * 0.003),
        n1, n1, n1, n1, livery.tail, twoSided: true);
  }

  // ---------- les moteurs ----------
  void _nacelle(_V front, double rad, double len, {bool prop = false}) {
    const m = 18;
    final rings = prop
        ? [(0.0, 0.55), (0.12, 0.9), (0.5, 1.0), (1.0, 0.45)]
        : [(0.0, 0.9), (0.06, 1.0), (0.55, 1.0), (0.85, 0.82), (1.0, 0.55)];
    final engineCol = livery.engine ?? (prop ? livery.body : const Color(0xFFE9EDF2));
    _V ring(double k, double s, int j) {
      final a = 2 * math.pi * j / m;
      return _V(front.x - len * k, front.y + rad * s * math.sin(a), front.z + rad * s * math.cos(a));
    }

    _V nrm(int j) {
      final a = 2 * math.pi * j / m;
      return _V(0, math.sin(a), math.cos(a));
    }

    for (var i = 0; i < rings.length - 1; i++) {
      final (k0, s0) = rings[i];
      final (k1, s1) = rings[i + 1];
      for (var j = 0; j < m; j++) {
        _quad(ring(k0, s0, j), ring(k1, s1, j), ring(k1, s1, j + 1), ring(k0, s0, j + 1), nrm(j), nrm(j), nrm(j + 1), nrm(j + 1),
            i == 0 && !prop ? const Color(0xFFB7C0CC) : engineCol,
            shiny: 0.6);
      }
    }
    final fwd = const _V(1, 0, 0);
    if (!prop) {
      // La soufflante : un disque sombre, et son cône qui tourne.
      final c = _V(front.x - len * 0.04, front.y, front.z);
      for (var j = 0; j < m; j++) {
        tris.add(_Tri(c, ring(0.04, 0.88, j + 1), ring(0.04, 0.88, j), fwd, fwd, fwd, dark, lit: false, bias: -0.002));
      }
      // les pales, en spirale claire
      final spin = _Spin(front.y, front.z, 1.0);
      for (var b = 0; b < 3; b++) {
        final a0 = 2 * math.pi * b / 3;
        _V at(double rr, double a) => _V(front.x - len * 0.035, front.y + rad * rr * math.sin(a), front.z + rad * rr * math.cos(a));
        tris.add(_Tri(at(0.22, a0), at(0.84, a0 + 0.55), at(0.84, a0 + 0.85), fwd, fwd, fwd, const Color(0xFF3B4658),
            lit: false, bias: 0.001, spin: spin));
      }
      final tip = _V(front.x - len * 0.0, front.y, front.z);
      for (var j = 0; j < 10; j++) {
        final a0 = 2 * math.pi * j / 10, a1 = 2 * math.pi * (j + 1) / 10;
        _V at(double a) => _V(front.x - len * 0.07, front.y + rad * 0.24 * math.sin(a), front.z + rad * 0.24 * math.cos(a));
        tris.add(_Tri(tip, at(a1), at(a0), fwd, fwd, fwd, const Color(0xFFDDE3EA), bias: 0.003, shiny: 0.8));
      }
    } else {
      // Le cône de l'hélice, et le disque flou des pales qui tournent.
      final tip = _V(front.x + rad * 0.9, front.y, front.z);
      for (var j = 0; j < 12; j++) {
        _V at(int q) {
          final a = 2 * math.pi * q / 12;
          return _V(front.x, front.y + rad * 0.5 * math.sin(a), front.z + rad * 0.5 * math.cos(a));
        }

        final n0 = (at(j) - front).unit, n1 = (at(j + 1) - front).unit;
        tris.add(_Tri(tip, at(j + 1), at(j), fwd, n1, n0, livery.stripe, shiny: 0.8));
      }
      final pr = rad * (type.layout == EngineLayout.fourProps ? 2.5 : 2.8);
      final x = front.x + rad * 0.3;
      const q = 28;
      for (var j = 0; j < q; j++) {
        final a0 = 2 * math.pi * j / q, a1 = 2 * math.pi * (j + 1) / q;
        _V at(double r, double a) => _V(x, front.y + r * math.sin(a), front.z + r * math.cos(a));
        tris.add(_Tri(at(pr * 0.2, a0), at(pr, a0), at(pr, a1), fwd, fwd, fwd, const Color(0x2E26303C), twoSided: true, lit: false));
        tris.add(_Tri(at(pr * 0.2, a0), at(pr, a1), at(pr * 0.2, a1), fwd, fwd, fwd, const Color(0x2E26303C), twoSided: true, lit: false));
        // le bout des pales trace un cercle un peu plus marqué
        tris.add(_Tri(at(pr * 0.96, a0), at(pr, a0), at(pr, a1), fwd, fwd, fwd, const Color(0x5526303C), twoSided: true, lit: false));
      }
      final spin = _Spin(front.y, front.z, 1.0, blade: true);
      for (var b = 0; b < (type.layout == EngineLayout.fourProps ? 3 : 4); b++) {
        final a0 = 2 * math.pi * b / 3;
        _V at(double r, double a) => _V(x + 0.001, front.y + r * math.sin(a), front.z + r * math.cos(a));
        tris.add(_Tri(at(pr * 0.15, a0 - 0.08), at(pr * 0.98, a0 - 0.05), at(pr * 0.98, a0 + 0.05), fwd, fwd, fwd,
            const Color(0x6614181F), twoSided: true, lit: false, spin: spin));
      }
    }
  }

  void _pylon(_V top, _V bottom, double len) {
    final n = const _V(0, 0, 1);
    _quad(_V(bottom.x, bottom.y, bottom.z), _V(bottom.x - len, bottom.y, bottom.z), _V(top.x - len, top.y, top.z), _V(top.x, top.y, top.z),
        n, n, n, n, livery.body, twoSided: true);
  }

  Plane3D build() {
    final prop = type.hasPropellers;
    final rear = type.layout == EngineLayout.rearJets;
    // L'aile : basse sous le fuselage, ou haute (ATR 72).
    final wingY = type.highWing ? R * 0.78 : -R * 0.55;
    final span = L * (wide ? 0.5 : 0.47) * (prop ? 1.05 : 1);
    final chord = L * (prop ? 0.13 : 0.17);
    final xRoot = L * (prop ? 0.06 : 0.02);
    final sweep = prop ? L * 0.025 : L * (wide ? 0.17 : 0.13);
    final dihedral = type.highWing ? -L * 0.004 : L * (prop ? 0.02 : 0.035);
    _fuselage();
    _windows();
    _wingPair(
      xRoot: xRoot,
      chord: chord,
      span: span,
      sweep: sweep,
      y: wingY,
      dihedral: dihedral,
      taper: prop ? 0.5 : 0.3,
      thick: L * 0.007,
      zRoot: R * 0.7,
    );
    // L'empennage horizontal (sur la Caravelle, un peu plus haut).
    _wingPair(
      xRoot: -L * 0.42,
      chord: L * 0.075,
      span: L * (prop ? 0.16 : 0.17),
      sweep: prop ? L * 0.01 : L * 0.05,
      y: _yc(0.08) + (rear ? R * 0.45 : 0),
      dihedral: L * 0.01,
      taper: 0.45,
      thick: L * 0.004,
      zRoot: R * 0.3,
    );
    _fin();
    // Les moteurs
    final nRad = R * (prop ? 0.42 : (wide ? 0.62 : 0.5));
    final nLen = L * (prop ? 0.13 : (wide ? 0.13 : 0.11));
    _V under(double k) {
      final x = xRoot + chord / 2 - sweep * k + L * (prop ? 0.075 : 0.055);
      final y = wingY + dihedral * k + (type.highWing ? -nRad * 0.15 : -nRad * 0.95);
      return _V(x, y, span * k + R * 0.7 * (1 - k));
    }

    switch (type.layout) {
      case EngineLayout.twinProps:
      case EngineLayout.twinJets:
        for (final side in [1.0, -1.0]) {
          final f = under(prop ? 0.3 : 0.34);
          _nacelle(_V(f.x, f.y, side * f.z), nRad, nLen, prop: prop);
          if (!prop) _pylon(_V(f.x - nLen * 0.2, wingY + dihedral * 0.34, side * f.z), _V(f.x - nLen * 0.2, f.y + nRad * 0.7, side * f.z), nLen * 0.6);
        }
      case EngineLayout.fourProps:
      case EngineLayout.fourJets:
        for (final side in [1.0, -1.0]) {
          for (final k in [0.3, 0.6]) {
            final f = under(k);
            _nacelle(_V(f.x, f.y, side * f.z), nRad * (k > 0.5 ? 0.95 : 1), nLen, prop: prop);
            if (!prop) _pylon(_V(f.x - nLen * 0.2, wingY + dihedral * k, side * f.z), _V(f.x - nLen * 0.2, f.y + nRad * 0.7, side * f.z), nLen * 0.6);
          }
        }
      case EngineLayout.rearJets:
        for (final side in [1.0, -1.0]) {
          final x = -L * 0.2;
          _nacelle(_V(x, _yc(0.2) + R * 0.35, side * R * 1.55), R * 0.48, L * 0.12);
          _pylon(_V(x - L * 0.03, _yc(0.2) + R * 0.35, side * R * 0.9), _V(x - L * 0.03, _yc(0.2) + R * 0.35, side * R * 1.2), L * 0.05);
        }
      case EngineLayout.triJet:
        for (final side in [1.0, -1.0]) {
          final f = under(0.34);
          _nacelle(_V(f.x, f.y, side * f.z), nRad, nLen);
          _pylon(_V(f.x - nLen * 0.2, wingY + dihedral * 0.34, side * f.z), _V(f.x - nLen * 0.2, f.y + nRad * 0.7, side * f.z), nLen * 0.6);
        }
        // le troisième moteur, à la base de la dérive
        _nacelle(_V(-L * 0.33, _yc(0.12) + R * 1.15, 0), nRad * 0.92, nLen * 1.1);
    }
    return Plane3D._(type, tris, L);
  }
}
