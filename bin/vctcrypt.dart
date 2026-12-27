/// VCTCrypt CLI (v3.0.0)
///
/// Shares the exact engine library with the GUI (`package:vctcrypt/core`).
/// Pure Dart: compiles with `dart compile exe bin/vctcrypt.dart`.
///
/// Usage:
///   vctcrypt encrypt <file> [-p pw] [--key pub.vctpub]... [-o out]
///                          [--decoy-password pw --decoy-file f]
///                          [--duress-password pw] [--shred]
///   vctcrypt decrypt <file.VCT> [-p pw] [--key priv.vctkey --key-password pw]
///                          [-o out]
///   vctcrypt keygen <name> [-p wrap-pw] [-o dir]
///   vctcrypt info <file.VCT>
///   vctcrypt version
///
/// Passwords may also come from the environment: VCTCRYPT_PASSWORD,
/// VCTCRYPT_KEY_PASSWORD, VCTCRYPT_DECOY_PASSWORD, VCTCRYPT_DURESS_PASSWORD.
import 'dart:io';

import 'package:vctcrypt/core/vct_core.dart';

const _cliVersion = '3.0.0';

void main(List<String> argv) async {
  if (argv.isEmpty || argv.first == '-h' || argv.first == '--help') {
    _usage();
    exit(argv.isEmpty ? 2 : 0);
  }
  final cmd = argv.first;
  final rest = argv.sublist(1);
  int code;
  switch (cmd) {
    case 'version':
    case '--version':
    case '-v':
      stdout.writeln('vctcrypt $_cliVersion');
      code = 0;
      break;
    case 'encrypt':
      code = await _encrypt(rest);
      break;
    case 'decrypt':
      code = await _decrypt(rest);
      break;
    case 'keygen':
      code = await _keygen(rest);
      break;
    case 'info':
      code = _info(rest);
      break;
    default:
      stderr.writeln('Unknown command: $cmd');
      _usage();
      code = 2;
  }
  exit(code);
}

void _usage() {
  stdout.writeln('''VCTCrypt $_cliVersion - V5 chunked AES-256-GCM + Argon2id + ML-KEM-768

Usage:
  vctcrypt encrypt <file> [options]
  vctcrypt decrypt <file.VCT> [options]
  vctcrypt keygen <name> [options]
  vctcrypt info <file.VCT>
  vctcrypt version

Encrypt options:
  -p, --password <pw>        Password (optional if --key is given)
  -k, --key <pub.vctpub>     Encrypt to a recipient (repeatable)
  -o, --output <path>        Output container path
      --decoy-password <pw>  Decoy password (with --decoy-file)
      --decoy-file <path>    File revealed by the decoy password
      --duress-password <pw> Password that destroys the container
      --shred                Securely shred the input after verification

Decrypt options:
  -p, --password <pw>        Password
  -k, --key <priv.vctkey>    Recipient private key file
      --key-password <pw>    Password that unwraps the private key
  -o, --output <path>        Output plaintext path

Keygen options:
  -p, --password <pw>        Wrap password (min 8 characters)
  -o, --output <dir>         Output directory (default: .)

Environment: VCTCRYPT_PASSWORD, VCTCRYPT_KEY_PASSWORD,
             VCTCRYPT_DECOY_PASSWORD, VCTCRYPT_DURESS_PASSWORD''');
}

class _Args {
  final List<String> positional = [];
  final Map<String, List<String>> flags = {};
  final Set<String> bools = {};

  String? one(String name) {
    final v = flags[name];
    return (v == null || v.isEmpty) ? null : v.last;
  }

  List<String> many(String name) => flags[name] ?? const [];
}

_Args _parse(List<String> argv, Set<String> boolFlags) {
  final out = _Args();
  const withValue = {
    'p', 'password', 'k', 'key', 'o', 'output', 'key-password',
    'decoy-password', 'decoy-file', 'duress-password',
  };
  for (var i = 0; i < argv.length; i++) {
    final a = argv[i];
    if (a == '--') {
      out.positional.addAll(argv.sublist(i + 1));
      break;
    }
    if (a.startsWith('--') && a.contains('=')) {
      final eq = a.indexOf('=');
      final k = a.substring(2, eq);
      final v = a.substring(eq + 1);
      if (withValue.contains(k)) {
        out.flags.putIfAbsent(k, () => []).add(v);
      } else {
        out.bools.add(k);
      }
    } else if (a.startsWith('-') && a.length == 2 && withValue.contains(a.substring(1))) {
      final k = a.substring(1);
      if (i + 1 >= argv.length) {
        throw FormatException('Missing value for $a');
      }
      out.flags.putIfAbsent(k, () => []).add(argv[++i]);
    } else if (a.startsWith('--')) {
      final k = a.substring(2);
      if (withValue.contains(k)) {
        if (i + 1 >= argv.length) {
          throw FormatException('Missing value for $a');
        }
        out.flags.putIfAbsent(k, () => []).add(argv[++i]);
      } else if (boolFlags.contains(k)) {
        out.bools.add(k);
      } else {
        throw FormatException('Unknown option: $a');
      }
    } else if (a.startsWith('-') && a.length == 2) {
      final k = a.substring(1);
      if (boolFlags.contains(k)) {
        out.bools.add(k);
      } else {
        throw FormatException('Unknown option: $a');
      }
    } else {
      out.positional.add(a);
    }
  }
  return out;
}

String? _pw(_Args a, List<String> names, String env) {
  for (final n in names) {
    final v = a.one(n);
    if (v != null && v.isNotEmpty) return v;
  }
  final e = Platform.environment[env];
  if (e != null && e.isNotEmpty) return e;
  return null;
}

Future<int> _encrypt(List<String> argv) async {
  final _Args a;
  try {
    a = _parse(argv, {'shred', 'h', 'help'});
  } on FormatException catch (e) {
    stderr.writeln(e.message);
    return 2;
  }
  if (a.positional.isEmpty) {
    stderr.writeln('Missing input file');
    return 2;
  }
  final input = a.positional.first;
  if (!File(input).existsSync()) {
    stderr.writeln('Input not found: $input');
    return 1;
  }
  final password = _pw(a, ['p', 'password'], 'VCTCRYPT_PASSWORD') ?? '';
  final recipients = <VctPublicKey>[];
  for (final keyPath in a.many('k') + a.many('key')) {
    try {
      recipients.add(VctPublicKey.parse(File(keyPath).readAsBytesSync()));
    } catch (e) {
      stderr.writeln('Bad recipient key $keyPath: $e');
      return 1;
    }
  }
  final decoyPw = _pw(a, ['decoy-password'], 'VCTCRYPT_DECOY_PASSWORD');
  final duressPw = _pw(a, ['duress-password'], 'VCTCRYPT_DURESS_PASSWORD');
  final decoyFile = a.one('decoy-file');

  final res = await encryptFile(
    input,
    password,
    (msg) {
      if (stderr.hasTerminal) stderr.writeln('  $msg');
    },
    outputPath: a.one('o') ?? a.one('output'),
    options: EncryptOptions(
      recipients: recipients,
      decoyPassword: decoyPw,
      decoyFilePath: decoyFile,
      duressPassword: duressPw,
      shredOriginal: a.bools.contains('shred'),
    ),
  );
  if (!res.success) {
    stderr.writeln('Error: ${res.error}');
    return 1;
  }
  stdout.writeln(res.outputPath);
  return 0;
}

Future<int> _decrypt(List<String> argv) async {
  final _Args a;
  try {
    a = _parse(argv, {'h', 'help'});
  } on FormatException catch (e) {
    stderr.writeln(e.message);
    return 2;
  }
  if (a.positional.isEmpty) {
    stderr.writeln('Missing input file');
    return 2;
  }
  final input = a.positional.first;
  if (!File(input).existsSync()) {
    stderr.writeln('Input not found: $input');
    return 1;
  }
  final out = a.one('o') ?? a.one('output');
  final keyPath = a.one('k') ?? a.one('key');
  DecryptResult res;
  if (keyPath != null) {
    final keyPw = _pw(a, ['key-password', 'p', 'password'], 'VCTCRYPT_KEY_PASSWORD') ?? '';
    VctPrivateKey priv;
    try {
      final keyBytes = File(keyPath).readAsBytesSync();
      if (isKeychainKey(keyBytes)) {
        stderr.writeln(
            'Error: KEYCHAIN_KEY_UNSUPPORTED (open this key in the GUI to unlock it with the system keychain)');
        return 1;
      }
      priv = await VctPrivateKey.parseWrapped(keyBytes, keyPw);
    } on KeyFileException catch (e) {
      stderr.writeln('Error: ${e.code}');
      return 1;
    } catch (_) {
      stderr.writeln('Error: BAD_KEY_FILE');
      return 1;
    }
    res = await decryptFileWithKey(input, priv, null, outputPath: out);
  } else {
    final password = _pw(a, ['p', 'password'], 'VCTCRYPT_PASSWORD') ?? '';
    res = await decryptFile(input, password, null, outputPath: out);
  }
  if (!res.success) {
    stderr.writeln('Error: ${res.error}');
    return 1;
  }
  stdout.writeln(res.outputPath);
  return 0;
}

Future<int> _keygen(List<String> argv) async {
  final _Args a;
  try {
    a = _parse(argv, {'h', 'help'});
  } on FormatException catch (e) {
    stderr.writeln(e.message);
    return 2;
  }
  if (a.positional.isEmpty) {
    stderr.writeln('Missing key name');
    return 2;
  }
  final name = a.positional.first;
  final pw = _pw(a, ['p', 'password'], 'VCTCRYPT_KEY_PASSWORD') ?? '';
  if (pw.runes.length < 8) {
    stderr.writeln('Error: WEAK_KEY_PASSWORD (min 8 characters)');
    return 1;
  }
  final dir = a.one('o') ?? a.one('output') ?? '.';
  try {
    Directory(dir).createSync(recursive: true);
  } catch (_) {}
  final (pub, priv) = generateKeyPair(name);
  final pubPath = await uniqueKeyPath(dir, name, '.vctpub');
  final privPath = await uniqueKeyPath(dir, name, '.vctkey');
  try {
    writeKeyFile(pubPath, pub.serialize());
    writeKeyFile(privPath, await priv.serializeWrapped(pw));
  } on KeyFileException catch (e) {
    stderr.writeln('Error: ${e.code}');
    return 1;
  }
  stdout.writeln(pubPath);
  stdout.writeln(privPath);
  return 0;
}

int _info(List<String> argv) {
  if (argv.isEmpty) {
    stderr.writeln('Missing input file');
    return 2;
  }
  try {
    final info = inspectVctFile(argv.first);
    final fmt = switch (info.format) {
      fmtV1 => 'V1',
      fmtV1Old => 'V1 (legacy 11-byte magic)',
      fmtV2 => 'V2',
      fmtV3 => 'V3 (hybrid ML-KEM)',
      fmtV4 => 'V4 (authenticated header)',
      fmtV5 => 'V5 (streaming chunks + Argon2id + multi-recipient)',
      _ => 'unknown',
    };
    stdout.writeln('format: $fmt');
    stdout.writeln('size: ${info.fileSize}');
    stdout.writeln('header: ${info.headerLen}');
    if (info.realCtLen != null) stdout.writeln('payload: ${info.realCtLen}');
    stdout.writeln('modified: ${info.modified.toIso8601String()}');
    return info.isValid ? 0 : 1;
  } catch (e) {
    stderr.writeln('Error: $e');
    return 1;
  }
}
