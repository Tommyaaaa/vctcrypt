# VCTCrypt

Streaming AES-256-GCM file encryption (V5 container) with Argon2id, ML-KEM-768 multi-recipient keys and a modern Flutter (Material Design 3) UI — one codebase, five platforms: Windows, macOS, Linux, Android, iOS — plus a shared-core CLI.

三重 AES-256-GCM 文件加密工具，采用 Flutter (Material Design 3) 界面，一套代码支持 Windows / macOS / Linux / Android / iOS。

## Features

- **3.0.4 Material 3 Expressive UI corrections (pure UI)**: the bottom navigation now matches the real M3 Expressive flexible navigation bar spec — a 64dp surface-container dock with a 56×32 secondary-container active pill around the selected icon, 24dp icons, label below (centred horizontal items on medium windows) instead of the nested pill-in-pill dock; Settings selectors were rebuilt as M3 standard button groups — language is a vertical selector with primary-filled stadium selection, theme is a horizontal selector of separate surface-container-high pills with icon above label (matching the M3 Expressive reference), and the Notes screen top selector uses the same horizontal group; fixed the large blank area above the duress card caused by OutlinedButton/FilledButton carrying an infinite minimum width inside Rows/Wrap (the decoy file picker row now renders). No crypto, storage or format changes
- **3.0.3 Material 3 Expressive UI & readability**: floating pill bottom navigation bar with animated active indicator (phones/tablets/typical desktop-web windows) plus a floating rounded rail on ultra-wide windows; new expressive selectors in Settings (language select field + bottom sheet, connected button group for theme mode, shape-morphing choice pills for auto-lock/start page/clipboard, animated accent swatches, tonal section headers); static Noto Sans SC Medium/Bold/Black fonts replace the variable font whose default Thin master made text faint on white backgrounds. Audit fixes: key-path duress advisory (AI-01), 384 MB web store budget so 160 MB containers decrypt (AI-02), stricter launch argument parsing (AI-03), dropped-file read error (AI-04), per-container legacy key warnings (AI-05), typed decrypt error classification (AI-06), shared UTF-8 truncation (AI-07), typed CLI error mapping (AI-08), inline duress limits (AI-09). Proactive fixes: web key copies wiped on clear/dispose/auto-lock and a safer async advisory path
- **3.0.2 Material 3 Expressive-style refresh**: emphasised motion curves / fade-through page transitions, pill buttons, 28dp cards, a stronger display/headline type hierarchy, new expressive list items, and a calmer Encrypt screen (the large VCTCrypt gradient hero card was removed). Flutter 3.24 predates the official M3 Expressive library and the Android Compose dependency does not apply, so the expressive layer is dependency-free (`lib/widgets/expressive.dart`)
- **3.0.2 security & audit follow-ups**: "Clear stored keys" also turns the persistence switch off (AH-01); duress + recipient keys are rejected (`DURESS_WITHOUT_PASSWORD`, AH-03 / 补充-1); honest notes that duress is a quick 4 KB wipe and that in-range KDF parameter rewrites disable the trap (AH-02 / 补充-3); Argon2id pinned to the RFC 9106 test vector; one-time warning for old kpar 0x03 key names; legacy V1-V4 write failures report IO_ERROR; web `writeBytes` 256 MB cap with distinct MEMORY_FULL handling; visible multi-select/drop rejections; decrypt result reset on new container; i18n gate extended to Help `_p()`; CONIN$/CONOUT$ reserved; notes web copies wiped; CLI error-code mapping, shared UTF-8 truncation and `--` path support
- **Fresh 3.0.1 look**: ocean-blue default palette (the old deep purple is retired), refined Material 3 cards/navigation, soft tab transitions and a one-shot "What's new" sheet
- **3.0.1 security hardening**: CSPRNG decoy filler (OS-seeded AES-256-CTR, no more xorshift), duress destroys tampered containers, recipients and decoy partition are mutually exclusive, decoy source files are shredded too, decrypt-side Argon2id capped at 64 MiB / 3 passes, web keys session-only by default with opt-in persistence and a clear button, panic lock drops selections, CLI hidden password prompt and per-command `--help`. Audit index: [`docs/AUDIT_IDS.md`](docs/AUDIT_IDS.md)
- **V5 streaming container** (v3.0.0): files are encrypted in 1 MiB AES-256-GCM chunks with the chunk index, length, final flag and a header MAC bound into every AAD. Memory use is constant, so the old 64 MB ceiling is gone — multi-gigabyte videos, VM images and photo archives work. Byte-level spec: [`docs/V5_SPEC.md`](docs/V5_SPEC.md)
- **Argon2id** (v3.0.0): password wraps and the duress tag use Argon2id (OWASP 19 MiB / t=2 / p=1); decryption always performs the real, decoy and duress derivations with identical work
- **Multi-recipient** (v3.0.0): wrap the content key to up to 32 `.vctpub` keys; any one private key or the password opens the file
- **CLI** (v3.0.0): `vctcrypt` (Linux / macOS / Windows) links the same pure-Dart core as the GUI — `encrypt`, `decrypt`, `keygen`, `info`
- **System keychain keys** (v3.0.0): new `.vctkey` containers (kpar 0x05) are wrapped by a device key stored in Keychain / Keystore / TPM and unlocked with Face ID / Touch ID / Windows Hello
- **System integration** (v3.0.0): Windows Explorer context menu (`scripts/windows_context_menu.ps1`), macOS Finder Quick Actions (bundled in the DMG), Android share target, and file-path launch arguments
- **Checksum / hash tool** (v2.3.0): compute SHA-256 / SHA-512 / SHA-3-256 of any file — streamed, so huge files work without filling memory — and compare it against an expected value to verify integrity
- **Multilingual policies** (v2.3.0): Privacy Policy and Terms of Use are fully translated into all five UI languages
- **Five UI languages** (English / 简体中文 / Français / Deutsch / Tiếng Việt) · v2.7.6 replaced the Chữ Nôm locale with Vietnamese and removed the bundled TH-Feon font (~25 MB smaller builds)
- **Vertical language picker** (v2.2.5): the Settings language selector is a vertical list, so every language name reads in full horizontally
- **In-app update check** (v2.7.6, hardened in v2.7.7 / v2.7.8): Settings → Check for updates queries the latest GitHub release and shows the version, notes, a download link and the asset's published SHA-256; it is the only network request the app ever makes, and only when you tap it. v2.7.7 validates every URL against an allow-list, disables redirects on native, sanitizes the response text and size-caps the body. v2.7.8 reads the SHA-256 from the release notes the app already fetched (so it shows on every platform with no extra request) and offers an optional `gh.dpik.top` mirror download for when GitHub is slow or blocked
- **v2.7.7 security hardening**: release version comparison uses an anchored regex with pre-release ordering; a CI gate asserts every English string has a Vietnamese translation (no silent English fallback); a V1 wrong password now does equal PBKDF2 work to a correct one; web file names strip bidi/zero-width/control characters and decrypted plaintext is zeroized after download
- **v2.7.8 follow-ups**: the web same-path check is now genuinely case-sensitive (matching the case-sensitive in-memory store); release notes keep their line breaks; the update URL allow-list resolves `..` before matching; the update response is read as a size-capped stream
- **v2.7.9 follow-ups**: the privacy policy discloses the optional third-party mirror (gh.dpik.top) in all five languages and the mirror button only appears when a SHA-256 is shown; the update check uses one overall deadline so a slow response cannot hang it; the mirror URL allow-list requires an exact prefix and rejects `..`; CI re-embeds checksums when they change (no stale hashes); the update dialog strips raw Markdown tables/headings; tests now cover the checksum parser, mirror allow-list and case-sensitive path check
- **v2.7.10 attacker-perspective fixes**: new V4 files commit the decoy slot's exact length and bytes into the real partition's authentication, so a keyless trim/append (or any decoy byte flip) can no longer leave the real payload readable while breaking the decoy (AD-01); panic lock / auto-lock clears the result card, output path and web plaintext on Encrypt and Decrypt (AD-02); malformed length fields are reported as CORRUPT instead of leaking raw exception text (AD-06); V3 rejects trailing bytes after the tag (AD-10); generated key names are sanitised and cut on a UTF-8 boundary (AD-05); the web store is capped at 64 MB per file / 128 MB total (AD-04); Android sets `allowBackup=false` and `FLAG_SECURE` (AD-07); the workflow runs read-only except the release job (AD-03)
- **v2.8.0 audit follow-ups**: every Help & Usage entry is now translated into Vietnamese, French and German instead of falling back to Chinese; the remaining four raw-exception paths are closed (encrypt, hybrid encrypt, private-key decrypt, notes decrypt); the web picker applies 64 MB to plaintext and 160 MB to `.VCT` containers, refuses over-budget picks with a message and never evicts a file a screen still holds; all decrypted outputs are tracked and wiped when the screen closes or resets; read/write failures report `IO_ERROR` and V3 trailing bytes report `TRAILING_DATA`; GitHub actions are pinned to commit SHAs and `unzip` to 6.0; notes decrypt as strict UTF-8; Windows-invalid key file names are repaired
- **Verification-key hardening** (v2.1.0): the password verification key now uses the same 600K PBKDF2 iterations as the encryption keys, so offline password guessing is no easier than attacking the files themselves; files written by older versions remain fully compatible via automatic legacy fallback
- **Faster crypto on mobile** (v2.1.0): platform-native acceleration — Android gets native PBKDF2 and AES-GCM, iOS/macOS get native AES-GCM, desktop moves crypto off the UI thread. Same algorithms, same output
- **Triple AES-256-GCM** (`VCT-Crypt`): three independent key layers, PBKDF2-SHA256 with 600,000 iterations
- **Recipient keys / ML-KEM-768** (v1.6.0): optional post-quantum encryption (NIST FIPS 203). Generate a key pair on the Keys tab, encrypt to someone's `.vctpub` public key, open files with your `.vctkey` private key. The password becomes optional - dual-channel or key-only files
- **Decoy partition** (v1.1.0): a second password reveals an innocent decoy file instead of the real one
- **Duress password** (v1.1.0): entering it during decryption permanently shreds the encrypted file
- **Deniable by design**: every V5 file always contains equal-length real and decoy bodies (CSPRNG filler when no decoy is set) and every older file contains all advanced slots — nobody can prove a decoy or duress password exists. The first duress attempt is indistinguishable from a wrong password; it then destroys the container
- **Secure shred** (v1.1.0): overwrite the original with random data after verified encryption
- **Auto-lock** (v1.1.0): clear entered passwords after inactivity (1/5/10/30 min)
- **Password generator** (v1.2.0): CSPRNG-based, per-class guarantees, live strength estimation
- **File inspector** (v1.2.0): read .VCT header metadata without any password (format, sizes, algorithm) — never leaks slot usage
- **Usage statistics** (v1.2.0): local-only counters (files, bytes, decoys, duress triggers); no names, no paths, no telemetry
- **Panic lock** (v1.2.0): one tap wipes every password field in the app
- **Onboarding & help center** (v1.3.0): a 4-page first-launch guide plus an expandable FAQ covering every feature
- **Batch encryption** (v1.3.0): encrypt many files in one run with per-file results and retry-friendly failures
- **Clipboard auto-clear** (v1.3.0): KeePass-style — copied passwords are wiped from the clipboard automatically
- **Personalization** (v1.3.0, refreshed v3.0.1): 8 accent colors (ocean blue default), choice of start page, five UI languages
- **iOS Files app fix + share sheet** (v1.4.0): outputs now use atomic writes (temp file + rename) so iOS's Files app reliably shows them in *On My iPhone → VCTCrypt*; a share/save button on the result cards stores files anywhere via the system sheet
- **App icon & name** (v1.4.0): Material Design shield, black on white; display name unified to VCTCrypt on all platforms
- **Other section** (v2.0.0): About (icon, name, website, author, AGPL-3.0 license), Donate (bundled Alipay QR — "free, open-source, ad-free; donate to support development"), Policies & Terms (bundled privacy policy and terms of use), and a full Changelog
- **Multilingual UI** (v2.2.5): English · 简体中文 · Français · Deutsch · Tiếng Việt (v2.7.6), light / dark / system themes
- **Desktop & mobile layouts**: NavigationRail on wide screens, NavigationBar on phones; drag-and-drop on desktop

## File format

| Version | Magic | Notes |
|---------|-------|-------|
| V1 | `VCTCRYPT1\0\0\0` | Classic triple-GCM format, byte-compatible with the CLI releases |
| V2 | `VCTCRYPT2\0\0\0` | Adds always-present decoy + duress slots (332-byte header) |
| V3 | `VCTCRYPT3\0\0\0` | Hybrid envelope: random CEK wrapped by password and/or ML-KEM-768 recipient key (1394-byte header) |
| V4 | `VCTCRYPT4\0\0\0` | Authenticated header + HKDF key split (legacy advanced, 334-byte header) |
| V5 | `VCTCRYPT5\0\0\0` | **Current default**: streaming AES-256-GCM chunks, Argon2id wraps, up to 32 ML-KEM-768 slots, equal-length real/decoy bodies, duress tag (header 340 + 2·N·1148 bytes) |

All formats remain readable. Since v3.0.0 every file written by the app and CLI uses **V5**; V1–V4 are still decrypted (V3 hybrid files and legacy V4 files open unchanged). See [`docs/V5_SPEC.md`](docs/V5_SPEC.md) for the byte-level layout.

The **runtime performs no background network requests**. The only request is the optional *Check for updates* action (v2.7.6), which you trigger yourself and which contacts `https://api.github.com`; the web build's CSP allows only `'self'`, `blob:` and that host. Those security headers ship in [`web/_headers`](web/_headers), which the official Cloudflare Pages deployment honours; a static host that ignores that file (e.g. plain GitHub Pages) will not apply them, so deploy behind a host/CDN that does. The old translation tooling that contacted MyMemory / Google was removed in v2.7.6.

## Testing

The ML-KEM-768 implementation is cross-validated against Go's standard library (`crypto/mlkem`, FIPS 203): the same seed derives the same keys, Dart↔Go encapsulation/decapsulation agree, and tampered ciphertexts are implicitly rejected. Deterministic KAT vectors are checked in via `test/mlkem768_kat.json` (generated by `tool/mlkem_interop.dart`).

```bash
flutter test          # KAT + key containers + V1-V4 legacy + V5 streaming/deniability/multi-recipient + 3.0.1 AF regression tests
dart compile exe bin/vctcrypt.dart -o vctcrypt-cli   # CLI binary
```

## CLI & system integration

```bash
# Passwords are prompted with echo disabled (or read from the first line of
# piped stdin), so they stay out of shell history and `ps`.
vctcrypt encrypt secret.pdf -o secret.VCT
vctcrypt decrypt secret.VCT -o secret.pdf
vctcrypt keygen Alice -o keys/
vctcrypt encrypt report.zip -k keys/Alice.vctpub -k keys/Bob.vctpub -o report.VCT
vctcrypt decrypt report.VCT -k keys/Alice.vctkey
VCTCRYPT_KEY_PASSWORD='key-wrap-password' \
  vctcrypt decrypt report.VCT -k keys/Alice.vctkey -o report.zip
vctcrypt info report.VCT
vctcrypt encrypt --help        # every subcommand has its own --help
```

For scripts and CI use the environment variables `VCTCRYPT_PASSWORD`,
`VCTCRYPT_KEY_PASSWORD`, `VCTCRYPT_DECOY_PASSWORD`,
`VCTCRYPT_DURESS_PASSWORD` (or pipe the password on stdin) instead of `-p`.
`--shred` overwrites and deletes the input file (and the decoy source) after
verification — best effort only on SSDs, snapshots and copy-on-write/FUSE
filesystems. The prebuilt CLI packages are x64 for Linux/macOS/Windows; on
Android/Termux run the CLI from source with `dart run bin/vctcrypt.dart` (the
CLI also picks the desktop-style output path when run outside the mobile app).

* **Windows**: run `windows_context_menu.ps1` from the unzipped release folder
  (HKCU only, no admin). Adds *Encrypt with VCTCrypt* / *Decrypt with VCTCrypt*.
* **macOS**: run `Install Quick Actions.command` from the DMG, then use
  Finder → Services.
* **Android**: share a file to VCTCrypt; `.VCT` files open on Decrypt.

## Known limitations

- **Plaintext length is visible**: V5 stores one shared `plain_len` for both partitions and shows it in the file inspector, so the exact payload size (including padding) is not hidden. Equal-length bodies hide *whether* a decoy exists, not how large the real data is. If you need to hide the size, pad the input before encrypting; this is an explicit design trade-off, not a bug.
- **Web build memory**: browsers still hold files in memory, so the web picker keeps its 64 MB (plaintext) / 160 MB (`.VCT`) limits even though the V5 engine itself is streaming. Desktop and mobile have no such ceiling.
- **Keychain keys are device-bound**: a kpar 0x05 `.vctkey` can only be unlocked on the device/profile whose OS keychain holds its device key; export a password-wrapped key if you need portability.
- **Legacy V1–V4** keep their original 64 MB / 160 MB limits and PBKDF2 paths; only V5 is streaming.
- **Duress repeat attempt**: the first duress attempt looks exactly like a wrong password and destroys the container; attempting it again sees the file missing. That is inherent to destroying the file, not a second password to retry.
- **Recipients and decoy are mutually exclusive** in V5: a recipient private key always opens the real content, so `DECOY_WITH_RECIPIENTS` is rejected on encryption.
- **Web keys are session-only by default** (v3.0.1): enable "Remember keys in this browser" on the Keys tab to persist them in localStorage, and use "Clear stored keys" to remove them.
- **AES cache-timing**: the pure-Dart AES-256-GCM (used for constant-memory streaming and web) is table-driven and not hardened against a local attacker sharing a CPU core; the threat model is the offline/stolen container.
- **Argon2id parameter cap**: v3.0.1 accepts 8192–65536 KiB and 1–3 passes (default 19 MiB / t=2); anything larger is rejected (`BAD_PARAMS` on encrypt, `CORRUPT` on decrypt) to prevent small-file DoS.

## Building

Automated builds for all five platforms plus CLI binaries run on GitHub Actions (`.github/workflows/build.yml`): Windows EXE, macOS DMG, iOS IPA (unsigned), Android APK, Linux AppImage, and `vctcrypt` CLI for Windows / macOS / Linux.

Local development:

```bash
flutter pub get
flutter run          # or: flutter run -d windows / macos / linux / chrome
```

## Version history

- **3.0.1** — **new look** (ocean-blue default, gradient hero, refined navigation + tab transitions, "What's new" sheet) · **AF-01** CSPRNG decoy filler (OS-seeded AES-256-CTR) · **AF-11** recipients + decoy rejected (`DECOY_WITH_RECIPIENTS`) · **AF-12** duress check moved before structural validation (append/truncate/flags still destroy) · **AF-15** shred also shreds the decoy source · **AF-13** keychain requires an available gate · **AF-16** decrypt Argon2id capped at 64 MiB / 3 passes · **AF-14** panic lock drops selections, notes clipboard auto-clears · **AF-05c** full recipient slot scan · **AF-05d** web writer capped at 192 MiB · **AF-07/20** CLI hidden password prompt, per-command `--help`, honest `--shred` note · **AF-17/18/19** V5 file info, multi-file drag-and-drop, updated algorithm text · **W-10** web keys session-only by default + opt-in toggle + clear button · docs `V5_SPEC.md` and `AUDIT_IDS.md` updated
- **3.0.0** — **V5 streaming container** (1 MiB AES-256-GCM chunks, chunk index + header MAC in AAD, constant memory, no 64 MB ceiling) · **Argon2id** password wraps and duress tag · **multi-recipient** (up to 32 ML-KEM-768 `.vctpub` slots) · **equal-length** real/decoy bodies with random filler · **CLI** `vctcrypt` sharing the pure-Dart core (Linux/macOS/Windows builds) · **system-keychain keys** (kpar 0x05, biometric unlock) · **system integration** (Windows context menu, macOS Quick Actions, Android share target, launch args) · byte spec in `docs/V5_SPEC.md` · V1–V4 remain readable
- **2.7.6** — **Vietnamese UI & policies** replace the Chữ Nôm locale; the bundled TH-Feon font is gone (~25 MB smaller builds, no extra font download) · **in-app update check** (Settings → Check for updates) queries the latest GitHub release on demand and links to the download — still no background networking · security fixes from the v2.7.5 re-test: **Y-01** shred verification no longer rejects valid small files · **Y-02** V3 always writes the same flags byte, so the ciphertext does not reveal which unlock channel exists · **Y-03** near-repeat passwords (`1aaaaaaaa`) are no longer rated strong · **Y-04** key-file name length is validated by UTF-8 bytes · **Y-06** encryption/decryption refuse an output path that resolves to the input (including symlinks) · **Y-07** key names truncate on a UTF-8 boundary · **Y-08** decoy shred verification compares the recovered plaintext · **Y-09** the key-generation dialog respects panic lock · **Y-10** atomic writes never delete the target before the new file is in place · **Y-16** the donate QR is shared from memory instead of a temp file · **Y-18** I/O errors during verification no longer delete the output · **Y-19** the V1 tag comparison is constant-time · removed the old translation tooling under `tool/` · fully backward compatible
- **2.6.0** — Security fixes from the v2.5.0 audit: **V-01/V-02/V-10** the V4 header now also authenticates the partition slot, the on-disk version/flags bytes and the duress slot (layout 0x02), so slot swaps and grafted duress slots are rejected · **V-03** recipient fingerprint must be confirmed before encrypting to a `.vctpub` · **V-04/V-05** Secure Note temp files moved to a private 0700 directory with random O_EXCL names and encrypted outputs are named `vct-<32 hex>.VCT` · **V-06** ML-KEM paths enforce size ceilings · **V-08** passwords are counted in Unicode code points with an 8-character minimum · **V-13** duress shred I/O no longer scales with file size · **V-14** private-key containers authenticate the embedded key name and require an 8-character wrap password · **V-16** bidi/zero-width characters stripped from decrypted names · files written by v2.5.0 (layout 0x01) and older still open
- **2.5.0** — New **V4 format**: header fields are authenticated as AES-GCM AAD (**H5**), so tampering with length/flags/salt is detected · **M3** one PBKDF2 + HKDF key split makes encryption/decryption ~3× faster with unchanged attacker cost · **H3** settings no longer display decoy/duress/shred counters · **H4** inspector no longer reveals unlock channels · **M6** 64-bit key fingerprints · **M1/M5** honest shredding (overwrite + unlink, documented limits) · **M2** 64 MB input ceiling with a clear message · **M4** decoy/duress/V1 tests · **L2/L4/L5** Linux RELRO/BIND_NOW, AppImage zsync info + SHA-256 + optional signature, no-display message · older V1/V2/V3 files still open; new V4 files are not readable by older releases
- **2.4.0** — Security: **H1** decrypted file names are sanitized to a safe basename with a directory guard, closing the Zip Slip / CWE-73 arbitrary-write path · Security: **H2** the filler partition is now sized like the real one (±20%), so file size no longer reveals whether a decoy or duress password is set · desktop no longer silently overwrites existing files · fully backward compatible (files without a decoy are now ~2× larger)
- **2.3.1** — Han-Nom (𡸨喃) UI and Policies & Terms rewritten as genuine Chữ Nôm via a free translation API: Vietnamese grammar and word order instead of a word-for-word Chinese rendering · fully backward compatible
- **2.3.0** — New checksum tool (SHA-256 / SHA-512 / SHA-3-256, streamed, compare against expected value) · Policies & Terms fully translated into all five UI languages · fully backward compatible
- **2.2.5** — Han-Nom UI rewritten as genuine 𡸨喃 (Chữ Nôm): Vietnamese grammar and word order, not Traditional Chinese · Settings language picker is a vertical list with full horizontal names · fully backward compatible
- **2.2.1** — Five UI languages (English / 简体中文 / Français / Deutsch / 漢喃文) · bundled Tianheng font TH-Feon renders Han-Nom and extended CJK glyphs (Ext B–F) · Chinese text two weight steps bolder · fully backward compatible
- **2.1.0** — Verification-key hardening (600K PBKDF2, legacy files auto-supported) · platform-native crypto acceleration on mobile · bolder typography · license corrected to AGPL-3.0
- **2.0.0** — New "Other" section (About / Donate / Policies & Terms / Changelog) · LICENSE file added · feature-set milestone
- **1.6.0** — Optional post-quantum encryption: ML-KEM-768 (FIPS 203) recipient keys. New Keys tab (generate/import/share/delete `.vctpub` / `.vctkey`), encrypt to a public key with optional password (dual-channel or key-only V3 files), decrypt with your private key. Cross-validated against Go's `crypto/mlkem` with checked-in KAT vectors
- **1.5.0** — Secure Notes · password strength meter · desktop shortcuts · full-width share button
- **1.4.0** — iOS Files app visibility fix (atomic writes) · share/save sheet on mobile · new app icon (black shield on white) · display name VCTCrypt
- **1.3.0** — Onboarding guide & help center · batch encryption · clipboard auto-clear · accent colors · start page preference
- **1.2.0** — Password generator with strength meter · passwordless .VCT file inspector · local usage statistics · panic lock
- **1.1.0** — Decoy partition · duress password · secure shred · auto-lock · V2 file format
- **1.0.x** — Flutter rewrite (Win32 GUI → Material 3), five-platform CI, V1/CLI format compatibility

## License

This project is licensed under the **GNU Affero General Public License v3.0 (AGPL-3.0)** — see [LICENSE](LICENSE). You are free to use, study, modify and redistribute it; modified versions must be released under the same license, and if you offer it as a network service you must make the source code available to those users.

## Author

Tommy
