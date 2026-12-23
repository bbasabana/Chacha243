import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'gpu.dart' as gpu;
import 'package:vector_math/vector_math.dart' as vm;

/// La matière d'un modèle : ses sommets, déjà dans la mémoire de la carte graphique.
class Maillage {
  Maillage(this.vb, this.ib, this.nv, this.ni, this.large, this.lo, this.hi);
  final gpu.DeviceBuffer vb, ib;
  final int nv, ni;
  final bool large;
  final vm.Vector3 lo, hi;
}

/// Un modèle chargé depuis assets/3d : ses parties par nom, et ses points utiles (moteurs, train, bout des ailes).
class Modele {
  Modele(this.parties, this.meta);
  final Map<String, Maillage> parties;
  final Map<String, dynamic> meta;
  Maillage operator [](String n) => parties[n]!;
}

/// Une petite image toujours tournée vers l'œil : un nuage, une lueur, une étincelle.
class Panneau {
  const Panneau(
    this.x,
    this.y,
    this.z,
    this.l,
    this.h, {
    this.u0 = 0,
    this.v0 = 0,
    this.u1 = 1,
    this.v1 = 1,
    this.r = 1,
    this.g = 1,
    this.b = 1,
    this.a = 1,
    this.e0 = 0,
    this.e1 = 0,
    this.e2 = 0,
    this.mode = 0,
    this.tourne = 0,
  });
  final double x, y, z, l, h, u0, v0, u1, v1, r, g, b, a, e0, e1, e2, mode, tourne;
}

/// La lumière d'une scène.
class Lumiere {
  vm.Vector3 soleil = vm.Vector3(-0.42, 0.62, 0.66)..normalize();
  double force = 1.0;
  vm.Vector3 couleur = vm.Vector3(1.0, 0.95, 0.86);
  vm.Vector3 haut = vm.Vector3(0.42, 0.58, 0.86);
  vm.Vector3 bas = vm.Vector3(0.34, 0.36, 0.40);
  vm.Vector3 brume = vm.Vector3(0.52, 0.70, 0.90);
  double loin = 4000;
}

/// Le moteur 3D du jeu : il dessine dans une image, que le jeu pose ensuite sous ses textes et ses effets.
///
/// Il s'appuie sur Flutter GPU. Quand un téléphone ne sait pas le faire, [charge] rend null et le jeu garde ses dessins.
class Moteur3D {
  Moteur3D._();

  static Moteur3D? instance;

  /// Pourquoi la 3D n'est pas là (pour les essais).
  static String? panne;

  late final gpu.RenderPipeline _solide, _nuage, _ciel, _sol;
  late final gpu.Texture _blanc;
  late gpu.HostBuffer _tampon;
  late final bool _lisse = gpu.gpuContext.doesSupportOffscreenMSAA;
  final _modeles = <String, Modele>{};
  final textures = <String, gpu.Texture>{};

  static Future<Moteur3D?> charge() async {
    if (instance != null || panne != null || kIsWeb) return instance;
    try {
      final lib = gpu.ShaderLibrary.fromAsset('assets/3d/ombrages.shaderbundle')!;
      final m = Moteur3D._();
      gpu.RenderPipeline p(String v, String f) => gpu.gpuContext.createRenderPipeline(lib[v]!, lib[f]!);
      m._solide = p('SolideV', 'SolideF');
      m._sol = p('SolideV', 'SolF');
      m._nuage = p('PlanV', 'NuageF');
      m._ciel = p('PlanV', 'CielF');
      m._blanc = m.texture(1, 1, ByteData(4)..setUint32(0, 0xFFFFFFFF));
      return instance = m;
    } catch (e) {
      panne = '$e';
      debugPrint('3D indisponible : $e');
      return null;
    }
  }

  gpu.Texture texture(int w, int h, ByteData rgba) => gpu.gpuContext.createTexture(
    gpu.StorageMode.hostVisible,
    w,
    h,
    enableRenderTargetUsage: false,
    coordinateSystem: gpu.TextureCoordinateSystem.uploadFromHost,
  )..overwrite(rgba);

  /// Une image du jeu (une photo, un nuage, une peinture d'avion) envoyée à la carte graphique.
  Future<gpu.Texture> depuisImage(ui.Image i, {bool droite = false}) async {
    final d = await i.toByteData(format: droite ? ui.ImageByteFormat.rawStraightRgba : ui.ImageByteFormat.rawRgba);
    return texture(i.width, i.height, d!);
  }

  Future<gpu.Texture> image(String nom, {bool droite = true, int? largeur}) async {
    final deja = textures[nom];
    if (deja != null) return deja;
    final d = await rootBundle.load('assets/3d/$nom');
    final c = await ui.instantiateImageCodec(
      d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes),
      targetWidth: largeur,
    );
    final i = (await c.getNextFrame()).image;
    final t = await depuisImage(i, droite: droite);
    i.dispose();
    return textures[nom] = t;
  }

  Modele? modeleOuNull(String nom) => _modeles[nom];

  Future<Modele> modele(String nom) async {
    final deja = _modeles[nom];
    if (deja != null) return deja;
    final d = await rootBundle.load('assets/3d/$nom.c3d');
    return _modeles[nom] = _lis(d);
  }

  Modele _lis(ByteData d) {
    final nj = d.getUint32(4, Endian.little);
    final h = jsonDecode(utf8.decode(d.buffer.asUint8List(d.offsetInBytes + 8, nj))) as Map<String, dynamic>;
    final base = 8 + nj;
    final parties = <String, Maillage>{};
    for (final p in h['parties'] as List) {
      final nv = p['nv'] as int, ni = p['ni'] as int, o = base + (p['o'] as int), large = p['large'] == true;
      double g(String k, int i) => (p[k][i] as num).toDouble();
      final v = Float32List(nv * 12);
      for (var i = 0; i < nv; i++) {
        final a = o + i * 18, q = i * 12;
        for (var c = 0; c < 3; c++) {
          v[q + c] = g('lo', c) + d.getUint16(a + c * 2, Endian.little) / 65535 * g('e', c);
          v[q + 3 + c] = d.getInt8(a + 6 + c) / 127;
        }
        for (var c = 0; c < 4; c++) {
          v[q + 6 + c] = d.getUint8(a + 9 + c) / 255;
        }
        v[q + 10] = g('ulo', 0) + d.getUint16(a + 14, Endian.little) / 65535 * g('ue', 0);
        v[q + 11] = g('ulo', 1) + d.getUint16(a + 16, Endian.little) / 65535 * g('ue', 1);
      }
      final t = ni * (large ? 4 : 2);
      final idx = ByteData(t + (4 - t % 4) % 4);
      idx.buffer.asUint8List().setRange(0, t, d.buffer.asUint8List(d.offsetInBytes + o + nv * 18, t));
      parties[p['nom'] as String] = maillage(v, idx, nv, ni, large);
    }
    return Modele(parties, (h['meta'] as Map?)?.cast<String, dynamic>() ?? const {});
  }

  Maillage maillage(Float32List v, ByteData idx, int nv, int ni, bool large) {
    final lo = vm.Vector3.all(1e9), hi = vm.Vector3.all(-1e9);
    for (var i = 0; i < nv; i++) {
      final p = vm.Vector3(v[i * 12], v[i * 12 + 1], v[i * 12 + 2]);
      vm.Vector3.min(lo, p, lo);
      vm.Vector3.max(hi, p, hi);
    }
    return Maillage(
      gpu.gpuContext.createDeviceBufferWithCopy(v.buffer.asByteData(v.offsetInBytes, v.lengthInBytes)),
      gpu.gpuContext.createDeviceBufferWithCopy(idx),
      nv,
      ni,
      large,
      lo,
      hi,
    );
  }

  // ------------------------------------------------------------------ une image

  /// Chaque lieu de la caméra (le jeu, une vue, la cabine) garde ses propres images : ils peuvent se dessiner ensemble.
  final _lieux = <String, _Lieu>{};
  late gpu.CommandBuffer _cmd;
  late gpu.RenderPass _passe;
  late gpu.Texture _sortie;
  late gpu.BufferView _cadre;
  double temps = 0;

  /// Le grain qui fait rouler les nuages.
  gpu.Texture? bruit;
  int appels = 0, triangles = 0;

  /// Commence une image de [w] × [h] points. [vue] est la matrice de la caméra, [oeil] sa place.
  void debut(int w, int h, vm.Matrix4 vue, vm.Vector3 oeil, Lumiere l, {String lieu = 'jeu'}) {
    final ici = _lieux[lieu] ??= _Lieu(gpu.gpuContext.createHostBuffer(blockLengthInBytes: 1 << 20));
    final sorties = ici.sorties;
    if (w != ici.w || h != ici.h) {
      sorties.clear();
      ici
        ..w = w
        ..h = h;
    }
    _tampon = ici.tampon;
    final f = gpu.gpuContext.defaultColorFormat;
    while (sorties.length < 3) {
      sorties.add((
        gpu.gpuContext.createTexture(gpu.StorageMode.devicePrivate, w, h, format: f),
        _lisse
            ? gpu.gpuContext.createTexture(
                gpu.StorageMode.deviceTransient,
                w,
                h,
                format: f,
                sampleCount: 4,
                enableShaderReadUsage: false,
              )
            : null,
        gpu.gpuContext.createTexture(
          gpu.StorageMode.deviceTransient,
          w,
          h,
          format: gpu.gpuContext.defaultDepthStencilFormat,
          sampleCount: _lisse ? 4 : 1,
          enableShaderReadUsage: false,
        ),
      ));
    }
    final (sortie, doux, profondeur) = sorties[ici.tour++ % 3];
    _sortie = sortie;
    _tampon.reset();
    _cmd = gpu.gpuContext.createCommandBuffer();
    _passe = _cmd.createRenderPass(
      gpu.RenderTarget.singleColor(
        doux != null
            ? gpu.ColorAttachment(
                texture: doux,
                resolveTexture: sortie,
                storeAction: gpu.StoreAction.multisampleResolve,
              )
            : gpu.ColorAttachment(texture: sortie),
        depthStencilAttachment: gpu.DepthStencilAttachment(texture: profondeur, depthClearValue: 1.0),
      ),
    );
    appels = triangles = 0;
    final c = Float32List(16 + 24)..setAll(0, vue.storage);
    void v4(int i, vm.Vector3 v, double w) => c.setAll(16 + i * 4, [v.x, v.y, v.z, w]);
    v4(0, oeil, temps);
    v4(1, l.soleil, l.force);
    v4(2, l.couleur, 0);
    v4(3, l.haut, 0);
    v4(4, l.bas, 0);
    v4(5, l.brume, l.loin);
    _cadre = _tampon.emplace(c.buffer.asByteData());
    _passe.setDepthCompareOperation(gpu.CompareFunction.lessEqual);
    // Les couleurs sortent déjà multipliées par leur transparence : sans ceci, les fondus et les bords des nuages noircissent.
    _passe.setColorBlendEquation(gpu.ColorBlendEquation());
    _passe.setColorBlendEnable(false);
    _passe.setDepthWriteEnable(true);
  }

  static final _doux = gpu.SamplerOptions(minFilter: gpu.MinMagFilter.linear, magFilter: gpu.MinMagFilter.linear);
  static final _repete = gpu.SamplerOptions(
    minFilter: gpu.MinMagFilter.linear,
    magFilter: gpu.MinMagFilter.linear,
    widthAddressMode: gpu.SamplerAddressMode.repeat,
    heightAddressMode: gpu.SamplerAddressMode.repeat,
  );

  void _lie(gpu.RenderPipeline p, gpu.Texture t, {bool repete = false}) {
    _passe.clearBindings();
    _passe.bindPipeline(p);
    _passe.bindUniform(p.vertexShader.getUniformSlot('Cadre'), _cadre);
    _passe.bindTexture(p.fragmentShader.getUniformSlot('image'), t, sampler: repete ? _repete : _doux);
  }

  /// Dessine un maillage. [voile] < 1 le rend transparent ; [lueur] l'éclaire de l'intérieur, [noirci] le brûle.
  void dessine(
    Maillage m,
    vm.Matrix4 modele, {
    gpu.Texture? image,
    vm.Vector3? teinte,
    double voile = 1,
    double lueur = 0,
    double noirci = 0,
    double brume = 0,
    double eclair = 0,
    bool repete = false,
    double? coupeX,
    double coupeSens = 1,
    double coupeLueur = 0,
    bool ombre = false,
  }) {
    if (voile <= 0.01) return;
    _lie(_solide, image ?? _blanc, repete: repete);
    _passe.bindUniform(_solide.fragmentShader.getUniformSlot('Cadre'), _cadre);
    final o = Float32List(28)..setAll(0, modele.storage);
    o.setAll(16, [teinte?.x ?? 1, teinte?.y ?? 1, teinte?.z ?? 1, voile, lueur, noirci, brume, eclair]);
    o.setAll(24, [coupeX ?? 0, coupeX == null ? 0 : coupeSens, coupeLueur, ombre ? 1 : 0]);
    final vue = _tampon.emplace(o.buffer.asByteData());
    _passe.bindUniform(_solide.vertexShader.getUniformSlot('Objet'), vue);
    _passe.bindUniform(_solide.fragmentShader.getUniformSlot('Objet'), vue);
    if (ombre) {
      _passe.setColorBlendEnable(true);
      _passe.setDepthWriteEnable(false);
    }
    _trace(m, voile < 1);
    if (ombre) {
      _passe.setColorBlendEnable(false);
      _passe.setDepthWriteEnable(true);
    }
  }

  void _trace(Maillage m, bool melange) {
    _passe.bindVertexBuffer(gpu.BufferView(m.vb, offsetInBytes: 0, lengthInBytes: m.vb.sizeInBytes), m.nv);
    _passe.bindIndexBuffer(
      gpu.BufferView(m.ib, offsetInBytes: 0, lengthInBytes: m.ib.sizeInBytes),
      m.large ? gpu.IndexType.int32 : gpu.IndexType.int16,
      m.ni,
    );
    if (melange) _passe.setColorBlendEnable(true);
    _passe.draw();
    if (melange) _passe.setColorBlendEnable(false);
    appels++;
    triangles += m.ni ~/ 3;
  }

  /// Un sol plat : [genre] 0 terre, herbe ou bitume, 1 eau, 2 forêt. Les sols se posent dans l'ordre, sans se battre
  /// entre eux : ils n'écrivent pas leur profondeur.
  /// Un fondu pour tout ce qu'on dessine : un lieu qui apparaît pendant qu'un autre s'en va.
  double fondu = 1;

  void sol(
    Maillage m,
    vm.Matrix4 modele,
    gpu.Texture grain,
    vm.Vector3 c1,
    vm.Vector3 c2, {
    double genre = 0,
    double defile = 0,
    double taille = 100,
    double contraste = 1,
    double voile = 1,
  }) {
    voile *= fondu;
    if (voile <= 0.01) return;
    _lie(_sol, grain, repete: true);
    _passe.bindUniform(_sol.fragmentShader.getUniformSlot('Cadre'), _cadre);
    final o = Float32List(28)..setAll(0, modele.storage);
    // Le grain se répète : on garde un défilement petit, pour rester précis sur tous les téléphones.
    o.setAll(16, [c1.x, c1.y, c1.z, voile, defile % (taille * 1000), genre, taille, temps % 1000]);
    o.setAll(24, [c2.x, c2.y, c2.z, contraste]);
    final vue = _tampon.emplace(o.buffer.asByteData());
    _passe.bindUniform(_sol.vertexShader.getUniformSlot('Objet'), vue);
    _passe.bindUniform(_sol.fragmentShader.getUniformSlot('Objet'), vue);
    _passe.setDepthWriteEnable(false);
    _trace(m, true);
    _passe.setDepthWriteEnable(true);
  }

  /// Le fond : le ciel et son soleil, sur tout l'écran.
  /// [horizon] : où le ciel s'arrête, du haut (0) au bas (1) de l'image.
  void ciel(List<double> couleurs, {double horizon = 1}) {
    const v = [-1.0, 1.0, 0.0, 0.0, 1.0, 1.0, 1.0, 0.0, -1.0, -1.0, 0.0, 1.0, 1.0, -1.0, 1.0, 1.0];
    final f = Float32List(4 * 13);
    var i = 0;
    for (final k in const [0, 1, 2, 3]) {
      f.setAll(i, [v[k * 4], v[k * 4 + 1], 0.9999, v[k * 4 + 2], v[k * 4 + 3]]);
      i += 13;
    }
    // Le fond se place directement sur l'écran : une caméra neutre rien que pour lui.
    final neutre = Float32List(40)..setAll(0, vm.Matrix4.identity().storage);
    _passe.clearBindings();
    _passe.bindPipeline(_ciel);
    _passe.bindUniform(_ciel.vertexShader.getUniformSlot('Cadre'), _tampon.emplace(neutre.buffer.asByteData()));
    _passe.bindUniform(
      _ciel.fragmentShader.getUniformSlot('Ciel'),
      _tampon.emplace((Float32List.fromList(couleurs)..[23] = horizon).buffer.asByteData()),
    );
    _passe.bindTexture(_ciel.fragmentShader.getUniformSlot('image'), _blanc, sampler: _doux);
    _passe.setDepthWriteEnable(false);
    _passe.bindVertexBuffer(_tampon.emplace(f.buffer.asByteData()), 4);
    _passe.bindIndexBuffer(gpu.BufferView(_carres, offsetInBytes: 0, lengthInBytes: _carres.sizeInBytes), gpu.IndexType.int16, 6);
    _passe.draw();
    _passe.setDepthWriteEnable(true);
    appels++;
  }

  /// Dessine des panneaux du plus loin au plus proche. [plus] les ajoute à la lumière (feu, éclairs).
  static const _maxPanneaux = 6000;

  /// Les deux triangles de chaque panneau. Il faut toujours lier des indices : sinon la carte garde ceux du modèle d'avant.
  late final _carres = () {
    final d = Uint16List(_maxPanneaux * 6);
    for (var i = 0; i < _maxPanneaux; i++) {
      d.setAll(i * 6, [i * 4, i * 4 + 1, i * 4 + 2, i * 4 + 2, i * 4 + 1, i * 4 + 3]);
    }
    return gpu.gpuContext.createDeviceBufferWithCopy(d.buffer.asByteData());
  }();

  void panneaux(List<Panneau> l, {gpu.Texture? image, bool profondeur = true}) {
    if (l.isEmpty) return;
    if (l.length > _maxPanneaux) l = l.sublist(l.length - _maxPanneaux);
    final f = Float32List(l.length * 4 * 13);
    var i = 0;
    for (final p in l) {
      final c = math.cos(p.tourne), s = math.sin(p.tourne);
      final w = p.l / 2, h = p.h / 2;
      void pt(double a, double b, double u, double v) {
        f[i++] = p.x + a * w * c - b * h * s;
        f[i++] = p.y + a * w * s + b * h * c;
        f[i++] = p.z;
        f[i++] = u;
        f[i++] = v;
        f[i++] = p.r;
        f[i++] = p.g;
        f[i++] = p.b;
        f[i++] = p.a;
        f[i++] = p.e0;
        f[i++] = p.e1;
        f[i++] = p.e2;
        f[i++] = p.mode;
      }

      pt(-1, 1, p.u0, p.v0);
      pt(1, 1, p.u1, p.v0);
      pt(-1, -1, p.u0, p.v1);
      pt(1, -1, p.u1, p.v1);
    }
    _lie(_nuage, image ?? _blanc);
    _passe.bindUniform(_nuage.fragmentShader.getUniformSlot('Cadre'), _cadre);
    _passe.bindTexture(_nuage.fragmentShader.getUniformSlot('bruit'), bruit ?? _blanc, sampler: _repete);
    _passe.setColorBlendEnable(true);
    _passe.setDepthWriteEnable(false);
    if (!profondeur) _passe.setDepthCompareOperation(gpu.CompareFunction.always);
    _passe.bindVertexBuffer(_tampon.emplace(f.buffer.asByteData()), l.length * 4);
    _passe.bindIndexBuffer(gpu.BufferView(_carres, offsetInBytes: 0, lengthInBytes: _carres.sizeInBytes), gpu.IndexType.int16, l.length * 6);
    _passe.draw();
    _passe.setDepthCompareOperation(gpu.CompareFunction.lessEqual);
    _passe.setDepthWriteEnable(true);
    _passe.setColorBlendEnable(false);
    appels++;
    triangles += l.length * 2;
  }

  ui.Image fin() {
    _cmd.submit();
    return _sortie.asImage();
  }
}

class _Lieu {
  _Lieu(this.tampon);
  final gpu.HostBuffer tampon;
  final sorties = <(gpu.Texture, gpu.Texture?, gpu.Texture)>[];
  int tour = 0, w = 0, h = 0;
}

/// Une image de la carte graphique, pour les fichiers qui ne connaissent pas flutter_gpu.
typedef Image3D = gpu.Texture;

/// La caméra du vol : le plan du jeu (z = 0) tombe exactement sur l'écran. Les objets y gardent la place que le jeu
/// leur donne, au point près ; ce qui est devant ou derrière glisse avec la profondeur.
/// [cadre] : la partie de la scène à montrer (gauche, bas, droite, haut), quand le jeu zoome.
(vm.Matrix4, vm.Vector3) cameraDuJeu(
  double w,
  double h, {
  double ex = 0.42,
  double ey = 0.62,
  double recul = 1.7,
  (double, double, double, double)? cadre,
}) {
  final (x0, y0, x1, y1) = cadre ?? (0.0, 0.0, w, h);
  final e = vm.Vector3(w * ex, h * ey, h * recul), n = h * recul * 0.12, f = h * 420, k = n / e.z;
  final l = (x0 - e.x) * k, r = (x1 - e.x) * k, b = (y0 - e.y) * k, t = (y1 - e.y) * k;
  final p = vm.Matrix4.zero()
    ..setEntry(0, 0, 2 * n / (r - l))
    ..setEntry(0, 2, (r + l) / (r - l))
    ..setEntry(1, 1, 2 * n / (t - b))
    ..setEntry(1, 2, (t + b) / (t - b))
    ..setEntry(2, 2, -f / (f - n))
    ..setEntry(2, 3, -f * n / (f - n))
    ..setEntry(3, 2, -1);
  return (p * vm.Matrix4.translation(-e) as vm.Matrix4, e);
}

/// Une caméra libre, pour les changements de plan.
vm.Matrix4 cameraLibre(
  vm.Vector3 oeil,
  vm.Vector3 vers,
  double angle,
  double rapport, {
  double pres = 1,
  double loin = 20000,
}) {
  final v = vm.makeViewMatrix(oeil, vers, vm.Vector3(0, 1, 0)), t = 1 / math.tan(angle / 2);
  final p = vm.Matrix4.zero()
    ..setEntry(0, 0, t / rapport)
    ..setEntry(1, 1, t)
    ..setEntry(2, 2, -loin / (loin - pres))
    ..setEntry(2, 3, -loin * pres / (loin - pres))
    ..setEntry(3, 2, -1);
  return p * v as vm.Matrix4;
}
