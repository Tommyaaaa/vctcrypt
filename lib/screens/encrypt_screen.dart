/// VCTCrypt - Encrypt Screen
/// File selection + password + triple AES-256-GCM encryption
/// v1.1.0: advanced security options (decoy partition, duress password,
/// secure shred of the original file).
/// v1.6.0: optional ML-KEM-768 recipient - hybrid V3 encryption where
/// the password becomes optional (dual-channel or key-only files).

import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import '../crypto/vct_crypto.dart' as crypto;
import '../crypto/vct_keys.dart' as keys;
import '../i18n/strings.dart';
import '../main.dart';
import '../platform/pick_files.dart';
import '../platform/vfs.dart';
import '../utils/password_generator.dart';
import '../widgets/password_strength.dart';
import '../utils/usage_stats.dart';
import '../widgets/file_drop_zone.dart';
import 'help_screen.dart';

class EncryptScreen extends StatefulWidget {
  const EncryptScreen({super.key});

  @override
  State<EncryptScreen> createState() => _EncryptScreenState();
}

class _EncryptScreenState extends State<EncryptScreen> {
  // v1.3.0: batch support - all selected files share one password.
  final List<String> _files = [];
  final _pwController = TextEditingController();
  final _pw2Controller = TextEditingController();
  bool _obscurePw = true;
  bool _obscurePw2 = true;
  bool _processing = false;
  String _statusText = '';
  String? _resultText;
  bool _isError = false;
  String? _outputPath;
  int? _outputSize;
  int _okCount = 0;
  int _failCount = 0;
  int _totalBytes = 0;
  List<String> _failures = [];
  List<String> _okPaths = [];
  bool _resultDecoy = false;
  bool _resultDuress = false;
  bool _resultShredded = false;
  bool _resultKem = false;

  // ---- Recipient public key state (v1.6.0) ----
  bool _recipientOn = false;
  keys.VctPublicKey? _recipientPub;

  // ---- Advanced options state ----
  final _decoyPwController = TextEditingController();
  final _decoyPw2Controller = TextEditingController();
  final _duressPwController = TextEditingController();
  final _duressPw2Controller = TextEditingController();
  bool _obscureDecoyPw = true;
  bool _obscureDecoyPw2 = true;
  bool _obscureDuressPw = true;
  bool _obscureDuressPw2 = true;
  String? _decoyFilePath;
  bool _shredOriginal = false;
  bool _lockBound = false;
  ValueNotifier<int>? _lockPulse;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_lockBound) {
      _lockPulse = VCTCryptApp.of(context).lockPulse;
      _lockPulse!.addListener(_onAutoLock);
      _lockBound = true;
    }
  }

  @override
  void dispose() {
    _lockPulse?.removeListener(_onAutoLock);
    _pwController.dispose();
    _pw2Controller.dispose();
    _decoyPwController.dispose();
    _decoyPw2Controller.dispose();
    _duressPwController.dispose();
    _duressPw2Controller.dispose();
    // v2.7.10 (audit AD-04): release the in-memory input/output copies.
    if (isWebPlatform) {
      for (final path in [..._files, ..._okPaths]) {
        try {
          deleteAt(path);
        } catch (_) {}
      }
    }
    super.dispose();
  }

  /// Auto-lock fired: clear every password field AND the result state.
  ///
  /// v2.7.10 (audit AD-02): clearing only the controllers left the result
  /// card (output path, size, share/download buttons) on screen, so a
  /// locked device could still export the freshly produced container.
  void _onAutoLock() {
    if (!mounted) return;
    _pwController.clear();
    _pw2Controller.clear();
    _decoyPwController.clear();
    _decoyPw2Controller.clear();
    _duressPwController.clear();
    _duressPw2Controller.clear();
    if (isWebPlatform) {
      for (final path in _okPaths) {
        try {
          deleteAt(path);
        } catch (_) {}
      }
    }
    _resultText = null;
    _isError = false;
    _outputPath = null;
    _outputSize = null;
    _okCount = 0;
    _failCount = 0;
    _totalBytes = 0;
    _failures = [];
    _okPaths = [];
    _resultDecoy = false;
    _resultDuress = false;
    _resultShredded = false;
    _resultKem = false;
    _statusText = '';
    setState(() {});
  }

  AppStrings get _strings => VCTCryptApp.of(context).strings;

  /// v1.2.0: open the password generator and fill main + confirm fields.
  Future<void> _openGeneratorForMain() async {
    final pw = await showPasswordGeneratorSheet(context);
    if (pw == null || pw.isEmpty || !mounted) return;
    setState(() {
      _pwController.text = pw;
      _pw2Controller.text = pw;
    });
    _showSnackBar(_strings.genApplied);
  }

  /// v1.2.0: open the generator and fill the decoy password fields.
  Future<void> _openGeneratorForDecoy() async {
    final pw = await showPasswordGeneratorSheet(context);
    if (pw == null || pw.isEmpty || !mounted) return;
    setState(() {
      _decoyPwController.text = pw;
      _decoyPw2Controller.text = pw;
    });
    _showSnackBar(_strings.genApplied);
  }

  /// v1.2.0: open the generator and fill the duress password fields.
  Future<void> _openGeneratorForDuress() async {
    final pw = await showPasswordGeneratorSheet(context);
    if (pw == null || pw.isEmpty || !mounted) return;
    setState(() {
      _duressPwController.text = pw;
      _duressPw2Controller.text = pw;
    });
    _showSnackBar(_strings.genApplied);
  }

  /// v1.2.0: panic lock - clear every password field immediately.
  void _panicLock() {
    VCTCryptApp.of(context).panicLock();
    _showSnackBar(_strings.panicLocked);
  }

  /// v1.4.0: share / save the encrypted outputs via the system sheet
  /// (mobile). "Save to Files" there can store them anywhere, iCloud
  /// Drive included - no need to hunt for the Documents folder.
  Future<void> _shareOutputs() async {
    if (_okPaths.isEmpty) return;
    if (isWebPlatform) {
      for (final path in _okPaths) {
        await downloadFile(path);
      }
      return;
    }
    await Share.shareXFiles(
      [for (final path in _okPaths) XFile(path)],
      text: _strings.appName,
    );
  }

  Future<void> _pickFile() async {
    // v1.3.0: multi-select for batch encryption.
    final picked = await pickFilesForApp(allowMultiple: true);
    if (picked == null) {
      // v2.8.0 (AE-02): surface a size rejection instead of doing nothing.
      if (lastPickRejectedOversize) {
        _showSnackBar(_strings.errPickTooLarge, isError: true);
      }
      return;
    }
    if (picked.isNotEmpty) {
      final paths = [for (final e in picked) e.path];
      setState(() {
        _files
          ..clear()
          ..addAll(paths);
        // The decoy partition only supports single-file mode.
        if (paths.length > 1) {
          _decoyPwController.clear();
          _decoyPw2Controller.clear();
          _decoyFilePath = null;
        }
        _resultText = null;
        _failures = [];
      });
    }
  }

  Future<void> _pickDecoyFile() async {
    final picked = await pickFilesForApp();
    if (picked != null && picked.isNotEmpty) {
      setState(() {
        _decoyFilePath = picked.first.path;
        _resultText = null;
      });
    }
  }

  /// v1.6.0: pick the recipient's .vctpub public key. Mobile pickers
  /// cannot filter by unknown extensions (.vctpub has no UTI), so any
  /// file is allowed there and validated against the container magic.
  Future<void> _pickRecipient() async {
    final strings = _strings;
    final picked = await pickFilesForApp(
      allowedExtensions: isMobileApp ? null : ['vctpub', 'VCTPUB'],
    );
    if (picked == null || picked.isEmpty) return;
    final path = picked.first.path;
    try {
      final bytes = readBytes(path);
      final pub = keys.VctPublicKey.parse(bytes);
      setState(() {
        _recipientPub = pub;
        // Picking a key implies turning the recipient channel on.
        _recipientOn = true;
        _resultText = null;
      });
    } catch (_) {
      _showSnackBar(strings.errBadKeyFile, isError: true);
    }
  }

  void _clearRecipient() {
    setState(() {
      _recipientOn = false;
      _recipientPub = null;
      _resultText = null;
    });
  }

  /// v2.7.2: one strength implementation for the whole app (fix-03). The
  /// old per-screen score could call "abcd1234" medium while the notes
  /// screen called it weak, and it compared display STRINGS to pick a
  /// colour - both are gone.
  String _passwordStrength(String pw) =>
      pw.isEmpty ? '' : PasswordStrength.label(_strings, PasswordStrength.quality(pw));

  Color _strengthColor(String pw) {
    if (pw.isEmpty) return Colors.transparent;
    return PasswordStrength.color(Theme.of(context), PasswordStrength.quality(pw));
  }

  Future<void> _encrypt() async {
    final strings = _strings;
    final mainPw = _pwController.text;
    final decoyPw = _decoyPwController.text;
    final duressPw = _duressPwController.text;
    // v1.6.0: hybrid ML-KEM branch (password optional).
    final useKem = _recipientOn;

    if (_files.isEmpty) {
      _showSnackBar(strings.errNotFound, isError: true);
      return;
    }

    if (useKem) {
      if (_recipientPub == null) {
        _showSnackBar(strings.errRecipientRequired, isError: true);
        return;
      }
      // With a recipient the password is OPTIONAL: empty = key-only
      // file, non-empty = dual-channel (password OR key).
      if (mainPw.isNotEmpty) {
        if (mainPw.runes.length < 8) {
          _showSnackBar(strings.errPwShort, isError: true);
          return;
        }
        if (mainPw != _pw2Controller.text) {
          _showSnackBar(strings.errPwMismatch, isError: true);
          return;
        }
      }
      // V3 has no decoy/duress slots - guard even though the UI hides
      // them while a recipient is selected.
      if (decoyPw.isNotEmpty || duressPw.isNotEmpty || _decoyFilePath != null) {
        _showSnackBar(strings.errHybridAdvanced, isError: true);
        return;
      }
    } else {
      if (mainPw.runes.length < 8) {
        _showSnackBar(strings.errPwShort, isError: true);
        return;
      }
      if (mainPw != _pw2Controller.text) {
        _showSnackBar(strings.errPwMismatch, isError: true);
        return;
      }
    }

    // ---- Advanced option validation (V2 path only) ----
    if (!useKem) {
      if (decoyPw.isNotEmpty) {
        // v1.3.0: the decoy partition is single-file only.
        if (_files.length > 1) {
          _showSnackBar(strings.errDecoyBatch, isError: true);
          return;
        }
        if (decoyPw.runes.length < 8) {
          _showSnackBar(strings.errPwShort, isError: true);
          return;
        }
        if (decoyPw != _decoyPw2Controller.text) {
          _showSnackBar(strings.errPwMismatch, isError: true);
          return;
        }
        if (decoyPw == mainPw) {
          _showSnackBar(strings.errDecoyPwIdentical, isError: true);
          return;
        }
        if (_decoyFilePath == null) {
          _showSnackBar(strings.errDecoyFileMissing, isError: true);
          return;
        }
      } else if (_decoyFilePath != null) {
        _showSnackBar(strings.errDecoyPwRequired, isError: true);
        return;
      }

      if (duressPw.isNotEmpty) {
        if (duressPw.runes.length < 8) {
          _showSnackBar(strings.errPwShort, isError: true);
          return;
        }
        if (duressPw != _duressPw2Controller.text) {
          _showSnackBar(strings.errPwMismatch, isError: true);
          return;
        }
        if (duressPw == mainPw || duressPw == decoyPw) {
          _showSnackBar(strings.errDuressPwIdentical, isError: true);
          return;
        }
      }
    }

    // V-03: a .vctpub carries no proof of origin, so show the recipient
    // fingerprint and make the user confirm before encrypting to it.
    if (useKem && _recipientPub != null) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(strings.recipientConfirmTitle),
          content: Text(strings.recipientConfirmBody(
              _recipientPub!.name, _recipientPub!.fingerprint)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(strings.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(strings.encryptBtn),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      if (!mounted) return;
    }

    setState(() {
      _processing = true;
      _statusText = strings.statusProcessing;
      _resultText = null;
      _isError = false;
    });

    final options = crypto.EncryptOptions(
      decoyPassword: decoyPw.isNotEmpty ? decoyPw : null,
      decoyFilePath: decoyPw.isNotEmpty ? _decoyFilePath : null,
      duressPassword: duressPw.isNotEmpty ? duressPw : null,
      shredOriginal: _shredOriginal,
    );
    final hybridOptions = crypto.HybridEncryptOptions(
      password: mainPw.isNotEmpty ? mainPw : null,
      recipient: _recipientPub,
      shredOriginal: _shredOriginal,
    );

    // v1.3.0: batch loop - encrypt every selected file in sequence.
    var okCount = 0, failCount = 0, totalBytes = 0;
    final failures = <String>[];
    final okPaths = <String>[];
    String? firstError;
    String? singleOutputPath;
    int? singleOutputSize;
    var anyDecoy = false,
        anyDuress = false,
        anyShredded = false,
        anyKem = false;

    for (var i = 0; i < _files.length; i++) {
      if (mounted) {
        setState(
            () => _statusText = strings.batchEncrypting(i + 1, _files.length));
      }
      final result = useKem
          ? await crypto.encryptFileHybrid(
              _files[i],
              hybridOptions,
              (msg) {
                if (mounted) {
                  setState(() => _statusText = _strings.progressMessage(msg));
                }
              },
            )
          : await crypto.encryptFile(
              _files[i],
              mainPw,
              (msg) {
                if (mounted) {
                  setState(() => _statusText = _strings.progressMessage(msg));
                }
              },
              options: options,
            );
      if (result.success) {
        okCount++;
        totalBytes += result.outputSize ?? 0;
        okPaths.add(result.outputPath ?? _files[i]);
        singleOutputPath = result.outputPath;
        singleOutputSize = result.outputSize;
        anyDecoy = anyDecoy || result.usedDecoy;
        anyDuress = anyDuress || result.usedDuress;
        anyShredded = anyShredded || result.shreddedOriginal;
        anyKem = anyKem || result.usedKem;
        // v1.2.0: local usage statistics (no names/paths recorded).
        unawaited(UsageStats.recordEncrypt(bytes: result.outputSize ?? 0));
      } else {
        failCount++;
        firstError ??= result.error;
        failures.add(
            '${p.basename(_files[i])} — ${strings.errorMessage(result.error ?? '')}');
      }
    }

    if (!mounted) return;

    setState(() {
      _processing = false;
      _okCount = okCount;
      _failCount = failCount;
      _totalBytes = totalBytes;
      _failures = failures;
      _okPaths = okPaths;
      _resultDecoy = anyDecoy;
      _resultDuress = anyDuress;
      _resultShredded = anyShredded;
      _resultKem = anyKem;
      _isError = okCount == 0;

      if (okCount == 0) {
        _resultText = strings.errorMessage(firstError ?? '');
      } else if (failCount > 0) {
        _resultText = strings.batchPartial(okCount, failCount);
      } else {
        _resultText = strings.encSuccess;
      }

      if (okCount == _files.length) {
        // Everything succeeded: safe to drop the passwords.
        _pwController.clear();
        _pw2Controller.clear();
        _decoyPwController.clear();
        _decoyPw2Controller.clear();
        _duressPwController.clear();
        _duressPw2Controller.clear();
        _outputPath = okCount == 1 ? singleOutputPath : null;
        _outputSize = okCount == 1 ? singleOutputSize : totalBytes;
      } else {
        // Keep the password so the user can retry the failed files.
        _outputPath = null;
        _outputSize = null;
      }
      _statusText = strings.statusReady;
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
    final pwStrength = _passwordStrength(_pwController.text);

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.encryptTitle),
        actions: [
          // v1.3.0: help & usage
          IconButton(
            tooltip: strings.helpTitle,
            icon: const Icon(Icons.help_outline),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const HelpScreen()),
            ),
          ),
          // v1.2.0: panic lock - wipe all entered passwords at once
          IconButton(
            tooltip: strings.panicLock,
            icon: const Icon(Icons.gpp_maybe_outlined),
            onPressed: _panicLock,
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
                // Subtitle
                Text(
                  strings.encryptSubtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),

                // File selection (multi-select for batch mode)
                FileSelectionCard(
                  filePath: _files.length == 1 ? _files.first : null,
                  multiLabel: _files.length > 1
                      ? strings.batchSelectedCount(_files.length)
                      : null,
                  hint: strings.selectFile,
                  icon: Icons.upload_file,
                  onTap: _pickFile,
                  onFileDropped: (path) => setState(() {
                    _files
                      ..clear()
                      ..add(path);
                    _resultText = null;
                    _failures = [];
                  }),
                ),
                // v1.3.0: batch file list with per-file removal
                if (_files.length > 1) ...[
                  const SizedBox(height: 12),
                  Card(
                    margin: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (var i = 0; i < _files.length; i++)
                          ListTile(
                            dense: true,
                            leading: SizedBox(
                              width: 22,
                              child: Text(
                                '${i + 1}',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            title: Text(
                              p.basename(_files[i]),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              _files[i],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () => setState(() {
                                _files.removeAt(i);
                                _resultText = null;
                                _failures = [];
                              }),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),

                // ---- Recipient public key (v1.6.0, optional) ----
                Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: Theme(
                    data: theme.copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      initiallyExpanded: false,
                      leading: Icon(
                        _recipientOn ? Icons.key : Icons.vpn_key_outlined,
                        color: _recipientOn
                            ? theme.colorScheme.tertiary
                            : theme.colorScheme.primary,
                      ),
                      title: Text(
                        strings.recipientSection,
                        style: theme.textTheme.titleSmall,
                      ),
                      subtitle: Text(
                        _recipientPub != null
                            ? '${_recipientPub!.name} · ${_recipientPub!.fingerprint} · ${strings.mlkemLabel}'
                            : strings.recipientNone,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: _recipientPub != null
                              ? theme.colorScheme.tertiary
                              : theme.colorScheme.onSurfaceVariant,
                          fontWeight:
                              _recipientPub != null ? FontWeight.w600 : null,
                        ),
                      ),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      children: [
                        Text(
                          strings.recipientHint,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        // v2.5.0 (M7): selecting a recipient silently switched
                        // the file to V3, which has no decoy/duress slots.
                        if (_recipientPub != null) ...[
                          const SizedBox(height: 8),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.info_outline,
                                  size: 16, color: theme.colorScheme.tertiary),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  strings.recipientDeniabilityNote,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.tertiary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _pickRecipient,
                                icon: const Icon(Icons.file_upload_outlined,
                                    size: 18),
                                label: Text(strings.recipientPickBtn),
                              ),
                            ),
                            if (_recipientPub != null) ...[
                              const SizedBox(width: 8),
                              OutlinedButton(
                                onPressed: _clearRecipient,
                                child: Text(strings.recipientClear),
                              ),
                            ],
                          ],
                        ),
                        if (_recipientPub != null) ...[
                          const SizedBox(height: 8),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              strings.recipientUseKey,
                              style: theme.textTheme.bodySmall,
                            ),
                            value: _recipientOn,
                            onChanged: (v) => setState(() => _recipientOn = v),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Password field
                TextField(
                  controller: _pwController,
                  obscureText: _obscurePw,
                  decoration: InputDecoration(
                    labelText: strings.passwordLabel,
                    hintText: strings.passwordHint,
                    prefixIcon: const Icon(Icons.lock),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // v1.2.0: password generator
                        IconButton(
                          tooltip: strings.generatorTitle,
                          icon: const Icon(Icons.casino_outlined),
                          onPressed: _openGeneratorForMain,
                        ),
                        IconButton(
                          icon: Icon(_obscurePw
                              ? Icons.visibility_off
                              : Icons.visibility),
                          onPressed: () =>
                              setState(() => _obscurePw = !_obscurePw),
                        ),
                      ],
                    ),
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                if (pwStrength.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: PasswordStrength.ratioFor(
                                PasswordStrength.quality(_pwController.text)),
                            backgroundColor:
                                theme.colorScheme.surfaceContainerHighest,
                            color: _strengthColor(_pwController.text),
                            minHeight: 6,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        // v1.5.0: append the live entropy estimate.
                        '$pwStrength '
                        '(${PasswordStrength.formatBits(PasswordStrength.estimateBits(_pwController.text))}'
                        '${strings.strengthBits})',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: _strengthColor(_pwController.text),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),

                // Confirm password
                TextField(
                  controller: _pw2Controller,
                  obscureText: _obscurePw2,
                  decoration: InputDecoration(
                    labelText: strings.confirmPasswordLabel,
                    prefixIcon: const Icon(Icons.lock),
                    suffixIcon: IconButton(
                      icon: Icon(_obscurePw2
                          ? Icons.visibility_off
                          : Icons.visibility),
                      onPressed: () =>
                          setState(() => _obscurePw2 = !_obscurePw2),
                    ),
                    border: const OutlineInputBorder(),
                  ),
                ),
                if (_recipientOn) ...[
                  const SizedBox(height: 8),
                  Text(
                    strings.hybridPwOptional,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.tertiary,
                    ),
                  ),
                ],
                const SizedBox(height: 24),

                // ---- Advanced security options (v1.1.0) ----
                // Decoy / duress work in the browser too; secure shred is
                // native-only because a browser cannot overwrite disk
                // blocks (it only drops its in-memory copy).
                Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: Theme(
                    // Remove the expansion tile's internal vertical padding
                    data: theme.copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      initiallyExpanded: false,
                      dense: false,
                      leading: Icon(
                        Icons.enhanced_encryption,
                        color: theme.colorScheme.primary,
                      ),
                      title: Text(
                        strings.advancedOptions,
                        style: theme.textTheme.titleSmall,
                      ),
                      subtitle: Text(
                        strings.advancedOptionsHint,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      children: [
                        // ---- Decoy partition (single-file mode only) ----
                        // v1.6.0: V3 hybrid files have no decoy/duress
                        // slots - show why instead of the sections.
                        if (_recipientOn)
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  size: 18,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    strings.hybridAdvancedDisabled,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else if (_files.length > 1)
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  size: 18,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    strings.batchDecoyDisabled,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          _DecoySection(
                            strings: strings,
                            decoyPwController: _decoyPwController,
                            decoyPw2Controller: _decoyPw2Controller,
                            obscureDecoyPw: _obscureDecoyPw,
                            obscureDecoyPw2: _obscureDecoyPw2,
                            onToggleDecoyPw: () => setState(
                                () => _obscureDecoyPw = !_obscureDecoyPw),
                            onToggleDecoyPw2: () => setState(
                                () => _obscureDecoyPw2 = !_obscureDecoyPw2),
                            decoyFilePath: _decoyFilePath,
                            onPickDecoyFile: _pickDecoyFile,
                            onGenerate: _openGeneratorForDecoy,
                            onChanged: () => setState(() {}),
                          ),
                        // ---- Duress password (not available in V3) ----
                        if (!_recipientOn) ...[
                          const SizedBox(height: 16),
                          _DuressSection(
                            strings: strings,
                            duressPwController: _duressPwController,
                            duressPw2Controller: _duressPw2Controller,
                            obscureDuressPw: _obscureDuressPw,
                            obscureDuressPw2: _obscureDuressPw2,
                            onToggleDuressPw: () => setState(
                                () => _obscureDuressPw = !_obscureDuressPw),
                            onToggleDuressPw2: () => setState(
                                () => _obscureDuressPw2 = !_obscureDuressPw2),
                            onGenerate: _openGeneratorForDuress,
                            onChanged: () => setState(() {}),
                          ),
                        ],
                        const SizedBox(height: 16),

                        // ---- Secure shred (native only) ----
                        if (!isWebPlatform)
                        Card(
                          margin: EdgeInsets.zero,
                          color: theme.colorScheme.secondaryContainer,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                    strings.shredOption,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      color: theme
                                          .colorScheme.onSecondaryContainer,
                                    ),
                                  ),
                                  value: _shredOriginal,
                                  onChanged: (v) =>
                                      setState(() => _shredOriginal = v),
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(
                                      left: 4, right: 4, bottom: 12),
                                  child: Text(
                                    strings.shredHint,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme
                                          .colorScheme.onSecondaryContainer,
                                    ),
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
                const SizedBox(height: 28),

                // Encrypt button
                FilledButton.icon(
                  onPressed: _processing ? null : _encrypt,
                  icon: _processing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.lock),
                  label: Text(strings.encryptBtn),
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
                          if (!_isError) ...[
                            const SizedBox(height: 12),
                            // v1.3.0: batch summary or single-file details
                            if (_failCount > 0) ...[
                              Text(
                                strings.batchPartial(_okCount, _failCount),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onPrimaryContainer,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '${strings.fileSize}: ${_formatSize(_totalBytes)}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onPrimaryContainer,
                                ),
                              ),
                            ] else if (_okCount > 1) ...[
                              Text(
                                strings.batchAllOk(_okCount),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onPrimaryContainer,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '${strings.fileSize}: ${_formatSize(_totalBytes)}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onPrimaryContainer,
                                ),
                              ),
                            ] else if (_outputPath != null) ...[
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
                            ],
                            if (isMobileApp) ...[
                              const SizedBox(height: 8),
                              Text(
                                strings.mobileEncHint,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onPrimaryContainer,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                            if (isWebPlatform && _okPaths.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                strings.webDownloadHint,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onPrimaryContainer,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton.tonalIcon(
                                  onPressed: _shareOutputs,
                                  icon: const Icon(Icons.download_outlined),
                                  label: Text(strings.downloadBtn),
                                ),
                              ),
                            ],
                            if (_resultDecoy ||
                                _resultDuress ||
                                _resultShredded ||
                                _resultKem)
                              const SizedBox(height: 8),
                            if (_resultDecoy ||
                                _resultDuress ||
                                _resultShredded ||
                                _resultKem)
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  if (_resultKem)
                                    _ResultChip(
                                      icon: Icons.vpn_key,
                                      label: strings.resultKemUsed,
                                      color:
                                          theme.colorScheme.onPrimaryContainer,
                                    ),
                                  if (_resultDecoy)
                                    _ResultChip(
                                      icon: Icons.theater_comedy,
                                      label: strings.resultDecoyUsed,
                                      color:
                                          theme.colorScheme.onPrimaryContainer,
                                    ),
                                  if (_resultDuress)
                                    _ResultChip(
                                      icon: Icons.local_fire_department,
                                      label: strings.resultDuressUsed,
                                      color:
                                          theme.colorScheme.onPrimaryContainer,
                                    ),
                                  if (_resultShredded)
                                    _ResultChip(
                                      icon: Icons.delete_forever,
                                      label: strings.resultShredded,
                                      color:
                                          theme.colorScheme.onPrimaryContainer,
                                    ),
                                ],
                              ),
                            // v1.3.0: per-file failure list (partial success)
                            if (_failures.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              for (final f in _failures.take(4))
                                Text(
                                  '• $f',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.error,
                                  ),
                                ),
                              if (_failures.length > 4)
                                Text(
                                  '+${_failures.length - 4} …',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.error,
                                  ),
                                ),
                            ],
                            // v1.4.0: share / save outputs (mobile)
                            if ((isMobileApp) &&
                                _okPaths.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              // v1.5.0: primary full-width action on
                              // mobile - the guaranteed way to get the
                              // outputs out (Files app flakiness).
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton.tonalIcon(
                                  onPressed: _shareOutputs,
                                  icon: const Icon(Icons.share_outlined),
                                  label: Text(strings.shareBtn),
                                ),
                              ),
                            ],
                          ],
                          // v1.3.0: per-file failure list (total failure)
                          if (_isError && _failures.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            for (final f in _failures.take(4))
                              Text(
                                '• $f',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onErrorContainer,
                                ),
                              ),
                            if (_failures.length > 4)
                              Text(
                                '+${_failures.length - 4} …',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onErrorContainer,
                                ),
                              ),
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

/// Small labeled chip shown in the success card.
class _ResultChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _ResultChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Decoy partition section: decoy password x2 + decoy file picker.
class _DecoySection extends StatelessWidget {
  final AppStrings strings;
  final TextEditingController decoyPwController;
  final TextEditingController decoyPw2Controller;
  final bool obscureDecoyPw;
  final bool obscureDecoyPw2;
  final VoidCallback onToggleDecoyPw;
  final VoidCallback onToggleDecoyPw2;
  final String? decoyFilePath;
  final VoidCallback onPickDecoyFile;
  final VoidCallback onGenerate;
  final VoidCallback onChanged;

  const _DecoySection({
    required this.strings,
    required this.decoyPwController,
    required this.decoyPw2Controller,
    required this.obscureDecoyPw,
    required this.obscureDecoyPw2,
    required this.onToggleDecoyPw,
    required this.onToggleDecoyPw2,
    required this.decoyFilePath,
    required this.onPickDecoyFile,
    required this.onGenerate,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      color: theme.colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.theater_comedy,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  strings.decoySection,
                  style: theme.textTheme.titleSmall,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              strings.decoyPwHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: decoyPwController,
              obscureText: obscureDecoyPw,
              decoration: InputDecoration(
                labelText: strings.decoyPwLabel,
                hintText: strings.optionalHint,
                prefixIcon: const Icon(Icons.theater_comedy),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: strings.generatorTitle,
                      icon: const Icon(Icons.casino_outlined),
                      onPressed: onGenerate,
                    ),
                    IconButton(
                      icon: Icon(obscureDecoyPw
                          ? Icons.visibility_off
                          : Icons.visibility),
                      onPressed: onToggleDecoyPw,
                    ),
                  ],
                ),
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) => onChanged(),
            ),
            if (decoyPwController.text.isNotEmpty) ...[
              const SizedBox(height: 8),
              TextField(
                controller: decoyPw2Controller,
                obscureText: obscureDecoyPw2,
                decoration: InputDecoration(
                  labelText: strings.confirmPasswordLabel,
                  prefixIcon: const Icon(Icons.theater_comedy),
                  suffixIcon: IconButton(
                    icon: Icon(obscureDecoyPw2
                        ? Icons.visibility_off
                        : Icons.visibility),
                    onPressed: onToggleDecoyPw2,
                  ),
                  border: const OutlineInputBorder(),
                ),
                onChanged: (_) => onChanged(),
              ),
            ],
            const SizedBox(height: 8),
            // Decoy file picker row
            Row(
              children: [
                Expanded(
                  child: Text(
                    decoyFilePath != null
                        ? '${strings.decoyFileLabel}: ${p.basename(decoyFilePath!)}'
                        : strings.decoyFileHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: decoyFilePath != null
                          ? theme.colorScheme.onSurface
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: onPickDecoyFile,
                  icon: const Icon(Icons.attach_file, size: 18),
                  label: Text(
                    decoyFilePath != null
                        ? strings.browse
                        : strings.decoyFileLabel,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Duress password section: red-tinted warning card.
class _DuressSection extends StatelessWidget {
  final AppStrings strings;
  final TextEditingController duressPwController;
  final TextEditingController duressPw2Controller;
  final bool obscureDuressPw;
  final bool obscureDuressPw2;
  final VoidCallback onToggleDuressPw;
  final VoidCallback onToggleDuressPw2;
  final VoidCallback onGenerate;
  final VoidCallback onChanged;

  const _DuressSection({
    required this.strings,
    required this.duressPwController,
    required this.duressPw2Controller,
    required this.obscureDuressPw,
    required this.obscureDuressPw2,
    required this.onToggleDuressPw,
    required this.onToggleDuressPw2,
    required this.onGenerate,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      color: theme.colorScheme.errorContainer.withOpacity(0.35),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.local_fire_department,
                  size: 20,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(width: 8),
                Text(
                  strings.duressSection,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.onErrorContainer,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              strings.duressPwHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onErrorContainer,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: duressPwController,
              obscureText: obscureDuressPw,
              decoration: InputDecoration(
                labelText: strings.duressSection,
                hintText: strings.optionalHint,
                prefixIcon: const Icon(Icons.local_fire_department),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: strings.generatorTitle,
                      icon: const Icon(Icons.casino_outlined),
                      onPressed: onGenerate,
                    ),
                    IconButton(
                      icon: Icon(obscureDuressPw
                          ? Icons.visibility_off
                          : Icons.visibility),
                      onPressed: onToggleDuressPw,
                    ),
                  ],
                ),
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) => onChanged(),
            ),
            if (duressPwController.text.isNotEmpty) ...[
              const SizedBox(height: 8),
              TextField(
                controller: duressPw2Controller,
                obscureText: obscureDuressPw2,
                decoration: InputDecoration(
                  labelText: strings.confirmPasswordLabel,
                  prefixIcon: const Icon(Icons.local_fire_department),
                  suffixIcon: IconButton(
                    icon: Icon(obscureDuressPw2
                        ? Icons.visibility_off
                        : Icons.visibility),
                    onPressed: onToggleDuressPw2,
                  ),
                  border: const OutlineInputBorder(),
                ),
                onChanged: (_) => onChanged(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
