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

/// Destination model for the floating bottom bar.
class ExpressiveNavDestination {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  const ExpressiveNavDestination({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });
}

/// M3 Expressive floating bottom navigation bar: an elevated, fully rounded
/// pill that floats over the bottom edge, with a shape-morphing active
/// indicator and expressive motion. Used on phones and typical desktop/web
/// windows; ultra-wide windows keep the adaptive rail.
class ExpressiveFloatingNavBar extends StatelessWidget {
  final List<ExpressiveNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final double maxWidth;

  const ExpressiveFloatingNavBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    this.maxWidth = 620,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(38),
              border: Border.all(
                color: scheme.outlineVariant.withOpacity(dark ? 0.35 : 0.55),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(dark ? 0.45 : 0.16),
                  blurRadius: 28,
                  spreadRadius: 0,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: scheme.primary.withOpacity(dark ? 0.10 : 0.12),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                for (var i = 0; i < destinations.length; i++)
                  Expanded(
                    child: _FloatingNavItem(
                      destination: destinations[i],
                      selected: i == selectedIndex,
                      onTap: () => onSelected(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingNavItem extends StatelessWidget {
  final ExpressiveNavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  const _FloatingNavItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = selected ? scheme.onPrimary : scheme.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(32),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(32),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: expressiveMedium,
                  curve: expressiveDecelerate,
                  width: selected ? 58 : 44,
                  height: 32,
                  decoration: BoxDecoration(
                    color: selected ? scheme.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: selected
                        ? [
                            BoxShadow(
                              color: scheme.primary.withOpacity(0.35),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: AnimatedScale(
                    scale: selected ? 1.08 : 1.0,
                    duration: expressiveFast,
                    curve: expressiveDecelerate,
                    child: Icon(
                      selected ? destination.selectedIcon : destination.icon,
                      size: 22,
                      color: fg,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AnimatedDefaultTextStyle(
                    duration: expressiveFast,
                    curve: expressiveDecelerate,
                    style: theme.textTheme.labelSmall!.copyWith(
                      color: selected ? scheme.primary : fg,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                    ),
                    child: Text(destination.label, maxLines: 1),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One option of an expressive button group / choice group / select field.
class ExpressiveGroupOption<T> {
  final T value;
  final String label;
  final IconData? icon;
  final String? badge;

  const ExpressiveGroupOption({
    required this.value,
    required this.label,
    this.icon,
    this.badge,
  });
}

/// M3 Expressive connected button group (single-select, row of equal
/// segments with 2dp gaps, round/square shape morphing on selection).
class ExpressiveButtonGroup<T> extends StatelessWidget {
  final List<ExpressiveGroupOption<T>> options;
  final T selected;
  final ValueChanged<T> onSelected;

  const ExpressiveButtonGroup({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withOpacity(0.55),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: scheme.outlineVariant.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) const SizedBox(width: 2),
            Expanded(
              child: _ExpressiveGroupButton<T>(
                option: options[i],
                selected: options[i].value == selected,
                onTap: () => onSelected(options[i].value),
                connected: true,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// M3 Expressive button-group style selector that wraps onto multiple rows
/// (auto-lock, start page, clipboard etc).
class ExpressiveChoiceGroup<T> extends StatelessWidget {
  final List<ExpressiveGroupOption<T>> options;
  final T selected;
  final ValueChanged<T> onSelected;

  const ExpressiveChoiceGroup({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 2,
      runSpacing: 2,
      children: [
        for (final opt in options)
          _ExpressiveGroupButton<T>(
            option: opt,
            selected: opt.value == selected,
            onTap: () => onSelected(opt.value),
            connected: false,
          ),
      ],
    );
  }
}

class _ExpressiveGroupButton<T> extends StatelessWidget {
  final ExpressiveGroupOption<T> option;
  final bool selected;
  final VoidCallback onTap;
  final bool connected;

  const _ExpressiveGroupButton({
    required this.option,
    required this.selected,
    required this.onTap,
    required this.connected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant;
    final child = AnimatedContainer(
      duration: expressiveFast,
      curve: expressiveDecelerate,
      padding: EdgeInsets.symmetric(
        horizontal: connected ? 8 : 14,
        vertical: connected ? 11 : 10,
      ),
      decoration: BoxDecoration(
        color: selected
            ? scheme.primaryContainer
            : (connected ? Colors.transparent : scheme.surfaceContainerHigh),
        borderRadius: BorderRadius.circular(selected ? 26 : 10),
      ),
      child: Row(
        mainAxisSize: connected ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (option.icon != null) ...[
            Icon(option.icon, size: 18, color: fg),
            if (option.label.isNotEmpty) const SizedBox(width: 6),
          ],
          if (option.label.isNotEmpty)
            Flexible(
              child: Text(
                option.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: fg,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(26),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(26),
        child: child,
      ),
    );
  }
}

/// M3 Expressive select field: tonal rounded trigger + modal bottom sheet
/// with tonal list items and check marks. Replaces the old radio list for
/// language selection.
class ExpressiveSelectField<T> extends StatelessWidget {
  final String sheetTitle;
  final IconData leadingIcon;
  final T value;
  final List<ExpressiveGroupOption<T>> options;
  final ValueChanged<T> onChanged;

  const ExpressiveSelectField({
    super.key,
    required this.sheetTitle,
    required this.leadingIcon,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  ExpressiveGroupOption<T>? get _current {
    for (final o in options) {
      if (o.value == value) return o;
    }
    return options.isEmpty ? null : options.first;
  }

  Future<void> _open(BuildContext context) async {
    final current = _current;
    final picked = await showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.45),
      builder: (ctx) => SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SizedBox(
              width: double.infinity,
              child: Material(
                color: Theme.of(ctx).colorScheme.surfaceContainerHigh,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(32),
                ),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Theme.of(ctx).colorScheme.outlineVariant,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          children: [
                            Icon(leadingIcon,
                                size: 22,
                                color: Theme.of(ctx).colorScheme.primary),
                            const SizedBox(width: 8),
                            Text(
                              sheetTitle,
                              style: Theme.of(ctx).textTheme.titleLarge,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 420),
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (final opt in options)
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 2),
                                  child: ExpressiveListTile(
                                    selected: opt.value == current?.value,
                                    leading:
                                        Icon(opt.icon ?? leadingIcon, size: 22),
                                    title: Text(opt.label),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (opt.badge != null) ...[
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: Theme.of(ctx)
                                                  .colorScheme
                                                  .surfaceContainerHighest,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              opt.badge!,
                                              style: Theme.of(ctx)
                                                  .textTheme
                                                  .labelSmall,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                        ],
                                        if (opt.value == current?.value)
                                          Icon(
                                            Icons.check_circle_rounded,
                                            size: 22,
                                            color: Theme.of(ctx)
                                                .colorScheme
                                                .primary,
                                          ),
                                      ],
                                    ),
                                    onTap: () =>
                                        Navigator.of(ctx).pop(opt.value),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (picked != null && picked != value) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final current = _current;
    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(expressiveRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: BorderRadius.circular(expressiveRadius),
        onTap: () => _open(context),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(expressiveRadius),
            border: Border.all(
              color: scheme.outlineVariant.withOpacity(0.55),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(leadingIcon,
                    size: 22, color: scheme.onSecondaryContainer),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  current?.label ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (current?.badge != null) ...[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child:
                      Text(current!.badge!, style: theme.textTheme.labelMedium),
                ),
                const SizedBox(width: 8),
              ],
              Icon(Icons.expand_more_rounded, color: scheme.onSurfaceVariant),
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
