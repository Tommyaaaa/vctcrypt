import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math' show Random;
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

const _prefix = 'vctcrypt.devicekey.';

const _storage = FlutterSecureStorage(
  aOptions: AndroidOptions(encryptedSharedPreferences: true),
  iOptions:
      IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
  mOptions: MacOsOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device),
);

final _localAuth = LocalAuthentication();

/// v3.0.1 (AF-13): local_auth (BiometricPrompt / Touch ID / Windows Hello)
/// has no Linux implementation, so the keychain option is only offered on
/// platforms that can actually gate the device key.
bool get keyVaultSupported =>
    Platform.isAndroid ||
    Platform.isIOS ||
    Platform.isMacOS ||
    Platform.isWindows;

/// True when the device exposes a usable biometric / system-auth check.
Future<bool> biometricAvailable() async {
  try {
    final supported = await _localAuth.isDeviceSupported();
    final canCheck = await _localAuth.canCheckBiometrics;
    return supported && canCheck;
  } catch (_) {
    return false;
  }
}

/// Ask for biometric / device-credential confirmation. Returns true only
/// when the user authenticated. v3.0.1 (AF-13): when no gate is available
/// this returns false instead of silently skipping authentication - a
/// keychain key must not be readable with zero gating.
Future<bool> authenticateBiometric(String reason) async {
  try {
    if (!await biometricAvailable()) return false;
    return await _localAuth.authenticate(
      localizedReason: reason,
      options: const AuthenticationOptions(
        biometricOnly: false,
        stickyAuth: true,
      ),
    );
  } catch (_) {
    return false;
  }
}

Future<Uint8List?> readDeviceKey(String id) async {
  try {
    final v = await _storage.read(key: '$_prefix$id');
    if (v == null) return null;
    final bytes = base64Decode(v);
    if (bytes.length != 32) return null;
    return Uint8List.fromList(bytes);
  } catch (_) {
    return null;
  }
}

Future<void> storeDeviceKey(String id, Uint8List key) async {
  await _storage.write(key: '$_prefix$id', value: base64Encode(key));
}

Future<void> deleteDeviceKey(String id) async {
  try {
    await _storage.delete(key: '$_prefix$id');
  } catch (_) {}
}

Uint8List generateDeviceKey() {
  final rng = Random.secure();
  final b = Uint8List(32);
  for (var i = 0; i < 32; i++) {
    b[i] = rng.nextInt(256);
  }
  return b;
}
