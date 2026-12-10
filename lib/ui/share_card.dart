import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../app_state.dart';
import '../data/eras.dart';
import '../game/scenery.dart';
import '../game/telemetry.dart';
import '../painting/aircraft_painter.dart';
import '../theme/chacha_colors.dart';
import 'about_screen.dart';
import 'glass.dart';
import 'soft_dialog.dart';

/// Ce qu'on partage : une invitation à jouer, ou le résultat d'un vol.
class ShareInfo {
  const ShareInfo.invite() : result = false, win = false, year = 0, score = 0, seconds = 0, medals = 0;

  const ShareInfo.flight({
    required this.win,
    required this.year,
    required this.score,
    required this.seconds,
    required this.medals,
  }) : result = true;

  /// Vrai pour le résultat d'un vol, faux pour une invitation.
  final bool result;
  final bool win;
  final int year, score, medals;
  final double seconds;
}

const _site = 'https://chacha243.app';

String _spaced(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ' ');

String _duration(double s) {
  final m = (s / 60).floor();
  return m >= 60 ? '${m ~/ 60} h ${(m % 60).toString().padLeft(2, '0')}' : '$m min';
}

String _number(String n) => n.length == 6 ? '${n.substring(0, 3)} ${n.substring(3)}' : n;

/// Le texte qui part avec l'image : le lien du jeu dans le magasin du téléphone (Google Play, ou l'App Store
/// sur iPhone) et celui du site. Tant que l'App Store n'a pas de lien, l'iPhone envoie vers le site.
String shareText(ShareInfo i, {String? number}) {
  final String head;
  if (!i.result) {
    head =
        "✈️🇨🇩 Viens jouer à Chacha 243 avec moi ! Tu pilotes l'avion du Congo du 30 juin 1960, jour de "
        "l'Indépendance, jusqu'en 2027, et tu revis l'histoire du pays."
        '${number == null ? '' : '\nMon numéro de pilote pour un duel : ${_number(number)}'}';
  } else if (i.win) {
    head =
        "🏆 Mission accomplie ! J'ai piloté l'avion du Congo jusqu'à Kinshasa, le 30 juin 2027, avec "
        '${_spaced(i.score)} points sur Chacha 243 🇨🇩✈️\nEt toi, tu peux faire mieux ?';
  } else {
    head =
        "✈️ J'ai piloté l'avion du Congo jusqu'en ${i.year} sur Chacha 243, avec ${_spaced(i.score)} points 🇨🇩\n"
        'Qui ira plus loin que moi ?';
  }
  final store = AboutScreen.storeUrl;
  return [
    head,
    '',
    store.isNotEmpty ? "📲 Télécharge le jeu, c'est gratuit :\n$store" : "📲 Télécharge le jeu, c'est gratuit :",
    '🌐 $_site',
  ].join('\n');
}

const _w = 1080.0, _h = 1350.0;

/// La police de l'image : celle du téléphone ; les tests d'images en donnent une.
@visibleForTesting
String? shareCardFont;

/// L'image à partager, au format des réseaux (1080 × 1350) : le ciel de l'accueil, la bande du drapeau,
/// l'avion du pilote, sa photo et son résultat.
Future<Uint8List> drawShareCard(ShareInfo i, {String? number}) async {
  final icon = await _asset('assets/share/icone.png');
  final photoBytes = pilotPhoto.value;
  ui.Image? photo;
  if (photoBytes != null) {
    try {
      photo = await _decode(photoBytes);
    } catch (_) {}
  }
  final rec = ui.PictureRecorder();
  const rect = Rect.fromLTWH(0, 0, _w, _h);
  final c = Canvas(rec, rect);

  // Le ciel, ses rayons et ses nuages
  c.drawRect(
    rect,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [ChachaColors.skyLight, ChachaColors.sky, ChachaColors.skyDeep],
        stops: [0, 0.55, 1],
      ).createShader(rect),
  );
  const sun = Offset(_w / 2, _h * 0.3);
  final rays = Path();
  for (var k = 0; k < 28; k += 2) {
    final a0 = 2 * math.pi * k / 28, a1 = 2 * math.pi * (k + 1) / 28;
    rays
      ..moveTo(sun.dx, sun.dy)
      ..lineTo(sun.dx + 3000 * math.cos(a0), sun.dy + 3000 * math.sin(a0))
      ..lineTo(sun.dx + 3000 * math.cos(a1), sun.dy + 3000 * math.sin(a1))
      ..close();
  }
  c.drawPath(rays, Paint()..color = const Color(0x14FFFFFF));
  c.drawCircle(
    sun,
    560,
    Paint()
      ..shader = const RadialGradient(
        colors: [Color(0x66EAF6FF), Color(0x00EAF6FF)],
      ).createShader(Rect.fromCircle(center: sun, radius: 560)),
  );
  for (final (x, y, r) in [(0.07, 0.45, 58.0), (0.93, 0.09, 44.0), (0.02, 1.0, 52.0), (1.0, 0.99, 50.0)]) {
    Scenery.cloud(c, Offset(_w * x, _h * y), r);
  }

  // La bande du drapeau, qui monte vers la droite, et l'avion posé dessus
  const a = Offset(-120, _h * 0.79), b = Offset(_w + 120, _h * 0.5);
  for (final (col, wd) in [(ChachaColors.yellow, 160.0), (ChachaColors.red, 112.0)]) {
    c.drawLine(
      a,
      b,
      Paint()
        ..color = col
        ..strokeWidth = wd,
    );
  }
  c.drawLine(
    a + const Offset(0, -30),
    b + const Offset(0, -30),
    Paint()
      ..color = const Color(0x2EFFFFFF)
      ..strokeWidth = 16,
  );
  final angle = math.atan2(b.dy - a.dy, b.dx - a.dx);
  const len = _w * 0.56;
  final px = _w * 0.66;
  final py = a.dy + (b.dy - a.dy) * ((px - a.dx) / (b.dx - a.dx)) - 46;
  c.save();
  c.translate(px, py);
  c.rotate(angle);
  c.translate(-len / 2, -len / 4);
  final era = i.result ? i.year.toDouble().clamp(1960.0, 2025.0) : 2025.0;
  AircraftPainter.paint(c, const Size(len, len / 2), selectedAircraft.value, airlineAt(era).livery);
  c.restore();

  // En haut : l'icône et le nom du jeu, puis l'étiquette
  final brand = _tp(
    'Chacha ',
    80,
    Colors.white,
    more: const TextSpan(
      text: '243',
      style: TextStyle(color: ChachaColors.yellow),
    ),
  );
  const iconSize = 112.0;
  final bx = (_w - (iconSize + 26 + brand.width)) / 2;
  if (icon != null) {
    final dst = Rect.fromLTWH(bx, 58, iconSize, iconSize);
    c.save();
    c.clipRRect(RRect.fromRectAndRadius(dst, const Radius.circular(26)));
    _cover(c, icon, dst);
    c.restore();
  }
  brand.paint(c, Offset(bx + iconSize + 26, 58 + (iconSize - brand.height) / 2));

  final tag = !i.result
      ? 'INVITATION'
      : i.win
      ? 'MISSION ACCOMPLIE'
      : 'MON VOL';
  final tagText = _tp(tag, 40, ChachaColors.ink, shadow: false, spacing: 2);
  final tagRect = Rect.fromCenter(center: const Offset(_w / 2, 236), width: tagText.width + 70, height: 70);
  c.drawRRect(RRect.fromRectAndRadius(tagRect, const Radius.circular(35)), Paint()..color = ChachaColors.yellow);
  tagText.paint(c, Offset(tagRect.left + 35, tagRect.center.dy - tagText.height / 2));

  // Le grand titre
  if (!i.result) {
    _center(c, _tp("Pilote l'avion", 104, Colors.white), 300);
    _center(c, _tp('du Congo', 132, ChachaColors.yellow), 410);
    _center(c, _tp('de 1960 à 2027', 52, Colors.white, weight: FontWeight.w800), 560);
  } else if (i.win) {
    _center(c, _tp('Arrivé à Kinshasa', 96, Colors.white), 300);
    _center(c, _tp('30 juin 2027', 128, ChachaColors.yellow), 410);
  } else {
    _center(c, _tp("J'ai piloté jusqu'en", 84, Colors.white), 300);
    _center(c, _tp('${i.year}', 214, ChachaColors.yellow), 380);
  }

  // Le pilote : sa photo, son nom, et son résultat (ou son invitation)
  const panel = Rect.fromLTRB(70, 930, _w - 70, 1180);
  c.drawRRect(
    RRect.fromRectAndRadius(panel.shift(const Offset(0, 12)), const Radius.circular(48)),
    Paint()
      ..color = const Color(0x40001A5A)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
  );
  c.drawRRect(RRect.fromRectAndRadius(panel, const Radius.circular(48)), Paint()..color = const Color(0xE00A2A66));
  c.drawRRect(
    RRect.fromRectAndRadius(panel, const Radius.circular(48)),
    Paint()
      ..color = const Color(0x55FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3,
  );
  final face = Offset(panel.left + 130, panel.center.dy);
  c.drawCircle(face, 92, Paint()..color = ChachaColors.yellow);
  c.drawCircle(face, 84, Paint()..color = ChachaColors.night);
  if (photo != null) {
    final dst = Rect.fromCircle(center: face, radius: 84);
    c.save();
    c.clipPath(Path()..addOval(dst));
    _cover(c, photo, dst);
    c.restore();
  } else {
    // Sans photo : la silhouette du pilote, tirée des icônes du jeu.
    final p = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(Icons.person_rounded.codePoint),
        style: TextStyle(fontFamily: Icons.person_rounded.fontFamily, fontSize: 110, color: Colors.white),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    p.paint(c, face - Offset(p.width / 2, p.height / 2));
  }
  final name = pilotName.value?.trim() ?? '';
  const textX = 300.0, textW = _w - 70 - 40 - textX;
  final who = _tp(
    name.isEmpty ? 'PILOPILO' : 'PILOPILO ${name.toUpperCase()}',
    38,
    ChachaColors.yellow,
    shadow: false,
    spacing: 1.5,
    maxW: textW,
    align: TextAlign.left,
    lines: 1,
  );
  who.paint(c, Offset(textX, panel.top + 34));
  if (i.result) {
    final stats = [(_spaced(i.score), 'points'), (_duration(i.seconds), 'de vol'), ('${i.medals}', 'médaillons')];
    // Les points prennent la plus large colonne : un grand score ne touche jamais le temps de vol.
    const cols = [0.0, 0.43, 0.76, 1.0];
    for (var k = 0; k < stats.length; k++) {
      final x = textX + cols[k] * textW;
      _tp(
        stats[k].$1,
        50,
        Colors.white,
        shadow: false,
        maxW: (cols[k + 1] - cols[k]) * textW - 14,
        align: TextAlign.left,
        lines: 1,
      ).paint(c, Offset(x, panel.top + 96));
      _tp(
        stats[k].$2,
        30,
        const Color(0xCCFFFFFF),
        weight: FontWeight.w700,
        shadow: false,
        align: TextAlign.left,
      ).paint(c, Offset(x, panel.top + 166));
    }
  } else {
    _tp(
      'Viens me défier !',
      62,
      Colors.white,
      shadow: false,
      maxW: textW,
      align: TextAlign.left,
      lines: 1,
    ).paint(c, Offset(textX, panel.top + 92));
    _tp(
      number == null ? 'On joue en duel, même à distance' : 'Mon numéro de duel : ${_number(number)}',
      34,
      const Color(0xDDFFFFFF),
      weight: FontWeight.w700,
      shadow: false,
      maxW: textW,
      align: TextAlign.left,
      lines: 1,
    ).paint(c, Offset(textX, panel.top + 172));
  }

  // En bas : l'appel et l'adresse
  _center(
    c,
    _tp(i.result ? 'Et toi, tu iras plus loin ?' : "Télécharge le jeu, c'est gratuit !", 52, Colors.white),
    1206,
  );
  _center(
    c,
    _tp('${AboutScreen.storeName} · chacha243.app', 38, const Color(0xFFE8F2FF), weight: FontWeight.w700),
    1278,
  );

  final img = await rec.endRecording().toImage(_w.toInt(), _h.toInt());
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

TextPainter _tp(
  String s,
  double size,
  Color color, {
  FontWeight weight = FontWeight.w900,
  bool shadow = true,
  double spacing = 0,
  double? maxW,
  TextAlign align = TextAlign.center,
  int lines = 2,
  InlineSpan? more,
}) {
  return TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(
        fontFamily: shareCardFont,
        color: color,
        fontSize: size,
        fontWeight: weight,
        height: 1.05,
        letterSpacing: spacing,
        shadows: shadow ? const [Shadow(color: Color(0x40001A5A), blurRadius: 14, offset: Offset(0, 4))] : null,
      ),
      children: more == null ? null : [more],
    ),
    textDirection: TextDirection.ltr,
    textAlign: align,
    maxLines: lines,
    ellipsis: '…',
  )..layout(maxWidth: maxW ?? _w - 120);
}

void _center(Canvas c, TextPainter t, double y) => t.paint(c, Offset((_w - t.width) / 2, y));

Future<ui.Image> _decode(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  return (await codec.getNextFrame()).image;
}

Future<ui.Image?> _asset(String path) async {
  try {
    return await _decode((await rootBundle.load(path)).buffer.asUint8List());
  } catch (_) {
    return null;
  }
}

/// L'image remplit [dst] sans se déformer, coupée au centre.
void _cover(Canvas c, ui.Image img, Rect dst) {
  final s = math.min(img.width, img.height).toDouble();
  final src = Rect.fromLTWH((img.width - s) / 2, (img.height - s) / 2, s, s);
  c.drawImageRect(img, src, dst, Paint()..filterQuality = FilterQuality.high);
}

/// Montre l'image qui va partir, puis l'envoie avec son texte vers WhatsApp, Facebook, TikTok…
Future<void> showShare(BuildContext context, ShareInfo info) => showGeneralDialog<void>(
  context: context,
  barrierDismissible: true,
  barrierLabel: 'Fermer',
  barrierColor: const Color(0xB3000814),
  transitionDuration: const Duration(milliseconds: 340),
  pageBuilder: (_, _, _) => _ShareSheet(info),
  transitionBuilder: (_, a, _, child) => FadeTransition(
    opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
    child: ScaleTransition(
      scale: Tween(begin: 0.9, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)),
      child: child,
    ),
  ),
);

class _ShareSheet extends StatefulWidget {
  const _ShareSheet(this.info);

  final ShareInfo info;

  @override
  State<_ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends State<_ShareSheet> {
  Uint8List? _png;
  String? _no;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  Future<void> _prepare() async {
    // L'invitation donne le numéro de duel du pilote (jamais son code secret).
    if (!widget.info.result) _no = await Telemetry.pilotNumber();
    final png = await drawShareCard(widget.info, number: _no);
    if (mounted) setState(() => _png = png);
  }

  Future<void> _share() async {
    final png = _png;
    if (png == null || _sending) return;
    setState(() => _sending = true);
    final box = context.findRenderObject() as RenderBox?;
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: shareText(widget.info, number: _no),
          files: [XFile.fromData(png, mimeType: 'image/png', name: 'chacha243.png')],
          fileNameOverrides: const ['chacha243.png'],
          sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (_) {}
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.info;
    final size = MediaQuery.sizeOf(context);
    final h = math.min(size.height * 0.9 - 36, 460.0);
    final title = !info.result
        ? 'Invite un ami'
        : info.win
        ? 'Partage ta victoire !'
        : 'Partage ton vol';
    final sub = !info.result
        ? "L'image, ton numéro de duel et le lien du jeu partent ensemble."
        : "L'image et le lien du jeu partent ensemble : tes amis voient jusqu'où tu es allé.";
    return Center(
      child: Material(
        type: MaterialType.transparency,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: math.min(size.width - 24, 640)),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF16336F), ChachaColors.night],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
              boxShadow: const [BoxShadow(color: Color(0x66000814), blurRadius: 30, offset: Offset(0, 12))],
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // L'image arrive en sautant un peu, une fois dessinée.
                  SizedBox(
                    height: h,
                    width: h * 0.8,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 420),
                      switchInCurve: Curves.easeOutBack,
                      transitionBuilder: (child, a) => FadeTransition(
                        opacity: a,
                        child: ScaleTransition(scale: Tween(begin: 0.85, end: 1.0).animate(a), child: child),
                      ),
                      child: _png == null
                          ? const Center(
                              key: ValueKey('wait'),
                              child: CircularProgressIndicator(color: ChachaColors.yellow, strokeWidth: 3),
                            )
                          : DecoratedBox(
                              key: const ValueKey('card'),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: const [
                                  BoxShadow(color: Color(0x80000814), blurRadius: 22, offset: Offset(0, 10)),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(18),
                                child: Image.memory(_png!, fit: BoxFit.cover, gaplessPlayback: true),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Flexible(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 6),
                        Text(sub, style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontSize: 13.5)),
                        const SizedBox(height: 10),
                        const Row(
                          children: [
                            _App(Icons.chat_rounded, Color(0xFF25D366)),
                            _App(Icons.facebook_rounded, Color(0xFF1877F2)),
                            _App(Icons.music_note_rounded, Color(0xFF111111)),
                            _App(Icons.camera_alt_rounded, Color(0xFFE1306C)),
                          ],
                        ),
                        const SizedBox(height: 16),
                        AnimatedOpacity(
                          duration: const Duration(milliseconds: 250),
                          opacity: _png == null ? 0.5 : 1,
                          child: GlassButton(
                            onTap: _share,
                            tint: const Color(0xFFCE1021),
                            radius: 999,
                            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.share_rounded, color: Colors.white, size: 19),
                                const SizedBox(width: 8),
                                Text(
                                  info.result ? 'Partager' : 'Inviter',
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        SoftButton('Fermer', quiet: true, onTap: () => Navigator.of(context).pop()),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Une petite pastille d'application, pour dire où l'image peut partir.
class _App extends StatelessWidget {
  const _App(this.icon, this.color);

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 1.5),
      ),
      child: Icon(icon, color: Colors.white, size: 17),
    );
  }
}
