import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/chacha_colors.dart';

/// Une plaque de verre flouté qui laisse voir le ciel derrière elle.
class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.radius = 22,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
    this.tint = ChachaColors.glassFill,
    this.blur = 18,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final Color tint;
  final double blur;

  /// En vol, le flou derrière chaque panneau se recalcule à chaque image et coûte cher au téléphone :
  /// on le remplace par un verre teinté, presque pareil à l'œil.
  static bool cheap = false;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    if (cheap) {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: shape,
          color: const Color(0xDC0B2250),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              // Assez opaque pour qu'un nuage derrière ne passe jamais à travers le texte.
              Color.alphaBlend(Color.lerp(tint, Colors.white, 0.25)!, const Color(0xE60B2250)),
              Color.alphaBlend(tint, const Color(0xDC0B2250)),
              Color.alphaBlend(tint.withValues(alpha: tint.a * 0.6), const Color(0xD60B2250)),
            ],
          ),
          border: Border.all(color: ChachaColors.glassEdge, width: 1.2),
        ),
        child: Padding(padding: padding, child: child),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: const [BoxShadow(color: ChachaColors.glassShadow, blurRadius: 24, offset: Offset(0, 10))],
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: shape,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(tint, Colors.white, 0.25)!,
                  tint,
                  tint.withValues(alpha: tint.a * 0.6),
                ],
              ),
              border: Border.all(color: ChachaColors.glassEdge, width: 1.2),
            ),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// Un bouton en verre qui s'enfonce comme une goutte quand on appuie.
class GlassButton extends StatefulWidget {
  const GlassButton({
    super.key,
    required this.child,
    this.onTap,
    this.onPressChanged,
    this.radius = 22,
    this.padding = const EdgeInsets.symmetric(horizontal: 26, vertical: 16),
    this.tint = ChachaColors.glassFill,
  });

  final Widget child;
  final VoidCallback? onTap;

  /// Appelé à l'appui et au relâchement (bouton des gaz maintenu).
  final ValueChanged<bool>? onPressChanged;
  final double radius;
  final EdgeInsetsGeometry padding;
  final Color tint;

  @override
  State<GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<GlassButton> {
  bool _down = false;

  void _set(bool down) {
    if (_down == down) return;
    setState(() => _down = down);
    widget.onPressChanged?.call(down);
  }

  Widget _body() {
    final (colors, edge) = GamePanel.paletteFor(widget.tint);
    final depth = _down ? 1.0 : 4.0;
    final shape = BorderRadius.circular(widget.radius);
    return AnimatedPadding(
      duration: const Duration(milliseconds: 90),
      padding: EdgeInsets.only(top: 4 - depth),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: shape,
          color: edge,
          boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 8, offset: Offset(0, 4))],
        ),
        child: AnimatedPadding(
          duration: const Duration(milliseconds: 90),
          padding: EdgeInsets.only(bottom: depth),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: shape,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: _down ? [for (final c in colors) Color.lerp(c, Colors.white, 0.12)!] : colors,
              ),
              border: Border.all(color: const Color(0xF2FFFFFF), width: 2),
            ),
            child: Stack(
              children: [
                // Le reflet du dessus
                Positioned(
                  left: 8,
                  right: 8,
                  top: 2,
                  height: 10,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: shape,
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x55FFFFFF), Color(0x00FFFFFF)],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: widget.padding,
                  child: DefaultTextStyle.merge(
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                      shadows: [Shadow(color: Color(0x88001040), offset: Offset(0, 1.4))],
                    ),
                    child: IconTheme.merge(
                      data: const IconThemeData(
                        color: Colors.white,
                        shadows: [Shadow(color: Color(0x66001040), offset: Offset(0, 1.4))],
                      ),
                      child: widget.child,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null || widget.onPressChanged != null;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      // Le doigt posé suffit : un bouton maintenu (TURBO, ▲ ▼) ne lâche pas si le pouce glisse un peu.
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: enabled ? (_) => _set(true) : null,
        onPointerUp: enabled ? (_) => _set(false) : null,
        onPointerCancel: enabled ? (_) => _set(false) : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _down ? 0.93 : 1,
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOutBack,
            // Un bouton de jeu vif, en relief : une tranche sombre dessous, et il s'enfonce sous le doigt.
            child: _body(),
          ),
        ),
      ),
    );
  }
}

/// Un panneau de jeu vif et en relief : bleu franc éclairé par-dessus, bord blanc, tranche sombre dessous.
/// On le lit d'un coup d'œil, même sur un ciel clair.
class GamePanel extends StatelessWidget {
  const GamePanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(12, 7, 14, 8),
    this.radius = 18,
    this.colors = const [Color(0xFF4A9BFF), Color(0xFF2367E8), Color(0xFF1748C2)],
    this.edge = const Color(0xFF0B2A7E),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final List<Color> colors;
  final Color edge;

  /// Le rouge des moments de guerre.
  static const war = [Color(0xFFFF6B6B), Color(0xFFD62839), Color(0xFFA3132A)];
  static const warEdge = Color(0xFF5E0A16);

  static const blue = [Color(0xFF4A9BFF), Color(0xFF2367E8), Color(0xFF1748C2)];
  static const blueEdge = Color(0xFF0B2A7E);
  static const gold = [Color(0xFFFFD84A), Color(0xFFF5A800), Color(0xFFD98000)];
  static const goldEdge = Color(0xFF8A4E00);
  static const green = [Color(0xFF5FE08A), Color(0xFF22B45A), Color(0xFF128A40)];
  static const greenEdge = Color(0xFF0A4D24);

  /// Le blanc des bulles de paroles et des messages à lire : texte bleu nuit, sans ombre.
  static const white = [Color(0xFFFFFFFF), Color(0xFFF1F5FC), Color(0xFFDCE6F7)];
  static const whiteEdge = Color(0xFF8FA6C8);

  /// La couleur de jeu la plus proche d'une teinte : rouge, or, vert, ou le bleu par défaut.
  static (List<Color>, Color) paletteFor(Color tint) {
    final h = HSVColor.fromColor(tint);
    if (h.saturation < 0.3) return (blue, blueEdge);
    if (h.hue < 25 || h.hue > 330) return (war, warEdge);
    if (h.hue < 70) return (gold, goldEdge);
    if (h.hue < 175) return (green, greenEdge);
    return (blue, blueEdge);
  }

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        color: edge,
        boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 10, offset: Offset(0, 6))],
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 3.5),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: shape,
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors),
            border: Border.all(color: const Color(0xF2FFFFFF), width: 2),
          ),
          child: Stack(
            children: [
              // Le reflet du dessus, comme sur un bouton de jeu
              Positioned(
                left: 6,
                right: 6,
                top: 2,
                height: 12,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(radius),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x55FFFFFF), Color(0x00FFFFFF)],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: padding,
                child: DefaultTextStyle.merge(
                  style: const TextStyle(
                    shadows: [Shadow(color: Color(0x88001040), offset: Offset(0, 1.4))],
                  ),
                  child: child,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Un bouton rond de jeu, en relief : il s'enfonce sous le doigt.
class GameRoundButton extends StatefulWidget {
  const GameRoundButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 34,
    this.colors = const [Color(0xFFFFFFFF), Color(0xFFE3ECFA)],
    this.edge = const Color(0xFF8FA6C8),
    this.iconColor = const Color(0xFF1748C2),
    this.faint = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final List<Color> colors;
  final Color edge, iconColor;
  final bool faint;

  @override
  State<GameRoundButton> createState() => _GameRoundButtonState();
}

class _GameRoundButtonState extends State<GameRoundButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final depth = _down ? 1.0 : 3.5;
    return Opacity(
      opacity: widget.faint ? 0.55 : 1,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        onTap: widget.onTap,
        child: SizedBox(
          width: widget.size,
          height: widget.size + 3.5,
          child: Stack(
            children: [
              Positioned(
                top: 3.5,
                child: Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.edge,
                    boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 6, offset: Offset(0, 3))],
                  ),
                ),
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 90),
                top: 3.5 - depth,
                child: Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: widget.colors,
                    ),
                    border: Border.all(color: Colors.white, width: 1.6),
                  ),
                  child: Icon(widget.icon, color: widget.iconColor, size: widget.size * 0.55),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Une pastille ronde en relief avec une icône : le signe de qui parle, ou de ce qu'on gagne.
class GameBadge extends StatelessWidget {
  const GameBadge(
    this.icon, {
    super.key,
    this.color = Colors.white,
    this.ink = const Color(0xFF1748C2),
    this.size = 30,
  });

  final IconData icon;
  final Color color, ink;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color.lerp(color, Colors.white, 0.35)!, color],
      ),
      border: Border.all(color: Colors.white, width: size > 40 ? 2.5 : 1.8),
      boxShadow: [BoxShadow(color: Color.lerp(color, Colors.black, 0.55)!, offset: Offset(0, size > 40 ? 3 : 2))],
    ),
    child: Icon(icon, size: size * 0.56, color: ink),
  );
}
