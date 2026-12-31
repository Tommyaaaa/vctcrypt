import 'package:flutter/foundation.dart';

/// v3.0.0: a file handed to the app from outside (CLI arg, Windows context
/// menu, macOS Quick Action, Android share target).
class LaunchIntent {
  final String path;
  final bool decrypt;
  final int seq;

  const LaunchIntent(
      {required this.path, required this.decrypt, required this.seq});
}

/// Screens listen to this and prefill the matching tab; each screen keeps
/// the last intent object it handled so the same launch is not applied twice.
final ValueNotifier<LaunchIntent?> launchIntent =
    ValueNotifier<LaunchIntent?>(null);

int _seq = 0;

void setLaunchIntent(String path, {bool? decrypt}) {
  final d = decrypt ?? path.toLowerCase().endsWith('.vct');
  launchIntent.value = LaunchIntent(path: path, decrypt: d, seq: ++_seq);
}

/// v3.0.3 (AI-03): parse launch arguments.
///
/// `--decrypt` / `-d` set the decrypt flag; `--` ends option parsing so the
/// next token (even `-invoice.pdf` or `--decrypt`) is taken as the file path;
/// unknown `-` options before `--` are skipped so they can never be mistaken
/// for a file. Only the first positional path is used.
({String? path, bool decrypt}) parseLaunchArgs(List<String> args) {
  String? path;
  var decrypt = false;
  var afterSeparator = false;
  for (final a in args) {
    if (!afterSeparator) {
      if (a == '--') {
        afterSeparator = true;
        continue;
      }
      if (a == '--decrypt' || a == '-d') {
        decrypt = true;
        continue;
      }
      if (a.startsWith('-')) continue;
    }
    if (path == null) path = a;
  }
  return (path: path, decrypt: decrypt);
}
