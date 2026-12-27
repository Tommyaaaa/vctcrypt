import 'dart:typed_data';

/// The browser has no OS keychain; keychain-wrapped keys are hidden on web.
bool get keyVaultSupported => false;

Future<bool> biometricAvailable() async => false;

Future<bool> authenticateBiometric(String reason) async => false;

Future<Uint8List?> readDeviceKey(String id) async => null;

Future<void> storeDeviceKey(String id, Uint8List key) async {
  throw UnsupportedError('No OS keychain in the browser');
}

Future<void> deleteDeviceKey(String id) async {}

Uint8List generateDeviceKey() => Uint8List(32);
