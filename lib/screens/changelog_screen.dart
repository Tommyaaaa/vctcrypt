/// VCTCrypt - Changelog Screen (v2.0.0)
/// Version-by-version history, bundled with the app (offline).

import 'package:flutter/material.dart';

import '../i18n/strings.dart';
import '../main.dart';

class ChangelogScreen extends StatelessWidget {
  const ChangelogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = VCTCryptApp.of(context).strings;
    final entries = _entries(strings);

    return Scaffold(
      appBar: AppBar(title: Text(strings.changelogTitle)),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        itemCount: entries.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) => _ChangelogCard(entry: entries[i]),
      ),
    );
  }
}

class _Entry {
  final String version;
  final bool major;
  final List<String> items;
  const _Entry(this.version, this.items, {this.major = false});
}

class _ChangelogCard extends StatelessWidget {
  final _Entry entry;
  const _ChangelogCard({super.key, required this.entry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: entry.major
                        ? theme.colorScheme.primaryContainer
                        : theme.colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    entry.version,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: entry.major
                          ? theme.colorScheme.onPrimaryContainer
                          : theme.colorScheme.onSecondaryContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < entry.items.length; i++) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2, right: 8),
                    child: Icon(
                      Icons.circle,
                      size: 6,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      entry.items[i],
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
              if (i < entry.items.length - 1) const SizedBox(height: 6),
            ],
          ],
        ),
      ),
    );
  }
}

List<_Entry> _entries(AppStrings s) {
  if (s.lang == AppLanguage.vietnamese) {
    return [
      const _Entry(
          '3.0.4',
          [
            'Thanh điều hướng M3 Expressive đúng chuẩn: dock 64dp surface-container, pill active 56x32 secondary-container, icon 24dp + nhãn dưới; cửa sổ trung bình xếp ngang và căn giữa',
            'Bộ chọn Cài đặt làm lại theo button group chuẩn M3: ngôn ngữ chọn dọc (mục chọn tô primary dạng viên thuốc), chủ đề chọn ngang (các viên surface-container-high riêng, icon trên nhãn dưới)',
            'Bộ chọn trên cùng trang Ghi chú dùng button group ngang M3 Expressive thay cho segmented button',
            'Sửa khoảng trống lớn trên thẻ mật khẩu cưỡng bức: nút Outlined/Filled không còn minimum width vô hạn trong Row/Wrap, hàng chọn tệp mồi hiển thị đúng',
            'Cập nhật thuần giao diện',
          ],
          major: true),
      const _Entry(
          '3.0.3',
          [
            'Thanh điều hướng dưới nổi dạng viên thuốc kèm chỉ báo động (điện thoại/máy tính bảng/cửa sổ web thông thường); màn hình siêu rộng dùng thanh bên nổi bo tròn',
            'Bộ chọn Expressive mới trong Cài đặt: trường chọn ngôn ngữ + bảng dưới, nhóm nút liên kết cho chế độ giao diện, nút thẻ biến hình cho tự khóa/trang mở đầu/bộ nhớ tạm, ô màu nhấn động, tiêu đề mục có nền biểu tượng',
            'Phông Noto Sans SC tĩnh Medium/Bold/Black thay cho phông biến thiên mặc định Thin — chữ trên nền trắng đậm và rõ hơn',
            'AI-01/02: cảnh báo một lần cho tệp V5 mở bằng khóa người nhận (nhánh khóa không kiểm tra cưỡng bức); hạn mức lưu web lên 384 MB để mở được container 160 MB',
            'AI-03..09: tham số khởi chạy `--`/bỏ qua option lạ, lỗi đọc tệp kéo thả, cảnh báo khóa cũ theo dấu vân tay sau khi phân tích thành công, phân loại lỗi giải mã theo kiểu, cắt UTF-8 dùng chung, CLI info bắt lỗi theo kiểu, ghi chú giới hạn cưỡng bức ngay trong mục',
            'Chủ động: xóa bản sao khóa web khi chọn khóa mới/bỏ chọn/đóng, giữ đường dẫn an toàn cho cảnh báo sau giải mã',
          ],
          major: true),
      const _Entry(
          '3.0.2',
          [
            'Giao diện theo Material 3 Expressive: đường cong chuyển động nhấn mạnh, chuyển trang mờ dần, nút dạng viên thuốc, thẻ bo 28dp, phân cấp chữ rõ hơn và mục danh sách kiểu mới',
            'Màn hình Mã hóa gọn hơn: bỏ thẻ chuyển sắc VCTCrypt lớn, thay bằng dòng giới thiệu ngắn',
            'AH-01: "Xóa khóa đã lưu" nay tắt luôn công tắc "Ghi nhớ khóa trong trình duyệt"',
            'AH-03 / bổ sung-1: từ chối kết hợp khóa người nhận với mật khẩu cưỡng bức (DURESS_WITHOUT_PASSWORD) ở engine, GUI và CLI',
            'AH-02 / bổ sung-3: ghi chú trung thực — xóa cưỡng bức chỉ ghi đè 4 KB đầu; sửa tham số Argon2id trong khoảng hợp lệ có thể làm bẫy không kích hoạt và tệp không mở được',
            'Bổ sung-2: Argon2id ghim theo vector kiểm thử RFC 9106 §5.3; bổ sung-4: cảnh báo một lần cho khóa cũ kpar 0x03 (tên hiển thị không được xác thực); bổ sung-5: encapsulate(pk) luôn ngẫu nhiên CSPRNG, bản tất định chỉ dành cho kiểm thử',
            'AF-01..07 & AG-01/03: lỗi ghi V1–V4 báo IO_ERROR, giới hạn bộ nhớ 256 MB khi ghi web kèm thông báo riêng, hiện cảnh báo khi chọn/kéo thả bị từ chối, đổi tệp giải mã xóa kết quả cũ, cổng dịch vụ phủ _p(), thêm CONIN\$/CONOUT\$, màn hình ghi chú dọn bản sao web',
            'AH-04/05/06: CLI info ánh xạ lỗi thành mã, cắt tên UTF-8 an toàn, hỗ trợ -- và tên tệp bắt đầu bằng -',
          ],
          major: true),
      const _Entry(
          '3.0.1',
          [
            'Giao diện mới: màu xanh đại dương (bỏ tím), thẻ hero chuyển sắc, thanh điều hướng và chuyển tab mượt, hộp thoại "Có gì mới"',
            'AF-01: bộ lấp phần mồi dùng CSPRNG (AES-256-CTR từ OS) thay PRNG xorshift 32-bit — không còn nhận ra hay giả mạo "không đặt mồi"',
            'AF-11: từ chối kết hợp khóa người nhận với phân vùng mồi (khóa riêng luôn mở nội dung thật)',
            'AF-12: thẻ cưỡng bức được kiểm tra trước kiểm tra cấu trúc, nên thêm/cắt 1 byte hoặc sửa cờ vẫn kích hoạt xóa; AF-16: giới hạn Argon2id giải mã 64 MiB / 3 vòng',
            'AF-15: xóa an toàn cả tệp gốc mồi; AF-14: khóa hoảng loạn xóa cả tệp đã chọn và clipboard ghi chú; AF-13: khóa chuỗi hệ thống từ chối khi không có xác thực',
            'W-10: khóa web chỉ trong bộ nhớ mặc định, có công tắc ghi nhớ và nút xóa; AF-17/18/19: thông tin V5, kéo thả nhiều tệp, mô tả thuật toán cập nhật',
            'CLI 3.0.1: trợ giúp từng lệnh (--help), nhập mật khẩu ẩn mặc định, sửa đường dẫn Termux/Android và giải thích --shred trung thực',
          ],
          major: true),
      const _Entry(
          '3.0.0',
          [
            'V5 theo luồng: chia tệp thành khối AES-256-GCM 1 MiB, chỉ số khối và MAC phần đầu nằm trong AAD; bỏ giới hạn 64 MB, bộ nhớ không đổi',
            'Argon2id thay PBKDF2 cho mật khẩu và thẻ cưỡng bức; định dạng V5 thống nhất V3/V4/mồi/cưỡng bức, đặc tả từng byte tại docs/V5_SPEC.md',
            'Nhiều người nhận: bọc khóa nội dung cho tối đa 32 khóa .vctpub; bất kỳ khóa riêng nào hoặc mật khẩu đều mở được',
            'Phần thân thật và mồi dài bằng nhau (khi không đặt mồi thì là dữ liệu ngẫu nhiên); giải mã mật khẩu luôn chạy ba nhánh Argon2id cùng khối lượng',
            'CLI vctcrypt (Linux/macOS/Windows) dùng chung thư viện lõi với GUI: encrypt/decrypt/keygen/info',
            'Khóa trong chuỗi khóa hệ thống (kpar 0x05): bọc bằng khóa thiết bị trong Keychain/Keystore/TPM, mở bằng sinh trắc học',
            'Tích hợp hệ thống: menu chuột phải Windows, Quick Actions macOS, mục tiêu chia sẻ Android, tham số dòng lệnh',
            'Tương thích ngược: tệp V1–V4 vẫn mở bình thường; GUI mặc định ghi V5',
          ],
          major: true),
      const _Entry('2.8.0', [
        'Hướng dẫn sử dụng đã được dịch đầy đủ sang tiếng Việt, Pháp và Đức (trước đây người dùng ba ngôn ngữ này chỉ thấy tiếng Trung)',
        'Không còn lộ văn bản ngoại lệ ở mọi đường dẫn (AE-01): mã hóa, mã hóa lai, giải mã bằng khóa riêng và giải mã ghi chú đều trả mã lỗi sạch',
        'Giới hạn tệp web theo loại (AE-02): 64 MB cho tệp cần mã hóa, 160 MB cho vùng chứa .VCT; tệp bị từ chối sẽ có thông báo rõ',
        'Không còn tự động trục xuất tệp đang dùng (AE-03); mọi bản rõ đã tạo đều được xóa khi đóng hoặc đặt lại màn hình (AE-04)',
        'Lỗi ghi/đọc được báo là IO_ERROR thay vì "tệp hỏng" (AE-07); V3 có byte thừa báo TRAILING_DATA (AE-08)',
        'Ghim action CI theo commit SHA và ghim phiên bản unzip (AE-05); thiếu FLAG_SECURE sẽ làm CI thất bại (AE-06)',
        'Ghi chú nhị phân không còn hiện thành văn bản rác; tên tệp khóa hợp lệ trên Windows (dấu chấm cuối, tên thiết bị)',
      ]),
      const _Entry('2.7.10', [
        'Chặn sửa tệp không cần khóa (AD-01): tệp V4 mới ràng buộc độ dài và toàn bộ byte của phân vùng mồi vào xác thực của phân vùng thật, nên cắt/thêm phần đuôi hoặc sửa một byte mồi cũng làm mật khẩu thật thất bại; tệp cũ vẫn mở bình thường',
        'Khóa hoảng loạn thực sự khóa (AD-02): tự khóa/khóa hoảng loạn nay xóa cả thẻ kết quả, đường dẫn đầu ra, tên gốc và bản rõ trong bộ nhớ web',
        'Tệp hỏng không còn lộ văn bản ngoại lệ (AD-06/AD-10): trường độ dài sai bị báo CORRUPT; V3 yêu cầu phần thân kết thúc đúng cuối tệp',
        'Tên tệp khóa được làm sạch (AD-05): loại ký tự bidi/không rộng/điều khiển và cắt theo byte UTF-8',
        'Bộ nhớ web có giới hạn (AD-04): mỗi tệp chọn tối đa 64 MB, kho tối đa 128 MB, bản sao được giải phóng khi đóng màn hình',
        'Android tắt sao lưu và chặn chụp màn hình (AD-07): allowBackup=false + FLAG_SECURE',
      ]),
      const _Entry('2.7.9', [
        'Nêu rõ ranh giới tin cậy của bản tải cập nhật (AB-01): chính sách quyền riêng tư nay nêu gương bên thứ ba tùy chọn (gh.dpik.top) bằng cả năm ngôn ngữ, gợi ý nhắc kiểm tra SHA-256, và nút gương chỉ hiện khi có mã kiểm tra',
        'Kiểm tra cập nhật không còn bị treo bởi phản hồi chậm (AB-03): toàn bộ quá trình đọc nay có một hạn chót tổng, không chỉ khoảng cách giữa các mẩu',
        'Siết danh sách cho phép URL gương (AB-02): nay yêu cầu tiền tố chính xác và từ chối "..", khớp với kiểm tra page/asset',
        'Nhúng mã kiểm tra nay là idempotent (AB-04): CI ghi lại khối khi SHA256SUMS.txt thay đổi thay vì giữ hash cũ; nhãn SHA-256 nay ghi "kiểm tra toàn vẹn, không phải chữ ký nhà phát hành" (AB-05); ghi chú phát hành bỏ các hàng bảng / dấu tiêu đề thô (AB-08); thêm kiểm thử cho bộ phân tích mã kiểm tra, danh sách cho phép gương và so sánh đường dẫn phân biệt hoa thường (AB-07)',
      ]),
      const _Entry('2.7.8', [
        'Hiển thị SHA-256 giờ thực sự hoạt động (AA-01/AA-02/AA-04): mã băm mong đợi được đọc từ ghi chú phát hành mà ứng dụng đã lấy, nên hiện trên mọi nền tảng (kể cả web) mà không cần thêm yêu cầu — lời hứa "một GET tới api.github.com" lại đúng, và yêu cầu SHA256SUMS riêng từng bị chặn bởi chuyển hướng/CSP đã bị bỏ',
        'Tải qua gương GitHub (mới): khi GitHub chậm hoặc bị chặn, hộp thoại cập nhật cung cấp gương gh.dpik.top cho cùng tệp; máy chủ gương nằm trong danh sách cho phép, chỉ mở khi bạn bấm và ứng dụng không bao giờ tự liên hệ',
        'Sửa thật sự so sánh cùng đường dẫn trên web (Z-12 tiếp theo): phép so sánh giờ phân biệt hoa thường, khớp với kho lưu trong bộ nhớ phân biệt hoa thường, nên "Foo" và "foo" không còn bị coi là cùng một tệp',
        'Ghi chú phát hành giữ xuống dòng (AA-03); danh sách cho phép URL cập nhật phân giải ".." và dùng tiền tố chính xác (AA-05); phản hồi được đọc theo luồng có giới hạn nên mức 1 MiB thực sự chặn bộ nhớ (AA-06); chuỗi lặp dài hơn 64 ký tự cũng được phát hiện (Z-10); nút tải trên web bị vô hiệu sau khi tải thành công thay vì lặng lẽ thất bại ở lần bấm thứ hai (AA-08)',
      ]),
      const _Entry('2.7.7', [
        'Củng cố kiểm tra cập nhật (Z-01/Z-02/Z-08): hộp thoại web không còn đề xuất APK Android mà quay về trang phát hành; mọi URL từ phản hồi GitHub được kiểm tra trong danh sách cho phép trước khi mở; bản gốc tắt chuyển hướng HTTP và kiểm tra lại máy chủ phản hồi',
        'Vệ sinh văn bản phản hồi (Z-04/NEW-05): thẻ và ghi chú phát hành bị loại ký tự bidi/không rộng/điều khiển và cắt theo rune; phần thân phản hồi bị giới hạn kích thước',
        'So sánh phiên bản (Z-03) dùng regex neo có thứ tự tiền phát hành; lỗi kiểm tra cập nhật (Z-07) giờ báo rõ là HTTP, mạng, phân tích, kích thước hay URL; lỗi I/O khi xác minh (Z-09) giữ lại kết quả, chỉ sai khác chắc chắn mới xóa',
        'Cổng phủ tiếng Việt (Z-06): kiểm thử CI khẳng định mọi chuỗi tiếng Anh đều có bản dịch tiếng Việt',
        'Bảo vệ tên & đường dẫn (Z-10/Z-11/Z-12): giới hạn đơn vị lặp nâng lên 64; tên khóa trống dùng "key"; so sánh cùng đường dẫn trên web phân biệt hoa thường',
        'Xác minh V1 cùng khối lượng (NEW-02): mật khẩu V1 sai giờ thực hiện cùng số PBKDF2 với mật khẩu đúng, đóng kênh phụ thời gian; web loại ký tự bidi/không rộng/điều khiển khỏi tên tệp (NEW-03) và xóa bản rõ sau tải xuống (NEW-04); hiển thị SHA-256 dự kiến khi phát hành có tệp kiểm tra (NEW-01)',
      ]),
      const _Entry('2.7.6', [
        'Kiểm tra cập nhật trong ứng dụng: chỉ chạy khi bạn bấm, gọi một lần api.github.com, không tải hay cài đặt tự động',
        'Bỏ Hán Nôm, chuyển sang Tiếng Việt (quốc ngữ); xóa font TH-Feon đi kèm (~25 MB mỗi bản dựng)',
        'Sửa Y-01: tệp nhỏ không còn bị từ chối sai khi bật xóa an toàn; Y-04: giới hạn tên khóa thống nhất; Y-19: so sánh V1 cùng khối lượng; Y-03: bắt chuỗi lặp ở tiền tố/giữa; Y-06: chặn đường dẫn trùng; Y-02: V3 luôn ghi cờ 0x03; Y-08/Y-18: xác minh bản rõ mồi và không xóa khi lỗi I/O',
        'Sửa Y-10/Y-14/Y-15/Y-16/Y-17/Y-20: ghi tệp an toàn hơn, chia sẻ QR không qua tệp tạm, tài liệu và chính sách cập nhật',
      ]),
      const _Entry('2.7.5', [
        'Bảo mật (X-01): giải mã V3 không tin byte cờ dạng rõ; cả hai kênh đều được thử',
        'Làm sạch tên (X-02/X-10), thông tin tệp V3/V4 (X-03)',
        'Xác minh phân vùng mồi và so sánh bản rõ trước khi xóa (X-05/X-06/X-21)',
        'Sửa độ mạnh mật khẩu, khóa hoảng loạn và các lỗi nhỏ khác',
      ]),
      const _Entry('2.7.2', [
        'Trước khi xóa tệp gốc, giải mã thử đầy đủ từng lớp vùng chứa mới (C-S-2)',
        'Tự khóa xóa cả ghi chú và văn bản đã giải mã; Lưu thành tệp xác nhận bản sao là văn bản rõ',
        'Dùng chung một bộ ước lượng độ mạnh mật khẩu cho mọi trường',
      ]),
      const _Entry('2.7.1', [
        'Loại bỏ hoàn toàn bộ đếm mồi/ép buộc/xóa; xóa bộ đếm cũ khi khởi động',
        'Cảnh báo mật khẩu bọc khóa yếu; CSP web cho phép blob:',
      ]),
      const _Entry('2.7.0', [
        'Bản web đầy đủ: mã hóa, giải mã, ghi chú, khóa, cài đặt',
        'Phân vùng mồi và mật khẩu ép buộc trên web (bị từ chối y như mật khẩu sai)',
        'Khóa người nhận ML-KEM-768 trên web; khóa riêng được bọc mật khẩu trong localStorage',
      ]),
      const _Entry('2.6.0', [
        'Tiêu đề V4 xác thực vị trí phân vùng, byte phiên bản/cờ và vị trí ép buộc',
        'Hiện và xác nhận vân tay người nhận trước khi mã hóa tới .vctpub',
        'Mật khẩu đếm theo điểm mã Unicode, tối thiểu 8',
      ]),
      const _Entry('2.5.0', [
        'Định dạng V4: tiêu đề được xác thực + tách khóa HKDF',
        'Giới hạn kích thước tệp và bộ nhớ',
      ]),
      const _Entry('1.x', [
        'Bản GUI Flutter, CI năm nền tảng, tương thích định dạng V1/CLI',
        'Phân vùng mồi, mật khẩu ép buộc, ghi chú bảo mật, tạo mật khẩu, xóa an toàn',
        'Lịch sử đầy đủ các bản cũ xem trong changelog tiếng Anh.',
      ]),
    ];
  }

  final en = s.lang == AppLanguage.english;
  if (!en) {
    return [
      const _Entry(
          '3.0.4',
          [
            '规范 M3 Expressive 导航栏：64dp surface-container 底栏、56×32 secondary-container 选中胶囊、24dp 图标与下方文字；中等宽度窗口改为横向排列并居中',
            '设置页选择器改为 M3 标准按钮组：语言竖向选择（选中项主色胶囊），主题横向选择（独立的 surface-container-high 胶囊，图标在上文字在下）',
            '笔记页顶部选择器改用同一套 M3 Expressive 横向按钮组，替代原生分段按钮',
            '修复胁迫密码卡片上方大块空白：描边/填充按钮不再在 Row/Wrap 中强制无限最小宽度，伪装文件选择行正常显示',
            '纯界面更新，无加密/存储/格式改动',
          ],
          major: true),
      const _Entry(
          '3.0.3',
          [
            'M3 Expressive 悬浮胶囊底栏 + 动态选中指示（手机/平板/常见网页桌面窗口）；超宽屏为悬浮圆角侧栏',
            '设置页新选择器：语言选择字段 + 底部弹层、主题模式连接按钮组、自动锁定/启动页/剪贴板形变选择胶囊、动态强调色色板、带底色图标的分区标题',
            '使用静态 Medium/Bold/Black 思源黑体，替换默认落入 Thin 字重的可变字体，白底文字不再过细发虚',
            'AI-01/02：用收件人私钥打开 V5 时一次性提示“私钥路径不检查胁迫密码”；网页存储上限提至 384 MB，160 MB 容器可正常解密',
            'AI-03..09：启动参数支持 `--` 并跳过未知 - 选项、拖入读取失败提示、旧密钥按容器指纹在解析成功后提示、解密异常按类型区分 CORRUPT/IO_ERROR、UTF-8 截断统一、CLI info 类型化错误映射、胁迫限制就地显示',
            '主动优化：切换/清除/释放时删除网页密钥副本，异步警告使用固定路径避免空指针',
          ],
          major: true),
      const _Entry(
          '3.0.2',
          [
            'Material 3 Expressive 风格改版：强调曲线动效、淡入淡出切页、胶囊按钮、28dp 圆角卡片、更清晰的字重层级与新版列表项',
            '加密页更清爽：移除大号 VCTCrypt 渐变卡片，改为紧凑说明行',
            'AH-01：点击“清除已存密钥”现在会同时关闭“在此浏览器中记住密钥”开关',
            'AH-03 / 补充-1：引擎、界面与 CLI 均拒绝“收件人公钥 + 胁迫密码”组合（DURESS_WITHOUT_PASSWORD）',
            'AH-02 / 补充-3：如实说明——胁迫销毁仅快速覆写前 4 KB；在合法范围内改写 Argon2id 参数会导致陷阱不触发且文件无法打开',
            '补充-2：Argon2id 钉住 RFC 9106 §5.3 官方向量；补充-4：旧 kpar 0x03 私钥容器首次导入/解锁时提示名称未认证；补充-5：encapsulate(pk) 始终使用 CSPRNG，确定性版本仅用于测试',
            'AF-01..07 与 AG-01/03：V1–V4 写盘失败报 IO_ERROR、网页写入 256 MB 总上限并区分内存已满、多选/拖放被拒有提示、切换解密容器重置旧结果、翻译门禁覆盖 _p()、补充 CONIN\$/CONOUT\$ 保留名、笔记页纳入网页内存治理',
            'AH-04/05/06：CLI info 按类型映射错误码、输出文件名 UTF-8 边界截断统一、支持 -- 分隔符与以 - 开头的文件名',
          ],
          major: true),
      const _Entry(
          '3.0.1',
          [
            '界面焕新：海蓝主题（移除紫色默认）、渐变 Hero 头部、新版导航与柔和切页动画、“3.0.1 新功能”弹窗',
            'AF-01：伪装填充改用 CSPRNG（OS 种子 + AES-256-CTR）取代 32 位 xorshift，无法再识别或伪造“未设伪装”',
            'AF-11：接收者密钥与伪装分区互斥（私钥总会打开真实内容），界面与引擎同时拒绝',
            'AF-12：胁迫标签在校验长度/标志/版本之前检查，追加、截断 1 字节或改标志仍会触发销毁；AF-16：解密侧 Argon2id 上限收紧为 64 MiB / 3 轮',
            'AF-15：开启擦除原始文件时同时擦除伪装源文件；AF-14：紧急锁定清除已选文件并让笔记复制受剪贴板自动清除保护；AF-13：无生物识别/设备认证时拒绝钥匙串密钥',
            'W-10：网页版密钥默认仅存内存，提供“在此浏览器中记住密钥”开关与“清除已存密钥”；AF-17/18/19：文件信息显示 V5、多文件拖放、算法说明更新',
            'CLI 3.0.1：各子命令 --help、默认隐藏式密码输入（或管道首行）、修复 Android/Termux 输出路径、如实说明 --shred 在 SSD/COW 上仅为尽力而为',
            '文档：V5 规范更新（CSPRNG 填充、参数上限、互斥规则、胁迫重复行为）、新增 docs/AUDIT_IDS.md',
          ],
          major: true),
      const _Entry(
          '3.0.0',
          [
            'V5 流式容器：按 1 MiB 分块 AES-256-GCM 加密，块序号与头部 MAC 写入 AAD；64 MB 上限消失，内存占用恒定',
            'Argon2id 取代 PBKDF2 处理密码与胁迫标签；V5 统一收编 V3 混合加密、V4 认证头与可否认分区，字节级规范见 docs/V5_SPEC.md',
            '多接收者：内容密钥可包装给最多 32 个 .vctpub，任意一把私钥或密码都能解开',
            '真实与伪装正文等长（未设伪装时以随机填充），密码解密始终以相同工作量执行三路 Argon2id',
            'CLI 回归：vctcrypt（Linux/macOS/Windows）与 GUI 共用同一核心库，支持 encrypt/decrypt/keygen/info',
            '密钥进系统钥匙串（kpar 0x05）：由 Keychain / Keystore / TPM 中的设备密钥包裹，生物识别解锁',
            '系统集成：Windows 右键菜单、macOS 快速操作、Android 分享目标、命令行启动参数',
            '向后兼容：V1–V4 文件照常打开；GUI 默认写入 V5',
          ],
          major: true),
      const _Entry('2.8.0', [
        '使用说明补全越南语、法语、德语（此前这三种语言用户只能看到中文）',
        '所有路径不再回显异常文本（AE-01）：主加密、混合加密、私钥解密与笔记解密统一返回干净错误码',
        '网页端按类型区分上限（AE-02）：待加密文件 64 MB，.VCT 容器 160 MB；被拒绝时给出明确提示',
        '不再自动驱逐正在使用的文件（AE-03）；历次解密产生的明文都在关闭或重置屏幕时全部擦除（AE-04）',
        '读写失败改报 IO_ERROR 而不再误报“文件损坏”（AE-07）；V3 尾部多余字节改报 TRAILING_DATA（AE-08）',
        'CI 的 action 全部按 commit SHA 固定，unzip 指定版本（AE-05）；FLAG_SECURE 缺失会让 CI 直接失败（AE-06）',
        '笔记解密改为严格 UTF-8，二进制文件不再显示乱码；密钥文件名在 Windows 上合法（末尾点号、设备保留名）',
      ]),
      const _Entry('2.7.10', [
        '无密钥也无法破坏可否认性（AD-01）：新的 V4 文件把伪装分区的精确长度与全部字节绑定进真实分区的认证，裁剪/追加尾部或改动任一伪装字节都会让真实密码同样失败；旧文件仍可正常打开',
        '紧急锁定真正锁住（AD-02）：自动锁定/紧急锁定现在会清空结果卡、输出路径、原文件名，并擦除网页端内存中的明文',
        '畸形容器不再回显异常文本（AD-06／AD-10）：越界长度字段一律报 CORRUPT；V3 要求正文恰好结束于文件末尾，拒绝尾部隐藏字节',
        '密钥文件名消毒（AD-05）：清除 bidi／零宽／控制字符，并按 UTF-8 字节截断',
        '网页内存有上限（AD-04）：单个文件 64 MB、内存仓库 128 MB，关闭屏幕时释放临时副本',
        'Android 禁用备份并防截屏（AD-07）：allowBackup=false + FLAG_SECURE',
      ]),
      const _Entry('2.7.9', [
        '显式标注更新下载的信任边界（AB-01）：隐私政策在五种语言中补充了可选的第三方镜像站（gh.dpik.top）说明，镜像提示要求用 SHA-256 校验，且仅在显示校验值时才提供镜像按钮',
        '更新检查不会再被慢速响应挂死（AB-03）：整段响应读取改为单一总超时，而不再是「每个分片间隔」超时',
        '镜像 URL 白名单收紧（AB-02）：改为精确前缀并要求拒绝「..」穿越，与 page/asset 检查一致',
        '校验和嵌入改为幂等（AB-04）：SHA256SUMS.txt 变化时 CI 会重写该块，而非保留旧 hash；SHA-256 标签改为「完整性校验，非发布者签名」（AB-05）；发布说明过滤表格行与标题标记（AB-08）；新增针对校验和解析、镜像白名单、大小写敏感路径的测试（AB-07）',
      ]),
      const _Entry('2.7.8', [
        '校验和显示真正可用（AA-01／AA-02／AA-04）：预期 SHA-256 改为从应用已获取的发布说明中解析，因此各平台（含网页）都能显示，且不再发出额外请求——「只访问一次 api.github.com」的承诺重新成立，因重定向／CSP 被拦截的独立 SHA256SUMS 请求已移除',
        '「GitHub 镜像下载」新选项：当 GitHub 缓慢或被屏蔽时，更新对话框提供 gh.dpik.top 同一文件的镜像；镜像主机已加入白名单，仅在你点击时由浏览器打开，应用本身从不访问它',
        '网页同路径判断真正修复（Z-12 后续）：比较改为区分大小写，与大小写敏感的内存存储一致，Foo 与 foo 不再被误判为同一文件',
        '发布说明保留换行（AA-03）；更新 URL 白名单先解析「..」再用精确前缀（AA-05）；响应改为带大小上限的流式读取，1 MiB 上限真正约束内存（AA-06）；超过 64 字符的长片段重复也能识别（Z-10）；网页下载按钮成功后禁用，而非第二次点击静默失败（AA-08）',
      ]),
      const _Entry('2.7.7', [
        '加固更新检查（审计 Z-01／Z-02／Z-08）：网页对话框不再提供 Android APK 而回退到发布页；来自 GitHub 响应的每个 URL 都先经白名单校验再打开；原生构建禁用 HTTP 重定向并复查响应主机',
        '响应文本卫生（Z-04／NEW-05）：发布标签与说明清除 bidi／零宽／控制字符并按码位截断，响应体大小受限',
        '版本比较（Z-03）改用带预发布排序的锚定正则；更新检查失败（Z-07）现在区分 HTTP、网络、解析、大小或 URL 错误；校验 I/O 错误（Z-09）保留输出，只有确定不匹配才删除',
        '越南语覆盖门禁（Z-06）：CI 测试断言每个英文字符串都有越南语翻译',
        '名称与路径防护（Z-10／Z-11／Z-12）：重复单位上限提至 64；空密钥名回退为 "key"；网页同路径比较区分大小写',
        'V1 等量校验（NEW-02）：V1 错误密码现在与正确密码执行相同的 PBKDF2 计算，封堵时间侧信道；网页文件名清除 bidi／零宽／控制字符（NEW-03）、下载后清零解密明文（NEW-04），并在发布提供校验文件时显示预期的 SHA-256（NEW-01）',
      ]),
      const _Entry('2.7.6', [
        '应用内检查更新：仅在你点击时运行一次，读取 api.github.com 的最新版本；不发送标识信息，不自动下载或安装',
        '取消汉喃文，改为越南语（国语字）；移除随包的天珩字库 TH-Feon，每份构建约减少 25 MB，网页首屏也更快',
        '安全修复：Y-01 小文件开启安全粉碎不再被误拒；Y-04 统一名称长度上限；Y-19 V1 校验等量计算；Y-03 识别前缀/中部重复串；Y-06 加密与解密都拦截同路径；Y-02 V3 固定写 0x03；Y-08/Y-18 校验诱饵明文且 I/O 错误不删产物',
        '其他：Y-10 落盘失败不再丢两份数据；Y-14 文档格式说明；Y-15 生成工具过滤控制字符；Y-16 二维码分享不再经临时文件；Y-17 可否认性文案；Y-20 时间说明；隐私政策与帮助同步披露可选的更新检查',
      ]),
      const _Entry('2.7.5', [
        '安全修复（审计 X-01）：V3 解密不再信任明文 flags——密码与密钥两条通道都无条件尝试，翻转该字节不再改变结果，也不会让文件被永久拒解',
        '名称清洗（X-02／X-10）：解密文件名与 .vctpub 名称统一清除 bidi／零宽／控制字符、空名补位、超长截断，界面不再渲染“photoexe.jpg”式伪装；收件人确认框明确写“名称不是签名，只信指纹”',
        '文件信息（X-03）正确显示 V3／V4，不再误标为“V1 经典”；V4 也显示可否认性提示',
        '粉碎前校验（X-05／X-06／X-21）：设置诱饵时连同诱饵分区一起试解密，未设置时校验长度比例；并比对解出的明文与原文；校验失败会删除损坏产物，原件绝不删除',
        '杂项：密钥密码对话框响应恐慌锁（X-04）；强度估算识别“P@ssw0rd1”与“aaaaaaaa1”（N-06／N-08）；40 位破解时间修正为约 3.5 年（N-07）；生成器不再输出短于所选字符类的串（X-09）；旧 V 键比对两条路径等量计算（X-11）；网页临时文件名加 128 位随机后缀（X-12）；落盘临时名同样随机（X-14）；V1-old 头部长度修正为 127（X-22）；名称长度越界直接拒绝（X-19）；输出路径等于输入路径直接拒绝（X-20）',
      ]),
      const _Entry('2.7.2', [
        '安全修复（审计 C-S-2／fix-02）：粉碎原件前，新容器现在会逐层完整试解密，而不再只校验头部 HMAC——输出损坏或被截断时保留原件、绝不销毁',
        '笔记（A-S-1／A-S-2）：自动锁现在同时清空正在输入的笔记文本与已解密内容；“另存为文件”前需确认，因为该副本是明文；并修正“绝不写入磁盘”的错误文案',
        '密码强度（A-S-5／fix-03）：全应用统一为一套估算——泄露口令黑名单、leet 归一化、重复单元与长键盘／字母序列都会计入；弱包裹密码需二次确认',
        '破解时间（N-01）改按诚实的每秒一万次计算：40 位约 3.5 年，不再写“数月”；CI 构建必须先通过分析与测试（E-S-1）；统计“为空”现在也包含解密字节（N-04）',
      ]),
      const _Entry('2.7.1', [
        '安全修复（审计 N-01）：伪装/胁迫/粉碎计数器不再只是隐藏显示，而是彻底删除——网页端它们存于明文 localStorage，"duressFired" 等于告诉查看者存在并触发过胁迫密码；各平台启动时自动清除旧计数',
        '生成密钥时检查包裹密码：若只用单一字符类（纯数字／纯字母／纯符号）则给出醒目警告，纯 8 位数字数月内可暴力破解',
        '网页 CSP 的 connect-src 增加 blob:，支持拖放文件；其余安全头与离线分发策略不变',
      ]),
      const _Entry(
          '2.7.0',
          [
            '网页版：完整 Flutter Web 移植，沿用同一套 Material Design 3 界面；加密、解密、笔记、密钥、设置五页齐全',
            '高级安全选项回归：伪装分区与胁迫密码已恢复到网页端——胁迫命中与错误密码表现完全一致（只报 Wrong password），不出现下载、也不暴露胁迫',
            '密钥体系适配网页：ML-KEM-768 生成密钥对、下载 .vctpub／.vctkey、按公钥加密、用私钥解锁；私钥以密码包裹保存在 localStorage，可下载备份',
            '网页安全头：CSP、X-Frame-Options、Referrer-Policy、Permissions-Policy；CanvasKit 本地分发、不注册 Service Worker；胁迫擦除仍仅限原生端',
          ],
          major: true),
      const _Entry(
          '2.6.0',
          [
            '根据 v2.5.0 审计修复安全问题：V4 头部同时认证分区槽位、磁盘上的版本/标志位与胁迫槽，交换真实/诱饵槽或从其他文件移植胁迫槽都会被拒绝',
            '[V-03] 加密给 .vctpub 前显示收件人指纹并要求确认；私钥容器认证内嵌密钥名，包装密码不足 8 字符会被拒绝',
            '[V-04/V-05] 安全笔记的明文临时文件改用 0700 私有目录 + 随机 128 位 O_EXCL 名；加密输出文件名随机化（vct-<32 位十六进制>.VCT），原文件名不再从目录列表泄漏',
            '[V-06/V-08/V-13/V-16] ML-KEM 路径补齐大小上限；密码按 Unicode 码点计数且至少 8 个；胁迫销毁的 I/O 不再随文件大小增长；解密文件名剔除双向覆写与零宽字符',
            'v2.5.0 写入的 V4（layout 0x01）及更早文件照常打开；新文件使用 layout 0x02',
          ],
          major: true),
      const _Entry(
          '2.5.0',
          [
            '文件格式升级为 V4：头部字段（magic、版本、标志位、长度、盐、nonce）纳入 AES-GCM 认证（AAD），改动任一字节都会被检出，不再被悄悄导入错误分支',
            '密钥拆分：一次 PBKDF2 得到主密钥，再用 HKDF 派生出 k1/k2/k3/vk——加解密快约三倍，攻击者猜密码的成本不变',
            '[H3] 设置页不再显示诱饵／胁迫／擦除计数；[H4] 文件检查器不再透露存在哪些解锁通道',
            '[M1] 安全笔记的明文临时文件改为覆写后删除；[M5] 擦除说明标注 SSD／写时复制系统上的真实边界；[M6] 公钥指纹扩至 64 位',
            '[M2] 超过 64 MB 的文件会得到明确提示；[M4] 新增诱饵／胁迫／V1 兼容测试；[L2/L4/L5] Linux 加固（RELRO、AppImage 更新信息与校验和、无显示环境提示）',
            '旧文件（V1 / V2 / V3）照常打开；新的 V4 文件无法被旧版本打开',
          ],
          major: true),
      const _Entry(
          '2.4.0',
          [
            '[H1] 安全修复：解密时对密文携带的文件名做净化（只保留最后一段、过滤 ..与分隔符、规避 Windows 保留名），并加目录兜底，构造的 .VCT 无法再把内容写到目标目录之外',
            '[H2] 安全修复：未启用诱饵时，填充分区长度改为与真实分区同量级（±20%），文件体积不再泄漏“是否设置了诱饵或胁迫密码”',
            '桌面端补上同名递增（name (1)），不再静默覆盖已有文件',
            '新增 H1 / H2 验收测试；旧版本文件打开方式不变',
          ],
          major: true),
      const _Entry(
          '2.3.1',
          [
            '汉喃文界面与汉喃文政策条款改写为真正的汉喃（Chữ Nôm）：遵循越南语语法与词序，由免费翻译 API 生成，不再是逐字的越南语直译中文',
            '隐私政策、使用条款的汉喃文版本全部重译',
            '包含 v2.3.0 的哈希校验工具与五种语言政策条款',
          ],
          major: true),
      const _Entry(
          '2.3.0',
          [
            '新增哈希校验工具：计算任意文件的 SHA-256 / SHA-512 / SHA-3-256 校验和（流式计算，大文件不占内存），并与预期值比对验证完整性',
            '政策与条款新增法语、德语、汉喃文版本，五种界面语言各自完整显示',
          ],
          major: true),
      const _Entry(
          '2.2.5',
          [
            '汉喃文界面重写为真正的汉喃（Chữ Nôm）：遵循越南语语法与词序（đã / không / của …），不再是繁体中文',
            '语言选择改为纵向列表，语言名称（汉喃等）完整横排显示，不再挤在一排',
            '旧版本文件（1.x / 2.0.x / 2.1.0 / 2.2.1）完整兼容',
          ],
          major: true),
      const _Entry(
          '2.2.1',
          [
            '新增法语、德语、汉喃文（Chữ Nôm）三语界面，共五种界面语言',
            '内置天珩全字库（TH-Feon），完整显示汉喃字与扩展 CJK 汉字（Ext B-F）',
            '中文界面字重加粗两级，显示更粗更清晰',
            '旧版本文件（1.x / 2.0.x / 2.1.0）完整兼容',
          ],
          major: true),
      const _Entry(
          '2.1.0',
          [
            '安全加固：口令校验密钥与加密密钥同用 60 万次 PBKDF2 迭代，离线猜测密码不再有捷径',
            '加密提速：移动端启用平台原生加密，密钥派生与加解密不再占用界面线程',
            '界面字体更粗、更易读（Inter + 思源黑体中英文混排）',
            '开源协议由 MIT 更正为 AGPL-3.0',
            '旧版本文件（1.x / 2.0.0）完整兼容，自动回退到旧校验方式',
          ],
          major: true),
      const _Entry(
          '2.0.0',
          [
            '全新「其它」板块：关于（图标、官网、作者、协议）、捐赠（支付宝收款码）、政策与条款（隐私政策与使用条款）、更新日志',
            '仓库新增开源协议（LICENSE）',
            '大版本里程碑：功能体系趋于完整，主版本号升至 2.0',
          ],
          major: true),
      const _Entry('1.6.0', [
        '可选后量子加密：ML-KEM-768（NIST FIPS 203）收件人密钥',
        '新增「密钥」页：生成 / 导入 / 分享 / 删除 .vctpub 公钥与 .vctkey 私钥',
        '加密页可选择收件人公钥，密码变为可选——双通道（密码或私钥）或仅私钥文件（V3 格式）',
        '解密页支持用 .vctkey + 保护密码解锁',
        '纯 Dart ML-KEM 实现与 Go 标准库交叉验证，内置 KAT 测试向量',
      ]),
      const _Entry('1.5.0', [
        '安全笔记：加密文本生成标准 .VCT 文件，明文不落盘',
        '密码强度指示器',
        '桌面快捷键 Ctrl+1..5 切换页面、Ctrl+L 紧急锁定',
        '移动端结果卡片全宽分享按钮',
      ]),
      const _Entry('1.4.0', [
        'iOS 文件 App 可见性修复：原子写入（临时文件 + 重命名）',
        '移动端分享 / 存储面板',
        '全新应用图标（黑白盾牌）与统一名称 VCTCrypt',
      ]),
      const _Entry('1.3.0', [
        '首次启动引导与帮助中心（FAQ）',
        '批量加密：一次加密多个文件，逐个结果显示',
        '剪贴板自动清除（KeePass 式）',
        '个性化：8 种强调色、起始页偏好',
      ]),
      const _Entry('1.2.0', [
        '密码生成器（CSPRNG + 密码强度估算）',
        '.VCT 文件检查器：无需密码查看头信息',
        '本地使用统计（仅计数，无文件名 / 路径）',
        '紧急锁定：一键清空所有密码输入框',
      ]),
      const _Entry('1.1.0', [
        '伪装分区：第二密码显示无害的伪装文件',
        '胁迫密码：解密时输入即永久粉碎文件',
        '可否认设计：V2 文件始终含全部三个槽位',
        '安全粉碎与自动锁定',
      ]),
      const _Entry('1.0.x', [
        'Flutter 重写（Win32 GUI → Material 3）',
        '五平台 CI 自动构建（Windows / macOS / Linux / Android / iOS）',
        'V1 / CLI 格式字节级兼容',
      ]),
    ];
  }
  return [
    const _Entry(
        '3.0.4',
        [
          'True M3 Expressive navigation bar: 64dp surface-container dock, 56x32 secondary-container active pill, 24dp icons and label below; horizontal centred items on medium windows',
          'Settings selectors rebuilt as M3 standard button groups: language is a vertical selector with primary-filled stadium pill; theme is a horizontal selector of separate surface-container-high pills with icon above label',
          'Notes screen top selector now uses the same M3 Expressive horizontal button group instead of the stock segmented button',
          'Fixed the large blank area above the duress password card: Outlined/Filled buttons no longer force an infinite minimum width inside Rows/Wrap, so the decoy file picker renders correctly',
          'Pure UI update; no crypto, storage or format changes',
        ],
        major: true),
    const _Entry(
        '3.0.3',
        [
          'M3 Expressive floating pill bottom bar with animated active indicator (phone, tablet and typical desktop/web windows); ultra-wide windows keep a floating rounded rail',
          'New expressive selectors in Settings: language select field + bottom sheet, connected button group for theme mode, shape-morphing choice pills for auto-lock/start page/clipboard, animated accent swatches, tonal section headers',
          'Static Noto Sans SC Medium/Bold/Black fonts replace the variable font whose default Thin master made text look thin and washed out on white backgrounds',
          'AI-01/02: one-time advisory when opening a V5 recipient-key container (the key path does not check duress); web store cap raised to 384 MB so 160 MB containers decrypt',
          'AI-03..09: launch args support `--` and skip unknown `-` options, dropped-file read errors are shown, legacy key warnings are keyed per container after parsing, decrypt errors are classified by type, shared UTF-8 truncation, typed CLI `info` errors, inline duress limits in the Encrypt screen',
          'Proactive: web key copies are wiped on clear/dispose/auto-lock, and the post-decrypt advisory uses a captured path instead of a nullable field',
        ],
        major: true),
    const _Entry(
        '3.0.2',
        [
          'Material 3 Expressive-style refresh: emphasised motion curves, fade-through page transitions, pill buttons, 28dp cards, a stronger type hierarchy and new expressive list items',
          'Calmer Encrypt screen: the large VCTCrypt gradient card is gone, replaced by a compact intro row',
          'AH-01: "Clear stored keys" now also turns off the "Remember keys in this browser" switch',
          'AH-03 / 补充-1: recipient keys combined with a duress password are rejected (DURESS_WITHOUT_PASSWORD) by the engine, GUI and CLI',
          'AH-02 / 补充-3: honest notes - duress destruction is a quick 4 KB overwrite, and rewriting the Argon2id parameters inside the allowed range disables the trap and makes the file unreadable',
          '补充-2: Argon2id pinned to the RFC 9106 §5.3 test vector; 补充-4: one-time warning for old kpar 0x03 key containers (unauthenticated display name); 补充-5: encapsulate(pk) always uses CSPRNG randomness, deterministic variant is test-only',
          'AF-01..07 & AG-01/03: legacy V1-V4 write failures report IO_ERROR, web writeBytes enforces the 256 MB total cap with a distinct MEMORY_FULL message, multi-select/drop rejections are shown, changing the decrypt container resets the old result, the i18n gate covers help _p(), CONIN\$/CONOUT\$ reserved, notes screen wipes web copies',
          'AH-04/05/06: CLI info maps errors to stable codes, shared UTF-8 boundary truncation for output names, and `--` / dash-prefixed file paths are accepted',
        ],
        major: true),
    const _Entry(
        '3.0.1',
        [
          'Fresh look: ocean-blue default (purple retired), gradient hero header, refined navigation and soft tab transitions, plus a one-shot "What\'s new" sheet',
          'AF-01: decoy filler now uses a CSPRNG (OS-seeded AES-256-CTR) instead of a 32-bit xorshift PRNG - "no decoy configured" can no longer be detected or forged',
          'AF-11: recipient keys and a decoy partition are mutually exclusive (a private key always opens the real content); rejected by both engine and UI',
          'AF-12: the duress tag is checked before length/flags/version validation, so appending, truncating or flipping a flag still triggers destruction; AF-16: decrypt-side Argon2id capped at 64 MiB / 3 passes',
          'AF-15: shredding the original now also shreds the decoy source; AF-14: panic lock drops selected files and note copies arm the clipboard auto-clear; AF-13: keychain keys refuse to unlock without an available gate',
          'W-10: web keys are session-only by default with an opt-in "Remember keys in this browser" switch and a "Clear stored keys" button; AF-17/18/19: V5 file info, multi-file drag and drop, updated algorithm text',
          'CLI 3.0.1: per-command --help, hidden password prompt by default (or first piped line), fixed Android/Termux output paths, honest --shred caveat for SSD/COW/FUSE',
          'Docs: V5 spec updated (CSPRNG filler, parameter caps, mutual exclusion, duress repeat behaviour) and new docs/AUDIT_IDS.md',
        ],
        major: true),
    const _Entry(
        '3.0.0',
        [
          'Streaming V5 container: 1 MiB AES-256-GCM chunks with the chunk index and header MAC in every AAD - the 64 MB limit is gone and memory use is constant',
          'Argon2id replaces PBKDF2 for password wraps and the duress tag; V5 unifies the V3 hybrid envelope, V4 authenticated header and deniable slots - byte spec in docs/V5_SPEC.md',
          'Multi-recipient: wrap the content key to up to 32 .vctpub keys; any one private key or the password opens the file',
          'Real and decoy bodies have equal length (random filler when no decoy is set) and password decryption always performs three Argon2id derivations with identical work',
          'CLI returns: vctcrypt (Linux/macOS/Windows) shares the core library with the GUI - encrypt, decrypt, keygen, info',
          'System-keychain keys (kpar 0x05): wrapped by a device key in Keychain / Keystore / TPM and unlocked with biometrics',
          'System integration: Windows Explorer context menu, macOS Quick Actions, Android share target, command-line launch arguments',
          'Backward compatible: V1-V4 files open unchanged; the GUI writes V5 by default',
        ],
        major: true),
    const _Entry('2.8.0', [
      'Help & Usage is now fully translated into Vietnamese, French and German (those users used to see Chinese only)',
      'No raw exception text on any path (AE-01): main encrypt, hybrid encrypt, private-key decrypt and note decrypt now return clean error codes',
      'Web picker limits follow the file type (AE-02): 64 MB for files to encrypt, 160 MB for .VCT containers, with a clear message when rejected',
      'No automatic eviction of files a screen still uses (AE-03); every decrypted output is tracked and wiped when the screen closes or resets (AE-04)',
      'Read/write failures report IO_ERROR instead of "corrupt" (AE-07); V3 trailing bytes report TRAILING_DATA (AE-08)',
      'CI actions are pinned to commit SHAs and unzip to a fixed version (AE-05); a missing FLAG_SECURE now fails CI (AE-06)',
      'Notes decrypt as strict UTF-8, so binary files no longer show as mojibake; key file names are valid on Windows (trailing dots, reserved device names)',
    ]),
    const _Entry('2.7.10', [
      'Deniability can no longer be broken without a key (AD-01): new V4 files commit the decoy slot\'s exact length and bytes into the real partition\'s authentication, so trimming/appending the file or flipping any decoy byte makes the real password fail too; older files still open unchanged',
      'Panic lock really locks (AD-02): auto-lock / panic lock now clears the result card, output path and original name, and wipes the in-memory web plaintext',
      'Malformed containers stay quiet (AD-06 / AD-10): out-of-range length fields are reported as CORRUPT instead of raw exception text, and V3 requires the body to end exactly at EOF',
      'Key file names sanitised (AD-05): bidi / zero-width / control characters are stripped and truncation happens on a UTF-8 byte boundary',
      'Web memory is bounded (AD-04): one picked file is capped at 64 MB, the store at 128 MB, and temporary copies are released when the screen closes',
      'Android backup & screenshots (AD-07): allowBackup=false plus FLAG_SECURE',
    ]),
    const _Entry('2.7.9', [
      'Update download trust boundary made explicit (AB-01): the privacy policy now discloses the optional third-party mirror (gh.dpik.top) in all five languages, the mirror hint tells you to verify the SHA-256, and the mirror button only appears when a checksum is shown',
      'Update check can no longer be hung by a slow response (AB-03): the whole response read now has a single overall deadline, not just a per-chunk gap',
      'Mirror URL allow-list tightened (AB-02): it now requires an exact prefix and rejects ".." traversal, matching the page/asset checks',
      'Checksum embedding is idempotent (AB-04): CI rewrites the block when SHA256SUMS.txt changes instead of leaving stale hashes; the SHA-256 label now says "integrity check, not a publisher signature" (AB-05); release notes drop raw table rows / heading markers (AB-08); new tests cover the checksum parser, mirror allow-list and case-sensitive path check (AB-07)',
    ]),
    const _Entry('2.7.8', [
      'Checksum display now actually works (AA-01 / AA-02 / AA-04): the expected SHA-256 is read from the release notes the app already fetched, so it shows on every platform (web included) with no extra request - the "one GET to api.github.com" promise holds again, and the separate SHA256SUMS fetch that redirect/CSP rules blocked is gone',
      'GitHub mirror download (new): if GitHub is slow or blocked, the update dialog offers a gh.dpik.top mirror of the same asset; the mirror host is allow-listed, opened only when you tap it and never contacted by the app itself',
      'Web same-path guard truly fixed (Z-12 follow-up): the comparison is now case-sensitive, matching the case-sensitive in-memory store, so "Foo" and "foo" are no longer rejected as the same file',
      'Release notes keep their line breaks (AA-03); the update URL allow-list resolves ".." and uses exact prefixes (AA-05); the response is read as a size-capped stream so the 1 MiB limit really bounds memory (AA-06); a long paste-repeat is detected beyond 64 characters (Z-10); the web download button disables after a successful download instead of silently failing on a second tap (AA-08)',
    ]),
    const _Entry('2.7.7', [
      'Update-check hardening (audit Z-01 / Z-02 / Z-08): the web dialog no longer offers an Android APK and falls back to the releases page; every URL from the GitHub response is validated against an allow-list before opening; native builds disable HTTP redirects and re-check the response host',
      'Response-text hygiene (Z-04 / NEW-05): the release tag and notes are stripped of bidi / zero-width / control characters and truncated by runes, and the response body is size-capped',
      'Version comparison (Z-03) uses an anchored regex with pre-release ordering; a failed update check (Z-07) now reports whether it was an HTTP, network, parse, size or URL error; a verification I/O error (Z-09) keeps the output - only a definite mismatch deletes it',
      'Vietnamese coverage gate (Z-06): a CI test asserts every English UI string has a Vietnamese translation, so an edited string can no longer silently fall back to English',
      'Name & path guards (Z-10 / Z-11 / Z-12): the strength estimator\'s repeated-unit cap is raised from 32 to 64; an empty key-file name falls back to "key" instead of being rejected; web same-path comparison is case-sensitive again',
      'V1 equal-work verification (NEW-02): a wrong V1 password now does the same PBKDF2 work as a correct one, closing a correct-vs-wrong timing side-channel; web file names are stripped of bidi / zero-width / control characters (NEW-03) and decrypted plaintext is zeroized after download (NEW-04); the offered download shows its expected SHA-256 (NEW-01) when the release publishes a checksum file',
    ]),
    const _Entry('2.7.6', [
      'In-app update check: runs only when you tap it, reads the latest tag from api.github.com, and sends no identifiers; nothing is downloaded or installed automatically',
      'The Chữ Nôm locale is replaced by Vietnamese (quốc ngữ), and the bundled TH-Feon font is gone - builds shrink by about 25 MB and the web first paint gets faster',
      'Security: Y-01 no longer falsely rejects tiny files with shred enabled; Y-04 unifies the name-length cap; Y-19 equal-work V1 verification; Y-03 catches prefix/middle repeats; Y-06 blocks same-path output on encrypt and decrypt; Y-02 always writes V3 flags 0x03; Y-08/Y-18 verify the decoy plaintext and keep the output on I/O errors',
      'Misc: Y-10 no longer loses both copies on a failed write; Y-14 README format table; Y-15 generator strips control characters; Y-16 QR sharing avoids temp files; Y-17 deniability note; Y-20 timing comment; privacy policy and help now disclose the optional update check',
    ]),
    const _Entry('2.7.5', [
      'Security (audit X-01): V3 decryption no longer trusts the plaintext flags byte - the password and KEM channels are both tried unconditionally, so flipping that byte cannot change the outcome or make the file permanently unreadable',
      'Name hygiene (X-02 / X-10): decrypted file names and .vctpub names are stripped of bidi / zero-width / control characters, padded when empty and capped when long, so the UI can no longer render a spoof like "photoexe.jpg"; the recipient dialog now says plainly that the name is not signed - trust the fingerprint',
      'File info (X-03) now shows V3 / V4 instead of mislabelling every modern file as "V1 (classic)"; V4 also shows the deniability note',
      'Shred verification (X-05 / X-06 / X-21): a configured decoy partition is fully decrypted too, and without one the decoy length ratio is checked; the recovered plaintext is compared with the original; a failed check deletes the damaged output and never the original',
      'Misc: the key-password dialog now obeys panic lock (X-04); strength catches "P@ssw0rd1" and "aaaaaaaa1" (N-06 / N-08); 40 bits is correctly shown as about 3.5 years (N-07); the generator never returns a string shorter than the selected classes (X-09); legacy V-key checks do equal work on hit and miss (X-11); web temp names get a 128-bit random suffix (X-12); on-disk temp writes use a random suffix too (X-14); V1-old header length is 127 (X-22); out-of-range name lengths are rejected (X-19); output path equal to input is rejected (X-20)',
    ]),
    const _Entry('2.7.2', [
      'Security (audit C-S-2 / fix-02): before the original is shredded, the new container is now fully re-decrypted layer by layer instead of only checking the header HMAC - a damaged or truncated output is kept and the original is not destroyed',
      'Notes (A-S-1 / A-S-2): auto-lock now also clears the note text being typed and any decrypted note; Save as file asks for confirmation because that copy is plaintext, and the false "never written to disk" wording was corrected',
      'Password strength (A-S-5 / fix-03): one shared estimator for every field - leaked-password blacklist, leet normalisation, repeated units and long keyboard/alphabet runs; a weak key wrap password needs a second confirmation',
      'Cracking-time text (N-01) now uses the honest 10k guesses per second (40 bits is about 3.5 years, not "months"); CI builds are gated on analyze plus tests (E-S-1); the stats "empty" state now includes decrypted bytes (N-04)',
    ]),
    const _Entry('2.7.1', [
      'Security (audit N-01): the decoy / duress / shred counters are now deleted outright instead of merely hidden - on the web they lived in plaintext localStorage, so "duressFired" told an observer that a duress password existed and had been used; older counters are wiped at startup on every platform',
      'Key generation checks the wrap password: a single character class (all digits, all letters or all symbols) now shows a clear warning, since eight digits fall in months',
      'The web CSP now allows blob: in connect-src for drag-and-drop; the other security headers and the offline delivery strategy are unchanged',
    ]),
    const _Entry(
        '2.7.0',
        [
          'Web edition: a full Flutter Web port that keeps the same Material Design 3 interface, with Encrypt, Decrypt, Notes, Keys and Settings pages',
          'Advanced security is back on the web: decoy partition and duress password are available again - a duress hit behaves exactly like a wrong password (only "Wrong password" is shown), with no download and no duress hint',
          'Recipient keys on the web: generate ML-KEM-768 key pairs, download .vctpub / .vctkey, encrypt to a public key and unlock with a private key; the private key stays password-wrapped in localStorage and can be downloaded as a backup',
          'Web security headers: CSP, X-Frame-Options, Referrer-Policy, Permissions-Policy; CanvasKit is self-hosted and no Service Worker is registered; duress shredding stays native-only',
        ],
        major: true),
    const _Entry(
        '2.6.0',
        [
          'Security fixes from the v2.5.0 audit: the V4 header now also authenticates the partition slot, the on-disk version/flags bytes and the duress slot, so swapping real/decoy slots or grafting a duress slot from another file is rejected',
          '[V-03] Before encrypting to a .vctpub the recipient fingerprint is shown and must be confirmed; the private-key container authenticates the embedded key name and refuses wrap passwords shorter than 8 characters',
          '[V-04/V-05] Secure Notes plaintext temp files use a private 0700 directory with a random 128-bit O_EXCL name; encrypted output names are randomized (vct-<32 hex>.VCT), so the original name no longer leaks from a folder listing',
          '[V-06/V-08/V-13/V-16] ML-KEM paths enforce the same size ceilings; passwords count Unicode code points and need at least 8; duress shred I/O no longer scales with file size; bidi and zero-width characters are stripped from decrypted names',
          'Files written by v2.5.0 (V4 layout 0x01) and older still open; new files use layout 0x02',
        ],
        major: true),
    const _Entry(
        '2.5.0',
        [
          'File format moves to V4: header fields (magic, version, flags, length, salt, nonces) are authenticated as AES-GCM AAD - any changed byte is detected instead of silently steering decryption into the wrong branch',
          'Key splitting: one PBKDF2 produces a master key, HKDF derives k1/k2/k3/vk from it - encryption and decryption are ~3x faster while the attacker\'s per-guess cost is unchanged',
          '[H3] Settings no longer shows decoy / duress / shred counters; [H4] the file inspector no longer reveals which unlock channels exist',
          '[M1] Secure Note plaintext temp files are overwritten before deletion; [M5] shred wording now states its real limits on SSD / copy-on-write storage; [M6] public-key fingerprints are 64-bit',
          '[M2] files over 64 MB get a clear message; [M4] decoy / duress / V1 compatibility tests added; [L2/L4/L5] Linux hardening (RELRO, AppImage update info + checksum, no-display message)',
          'Older files (V1 / V2 / V3) still open unchanged; new V4 files cannot be opened by older releases',
        ],
        major: true),
    const _Entry(
        '2.4.0',
        [
          '[H1] Security fix: the file name carried inside the ciphertext is now sanitized (last segment only, ".." and separators stripped, Windows reserved names avoided) with a directory guard - a crafted .VCT can no longer write outside the target folder',
          '[H2] Security fix: when no decoy is set, the filler partition is now sized to the same magnitude as the real one (±20%), so file size no longer reveals whether a decoy or duress password is configured',
          'Desktop now appends " (n)" instead of silently overwriting an existing file',
          'New H1 / H2 acceptance tests; files from older versions open unchanged',
        ],
        major: true),
    const _Entry(
        '2.3.1',
        [
          'The Han-Nom (汉喃) UI and the Han-Nom Policies & Terms were rewritten as genuine Chữ Nôm - Vietnamese grammar and word order, produced through a free translation API rather than a word-for-word Chinese rendering',
          'Privacy Policy and Terms of Use fully re-translated into Han-Nom',
          'Includes the v2.3.0 checksum tool and the five-language policies',
        ],
        major: true),
    const _Entry(
        '2.3.0',
        [
          'New checksum tool: compute SHA-256 / SHA-512 / SHA-3-256 of any file (streamed, so huge files never fill memory) and compare against an expected value to verify integrity',
          'Policies & Terms now available in Français, Deutsch and Han-Nom - full text in all five UI languages',
        ],
        major: true),
    const _Entry(
        '2.2.5',
        [
          'Han-Nom UI rewritten as genuine 汉喃 (Chữ Nôm): Vietnamese grammar and word order (đã / không / của …), not Traditional Chinese',
          'Language picker is now a vertical list - every language name, 汉喃 included, reads in full horizontally',
          'Files from all older versions (1.x / 2.0.x / 2.1.0 / 2.2.1) remain fully supported',
        ],
        major: true),
    const _Entry(
        '2.2.1',
        [
          'New UI languages: Français, Deutsch and Han-Nom (Chữ Nôm) - five UI languages in total',
          'Bundled Tianheng font (TH-Feon) renders Han-Nom and extended CJK glyphs (Ext B-F) completely',
          'Chinese UI text is now two weight steps bolder for a clearer display',
          'Files from all older versions (1.x / 2.0.x / 2.1.0) remain fully supported',
        ],
        major: true),
    const _Entry(
        '2.1.0',
        [
          'Security hardening: the password verification key now uses the same 600K PBKDF2 iterations as the encryption keys, so offline password guessing is no easier than attacking the files themselves',
          'Faster encryption: platform-native crypto on mobile moves key derivation and bulk encryption off the UI thread',
          'Bolder, clearer typography (Inter + Noto Sans SC mixed Latin/CJK text)',
          'License corrected from MIT to AGPL-3.0',
          'Files created by older versions (1.x / 2.0.0) remain fully compatible via automatic legacy fallback',
        ],
        major: true),
    const _Entry(
        '2.0.0',
        [
          'New "Other" section: About (icon, website, author, license), Donate (Alipay QR), Policies & Terms (privacy policy and terms of use), Changelog',
          'License (LICENSE) added to the repository',
          'Major milestone: the feature set is complete; version bumped to 2.0',
        ],
        major: true),
    const _Entry('1.6.0', [
      'Optional post-quantum encryption: ML-KEM-768 (NIST FIPS 203) recipient keys',
      'New Keys tab: generate / import / share / delete .vctpub public and .vctkey private keys',
      'Encrypt tab can pick a recipient public key, making the password optional - dual-channel (password OR key) or key-only files (V3 format)',
      'Decrypt tab unlocks recipient-encrypted files with .vctkey + its protection password',
      'Pure-Dart ML-KEM cross-validated against Go\'s standard library with checked-in KAT vectors',
    ]),
    const _Entry('1.5.0', [
      'Secure Notes: text encrypted into a standard .VCT file, plaintext never touches disk',
      'Password strength meter',
      'Desktop shortcuts Ctrl+1..5 (tabs) and Ctrl+L (panic lock)',
      'Full-width share button on mobile result cards',
    ]),
    const _Entry('1.4.0', [
      'iOS Files app visibility fix: atomic writes (temp file + rename)',
      'Share / save sheet on mobile',
      'New app icon (black shield on white) and unified name VCTCrypt',
    ]),
    const _Entry('1.3.0', [
      'Onboarding guide and help center (FAQ)',
      'Batch encryption with per-file results',
      'KeePass-style clipboard auto-clear',
      'Personalization: 8 accent colors, start page preference',
    ]),
    const _Entry('1.2.0', [
      'Password generator (CSPRNG + strength estimation)',
      'Passwordless .VCT file inspector',
      'Local usage statistics (counts only, no names / paths)',
      'Panic lock: wipe every password field at once',
    ]),
    const _Entry('1.1.0', [
      'Decoy partition: a second password reveals an innocent decoy file',
      'Duress password: entering it during decryption permanently shreds the file',
      'Deniable by design: every V2 file always contains all three slots',
      'Secure shred and auto-lock',
    ]),
    const _Entry('1.0.x', [
      'Flutter rewrite (Win32 GUI → Material 3)',
      'Five-platform CI builds (Windows / macOS / Linux / Android / iOS)',
      'Byte-compatible with V1 / CLI format',
    ]),
  ];
}
