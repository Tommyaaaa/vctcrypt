import 'package:flutter/material.dart';

/// Accent gradient used by the desktop rail app mark (and anywhere a small
/// branded accent is needed). v3.0.2 removed the large gradient hero card
/// from the Encrypt screen: repeating a big VCTCrypt card on a working form
/// looked out of place, so the Encrypt screen now uses a compact intro row.
LinearGradient heroGradient(ThemeData theme) {
  final scheme = theme.colorScheme;
  final dark = theme.brightness == Brightness.dark;
  final start =
      dark ? Color.lerp(scheme.primary, Colors.black, 0.45)! : scheme.primary;
  final end = dark
      ? Color.lerp(scheme.tertiary, Colors.black, 0.5)!
      : Color.lerp(scheme.primary, scheme.tertiary, 0.8)!;
  return LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: const [0.0, 0.55, 1.0],
    colors: [start, Color.lerp(start, end, 0.55)!, end],
  );
}
