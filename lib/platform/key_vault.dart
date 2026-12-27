/// v3.0.0: OS keychain-backed device keys + biometric gate.
///
/// Native builds keep a random 32-byte device key in the platform secure
/// store (iOS/macOS Keychain, Android Keystore-backed EncryptedSharedPrefs,
/// Windows Credential Locker, Linux libsecret). Web builds have no such
/// store, so the feature is hidden there.
export 'key_vault_io.dart' if (dart.library.html) 'key_vault_web.dart';
