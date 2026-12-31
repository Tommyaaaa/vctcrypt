/// Material 3 Expressive-inspired building blocks (v3.0.2).
///
/// Flutter 3.24 (Dart 3.5) predates the official M3 Expressive widget library,
/// so the app carries a small, dependency-free expressive layer: motion
/// curves/durations, an emphasised list item with a tonal leading avatar and
/// a compact section intro. They work with the stock Material 3 widgets and
/// every platform VCTCrypt ships.
library;

import 'package:flutter/material.dart';

/// Emphasised / spring-like motion curves (Material 3 Expressive easing).
const Curve expressiveStandard = Cubic(0.2, 0.0, 0.0, 1.0);
const Curve expressiveDecelerate = Cubic(0.05, 0.7, 0.1, 1.0);
const Curve expressiveAccelerate = Cubic(0.3, 0.0, 0.8, 0.15);

const Duration expressiveFast = Duration(milliseconds: 180);
const Duration expressiveMedium = Duration(milliseconds: 320);
const Duration expressiveSlow = Duration(milliseconds: 460);

/// M3 Expressive-style large radius (shape morphing friendly).
const double expressiveRadius = 28;

/// Route transition: fade-through with a gentle shared-axis slide and scale,
/// driven by the expressive decelerate curve.
class ExpressivePageTransitionsBuilder extends PageTransitionsBuilder {
  const ExpressivePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: expressiveDecelerate,
      reverseCurve: expressiveAccelerate,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.045, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

/// Compact page intro replacing the old large gradient hero card: a tonal
/// icon tile plus one explanatory line, so the encryption page stays calm
/// and does not repeat a giant VCTCrypt branding block.
class CompactIntro extends StatelessWidget {
  final IconData icon;
  final String text;

  const CompactIntro({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: scheme.secondaryContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(icon, size: 22, color: scheme.onSecondaryContainer),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Emphasised list item (M3 Expressive list-item shape): tonal rounded
/// leading avatar, clearer title hierarchy, generous touch target and a
/// pill-shaped selected state.
class ExpressiveListTile extends StatelessWidget {
  final Widget? leading;
  final Color? leadingBackground;
  final Widget? title;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool selected;

  const ExpressiveListTile({
    super.key,
    this.leading,
    this.leadingBackground,
    this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final radius = BorderRadius.circular(20);
    return Material(
      color: selected ? scheme.secondaryContainer : Colors.transparent,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              if (leading != null) ...[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: leadingBackground ?? scheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.center,
                  child: leading,
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (title != null)
                      DefaultTextStyle.merge(
                        style: theme.textTheme.titleSmall,
                        child: title!,
                      ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      DefaultTextStyle.merge(
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.35,
                        ),
                        child: subtitle!,
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Subtle press/hover scale wrapper used on tappable cards.
class ExpressiveScale extends StatefulWidget {
  final Widget child;
  final bool active;
  const ExpressiveScale({super.key, required this.child, this.active = false});

  @override
  State<ExpressiveScale> createState() => _ExpressiveScaleState();
}

class _ExpressiveScaleState extends State<ExpressiveScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final down = widget.active || _pressed;
    return AnimatedScale(
      scale: down ? 1.012 : 1.0,
      duration: expressiveFast,
      curve: expressiveDecelerate,
      child: Listener(
        onPointerDown: (_) => setState(() => _pressed = true),
        onPointerUp: (_) => setState(() => _pressed = false),
        onPointerCancel: (_) => setState(() => _pressed = false),
        child: widget.child,
      ),
    );
  }
}
