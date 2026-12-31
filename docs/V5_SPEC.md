# VCTCrypt V5 container format — byte-level specification

Version 1 (file version byte `0x01`), introduced by VCTCrypt 3.0.0.
VCTCrypt 3.0.1 keeps the same on-disk format and adds the cryptographic
hardening notes marked **[3.0.1]** below (CSPRNG filler, tighter KDF caps,
duress check ordering, recipient/decoy exclusion). VCTCrypt 3.0.2 keeps the
same on-disk format and adds the notes marked **[3.0.2]** (recipient/duress
exclusion, quick-wipe scope, KDF-parameter exception).

V5 replaces the legacy V1–V4 formats with a single streaming container:

* **Streaming / chunked** — the payload is split into fixed-size chunks, each
  encrypted independently with AES-256-GCM. Peak memory is constant
  (`chunk_size` + small buffers), so files of any size are supported.
* **Chunk binding** — the chunk index, chunk plaintext length, final-chunk
  flag and a header MAC are authenticated in every chunk's AAD. Chunks
  cannot be reordered, truncated at a boundary, or spliced between files.
* **Argon2id** — password wraps and the duress tag use Argon2id
  (RFC 9106) instead of PBKDF2.
* **Multi-recipient** — the content key is wrapped to `N` ML-KEM-768 public
  keys (FIPS 203), in addition to (or instead of) passwords. Recipient
  slots cannot be combined with a decoy partition (see §9.1).
* **Deniability** — every file has a real partition and a decoy partition of
  **identical length**. When no decoy is configured the decoy partition is a
  cryptographically secure random filler **[3.0.1]** (an OS-seeded
  AES-256-CTR keystream, indistinguishable from ciphertext). A duress
  password is checked with the same Argon2id work as the real/decoy passwords
  and destroys the container.

All multi-byte integers are **unsigned little-endian** unless stated otherwise.

---

## 1. Notation

| Symbol | Meaning |
|--------|---------|
| `u8`, `u16`, `u32`, `u64` | unsigned integer, 1/2/4/8 bytes LE |
| `X || Y` | byte concatenation |
| `AESGCM(K, N, P, AAD)` | AES-256-GCM; returns `ct(32)` and `tag(16)` for a 32-byte plaintext, or arbitrary `ct` + `tag` |
| `HMAC(K, M)` | HMAC-SHA-256, 32 bytes |
| `Argon2id(P, S, m, t, p)` | Argon2id with 32-byte output, `m` KiB memory, `t` iterations, `p` lanes |
| `ML-KEM.Encaps(ek)` | ML-KEM-768 encapsulation: returns `(ct 1088, ss 32)` |
| `ML-KEM.Decaps(dk, ct)` | returns `ss 32` |
| `rand(n)` | `n` cryptographically random bytes |

Domain-separation labels are ASCII strings without a terminating NUL:

```
"VCT5::PW"      (8)   password wrap AAD
"VCT5::KW"      (8)   KEM key-wrap AAD
"VCT5::KEM"     (9)   KEM key-wrap key derivation input
"VCT5::HDR"     (9)   header MAC input
"VCT5::CK"      (8)   chunk key derivation
"VCT5::CN"      (8)   chunk nonce derivation
"VCT5::DURESS"  (12)  duress tag input
```

Partition ids: `pId = 0x00` real, `pId = 0x01` decoy.

---

## 2. File layout

```
+--------------------------------------------------------------+
| HEADER                                                        |
|   prefix (52)                                                 |
|   fixed slots (224)                                           |
|   real recipient slots   (N * 1148)                           |
|   decoy recipient slots  (N * 1148)                           |
|   real_header_mac  (32)                                       |
|   decoy_header_mac (32)                                       |
+--------------------------------------------------------------+
| real body  (body_len bytes)                                   |
+--------------------------------------------------------------+
| decoy body (body_len bytes)                                   |
+--------------------------------------------------------------+
```

```
prefix_len     = 52
core_len       = 276 + 2 * N * 1148          (header without the two MACs)
header_len (H) = 340 + 2 * N * 1148
num_chunks     = max(1, ceil(plain_len / chunk_size))
body_len       = plain_len + num_chunks * 16
total file len = H + 2 * body_len
```

A parser **must** reject a file whose length is not exactly `H + 2*body_len`:
shorter files are `CORRUPT`, longer files are `TRAILING_DATA`.

### 2.1 Prefix (52 bytes)

| Offset | Size | Field | Notes |
|-------:|-----:|-------|-------|
| 0 | 12 | `magic` | ASCII `"VCTCRYPT5\0\0\0"` |
| 12 | 1 | `version` | `0x01` |
| 13 | 1 | `flags` | `0x00`; any other value → `UNSUPPORTED_FORMAT` |
| 14 | 4 | `chunk_size` | 4096 … 16777216; default 1048576 |
| 18 | 8 | `real_plain_len` | payload length (header + data + padding) |
| 26 | 8 | `decoy_plain_len` | must equal `real_plain_len` |
| 34 | 4 | `argon_mem_kib` | 8192 … 65536; default 19456 **[3.0.1]** |
| 38 | 4 | `argon_iters` | 1 … 3; default 2 **[3.0.1]** |
| 42 | 4 | `argon_parallelism` | 1 … 4; default 1 |
| 46 | 2 | `recipient_count` (`N`) | 0 … 32 |
| 48 | 4 | `reserved` | must be `0`; nonzero → `UNSUPPORTED_FORMAT` |

The entire 52-byte prefix is `PREFIX`. `real_plain_len` must be > 0 and
equal to `decoy_plain_len`; length fields above `2^50` are rejected.

### 2.2 Fixed slots (224 bytes, offsets 52 … 275)

| Offset | Size | Field |
|-------:|-----:|-------|
| 52 | 16 | `real_pw_salt` |
| 68 | 12 | `real_pw_nonce` |
| 80 | 48 | `real_pw_wrap` = `ct(32) || tag(16)` |
| 128 | 16 | `decoy_pw_salt` |
| 144 | 12 | `decoy_pw_nonce` |
| 156 | 48 | `decoy_pw_wrap` = `ct(32) || tag(16)` |
| 204 | 16 | `duress_salt` |
| 220 | 32 | `duress_tag` |
| 252 | 12 | `real_body_nonce` |
| 264 | 12 | `decoy_body_nonce` |

Unused password slots, the unused duress tag and all unused nonces hold
random bytes, so their presence reveals nothing.

### 2.3 Recipient slots (`N * 1148` each, starting at offset 276)

`N` real slots followed by `N` decoy slots. Each slot (1148 bytes):

| Offset | Size | Field |
|-------:|-----:|-------|
| 0 | 1088 | `kem_ct` (ML-KEM-768 ciphertext) |
| 1088 | 12 | `wrap_nonce` |
| 1100 | 32 | `wrap_ct` |
| 1132 | 16 | `wrap_tag` |

Unused slots (or all decoy slots when no decoy is configured) hold `rand(1148)`.

### 2.4 Header MACs

```
core_end       = 276 + 2 * N * 1148
real_header_mac  = header[core_end       .. core_end + 32)
decoy_header_mac = header[core_end + 32  .. core_end + 64)
HEADER_CORE      = header[0 .. core_end)
```

`header_len = core_end + 64`.

---

## 3. Key wrapping

### 3.1 Password wraps (real and decoy)

For each partition with a password `pw` and partition id `pId`:

```
pw_key   = Argon2id(UTF8(pw), pw_salt, argon_mem_kib, argon_iters, argon_parallelism)
aad_pw   = PREFIX || "VCT5::PW" || u8(pId)
(wrap_ct, wrap_tag) = AESGCM(pw_key, pw_nonce, CEK, aad_pw)     # CEK = 32 bytes
pw_wrap  = wrap_ct || wrap_tag                                   # 48 bytes
```

When a password is not configured, `pw_salt` and `pw_nonce` are random and
`pw_wrap = rand(48)`.

### 3.2 Recipient slots (ML-KEM-768)

For recipient public key `ek`, slot index `i` (`u16`), partition id `pId`:

```
(kem_ct, ss) = ML-KEM.Encaps(ek)
wrap_key     = HMAC(ss, "VCT5::KEM" || u8(pId) || u16(i) || kem_ct)
aad_kw       = PREFIX || "VCT5::KW" || u8(pId) || u16(i) || kem_ct
(wrap_ct, wrap_tag) = AESGCM(wrap_key, wrap_nonce, CEK, aad_kw)
slot         = kem_ct || wrap_nonce || wrap_ct || wrap_tag      # 1148 bytes
```

The same `CEK` is wrapped into every real slot (and the decoy CEK into
every decoy slot when a decoy exists). Duplicate recipient keys are allowed.

### 3.3 Duress tag

If a duress password `dpw` is configured:

```
dkey        = Argon2id(UTF8(dpw), duress_salt, argon params)
duress_tag  = HMAC(dkey, "VCT5::DURESS" || duress_salt)          # 32 bytes
```

Otherwise `duress_tag = rand(32)`.

### 3.4 Header MAC

```
real_header_mac  = HMAC(real_cek,  "VCT5::HDR" || u8(0) || HEADER_CORE)
decoy_header_mac = HMAC(decoy_cek, "VCT5::HDR" || u8(1) || HEADER_CORE)   (if decoy exists)
decoy_header_mac = rand(32)                                                (otherwise)
```

`HEADER_CORE` covers the prefix, every wrap/salt/nonce/duress field and all
recipient slots, binding the complete header to the content key.

---

## 4. Payload

Both partitions have the same plaintext length `plain_len` (stored as both
`real_plain_len` and `decoy_plain_len`).

```
PAYLOAD = "V5PL" || u16(name_len) || UTF8(name) || u64(data_len) || data || padding
```

* `name_len` is the UTF-8 byte length of the base name (`0 … 65535`).
  On decryption the name is reduced to a safe basename before use.
* `data_len` is the file size in bytes and must be `> 0`.
* `padding` is `plain_len - (14 + name_len + data_len)` zero bytes.
  Non-zero padding is rejected as `CORRUPT`.

`plain_len = max(14 + real_name_len + real_data_len,
                 14 + decoy_name_len + decoy_data_len)` when a decoy exists;
otherwise it is the real payload length. The unused tail of the shorter
partition is zero padding.

---

## 5. Body encryption

Each partition's body is `num_chunks` AES-256-GCM records:

```
num_chunks = ceil(plain_len / chunk_size)
chunk i (0-based), plaintext length L_i = min(chunk_size, plain_len - i*chunk_size)
is_final   = (i == num_chunks - 1) ? 1 : 0

chunk_key   = HMAC(CEK, "VCT5::CK" || u64(i))
chunk_nonce = HMAC(CEK, "VCT5::CN" || body_nonce || u64(i))[0..12]
chunk_aad   = PREFIX || u8(pId) || u64(i) || u32(L_i) || u8(is_final) || header_mac
(ct_i, tag_i) = AESGCM(chunk_key, chunk_nonce, plaintext_i, chunk_aad)
record_i     = ct_i || tag_i                    # L_i + 16 bytes
body         = record_0 || record_1 || … || record_{num_chunks-1}
```

`header_mac` is `real_header_mac` for `pId = 0` and `decoy_header_mac` for
`pId = 1`.

**[3.0.1]** When no decoy is configured the decoy body is a CSPRNG keystream
of `body_len` bytes: AES-256-CTR keyed with 32 bytes from the OS CSPRNG and a
16-byte counter block from the OS CSPRNG. (VCTCrypt 3.0.0 used a 32-bit
xorshift PRNG here, which made "no decoy configured" detectable and
forgeable; decryption does not depend on how the filler was produced, so
3.0.0 files remain readable.)

File order: `HEADER || real body || decoy body`.

---

## 6. Decryption

### 6.1 Password path

**[3.0.1]** Order revised so that tampering with the container can no longer
disable the duress destruction. The fixed 276-byte header window is read and
the three Argon2id derivations are computed **before** length, flags, version
or structure validation:

1. Read the first `min(file_size, 276)` bytes. Check the V5 magic; parse the
   Argon2id parameters from the prefix. If the file is shorter than 276 bytes
   or the parameters are outside the §7 range, reject (`FILE_TOO_SMALL` /
   `CORRUPT`) without running any KDF.
2. Compute, with identical parameters and work:
   `real_key = Argon2id(pw, real_pw_salt)`,
   `decoy_key = Argon2id(pw, decoy_pw_salt)`,
   `duress_key = Argon2id(pw, duress_salt)`.
3. `duress_ok = constant_time_eq(HMAC(duress_key, "VCT5::DURESS"||duress_salt), duress_tag)`.
   If `duress_ok`: shred the container and report `WRONG_PASSWORD`.
   **[3.0.2]** The shred is a *quick* wipe: overwrite the first 4 KiB with
   random bytes, then unlink (the full-size overwrite remains opt-in for the
   encryption "shred original" feature). It is not a physical-media erase
   guarantee; on SSDs/CoW filesystems most ciphertext may survive until
   overwritten. This check happens **before** structural validation, so
   appending/truncating bytes, flipping the flags byte, or changing the
   version still triggers destruction.
4. Validate version, flags, reserved fields, `recipient_count`, header
   length and the exact file length (`H + 2*body_len`). Failures →
   `UNSUPPORTED_FORMAT` / `CORRUPT` / `TRAILING_DATA`.
5. Try the real password wrap and verify `real_header_mac` under the
   unwrapped CEK. Then try the decoy wrap and `decoy_header_mac`.
6. Outcomes:
   * real match → decrypt the real body;
   * else decoy match → decrypt the decoy body (same UI/output flow);
   * else → `WRONG_PASSWORD`.

All three Argon2id derivations and both wrap attempts always run, so timing
does not reveal which password class matched.

**Duress repeat behaviour.** The first duress attempt is indistinguishable
from a wrong password. Because the container has been destroyed, subsequent
attempts see the file missing (or no longer a VCT container) - the deniability
guarantee covers the attempt that triggers the destruction, not eternal
replays.

**KDF-parameter exception [3.0.2].** The duress tag is derived from the
`argon_mem_kib` / `argon_iters` / `argon_parallelism` values stored in the
header. If an attacker rewrites those parameters *inside* the §7 accepted
range (for example 19456 → 8192 KiB or 2 → 3 passes), the derived duress tag
no longer matches, the trap does **not** fire, and the real/decoy passwords
also fail - the file becomes unreadable with every password and is not
destroyed. Parameters rewritten *outside* §7 are rejected as `CORRUPT`
without running any KDF (also without destruction). All other byte edits
(append, truncate, flags, version, body) still trigger destruction.

### 6.2 Recipient path

For `pId` in `{0, 1}` and `i` in `0 … N-1`:

```
ss       = ML-KEM.Decaps(dk, slot.kem_ct)
wrap_key = HMAC(ss, "VCT5::KEM" || u8(pId) || u16(i) || slot.kem_ct)
CEK      = AESGCM-decrypt(wrap_key, slot.wrap_nonce, slot.wrap_ct, slot.wrap_tag, aad_kw)
```

If the wrap authenticates and `HMAC(CEK, "VCT5::HDR" || u8(pId) || HEADER_CORE)`
equals the partition's header MAC, that partition is decrypted. Real slots
take priority over decoy slots. **[3.0.1]** The scan does not return early:
every slot in both partitions is processed and the first matching result is
used, so the time taken does not reveal the matching slot index or whether
the match was real or decoy (both bodies have equal length). If no slot
matches → `KEY_NOT_APPLICABLE`.

### 6.3 Body decryption

For each chunk `i`: derive `chunk_key`, `chunk_nonce`, build `chunk_aad` as in
§5, read `L_i + 16` bytes, decrypt and verify the tag. Any authentication
failure → `CORRUPT`; the partial output is written to a temporary file and
discarded, never committed.

---

## 7. Validation limits

| Field | Accepted range |
|-------|----------------|
| `chunk_size` | 4096 … 16777216 |
| `argon_mem_kib` | 8192 … 65536 **[3.0.1]** |
| `argon_iters` | 1 … 3 **[3.0.1]** |
| `argon_parallelism` | 1 … 4 |
| `recipient_count` | 0 … 32 |
| length fields | 1 … 2^50 |
| `flags`, `reserved` | must be 0 |

Any out-of-range value is rejected before any expensive work is done.
**[3.0.1]** The previous ceilings (262144 KiB / 10 passes) allowed a ~340-byte
file to force roughly 7 s and 270 MiB of Argon2id work; the tighter cap is
enforced on both encryption (`BAD_PARAMS`) and decryption (`CORRUPT`). The
default profile (19 MiB / t=2 / p=1) is unchanged, so every GUI/CLI file and
all normal 3.0.0 files stay readable.

---

## 8. Security properties

* **Confidentiality** — AES-256-GCM with per-chunk keys derived from a
  per-file 256-bit CEK; nonces are derived per `(CEK, body_nonce, index)`
  and are unique for each file/partition/chunk.
* **Integrity** — each chunk authenticates its index, length, final flag,
  header MAC and the full prefix; the header is authenticated by the header
  MAC under the CEK; the file must have exactly the expected length.
* **Deniability** — real and decoy bodies have identical length; unused
  slots/tags are random; **[3.0.1]** the no-decoy filler is a CSPRNG
  keystream rather than a 32-bit PRNG, so a file without a decoy is
  computationally indistinguishable from one with a decoy; wrong, decoy and
  duress passwords perform identical work and produce the same visible error
  on the first attempt (the duress hit destroys the container, so later
  attempts see it missing).
* **Recipient binding** — each KEM slot binds the partition id, slot index
  and ciphertext into both the wrap key and the wrap AAD, preventing slot
  swaps or cross-file grafts.
* **Password KDF** — Argon2id with OWASP-recommended 19 MiB / t=2 / p=1
  (parameters recorded in the header and bounded on read; **[3.0.1]** capped
  at 64 MiB / 3 passes to limit denial-of-service from crafted headers).
* **Implementation note [3.0.1]** — the AES-256-GCM implementation is a
  table-driven pure-Dart fallback (for web and constant-memory streaming). It
  is not hardened against cache-timing attacks by a local attacker sharing a
  core with the victim; this matches the documented threat model (offline
  container, stolen file) and is the trade-off for constant-time-free bulk
  performance. Key material and secrets use the platform CSPRNG.

---

## 9. Differences from V1–V4

| | V1–V4 | V5 |
|---|---|---|
| Memory | whole file ×3–7 | constant (chunk + buffers) |
| Size limit | 64 MB encrypt / 160 MB decrypt | none (length ≤ 2^50) |
| Password KDF | PBKDF2-HMAC-SHA256 600k | Argon2id (19 MiB, t=2) |
| Encryption | 3 nested AES-GCM layers | per-chunk AES-GCM + CEK |
| Recipients | one ML-KEM-768 slot | up to 32 slots |
| Header auth | per-layer AAD | HMAC under CEK + per-chunk AAD |
| Decoy | separate nested partition | equal-length parallel body |
| Duress | PBKDF2 tag | Argon2id tag |

V1–V4 files remain readable by VCTCrypt 3.0.0 and later; V5 is written by
default.

### 9.1 Format-level rules added in 3.0.1 / 3.0.2

* **Recipient slots + decoy are mutually exclusive.** A recipient private key
  always decrypts the real partition, so a file encrypted to recipients must
  not carry a decoy partition. Both the GUI and `v5EncryptFile` reject the
  combination (`DECOY_WITH_RECIPIENTS`).
* **Recipient slots + duress are mutually exclusive [3.0.2].** The duress tag
  is only checked on the password path, and a recipient key would bypass it
  anyway; `v5EncryptFile`, the GUI and the CLI reject the combination
  (`DURESS_WITHOUT_PASSWORD`).
* **Decoy filler** — CSPRNG AES-256-CTR keystream (§5).
* **Duress check order** — before structural validation (§6.1).
* **Duress quick wipe [3.0.2]** — first 4 KiB overwrite + unlink.
* **KDF ceilings** — 64 MiB / 3 passes (§7).
* **Recipient scanning** — full scan of both partitions (§6.2).
* **Legacy hybrid containers [3.0.3]** — v3.0.0/v3.0.1 could create files
  with recipient slots and a duress tag. New files reject the combination,
  and the header does not record whether duress was configured; when a V5
  container with recipient slots is opened with a private key, the GUI shows
  a one-time advisory that the key path does not evaluate the duress tag
  (`AI-01`).
