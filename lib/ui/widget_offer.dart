import 'package:flutter/material.dart';

import '../game/screen_widget.dart';
import 'soft_dialog.dart';

/// Après le premier vol, le jeu propose une seule fois de poser son widget sur l'écran d'accueil (Android).
/// C'est Android qui demande ensuite l'accord du joueur : le jeu ne pose jamais rien tout seul.
/// Vrai si la carte s'est affichée.
Future<bool> offerHomeWidget(BuildContext context, {required double year}) async {
  if (!await ScreenWidget.offerDue() || !context.mounted) return false;
  await ScreenWidget.offered();
  if (!context.mounted) return false;
  if (await showWidgetOffer(context, year: year) && context.mounted) await addHomeWidget(context);
  return true;
}

/// La carte qui propose le widget : « Plus tard » ou « Oui, l'ajouter ».
Future<bool> showWidgetOffer(BuildContext context, {required double year}) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (ctx) => SoftDialog(
      title: 'Ton avion sur l\'écran d\'accueil',
      actions: [
        SoftButton('Plus tard', quiet: true, onTap: () => Navigator.pop(ctx, false)),
        SoftButton('Oui, l\'ajouter', onTap: () => Navigator.pop(ctx, true)),
      ],
      children: [
        const Text(
          'Mets Chacha 243 sur ton écran d\'accueil : tu vois l\'année où tu es arrivé, '
          'et tu reprends le vol d\'un seul geste.',
          style: TextStyle(color: Colors.white, fontSize: 15, height: 1.35),
        ),
        const SizedBox(height: 14),
        WidgetPreview(year: year),
        const SizedBox(height: 10),
        const Text(
          'Tu pourras aussi l\'ajouter plus tard, depuis le menu « Parcours ».',
          style: TextStyle(color: Colors.white60, fontSize: 13),
        ),
      ],
    ),
  );
  return yes == true;
}

/// Pose le widget : Android affiche sa fenêtre « Ajouter à l'écran d'accueil ». Si le téléphone ne sait pas
/// le faire, on explique comment le poser à la main.
Future<void> addHomeWidget(BuildContext context) async {
  if (await ScreenWidget.canPin()) return ScreenWidget.pin();
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (ctx) => SoftDialog(
      title: 'Ajouter le widget à la main',
      actions: [SoftButton('Compris', onTap: () => Navigator.pop(ctx))],
      children: const [
        _Step(1, 'Sors du jeu et reste appuyé sur un endroit vide de ton écran d\'accueil.'),
        _Step(2, 'Touche « Widgets ».'),
        _Step(3, 'Cherche Chacha 243, puis fais glisser le widget sur ton écran.'),
      ],
    ),
  );
}

class _Step extends StatelessWidget {
  const _Step(this.n, this.text);

  final int n;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: Color(0xFFCE1021), shape: BoxShape.circle),
          child: Text(
            '$n',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.3)),
        ),
      ],
    ),
  );
}

/// Le widget tel qu'il apparaîtra sur l'écran d'accueil (le même dessin que celui d'Android).
class WidgetPreview extends StatelessWidget {
  const WidgetPreview({super.key, required this.year});

  final double year;

  @override
  Widget build(BuildContext context) {
    final y = year.floor().clamp(1960, 2027);
    final pct = ((year - 1960) / 67).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xF2FFFFFF), width: 2),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF4A9BFF), Color(0xFF2367E8), Color(0xFF1748C2)],
        ),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset('assets/share/icone.png', width: 48, height: 48),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Chacha243 · ton vol',
                  style: TextStyle(color: Color(0xE6FFFFFF), fontSize: 12, fontWeight: FontWeight.w800),
                ),
                Text(
                  '$y',
                  style: const TextStyle(
                    color: Color(0xFFFFD233),
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 3),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: pct,
                    minHeight: 7,
                    backgroundColor: const Color(0x550B2A7E),
                    color: const Color(0xFFFFC21A),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white, width: 1.5),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFE066), Color(0xFFF0A000)],
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.play_arrow_rounded, color: Color(0xFF3A2200), size: 18),
                Text(
                  'Jouer',
                  style: TextStyle(color: Color(0xFF3A2200), fontSize: 14, fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
