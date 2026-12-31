/// Material 3 Expressive building blocks (v3.0.4).
///
/// Flutter 3.24 (Dart 3.5) predates the official M3 Expressive widget library,
/// so the app carries a small, dependency-free expressive layer that follows
/// the published Material 3 Expressive specs:
///
///  * Flexible navigation bar: 64dp surface-container dock, 56x32
///    secondary-container active indicator, 24dp icons, label below in compact
///    windows and beside the icon in medium windows.
///  * Standard button groups: invisible containers with spacing between
///    toggle buttons; unselected buttons use a large corner radius and
///    surface-container-high fill, selected buttons morph to a primary-filled
///    stadium pill.
///  * Expressive motion curves/durations and large shapes.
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

/// Destination model for the navigation bar.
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

/// Material 3 Expressive flexible navigation bar.
///
/// Follows the M3 Expressive navigation bar token set:
///  * 64dp tall container in [ColorScheme.surfaceContainer], tonal elevation
///    with no drop shadow;
///  * 24dp icons with a filled selected variant;
///  * 56x32dp active indicator in [ColorScheme.secondaryContainer] with full
///    rounding, expanding from the centre of the icon;
///  * active label in [ColorScheme.secondary], inactive label and icon in
///    [ColorScheme.onSurfaceVariant];
///  * compact windows (<600dp) use vertical items (icon above label), medium
///    windows use horizontal items (icon beside label inside the active pill)
///    centred with margins derived from the M3 item-count formula.
class ExpressiveNavBar extends StatelessWidget {
  final List<ExpressiveNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const ExpressiveNavBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: scheme.surfaceContainer,
      child: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontal = constraints.maxWidth >= 600;
            return SizedBox(
              height: 64,
              child: horizontal
                  ? _buildHorizontal(context, constraints.maxWidth)
                  : _buildVertical(context),
            );
          },
        ),
      ),
    );
  }

  Widget _buildVertical(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < destinations.length; i++)
          Expanded(
            child: _VerticalNavItem(
              destination: destinations[i],
              selected: i == selectedIndex,
              onTap: () => onSelected(i),
            ),
          ),
      ],
    );
  }

  Widget _buildHorizontal(BuildContext context, double barWidth) {
    // M3 Expressive flexible bar: 3 items occupy 60% of the width, 4 items
    // 70%, 5 items 80% (10% extra per additional destination).
    final n = destinations.length;
    final ratio = ((100 - 10 * (n + 3)) / 200).clamp(0.0, 0.45);
    final margin = (barWidth * ratio).clamp(0.0, 240.0);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: margin),
      child: Row(
        children: [
          for (var i = 0; i < destinations.length; i++)
            Expanded(
              child: LayoutBuilder(
                builder: (context, slot) => Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: slot.maxWidth),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _HorizontalNavItem(
                        destination: destinations[i],
                        selected: i == selectedIndex,
                        onTap: () => onSelected(i),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _VerticalNavItem extends StatelessWidget {
  final ExpressiveNavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  const _VerticalNavItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 56,
                height: 32,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedContainer(
                      duration: expressiveMedium,
                      curve: expressiveDecelerate,
                      width: selected ? 56 : 0,
                      height: 32,
                      decoration: BoxDecoration(
                        color: scheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    Icon(
                      selected ? destination.selectedIcon : destination.icon,
                      size: 24,
                      color: selected
                          ? scheme.onSecondaryContainer
                          : scheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: AnimatedDefaultTextStyle(
                  duration: expressiveFast,
                  curve: expressiveDecelerate,
                  style: theme.textTheme.labelMedium!.copyWith(
                    color:
                        selected ? scheme.secondary : scheme.onSurfaceVariant,
                  ),
                  child: Text(destination.label, maxLines: 1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HorizontalNavItem extends StatelessWidget {
  final ExpressiveNavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  const _HorizontalNavItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = selected ? scheme.onSecondaryContainer : scheme.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: AnimatedContainer(
            duration: expressiveMedium,
            curve: expressiveDecelerate,
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: selected ? scheme.secondaryContainer : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  selected ? destination.selectedIcon : destination.icon,
                  size: 24,
                  color: fg,
                ),
                const SizedBox(width: 4),
                AnimatedDefaultTextStyle(
                  duration: expressiveFast,
                  curve: expressiveDecelerate,
                  style: theme.textTheme.labelMedium!.copyWith(color: fg),
                  child: Text(destination.label, maxLines: 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One option of an expressive button group / choice group.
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

/// M3 Expressive standard button group (horizontal, single-select).
///
/// Button groups are invisible containers: the buttons themselves are separate
/// rounded toggle buttons spaced 8dp apart. Unselected buttons use a
/// surface-container-high fill with a large corner radius; the selected button
/// morphs into a primary-filled stadium pill, matching the M3 Expressive
/// horizontal selector reference (icon above label).
class ExpressiveButtonGroup<T> extends StatelessWidget {
  final List<ExpressiveGroupOption<T>> options;
  final T selected;
  final ValueChanged<T> onSelected;

  /// Whether the icon sits above the label. Defaults to true, which matches
  /// the tall M3 Expressive selector style; set false for compact inline rows.
  final bool stacked;

  const ExpressiveButtonGroup({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.stacked = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: _GroupButton<T>(
              option: options[i],
              selected: options[i].value == selected,
              onTap: () => onSelected(options[i].value),
              stacked: stacked,
            ),
          ),
        ],
      ],
    );
  }
}

/// M3 Expressive vertical button group (single-select column).
///
/// The vertical analogue of [ExpressiveButtonGroup]: a stack of full-width
/// toggle buttons spaced 8dp apart, with the selected option morphing into a
/// primary-filled stadium pill.
class ExpressiveVerticalButtonGroup<T> extends StatelessWidget {
  final List<ExpressiveGroupOption<T>> options;
  final T selected;
  final ValueChanged<T> onSelected;

  const ExpressiveVerticalButtonGroup({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _VerticalGroupButton<T>(
            option: options[i],
            selected: options[i].value == selected,
            onTap: () => onSelected(options[i].value),
          ),
        ],
      ],
    );
  }
}

/// M3 Expressive standard button group styled toggle chips that wrap onto
/// multiple rows (auto-lock, start page, clipboard etc).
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
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final opt in options)
          _ChoiceButton<T>(
            option: opt,
            selected: opt.value == selected,
            onTap: () => onSelected(opt.value),
          ),
      ],
    );
  }
}

class _GroupButton<T> extends StatelessWidget {
  final ExpressiveGroupOption<T> option;
  final bool selected;
  final VoidCallback onTap;
  final bool stacked;

  const _GroupButton({
    required this.option,
    required this.selected,
    required this.onTap,
    required this.stacked,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = selected ? scheme.onPrimary : scheme.onSurfaceVariant;
    // Height is 64 in stacked mode (stadium radius 32) and 48 otherwise.
    final radius = BorderRadius.circular(selected ? (stacked ? 32 : 24) : 18);
    final content = stacked
        ? Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (option.icon != null) Icon(option.icon, size: 22, color: fg),
              if (option.icon != null && option.label.isNotEmpty)
                const SizedBox(height: 2),
              if (option.label.isNotEmpty)
                Text(
                  option.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: fg,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                  ),
                ),
            ],
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (option.icon != null) ...[
                Icon(option.icon, size: 20, color: fg),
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
          );
    return Semantics(
      button: true,
      selected: selected,
      label: option.label,
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: AnimatedContainer(
            duration: expressiveFast,
            curve: expressiveDecelerate,
            height: stacked ? 64 : 48,
            padding: EdgeInsets.symmetric(horizontal: stacked ? 6 : 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? scheme.primary : scheme.surfaceContainerHigh,
              borderRadius: radius,
            ),
            child: content,
          ),
        ),
      ),
    );
  }
}

class _VerticalGroupButton<T> extends StatelessWidget {
  final ExpressiveGroupOption<T> option;
  final bool selected;
  final VoidCallback onTap;

  const _VerticalGroupButton({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = selected ? scheme.onPrimary : scheme.onSurface;
    final badgeFg = selected ? scheme.onPrimary : scheme.onSurfaceVariant;
    final radius = BorderRadius.circular(selected ? 28 : 18);
    return Semantics(
      button: true,
      selected: selected,
      label: option.label,
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: AnimatedContainer(
            duration: expressiveFast,
            curve: expressiveDecelerate,
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: selected ? scheme.primary : scheme.surfaceContainerHigh,
              borderRadius: radius,
            ),
            child: Row(
              children: [
                if (option.icon != null) ...[
                  Icon(option.icon, size: 22, color: fg),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Text(
                    option.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: fg,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                    ),
                  ),
                ),
                if (option.badge != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: selected
                          ? scheme.onPrimary.withOpacity(0.18)
                          : scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      option.badge!,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: badgeFg,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChoiceButton<T> extends StatelessWidget {
  final ExpressiveGroupOption<T> option;
  final bool selected;
  final VoidCallback onTap;

  const _ChoiceButton({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = selected ? scheme.onPrimary : scheme.onSurfaceVariant;
    final radius = BorderRadius.circular(selected ? 24 : 16);
    return Semantics(
      button: true,
      selected: selected,
      label: option.label,
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: AnimatedContainer(
            duration: expressiveFast,
            curve: expressiveDecelerate,
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: selected ? scheme.primary : scheme.surfaceContainerHigh,
              borderRadius: radius,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (option.icon != null) ...[
                  Icon(option.icon, size: 18, color: fg),
                  if (option.label.isNotEmpty) const SizedBox(width: 6),
                ],
                if (option.label.isNotEmpty)
                  Text(
                    option.label,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: fg,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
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
