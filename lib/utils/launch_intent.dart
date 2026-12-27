import 'package:flutter/foundation.dart';

/// v3.0.0: a file handed to the app from outside (CLI arg, Windows context
/// menu, macOS Quick Action, Android share target).
class LaunchIntent {
  final String path;
  final bool decrypt;
  final int seq;

  const LaunchIntent({required this.path, required this.decrypt, required this.seq});
}

/// Screens listen to this and prefill the matching tab; each screen keeps
/// the last intent object it handled so the same launch is not applied twice.
final ValueNotifier<LaunchIntent?> launchIntent = ValueNotifier<LaunchIntent?>(null);

int _seq = 0;

void setLaunchIntent(String path, {bool? decrypt}) {
  final d = decrypt ?? path.toLowerCase().endsWith('.vct');
  launchIntent.value = LaunchIntent(path: path, decrypt: d, seq: ++_seq);
}
