/// Audit Z-06: Vietnamese coverage gate.
///
/// Vietnamese is looked up from the [_vi] table keyed by the English source
/// string. If an English `tr()` argument is edited or added without a
/// matching `_vi` entry, the Vietnamese UI silently falls back to English
/// and nothing fails. This test reads `lib/i18n/strings.dart`, extracts the
/// first argument of every `tr(...)` call and asserts it resolves to a
/// Vietnamese translation (exact key or parameterised template), so the
/// gap is caught at CI time instead of shipping.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vctcrypt/i18n/strings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Z-06: Vietnamese i18n coverage', () {
    final srcFile = File('lib/i18n/strings.dart');

    test('strings.dart is readable from the package root', () {
      expect(srcFile.existsSync(), isTrue,
          reason: 'run this test from the package root');
    });

    test('every tr() English argument resolves to Vietnamese', () {
      final src = srcFile.readAsStringSync();
      final rawArgs = _extractTrFirstArgs(src);
      expect(rawArgs, isNotEmpty, reason: 'no tr() calls found');

      final seen = <String>{};
      final missing = <String>[];
      for (final raw in rawArgs) {
        if (!seen.add(raw)) continue; // dedupe identical call sites
        final en = _unescapeDart(raw);
        if (!AppStrings.viResolves(en)) {
          missing.add(raw);
        }
      }
      expect(missing, isEmpty,
          reason: 'tr() English strings with no Vietnamese (_vi) entry: '
              '$missing');
    });

    test('no duplicate Vietnamese keys in _vi', () {
      // A duplicate key in the const map is already a compile error, but a
      // runtime length check guards against any future refactor that builds
      // the table dynamically.
      final table = AppStrings.viTable;
      expect(table.keys.toSet().length, table.length,
          reason: 'duplicate keys in _vi');
    });
  });

  // v3.0.2 (AF-06): Help & Usage uses its own per-language `_p(lang, en,
  // zh, fr, de, vi)` helper instead of tr(), so the Z-06 gate never looked
  // at those strings. Assert every `_p` call still carries all five
  // non-empty translations.
  group('AF-06: Help & Usage five-language coverage', () {
    final helpFile = File('lib/screens/help_screen.dart');

    test('every _p(lang, ...) call has five non-empty translations', () {
      expect(helpFile.existsSync(), isTrue,
          reason: 'run this test from the package root');
      final src = helpFile.readAsStringSync();
      final calls = _extractPCalls(src);
      expect(calls.length, greaterThan(30),
          reason: 'help screen _p() calls not found');
      for (final args in calls) {
        expect(args.length, 6,
            reason: 'expected _p(lang, en, zh, fr, de, vi), got $args');
        expect(args.first.trim(), 'lang');
        for (var i = 1; i < 6; i++) {
          expect(args[i].trim(), isNotEmpty,
              reason: 'empty translation argument #$i in _p call: $args');
        }
      }
    });
  });
}

/// Extract the top-level argument list of every `_p(...)` call in [src]
/// (skipping the `_p` definition itself). String literals are scanned
/// properly so commas/parentheses inside text cannot split arguments.
List<List<String>> _extractPCalls(String src) {
  final out = <List<String>>[];
  var i = 0;
  while (true) {
    final idx = src.indexOf('_p(', i);
    if (idx < 0) break;
    i = idx + 2;
    // Skip the function definition `String _p(`.
    if (idx > 0 && _isIdentChar(src[idx - 1])) continue;
    var k = idx - 1;
    while (k >= 0 && (src[k] == ' ' || src[k] == '\t')) {
      k--;
    }
    if (k >= 5 && src.substring(k - 5, k + 1) == 'String') continue;
    final open = idx + 2;
    var j = open + 1;
    final args = <String>[];
    final cur = StringBuffer();
    var hasToken = false;
    var closed = false;
    while (j < src.length) {
      final c = src[j];
      if (c == ' ' || c == '\t' || c == '\r' || c == '\n') {
        j++;
        continue;
      }
      if (c == "'" || c == '"') {
        final quote = c;
        j++;
        hasToken = true;
        while (j < src.length) {
          final ch = src[j];
          if (ch == '\\' && j + 1 < src.length) {
            cur.write(ch);
            cur.write(src[j + 1]);
            j += 2;
            continue;
          }
          if (ch == quote) {
            j++;
            break;
          }
          cur.write(ch);
          j++;
        }
        continue;
      }
      if (c == ',') {
        args.add(cur.toString());
        cur.clear();
        hasToken = false;
        j++;
        continue;
      }
      if (c == ')') {
        if (hasToken || cur.isNotEmpty) args.add(cur.toString());
        j++;
        closed = true;
        break;
      }
      cur.write(c);
      hasToken = true;
      j++;
    }
    if (closed) out.add(args);
    i = j;
  }
  return out;
}

/// Extract the raw (still-escaped) first argument of every `tr(...)` call in
/// [src]. String-literal parsing keeps backslash escapes verbatim so they
/// can be matched consistently; non-literal first arguments (the `tr`
/// method definition itself) are skipped.
List<String> _extractTrFirstArgs(String src) {
  final out = <String>[];
  var i = 0;
  while (true) {
    final idx = src.indexOf('tr(', i);
    if (idx < 0) break;
    if (idx > 0 && _isIdentChar(src[idx - 1])) {
      i = idx + 3;
      continue; // part of a longer identifier, e.g. "othertr("
    }
    var j = idx + 3;
    while (j < src.length && _isWhitespace(src[j])) {
      j++;
    }
    if (j < src.length && src[j] == 'r') j++; // raw-string prefix
    if (j < src.length && (src[j] == "'" || src[j] == '"')) {
      final quote = src[j];
      j++;
      final buf = StringBuffer();
      while (j < src.length) {
        final c = src[j];
        if (c == '\\') {
          buf.write(c);
          if (j + 1 < src.length) {
            buf.write(src[j + 1]);
            j += 2;
          } else {
            j++;
          }
          continue;
        }
        if (c == quote) {
          j++;
          break;
        }
        buf.write(c);
        j++;
      }
      out.add(buf.toString());
      i = j;
    } else {
      i = j; // not a literal first arg (e.g. the method declaration)
    }
  }
  return out;
}

bool _isIdentChar(String c) {
  final u = c.codeUnitAt(0);
  return (u >= 0x61 && u <= 0x7a) || // a-z
      (u >= 0x41 && u <= 0x5a) || // A-Z
      (u >= 0x30 && u <= 0x39) || // 0-9
      c == '_';
}

bool _isWhitespace(String c) => c == ' ' || c == '\t' || c == '\r' || c == '\n';

/// Interpret the Dart escape sequences that appear in this file's string
/// literals (`\n`, `\'`, `\$`, `\\`) so the extracted source text equals the
/// runtime value the app compares against the [_vi] table.
String _unescapeDart(String raw) {
  final out = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    final c = raw[i];
    if (c == '\\' && i + 1 < raw.length) {
      final n = raw[i + 1];
      switch (n) {
        case 'n':
          out.write('\n');
          break;
        case 'r':
          out.write('\r');
          break;
        case 't':
          out.write('\t');
          break;
        case '\\':
          out.write('\\');
          break;
        case "'":
          out.write("'");
          break;
        case '"':
          out.write('"');
          break;
        case r'$':
          out.write(r'$');
          break;
        default:
          out.write(n); // unknown escape: pass the escaped char through
      }
      i++;
    } else {
      out.write(c);
    }
  }
  return out.toString();
}
