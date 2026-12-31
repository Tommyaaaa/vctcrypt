/// VCTCrypt - file-name sanitisation shared by the legacy engine and the
/// V5 streaming engine (v3.0.0).
import 'dart:convert';

/// Collapse an untrusted, ciphertext-supplied file name into a safe basename.
///
/// The decrypted name is fully attacker controlled - joining it into a path
/// un-sanitized allows a crafted .VCT to write anywhere on disk (Zip Slip /
/// CWE-73). Only the last path segment is kept, '..' and '.' are dropped and
/// characters that are illegal or dangerous on any platform are removed.
///
/// Public so the UI can display the same name that will be written, and so
/// the test suite can exhaustively exercise the traversal cases.
String sanitizeFileName(String raw) {
  const fallback = 'decrypted_file';
  if (raw.isEmpty) return fallback;

  // 1) Strip NUL and control characters (incl. DEL).
  var s = raw.replaceAll(RegExp(r'[\x00-\x1f\x7f]'), '');
  if (s.isEmpty) return fallback;

  // 1b) v2.6.0 (V-16): strip bidi overrides and zero-width characters.
  s = s.replaceAll(
      RegExp(r'[\u200b-\u200f\u202a-\u202e\u2066-\u2069\ufeff]'), '');
  if (s.isEmpty) return fallback;

  // 2) Treat both separators as separators, then keep the last real segment.
  s = s.replaceAll('\\', '/');
  final segs = s
      .split('/')
      .where((part) => part.isNotEmpty && part != '.' && part != '..')
      .toList();
  if (segs.isEmpty) return fallback;
  var name = segs.last;

  // 3) Trailing dots/spaces are silently ignored by Windows.
  name = name.trim().replaceAll(RegExp(r'[. ]+$'), '');

  // 4) Characters illegal on Windows (and never desired elsewhere).
  name = name.replaceAll(RegExp(r'[<>:"\\/|?*]'), '_');

  // 5) Avoid Windows reserved device names (CON, PRN, AUX, NUL, CONIN$,
  // CONOUT$, COM1-9, LPT1-9).
  const reserved = {
    'CON', 'PRN', 'AUX', 'NUL', 'CONIN\$', 'CONOUT\$', //
    'COM1', 'COM2', 'COM3', 'COM4', 'COM5', 'COM6', 'COM7', 'COM8', 'COM9',
    'LPT1', 'LPT2', 'LPT3', 'LPT4', 'LPT5', 'LPT6', 'LPT7', 'LPT8', 'LPT9',
  };
  if (reserved.contains(name.split('.').first.toUpperCase())) {
    name = '_$name';
  }

  // 6) Truncate by UTF-8 bytes on a character boundary (v3.0.2, AH-05: the
  // old allowMalformed decode could end the name with U+FFFD).
  name = truncateUtf8(name, 200);
  return name.isEmpty ? fallback : name;
}

/// Cut [s] to at most [maxBytes] UTF-8 bytes without splitting a character.
/// Shared by the V5 payload header (65535 bytes), decrypted output names
/// (200 bytes) and the key-name sanitiser so every writer truncates alike.
String truncateUtf8(String s, int maxBytes) {
  final bytes = utf8.encode(s);
  if (bytes.length <= maxBytes) return s;
  var cut = maxBytes;
  while (cut > 0 && (bytes[cut] & 0xC0) == 0x80) {
    cut--;
  }
  return utf8.decode(bytes.sublist(0, cut));
}
