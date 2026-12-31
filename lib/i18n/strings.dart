/// VCTCrypt - Internationalization
/// Supports English, Chinese (Simplified), Français, Deutsch and
/// Tiếng Việt (Vietnamese, quốc ngữ). v2.7.6 removed the Chữ Nôm locale
/// and the bundled TH-Feon font; Vietnamese uses the standard Latin
/// glyphs already present in Noto Sans SC.
///
/// The legacy 5th argument of [AppStrings.tr] still carries the old
/// Chữ Nôm text so the call sites did not have to be rewritten; it is
/// never displayed. Vietnamese comes from the [_vi] lookup table keyed
/// by the English string.

import 'package:flutter/foundation.dart' show visibleForTesting;

enum AppLanguage { english, chinese, french, german, vietnamese }

extension AppLanguageX on AppLanguage {
  String get code {
    switch (this) {
      case AppLanguage.chinese:
        return 'zh';
      case AppLanguage.french:
        return 'fr';
      case AppLanguage.german:
        return 'de';
      case AppLanguage.vietnamese:
        return 'vi';
      case AppLanguage.english:
        return 'en';
    }
  }

  String get displayName {
    switch (this) {
      case AppLanguage.chinese:
        return '中文';
      case AppLanguage.french:
        return 'Français';
      case AppLanguage.german:
        return 'Deutsch';
      case AppLanguage.vietnamese:
        return 'Tiếng Việt';
      case AppLanguage.english:
        return 'English';
    }
  }
}

class AppStrings {
  final AppLanguage lang;

  const AppStrings(this.lang);

  static AppStrings of(AppLanguage lang) => AppStrings(lang);

  // ---- Vietnamese lookup (v2.7.6) -------------------------------------
  // Keyed by the English source string. Parameterised entries keep their
  // \$var tokens; _viTemplates matches them against the already-interpolated
  // runtime string and substitutes the captured values.
  static const Map<String, String> _vi = {
    'Authenticate to unlock the private key': 'Xác thực để mở khóa khóa riêng',
    'This key is protected by the system keychain on another device or profile.':
        'Khóa này được bảo vệ bởi chuỗi khóa hệ thống trên thiết bị hoặc hồ sơ khác.',
    'Protected by the system keychain - unlock with biometrics or device credentials.':
        'Được bảo vệ bởi chuỗi khóa hệ thống — mở khóa bằng sinh trắc học hoặc thông tin đăng nhập thiết bị.',
    'Biometric authentication failed or was cancelled.':
        'Xác thực sinh trắc học thất bại hoặc đã bị hủy.',
    'Store in system keychain (biometric unlock)':
        'Lưu trong chuỗi khóa hệ thống (mở khóa bằng sinh trắc học)',
    'Wraps the private key with a device key held in Keychain / Keystore / TPM instead of a password.':
        'Bọc khóa riêng bằng khóa thiết bị lưu trong Keychain / Keystore / TPM thay vì mật khẩu.',
    'System keychain': 'Chuỗi khóa hệ thống',
    'Too many recipients (maximum 32).': 'Quá nhiều người nhận (tối đa 32).',
    'Could not read or write the file. Check free space and permissions.':
        'Không thể đọc hoặc ghi tệp. Hãy kiểm tra dung lượng trống và quyền truy cập.',
    'This file has extra bytes after the encrypted body, so it was not decrypted. Ask the sender to re-export it with a current version.':
        'Tệp có thêm byte sau phần nội dung đã mã hóa nên không được giải mã. Hãy đề nghị người gửi xuất lại bằng phiên bản hiện tại.',
    'File is too large to load in the browser (64 MB for files to encrypt, 160 MB for .VCT containers).':
        'Tệp quá lớn để tải trong trình duyệt (64 MB cho tệp cần mã hóa, 160 MB cho vùng chứa .VCT).',
    'v2.7.5 (security): V3 decryption no longer trusts the plaintext flags byte - both channels are tried, so a one-byte flip cannot break the file; decrypted and key file names are stripped of bidi/zero-width characters; file info shows V3/V4 correctly; shredding now also verifies the decoy partition and compares the recovered plaintext; the key dialog obeys panic lock; strength catches "P@ssw0rd1" and near-repeats. v2.7.2 (security): the original is shredded only after the freshly written container is fully re-decrypted layer by layer (audit C-S-2); auto-lock also clears the note text and any decrypted note; Save as file confirms that the copy is plaintext; one strength estimator is shared by every field and weak key wrap passwords need a second confirmation; cracking-time text uses the honest 10k guesses/s. v2.7.1 (security): the decoy / duress / shred counters are removed entirely instead of only hidden - on the web they were plaintext localStorage, so "duressFired" told an observer that a duress password existed and had been used; old counters are wiped at startup on every platform. Key generation now warns when the .vctkey wrap password uses a single character class (eight digits fall in months), and the web CSP allows blob: for drag-and-drop. v2.7.0 web edition: a full browser port with the same Material 3 interface - decoy partition, duress password (a duress hit is rejected exactly like a wrong password) and ML-KEM-768 recipient keys all work on the web; the private key stays password-wrapped inside this browser and can be downloaded as a backup. New in v2.6.0 (security): the V4 header also authenticates the partition slot, the on-disk version/flags bytes and the duress slot, so swapping real/decoy slots or grafting a duress slot is rejected; the recipient fingerprint is shown and must be confirmed before encrypting to a .vctpub; note temp files use a private 0700 directory with random names, and encrypted output names are randomized; ML-KEM paths enforce size ceilings; passwords count Unicode code points and need at least 8; duress shred I/O no longer scales with file size; decrypted names drop bidi and zero-width characters. Files from v2.5.0 and older still open.':
        'v2.7.5 (bảo mật): giải mã V3 không còn tin byte cờ dạng rõ — cả hai kênh đều được thử, nên lật một byte không thể làm hỏng tệp; tên tệp giải mã và tên .vctpub được loại bỏ ký tự bidi/độ rộng không; thông tin tệp hiển thị đúng V3/V4; việc xóa an toàn giờ xác minh cả phân vùng mồi và so sánh bản rõ thu hồi; hộp thoại khóa tuân theo khóa hoảng loạn; đo độ mạnh bắt được "P@ssw0rd1" và chuỗi gần lặp. v2.7.2 (bảo mật): tệp gốc chỉ bị xóa sau khi vùng chứa mới được giải mã thử đầy đủ từng lớp (kiểm toán C-S-2); tự khóa cũng xóa văn bản ghi chú và ghi chú đã giải mã; Lưu thành tệp xác nhận bản sao là văn bản rõ; một bộ ước lượng độ mạnh dùng chung cho mọi trường và mật khẩu bọc khóa yếu cần xác nhận lần hai; thời gian bẻ khóa dùng 10 nghìn lần đoán/giây trung thực. v2.7.1 (bảo mật): bộ đếm mồi/ép buộc/xóa bị loại bỏ hoàn toàn thay vì chỉ ẩn — trên web chúng nằm trong localStorage dạng rõ, nên "duressFired" cho kẻ quan sát biết có mật khẩu ép buộc và đã từng dùng; bộ đếm cũ bị xóa khi khởi động trên mọi nền tảng. Tạo khóa giờ cảnh báo khi mật khẩu bọc .vctkey chỉ dùng một lớp ký tự (tám chữ số chỉ trụ được vài tháng), và CSP web cho phép blob: để kéo thả. Bản web v2.7.0: chuyển đầy đủ lên trình duyệt với cùng giao diện Material 3 — phân vùng mồi, mật khẩu ép buộc (bị từ chối y như mật khẩu sai) và khóa người nhận ML-KEM-768 đều chạy trên web; khóa riêng vẫn được bọc bằng mật khẩu trong trình duyệt này và có thể tải xuống làm bản sao lưu. Mới trong v2.6.0 (bảo mật): tiêu đề V4 cũng xác thực vị trí phân vùng, các byte phiên bản/cờ trên đĩa và vị trí ép buộc, nên hoán đổi vị trí thật/mồi hoặc ghép vị trí ép buộc đều bị từ chối; vân tay người nhận được hiển thị và phải xác nhận trước khi mã hóa tới .vctpub; tệp tạm ghi chú dùng thư mục riêng 0700 với tên ngẫu nhiên, và tên đầu ra mã hóa cũng ngẫu nhiên; các đường ML-KEM áp giới hạn kích thước; mật khẩu đếm theo điểm mã Unicode và cần ít nhất 8; I/O xóa do ép buộc không còn tăng theo kích thước tệp; tên giải mã loại bỏ ký tự bidi và độ rộng không. Tệp từ v2.5.0 trở về trước vẫn mở được.',
    'You are about to encrypt to "\$name" (fingerprint \$fp).\n\nA .vctpub file carries no built-in authenticity. If it was replaced in transit, the attacker can read your file and the real recipient cannot. Compare this fingerprint with the recipient out-of-band before continuing.\n\nThe name is only a label: it is not signed and can be set to anything by whoever made the file. Trust the fingerprint, not the name.':
        'Bạn sắp mã hóa cho "\$name" (vân tay \$fp).\n\nTệp .vctpub không có khả năng xác thực tích hợp. Nếu nó bị thay trên đường truyền, kẻ tấn công đọc được tệp của bạn còn người nhận thật thì không. Hãy đối chiếu vân tay này qua kênh khác trước khi tiếp tục.\n\nTên chỉ là nhãn: nó không được ký và ai tạo tệp cũng có thể đặt bất kỳ tên nào. Hãy tin vân tay, không tin tên.',
    'Best-effort: overwrite the original with one pass of random data, then delete it. On SSDs, snapshots and copy-on-write filesystems the physical blocks cannot be guaranteed overwritten - encryption is the real protection. Runs only after the output is verified.':
        'Nỗ lực tốt nhất: ghi đè tệp gốc một lượt dữ liệu ngẫu nhiên rồi xóa. Trên SSD, ảnh chụp nhanh và hệ thống tệp copy-on-write, không thể đảm bảo ghi đè khối vật lý — mã hóa mới là bảo vệ thật sự. Chỉ chạy sau khi đầu ra được xác minh.',
    'The key pair was generated, but this browser refused to persist it (private window, blocked site data or storage full). The .vctkey cannot be recovered after you close this tab - download a backup now.':
        'Cặp khóa đã được tạo, nhưng trình duyệt từ chối lưu (cửa sổ riêng tư, dữ liệu trang bị chặn hoặc hết dung lượng). Không thể khôi phục .vctkey sau khi đóng tab — hãy tải bản sao lưu ngay.',
    'VCTCrypt has no background networking: no telemetry, no analytics, no ads. Encryption and decryption run 100% on your device. The only network request is the optional update check you tap yourself.':
        'VCTCrypt không có hoạt động mạng nền: không telemetry, không phân tích, không quảng cáo. Mã hóa và giải mã chạy 100% trên thiết bị của bạn. Yêu cầu mạng duy nhất là mục Kiểm tra cập nhật tùy chọn do bạn tự bấm.',
    'A .vctpub PUBLIC key is what others use to encrypt files TO you - share it freely. A .vctkey PRIVATE key unlocks those files - keep it secret; it is stored password-protected.':
        'Khóa CÔNG KHAI .vctpub là thứ người khác dùng để mã hóa tệp GỬI CHO bạn — hãy chia sẻ tự do. Khóa RIÊNG .vctkey mở các tệp đó — hãy giữ bí mật; nó được lưu với mật khẩu bảo vệ.',
    '"\$name" will be deleted from this device. Files already encrypted with it are NOT affected, but a deleted private key can never decrypt them again. This cannot be undone.':
        '"\$name" sẽ bị xóa khỏi thiết bị này. Các tệp đã mã hóa bằng nó KHÔNG bị ảnh hưởng, nhưng khóa riêng đã xóa sẽ không bao giờ giải mã lại được. Không thể hoàn tác.',
    'The text becomes a normal .VCT file. Decrypted text is only held in memory; it is written to disk solely when you explicitly choose Save as file, copy or share.':
        'Văn bản trở thành tệp .VCT bình thường. Văn bản đã giải mã chỉ nằm trong bộ nhớ; chỉ được ghi ra đĩa khi bạn chủ động chọn Lưu thành tệp, sao chép hoặc chia sẻ.',
    'V5 files always contain real and decoy bodies of identical length (random filler when no decoy is configured), and older formats always contain all advanced slots. It is impossible to tell from this file whether a decoy or duress password is set - that is by design.':
        'Tệp V5 luôn chứa phần thật và phần mồi dài bằng nhau (khi không có mồi thì lấp bằng dữ liệu ngẫu nhiên mật mã), các định dạng cũ luôn chứa đủ mọi vị trí nâng cao. Không thể biết từ tệp này liệu có đặt mật khẩu mồi hay mật khẩu ép buộc — đó là chủ ý.',
    'The decrypted note will be written to disk as PLAINTEXT. Anyone with access to that file can read it. Save it only where you accept that risk.':
        'Ghi chú đã giải mã sẽ được ghi ra đĩa dưới dạng VĂN BẢN RÕ. Bất kỳ ai truy cập được tệp đó đều đọc được. Chỉ lưu ở nơi bạn chấp nhận rủi ro này.',
    'Password is optional now: with a password the file opens with EITHER the password or the private key; without it, ONLY the private key works.':
        'Mật khẩu giờ là tùy chọn: có mật khẩu thì tệp mở bằng MẬT KHẨU hoặc khóa riêng; không có thì CHỈ khóa riêng mở được.',
    'Wrong password or file corrupted. If this file was encrypted to a recipient key, open it on the Keys page with the matching private key.':
        'Sai mật khẩu hoặc tệp bị hỏng. Nếu tệp được mã hóa cho khóa người nhận, hãy mở ở trang Khóa bằng khóa riêng tương ứng.',
    'Compute SHA-256 / SHA-512 / SHA-3-256 of any file - streamed, so huge files work too - and compare it against an expected checksum.':
        'Tính SHA-256 / SHA-512 / SHA-3-256 của bất kỳ tệp nào — theo luồng, nên tệp lớn vẫn chạy — và so sánh với mã kiểm tra mong đợi.',
    'VCTCrypt runs fully offline: no telemetry, no analytics, no ads. All encryption and decryption happens 100% on your device.':
        'VCTCrypt chạy hoàn toàn ngoại tuyến: không telemetry, không phân tích, không quảng cáo. Mọi mã hóa và giải mã diễn ra 100% trên thiết bị của bạn.',
    'Post-quantum recipient encryption. With a recipient key the password becomes optional - leave it empty for key-only files.':
        'Mã hóa hậu lượng tử cho người nhận. Với khóa người nhận, mật khẩu trở nên tùy chọn — để trống để có tệp chỉ dùng khóa.',
    'Recipient mode cannot be combined with a decoy partition or duress wipe: a recipient private key always unlocks the real content. If you need deniability, encrypt with a password only.':
        'Chế độ người nhận không thể kết hợp với phân vùng mồi hoặc xóa do ép buộc: khóa riêng người nhận luôn mở nội dung thật. Nếu cần chối bỏ, hãy chỉ mã hóa bằng mật khẩu.',
    'VCT-Crypt v5\nChunked AES-256-GCM + Argon2id\nML-KEM-768 (FIPS 203)\n+ Streaming, multi-gigabyte files\n+ Multi-recipient & CLI':
        'VCT-Crypt v5\nAES-256-GCM theo khối + Argon2id\nML-KEM-768 (FIPS 203)\n+ Xử lý theo luồng, tệp khổng lồ\n+ Nhiều người nhận & CLI',
    'Biometric or device authentication is not available on this device.':
        'Xác thực sinh trắc học hoặc thiết bị không khả dụng trên thiết bị này.',
    'V5 (streaming chunks)': 'V5 (khối theo luồng)',
    'AES-256-GCM (chunked)': 'AES-256-GCM (theo khối)',
    'Argon2id · 19 MiB · t=2': 'Argon2id · 19 MiB · t=2',
    'Browser key storage': 'Lưu trữ khóa trong trình duyệt',
    'Remember keys in this browser': 'Ghi nhớ khóa trong trình duyệt này',
    'Off by default: keys stay in memory and are gone when the tab closes. When on, keys are saved in this browser\'s local storage.':
        'Mặc định tắt: khóa chỉ nằm trong bộ nhớ và mất khi đóng thẻ. Khi bật, khóa được lưu trong bộ nhớ cục bộ của trình duyệt này.',
    'Clear stored keys': 'Xóa khóa đã lưu',
    'Keys stored in this browser were cleared.':
        'Đã xóa các khóa được lưu trong trình duyệt này.',
    'What\'s new in v3.0.4': 'Có gì mới trong v3.0.4',
    '• True M3 Expressive navigation bar: 64dp surface-container dock with a 56x32 secondary-container active pill, 24dp icons and label below (horizontal items centred on medium windows) — no nested pill-in-pill dock\n• Settings selectors rebuilt as M3 standard button groups: language is a vertical selector with primary-filled stadium selection; theme is a horizontal selector of separate surface-container-high pills with icon above label, matching the M3 Expressive reference\n• Notes screen top selector now uses the same M3 Expressive horizontal button group instead of the stock segmented button\n• Fixed the large blank area above the duress password card (Outlined/Filled buttons no longer carry an infinite minimum width inside Rows/Wrap, so the decoy file picker renders correctly)\n• Pure UI update; no crypto, storage or format changes':
        '• Thanh điều hướng M3 Expressive đúng chuẩn: nền surface-container cao 64dp, chỉ báo active secondary-container 56x32, biểu tượng 24dp và nhãn bên dưới (ở cửa sổ trung bình xếp ngang và căn giữa) — không còn cảnh viên lớn lồng viên nhỏ\n• Bộ chọn trong Cài đặt làm lại theo button group chuẩn M3: ngôn ngữ là bộ chọn dọc với mục đang chọn tô primary dạng viên thuốc; chủ đề là bộ chọn ngang gồm các viên surface-container-high riêng biệt, biểu tượng trên nhãn dưới, giống mẫu M3 Expressive\n• Bộ chọn đầu trang Ghi chú nay dùng chung button group ngang M3 Expressive thay cho segmented button mặc định\n• Sửa khoảng trống lớn phía trên thẻ mật khẩu cưỡng bức (nút viền/tô không còn chiều rộng tối thiểu vô hạn trong Row/Wrap, hàng chọn tệp mồi hiển thị đúng)\n• Cập nhật thuần giao diện; không thay đổi mã hóa, lưu trữ hay định dạng tệp',
    'What\'s new in v3.0.3': 'Có gì mới trong v3.0.3',
    '• M3 Expressive floating pill bottom bar with animated active indicator (phone, tablet and typical desktop/web windows); ultra-wide windows keep the floating rail\n• New expressive selectors in Settings: language select field + bottom sheet, connected button group for theme mode, shape-morphing choice pills for auto-lock/start page/clipboard, animated accent swatches\n• Static Medium/Bold/Black Noto Sans SC fonts replace the variable font whose default Thin master made text look washed out on white\n• Audit fixes: key-path duress advisory, 384 MB web store cap (160 MB containers now decrypt), safer launch args, drop-read error, per-key legacy warning, typed error mapping, inline duress limits\n• Proactive: web key copies wiped on clear/dispose, safer async warning path, stronger section hierarchy':
        '• Thanh điều hướng nổi dạng viên thuốc theo M3 Expressive với chỉ báo động (điện thoại, máy tính bảng và cửa sổ web/desktop thông thường); màn hình siêu rộng dùng thanh bên nổi\n• Bộ chọn Expressive mới trong Cài đặt: trường chọn ngôn ngữ + bảng dưới, nhóm nút liên kết cho chế độ giao diện, nút thẻ biến hình cho tự khóa/trang mở đầu/bộ nhớ tạm, ô màu nhấn động\n• Phông Noto Sans SC tĩnh Medium/Bold/Black thay cho phông biến thiên có mặc định Thin làm chữ mờ trên nền trắng\n• Sửa theo kiểm toán: cảnh báo cưỡng bức trên nhánh khóa, hạn mức lưu web 384 MB (mở được tệp 160 MB), tham số khởi chạy an toàn hơn, lỗi đọc tệp kéo thả, cảnh báo khóa cũ theo dấu vân tay, ánh xạ lỗi theo kiểu, ghi chú giới hạn cưỡng bức ngay trong mục\n• Chủ động: xóa bản sao khóa web khi bỏ chọn/đóng, đường cảnh báo bất đồng bộ an toàn hơn, phân cấp tiêu đề rõ hơn',
    'What\'s new in v3.0.2': 'Có gì mới trong v3.0.2',
    '• Material 3 Expressive-style refresh: emphasised motion, pill buttons, 28dp cards, stronger type hierarchy and new expressive list items\n• Calmer Encrypt screen: the large VCTCrypt gradient card is replaced by a compact intro row\n• Security fixes: clearing stored web keys now turns the remember switch off; duress + recipient keys are rejected\n• Honest notes: duress is a quick 4 KB wipe and rewritten KDF parameters can disable the trap\n• Old V1-V4 write errors report IO_ERROR; multi-select/drop rejections are shown; Argon2id pinned to RFC 9106 test vector':
        '• Giao diện theo Material 3 Expressive: chuyển động nhấn mạnh, nút dạng viên thuốc, thẻ 28dp, phân cấp chữ rõ hơn và mục danh sách mới\n• Màn hình Mã hóa gọn hơn: bỏ thẻ chuyển sắc VCTCrypt lớn, thay bằng dòng giới thiệu ngắn\n• Sửa bảo mật: xóa khóa web đã lưu cũng tắt công tắc ghi nhớ; từ chối kết hợp cưỡng bức + khóa người nhận\n• Ghi chú trung thực: xóa cưỡng bức là xóa nhanh 4 KB và sửa tham số KDF có thể vô hiệu bẫy\n• Lỗi ghi V1-V4 cũ báo IO_ERROR; hiện cảnh báo khi chọn/kéo thả bị từ chối; Argon2id ghim vector RFC 9106',
    'What\'s new in v3.0.1': 'Có gì mới trong v3.0.1',
    '• Fresh ocean-blue theme and a redesigned home screen\n• V5 hardening: secure random filler, duress wipes even tampered containers, decoy originals are shredded\n• Honest deniability notes, V5 file info, multi-file drag and drop\n• Web keys stay in memory unless you opt in; panic lock clears selections\n• CLI: per-command help, hidden password prompt, Termux paths fixed':
        '• Giao diện xanh đại dương mới và màn hình chính thiết kế lại\n• Củng cố V5: bộ lấp ngẫu nhiên an toàn, ép buộc vẫn xóa dù tệp bị sửa, xóa cả tệp gốc mồi\n• Ghi chú chối bỏ trung thực, thông tin V5, kéo thả nhiều tệp\n• Khóa web chỉ trong bộ nhớ trừ khi bật lưu; khóa hoảng loạn xóa lựa chọn\n• CLI: trợ giúp từng lệnh, nhập mật khẩu ẩn, sửa đường dẫn Termux',
    'This file does not contain readable text. If it was encrypted on the Encrypt tab, decrypt it there instead.':
        'Tệp này không chứa văn bản đọc được. Nếu nó được mã hóa ở tab Mã hóa, hãy giải mã ở đó.',
    'Weak: only about \$bits bits - roughly \$time at 10,000 guesses per second. Mix at least two character types.':
        'Yếu: chỉ khoảng \$bits bit — chừng \$time với 10.000 lần đoán/giây. Hãy trộn ít nhất hai loại ký tự.',
    'Only runs when you tap it. Contacts api.github.com once; nothing is downloaded or installed automatically.':
        'Chỉ chạy khi bạn bấm. Liên hệ api.github.com một lần; không tự tải hay cài đặt gì.',
    'Mirror download': 'Tải qua gương',
    'If GitHub is slow or blocked, the mirror (gh.dpik.top) downloads the same file; it is a third-party proxy. Always verify it against the SHA-256 above.':
        'Nếu GitHub chậm hoặc bị chặn, gương (gh.dpik.top) tải cùng tệp; đây là proxy của bên thứ ba. Luôn kiểm tra tệp bằng SHA-256 ở trên.',
    'Keys live in this browser tab and the private key stays password-wrapped. Enable browser key storage below to keep them across reloads; download a copy to back it up.':
        'Khóa chỉ nằm trong thẻ trình duyệt này và khóa riêng vẫn được bọc bằng mật khẩu. Bật lưu trữ khóa bên dưới để giữ chúng sau khi tải lại; hãy tải một bản sao để dự phòng.',
    'WARNING: entering this password during decryption PERMANENTLY DESTROYS the encrypted file. Irreversible!':
        'CẢNH BÁO: nhập mật khẩu này khi giải mã sẽ PHÁ HỦY VĨNH VIỄN tệp đã mã hóa. Không thể hoàn tác!',
    'Saved to the app Documents folder. Use Share / Save below to store it anywhere (iCloud Drive included).':
        'Đã lưu vào thư mục Documents của ứng dụng. Dùng Chia sẻ / Lưu bên dưới để cất ở bất kỳ đâu (kể cả iCloud Drive).',
    'Statistics are stored locally on this device only. No file names, passwords or paths are ever recorded.':
        'Thống kê chỉ lưu cục bộ trên thiết bị này. Không bao giờ ghi tên tệp, mật khẩu hay đường dẫn.',
    'Decoy / duress options cannot be combined with a recipient key. Clear them or remove the recipient.':
        'Không thể kết hợp tùy chọn mồi / ép buộc với khóa người nhận. Hãy xóa chúng hoặc bỏ khóa người nhận.',
    'This file carries an ML-KEM recipient channel - it can be opened with the recipient private key.':
        'Tệp này có kênh người nhận ML-KEM — có thể mở bằng khóa riêng của người nhận.',
    'Batch mode: the decoy partition is unavailable here. Encrypt files one by one to use a decoy.':
        'Chế độ hàng loạt: không dùng được phân vùng mồi ở đây. Hãy mã hóa từng tệp để dùng mồi.',
    'Entering this password during decryption reveals the decoy file instead of the real one.':
        'Nhập mật khẩu này khi giải mã sẽ hiện tệp mồi thay vì tệp thật.',
    'The decoy partition and duress password are unavailable when encrypting to a public key.':
        'Không dùng được phân vùng mồi và mật khẩu ép buộc khi mã hóa tới khóa công khai.',
    'The file does NOT match the expected checksum. It may be corrupted or tampered with.':
        'Tệp KHÔNG khớp mã kiểm tra mong đợi. Có thể đã hỏng hoặc bị can thiệp.',
    'Saved to \$dir. Share the .vctpub file with anyone who should encrypt files to you.':
        'Đã lưu vào \$dir. Hãy chia sẻ tệp .vctpub với những ai cần mã hóa tệp gửi cho bạn.',
    'Protects the .vctkey file only. Losing it loses every file encrypted to this key.':
        'Chỉ bảo vệ tệp .vctkey. Mất nó là mất mọi tệp đã mã hóa cho khóa này.',
    'This file has no password channel - only the recipient private key can open it.':
        'Tệp này không có kênh mật khẩu — chỉ khóa riêng của người nhận mở được.',
    'The .VCT file is saved to the VCTCrypt folder - open the Files app to find it.':
        'Tệp .VCT được lưu vào thư mục VCTCrypt — mở ứng dụng Tệp để tìm.',
    'No key files yet. Generate a pair or import existing .vctpub / .vctkey files.':
        'Chưa có tệp khóa. Hãy tạo một cặp hoặc nhập tệp .vctpub / .vctkey có sẵn.',
    'After you copy a generated password, the clipboard is wiped automatically.':
        'Sau khi bạn sao chép mật khẩu đã tạo, clipboard tự động bị xóa.',
    'VCTCrypt is free, open-source and ad-free. Donate to support development.':
        'VCTCrypt miễn phí, mã nguồn mở và không quảng cáo. Hãy ủng hộ để phát triển dự án.',
    'File is too large (limit 64 MB). Split or compress it before encrypting.':
        'Tệp quá lớn (giới hạn 64 MB). Hãy chia nhỏ hoặc nén trước khi mã hóa.',
    'The output path is the same as the input file. Choose a different name.':
        'Đường dẫn đầu ra trùng với tệp đầu vào. Hãy chọn tên khác.',
    'Could not check for updates. Check your connection and try again.':
        'Không kiểm tra được cập nhật. Hãy kiểm tra kết nối và thử lại.',
    'The file stays inside this browser tab - download it to keep it.':
        'Tệp vẫn ở trong tab trình duyệt này — hãy tải xuống để giữ lại.',
    'A private key cannot open this file - use the password instead.':
        'Khóa riêng không mở được tệp này — hãy dùng mật khẩu.',
    'Duress password must differ from the main and decoy passwords.':
        'Mật khẩu ép buộc phải khác mật khẩu chính và mật khẩu mồi.',
    'Nothing can open this file: no password and no recipient key.':
        'Không gì mở được tệp này: không có mật khẩu và không có khóa người nhận.',
    'Saved to the VCTCrypt folder - open the Files app to find it.':
        'Đã lưu vào thư mục VCTCrypt — mở ứng dụng Tệp để tìm.',
    'Output verification failed - original file was NOT shredded.':
        'Xác minh đầu ra thất bại — tệp gốc KHÔNG bị xóa.',
    'Select a valid .vctpub recipient key or turn the option off.':
        'Hãy chọn khóa người nhận .vctpub hợp lệ hoặc tắt tùy chọn.',
    'Pick a plausible file to show (e.g. an innocent document)':
        'Chọn một tệp trông hợp lý để hiển thị (ví dụ một tài liệu vô hại)',
    'Clears entered passwords after a period of inactivity.':
        'Xóa mật khẩu đã nhập sau một khoảng không hoạt động.',
    'Encrypt to this public key (password becomes optional)':
        'Mã hóa tới khóa công khai này (mật khẩu trở nên tùy chọn)',
    'The file is intact - it matches the expected checksum.':
        'Tệp nguyên vẹn — khớp với mã kiểm tra mong đợi.',
    'A decoy file was selected - set a decoy password too.':
        'Đã chọn tệp mồi — hãy đặt cả mật khẩu mồi.',
    'All counters will be cleared. This cannot be undone.':
        'Mọi bộ đếm sẽ bị xóa. Không thể hoàn tác.',
    'Every donation keeps the project going - thank you!':
        'Mỗi khoản ủng hộ giúp dự án tiếp tục — cảm ơn bạn!',
    'Paste the checksum you were given, then tap Compare':
        'Dán mã kiểm tra được cung cấp, rồi chạm So sánh',
    'The decoy partition is not available in batch mode.':
        'Không dùng được phân vùng mồi ở chế độ hàng loạt.',
    'Decoy password must differ from the main password.':
        'Mật khẩu mồi phải khác mật khẩu chính.',
    'Generate, import and share post-quantum key pairs':
        'Tạo, nhập và chia sẻ cặp khóa hậu lượng tử',
    'VCTCrypt \$latest is available. You have \$current.':
        'VCTCrypt \$latest đã có. Bạn đang dùng \$current.',
    'Algorithm: VCT-Crypt V5 (AES-256-GCM + Argon2id + ML-KEM-768)':
        'Thuật toán: VCT-Crypt V5 (AES-256-GCM + Argon2id + ML-KEM-768)',
    'Pick the palette you like. Applies instantly.':
        'Chọn bảng màu bạn thích. Áp dụng ngay.',
    'AGPL-3.0 License - free, open source, no ads':
        'Giấy phép AGPL-3.0 — miễn phí, mã nguồn mở, không quảng cáo',
    'Pick the .vctkey file and enter its password':
        'Chọn tệp .vctkey và nhập mật khẩu của nó',
    'e.g. "Laptop" or "Tommy" (shown to senders)':
        'ví dụ "Laptop" hoặc "Tommy" (hiển thị cho người gửi)',
    'Deriving keys (Argon2id)...': 'Đang dẫn xuất khóa (Argon2id)...',
    'Optional. Decoy partition and duress wipe.':
        'Tùy chọn. Phân vùng mồi và xóa do ép buộc.',
    'This private key does not match the file.':
        'Khóa riêng này không khớp với tệp.',
    'Secure any file with triple AES-256-GCM':
        'Bảo vệ bất kỳ tệp nào bằng AES-256-GCM ba lớp',
    'Or drag and drop a file here (desktop)':
        'Hoặc kéo thả tệp vào đây (máy tính)',
    'Password too short (min 8 characters).':
        'Mật khẩu quá ngắn (tối thiểu 8 ký tự).',
    'Encrypt to a Public Key (ML-KEM-768)':
        'Mã hóa tới khóa công khai (ML-KEM-768)',
    'Decrypting (chunked AES-256-GCM)...':
        'Đang giải mã (AES-256-GCM theo khối)...',
    'Encrypting (chunked AES-256-GCM)...':
        'Đang mã hóa (AES-256-GCM theo khối)...',
    'Panic lock: clear all passwords now':
        'Khóa hoảng loạn: xóa mọi mật khẩu ngay',
    'Private key (.vctkey) - keep secret': 'Khóa riêng (.vctkey) — giữ bí mật',
    'Public key (.vctpub) - share freely':
        'Khóa công khai (.vctpub) — chia sẻ tự do',
    'Securely shredding original file...': 'Đang xóa an toàn tệp gốc...',
    'Select at least one character type.': 'Hãy chọn ít nhất một loại ký tự.',
    'Copied. Clipboard clears in \$n s.':
        'Đã sao chép. Clipboard sẽ xóa sau \$n giây.',
    'Enter an expected checksum first': 'Hãy nhập mã kiểm tra mong đợi trước',
    'Original file securely shredded.': 'Tệp gốc đã được xóa an toàn.',
    'Shred original after encryption': 'Xóa tệp gốc sau khi mã hóa',
    'Directories are not supported.': 'Không hỗ trợ thư mục.',
    'Key not stored in this browser':
        'Khóa không được lưu trong trình duyệt này',
    'Not a valid VCTCrypt key file.': 'Không phải tệp khóa VCTCrypt hợp lệ.',
    'Which screen the app opens on.': 'Màn hình ứng dụng mở lúc đầu.',
    'You are on the latest version.': 'Bạn đang dùng phiên bản mới nhất.',
    'Encrypting decoy partition...': 'Đang mã hóa phân vùng mồi...',
    'Not a valid VCTCrypt key file': 'Không phải tệp khóa VCTCrypt hợp lệ',
    '\$ok succeeded, \$fail failed.': '\$ok thành công, \$fail thất bại.',
    'Enter password (min 8 chars)': 'Nhập mật khẩu (tối thiểu 8 ký tự)',
    'File too small or corrupted.': 'Tệp quá nhỏ hoặc bị hỏng.',
    'Restore your encrypted files': 'Khôi phục tệp đã mã hóa',
    'No operations recorded yet.': 'Chưa ghi nhận thao tác nào.',
    'Please select a decoy file.': 'Vui lòng chọn một tệp mồi.',
    'Recipient Keys (ML-KEM-768)': 'Khóa người nhận (ML-KEM-768)',
    'Unsupported key parameters.': 'Tham số khóa không được hỗ trợ.',
    'Wrong private-key password.': 'Sai mật khẩu khóa riêng.',
    'Compute the checksum first': 'Hãy tính mã kiểm tra trước',
    'Layer 1 encryption failed.': 'Mã hóa lớp 1 thất bại.',
    'Layer 2 encryption failed.': 'Mã hóa lớp 2 thất bại.',
    'Layer 3 encryption failed.': 'Mã hóa lớp 3 thất bại.',
    'Private key file (.vctkey)': 'Tệp khóa riêng (.vctkey)',
    'Processing... Please wait.': 'Đang xử lý... Vui lòng chờ.',
    'Advanced Security Options': 'Tùy chọn bảo mật nâng cao',
    'Cannot write output file.': 'Không ghi được tệp đầu ra.',
    'Private key loaded: \$name': 'Đã nạp khóa riêng: \$name',
    'Tap to select a .VCT file': 'Chạm để chọn tệp .VCT',
    'V4 (authenticated header)': 'V4 (tiêu đề được xác thực)',
    'ML-KEM recipient channel': 'Kênh người nhận ML-KEM',
    'Alipay donation QR code': 'Mã QR ủng hộ Alipay',
    'All \$n files encrypted.': 'Đã mã hóa tất cả \$n tệp.',
    'Corrupted payload data.': 'Dữ liệu tải trọng bị hỏng.',
    'Decoy partition enabled': 'Đã bật phân vùng mồi',
    'Passwords do not match.': 'Mật khẩu không khớp.',
    'Unlock with Private Key': 'Mở khóa bằng khóa riêng',
    '~\$bits bits of strength': '~\$bits bit độ mạnh',
    'All passwords cleared.': 'Đã xóa mọi mật khẩu.',
    'Duress wipes triggered': 'Xóa do ép buộc đã kích hoạt',
    'Encrypting \$i of \$n...': 'Đang mã hóa \$i / \$n...',
    'Key derivation failed.': 'Dẫn xuất khóa thất bại.',
    'Leave empty to disable': 'Để trống để tắt',
    'Save unencrypted copy?': 'Lưu bản sao chưa mã hóa?',
    'Website address copied': 'Đã sao chép địa chỉ trang web',
    'Checking for updates…': 'Đang kiểm tra cập nhật…',
    'Could not reach the update server. Check your connection and try again.':
        'Không kết nối được máy chủ cập nhật. Kiểm tra kết nối rồi thử lại.',
    'The update server returned an error. Try again later.':
        'Máy chủ cập nhật báo lỗi. Thử lại sau.',
    'Could not read the update information. Try again later.':
        'Không đọc được thông tin cập nhật. Thử lại sau.',
    'SHA-256 checksum (integrity check, not a publisher signature)':
        'Mã SHA-256 (kiểm tra toàn vẹn, không phải chữ ký nhà phát hành)',
    'Could not read back the output file to verify it. The original file was NOT shredded - check your disk and try again.':
        'Không đọc lại được tệp đầu ra để kiểm tra. Tệp gốc KHÔNG bị xóa — hãy kiểm tra ổ đĩa và thử lại.',
    'Confirm recipient key': 'Xác nhận khóa người nhận',
    'No recipient selected': 'Chưa chọn người nhận',
    'Not a valid VCT file.': 'Không phải tệp VCT hợp lệ.',
    'Verifying password...': 'Đang kiểm tra mật khẩu...',
    'Clipboard auto-clear': 'Tự xóa clipboard',
    'Decoy file is empty.': 'Tệp mồi trống.',
    'Decryption complete!': 'Giải mã hoàn tất!',
    'Encryption complete!': 'Mã hóa hoàn tất!',
    'Private-key password': 'Mật khẩu khóa riêng',
    'Tap to select a file': 'Chạm để chọn tệp',
    'Copied to clipboard': 'Đã sao chép vào clipboard',
    'Duress wipe enabled': 'Đã bật xóa do ép buộc',
    'Header size (bytes)': 'Kích thước tiêu đề (byte)',
    'V2 (advanced slots)': 'V2 (vị trí nâng cao)',
    'View beginner guide': 'Xem hướng dẫn cho người mới',
    'Duress traps armed': 'Bẫy ép buộc đã đặt',
    'Key pair generated': 'Đã tạo cặp khóa',
    'Password Generator': 'Tạo mật khẩu',
    'Password generated': 'Đã tạo mật khẩu',
    'Password verified.': 'Đã xác minh mật khẩu.',
    'V3 (ML-KEM hybrid)': 'V3 (kết hợp ML-KEM)',
    '\$n files selected': 'Đã chọn \$n tệp',
    'Cannot read file.': 'Không đọc được tệp.',
    'Check for updates': 'Kiểm tra cập nhật',
    'Copy to clipboard': 'Sao chép vào clipboard',
    'Decrypt .VCT File': 'Giải mã tệp .VCT',
    'Encrypted payload': 'Tải trọng đã mã hóa',
    'Expected checksum': 'Mã kiểm tra mong đợi',
    'Generate Key Pair': 'Tạo cặp khóa',
    'Reset statistics?': 'Đặt lại thống kê?',
    'The note is empty': 'Ghi chú trống',
    'Use this password': 'Dùng mật khẩu này',
    'Checksum differs': 'Mã kiểm tra khác',
    'Checksum matches': 'Mã kiểm tra khớp',
    'Confirm Password': 'Xác nhận mật khẩu',
    'Decoy partitions': 'Phân vùng mồi',
    'Decrypt with Key': 'Giải mã bằng khóa',
    'Delete key file?': 'Xóa tệp khóa?',
    'ML-KEM recipient': 'Người nhận ML-KEM',
    'No file selected': 'Chưa chọn tệp',
    'Password channel': 'Kênh mật khẩu',
    'Policies & Terms': 'Chính sách & Điều khoản',
    'Reset statistics': 'Đặt lại thống kê',
    'Scan with Alipay': 'Quét bằng Alipay',
    'Update available': 'Có bản cập nhật',
    'Usage Statistics': 'Thống kê sử dụng',
    'Data corrupted.': 'Dữ liệu bị hỏng.',
    'Decoy Partition': 'Phân vùng mồi',
    'Download backup': 'Tải bản sao lưu',
    'Duress Password': 'Mật khẩu ép buộc',
    'File not found.': 'Không tìm thấy tệp.',
    'Files decrypted': 'Tệp đã giải mã',
    'Files encrypted': 'Tệp đã mã hóa',
    'Import Key File': 'Nhập tệp khóa',
    'Personalization': 'Cá nhân hóa',
    'Share / Save QR': 'Chia sẻ / Lưu QR',
    'Checksum (SHA)': 'Mã kiểm tra (SHA)',
    'Choose .vctpub': 'Chọn .vctpub',
    'Data decrypted': 'Dữ liệu đã giải mã',
    'Data encrypted': 'Dữ liệu đã mã hóa',
    'Decoy Password': 'Mật khẩu mồi',
    'File is empty.': 'Tệp trống.',
    'Files shredded': 'Tệp đã xóa an toàn',
    'Key derivation': 'Dẫn xuất khóa',
    'Not a VCT file': 'Không phải tệp VCT',
    'Note decrypted': 'Đã giải mã ghi chú',
    'Note encrypted': 'Đã mã hóa ghi chú',
    'Privacy Policy': 'Chính sách bảo mật',
    'Last modified': 'Sửa đổi lần cuối',
    'Original file': 'Tệp gốc',
    'Weak password': 'Mật khẩu yếu',
    '[GUI Version]': '[Phiên bản GUI]',
    'Accent color': 'Màu nhấn',
    'Decrypt Note': 'Giải mã ghi chú',
    'Encrypt File': 'Mã hóa tệp',
    'Encrypt Note': 'Mã hóa ghi chú',
    'Guide & Help': 'Hướng dẫn & Trợ giúp',
    'Help & Usage': 'Trợ giúp & Cách dùng',
    'Key imported': 'Đã nhập khóa',
    'Note content': 'Nội dung ghi chú',
    'Save as file': 'Lưu thành tệp',
    'Secure Notes': 'Ghi chú bảo mật',
    'Secure Shred': 'Xóa an toàn',
    'Share / Save': 'Chia sẻ / Lưu',
    'Terms of Use': 'Điều khoản sử dụng',
    'V1 (classic)': 'V1 (cổ điển)',
    'Fingerprint': 'Vân tay',
    'Get started': 'Bắt đầu',
    'Key deleted': 'Đã xóa khóa',
    'Decoy File': 'Tệp mồi',
    'Regenerate': 'Tạo lại',
    'Start page': 'Trang khởi động',
    'Use anyway': 'Vẫn dùng',
    'Algorithm': 'Thuật toán',
    'Auto-lock': 'Tự khóa',
    'Changelog': 'Lịch sử thay đổi',
    'Excellent': 'Xuất sắc',
    'File Info': 'Thông tin tệp',
    'File name': 'Tên tệp',
    'File size': 'Kích thước tệp',
    'Checksum': 'Mã kiểm tra',
    'Download': 'Tải xuống',
    'Hashing…': 'Đang băm…',
    'Key name': 'Tên khóa',
    'Language': 'Ngôn ngữ',
    'No 0O1lI': 'Không dùng 0O1lI',
    'Password': 'Mật khẩu',
    'Security': 'Bảo mật',
    'Selected': 'Đã chọn',
    'Settings': 'Cài đặt',
    'Strength': 'Độ mạnh',
    'checksum': 'mã kiểm tra',
    'Compare': 'So sánh',
    'Compute': 'Tính',
    'Decrypt': 'Giải mã',
    'Encrypt': 'Mã hóa',
    'License': 'Giấy phép',
    'Website': 'Trang web',
    'minutes': 'phút',
    '\$n min': '\$n phút',
    'Author': 'Tác giả',
    'Browse': 'Duyệt',
    'Cancel': 'Hủy',
    'Cipher': 'Mã hóa',
    'Delete': 'Xóa',
    'Donate': 'Ủng hộ',
    'Format': 'Định dạng',
    'Length': 'Độ dài',
    'Medium': 'Trung bình',
    'Output': 'Đầu ra',
    'Ready.': 'Sẵn sàng.',
    'Strong': 'Mạnh',
    'System': 'Hệ thống',
    ' bits': ' bit',
    'About': 'Giới thiệu',
    'Clear': 'Xóa',
    'Later': 'Để sau',
    'Light': 'Sáng',
    'Notes': 'Ghi chú',
    'Other': 'Khác',
    'Saved': 'Đã lưu',
    'Theme': 'Giao diện',
    'bytes': 'byte',
    'hours': 'giờ',
    'years': 'năm',
    '\$n s': '\$n giây',
    'Copy': 'Sao chép',
    'Dark': 'Tối',
    'Good': 'Tốt',
    'Keys': 'Khóa',
    'Next': 'Tiếp',
    'Size': 'Kích thước',
    'Skip': 'Bỏ qua',
    'Weak': 'Yếu',
    'days': 'ngày',
    'Off': 'Tắt',
    'yes': 'có',
    'OK': 'OK',
    'no': 'không',
    'Browser memory is full. Download or clear some files, cancel the current selection and try again.':
        'Bộ nhớ trình duyệt đã đầy. Hãy tải xuống hoặc xóa bớt tệp, bỏ chọn tệp hiện tại rồi thử lại.',
    '\$n file(s) were skipped because they are too large or browser memory is full.':
        'Đã bỏ qua \$n tệp vì quá lớn hoặc bộ nhớ trình duyệt đầy.',
    'Legacy key file warning': 'Cảnh báo khóa cũ',
    'This key file uses the old container layout (kpar 0x03), where the embedded display name is not authenticated. The key material is intact, but the name could have been altered. Generate a new key pair if the name matters.':
        'Tệp khóa này dùng bố cục cũ (kpar 0x03), tên hiển thị bên trong không được xác thực. Khóa vẫn nguyên vẹn nhưng tên có thể đã bị sửa. Hãy tạo cặp khóa mới nếu tên quan trọng.',
    'Could not read the dropped file. Try picking it again.':
        'Không thể đọc tệp được kéo thả. Hãy chọn lại tệp.',
    'Quick wipe: overwrites only the first 4 KB, then deletes the file. If the Argon2id parameters in the header are rewritten within the accepted range (8-64 MiB, 1-3 passes), the duress trap will not fire and the file becomes unreadable. Appending/truncating bytes or changing flags/version still destroys it.':
        'Xóa nhanh: chỉ ghi đè 4 KB đầu rồi xóa tệp. Nếu tham số Argon2id trong header bị sửa trong phạm vi hợp lệ (8-64 MiB, 1-3 vòng), bẫy cưỡng bức sẽ không kích hoạt và tệp không mở được. Thêm/cắt byte hoặc đổi cờ/phiên bản vẫn kích hoạt hủy.',
    'Duress password is not checked with recipient keys':
        'Mật khẩu cưỡng bức không được kiểm tra với khóa người nhận',
    'This file was encrypted to recipient keys, so the key path does not evaluate the duress password. New files cannot combine recipient keys with duress, but an older container created with both may still open with a key without being destroyed. If you need duress protection, re-encrypt the file with a password only.':
        'Tệp này được mã hóa cho khóa người nhận, nên nhánh mở bằng khóa không kiểm tra mật khẩu cưỡng bức. Tệp mới không thể kết hợp khóa người nhận với cưỡng bức, nhưng tệp cũ tạo với cả hai vẫn có thể mở bằng khóa mà không bị hủy. Nếu cần bảo vệ cưỡng bức, hãy mã hóa lại chỉ bằng mật khẩu.',
  };

  static final List<(RegExp, List<String>, String)> _viTemplates =
      _buildViTemplates();

  static List<(RegExp, List<String>, String)> _buildViTemplates() {
    final out = <(RegExp, List<String>, String)>[];
    final varRe = RegExp(r'\$[A-Za-z_][A-Za-z0-9_]*');
    for (final e in _vi.entries) {
      if (!e.key.contains(r'$')) continue;
      final vars = <String>[];
      final buf = StringBuffer('^');
      var i = 0;
      for (final m in varRe.allMatches(e.key)) {
        buf.write(RegExp.escape(e.key.substring(i, m.start)));
        vars.add(m.group(0)!);
        buf.write('(.+?)');
        i = m.end;
      }
      buf.write(RegExp.escape(e.key.substring(i)));
      buf.write(r'$');
      out.add((RegExp(buf.toString(), dotAll: true), vars, e.value));
    }
    // Longest key first so the most specific template wins.
    out.sort((a, b) => b.$3.length.compareTo(a.$3.length));
    return out;
  }

  String _trVi(String en) {
    final exact = _vi[en];
    if (exact != null) return exact;
    for (final (re, vars, template) in _viTemplates) {
      final m = re.firstMatch(en);
      if (m == null) continue;
      var out = template;
      for (var i = 0; i < vars.length; i++) {
        out = out.replaceAll(vars[i], m.group(i + 1) ?? '');
      }
      return out;
    }
    return en;
  }

  // ---- Test-only surface (audit Z-06) ----------------------------------
  // The Vietnamese table is keyed by the English source string, so any
  // English text edited without a matching _vi entry silently shows English
  // in the Vietnamese UI. These accessors let the CI coverage test assert
  // that every tr() English argument resolves, failing the build instead of
  // letting the gap ship.

  @visibleForTesting
  static Map<String, String> get viTable => _vi;

  @visibleForTesting
  static List<(RegExp, List<String>, String)> get viTemplates => _viTemplates;

  /// Whether [en] resolves to a Vietnamese translation: an exact key in
  /// [_vi], or a match against one of the parameterised templates built
  /// from the `$var` keys. Exposed for the coverage assertion.
  @visibleForTesting
  static bool viResolves(String en) {
    if (_vi.containsKey(en)) return true;
    for (final (re, _, __) in _viTemplates) {
      if (re.hasMatch(en)) return true;
    }
    return false;
  }

  /// v2.2.1: 5-way localized string helper
  /// [en] English, [zh] 中文, [fr] Français, [de] Deutsch,
  /// [legacyHannom] the retired Chữ Nôm string (kept only so the call
  /// sites stay untouched; never shown).
  String tr(String en, String zh, String fr, String de, String legacyHannom) {
    switch (lang) {
      case AppLanguage.chinese:
        return zh;
      case AppLanguage.french:
        return fr;
      case AppLanguage.german:
        return de;
      case AppLanguage.vietnamese:
        return _trVi(en);
      case AppLanguage.english:
        return en;
    }
  }

  // ---- App ----
  String get appName => 'VCTCrypt';
  String get appVersion => 'v3.0.4';
  String get guiVersion =>
      tr('[GUI Version]', '[图形界面版]', '[Version GUI]', '[GUI-Version]', '[界面版]');
  String get author => 'Tommy';
  String get algorithm => tr(
      'Algorithm: VCT-Crypt V5 (AES-256-GCM + Argon2id + ML-KEM-768)',
      '算法: VCT-Crypt V5（AES-256-GCM + Argon2id + ML-KEM-768）',
      'Algorithme : VCT-Crypt V5 (AES-256-GCM + Argon2id + ML-KEM-768)',
      'Algorithmus: VCT-Crypt V5 (AES-256-GCM + Argon2id + ML-KEM-768)',
      '算法: VCT-Crypt V5（AES-256-GCM + Argon2id + ML-KEM-768）');
  String get whatsNew => tr(
      'v2.7.5 (security): V3 decryption no longer trusts the plaintext flags byte - both channels are tried, so a one-byte flip cannot break the file; decrypted and key file names are stripped of bidi/zero-width characters; file info shows V3/V4 correctly; shredding now also verifies the decoy partition and compares the recovered plaintext; the key dialog obeys panic lock; strength catches "P@ssw0rd1" and near-repeats. v2.7.2 (security): the original is shredded only after the freshly written container is fully re-decrypted layer by layer (audit C-S-2); auto-lock also clears the note text and any decrypted note; Save as file confirms that the copy is plaintext; one strength estimator is shared by every field and weak key wrap passwords need a second confirmation; cracking-time text uses the honest 10k guesses/s. v2.7.1 (security): the decoy / duress / shred counters are removed entirely instead of only hidden - on the web they were plaintext localStorage, so "duressFired" told an observer that a duress password existed and had been used; old counters are wiped at startup on every platform. Key generation now warns when the .vctkey wrap password uses a single character class (eight digits fall in months), and the web CSP allows blob: for drag-and-drop. v2.7.0 web edition: a full browser port with the same Material 3 interface - decoy partition, duress password (a duress hit is rejected exactly like a wrong password) and ML-KEM-768 recipient keys all work on the web; the private key stays password-wrapped inside this browser and can be downloaded as a backup. New in v2.6.0 (security): the V4 header also authenticates the partition slot, the on-disk version/flags bytes and the duress slot, so swapping real/decoy slots or grafting a duress slot is rejected; the recipient fingerprint is shown and must be confirmed before encrypting to a .vctpub; note temp files use a private 0700 directory with random names, and encrypted output names are randomized; ML-KEM paths enforce size ceilings; passwords count Unicode code points and need at least 8; duress shred I/O no longer scales with file size; decrypted names drop bidi and zero-width characters. Files from v2.5.0 and older still open.',
      'v2.7.5 安全更新：V3 解密不再信任明文 flags，双通道无条件尝试，翻转该字节不会破坏文件；解密文件名与 .vctpub 名称清除 bidi/零宽字符；文件信息正确显示 V3/V4；粉碎前同时验证诱饵分区并比对明文；密钥对话框响应恐慌锁；强度估算可识别“P@ssw0rd1”与近似重复串。v2.7.2 安全更新：只有新写入的容器被逐层完整试解密通过后才粉碎原件（审计 C-S-2）；自动锁同时清空笔记文本与已解密内容；“另存为”会确认该副本为明文；全应用统一密码强度估算，弱密钥包裹密码需二次确认；破解时间按诚实的每秒一万次计算。v2.7.1 安全更新：伪装/胁迫/粉碎计数器不再仅隐藏显示，而是彻底删除——网页端它们存于明文 localStorage，"duressFired" 等于告诉查看者存在并触发过胁迫密码；升级后各平台启动时自动清除旧计数。生成密钥时，若 .vctkey 包裹密码只用单一字符类（纯 8 位数字数月可破），界面会给出醒目警告；网页 CSP 的 connect-src 补上 blob: 以支持拖放。v2.7.0 网页版：完整浏览器移植，沿用同一套 Material Design 3 界面——伪装分区、胁迫密码（命中时与错误密码表现完全一致）与 ML-KEM-768 收件人密钥均可在网页端使用；私钥以密码包裹保存在当前浏览器内，并支持下载备份。v2.6.0 安全更新：V4 头部同时认证分区槽位、磁盘上的版本/标志位与胁迫槽，交换真实/诱饵槽或移植胁迫槽都会被拒绝；加密给 .vctpub 前显示收件人指纹并要求确认；笔记临时明文改用 0700 私有目录 + 随机名，加密输出名也随之随机化；ML-KEM 路径补上大小上限；密码按 Unicode 码点计数且至少 8 位；胁迫销毁的 I/O 不再随文件大小增长；解密文件名剔除双向覆写与零宽字符。v2.5.0 及更早的文件照常打开。',
      'v2.7.5 (sécurité) : le déchiffrement V3 ignore l\'octet flags en clair (les deux canaux sont essayés) ; les noms déchiffrés et .vctpub sont nettoyés des caractères bidi/à largeur nulle ; l\'info fichier affiche V3/V4 ; la destruction vérifie aussi la partition leurre et compare le clair ; le dialogue de clé obéit au verrouillage d\'urgence ; l\'estimateur attrape « P@ssw0rd1 » et les quasi-répétitions. v2.7.2 (sécurité) : l\'original n\'est détruit qu\'après un déchiffrement complet du conteneur fraîchement écrit (audit C-S-2) ; le verrouillage auto efface aussi les notes et le texte déchiffré ; « Enregistrer en tant que fichier » confirme que la copie est en clair ; un estimateur de robustesse unique sert à tous les champs et un mot de passe de clé faible exige une seconde confirmation ; le temps de cassage utilise 10 000 essais/s. v2.7.1 (sécurité) : les compteurs leurre / contrainte / destruction sont supprimés au lieu d\'être seulement masqués - sur le web ils étaient en localStorage en clair, donc « duressFired » révélait qu\'un mot de passe de contrainte existait et avait servi ; les anciens compteurs sont effacés au démarrage sur toutes les plateformes. La génération de clé avertit désormais si le mot de passe de la .vctkey n\'utilise qu\'une classe de caractères (huit chiffres tombent en quelques mois), et la CSP web autorise blob: pour le glisser-déposer. Édition web v2.7.0 : portage complet du navigateur avec la même interface Material 3 - partition leurre, mot de passe de contrainte (rejeté exactement comme un mot de passe erroné) et clés destinataires ML-KEM-768 fonctionnent sur le web ; la clé privée reste protégée par mot de passe dans ce navigateur et peut être téléchargée. Nouveautés de la v2.6.0 (sécurité) : l\'en-tête V4 authentifie aussi l\'emplacement de la partition, les octets version/drapeaux du disque et l\'emplacement de contrainte, donc échanger les emplacements réel/leurre ou greffer un emplacement de contrainte est rejeté ; l\'empreinte du destinataire est affichée et doit être confirmée avant de chiffrer vers une .vctpub ; les fichiers temporaires des notes utilisent un dossier privé 0700 avec des noms aléatoires, et le nom des sorties chiffrées est randomisé ; les chemins ML-KEM appliquent des plafonds de taille ; les mots de passe comptent les points de code Unicode et exigent 8 caractères ; l\'E/S de destruction sous contrainte ne dépend plus de la taille du fichier ; les noms décryptés perdent les caractères bidirectionnels et à largeur nulle. Les fichiers v2.5.0 et antérieurs s\'ouvrent toujours.',
      'v2.7.5 (Sicherheit): Die V3-Entschlüsselung ignoriert das Klartext-Flags-Byte (beide Kanäle werden versucht); entschlüsselte und .vctpub-Namen werden von Bidi-/Zero-Width-Zeichen befreit; die Dateiinfo zeigt V3/V4; die Vernichtung prüft auch die Köder-Partition und vergleicht den Klartext; der Schlüsseldialog folgt der Paniksperre; der Schätzer erkennt „P@ssw0rd1" und Fast-Wiederholungen. v2.7.2 (Sicherheit): Das Original wird erst gelöscht, nachdem der neu geschriebene Container vollständig testentschlüsselt wurde (Audit C-S-2); die automatische Sperre leert auch Notizen und entschlüsselten Text; „Als Datei speichern" bestätigt, dass die Kopie Klartext ist; ein gemeinsamer Stärke-Schätzer gilt für alle Felder und schwache Schlüssel-Passwörter brauchen eine zweite Bestätigung; die Knackzeit nutzt ehrliche 10.000 Versuche/s. v2.7.1 (Sicherheit): Die Köder-/Zwangs-/Vernichtungs-Zähler werden entfernt statt nur ausgeblendet – im Web lagen sie im Klartext-localStorage, sodass "duressFired" verriet, dass ein Zwangspasswort existierte und benutzt wurde; alte Zähler werden beim Start auf allen Plattformen gelöscht. Die Schlüsselerzeugung warnt jetzt, wenn das .vctkey-Passwort nur eine Zeichenklasse nutzt (acht Ziffern fallen in Monaten), und die Web-CSP erlaubt blob: für Drag-and-drop. Web-Edition v2.7.0: vollständige Browser-Portierung mit derselben Material-3-Oberfläche – Köder-Partition, Zwangspasswort (wird genau wie ein falsches Passwort abgelehnt) und ML-KEM-768-Empfängerschlüssel funktionieren im Web; der private Schlüssel bleibt passwortgeschützt in diesem Browser und kann heruntergeladen werden. Neues in v2.6.0 (Sicherheit): Der V4-Header authentifiziert jetzt auch den Partitions-Slot, die Version/Flags-Bytes auf der Platte und den Zwangs-Slot – das Tauschen von Echt-/Köder-Slots oder das Anhängen eines Zwangs-Slots wird abgelehnt; der Empfänger-Fingerabdruck wird angezeigt und muss vor dem Verschlüsseln an eine .vctpub bestätigt werden; Notiz-Temporärdateien nutzen ein privates 0700-Verzeichnis mit Zufallsnamen, verschlüsselte Ausgaben werden zufällig benannt; ML-KEM-Pfade erzwingen Größenlimits; Passwörter zählen Unicode-Codepunkte und brauchen mindestens 8; die Zwangs-Lösch-I/O skaliert nicht mehr mit der Dateigröße; entschlüsselte Namen verlieren Bidi- und Zero-Width-Zeichen. Dateien aus v2.5.0 und älter öffnen weiterhin.',
      'v2.7.5（修保密）：V3 解碼今空信明文 flags，雙通道皆試，翻一字節空壞集信；解碼名吧 .vctpub 名今除 bidi／零寬字；集信信息正顯 V3／V4；碎前又驗誘餌分區吧比明文；密鎖對話響恐慌鎖；強度估法得「P@ssw0rd1」吧近似重複。v2.7.2（修保密）：唯新集得層層全試解乃碎原信（審計 C-S-2）；自鎖今又清記註吧㐌解之文，「留成集信」須確認其為明文；全應用一密口強度估法吧弱包裹密口須再確認；破解時按每秒萬猜實算。v2.7.1（修保密）：數計偽裝／脅迫／碎信空只藏，今盡除——於網頁乃明文 localStorage，「duressFired」即告觀者脅迫密口曾存吧曾用；舊數計各端起時自清。造鎖若 .vctkey 包裹密口只用一類字（純八位數月內可破），界面顯警；網頁 CSP 之 connect-src 補 blob: 以容拖放。v2.7.0 網頁版：全瀏覽器移植，同用 Material Design 3 界面——分區偽裝、脅迫密口（中時與錯密口全同）吧鎖認收 ML-KEM-768 皆得用於網頁；私鎖以密口包裹留於此瀏覽器，可下載備份。v2.6.0 版本新（修保密）：場頭 V4 今又認證槽位分區、字節版本／標誌於碟吧槽脅，換槽真偽或移槽脅皆得拒；碼化朱 .vctpub 前顯指紋鎖須確認；暫文記註居目私 0700 名隨機，名集信碼化亦隨機；通道 ML-KEM 今固界大小；密口計碼點 Unicode 吧須 ≥8；IO 碎脅空仍隨大小集信；名解碼得除符雙向吧零寬。集信 v2.5.0 吧舊開如常。');

  /// v1.4.0: share / save button label (mobile result cards).
  String get shareBtn => tr('Share / Save', '分享 / 存储', 'Partager / Enregistrer',
      'Teilen / Speichern', '分 / 留');

  /// v2.6.0 web port: browser builds cannot write silently, so results
  /// need an explicit download action.
  String get downloadBtn =>
      tr('Download', '下载', 'Télécharger', 'Herunterladen', '下載');
  String get webDownloadHint => tr(
      'The file stays inside this browser tab - download it to keep it.',
      '文件只保留在当前浏览器标签页内，请下载保存。',
      'Le fichier reste dans cet onglet du navigateur - téléchargez-le pour le conserver.',
      'Die Datei bleibt in diesem Browser-Tab – laden Sie sie herunter, um sie zu behalten.',
      '集信只留於此瀏覽頁，下載乃存。');

  // ---- Secure Notes (v1.5.0) ----
  String get notesTitle =>
      tr('Secure Notes', '安全笔记', 'Notes sécurisées', 'Sichere Notizen', '記註保密');
  String get noteEncrypt => tr('Encrypt Note', '加密笔记', 'Chiffrer une note',
      'Notiz verschlüsseln', '碼化記註');
  String get noteDecrypt => tr('Decrypt Note', '解密笔记', 'Déchiffrer une note',
      'Notiz entschlüsseln', '解碼記註');
  String get noteHint => tr(
      'The text becomes a normal .VCT file. Decrypted text is only held in memory; it is written to disk solely when you explicitly choose Save as file, copy or share.',
      '文本将加密为标准 .VCT 文件。解密后的文本只驻留内存；仅当你主动选择“另存为文件”、复制或分享时才会写出磁盘。',
      'Le texte devient un fichier .VCT normal. Le texte déchiffré reste en mémoire ; il n\'est écrit sur le disque que si vous choisissez explicitement « Enregistrer en tant que fichier », copiez ou partagez.',
      'Der Text wird zu einer normalen .VCT-Datei. Entschlüsselter Text bleibt nur im Speicher; er wird nur dann auf die Festplatte geschrieben, wenn Sie ausdrücklich „Als Datei speichern" wählen, kopieren oder teilen.',
      '文本㑹得碼化為平常 .VCT 集信。㐌解碼之文本只居記憶；唯當汝自擇「留成集信」、抄或分時，方寫出碟。');
  String get noteContentLabel =>
      tr('Note content', '笔记内容', 'Contenu de la note', 'Notizinhalt', '內容記註');
  String get noteEmpty => tr('The note is empty', '笔记内容为空', 'La note est vide',
      'Die Notiz ist leer', '記註空');
  String get noteEncrypted => tr('Note encrypted', '笔记已加密', 'Note chiffrée',
      'Notiz verschlüsselt', '㐌碼化記註');
  String get noteEncryptedMobile => tr(
      'Saved to the app Documents folder. Use Share / Save below to store it anywhere (iCloud Drive included).',
      '已保存到应用文稿目录。用下方“分享 / 存储”可存到任意位置（含 iCloud 云盘）。',
      'Enregistré dans le dossier Documents de l\'application. Utilisez « Partager / Enregistrer » ci-dessous pour le stocker où vous voulez (iCloud Drive inclus).',
      'Im Dokumente-Ordner der App gespeichert. Verwenden Sie unten „Teilen / Speichern", um sie überall zu speichern (inkl. iCloud Drive).',
      '㐌留入應用之材料書目。用下方「分 / 留」朱留於任意處（含 iCloud Drive）。');
  String get noteDecrypted => tr('Note decrypted', '笔记已解密', 'Note déchiffrée',
      'Notiz entschlüsselt', '㐌解碼記註');
  String get noteSavedAs =>
      tr('Saved', '已保存', 'Enregistré', 'Gespeichert', '㐌留');
  String get noteSaveAsFile => tr('Save as file', '另存为文件',
      'Enregistrer en tant que fichier', 'Als Datei speichern', '留成集信');
  String get noteSaveAsWarnTitle => tr(
      'Save unencrypted copy?',
      '保存未加密副本？',
      'Enregistrer une copie non chiffrée ?',
      'Unverschlüsselte Kopie speichern?',
      '留未碼化之本？');
  String get noteSaveAsWarnBody => tr(
      'The decrypted note will be written to disk as PLAINTEXT. Anyone with access to that file can read it. Save it only where you accept that risk.',
      '解密后的笔记将以明文写入磁盘，任何能访问该文件的人都能读取。请仅在可接受此风险的位置保存。',
      'La note déchiffrée sera écrite sur le disque EN CLAIR. Quiconque a accès à ce fichier pourra la lire. Enregistrez-la uniquement là où ce risque est acceptable.',
      'Die entschlüsselte Notiz wird als KLARTEXT auf die Festplatte geschrieben. Jeder mit Zugriff auf diese Datei kann sie lesen. Speichern Sie sie nur dort, wo dieses Risiko akzeptabel ist.',
      '㐌解碼之記註㑹以明文寫出碟，凡得近此信者皆得讀。唯留於可受此險之處。');
  String get noteNotText => tr(
      'This file does not contain readable text. If it was encrypted on the Encrypt tab, decrypt it there instead.',
      '该文件不含可读文本。如果它是在“加密”页加密的普通文件，请回到“解密”页进行解密。',
      'Ce fichier ne contient pas de texte lisible. S\'il a été chiffré dans l\'onglet Chiffrer, déchiffrez-le plutôt là-bas.',
      'Diese Datei enthält keinen lesbaren Text. Wenn sie auf der Registerkarte „Verschlüsseln" verschlüsselt wurde, entschlüsseln Sie sie stattdessen dort.',
      '集信尼空含得讀之文本。若它㐌於「碼化」頁得碼化，請回「解碼」頁解碼。');
  String get strengthLabel =>
      tr('Strength', '强度', 'Robustesse', 'Stärke', '強度');
  String get strengthGood => tr('Good', '良好', 'Bon', 'Gut', '好');
  String get strengthBits => tr(' bits', ' 位', ' bits', ' Bit', ' 位');

  // ---- Navigation ----
  String get navEncrypt =>
      tr('Encrypt', '加密', 'Chiffrer', 'Verschlüsseln', '碼化');
  String get navDecrypt =>
      tr('Decrypt', '解密', 'Déchiffrer', 'Entschlüsseln', '解碼');
  String get navSettings =>
      tr('Settings', '设置', 'Réglages', 'Einstellungen', '設置');
  String get navNotes => tr('Notes', '笔记', 'Notes', 'Notizen', '記註');
  String get navKeys => tr('Keys', '密钥', 'Clés', 'Schlüssel', '鎖');

  // ---- Keys screen (v1.6.0, ML-KEM-768) ----
  String get keysTitle => tr(
      'Recipient Keys (ML-KEM-768)',
      '收件人密钥（ML-KEM-768）',
      'Clés du destinataire (ML-KEM-768)',
      'Empfängerschlüssel (ML-KEM-768)',
      '𠊛認鎖（ML-KEM-768）');
  String get keysSubtitle => tr(
      'Generate, import and share post-quantum key pairs',
      '生成、导入并分享后量子密钥对',
      'Générer, importer et partager des paires de clés post-quantiques',
      'Post-Quanten-Schlüsselpaare erzeugen, importieren und teilen',
      '造、入吧分對鎖後量子');
  String get keysIntro => tr(
      'A .vctpub PUBLIC key is what others use to encrypt files TO you - share it freely. A .vctkey PRIVATE key unlocks those files - keep it secret; it is stored password-protected.',
      '.vctpub 公钥供他人向你加密文件时使用，可放心分享；.vctkey 私钥用于解开这些文件，务必保密，它以密码保护形式存储。',
      'Une clé PUBLIQUE .vctpub sert aux autres à chiffrer des fichiers POUR vous — partagez-la librement. Une clé PRIVÉE .vctkey déverrouille ces fichiers — gardez-la secrète ; elle est stockée protégée par mot de passe.',
      'Ein .vctpub-ÖFFENTLICHER Schlüssel wird von anderen verwendet, um Dateien AN SIE zu verschlüsseln – teilen Sie ihn frei. Ein .vctkey-PRIVATER Schlüssel entsperrt diese Dateien – halten Sie ihn geheim; er wird passwortgeschützt gespeichert.',
      '.vctpub 鎖公開羅物𠊛他用以碼化集信朱伴——放心分。.vctkey 鎖私開鎖仍集信底——守密；它得留固密口保護。');
  String get genKeyBtn => tr('Generate Key Pair', '生成密钥对',
      'Générer une paire de clés', 'Schlüsselpaar erzeugen', '造對鎖');
  String get importKeyBtn => tr('Import Key File', '导入密钥文件',
      'Importer un fichier de clé', 'Schlüsseldatei importieren', '入鎖集信');
  String get keyNameLabel =>
      tr('Key name', '密钥名称', 'Nom de la clé', 'Schlüsselname', '名鎖');
  String get keyNameHint => tr(
      'e.g. "Laptop" or "Tommy" (shown to senders)',
      '例如“笔记本电脑”或“Tommy”（发送方会看到）',
      'ex. « Portable » ou « Tommy » (visible par les expéditeurs)',
      'z. B. „Laptop" oder „Tommy" (für Absender sichtbar)',
      '例「電腦」或「Tommy」（𠊛送㑹見）');
  String get keyPwLabel => tr(
      'Private-key password',
      '私钥保护密码',
      'Mot de passe de la clé privée',
      'Passwort des privaten Schlüssels',
      '密口鎖私');
  String get keyPwHint => tr(
      'Protects the .vctkey file only. Losing it loses every file encrypted to this key.',
      '仅用于保护 .vctkey 文件本身。忘记它将无法解开用此密钥加密的所有文件。',
      'Protège uniquement le fichier .vctkey. Le perdre, c\'est perdre tous les fichiers chiffrés avec cette clé.',
      'Schützt nur die .vctkey-Datei. Wer es verliert, verliert alle mit diesem Schlüssel verschlüsselten Dateien.',
      '只護 .vctkey 集信本身。失它羅失每㐌用鎖尼碼化之集信。');

  /// v2.7.1 (audit N-02): a .vctkey is a long-term private key, so a
  /// single-character-class password (e.g. 8 digits) is flagged even
  /// though it passes the length check.
  /// v2.7.2 (audit N-01): the old text claimed eight digits survive
  /// "months"; at the generator's 10k guesses/s it is about 2.8 hours.
  /// The caller now computes the real figure from the bit estimate.
  /// (Y-20) The "8 digits ≈ 2.8 h" figure here and the "40 bits ≈ 3.5
  /// years" figure in the changelog are two independent reference points,
  /// both at 10k guesses/s — they describe different password classes and
  /// must not be conflated.
  String keyPwWeakAt(String bits, String time) => tr(
      'Weak: only about $bits bits - roughly $time at 10,000 guesses per second. Mix at least two character types.',
      '偏弱：仅约 $bits 位，按每秒 1 万次尝试约需 $time。请混用至少两类字符。',
      'Faible : environ $bits bits seulement - environ $time à 10 000 essais/s. Mélangez au moins deux types de caractères.',
      'Schwach: nur etwa $bits Bit - rund $time bei 10.000 Versuchen/s. Mindestens zwei Zeichentypen mischen.',
      '弱：僅約 $bits 位，每秒一萬試約需 $time。請混用至少兩類字。');
  String get timeMinutes => tr('minutes', '分钟', 'minutes', 'Minuten', '分');
  String get timeHours => tr('hours', '小时', 'heures', 'Stunden', '時');
  String get timeDays => tr('days', '天', 'jours', 'Tage', '日');
  String get timeYears => tr('years', '年', 'ans', 'Jahre', '年');
  String get weakPwTitle => tr('Weak password', '密码偏弱', 'Mot de passe faible',
      'Schwaches Passwort', '密口弱');
  String get useAnyway => tr(
      'Use anyway', '仍然使用', 'Utiliser quand même', 'Trotzdem verwenden', '仍用');
  String get keySaveFailedTitle => tr(
      'Key not stored in this browser',
      '密钥未能保存在浏览器中',
      'Clé non enregistrée dans ce navigateur',
      'Schlüssel nicht in diesem Browser gespeichert',
      '鎖空得留於此瀏覽器');
  String get keySaveFailedBody => tr(
      'The key pair was generated, but this browser refused to persist it (private window, blocked site data or storage full). The .vctkey cannot be recovered after you close this tab - download a backup now.',
      '密钥对已生成，但浏览器拒绝持久保存（无痕窗口、站点数据被阻止或存储已满）。关闭标签页后 .vctkey 将无法恢复——请立即下载备份。',
      'La paire de clés a été générée, mais ce navigateur a refusé de la conserver (fenêtre privée, données de site bloquées ou stockage plein). La .vctkey sera irrécupérable après la fermeture de cet onglet - téléchargez une sauvegarde maintenant.',
      'Das Schlüsselpaar wurde erzeugt, aber dieser Browser hat es nicht gespeichert (privates Fenster, blockierte Websitedaten oder Speicher voll). Die .vctkey ist nach dem Schließen dieses Tabs verloren – laden Sie jetzt eine Sicherung herunter.',
      '對鎖㐌造，然此瀏覽器拒不存（無痕窗、站據被阻或存滿）。閉此頁後 .vctkey 空得復——今即下載備份。');
  String get keyExportBackup => tr('Download backup', '下载备份',
      'Télécharger la sauvegarde', 'Sicherung herunterladen', '下載備份');
  String get keyGenOk => tr('Key pair generated', '密钥对已生成',
      'Paire de clés générée', 'Schlüsselpaar erzeugt', '㐌造對鎖');
  String keyGenOkBody(String dir) => tr(
      'Saved to $dir. Share the .vctpub file with anyone who should encrypt files to you.',
      '已保存到 $dir。把 .vctpub 文件发给需要向你加密文件的人。',
      'Enregistrée dans $dir. Partagez le fichier .vctpub avec quiconque doit vous chiffrer des fichiers.',
      'Gespeichert unter $dir. Teilen Sie die .vctpub-Datei mit allen, die Ihnen Dateien verschlüsseln sollen.',
      '㐌留入 $dir。分集信 .vctpub 朱任意埃需碼化集信朱伴。');
  String get keyFingerprint =>
      tr('Fingerprint', '指纹', 'Empreinte', 'Fingerabdruck', '指紋');
  String get keyTypePublicLabel => tr(
      'Public key (.vctpub) - share freely',
      '公钥（.vctpub）——可自由分享',
      'Clé publique (.vctpub) — partagez librement',
      'Öffentlicher Schlüssel (.vctpub) – frei teilen',
      '鎖公開（.vctpub）——自得分');
  String get keyTypePrivateLabel => tr(
      'Private key (.vctkey) - keep secret',
      '私钥（.vctkey）——务必保密',
      'Clé privée (.vctkey) — gardez secrète',
      'Privater Schlüssel (.vctkey) – geheim halten',
      '鎖私（.vctkey）——守密');
  String get keyInvalidFile => tr(
      'Not a valid VCTCrypt key file',
      '不是有效的 VCTCrypt 密钥文件',
      'Fichier de clé VCTCrypt non valide',
      'Keine gültige VCTCrypt-Schlüsseldatei',
      '空沛合例 VCTCrypt 鎖集信');
  String get noKeysYet => tr(
      'No key files yet. Generate a pair or import existing .vctpub / .vctkey files.',
      '还没有密钥文件。可生成一对，或导入已有的 .vctpub / .vctkey 文件。',
      'Aucun fichier de clé pour l\'instant. Générez une paire ou importez des fichiers .vctpub / .vctkey existants.',
      'Noch keine Schlüsseldateien. Erzeugen Sie ein Paar oder importieren Sie vorhandene .vctpub-/ .vctkey-Dateien.',
      '未有鎖集信。造一對，或入固有之 .vctpub / .vctkey 集信。');
  String get deleteKeyBtn => tr('Delete', '删除', 'Supprimer', 'Löschen', '除');
  String get deleteKeyConfirmTitle => tr('Delete key file?', '删除密钥文件？',
      'Supprimer le fichier de clé ?', 'Schlüsseldatei löschen?', '除鎖集信？');
  String deleteKeyConfirmBody(String name) => tr(
      '"$name" will be deleted from this device. Files already encrypted with it are NOT affected, but a deleted private key can never decrypt them again. This cannot be undone.',
      '“$name”将从本设备删除。已用它加密的文件不受影响，但私钥一旦删除，那些文件将永远无法解开。此操作不可撤销。',
      '« $name » sera supprimé de cet appareil. Les fichiers déjà chiffrés avec cette clé ne sont PAS affectés, mais une clé privée supprimée ne pourra plus jamais les déchiffrer. Cette action est irréversible.',
      '„$name" wird von diesem Gerät gelöscht. Bereits damit verschlüsselte Dateien sind NICHT betroffen, aber ein gelöschter privater Schlüssel kann sie nie wieder entschlüsseln. Dies kann nicht rückgängig gemacht werden.',
      '「$name」㑹得除離設備尼。㐌用它碼化之仍集信空受影響，但鎖私㐌除空包得解碼來。空得返。');
  String get keyImported => tr(
      'Key imported', '密钥已导入', 'Clé importée', 'Schlüssel importiert', '㐌入鎖');
  String get keyDeleted =>
      tr('Key deleted', '密钥已删除', 'Clé supprimée', 'Schlüssel gelöscht', '㐌除鎖');

  /// Shown instead of the folder path in the browser build.
  String get keysWebNote => tr(
      'Keys live in this browser tab and the private key stays password-wrapped. Enable browser key storage below to keep them across reloads; download a copy to back it up.',
      '密钥仅保存在当前浏览器标签页中，私钥始终受密码保护。可在下方开启“浏览器密钥存储”以跨刷新保留；也可下载文件做备份。',
      'Les clés vivent dans cet onglet et la clé privée demeure protégée par mot de passe. Activez le stockage ci-dessous pour les conserver après rechargement ; téléchargez une copie pour la sauvegarder.',
      'Schlüssel leben in diesem Browser-Tab, der private Schlüssel bleibt passwortgeschützt. Aktivieren Sie unten den Schlüsselspeicher, um sie über Reloads hinweg zu behalten; laden Sie eine Kopie als Backup herunter.',
      '鎖得留固 Browser 尼，鎖私仍得密口保護。下載一份朱備份。');
  String get mlkemLabel => 'ML-KEM-768';

  // ---- Encrypt screen ----
  String get encryptTitle => tr('Encrypt File', '加密文件', 'Chiffrer un fichier',
      'Datei verschlüsseln', '碼化集信');
  String get encryptSubtitle => tr(
      'Secure any file with triple AES-256-GCM',
      '使用三层 AES-256-GCM 加密任意文件',
      'Sécurisez n\'importe quel fichier avec le triple AES-256-GCM',
      'Sichern Sie jede Datei mit dreifachem AES-256-GCM',
      '用三層 AES-256-GCM 保密每集信');
  String get selectFile => tr(
      'Tap to select a file',
      '点击选择文件',
      'Touchez pour sélectionner un fichier',
      'Zum Auswählen einer Datei tippen',
      '按以選集信');
  String get selectFileHint => tr(
      'Or drag and drop a file here (desktop)',
      '或将文件拖放到此处（桌面端）',
      'Ou glissez-déposez un fichier ici (bureau)',
      'Oder Datei hierher ziehen und ablegen (Desktop)',
      '或拖放集信於此（電腦）');
  String get passwordLabel =>
      tr('Password', '密码', 'Mot de passe', 'Passwort', '密口');
  String get confirmPasswordLabel => tr('Confirm Password', '确认密码',
      'Confirmer le mot de passe', 'Passwort bestätigen', '確認密口');
  String get passwordHint => tr(
      'Enter password (min 8 chars)',
      '输入密码（至少8个字符）',
      'Saisissez le mot de passe (8 caractères min.)',
      'Passwort eingeben (mind. 8 Zeichen)',
      '入密口（最少8字符）');
  String get browse => tr('Browse', '浏览', 'Parcourir', 'Durchsuchen', '閱');
  String get encryptBtn =>
      tr('Encrypt', '加密', 'Chiffrer', 'Verschlüsseln', '碼化');
  String get cancel => tr('Cancel', '取消', 'Annuler', 'Abbrechen', '毁');

  // ---- Advanced security options (v1.1.0) ----
  String get advancedOptions => tr(
      'Advanced Security Options',
      '高级安全选项',
      'Options de sécurité avancées',
      'Erweiterte Sicherheitsoptionen',
      '高級保密選項');
  String get advancedOptionsHint => tr(
      'Optional. Decoy partition and duress wipe.',
      '可选。伪装分区与胁迫销毁。',
      'Optionnel. Partition leurre et destruction sous contrainte.',
      'Optional. Täuschungspartition und Zwangs-Löschung.',
      '隨選。偽裝分區與脅迫除。');

  String get decoySection => tr('Decoy Partition', '伪装分区', 'Partition leurre',
      'Täuschungspartition', '偽裝分區');
  String get decoyPwLabel => tr('Decoy Password', '伪装密码', 'Mot de passe leurre',
      'Täuschungspasswort', '偽密口');
  String get decoyPwHint => tr(
      'Entering this password during decryption reveals the decoy file instead of the real one.',
      '解密时输入此密码将解出伪装文件，而非真实文件。',
      'Saisir ce mot de passe lors du déchiffrement révèle le fichier leurre au lieu du vrai.',
      'Die Eingabe dieses Passworts beim Entschlüsseln zeigt die Täuschungsdatei statt der echten Datei.',
      '解碼時入密口尼㑹出偽集信，非真集信。');
  String get decoyFileLabel =>
      tr('Decoy File', '伪装文件', 'Fichier leurre', 'Täuschungsdatei', '偽集信');
  String get decoyFileHint => tr(
      'Pick a plausible file to show (e.g. an innocent document)',
      '选择一个无所谓的文件作为伪装内容（例如普通文档）',
      'Choisissez un fichier plausible à afficher (ex. un document anodin)',
      'Wählen Sie eine plausible Datei zum Anzeigen (z. B. ein harmloses Dokument)',
      '選一望似真之集信朱現（例：無害材料）');

  String get duressSection => tr('Duress Password', '胁迫密码',
      'Mot de passe de contrainte', 'Zwangs-Passwort', '脅迫密口');
  String get duressPwHint => tr(
      'WARNING: entering this password during decryption PERMANENTLY DESTROYS the encrypted file. Irreversible!',
      '警告：解密时输入此密码将永久销毁整个加密文件，不可恢复！',
      'ATTENTION : saisir ce mot de passe lors du déchiffrement DÉTRUIT DÉFINITIVEMENT le fichier chiffré. Irréversible !',
      'WARNUNG: Die Eingabe dieses Passworts beim Entschlüsseln ZERSTÖRT die verschlüsselte Datei DAUERHAFT. Unumkehrbar!',
      '警報：解碼時入密口尼㑹永久毁㐌碼化之集信。空得返！');

  String get shredSection => tr(
      'Secure Shred', '安全擦除', 'Effacement sécurisé', 'Sicheres Löschen', '安除');
  String get shredOption => tr(
      'Shred original after encryption',
      '加密后安全擦除原文件',
      'Effacer l\'original après chiffrement',
      'Original nach dem Verschlüsseln sicher löschen',
      '碼化後安除原集信');
  String get shredHint => tr(
      'Best-effort: overwrite the original with one pass of random data, then delete it. On SSDs, snapshots and copy-on-write filesystems the physical blocks cannot be guaranteed overwritten - encryption is the real protection. Runs only after the output is verified.',
      '尽力而为：用随机数据单遍覆写原文件后再删除。在 SSD、快照与写时复制文件系统上，无法保证覆写到原始物理块——真正的保护是加密本身。仅在加密产物校验通过后执行。',
      'Au mieux : écrasement de l\'original en une passe de données aléatoires, puis suppression. Sur les SSD, les instantanés et les systèmes de fichiers copy-on-write, les blocs physiques ne sont pas garantis — le chiffrement reste la vraie protection. Ne s\'exécute qu\'après vérification de la sortie.',
      'Bestmöglich: einmaliges Überschreiben mit Zufallsdaten, dann Löschen. Auf SSDs, Snapshots und Copy-on-Write-Dateisystemen sind die physischen Blöcke nicht garantiert überschrieben – der echte Schutz ist die Verschlüsselung. Läuft nur nach verifizierter Ausgabe.',
      '盡力：用隨機資料沛遍覆寫原集信後再除。於 SSD、快照吧系統集信 copy-on-write，空保覆寫至塊物理元——保護真仍固碼化自體。只於出頭㐌確認後行。');

  String get optionalHint => tr('Leave empty to disable', '留空则不启用',
      'Laisser vide pour désactiver', 'Leer lassen zum Deaktivieren', '留空朱停');

  // ---- v2.5.0 (M7): V3 recipient mode has no deniability features ----
  String get recipientDeniabilityNote => tr(
      'Recipient mode cannot be combined with a decoy partition or duress wipe: a recipient private key always unlocks the real content. If you need deniability, encrypt with a password only.',
      '公钥模式不能与伪装分区或胁迫销毁同时使用：收件人私钥总会解开真实内容。如需可否认性，请仅用密码加密。',
      'Le mode destinataire ne peut pas être combiné avec une partition leurre ou une destruction de contrainte : la clé privée du destinataire ouvre toujours le contenu réel. Pour la déniabilité, chiffrez uniquement par mot de passe.',
      'Der Empfängermodus kann nicht mit Täuschungspartition oder Zwangslöschung kombiniert werden: der private Empfängerschlüssel öffnet immer den echten Inhalt. Für Abstreitbarkeit nur mit Passwort verschlüsseln.',
      'Chế độ người nhận không thể kết hợp với phân vùng mồi hoặc xóa do ép buộc: khóa riêng người nhận luôn mở nội dung thật. Nếu cần chối bỏ, hãy chỉ mã hóa bằng mật khẩu.');

  // ---- v2.6.0 (V-03): explicit recipient fingerprint confirmation ----
  String get recipientConfirmTitle => tr(
      'Confirm recipient key',
      '确认收件人公钥',
      'Confirmer la clé du destinataire',
      'Empfängerschlüssel bestätigen',
      '確認𠊛認鎖');
  String recipientConfirmBody(String name, String fp) => tr(
      'You are about to encrypt to "$name" (fingerprint $fp).\n\nA .vctpub file carries no built-in authenticity. If it was replaced in transit, the attacker can read your file and the real recipient cannot. Compare this fingerprint with the recipient out-of-band before continuing.\n\nThe name is only a label: it is not signed and can be set to anything by whoever made the file. Trust the fingerprint, not the name.',
      '即将加密给「$name」（指纹 $fp）。\n\n.vctpub 文件本身没有防伪能力：若在传输中被替换，攻击者能解开你的文件、真正的收件人反而解不开。继续前请通过其他可信渠道核对该指纹。\n\n名称只是标签：它没有签名，任何制作该文件的人都能随意填写。请信任指纹，而不是名称。',
      'Vous allez chiffrer pour « $name » (empreinte $fp).\n\nUn fichier .vctpub n\'est pas authentifié. S\'il a été remplacé en transit, l\'attaquant peut lire votre fichier et le vrai destinataire non. Vérifiez cette empreinte par un autre canal avant de continuer.\n\nLe nom n\'est qu\'une étiquette : il n\'est pas signé et peut être choisi librement par quiconque a créé le fichier. Faites confiance à l\'empreinte, pas au nom.',
      'Sie verschlüsseln für „$name“ (Fingerabdruck $fp).\n\nEine .vctpub-Datei ist nicht authentifiziert. Wurde sie unterwegs ersetzt, kann der Angreifer Ihre Datei lesen und der echte Empfänger nicht. Prüfen Sie den Fingerabdruck über einen anderen Kanal.\n\nDer Name ist nur eine Beschriftung: Er ist nicht signiert und kann von jedem Ersteller der Datei frei gewählt werden. Vertrauen Sie dem Fingerabdruck, nicht dem Namen.',
      '將碼化朱「$name」（指紋 $fp）。\n\n.vctpub 集信空固防偽之能：若在傳中被換，賊能解沛集信，真𠊛認反解不開。繼續前請通過別信道核對該指紋。\n\n名只為標籤：無簽名，凡造此集信者皆得隨意書之。請信指紋，莫信名。');

  // ---- Keychain-wrapped keys (v3.0.0) ----
  String get keychainBiometricReason => tr(
      'Authenticate to unlock the private key',
      '请验证身份以解锁私钥',
      'Authentifiez-vous pour déverrouiller la clé privée',
      'Authentifizieren Sie sich, um den privaten Schlüssel zu entsperren',
      'Xác thực để mở khóa khóa riêng');
  String get keychainKeyMissing => tr(
      'This key is protected by the system keychain on another device or profile.',
      '此密钥由另一台设备或用户配置文件的系统钥匙串保护。',
      'Cette clé est protégée par le trousseau système d\'un autre appareil ou profil.',
      'Dieser Schlüssel wird vom System-Schlüsselbund eines anderen Geräts oder Profils geschützt.',
      'Khóa này được bảo vệ bởi chuỗi khóa hệ thống trên thiết bị hoặc hồ sơ khác.');
  String get keychainUnlockHint => tr(
      'Protected by the system keychain - unlock with biometrics or device credentials.',
      '受系统钥匙串保护——使用生物识别或设备凭据解锁。',
      'Protégée par le trousseau système — déverrouillez par biométrie ou identifiants de l\'appareil.',
      'Durch den System-Schlüsselbund geschützt – mit Biometrie oder Geräte-Anmeldedaten entsperren.',
      'Được bảo vệ bởi chuỗi khóa hệ thống — mở khóa bằng sinh trắc học hoặc thông tin đăng nhập thiết bị.');
  String get keychainAuthFailed => tr(
      'Biometric authentication failed or was cancelled.',
      '生物识别验证失败或已取消。',
      'L\'authentification biométrique a échoué ou a été annulée.',
      'Die biometrische Authentifizierung ist fehlgeschlagen oder wurde abgebrochen.',
      'Xác thực sinh trắc học thất bại hoặc đã bị hủy.');
  String get keychainUnavailable => tr(
      'Biometric or device authentication is not available on this device.',
      '此设备不支持生物识别或设备认证。',
      'L\'authentification biométrique ou par appareil n\'est pas disponible sur cet appareil.',
      'Biometrische oder Geräteauthentifizierung ist auf diesem Gerät nicht verfügbar.',
      'Xác thực sinh trắc học hoặc thiết bị không khả dụng trên thiết bị này.');
  String get keychainOption => tr(
      'Store in system keychain (biometric unlock)',
      '存入系统钥匙串（生物识别解锁）',
      'Stocker dans le trousseau système (déverrouillage biométrique)',
      'Im System-Schlüsselbund speichern (biometrische Entsperrung)',
      'Lưu trong chuỗi khóa hệ thống (mở khóa bằng sinh trắc học)');
  String get keychainOptionHint => tr(
      'Wraps the private key with a device key held in Keychain / Keystore / TPM instead of a password.',
      '用保存在 Keychain / Keystore / TPM 中的设备密钥包裹私钥，无需记忆密码。',
      'Protège la clé privée avec une clé d\'appareil conservée dans Keychain / Keystore / TPM au lieu d\'un mot de passe.',
      'Schützt den privaten Schlüssel mit einem Geräteschlüssel in Keychain / Keystore / TPM statt mit einem Passwort.',
      'Bọc khóa riêng bằng khóa thiết bị lưu trong Keychain / Keystore / TPM thay vì mật khẩu.');
  String get keychainLabel => tr('System keychain', '系统钥匙串',
      'Trousseau système', 'System-Schlüsselbund', 'Chuỗi khóa hệ thống');

  // ---- Recipient public key / hybrid mode (v1.6.0) ----
  String get recipientSection => tr(
      'Encrypt to a Public Key (ML-KEM-768)',
      '使用公钥加密（ML-KEM-768）',
      'Chiffrer vers une clé publique (ML-KEM-768)',
      'Mit öffentlichem Schlüssel verschlüsseln (ML-KEM-768)',
      '用鎖公開碼化（ML-KEM-768）');
  String get recipientHint => tr(
      'Post-quantum recipient encryption. With a recipient key the password becomes optional - leave it empty for key-only files.',
      '后量子收件人加密。选择公钥后密码变为可选——留空即生成仅限私钥解开的文件。',
      'Chiffrement post-quantique du destinataire. Avec une clé de destinataire, le mot de passe devient optionnel — laissez vide pour des fichiers à clé seule.',
      'Post-Quanten-Empfängerverschlüsselung. Mit einem Empfängerschlüssel wird das Passwort optional – leer lassen für Nur-Schlüssel-Dateien.',
      '後量子𠊛認碼化。固𠊛認鎖時密口變為隨選——留空朱成只固鎖之集信。');
  String get recipientPickBtn => tr('Choose .vctpub', '选择 .vctpub',
      'Choisir .vctpub', '.vctpub wählen', '選 .vctpub');
  String get recipientNone => tr('No recipient selected', '未选择收件人',
      'Aucun destinataire sélectionné', 'Kein Empfänger ausgewählt', '未選𠊛認');
  String get recipientClear => tr('Clear', '清除', 'Effacer', 'Leeren', '清除');
  String get recipientUseKey => tr(
      'Encrypt to this public key (password becomes optional)',
      '用此公钥加密（密码变为可选）',
      'Chiffrer avec cette clé publique (mot de passe optionnel)',
      'Mit diesem öffentlichen Schlüssel verschlüsseln (Passwort optional)',
      '用鎖公開尼碼化（密口變為隨選）');
  String get hybridPwOptional => tr(
      'Password is optional now: with a password the file opens with EITHER the password or the private key; without it, ONLY the private key works.',
      '密码现在是可选的：填写密码时，密码或私钥都能解开文件；留空则只有私钥能解开。',
      'Le mot de passe est désormais optionnel : avec un mot de passe, le fichier s\'ouvre AVEC le mot de passe OU la clé privée ; sans lui, seule la clé privée fonctionne.',
      'Das Passwort ist jetzt optional: mit Passwort öffnet die Datei mit EITHER Passwort ODER privatem Schlüssel; ohne Passwort funktioniert NUR der private Schlüssel.',
      '密口現羅隨選：固密口時，集信得開以密口或鎖私；空固時，只鎖私得。');
  String get hybridAdvancedDisabled => tr(
      'The decoy partition and duress password are unavailable when encrypting to a public key.',
      '使用公钥加密时，伪装分区与胁迫密码不可用。',
      'La partition leurre et le mot de passe de contrainte ne sont pas disponibles lors du chiffrement vers une clé publique.',
      'Täuschungspartition und Zwangs-Passwort sind beim Verschlüsseln mit einem öffentlichen Schlüssel nicht verfügbar.',
      '用鎖公開碼化時，偽裝分區與脅迫密口空得用。');
  String get errHybridAdvanced => tr(
      'Decoy / duress options cannot be combined with a recipient key. Clear them or remove the recipient.',
      '伪装/胁迫选项不能与收件人公钥同时使用，请清除其一。',
      'Les options leurre / contrainte ne peuvent pas être combinées avec une clé de destinataire. Effacez-les ou retirez le destinataire.',
      'Täuschungs-/Zwangsoptionen können nicht mit einem Empfängerschlüssel kombiniert werden. Leeren Sie sie oder entfernen Sie den Empfänger.',
      '偽 / 脅選項空得併用𠊛認鎖，請清除其一或除𠊛認。');
  String get errRecipientRequired => tr(
      'Select a valid .vctpub recipient key or turn the option off.',
      '请选择有效的 .vctpub 公钥，或关闭该选项。',
      'Sélectionnez une clé .vctpub valide ou désactivez cette option.',
      'Wählen Sie einen gültigen .vctpub-Empfängerschlüssel oder deaktivieren Sie die Option.',
      '請選合例之 .vctpub 鎖公開，或停選項尼。');
  String get resultKemUsed => tr('ML-KEM recipient', 'ML-KEM 收件人',
      'Destinataire ML-KEM', 'ML-KEM-Empfänger', 'ML-KEM 𠊛認');

  // ---- Decrypt with private key (v1.6.0) ----
  String get keyUnlockSection => tr(
      'Unlock with Private Key',
      '使用私钥解锁',
      'Déverrouiller avec la clé privée',
      'Mit privatem Schlüssel entsperren',
      '用鎖私開鎖');
  String get keyFileLabel => tr(
      'Private key file (.vctkey)',
      '私钥文件（.vctkey）',
      'Fichier de clé privée (.vctkey)',
      'Datei des privaten Schlüssels (.vctkey)',
      '鎖私集信（.vctkey）');
  String get keyFilePickHint => tr(
      'Pick the .vctkey file and enter its password',
      '选择 .vctkey 文件并输入其保护密码',
      'Choisissez le fichier .vctkey et saisissez son mot de passe',
      'Wählen Sie die .vctkey-Datei und geben Sie ihr Passwort ein',
      '選 .vctkey 集信並入主它密口');
  String get keyUnlockBtn => tr('Decrypt with Key', '用私钥解密',
      'Déchiffrer avec la clé', 'Mit Schlüssel entschlüsseln', '用鎖解碼');
  String keyReady(String name) => tr(
      'Private key loaded: $name',
      '私钥已加载：$name',
      'Clé privée chargée : $name',
      'Privater Schlüssel geladen: $name',
      '㐌載鎖私：$name');
  String get v3KeyChannelHint => tr(
      'This file carries an ML-KEM recipient channel - it can be opened with the recipient private key.',
      '此文件包含 ML-KEM 收件人通道，可用收件人私钥解开。',
      'Ce fichier comporte un canal destinataire ML-KEM — il peut être ouvert avec la clé privée du destinataire.',
      'Diese Datei hat einen ML-KEM-Empfängerkanal – sie kann mit dem privaten Empfängerschlüssel geöffnet werden.',
      '集信尼含 ML-KEM 𠊛認通道——得用𠊛認鎖私開。');
  String get v3PasswordOnlyHint => tr(
      'This file has no password channel - only the recipient private key can open it.',
      '此文件没有密码通道，只能用收件人私钥解开。',
      'Ce fichier n\'a pas de canal mot de passe — seule la clé privée du destinataire peut l\'ouvrir.',
      'Diese Datei hat keinen Passwortkanal – nur der private Empfängerschlüssel kann sie öffnen.',
      '集信尼空固密口通道——只𠊛認鎖私得開。');

  // ---- Decrypt screen ----
  String get decryptTitle => tr('Decrypt .VCT File', '解密 .VCT 文件',
      'Déchiffrer un fichier .VCT', '.VCT-Datei entschlüsseln', '解碼 .VCT 集信');
  String get decryptSubtitle => tr(
      'Restore your encrypted files',
      '恢复已加密的文件',
      'Restaurez vos fichiers chiffrés',
      'Stellen Sie Ihre verschlüsselten Dateien wieder her',
      '復原主伴㐌碼化之集信');
  String get selectVctFile => tr(
      'Tap to select a .VCT file',
      '点击选择 .VCT 文件',
      'Touchez pour sélectionner un fichier .VCT',
      'Zum Auswählen einer .VCT-Datei tippen',
      '按以選 .VCT 集信');

  // ---- Progress messages ----
  String get statusDeriving => tr(
      'Deriving keys (Argon2id)...',
      '派生密钥 (Argon2id)...',
      'Dérivation des clés (Argon2id)...',
      'Schlüssel werden abgeleitet (Argon2id)...',
      '當引出鎖（Argon2id）...');
  String get statusEncrypting => tr(
      'Encrypting (chunked AES-256-GCM)...',
      '加密中 (分块 AES-256-GCM)...',
      'Chiffrement (AES-256-GCM par blocs)...',
      'Verschlüsseln (blockweises AES-256-GCM)...',
      '當碼化（分塊 AES-256-GCM）...');
  String get statusEncryptingDecoy => tr(
      'Encrypting decoy partition...',
      '正在加密伪装分区...',
      'Chiffrement de la partition leurre...',
      'Täuschungspartition wird verschlüsselt...',
      '當碼化偽裝分區...');
  String get statusShredding => tr(
      'Securely shredding original file...',
      '正在安全擦除原文件...',
      'Effacement sécurisé du fichier original...',
      'Originaldatei wird sicher gelöscht...',
      '當安除原集信...');
  String get statusVerifying => tr(
      'Verifying password...',
      '验证密码...',
      'Vérification du mot de passe...',
      'Passwort wird verifiziert...',
      '當確認密口...');
  String get statusVerified => tr('Password verified.', '密码验证通过。',
      'Mot de passe vérifié.', 'Passwort verifiziert.', '密口㐌確認。');
  String get statusDecrypting => tr(
      'Decrypting (chunked AES-256-GCM)...',
      '解密中 (分块 AES-256-GCM)...',
      'Déchiffrement (AES-256-GCM par blocs)...',
      'Entschlüsseln (blockweises AES-256-GCM)...',
      '當解碼（分塊 AES-256-GCM）...');
  String get statusProcessing => tr(
      'Processing... Please wait.',
      '处理中... 请稍候。',
      'Traitement... Veuillez patienter.',
      'Verarbeitung... Bitte warten.',
      '當處理... 請待。');
  String get statusReady => tr('Ready.', '就绪。', 'Prêt.', 'Bereit.', '就緒。');

  // ---- Success ----
  String get encSuccess => tr('Encryption complete!', '加密完成！',
      'Chiffrement terminé !', 'Verschlüsselung abgeschlossen!', '碼化完！');
  String get decSuccess => tr('Decryption complete!', '解密完成！',
      'Déchiffrement terminé !', 'Entschlüsselung abgeschlossen!', '解碼完！');
  String get outputFile => tr('Output', '输出', 'Sortie', 'Ausgabe', '出頭');
  String get originalFile =>
      tr('Original file', '原始文件', 'Fichier original', 'Originaldatei', '原集信');
  String get mobileOutputHint => tr(
      'Saved to the VCTCrypt folder - open the Files app to find it.',
      '已保存到 VCTCrypt 文件夹，请打开系统“文件”App 查看。',
      'Enregistré dans le dossier VCTCrypt — ouvrez l\'app Fichiers pour le trouver.',
      'Im VCTCrypt-Ordner gespeichert – öffnen Sie die Dateien-App, um sie zu finden.',
      '㐌留入 VCTCrypt 書目——開「集信」App 尋。');
  String get mobileEncHint => tr(
      'The .VCT file is saved to the VCTCrypt folder - open the Files app to find it.',
      '加密产物已保存到 VCTCrypt 文件夹，请打开系统“文件”App 查看。',
      'Le fichier .VCT est enregistré dans le dossier VCTCrypt — ouvrez l\'app Fichiers pour le trouver.',
      'Die .VCT-Datei ist im VCTCrypt-Ordner gespeichert – öffnen Sie die Dateien-App, um sie zu finden.',
      '.VCT 集信㐌留入 VCTCrypt 書目——開「集信」App 尋。');
  String get fileSize => tr('Size', '大小', 'Taille', 'Größe', '容量');
  String get bytes => tr('bytes', '字节', 'octets', 'Bytes', '字節');
  String get resultDecoyUsed => tr('Decoy partition enabled', '已启用伪装分区',
      'Partition leurre activée', 'Täuschungspartition aktiviert', '㐌開偽裝分區');
  String get resultDuressUsed => tr(
      'Duress wipe enabled',
      '已启用胁迫销毁',
      'Destruction sous contrainte activée',
      'Zwangs-Löschung aktiviert',
      '㐌開脅迫除');
  String get resultShredded => tr(
      'Original file securely shredded.',
      '原文件已安全擦除。',
      'Fichier original effacé de façon sécurisée.',
      'Originaldatei sicher gelöscht.',
      '原集信㐌得安除。');

  // ---- Errors ----
  String get errRead => tr(
      'Cannot read file.',
      '无法读取文件。',
      'Impossible de lire le fichier.',
      'Datei kann nicht gelesen werden.',
      '空得讀集信。');
  String get errEmpty => tr('File is empty.', '文件为空。', 'Le fichier est vide.',
      'Die Datei ist leer.', '集信空。');
  String get errKeyFail => tr(
      'Key derivation failed.',
      '密钥派生失败。',
      'Échec de la dérivation de clé.',
      'Schlüsselableitung fehlgeschlagen.',
      '引出鎖失敗。');
  String get errL1 => tr(
      'Layer 1 encryption failed.',
      '第1层加密失败。',
      'Échec du chiffrement de la couche 1.',
      'Schicht-1-Verschlüsselung fehlgeschlagen.',
      '第一層碼化失敗。');
  String get errL2 => tr(
      'Layer 2 encryption failed.',
      '第2层加密失败。',
      'Échec du chiffrement de la couche 2.',
      'Schicht-2-Verschlüsselung fehlgeschlagen.',
      '第二層碼化失敗。');
  String get errL3 => tr(
      'Layer 3 encryption failed.',
      '第3层加密失败。',
      'Échec du chiffrement de la couche 3.',
      'Schicht-3-Verschlüsselung fehlgeschlagen.',
      '第三層碼化失敗。');
  String get errNotVct => tr('Not a valid VCT file.', '不是有效的 VCT 文件。',
      'Fichier VCT non valide.', 'Keine gültige VCT-Datei.', '空沛合例 VCT 集信。');
  String get errSmall => tr(
      'File too small or corrupted.',
      '文件过小或已损坏。',
      'Fichier trop petit ou corrompu.',
      'Datei zu klein oder beschädigt.',
      '集信過小或已壞。');
  String get errCorrupt => tr('Data corrupted.', '数据损坏。', 'Données corrompues.',
      'Daten beschädigt.', '資料已壞。');
  String get errPayload => tr('Corrupted payload data.', '负载数据损坏。',
      'Données utiles corrompues.', 'Nutzlastdaten beschädigt.', '載資料已壞。');
  // v2.8.0 (AE-07): an I/O failure is an environment problem (disk full,
  // permission denied, target locked) - not a damaged container.
  String get errIo => tr(
      'Could not read or write the file. Check free space and permissions.',
      '无法读写文件，请检查存储空间与权限。',
      "Impossible de lire ou d'écrire le fichier. Vérifiez l'espace libre et les permissions.",
      'Die Datei konnte nicht gelesen oder geschrieben werden. Prüfen Sie Speicherplatz und Berechtigungen.',
      '');
  // v2.8.0 (AE-08): valid body + extra trailing bytes used to be "corrupt".
  String get errTrailingData => tr(
      'This file has extra bytes after the encrypted body, so it was not decrypted. Ask the sender to re-export it with a current version.',
      '该文件在加密正文之后还有多余字节，因此未予解密。请让发送方用当前版本重新导出。',
      "Ce fichier contient des octets supplémentaires après le corps chiffré ; il n'a donc pas été déchiffré. Demandez à l'expéditeur de le réexporter avec une version actuelle.",
      'Diese Datei enthält zusätzliche Bytes nach dem verschlüsselten Körper und wurde daher nicht entschlüsselt. Bitten Sie den Absender, sie mit einer aktuellen Version erneut zu exportieren.',
      '');
  // v2.8.0 (AE-02): the web picker refuses an oversized file; say why.
  String get errPickTooLarge => tr(
      'File is too large to load in the browser (64 MB for files to encrypt, 160 MB for .VCT containers).',
      '文件过大，浏览器无法载入（待加密文件上限 64 MB，.VCT 容器上限 160 MB）。',
      "Fichier trop volumineux pour le navigateur (64 Mo pour un fichier à chiffrer, 160 Mo pour un conteneur .VCT).",
      'Datei zu groß für den Browser (64 MB für zu verschlüsselnde Dateien, 160 MB für .VCT-Container).',
      '');
  // v3.0.2 (AF-02/AF-04) / v3.0.3 (AI-02): the in-memory store hit its cap.
  String get errMemoryFull => tr(
      'Browser memory is full. Download or clear some files, cancel the current selection and try again.',
      '浏览器内存已满，请先下载或清除部分文件，取消当前选择后再试。',
      'La mémoire du navigateur est pleine. Téléchargez ou effacez des fichiers, annulez la sélection actuelle puis réessayez.',
      'Der Browserspeicher ist voll. Laden Sie Dateien herunter oder entfernen Sie einige, heben Sie die aktuelle Auswahl auf und versuchen Sie es erneut.',
      '');
  // v3.0.3 (AI-04): a dropped file could not be read from the browser.
  String get errDropRead => tr(
      'Could not read the dropped file. Try picking it again.',
      '无法读取拖入的文件，请重新选择。',
      'Impossible de lire le fichier déposé. Essayez de le sélectionner à nouveau.',
      'Die abgelegte Datei konnte nicht gelesen werden. Bitte erneut auswählen.',
      '');
  // v3.0.3 (AI-09): honest limits shown right inside the duress section.
  String get duressLimitsNote => tr(
      'Quick wipe: overwrites only the first 4 KB, then deletes the file. If the Argon2id parameters in the header are rewritten within the accepted range (8-64 MiB, 1-3 passes), the duress trap will not fire and the file becomes unreadable. Appending/truncating bytes or changing flags/version still destroys it.',
      '快速擦除：只覆写前 4 KB 再删除文件。若文件头中的 Argon2id 参数在允许范围内（8–64 MiB、1–3 轮）被改写，胁迫陷阱不会触发且文件无法打开；追加/截断字节或修改 flags/版本仍会触发销毁。',
      'Effacement rapide : seuls les 4 premiers Ko sont écrasés, puis le fichier est supprimé. Si les paramètres Argon2id de l\'en-tête sont réécrits dans la plage acceptée (8-64 Mio, 1-3 passes), le piège ne se déclenche pas et le fichier devient illisible. Ajouter/tronquer des octets ou modifier les drapeaux/la version détruit toujours le fichier.',
      'Schnelles Löschen: Nur die ersten 4 KB werden überschrieben, dann wird die Datei gelöscht. Werden die Argon2id-Parameter im Header innerhalb des zulässigen Bereichs (8-64 MiB, 1-3 Durchläufe) umgeschrieben, löst die Falle nicht aus und die Datei ist nicht mehr lesbar. Anhängen/Kürzen von Bytes oder Ändern von Flags/Version zerstört sie weiterhin.',
      '');
  // v3.0.3 (AI-01): one-time advisory on the recipient-key decrypt path.
  String get keyDuressWarnTitle => tr(
      'Duress password is not checked with recipient keys',
      '收件人公钥不检查胁迫密码',
      'Le mot de passe de contrainte n\'est pas vérifié avec les clés de destinataire',
      'Zwangs-Passwort wird bei Empfängerschlüsseln nicht geprüft',
      '');
  String get keyDuressWarnBody => tr(
      'This file was encrypted to recipient keys, so the key path does not evaluate the duress password. New files cannot combine recipient keys with duress, but an older container created with both may still open with a key without being destroyed. If you need duress protection, re-encrypt the file with a password only.',
      '该文件使用了收件人公钥，因此用私钥解密时不会检查胁迫密码。新文件已禁止“收件人公钥 + 胁迫密码”组合，但旧版本用两者同时创建的文件仍可能被私钥直接打开而不会销毁。若需要胁迫保护，请只用密码重新加密。',
      'Ce fichier a été chiffré avec des clés de destinataire ; le chemin par clé n\'évalue donc pas le mot de passe de contrainte. Les nouveaux fichiers interdisent cette combinaison, mais un ancien conteneur créé avec les deux peut encore s\'ouvrir avec une clé sans être détruit. Si vous avez besoin de la contrainte, rechiffrez le fichier avec un mot de passe uniquement.',
      'Diese Datei wurde mit Empfängerschlüsseln verschlüsselt; der Schlüsselpfad prüft daher kein Zwangs-Passwort. Neue Dateien können beides nicht kombinieren, ein älterer Container mit beidem lässt sich jedoch weiterhin mit einem Schlüssel öffnen, ohne zerstört zu werden. Wenn Sie Zwangsschutz benötigen, verschlüsseln Sie die Datei nur mit einem Passwort.',
      '');
  // v3.0.2 (AF-03): some files from a multi-select pick were refused.
  String errPickSomeSkipped(int n) => tr(
      '$n file(s) were skipped because they are too large or browser memory is full.',
      '有 $n 个文件因过大或浏览器内存不足被跳过。',
      '$n fichier(s) ignoré(s) car trop volumineux ou mémoire du navigateur pleine.',
      '$n Datei(en) wurden übersprungen, weil sie zu groß sind oder der Browserspeicher voll ist.',
      '');
  // v3.0.2 (补充-4): old kpar 0x03 private-key containers do not
  // authenticate the embedded display name.
  String get legacyKeyWarnTitle => tr('Legacy key file warning', '旧版密钥文件提示',
      'Avertissement : ancienne clé', 'Warnung: alter Schlüssel', '');
  String get legacyKeyWarnBody => tr(
      'This key file uses the old container layout (kpar 0x03), where the embedded display name is not authenticated. The key material is intact, but the name could have been altered. Generate a new key pair if the name matters.',
      '该密钥文件使用旧版容器格式（kpar 0x03），其中内嵌的显示名称未经过认证。密钥本体完好，但名称可能被改动过。若名称重要，请重新生成一对密钥。',
      'Ce fichier de clé utilise l\'ancienne disposition (kpar 0x03), où le nom affiché intégré n\'est pas authentifié. La clé elle-même est intacte, mais le nom a pu être modifié. Générez une nouvelle paire de clés si le nom compte.',
      'Diese Schlüsseldatei nutzt das alte Layout (kpar 0x03), bei dem der eingebettete Anzeigename nicht authentifiziert ist. Das Schlüsselmaterial ist intakt, der Name könnte jedoch verändert worden sein. Erzeugen Sie ein neues Schlüsselpaar, wenn der Name wichtig ist.',
      '');
  // v2.5.0 (M2): the whole file is held in memory (peak ~6x), so there is a
  // hard ceiling instead of a silent OOM kill.
  String get errFileTooLarge => tr(
      'File is too large (limit 64 MB). Split or compress it before encrypting.',
      '文件超过 64 MB 上限，请分卷或压缩后再加密。',
      'Fichier trop volumineux (limite 64 Mo). Divisez-le ou compressez-le avant de chiffrer.',
      'Datei zu groß (Grenze 64 MB). Teilen oder komprimieren Sie sie vor dem Verschlüsseln.',
      '集信過大（限 64 MB）。請分卷或壓縮後再碼化。');
  String get errWrite => tr(
      'Cannot write output file.',
      '无法写入输出文件。',
      'Impossible d\'écrire le fichier de sortie.',
      'Ausgabedatei kann nicht geschrieben werden.',
      '空得寫出頭集信。');
  String get errNotFound => tr('File not found.', '文件未找到。',
      'Fichier introuvable.', 'Datei nicht gefunden.', '空尋得集信。');
  String get errDir => tr(
      'Directories are not supported.',
      '不支持目录。',
      'Les dossiers ne sont pas pris en charge.',
      'Verzeichnisse werden nicht unterstützt.',
      '空扶助書目。');
  String get errTooManyRecipients => tr(
      'Too many recipients (maximum 32).',
      '收件人过多（最多 32 个）。',
      'Trop de destinataires (maximum 32).',
      'Zu viele Empfänger (maximal 32).',
      'Quá nhiều người nhận (tối đa 32).');
  String get errPwShort => tr(
      'Password too short (min 8 characters).',
      '密码太短（至少8个字符）。',
      'Mot de passe trop court (8 caractères min.).',
      'Passwort zu kurz (mind. 8 Zeichen).',
      '密口過短（最少8字符）。');
  String get errPwMismatch => tr(
      'Passwords do not match.',
      '两次密码不一致。',
      'Les mots de passe ne correspondent pas.',
      'Die Passwörter stimmen nicht überein.',
      '兩密口空合。');
  String get errWrongPw => tr(
      'Wrong password or file corrupted. If this file was encrypted to a recipient key, open it on the Keys page with the matching private key.',
      '密码错误或文件已损坏。若该文件是加密给收件人密钥的，请在“密钥”页用对应私钥打开。',
      'Mot de passe incorrect ou fichier corrompu. Si ce fichier a été chiffré pour une clé de destinataire, ouvrez-le dans la page Clés avec la clé privée correspondante.',
      'Falsches Passwort oder Datei beschädigt. Wurde die Datei für einen Empfängerschlüssel verschlüsselt, öffnen Sie sie auf der Schlüssel-Seite mit dem passenden privaten Schlüssel.',
      '密口差或集信已壞。');
  String get errDecoyPwIdentical => tr(
      'Decoy password must differ from the main password.',
      '伪装密码不能与主密码相同。',
      'Le mot de passe leurre doit différer du mot de passe principal.',
      'Das Täuschungspasswort muss sich vom Hauptpasswort unterscheiden.',
      '偽密口沛異主密口。');
  String get errDuressPwIdentical => tr(
      'Duress password must differ from the main and decoy passwords.',
      '胁迫密码不能与主密码或伪装密码相同。',
      'Le mot de passe de contrainte doit différer des mots de passe principal et leurre.',
      'Das Zwangs-Passwort muss sich vom Haupt- und Täuschungspasswort unterscheiden.',
      '脅迫密口沛異主密口與偽密口。');
  String get errDecoyFileMissing => tr(
      'Please select a decoy file.',
      '请选择伪装文件。',
      'Veuillez sélectionner un fichier leurre.',
      'Bitte wählen Sie eine Täuschungsdatei.',
      '請選偽集信。');
  String get errDecoyPwRequired => tr(
      'A decoy file was selected - set a decoy password too.',
      '已选择伪装文件，请同时设置伪装密码。',
      'Un fichier leurre a été sélectionné — définissez aussi un mot de passe leurre.',
      'Eine Täuschungsdatei wurde gewählt – legen Sie auch ein Täuschungspasswort fest.',
      '㐌選偽集信——請並設偽密口。');
  String get errDecoyFileEmpty => tr('Decoy file is empty.', '伪装文件为空。',
      'Le fichier leurre est vide.', 'Die Täuschungsdatei ist leer.', '偽集信空。');
  String get errShredVerify => tr(
      'Output verification failed - original file was NOT shredded.',
      '加密产物校验失败，原文件未被擦除。',
      'Échec de la vérification de la sortie — le fichier original n\'a PAS été effacé.',
      'Ausgabeprüfung fehlgeschlagen – die Originaldatei wurde NICHT gelöscht.',
      '出頭確認失敗——原集信未被除。');
  String get errOutputSame => tr(
      'The output path is the same as the input file. Choose a different name.',
      '输出路径与输入文件相同，请换一个文件名。',
      'Le chemin de sortie est identique au fichier d\'entrée. Choisissez un autre nom.',
      'Der Ausgabepfad ist derselbe wie die Eingabedatei. Wählen Sie einen anderen Namen.',
      '出路徑吧入集信同，請擇別名。');
  String get errVerifyIo => tr(
      'Could not read back the output file to verify it. The original file was NOT shredded - check your disk and try again.',
      '无法读回输出文件进行校验，原文件未被擦除——请检查磁盘后重试。',
      'Impossible de relire le fichier de sortie pour le vérifier. Le fichier original n\'a PAS été effacé — vérifiez votre disque et réessayez.',
      'Ausgabedatei konnte zur Prüfung nicht zurückgelesen werden. Die Originaldatei wurde NICHT gelöscht – Festplatte prüfen und erneut versuchen.',
      '空得反讀出集信以核之。原集信未被除——檢磁盤再試。');

  // ---- Key / hybrid errors (v1.6.0) ----
  String get errBadKeyFile => tr(
      'Not a valid VCTCrypt key file.',
      '不是有效的 VCTCrypt 密钥文件。',
      'Fichier de clé VCTCrypt non valide.',
      'Keine gültige VCTCrypt-Schlüsseldatei.',
      '空沛合例 VCTCrypt 鎖集信。');
  String get errWrongKeyPassword => tr(
      'Wrong private-key password.',
      '私钥保护密码错误。',
      'Mot de passe de clé privée incorrect.',
      'Falsches Passwort des privaten Schlüssels.',
      '鎖私密口差。');
  String get errUnsupportedKeyParams => tr(
      'Unsupported key parameters.',
      '不支持的密钥参数。',
      'Paramètres de clé non pris en charge.',
      'Nicht unterstützte Schlüsselparameter.',
      '鎖參數不受扶助。');
  String get errWrongKey => tr(
      'This private key does not match the file.',
      '此私钥与文件不匹配。',
      'Cette clé privée ne correspond pas au fichier.',
      'Dieser private Schlüssel passt nicht zur Datei.',
      '鎖私尼與集信空合。');
  String get errKeyNotApplicable => tr(
      'A private key cannot open this file - use the password instead.',
      '私钥无法解开此文件，请使用密码。',
      'Une clé privée ne peut pas ouvrir ce fichier — utilisez le mot de passe.',
      'Ein privater Schlüssel kann diese Datei nicht öffnen – verwenden Sie das Passwort.',
      '鎖私空得開集信尼——請用密口。');
  String get errNoChannel => tr(
      'Nothing can open this file: no password and no recipient key.',
      '此文件无法解开：既没有密码也没有收件人密钥。',
      'Rien ne peut ouvrir ce fichier : ni mot de passe ni clé de destinataire.',
      'Nichts kann diese Datei öffnen: weder Passwort noch Empfängerschlüssel.',
      '空物得開集信尼：空密口吧空𠊛認鎖。');

  // ---- Settings ----
  String get settingsTitle =>
      tr('Settings', '设置', 'Réglages', 'Einstellungen', '設置');
  String get languageSection => tr('Language', '语言', 'Langue', 'Sprache', '言語');
  String get themeSection => tr('Theme', '主题', 'Thème', 'Design', '主題');
  String get themeLight => tr('Light', '浅色', 'Clair', 'Hell', '明');
  String get themeDark => tr('Dark', '深色', 'Sombre', 'Dunkel', '暗');
  String get themeSystem => tr('System', '跟随系统', 'Système', 'System', '隨系統');
  String get securitySection =>
      tr('Security', '安全', 'Sécurité', 'Sicherheit', '保密');
  String get autoLockLabel => tr('Auto-lock', '自动锁定',
      'Verrouillage automatique', 'Automatische Sperre', '自鎖');
  String get autoLockHint => tr(
      'Clears entered passwords after a period of inactivity.',
      '空闲一段时间后自动清空已输入的密码。',
      'Efface les mots de passe saisis après une période d\'inactivité.',
      'Leert eingegebene Passwörter nach einer Zeit der Inaktivität.',
      '空活動一段時間後自清已入之密口。');
  String get autoLockOff => tr('Off', '关闭', 'Désactivé', 'Aus', '停');
  String autoLockMinutes(int n) =>
      tr('$n min', '$n 分钟', '$n min', '$n Min.', '$n 分');
  // ---- Other section entries (v2.0.0) ----
  String get otherSection => tr('Other', '其它', 'Autres', 'Sonstiges', '別');
  String get aboutEntry => tr('About', '关于', 'À propos', 'Über', '介紹');
  String get donateEntry => tr('Donate', '捐赠', 'Faire un don', 'Spenden', '擁護');
  String get policyEntry => tr('Policies & Terms', '政策与条款',
      'Politique & Conditions', 'Richtlinien & Bedingungen', '政策與條款');
  String get changelogEntry => tr(
      'Changelog', '更新日志', 'Journal des versions', 'Änderungsprotokoll', '更新誌');

  // ---- In-app update check (v2.7.6) ----
  String get updateEntry => tr('Check for updates', '检查更新',
      'Vérifier les mises à jour', 'Nach Updates suchen', 'Kiểm tra cập nhật');
  String get updateChecking => tr(
      'Checking for updates…',
      '正在检查更新…',
      'Vérification des mises à jour…',
      'Suche nach Updates…',
      'Đang kiểm tra cập nhật…');
  String get updateUpToDate => tr(
      'You are on the latest version.',
      '你已是最新版本。',
      'Vous êtes à jour.',
      'Sie sind auf dem neuesten Stand.',
      'Bạn đang dùng phiên bản mới nhất.');
  String get updateAvailableTitle => tr('Update available', '有可用更新',
      'Mise à jour disponible', 'Update verfügbar', 'Có bản cập nhật');
  String updateAvailableBody(String latest, String current) => tr(
      'VCTCrypt $latest is available. You have $current.',
      'VCTCrypt $latest 已发布，当前版本为 $current。',
      'VCTCrypt $latest est disponible. Vous avez $current.',
      'VCTCrypt $latest ist verfügbar. Sie haben $current.',
      'VCTCrypt $latest đã có. Bạn đang dùng $current.');
  String get updateDownload =>
      tr('Download', '下载', 'Télécharger', 'Herunterladen', 'Tải xuống');
  String get updateLater => tr('Later', '稍后', 'Plus tard', 'Später', 'Để sau');
  String get updateFailed => tr(
      'Could not check for updates. Check your connection and try again.',
      '无法检查更新，请检查网络后重试。',
      'Impossible de vérifier les mises à jour. Vérifiez votre connexion.',
      'Updates konnten nicht geprüft werden. Prüfen Sie die Verbindung.',
      'Không kiểm tra được cập nhật. Hãy kiểm tra kết nối và thử lại.');
  String get updatePrivacy => tr(
      'Only runs when you tap it. Contacts api.github.com once; nothing is downloaded or installed automatically.',
      '仅在你点击时运行，只访问一次 api.github.com；不会自动下载或安装任何内容。',
      'Ne s\'exécute que sur votre demande. Contacte api.github.com une fois ; rien n\'est téléchargé ni installé automatiquement.',
      'Läuft nur auf Ihren Klick. Kontaktiert api.github.com einmal; nichts wird automatisch geladen oder installiert.',
      'Chỉ chạy khi bạn bấm. Liên hệ api.github.com một lần; không tự tải hay cài đặt gì.');
  String get updateFailNetwork => tr(
      'Could not reach the update server. Check your connection and try again.',
      '无法连接更新服务器，请检查网络后重试。',
      'Impossible de joindre le serveur de mise à jour. Vérifiez votre connexion.',
      'Updateserver nicht erreichbar. Verbindung prüfen und erneut versuchen.',
      'Không kết nối được máy chủ cập nhật. Kiểm tra kết nối rồi thử lại.');
  String get updateFailHttp => tr(
      'The update server returned an error. Try again later.',
      '更新服务器返回错误，请稍后再试。',
      'Le serveur de mise à jour a renvoyé une erreur. Réessayez plus tard.',
      'Der Updateserver hat einen Fehler gemeldet. Später erneut versuchen.',
      'Máy chủ cập nhật báo lỗi. Thử lại sau.');
  String get updateFailParse => tr(
      'Could not read the update information. Try again later.',
      '无法读取更新信息，请稍后再试。',
      'Impossible de lire les informations de mise à jour. Réessayez plus tard.',
      'Update-Informationen konnten nicht gelesen werden. Später erneut versuchen.',
      'Không đọc được thông tin cập nhật. Thử lại sau.');
  String get updateSha256Label => tr(
      'SHA-256 checksum (integrity check, not a publisher signature)',
      'SHA-256 校验值（完整性校验，非发布者签名）',
      'Somme SHA-256 (contrôle d\'intégrité, pas une signature d\'éditeur)',
      'SHA-256-Prüfsumme (Integritätsprüfung, keine Herausgebersignatur)',
      'Mã SHA-256 (kiểm tra toàn vẹn, không phải chữ ký nhà phát hành)');
  String get updateMirror => tr('Mirror download', '镜像下载',
      'Téléchargement miroir', 'Spiegel-Download', 'Tải qua gương');
  String get updateMirrorHint => tr(
      'If GitHub is slow or blocked, the mirror (gh.dpik.top) downloads the same file; it is a third-party proxy. Always verify it against the SHA-256 above.',
      '若 GitHub 访问缓慢或被屏蔽，可用镜像站 gh.dpik.top 下载同一文件（该站为第三方代理）。请务必用上方 SHA-256 校验所下载文件。',
      'Si GitHub est lent ou bloqué, le miroir (gh.dpik.top) télécharge le même fichier ; c\'est un proxy tiers. Vérifiez toujours le fichier avec le SHA-256 ci-dessus.',
      'Wenn GitHub langsam oder blockiert ist, lädt der Spiegel (gh.dpik.top) dieselbe Datei; es ist ein Proxy eines Drittanbieters. Prüfen Sie sie stets anhand der oben angezeigten SHA-256.',
      'Nếu GitHub chậm hoặc bị chặn, gương (gh.dpik.top) tải cùng tệp; đây là proxy của bên thứ ba. Luôn kiểm tra tệp bằng SHA-256 ở trên.');

  // ---- About screen (v2.0.0) ----
  String get aboutTitle => tr('About', '关于', 'À propos', 'Über', '介紹');
  String get aboutWebsite => tr('Website', '官网', 'Site web', 'Website', '網頁');
  String get aboutLicense => tr('License', '协议', 'Licence', 'Lizenz', '許可');
  String get aboutLicenseValue => tr(
      'AGPL-3.0 License - free, open source, no ads',
      'AGPL-3.0 开源协议——免费、开源、无广告',
      'Licence AGPL-3.0 — gratuit, open source, sans publicité',
      'AGPL-3.0-Lizenz – kostenlos, Open Source, werbefrei',
      'AGPL-3.0 開源許可——免費、開源、無廣告');
  String get aboutLocalNote => tr(
      'VCTCrypt has no background networking: no telemetry, no analytics, no ads. Encryption and decryption run 100% on your device. The only network request is the optional update check you tap yourself.',
      'VCTCrypt 没有后台网络活动：无遥测、无分析、无广告。所有加解密运算 100% 在你的设备上完成；唯一的网络请求是你主动点击的“检查更新”。',
      'VCTCrypt n\'a aucun trafic réseau en arrière-plan : aucune télémétrie, aucune analyse, aucune publicité. Le chiffrement et le déchiffrement s\'exécutent à 100 % sur votre appareil. La seule requête réseau est la vérification de mise à jour que vous déclenchez.',
      'VCTCrypt hat keinen Hintergrund-Netzwerkverkehr: keine Telemetrie, keine Analyse, keine Werbung. Ver- und Entschlüsselung laufen zu 100 % auf Ihrem Gerät. Die einzige Netzwerkanfrage ist die optionale Update-Prüfung, die Sie selbst auslösen.',
      'VCTCrypt 完全離線行：無遙測、無分析、無廣告。每碼化吧解碼 100% 於主伴設備。');
  String get copyBtn => tr('Copy', '复制', 'Copier', 'Kopieren', '抄');
  String get websiteCopied => tr('Website address copied', '官网地址已复制',
      'Adresse du site copiée', 'Website-Adresse kopiert', '㐌抄網頁址');

  // ---- Donate screen (v2.0.0) ----
  String get donateTitle => tr('Donate', '捐赠', 'Faire un don', 'Spenden', '擁護');
  String get donateIntro => tr(
      'VCTCrypt is free, open-source and ad-free. Donate to support development.',
      'VCTCrypt 免费开源无广告，捐赠以支持开发。',
      'VCTCrypt est gratuit, open source et sans publicité. Faites un don pour soutenir le développement.',
      'VCTCrypt ist kostenlos, Open Source und werbefrei. Spenden Sie, um die Entwicklung zu unterstützen.',
      'VCTCrypt 免費開源無廣告，擁護以支持開發。');
  String get donateQrLabel => tr('Alipay donation QR code', '支付宝捐赠收款码',
      'QR code de don Alipay', 'Alipay-Spenden-QR-Code', '支付寶擁護碼 QR');
  String get donateScanHint => tr('Scan with Alipay', '使用支付宝扫码',
      'Scannez avec Alipay', 'Mit Alipay scannen', '用支付寶掃');
  String get donateThanks => tr(
      'Every donation keeps the project going - thank you!',
      '每一份捐赠都是持续开发的动力——谢谢你！',
      'Chaque don fait avancer le projet — merci !',
      'Jede Spende hält das Projekt am Laufen – danke!',
      '每份擁護都助力案繼續——多謝！');
  String get donateShareQr => tr('Share / Save QR', '分享 / 存储收款码',
      'Partager / Enregistrer le QR', 'QR teilen / speichern', '分 / 留碼 QR');

  // ---- Policies & Terms screen (v2.0.0) ----
  String get policyTitle => tr('Policies & Terms', '政策与条款',
      'Politique & Conditions', 'Richtlinien & Bedingungen', '政策與條款');
  String get policyPrivacyTab => tr('Privacy Policy', '隐私政策',
      'Politique de confidentialité', 'Datenschutzrichtlinie', '隱私政策');
  String get policyTermsTab => tr('Terms of Use', '使用条款',
      'Conditions d\'utilisation', 'Nutzungsbedingungen', '使用條款');

  // ---- Changelog screen (v2.0.0) ----
  String get changelogTitle => tr(
      'Changelog', '更新日志', 'Journal des versions', 'Änderungsprotokoll', '更新誌');

  // ---- About facts (shared by the About card & screen) ----
  String get aboutAuthor => tr('Author', '作者', 'Auteur', 'Autor', '作者');
  String get aboutAlgo =>
      tr('Algorithm', '算法', 'Algorithme', 'Algorithmus', '算法');
  // ---- v3.0.1 web key storage + what's new ----
  String get webKeysSection => tr(
      'Browser key storage',
      '浏览器密钥存储',
      'Stockage des clés dans le navigateur',
      'Schlüsselspeicher im Browser',
      'Lưu trữ khóa trong trình duyệt');
  String get webKeysPersist => tr(
      'Remember keys in this browser',
      '在此浏览器中记住密钥',
      'Mémoriser les clés dans ce navigateur',
      'Schlüssel in diesem Browser merken',
      'Ghi nhớ khóa trong trình duyệt này');
  String get webKeysPersistHint => tr(
      'Off by default: keys stay in memory and are gone when the tab closes. When on, keys are saved in this browser\'s local storage.',
      '默认关闭：密钥只保留在内存中，关闭标签页即消失。开启后会保存到本浏览器的本地存储。',
      'Désactivé par défaut : les clés restent en mémoire et disparaissent à la fermeture de l\'onglet. Activé, elles sont enregistrées dans le stockage local de ce navigateur.',
      'Standardmäßig aus: Schlüssel bleiben im Speicher und sind beim Schließen des Tabs weg. Aktiviert werden sie im lokalen Speicher dieses Browsers abgelegt.',
      'Mặc định tắt: khóa chỉ nằm trong bộ nhớ và mất khi đóng thẻ. Khi bật, khóa được lưu trong bộ nhớ cục bộ của trình duyệt này.');
  String get webKeysClear => tr(
      'Clear stored keys',
      '清除已存密钥',
      'Effacer les clés stockées',
      'Gespeicherte Schlüssel löschen',
      'Xóa khóa đã lưu');
  String get webKeysCleared => tr(
      'Keys stored in this browser were cleared.',
      '已清除存储在此浏览器中的密钥。',
      'Les clés stockées dans ce navigateur ont été effacées.',
      'Die in diesem Browser gespeicherten Schlüssel wurden gelöscht.',
      'Đã xóa các khóa được lưu trong trình duyệt này.');
  String get whatsNewTitle => tr('What\'s new in v3.0.4', 'v3.0.4 新功能',
      'Nouveautés de la v3.0.4', 'Neu in v3.0.4', 'Có gì mới trong v3.0.4');
  String get whatsNewBody => tr(
      '• True M3 Expressive navigation bar: 64dp surface-container dock with a 56x32 secondary-container active pill, 24dp icons and label below (horizontal items centred on medium windows) — no nested pill-in-pill dock\n• Settings selectors rebuilt as M3 standard button groups: language is a vertical selector with primary-filled stadium selection; theme is a horizontal selector of separate surface-container-high pills with icon above label, matching the M3 Expressive reference\n• Notes screen top selector now uses the same M3 Expressive horizontal button group instead of the stock segmented button\n• Fixed the large blank area above the duress password card (Outlined/Filled buttons no longer carry an infinite minimum width inside Rows/Wrap, so the decoy file picker renders correctly)\n• Pure UI update; no crypto, storage or format changes',
      '• 真正的 M3 Expressive 导航栏：64dp surface-container 底栏、56×32 secondary-container 选中胶囊、24dp 图标与下方文字（中等宽度窗口改为图标文字横向居中排列），不再是大胶囊套小胶囊\n• 设置页选择器重做为 M3 标准按钮组：语言为竖向选择器，选中项为主色填充的胶囊；主题为横向选择器，独立 surface-container-high 胶囊 + 图标在上文字在下，与 M3 Expressive 参考一致\n• 笔记页顶部选择器同步改用 M3 Expressive 横向按钮组，替代原生分段按钮\n• 修复胁迫密码卡片上方的大块空白（描边/填充按钮不再在 Row/Wrap 中强制无限最小宽度，伪装文件选择行正常显示）\n• 纯界面更新，不改动加密、存储或文件格式',
      '• Vraie barre de navigation M3 Expressive : dock de 64dp en surface-container, pastille active secondary-container de 56x32, icônes de 24dp et libellé en dessous (éléments horizontaux centrés sur les fenêtres moyennes) — plus de dock en pilule imbriquée\n• Sélecteurs des Réglages reconstruits en groupes de boutons standard M3 : la langue est un sélecteur vertical avec une sélection en pilule primaire ; le thème est un sélecteur horizontal de pastilles surface-container-high distinctes, icône au-dessus du libellé, fidèle au modèle M3 Expressive\n• Le sélecteur en haut des Notes utilise le même groupe de boutons horizontal M3 Expressive au lieu du bouton segmenté par défaut\n• Correction du grand vide au-dessus de la carte du mot de passe de contrainte (les boutons Outlined/Filled n\'imposent plus une largeur minimale infinie dans Row/Wrap ; le sélecteur de fichier leurre s\'affiche correctement)\n• Mise à jour purement visuelle ; aucun changement de chiffrement, de stockage ou de format',
      '• Echte M3-Expressive-Navigationsleiste: 64dp-Surface-Container-Dock mit 56x32-Aktivpill in Secondary-Container, 24dp-Icons und Label darunter (horizontale Elemente auf mittleren Fenstern zentriert) — kein verschachteltes Pill-im-Pill-Dock mehr\n• Einstellungs-Selektoren als M3-Standard-Buttongruppen neu gebaut: Sprache ist ein vertikaler Selektor mit primär gefüllter Stadium-Auswahl; Theme ist ein horizontaler Selektor aus einzelnen Surface-Container-High-Pills mit Icon über dem Label wie in der M3-Expressive-Referenz\n• Der obere Selektor des Notizen-Bildschirms nutzt jetzt dieselbe horizontale M3-Expressive-Buttongruppe statt des Standard-Segmented-Buttons\n• Große leere Fläche über der Zwangspasswort-Karte behoben (Outlined/Filled-Buttons erzwingen in Row/Wrap keine unendliche Mindestbreite mehr, die Köderdatei-Auswahl wird korrekt angezeigt)\n• Reines UI-Update; keine Änderungen an Krypto, Speicherung oder Dateiformat',
      '• Thanh điều hướng M3 Expressive đúng chuẩn: nền surface-container cao 64dp, chỉ báo active secondary-container 56x32, biểu tượng 24dp và nhãn bên dưới (ở cửa sổ trung bình xếp ngang và căn giữa) — không còn cảnh viên lớn lồng viên nhỏ\n• Bộ chọn trong Cài đặt làm lại theo button group chuẩn M3: ngôn ngữ là bộ chọn dọc với mục đang chọn tô primary dạng viên thuốc; chủ đề là bộ chọn ngang gồm các viên surface-container-high riêng biệt, biểu tượng trên nhãn dưới, giống mẫu M3 Expressive\n• Bộ chọn đầu trang Ghi chú nay dùng chung button group ngang M3 Expressive thay cho segmented button mặc định\n• Sửa khoảng trống lớn phía trên thẻ mật khẩu cưỡng bức (nút viền/tô không còn chiều rộng tối thiểu vô hạn trong Row/Wrap, hàng chọn tệp mồi hiển thị đúng)\n• Cập nhật thuần giao diện; không thay đổi mã hóa, lưu trữ hay định dạng tệp');
  String get aboutAlgoValue => tr(
      'VCT-Crypt v5\nChunked AES-256-GCM + Argon2id\nML-KEM-768 (FIPS 203)\n+ Streaming, multi-gigabyte files\n+ Multi-recipient & CLI',
      'VCT-Crypt v5\n分块 AES-256-GCM + Argon2id\nML-KEM-768（FIPS 203）\n+ 流式处理，支持超大文件\n+ 多收件人 & 命令行工具',
      'VCT-Crypt v5\nAES-256-GCM par blocs + Argon2id\nML-KEM-768 (FIPS 203)\n+ Flux continu, fichiers géants\n+ Multi-destinataires & CLI',
      'VCT-Crypt v5\nBlockweises AES-256-GCM + Argon2id\nML-KEM-768 (FIPS 203)\n+ Streaming, riesige Dateien\n+ Mehrere Empfänger & CLI',
      'VCT-Crypt v5\nAES-256-GCM theo khối + Argon2id\nML-KEM-768 (FIPS 203)\n+ Xử lý theo luồng, tệp khổng lồ\n+ Nhiều người nhận & CLI');

  // ---- Misc ----
  String get passwordStrengthWeak => tr('Weak', '弱', 'Faible', 'Schwach', '弱');
  String get passwordStrengthMedium =>
      tr('Medium', '中等', 'Moyen', 'Mittel', '中');
  String get passwordStrengthStrong => tr('Strong', '强', 'Fort', 'Stark', '強');
  String get noFileSelected => tr('No file selected', '未选择文件',
      'Aucun fichier sélectionné', 'Keine Datei ausgewählt', '未選集信');
  String get fileSelected =>
      tr('Selected', '已选择', 'Sélectionné', 'Ausgewählt', '㐌選');
  String get dialogOk => tr('OK', '好', 'OK', 'OK', '得');

  // ---- Password generator (v1.2.0) ----
  String get generatorTitle => tr('Password Generator', '密码生成器',
      'Générateur de mots de passe', 'Passwortgenerator', '密口生器');
  String get genLength => tr('Length', '长度', 'Longueur', 'Länge', '長度');
  String get genCopy => tr('Copy to clipboard', '复制到剪贴板',
      'Copier dans le presse-papiers', 'In Zwischenablage kopieren', '抄入板暫');
  String get genCopied => tr('Copied to clipboard', '已复制到剪贴板',
      'Copié dans le presse-papiers', 'In Zwischenablage kopiert', '㐌抄入板暫');
  String get genUse => tr('Use this password', '使用此密码',
      'Utiliser ce mot de passe', 'Dieses Passwort verwenden', '用密口尼');
  String get genRegenerate =>
      tr('Regenerate', '重新生成', 'Régénérer', 'Neu generieren', '造來');
  String genEntropy(int bits) => tr('~$bits bits of strength', '密码强度约 $bits 位',
      '~$bits bits de robustesse', '~$bits Bit Stärke', '強度約 $bits 位');
  String get genQualityExcellent =>
      tr('Excellent', '极强', 'Excellent', 'Ausgezeichnet', '絕妙');
  String get genExcludeAmbiguous =>
      tr('No 0O1lI', '排除 0O1lI', 'Sans 0O1lI', 'Ohne 0O1lI', '除 0O1lI');
  String get genNoClassError => tr(
      'Select at least one character type.',
      '请至少选择一种字符类型。',
      'Sélectionnez au moins un type de caractères.',
      'Wählen Sie mindestens einen Zeichentyp.',
      '請至少選一種字符類。');
  String get genApplied => tr('Password generated', '已生成密码',
      'Mot de passe généré', 'Passwort generiert', '㐌生密口');

  // ---- File inspector (v1.2.0) ----
  String get inspectTitle => tr('File Info', '文件信息',
      'Informations sur le fichier', 'Dateiinformationen', '集信信息');
  String get infoFileName =>
      tr('File name', '文件名', 'Nom du fichier', 'Dateiname', '集信名');
  String get infoFormat => tr('Format', '格式', 'Format', 'Format', '格式');
  String get infoFormatV1 => tr(
      'V1 (classic)', 'V1（经典格式）', 'V1 (classique)', 'V1 (klassisch)', 'V1（舊式）');
  String get infoFormatV2 => tr('V2 (advanced slots)', 'V2（支持高级分区）',
      'V2 (partitions avancées)', 'V2 (erweiterte Partitionen)', 'V2（高級分區）');
  String get infoFormatV3 => tr('V3 (ML-KEM hybrid)', 'V3（ML-KEM 混合格式）',
      'V3 (hybride ML-KEM)', 'V3 (ML-KEM-Hybrid)', 'V3（ML-KEM 混式）');
  String get infoFormatV4 => tr('V4 (authenticated header)', 'V4（认证头部）',
      'V4 (en-tête authentifié)', 'V4 (authentifizierter Header)', 'V4（認證場頭）');
  String get infoFormatV5 => tr('V5 (streaming chunks)', 'V5（流式分块）',
      'V5 (blocs en continu)', 'V5 (gestreamte Blöcke)', 'V5（隨流分塊）');
  String get infoAlgoV5 => tr('AES-256-GCM (chunked)', 'AES-256-GCM（分块流式）',
      'AES-256-GCM (par blocs)', 'AES-256-GCM (blockweise)', 'AES-256-GCM（分塊）');
  String get infoKdfV5 => tr(
      'Argon2id · 19 MiB · t=2',
      'Argon2id · 19 MiB · t=2',
      'Argon2id · 19 MiB · t=2',
      'Argon2id · 19 MiB · t=2',
      'Argon2id · 19 MiB · t=2');
  String get infoChannelPassword => tr('Password channel', '密码通道',
      'Canal mot de passe', 'Passwortkanal', '密口通道');
  String get infoChannelKem => tr('ML-KEM recipient channel', 'ML-KEM 收件人通道',
      'Canal destinataire ML-KEM', 'ML-KEM-Empfängerkanal', 'ML-KEM 𠊛認通道');
  String get infoYes => tr('yes', '有', 'oui', 'ja', '固');
  String get infoNo => tr('no', '无', 'non', 'nein', '空');
  String get infoFormatInvalid => tr('Not a VCT file', '不是 VCT 文件',
      'Pas un fichier VCT', 'Keine VCT-Datei', '空沛 VCT 集信');
  String get infoFileSize =>
      tr('File size', '文件大小', 'Taille du fichier', 'Dateigröße', '集信容量');
  String get infoPayload => tr('Encrypted payload', '加密数据', 'Données chiffrées',
      'Verschlüsselte Nutzdaten', '㐌碼化資料');
  String get infoHeader => tr('Header size (bytes)', '头部大小（字节）',
      'Taille de l\'en-tête (octets)', 'Headergröße (Bytes)', '頭部大小（字節）');
  String get infoAlgo => tr('Cipher', '加密算法', 'Chiffrement', 'Chiffre', '碼化算法');
  String get infoKdf => tr('Key derivation', '密钥派生', 'Dérivation de clé',
      'Schlüsselableitung', '引出鎖');
  String get infoKdfValue => 'PBKDF2-SHA256 · 600K';
  String get infoModified => tr('Last modified', '修改时间',
      'Dernière modification', 'Zuletzt geändert', '改時');
  String get infoDeniableNote => tr(
      'V5 files always contain real and decoy bodies of identical length (random filler when no decoy is configured), and older formats always contain all advanced slots. It is impossible to tell from this file whether a decoy or duress password is set - that is by design.',
      'V5 文件始终包含等长的真实与伪装数据区（未设置伪装时填充密码学安全随机数据），旧格式也始终包含全部高级分区。仅凭此文件无法判断是否设置了伪装或胁迫密码——这是有意为之的设计。',
      'Les fichiers V5 contiennent toujours des partitions réelle et leurre de même longueur (remplissage aléatoire cryptographique sans leurre), et les formats plus anciens contiennent toujours toutes les partitions avancées. Il est impossible de savoir depuis ce fichier si un mot de passe leurre ou de contrainte est défini — c\'est voulu.',
      'V5-Dateien enthalten immer echte und Täuschungspartition gleicher Länge (kryptografischer Zufallsfüller ohne Täuschung), und ältere Formate enthalten immer alle erweiterten Partitionen. Anhand dieser Datei ist nicht erkennbar, ob ein Täuschungs- oder Zwangs-Passwort gesetzt ist – das ist beabsichtigt.',
      'Tệp V5 luôn chứa phần thật và phần mồi dài bằng nhau (khi không có mồi thì lấp bằng dữ liệu ngẫu nhiên mật mã), các định dạng cũ luôn chứa đủ mọi vị trí nâng cao. Không thể biết từ tệp này liệu có đặt mật khẩu mồi hay mật khẩu ép buộc — đó là chủ ý.');

  // ---- Checksum / Hash (v2.3.0) ----
  String get hashTitle => tr('Checksum (SHA)', '哈希校验（SHA）',
      'Somme de contrôle (SHA)', 'Prüfsumme (SHA)', '碼檢查（SHA）');
  String get hashSubtitle => tr(
      'Compute SHA-256 / SHA-512 / SHA-3-256 of any file - streamed, so huge files work too - and compare it against an expected checksum.',
      '计算任意文件的 SHA-256 / SHA-512 / SHA-3-256 校验和（流式计算，大文件也没问题），并与预期值比对验证完整性。',
      'Calculez la somme de contrôle SHA-256 / SHA-512 / SHA-3-256 de n\'importe quel fichier — en flux, donc même les gros fichiers — et comparez-la à une valeur attendue.',
      'Berechnen Sie die SHA-256 / SHA-512 / SHA-3-256-Prüfsumme jeder Datei — gestreamt, funktioniert also auch bei großen Dateien — und vergleichen Sie sie mit einem erwarteten Wert.',
      '算碼檢查 SHA-256 / SHA-512 / SHA-3-256 之丕集信——處理隨流，勢集信大共得用——吧比較與碼檢查期望。');
  String get hashEntry =>
      tr('Checksum', '哈希校验', 'Somme de contrôle', 'Prüfsumme', '碼檢查');
  String get hashAlgo =>
      tr('Algorithm', '算法', 'Algorithme', 'Algorithmus', '術算');
  String get hashCompute => tr('Compute', '开始计算', 'Calculer', 'Berechnen', '算');
  String get hashComputing =>
      tr('Hashing…', '正在计算…', 'Hachage…', 'Hashing…', '當算…');
  String get hashResult =>
      tr('checksum', '校验和', 'somme de contrôle', 'Prüfsumme', '碼檢查');
  String get hashCopy => tr('Copy', '复制', 'Copier', 'Kopieren', '抄');
  String get hashExpectedLabel => tr('Expected checksum', '预期校验和',
      'Somme attendue', 'Erwartete Prüfsumme', '碼檢查期望');
  String get hashExpectedHint => tr(
      'Paste the checksum you were given, then tap Compare',
      '粘贴收到的校验和，点击比对',
      'Collez la somme reçue, puis touchez Comparer',
      'Fügen Sie die erhaltene Prüfsumme ein und tippen Sie auf Vergleichen',
      '粘碼檢查伴得供，吧按比較');
  String get hashCompare =>
      tr('Compare', '比对', 'Comparer', 'Vergleichen', '比較');
  String get hashMatch => tr('Checksum matches', '校验和一致',
      'Somme de contrôle conforme', 'Prüfsumme stimmt überein', '碼檢查相符');
  String get hashMatchBody => tr(
      'The file is intact - it matches the expected checksum.',
      '文件完整，与预期校验和一致。',
      'Le fichier est intact — conforme à la somme attendue.',
      'Die Datei ist intakt — sie entspricht der erwarteten Prüfsumme.',
      '集信完好——它與碼檢查期望相符。');
  String get hashMismatch => tr('Checksum differs', '校验和不一致',
      'Somme de contrôle différente', 'Prüfsumme weicht ab', '碼檢查不相同');
  String get hashMismatchBody => tr(
      'The file does NOT match the expected checksum. It may be corrupted or tampered with.',
      '文件与预期校验和不一致，可能已损坏或被篡改。',
      'Le fichier ne correspond PAS à la somme attendue. Il est peut-être corrompu ou altéré.',
      'Die Datei entspricht NICHT der erwarteten Prüfsumme. Sie ist möglicherweise beschädigt oder manipuliert.',
      '集信不與碼檢查期望相符。它可能損壞或被篡改。');
  String get hashEmptyResult => tr(
      'Compute the checksum first',
      '请先计算校验和',
      'Calculez d\'abord la somme de contrôle',
      'Berechnen Sie zuerst die Prüfsumme',
      '先算碼檢查');
  String get hashNoExpected => tr(
      'Enter an expected checksum first',
      '请先输入预期校验和',
      'Saisissez d\'abord une somme attendue',
      'Geben Sie zuerst eine erwartete Prüfsumme ein',
      '先入碼檢查期望');

  // ---- Panic lock (v1.2.0) ----
  String get panicLock => tr(
      'Panic lock: clear all passwords now',
      '紧急锁定：立即清空所有密码',
      'Verrouillage d\'urgence : effacer tous les mots de passe',
      'Notfall-Sperre: alle Passwörter jetzt leeren',
      '急鎖：即清所有密口');
  String get panicLocked => tr('All passwords cleared.', '已清空所有密码。',
      'Tous les mots de passe effacés.', 'Alle Passwörter geleert.', '㐌清所有密口。');

  // ---- Usage statistics (v1.2.0) ----
  String get statsSection => tr('Usage Statistics', '使用统计',
      'Statistiques d\'utilisation', 'Nutzungsstatistik', '用統計');
  String get statsEncrypted => tr('Files encrypted', '已加密文件',
      'Fichiers chiffrés', 'Verschlüsselte Dateien', '㐌碼化集信');
  String get statsDecrypted => tr('Files decrypted', '已解密文件',
      'Fichiers déchiffrés', 'Entschlüsselte Dateien', '㐌解碼集信');
  String get statsDataEnc => tr('Data encrypted', '已加密数据量', 'Données chiffrées',
      'Verschlüsselte Daten', '㐌碼化資料');
  String get statsDataDec => tr('Data decrypted', '已解密数据量',
      'Données déchiffrées', 'Entschlüsselte Daten', '㐌解碼資料');
  String get statsDecoy => tr('Decoy partitions', '伪装分区', 'Partitions leurres',
      'Täuschungspartitionen', '偽裝分區');
  String get statsDuressArmed => tr('Duress traps armed', '胁迫陷阱',
      'Pièges de contrainte armés', 'Zwangs-Fallen aktiv', '脅迫阱已設');
  String get statsDuressTriggered => tr(
      'Duress wipes triggered',
      '胁迫销毁触发',
      'Destructions sous contrainte déclenchées',
      'Zwangs-Löschungen ausgelöst',
      '脅迫除已觸發');
  String get statsShredded => tr('Files shredded', '已擦除文件', 'Fichiers effacés',
      'Gelöschte Dateien', '㐌安除集信');
  String get statsEmpty => tr(
      'No operations recorded yet.',
      '暂无操作记录。',
      'Aucune opération enregistrée pour l\'instant.',
      'Noch keine Vorgänge erfasst.',
      '暫無操作記錄。');
  String get statsReset => tr('Reset statistics', '重置统计',
      'Réinitialiser les statistiques', 'Statistik zurücksetzen', '重置統計');
  String get statsResetConfirmTitle => tr('Reset statistics?', '重置统计？',
      'Réinitialiser les statistiques ?', 'Statistik zurücksetzen?', '重置統計？');
  String get statsResetConfirmBody => tr(
      'All counters will be cleared. This cannot be undone.',
      '所有计数将被清零，此操作不可撤销。',
      'Tous les compteurs seront remis à zéro. Cette action est irréversible.',
      'Alle Zähler werden zurückgesetzt. Dies kann nicht rückgängig gemacht werden.',
      '每計數㑹得清零，空得返。');
  String get statsPrivacyNote => tr(
      'Statistics are stored locally on this device only. No file names, passwords or paths are ever recorded.',
      '统计数据仅保存在本设备，不记录任何文件名、密码或路径。',
      'Les statistiques sont stockées uniquement sur cet appareil. Aucun nom de fichier, mot de passe ou chemin n\'est jamais enregistré.',
      'Statistiken werden nur auf diesem Gerät gespeichert. Es werden niemals Dateinamen, Passwörter oder Pfade erfasst.',
      '統計只存於設備尼。空包記集信名、密口或路徑。');

  // ---- Batch encryption (v1.3.0) ----
  String batchSelectedCount(int n) => tr('$n files selected', '已选择 $n 个文件',
      '$n fichiers sélectionnés', '$n Dateien ausgewählt', '㐌選 $n 個集信');
  String get batchDecoyDisabled => tr(
      'Batch mode: the decoy partition is unavailable here. Encrypt files one by one to use a decoy.',
      '批量模式：此处无法使用伪装分区，如需伪装请逐个加密。',
      'Mode lot : la partition leurre n\'est pas disponible ici. Chiffrez les fichiers un par un pour utiliser un leurre.',
      'Stapelmodus: Die Täuschungspartition ist hier nicht verfügbar. Verschlüsseln Sie Dateien einzeln, um eine Täuschung zu verwenden.',
      '批量式：此處空得用偽裝分區，如需偽請逐個碼化。');
  String get errDecoyBatch => tr(
      'The decoy partition is not available in batch mode.',
      '批量模式下无法使用伪装分区。',
      'La partition leurre n\'est pas disponible en mode lot.',
      'Die Täuschungspartition ist im Stapelmodus nicht verfügbar.',
      '批量式下空得用偽裝分區。');
  String batchEncrypting(int i, int n) => tr(
      'Encrypting $i of $n...',
      '正在加密 $i / $n...',
      'Chiffrement $i sur $n...',
      'Verschlüssele $i von $n...',
      '當碼化 $i / $n...');
  String batchAllOk(int n) => tr(
      'All $n files encrypted.',
      '全部 $n 个文件加密完成。',
      'Les $n fichiers ont été chiffrés.',
      'Alle $n Dateien verschlüsselt.',
      '全部 $n 個集信碼化完。');
  String batchPartial(int ok, int fail) => tr(
      '$ok succeeded, $fail failed.',
      '$ok 个成功，$fail 个失败。',
      '$ok réussis, $fail échoués.',
      '$ok erfolgreich, $fail fehlgeschlagen.',
      '$ok 個成，$fail 個失。');

  // ---- Settings: personalization & guide (v1.3.0) ----
  String get behaviorSection => tr(
      'Personalization', '个性化', 'Personnalisation', 'Personalisierung', '個性化');
  String get accentColorLabel =>
      tr('Accent color', '主题色', 'Couleur d\'accent', 'Akzentfarbe', '色按');
  String get accentColorHint => tr(
      'Pick the palette you like. Applies instantly.',
      '选择你喜欢的配色，立即生效。',
      'Choisissez la palette qui vous plaît. Appliquée instantanément.',
      'Wählen Sie die gewünschte Palette. Wirkt sofort.',
      '選你喜歡之配色，即時生效。');
  String get startPageLabel =>
      tr('Start page', '启动页', 'Page de démarrage', 'Startseite', '啟頁');
  String get startPageHint => tr(
      'Which screen the app opens on.',
      '启动应用时默认打开的页面。',
      'Écran sur lequel l\'application s\'ouvre.',
      'Welcher Bildschirm beim Start geöffnet wird.',
      '啟動應用時默認開之頁。');
  String get clipboardClearLabel => tr(
      'Clipboard auto-clear',
      '剪贴板自动清除',
      'Effacement auto du presse-papiers',
      'Zwischenablage automatisch leeren',
      '板暫自清');
  String get clipboardClearHint => tr(
      'After you copy a generated password, the clipboard is wiped automatically.',
      '复制生成的密码后，到时自动清空剪贴板。',
      'Après avoir copié un mot de passe généré, le presse-papiers est effacé automatiquement.',
      'Nach dem Kopieren eines generierten Passworts wird die Zwischenablage automatisch geleert.',
      '抄生成之密口後，到時自清板暫。');
  String clipSeconds(int n) => tr('$n s', '$n 秒', '$n s', '$n s', '$n 秒');
  String get guideSection =>
      tr('Guide & Help', '引导与帮助', 'Guide & Aide', 'Anleitung & Hilfe', '引導與幫助');
  String get showOnboardingBtn => tr('View beginner guide', '查看新手引导',
      'Voir le guide de démarrage', 'Anfängeranleitung ansehen', '看新手引導');
  String get helpTitle => tr(
      'Help & Usage', '使用说明', 'Aide & Utilisation', 'Hilfe & Nutzung', '使用說明');
  String get obSkip => tr('Skip', '跳过', 'Passer', 'Überspringen', '拋過');
  String get obNext => tr('Next', '下一步', 'Suivant', 'Weiter', '下一步');
  String get obDone => tr('Get started', '开始使用', 'Commencer', 'Loslegen', '始用');
  String genCopiedAuto(int n) => tr(
      'Copied. Clipboard clears in $n s.',
      '已复制，$n 秒后自动清空剪贴板。',
      'Copié. Le presse-papiers s\'efface dans $n s.',
      'Kopiert. Zwischenablage wird in $n s geleert.',
      '㐌抄，$n 秒後自清板暫。');

  /// Map error code to localized message
  String errorMessage(String code) {
    switch (code) {
      case 'PASSWORD_TOO_SHORT':
        return errPwShort;
      case 'EMPTY_FILE':
        return errEmpty;
      case 'NOT_VCT':
        return errNotVct;
      case 'NOT_TEXT':
        return noteNotText;
      case 'FILE_TOO_SMALL':
        return errSmall;
      case 'FILE_TOO_LARGE':
        return errFileTooLarge;
      case 'CORRUPT':
        return errCorrupt;
      case 'IO_ERROR':
        return errIo;
      case 'TRAILING_DATA':
        return errTrailingData;
      case 'PAYLOAD_CORRUPT':
        return errPayload;
      case 'WRONG_PASSWORD':
        return errWrongPw;
      case 'DECOY_PW_IDENTICAL':
        return errDecoyPwIdentical;
      case 'DURESS_PW_IDENTICAL':
        return errDuressPwIdentical;
      case 'DECOY_FILE_MISSING':
        return errDecoyFileMissing;
      case 'DECOY_PW_REQUIRED':
        return errDecoyPwRequired;
      case 'DECOY_FILE_EMPTY':
        return errDecoyFileEmpty;
      case 'SHRED_VERIFY_FAILED':
        return errShredVerify;
      case 'VERIFY_IO_ERROR':
        return errVerifyIo;
      case 'OUTPUT_SAME_AS_INPUT':
        return errOutputSame;
      case 'BAD_KEY_FILE':
        return errBadKeyFile;
      case 'WRONG_KEY_PASSWORD':
        return errWrongKeyPassword;
      case 'UNSUPPORTED_KEY_PARAMS':
        return errUnsupportedKeyParams;
      case 'WEAK_KEY_PASSWORD':
        return errPwShort;
      case 'WRONG_KEY':
        return errWrongKey;
      case 'KEY_NOT_APPLICABLE':
        return errKeyNotApplicable;
      case 'NO_UNLOCK_CHANNEL':
        return errNoChannel;
      case 'BAD_PARAMS':
        return errCorrupt;
      case 'TOO_MANY_RECIPIENTS':
        return errTooManyRecipients;
      case 'DECOY_WITH_RECIPIENTS':
      case 'DURESS_WITHOUT_PASSWORD':
        return errHybridAdvanced;
      case 'MEMORY_FULL':
        return errMemoryFull;
      case 'DROP_READ_ERROR':
        return errDropRead;
      default:
        return code;
    }
  }

  /// Map progress code to localized message
  String progressMessage(String code) {
    switch (code) {
      case 'DERIVING':
        return statusDeriving;
      case 'ENCRYPTING':
        return statusEncrypting;
      case 'ENCRYPTING_DECOY':
        return statusEncryptingDecoy;
      case 'SHREDDING':
        return statusShredding;
      case 'VERIFYING':
        return statusVerifying;
      case 'VERIFIED':
        return statusVerified;
      case 'DECRYPTING':
        return statusDecrypting;
      default:
        return statusProcessing;
    }
  }
}
