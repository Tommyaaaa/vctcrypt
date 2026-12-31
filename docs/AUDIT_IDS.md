# Audit ID index

VCTCrypt's security reviews assign short IDs to every finding. They appear in
release notes, code comments and tests so a finding can be traced from report
to fix. This file is the compact index; the authoritative detail for older
rounds lives in the changelog screen and the release notes of the matching
version.

Status legend: **fixed** = code + regression test (where testable);
**documented** = accepted trade-off recorded in docs; **open** = known gap.

## v3.0.2 (AH / 补充 round on 3.0.1 + earlier AF/AG debt)

| ID | Finding | Status | Evidence |
|----|---------|--------|----------|
| AH-01 | "Clear stored keys" deleted `vctcrypt.key.*` but left the `vctcrypt.keysPersist` flag, so the switch stayed on and new keys were saved again | fixed | `vfs_web.dart` `clearPersistedKeys()` removes `_lsPersistFlag`; `test/vfs_web_test.dart` browser test |
| AH-03 / 补充-1 | Duress tag only checked on the password path; recipient/KEM-only files could never trigger it | fixed | `v5EncryptFile` rejects recipient keys + duress (`DURESS_WITHOUT_PASSWORD`); GUI/CLI surface the code; spec §9.1; `test/v5_test.dart` |
| AH-02 | Release notes/help implied duress survives all tampering; rewriting in-range KDF params disables the trap and makes the file unreadable | documented | Help screen duress entry (5 languages), release notes 3.0.2, `docs/V5_SPEC.md` §6.1 KDF-parameter exception |
| 补充-3 | Duress destruction only overwrites the first 4 KiB (`quick`) | documented | Help screen + release notes + `docs/V5_SPEC.md` §6.1 / §9.1 state quick 4 KB overwrite + unlink; not a media-erase guarantee |
| 补充-2 | Argon2id had no official reference vector | fixed | RFC 9106 §5.3 test vector KAT in `test/v5_test.dart` |
| 补充-4 | Old kpar 0x03 private-key containers carry an unauthenticated display name | fixed | `isLegacyKeyNameUnauthenticated`; one-time warning dialog from keys import / decrypt unlock (`maybeWarnLegacyKeyName`) |
| 补充-5 | `encapsulate(pk, [nonce])` exposed deterministic randomness on the public API | fixed | production `encapsulate(pk)` always CSPRNG; deterministic variant renamed `encapsulateDeterministic` (test/tool only) |
| AF-01 (old) | Legacy V1-V4 write failures reported `CORRUPT` instead of `IO_ERROR` | fixed | `_writeDecrypted` + legacy decrypt catch-alls map I/O failures to `IO_ERROR` |
| AF-02 (old) | `writeBytes` had no in-memory store ceiling | fixed | `vfs_web.dart` enforces 256 MB total and throws `VfsLimitException('MEMORY_FULL')` |
| AF-03 / AG-01 (old) | Multi-select / drag-drop rejections were silent | fixed | `lastPickRejectedCount` / `lastPickRejectedCode`; `FileSelectionCard.onFileRejected`; snackbars on Encrypt/Decrypt/Notes |
| AF-04 (old) | Memory full and single file too large shared one message | fixed | `FILE_TOO_LARGE` vs `MEMORY_FULL` error codes and `errMemoryFull` copy |
| AF-05 (old) | New decrypt container kept previous result/download button | fixed | `_resetResult()` on pick, drop and launch intent |
| AF-06 (old) | i18n gate only checked `tr()`; Help `_p()` calls unchecked | fixed | `test/i18n_coverage_test.dart` parses every `_p()` call and requires five non-empty translations |
| AF-07 (old) | Windows reserved names missed `CONIN$` / `CONOUT$` | fixed | `vct_names.dart` / `vct_keys.dart` reserved sets + test |
| AG-03 (old) | Notes screen was outside web memory governance | fixed | `notes_screen.dart` tracks `_ownedPaths`, wipes picked/output copies on reset, auto-lock and dispose |
| AH-04 | CLI `info` printed raw exception text | fixed | `bin/vctcrypt.dart` maps errors to `FILE_NOT_FOUND` / `CORRUPT` / `IO_ERROR` |
| AH-05 | >200-byte decrypted names truncated with `allowMalformed` (U+FFFD tail) | fixed | shared `truncateUtf8` in `vct_names.dart`, used by sanitizer and V5 payload header |
| AH-06 | File names starting with `-` were skipped as options | fixed | GUI launch args accept `--` and any non-option arg; CLI `_parse` `--` documented |

## v3.0.1 (AF / W / V round, report on 3.0.0)

| ID | Finding | Status | Evidence |
|----|---------|--------|----------|
| AF-01 | No-decoy filler used a 32-bit xorshift PRNG, so "no decoy" was detectable/forgeable | fixed | `_FillerStream` + `FastAesCtr` (OS-seeded AES-256-CTR); `test/v5_test.dart` + `test/fast_gcm_test.dart` |
| AF-04 / W-12 | Duress repeat attempt differs from a wrong password because the container is destroyed | documented | `docs/V5_SPEC.md` §6.1; help screen wording now says first attempt matches, later attempts see the file missing; `test/v5_test.dart` |
| AF-05a | Table-driven pure-Dart AES is not hardened against local cache-timing attackers | documented | `docs/V5_SPEC.md` §8 implementation note |
| AF-05c | Recipient key scan returned early and leaked slot index / real-vs-decoy timing | fixed | `v5DecryptKey` scans both partitions fully before decrypting |
| AF-05d | Web `ByteWriter` accumulated unbounded plaintext/output in memory | fixed | `VfsLimitException` + 192 MiB writer cap in `lib/platform/vfs_web.dart` |
| AF-07 | CLI examples encouraged `-p <password>` on the command line | fixed | hidden prompt / piped stdin by default; docs use env vars; `bin/vctcrypt.dart` |
| AF-09 | Help text still described V3/V4 limits ("no decoy", "impossible to tell", old CLI examples) | fixed | `lib/screens/help_screen.dart`, `lib/i18n/strings.dart` (5 languages) |
| AF-10 | Missing regression coverage for filler randomness, duress tamper, decoy shredding | fixed | new cases in `test/v5_test.dart` and `test/fast_gcm_test.dart` |
| AF-11 | Recipient keys + decoy partition allowed; a private key bypassed the decoy and opened the real data | fixed | `DECOY_WITH_RECIPIENTS` in `v5EncryptFile`; GUI validation; spec §9.1 |
| AF-12 | A one-byte append/truncate/flag change disabled duress destruction | fixed | duress tag checked before structural validation (§6.1); regression test covers append/truncate/flags |
| AF-13 | Keychain unlock returned `true` when no biometric/device gate existed (Linux); generated keys could not be gated | fixed | `key_vault_io.dart`: `keyVaultSupported` platform list, `authenticateBiometric` returns `false` without a gate; key generation refuses |
| AF-14 | Panic lock left selected web copies and decrypted note clipboard behind | fixed | `encrypt_screen.dart` / `decrypt_screen.dart` wipe web copies and clear selections; `notes_screen.dart` arms clipboard clear |
| AF-15 | `--shred` / shred-original did not shred the decoy source file | fixed | `v5EncryptFile` shreds decoy source after verification; regression test |
| AF-16 | Decrypt-side Argon2id accepted 256 MiB / 10 passes (small-file DoS) | fixed | caps lowered to 64 MiB / 3 passes on both encrypt and decrypt; regression test |
| AF-17 | File info dialog had no V5 branch and displayed V1 with old cipher text | fixed | `file_info_dialog.dart` + `infoFormatV5` / `infoAlgoV5` / `infoKdfV5` |
| AF-18 | Multi-file drag-and-drop kept only the first file | fixed | `file_drop_zone.dart` imports every dropped file; encrypt screen appends |
| AF-19 | Settings "Algorithm" block still advertised v1.2 / PBKDF2 600k | fixed | `aboutAlgoValue` updated in five languages |
| AF-20 | CLI subcommands had no `--help` | fixed | `vctcrypt <cmd> --help` |
| W-10 | Web build persisted private keys to localStorage by default | fixed | session-only default, opt-in toggle, "Clear stored keys" button, keys screen note |
| V-03 | TOFU pinning for recipient public keys | open | recipient confirmation dialog shows full fingerprint each time; persistent pin store not yet implemented |
| V-15 | Passwords are not NFC-normalised before Argon2id | open | deferred: normalising now would break existing containers encrypted with NFD input |

### Notes on AF-12

The duress tag depends on the Argon2id parameters stored in the prefix, so a
container whose parameters are rewritten *inside* the accepted range cannot be
checked for duress (the tag no longer matches), and parameters outside the
range are rejected as `CORRUPT` without running any KDF (AF-16). In both cases
the real password also fails, so the data stays unreadable; the destruction
guarantee applies to all other byte mutations (append, truncate, flags,
version, body edits).

## v3.0.0 (AF round, report on 2.8.0)

The 3.0.1 rows above track the follow-up report on 3.0.0. The original 3.0.0
report items that shaped the V5 design (streaming chunks, Argon2id, multi-
recipient, deniable slots, keychain keys, CLI) are documented in the v3.0.0
entry of the changelog and in `docs/V5_SPEC.md`.

## Earlier rounds

| Round | Version | IDs | Where |
|-------|---------|-----|-------|
| AD | 2.7.10 | AD-01, AD-02, AD-04, AD-05, AD-06, AD-07, AD-10 | changelog 2.7.10 |
| AE | 2.8.0 | AE-01 … AE-08 | changelog 2.8.0 |
| AB / AA / Z / Y / X / C / A / N / H / S / T | 2.5.0 – 2.7.9 | see each changelog entry | changelog screen / GitHub releases |
