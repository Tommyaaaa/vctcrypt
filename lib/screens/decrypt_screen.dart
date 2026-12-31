/// VCTCrypt - Decrypt Screen
/// VCT file selection + password + triple AES-256-GCM decryption
/// v1.6.0: files encrypted to a recipient key (V3) can also be opened
/// here with the matching .vctkey private key instead of a password.

import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import '../crypto/vct_crypto.dart' as crypto;
import '../crypto/vct_keys.dart' as keys;
import '../i18n/strings.dart';
import '../main.dart';
import '../platform/key_vault.dart' as key_vault;
import '../platform/pick_files.dart';
import '../platform/vfs.dart';
import '../utils/launch_intent.dart';
import '../utils/usage_stats.dart';
import '../widgets/expressive.dart';
import '../widgets/file_drop_zone.dart';
import '../widgets/file_info_dialog.dart';
import 'help_screen.dart';

class DecryptScreen extends StatefulWidget {
  const DecryptScreen({super.key});

  @override
  State<DecryptScreen> createState() => _DecryptScreenState();
}

class _DecryptScreenState extends State<DecryptScreen> {
  String? _filePath;
  final _pwController = TextEditingController();
  bool _obscurePw = true;
  bool _processing = false;
  String _statusText = '';
  String? _resultText;
  bool _isError = false;
  String? _outputPath;
  String? _originalName;
  int? _outputSize;
  // v2.7.8 (audit AA-08): web downloadFile zeroizes and drops the stored
  // plaintext after the first download, so a second tap would silently fail.
  // Track it and disable the button instead.
  bool _webDownloaded = false;
  // v2.8.0 (AE-04): every plaintext output this screen produced on the web,
  // so dispose/reset wipes all of them - not only the most recent path.
  final Set<String> _ownedOutputs = <String>{};
  bool _lockBound = false;
  ValueNotifier<int>? _lockPulse;

  // ---- Private-key unlock state (v1.6.0) ----
  String? _keyPath;
  final _keyPwController = TextEditingController();
  bool _obscureKeyPw = true;
  // v3.0.0: keychain-wrapped private key (kpar 0x05) - unlocked through
  // the OS keychain + biometrics instead of a wrap password.
  bool _keyIsKeychain = false;
  LaunchIntent? _handledIntent;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_lockBound) {
      _lockPulse = VCTCryptApp.of(context).lockPulse;
      _lockPulse!.addListener(_onAutoLock);
      launchIntent.addListener(_onLaunchIntent);
      _lockBound = true;
      _onLaunchIntent();
    }
  }

  void _onLaunchIntent() {
    final intent = launchIntent.value;
    if (intent == null ||
        !intent.decrypt ||
        identical(intent, _handledIntent)) {
      return;
    }
    _handledIntent = intent;
    if (isWebPlatform && _filePath != null && _filePath != intent.path) {
      try {
        deleteAt(_filePath!);
      } catch (_) {}
    }
    _resetResult();
    setState(() {
      _filePath = intent.path;
    });
  }

  @override
  void dispose() {
    launchIntent.removeListener(_onLaunchIntent);
    _lockPulse?.removeListener(_onAutoLock);
    _pwController.dispose();
    _keyPwController.dispose();
    // v2.7.10 (audit AD-04): release this screen's in-memory plaintext and
    // picked-input copies instead of leaving them in the JS heap.
    if (isWebPlatform) {
      for (final path in <String?>{
        ..._ownedOutputs,
        _outputPath,
        _filePath,
        _keyPath,
      }) {
        if (path == null) continue;
        try {
          deleteAt(path);
        } catch (_) {}
      }
      _ownedOutputs.clear();
    }
    super.dispose();
  }

  /// v2.7.10 (audit AD-02): unlike the notes screen, this screen used to
  /// leave the decrypted result - output path, original file name and the
  /// web download button - in place after a panic lock / auto-lock. The
  /// password fields were cleared but the plaintext was still one tap away.
  /// Reuse the notes-screen pattern: drop every result field and wipe the
  /// in-memory web plaintext too.
  void _resetResult() {
    if (isWebPlatform) {
      for (final out in {
        ..._ownedOutputs,
        if (_outputPath != null) _outputPath!
      }) {
        try {
          deleteAt(out);
        } catch (_) {}
      }
    }
    _ownedOutputs.clear();
    _resultText = null;
    _isError = false;
    _outputPath = null;
    _originalName = null;
    _outputSize = null;
    _webDownloaded = false;
  }

  /// v2.8.0 (AE-04): register a freshly produced plaintext output and drop
  /// the previous one right away, so repeated decrypts do not pile up
  /// unreachable plaintext copies in the web store.
  void _adoptOutput(String? path) {
    if (!isWebPlatform || path == null) return;
    final old = _outputPath;
    if (old != null && old != path) {
      try {
        deleteAt(old);
      } catch (_) {}
      _ownedOutputs.remove(old);
    }
    _ownedOutputs.add(path);
  }

  /// Auto-lock fired: clear the password fields AND the decrypted result.
  void _onAutoLock() {
    if (!mounted) return;
    _pwController.clear();
    _keyPwController.clear();
    _resetResult();
    // v3.0.1 (AF-14): drop the selected container/key paths too; on the web
    // those are in-memory copies that stayed readable after a panic lock.
    if (isWebPlatform) {
      for (final path in <String?>{_filePath, _keyPath}) {
        if (path == null) continue;
        try {
          deleteAt(path);
        } catch (_) {}
      }
    }
    _filePath = null;
    _keyPath = null;
    _keyIsKeychain = false;
    _statusText = _strings.statusReady;
    setState(() {});
  }

  AppStrings get _strings => VCTCryptApp.of(context).strings;

  Future<void> _pickFile() async {
    // Desktop dialogs support extension masks (.VCT / .vct) natively.
    // On iOS the picker filters by system UTI types - ".vct" has no
    // registered UTI, so every file would be greyed out and unselectable
    // (Android's MIME mapping has the same gap for unknown extensions).
    // There we allow any file; the decrypt engine validates the VCT
    // magic bytes and reports a clear error for non-VCT picks.
    final picked = await pickFilesForApp(
      allowedExtensions: isMobileApp ? null : ['VCT', 'vct'],
    );
    if (picked == null || picked.isEmpty) {
      // v2.8.0 (AE-02): a web pick rejected for size used to look like a
      // no-op. Tell the user; a plain cancel leaves the flag false.
      if (lastPickRejectedOversize) {
        _showSnackBar(
            _strings.errorMessage(lastPickRejectedCode ?? 'FILE_TOO_LARGE'),
            isError: true);
      }
      return;
    }
    final next = picked.first.path;
    // v2.7.10 (audit AD-04): drop the previous web input copy.
    if (isWebPlatform && _filePath != null && _filePath != next) {
      try {
        deleteAt(_filePath!);
      } catch (_) {}
    }
    // v3.0.2 (AF-05): a new container must not leave the previous decrypted
    // result / download button on screen.
    _resetResult();
    setState(() {
      _filePath = next;
    });
  }

  /// v1.6.0: pick the recipient's .vctkey private key file. Mobile
  /// pickers cannot filter unknown extensions, so any file is allowed
  /// there and validated against the container magic + type byte.
  Future<void> _pickKeyFile() async {
    final strings = _strings;
    final picked = await pickFilesForApp(
      allowedExtensions: isMobileApp ? null : ['vctkey', 'VCTKEY'],
    );
    if (picked == null || picked.isEmpty) {
      if (lastPickRejectedOversize) {
        _showSnackBar(
            strings.errorMessage(lastPickRejectedCode ?? 'FILE_TOO_LARGE'),
            isError: true);
      }
      return;
    }
    final path = picked.first.path;
    try {
      final bytes = readBytes(path);
      if (keys.sniffKeyType(bytes) != keys.keyTypePrivate) {
        _showSnackBar(strings.errBadKeyFile, isError: true);
        return;
      }
      // v3.0.3: drop the previous web key copy before selecting a new one.
      if (isWebPlatform && _keyPath != null && _keyPath != path) {
        try {
          deleteAt(_keyPath!);
        } catch (_) {}
      }
      setState(() {
        _keyPath = path;
        _keyIsKeychain = keys.isKeychainKey(bytes);
        _keyPwController.clear();
        _resultText = null;
      });
    } catch (_) {
      _showSnackBar(strings.errBadKeyFile, isError: true);
    }
  }

  void _clearKeyFile() {
    if (isWebPlatform && _keyPath != null) {
      try {
        deleteAt(_keyPath!);
      } catch (_) {}
    }
    setState(() {
      _keyPath = null;
      _keyIsKeychain = false;
      _resultText = null;
    });
  }

  /// v1.6.0: unwrap the .vctkey container with its wrap password and
  /// decrypt the selected V3 file through the ML-KEM channel.
  Future<void> _decryptWithKey() async {
    final strings = _strings;
    if (_filePath == null) {
      _showSnackBar(strings.errNotFound, isError: true);
      return;
    }
    if (_keyPath == null) {
      _showSnackBar(strings.errBadKeyFile, isError: true);
      return;
    }
    if (!_keyIsKeychain && _keyPwController.text.isEmpty) {
      _showSnackBar(strings.errPwShort, isError: true);
      return;
    }
    // Capture the selected path: auto-lock can clear _filePath while the
    // decrypt runs, and the post-decrypt advisory must not dereference null.
    final selectedPath = _filePath!;

    _resetResult();
    setState(() {
      _processing = true;
      _statusText = strings.statusProcessing;
    });

    // ---- Unwrap the private key (password PBKDF2 or OS keychain) ----
    keys.VctPrivateKey privateKey;
    try {
      final keyBytes = readBytes(_keyPath!);
      if (_keyIsKeychain) {
        final id = keys.keychainKeyId(keyBytes);
        if (id == null) {
          throw const keys.KeyFileException(keys.errBadKeyFile);
        }
        if (!await key_vault.biometricAvailable()) {
          if (!mounted) return;
          setState(() {
            _processing = false;
            _resultText = strings.keychainUnavailable;
            _isError = true;
            _statusText = strings.statusReady;
          });
          return;
        }
        final authOk = await key_vault
            .authenticateBiometric(strings.keychainBiometricReason);
        if (!authOk) {
          if (!mounted) return;
          setState(() {
            _processing = false;
            _resultText = strings.keychainAuthFailed;
            _isError = true;
            _statusText = strings.statusReady;
          });
          return;
        }
        final deviceKey = await key_vault.readDeviceKey(id);
        if (deviceKey == null) {
          if (!mounted) return;
          setState(() {
            _processing = false;
            _resultText = strings.keychainKeyMissing;
            _isError = true;
            _statusText = strings.statusReady;
          });
          return;
        }
        privateKey =
            await keys.VctPrivateKey.parseKeychain(keyBytes, deviceKey);
      } else {
        privateKey = await keys.VctPrivateKey.parseWrapped(
            keyBytes, _keyPwController.text);
        // v3.0.3 (AI-05): only warn after the container actually parses with
        // the supplied key password; the fingerprint flag prevents a forged
        // header from suppressing warnings for genuine old keys.
        if (mounted) await maybeWarnLegacyKeyName(context, strings, keyBytes);
      }
    } on keys.KeyFileException catch (e) {
      if (!mounted) return;
      setState(() {
        _processing = false;
        _resultText = strings.errorMessage(e.code);
        _isError = true;
        _statusText = strings.statusReady;
      });
      return;
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _processing = false;
        _resultText = strings.errBadKeyFile;
        _isError = true;
        _statusText = strings.statusReady;
      });
      return;
    }

    final result = await crypto.decryptFileWithKey(
      selectedPath,
      privateKey,
      (msg) {
        if (mounted)
          setState(() => _statusText = _strings.progressMessage(msg));
      },
    );

    if (!mounted) return;

    if (result.success) {
      unawaited(UsageStats.recordDecrypt(bytes: result.outputSize ?? 0));
      _adoptOutput(result.outputPath);
    }

    setState(() {
      _processing = false;
      if (result.success) {
        _resultText = _strings.decSuccess;
        _isError = false;
        _outputPath = result.outputPath;
        _originalName = result.originalName;
        _outputSize = result.outputSize;
        _webDownloaded = false;
        _keyPwController.clear();
      } else {
        _resultText = _strings.errorMessage(result.error ?? '');
        _isError = true;
      }
      _statusText = _strings.statusReady;
    });

    // v3.0.3 (AI-01): warn once after a successful key-path decrypt if the
    // container is V5 with recipient slots (old hybrid containers may carry
    // an unevaluated duress password).
    if (result.success && mounted) {
      await maybeWarnDuressKeyPath(context, strings, selectedPath);
    }
  }

  Future<void> _decrypt() async {
    if (_filePath == null) {
      _showSnackBar(_strings.errNotFound, isError: true);
      return;
    }
    if (_pwController.text.isEmpty) {
      _showSnackBar(_strings.errPwShort, isError: true);
      return;
    }

    _resetResult();
    setState(() {
      _processing = true;
      _statusText = _strings.statusProcessing;
    });

    final result = await crypto.decryptFile(
      _filePath!,
      _pwController.text,
      (msg) {
        if (mounted)
          setState(() => _statusText = _strings.progressMessage(msg));
      },
    );

    if (!mounted) return;

    // v1.2.0: local usage statistics (aggregate numbers only).
    // v2.7.1 (audit N-01): a duress hit is deliberately NOT recorded
    // anywhere - a persisted counter would re-create the trace that the
    // identical error message exists to avoid.
    if (result.success) {
      unawaited(UsageStats.recordDecrypt(bytes: result.outputSize ?? 0));
      _adoptOutput(result.outputPath);
    }

    setState(() {
      _processing = false;
      if (result.success) {
        _resultText = _strings.decSuccess;
        _isError = false;
        _outputPath = result.outputPath;
        _originalName = result.originalName;
        _outputSize = result.outputSize;
        _webDownloaded = false;
        _pwController.clear();
      } else {
        _resultText = _strings.errorMessage(result.error ?? '');
        _isError = true;
      }
      _statusText = _strings.statusReady;
    });
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = _strings;

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.decryptTitle),
        actions: [
          // v1.3.0: help & usage
          IconButton(
            tooltip: strings.helpTitle,
            icon: const Icon(Icons.help_outline),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const HelpScreen()),
            ),
          ),
          // v1.2.0: panic lock - wipe the entered password immediately
          IconButton(
            tooltip: strings.panicLock,
            icon: const Icon(Icons.gpp_maybe_outlined),
            onPressed: () {
              VCTCryptApp.of(context).panicLock();
              _showSnackBar(strings.panicLocked);
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CompactIntro(
                  icon: Icons.lock_open_outlined,
                  text: strings.decryptSubtitle,
                ),
                const SizedBox(height: 24),

                // File selection
                FileSelectionCard(
                  filePath: _filePath,
                  hint: strings.selectVctFile,
                  icon: Icons.file_open,
                  onTap: _pickFile,
                  onFileDropped: (path) {
                    if (path.toLowerCase().endsWith('.vct')) {
                      if (isWebPlatform &&
                          _filePath != null &&
                          _filePath != path) {
                        try {
                          deleteAt(_filePath!);
                        } catch (_) {}
                      }
                      _resetResult();
                      setState(() => _filePath = path);
                    } else {
                      _showSnackBar(_strings.errNotVct, isError: true);
                    }
                  },
                  onFileRejected: (code) =>
                      _showSnackBar(strings.errorMessage(code), isError: true),
                ),
                // v1.2.0: file inspector - header metadata, no password
                if (_filePath != null) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => showFileInfoDialog(context, _filePath!),
                      icon: const Icon(Icons.info_outline, size: 18),
                      label: Text(strings.inspectTitle),
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // Password field
                TextField(
                  controller: _pwController,
                  obscureText: _obscurePw,
                  decoration: InputDecoration(
                    labelText: strings.passwordLabel,
                    prefixIcon: const Icon(Icons.lock),
                    suffixIcon: IconButton(
                      icon: Icon(
                          _obscurePw ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setState(() => _obscurePw = !_obscurePw),
                    ),
                    border: const OutlineInputBorder(),
                  ),
                ),

                // ---- Unlock with private key (v1.6.0) ----
                const SizedBox(height: 16),
                Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: Theme(
                    data: theme.copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      initiallyExpanded: false,
                      leading: Icon(
                        Icons.vpn_key_outlined,
                        color: theme.colorScheme.primary,
                      ),
                      title: Text(
                        strings.keyUnlockSection,
                        style: theme.textTheme.titleSmall,
                      ),
                      subtitle: Text(
                        _keyPath != null
                            ? strings.keyReady(p.basename(_keyPath!))
                            : strings.keyFilePickHint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: _keyPath != null
                              ? theme.colorScheme.tertiary
                              : theme.colorScheme.onSurfaceVariant,
                          fontWeight: _keyPath != null ? FontWeight.w600 : null,
                        ),
                      ),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      children: [
                        Text(
                          strings.keyFilePickHint,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _pickKeyFile,
                                icon: const Icon(Icons.file_upload_outlined,
                                    size: 18),
                                label: Text(strings.keyFileLabel),
                              ),
                            ),
                            if (_keyPath != null) ...[
                              const SizedBox(width: 8),
                              OutlinedButton(
                                onPressed: _clearKeyFile,
                                child: Text(strings.recipientClear),
                              ),
                            ],
                          ],
                        ),
                        if (_keyPath != null) ...[
                          const SizedBox(height: 12),
                          if (_keyIsKeychain)
                            Row(
                              children: [
                                Icon(Icons.fingerprint,
                                    size: 18,
                                    color: theme.colorScheme.tertiary),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    strings.keychainUnlockHint,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.tertiary,
                                    ),
                                  ),
                                ),
                              ],
                            )
                          else
                            TextField(
                              controller: _keyPwController,
                              obscureText: _obscureKeyPw,
                              decoration: InputDecoration(
                                labelText: strings.keyPwLabel,
                                prefixIcon: const Icon(Icons.key),
                                suffixIcon: IconButton(
                                  icon: Icon(_obscureKeyPw
                                      ? Icons.visibility_off
                                      : Icons.visibility),
                                  onPressed: () => setState(
                                      () => _obscureKeyPw = !_obscureKeyPw),
                                ),
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.tonalIcon(
                              onPressed: _processing ? null : _decryptWithKey,
                              icon: Icon(_keyIsKeychain
                                  ? Icons.fingerprint
                                  : Icons.key),
                              label: Text(strings.keyUnlockBtn),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                // Decrypt button
                FilledButton.icon(
                  onPressed: _processing ? null : _decrypt,
                  icon: _processing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.lock_open),
                  label: Text(strings.navDecrypt),
                ),
                const SizedBox(height: 20),

                // Status / Progress
                if (_processing) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          const CircularProgressIndicator(),
                          const SizedBox(height: 12),
                          Text(
                            _statusText,
                            style: theme.textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                // Result
                if (_resultText != null) ...[
                  const SizedBox(height: 8),
                  Card(
                    color: _isError
                        ? theme.colorScheme.errorContainer
                        : theme.colorScheme.primaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                _isError ? Icons.error : Icons.check_circle,
                                color: _isError
                                    ? theme.colorScheme.onErrorContainer
                                    : theme.colorScheme.onPrimaryContainer,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _resultText!,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: _isError
                                        ? theme.colorScheme.onErrorContainer
                                        : theme.colorScheme.onPrimaryContainer,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (!_isError && _outputPath != null) ...[
                            const SizedBox(height: 12),
                            if (_originalName != null)
                              Text(
                                '${strings.originalFile}: $_originalName',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onPrimaryContainer,
                                ),
                              ),
                            Text(
                              '${strings.outputFile}: '
                              '${isWebPlatform ? p.basename(_outputPath!) : _outputPath}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            ),
                            if (_outputSize != null)
                              Text(
                                '${strings.fileSize}: ${_formatSize(_outputSize!)}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onPrimaryContainer,
                                ),
                              ),
                            if (isWebPlatform) ...[
                              const SizedBox(height: 8),
                              Text(
                                strings.webDownloadHint,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onPrimaryContainer,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton.tonalIcon(
                                  onPressed: _webDownloaded
                                      ? null
                                      : () async {
                                          final ok = await downloadFile(
                                              _outputPath!,
                                              name: _originalName);
                                          if (ok && mounted) {
                                            setState(
                                                () => _webDownloaded = true);
                                          }
                                        },
                                  icon: const Icon(Icons.download_outlined),
                                  label: Text(strings.downloadBtn),
                                ),
                              ),
                            ],
                            if (isMobileApp) ...[
                              const SizedBox(height: 8),
                              Text(
                                strings.mobileOutputHint,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onPrimaryContainer,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                              // v1.4.0: share / save the decrypted file
                              // (v1.5.0: primary full-width action)
                              const SizedBox(height: 8),
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton.tonalIcon(
                                  onPressed: () => Share.shareXFiles(
                                    [XFile(_outputPath!)],
                                    text: _originalName,
                                  ),
                                  icon: const Icon(Icons.share_outlined),
                                  label: Text(strings.shareBtn),
                                ),
                              ),
                            ],
                          ],
                        ],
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

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes ${_strings.bytes}';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
    }
    return '${(bytes / 1024 / 1024 / 1024).toStringAsFixed(1)} GB';
  }
}
