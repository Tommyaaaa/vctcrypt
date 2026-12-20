/// VCTCrypt - Help & Usage screen (v1.3.0)
/// Expandable FAQ-style documentation for every feature.
///
/// v2.8.0: the content used to be English-or-Chinese only, so French,
/// German and Vietnamese users always got Chinese. Every title, body and
/// banner is now selected per [AppLanguage].

import 'package:flutter/material.dart';

import '../i18n/strings.dart';
import '../main.dart';

String _p(AppLanguage lang, String en, String zh, String fr, String de,
    String vi) {
  switch (lang) {
    case AppLanguage.english:
      return en;
    case AppLanguage.chinese:
      return zh;
    case AppLanguage.french:
      return fr;
    case AppLanguage.german:
      return de;
    case AppLanguage.vietnamese:
      return vi;
  }
}

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = VCTCryptApp.of(context).strings;
    final lang = strings.lang;
    final entries = _entries(lang);

    return Scaffold(
      appBar: AppBar(title: Text(strings.helpTitle)),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          // Local-only banner
          Card(
            color: theme.colorScheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    Icons.shield_outlined,
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _p(
                        lang,
                        'All encryption and decryption runs locally on this device. VCTCrypt never touches the network.',
                        '所有加解密均在本地完成，VCTCrypt 从不联网。',
                        "Tout le chiffrement et le déchiffrement se fait localement sur cet appareil. VCTCrypt ne touche jamais au réseau.",
                        'Alle Ver- und Entschlüsselung erfolgt lokal auf diesem Gerät. VCTCrypt greift nie auf das Netzwerk zu.',
                        'Mọi mã hóa và giải mã đều chạy cục bộ trên thiết bị này. VCTCrypt không bao giờ truy cập mạng.',
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          for (final e in entries)
            Card(
              margin: const EdgeInsets.symmetric(vertical: 6),
              clipBehavior: Clip.antiAlias,
              child: Theme(
                data: theme.copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  leading: Icon(e.icon, color: theme.colorScheme.primary),
                  title: Text(
                    e.title,
                    style: theme.textTheme.titleSmall,
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        e.body,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.5,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  List<_HelpEntry> _entries(AppLanguage lang) {
    return [
      _HelpEntry(
        Icons.rocket_launch_outlined,
        _p(lang, 'Quick start', '快速上手', 'Démarrage rapide', 'Schnellstart',
            'Bắt đầu nhanh'),
        _p(
          lang,
          '1. On the Encrypt tab, pick one or more files.\n'
              '2. Enter a password (tip: the dice button generates a strong one).\n'
              '3. Tap Encrypt - a .VCT file appears next to the original.\n\n'
              'Decrypting works the same way on the Decrypt tab. On desktop you can also drag and drop files onto the card.',
          '1. 在“加密”页选择一个或多个文件。\n'
              '2. 输入密码（提示：点骰子按钮可生成强密码）。\n'
              '3. 点击加密，原文件旁会生成 .VCT 文件。\n\n'
              '解密在“解密”页操作，方式相同。桌面端还支持把文件拖放到卡片上。',
          "1. Dans l'onglet Chiffrer, sélectionnez un ou plusieurs fichiers.\n"
              '2. Saisissez un mot de passe (astuce : le bouton dé génère un mot de passe fort).\n'
              '3. Appuyez sur Chiffrer - un fichier .VCT apparaît à côté de l’original.\n\n'
              'Le déchiffrement fonctionne de la même manière dans l’onglet Déchiffrer. Sur ordinateur, vous pouvez aussi glisser-déposer des fichiers sur la carte.',
          '1. Wählen Sie im Tab Verschlüsseln eine oder mehrere Dateien.\n'
              '2. Geben Sie ein Passwort ein (Tipp: die Würfelschaltfläche erzeugt ein starkes).\n'
              '3. Tippen Sie auf Verschlüsseln - neben dem Original entsteht eine .VCT-Datei.\n\n'
              'Entschlüsseln funktioniert genauso im Tab Entschlüsseln. Unter Windows, macOS und Linux können Sie Dateien auch auf die Karte ziehen.',
          '1. Trong tab Mã hóa, chọn một hoặc nhiều tệp.\n'
              '2. Nhập mật khẩu (mẹo: nút xúc xắc tạo mật khẩu mạnh).\n'
              '3. Nhấn Mã hóa - tệp .VCT xuất hiện cạnh tệp gốc.\n\n'
              'Giải mã thực hiện tương tự trong tab Giải mã. Trên máy tính còn có thể kéo thả tệp vào thẻ.',
        ),
      ),
      _HelpEntry(
        Icons.note_outlined,
        _p(lang, 'Secure Notes', '安全笔记', 'Notes sécurisées', 'Sichere Notizen',
            'Ghi chú bảo mật'),
        _p(
          lang,
          'The Notes tab encrypts text directly into a .VCT file - no need to create a text file first. Notes are standard .VCT files, fully compatible with the Encrypt/Decrypt tabs, the desktop apps and all VCTCrypt versions.\n\n'
              'When you decrypt a note, the text is held in memory while the screen is unlocked. It only reaches disk if you explicitly choose Save as file - that copy is plaintext, so confirm the dialog and store it somewhere you accept. Copy and share send it wherever you point them.',
          '“笔记”页可将文本直接加密为 .VCT 文件，无需先创建文本文件。笔记是标准 .VCT 文件，与加密/解密页、桌面端及所有 VCTCrypt 版本完全兼容。\n\n'
              '解密笔记时，文本在屏幕解锁期间只保留在内存中。只有你主动选择“另存为文件”时才会写入磁盘——该副本是明文，请确认对话框并存放在你能接受的位置。复制与分享则会送往你指定的去处。',
          "L'onglet Notes chiffre du texte directement dans un fichier .VCT, sans créer de fichier texte au préalable. Les notes sont des .VCT standard, compatibles avec les onglets Chiffrer/Déchiffrer, les applications de bureau et toutes les versions de VCTCrypt.\n\n"
              "Lors du déchiffrement, le texte reste en mémoire tant que l'écran est déverrouillé. Il n'atteint le disque que si vous choisissez explicitement Enregistrer comme fichier - cette copie est en clair, confirmez la boîte de dialogue et stockez-la où vous l'acceptez. Copier et Partager l'envoient là où vous l'indiquez.",
          'Der Tab Notizen verschlüsselt Text direkt in eine .VCT-Datei - ohne vorher eine Textdatei zu erstellen. Notizen sind normale .VCT-Dateien und vollständig kompatibel mit den Tabs Verschlüsseln/Entschlüsseln, den Desktop-Apps und allen VCTCrypt-Versionen.\n\n'
              'Beim Entschlüsseln bleibt der Text im Speicher, solange der Bildschirm entsperrt ist. Er gelangt nur auf die Festplatte, wenn Sie ausdrücklich Als Datei speichern wählen - diese Kopie ist Klartext; bestätigen Sie den Dialog und speichern Sie sie an einem Ort, der für Sie in Ordnung ist. Kopieren und Teilen senden ihn dorthin, wohin Sie es richten.',
          'Tab Ghi chú mã hóa văn bản trực tiếp thành tệp .VCT - không cần tạo tệp văn bản trước. Ghi chú là tệp .VCT chuẩn, tương thích hoàn toàn với các tab Mã hóa/Giải mã, ứng dụng máy tính và mọi phiên bản VCTCrypt.\n\n'
              'Khi giải mã, văn bản chỉ nằm trong bộ nhớ trong lúc màn hình mở khóa. Nó chỉ ghi ra đĩa khi bạn chủ động chọn Lưu thành tệp - bản sao đó là văn bản rõ, hãy xác nhận hộp thoại và lưu ở nơi bạn chấp nhận. Sao chép và Chia sẻ sẽ gửi nó đến nơi bạn chỉ định.',
        ),
      ),
      _HelpEntry(
        Icons.speed,
        _p(lang, 'Password strength meter', '密码强度指示条',
            'Indicateur de force', 'Passwortstärke', 'Đo độ mạnh mật khẩu'),
        _p(
          lang,
          'Every password field now shows a live strength meter that combines the character pool and the length, not just the length.\n\n'
              'Rough guide: Weak < 40 bits, Fair < 60, Good < 80, Strong 80+. For files that matter, aim for Good or better - or just use the generator.',
          '所有密码框下方现在都有实时强度指示条，综合字符池大小与长度评估，而不只看长度。\n\n'
              '大致标准：弱 < 40 位，一般 < 60 位，良好 < 80 位，强 80 位以上。重要文件建议达到“良好”以上，或直接使用密码生成器。',
          "Chaque champ de mot de passe affiche un indicateur de force en direct qui combine la taille du jeu de caractères et la longueur, pas seulement la longueur.\n\n"
              'Repère approximatif : Faible < 40 bits, Moyen < 60, Bon < 80, Fort 80+. Pour les fichiers importants, visez Bon ou mieux - ou utilisez le générateur.',
          'Jedes Passwortfeld zeigt eine Live-Stärkeanzeige, die Zeichenvorrat und Länge kombiniert - nicht nur die Länge.\n\n'
              'Grobe Richtwerte: Schwach < 40 Bit, Mittel < 60, Gut < 80, Stark 80+. Für wichtige Dateien Gut oder besser anstreben - oder einfach den Generator nutzen.',
          'Mọi trường mật khẩu hiển thị thanh đo độ mạnh trực tiếp, kết hợp kích thước bộ ký tự và độ dài, không chỉ độ dài.\n\n'
              'Tham chiếu: Yếu < 40 bit, Trung bình < 60, Tốt < 80, Mạnh 80+. Với tệp quan trọng, hãy đạt Tốt trở lên - hoặc dùng trình tạo.',
        ),
      ),
      _HelpEntry(
        Icons.keyboard,
        _p(lang, 'Desktop shortcuts', '桌面端快捷键', 'Raccourcis bureau',
            'Desktop-Tastenkürzel', 'Phím tắt máy tính'),
        _p(
          lang,
          'On Windows, macOS and Linux:\n\n'
              'Ctrl+1 / 2 / 3 / 4 (macOS: Cmd+1..4): jump to Encrypt / Decrypt / Notes / Settings\n'
              'Ctrl+L (macOS: Cmd+L): panic lock - instantly wipes every password field in the app.\n\n'
              'The same panic lock is available on mobile via the shield button in the toolbar.',
          'Windows、macOS 与 Linux 通用：\n\n'
              'Ctrl+1 / 2 / 3 / 4（macOS 为 Cmd+1..4）：切换到 加密 / 解密 / 笔记 / 设置\n'
              'Ctrl+L（macOS 为 Cmd+L）：紧急锁定——立即清空全应用的密码输入框。\n\n'
              '移动端可通过顶栏的盾牌按钮使用同样的紧急锁定。',
          "Sous Windows, macOS et Linux :\n\n"
              'Ctrl+1 / 2 / 3 / 4 (macOS : Cmd+1..4) : aller à Chiffrer / Déchiffrer / Notes / Paramètres\n'
              "Ctrl+L (macOS : Cmd+L) : verrouillage d'urgence - efface instantanément tous les champs de mot de passe de l'application.\n\n"
              'Le même verrouillage est disponible sur mobile via le bouclier de la barre d’outils.',
          'Unter Windows, macOS und Linux:\n\n'
              'Strg+1 / 2 / 3 / 4 (macOS: Cmd+1..4): zu Verschlüsseln / Entschlüsseln / Notizen / Einstellungen\n'
              'Strg+L (macOS: Cmd+L): Panik-Sperre - löscht sofort alle Passwortfelder der App.\n\n'
              'Dieselbe Sperre gibt es auf Mobilgeräten über die Schild-Schaltfläche.',
          'Trên Windows, macOS và Linux:\n\n'
              'Ctrl+1 / 2 / 3 / 4 (macOS: Cmd+1..4): chuyển đến Mã hóa / Giải mã / Ghi chú / Cài đặt\n'
              'Ctrl+L (macOS: Cmd+L): khóa hoảng loạn - xóa ngay mọi trường mật khẩu trong ứng dụng.\n\n'
              'Trên di động dùng nút khiên trên thanh công cụ.',
        ),
      ),
      _HelpEntry(
        Icons.theater_comedy,
        _p(lang, 'Decoy partition', '伪装分区', 'Partition leurre',
            'Täusch-Partition', 'Phân vùng mồi'),
        _p(
          lang,
          'When encrypting, open Advanced Security Options and set a decoy password plus a decoy file.\n\n'
              'Anyone who enters the decoy password during decryption gets the decoy file - with exactly the same success message and timing as the real one. The real content stays hidden.\n\n'
              'Pick a decoy file that looks plausible for your situation.',
          '加密时展开“高级安全选项”，设置伪装密码并选择一个伪装文件。\n\n'
              '解密时输入伪装密码，只会解出伪装文件——成功提示与耗时和真文件完全一致，真实内容仍然隐藏。\n\n'
              '建议选择一个“看起来合理”的文件作为伪装。',
          "Lors du chiffrement, ouvrez Options de sécurité avancées et définissez un mot de passe leurre ainsi qu'un fichier leurre.\n\n"
              'Quiconque saisit le mot de passe leurre obtient le fichier leurre - avec exactement le même message de succès et le même temps que le vrai. Le contenu réel reste caché.\n\n'
              'Choisissez un fichier leurre plausible pour votre situation.',
          'Öffnen Sie beim Verschlüsseln die Erweiterten Sicherheitsoptionen und legen Sie ein Täusch-Passwort plus Täusch-Datei fest.\n\n'
              'Wer das Täusch-Passwort eingibt, erhält die Täusch-Datei - mit exakt derselben Erfolgsmeldung und Dauer wie beim echten. Der echte Inhalt bleibt verborgen.\n\n'
              'Wählen Sie eine für Ihre Situation plausible Täusch-Datei.',
          'Khi mã hóa, mở Tùy chọn bảo mật nâng cao và đặt mật khẩu mồi cùng tệp mồi.\n\n'
              'Ai nhập mật khẩu mồi sẽ nhận tệp mồi - với thông báo thành công và thời gian y hệt như tệp thật. Nội dung thật vẫn ẩn.\n\n'
              'Hãy chọn tệp mồi trông hợp lý với hoàn cảnh của bạn.',
        ),
      ),
      _HelpEntry(
        Icons.local_fire_department,
        _p(lang, 'Duress password', '胁迫密码', 'Mot de passe de contrainte',
            'Zwangs-Passwort', 'Mật khẩu cưỡng bức'),
        _p(
          lang,
          'If you may be forced to hand over a password, arm a duress password in advance.\n\n'
              'Entering it during decryption PERMANENTLY DESTROYS the .VCT file. The app then behaves exactly as if the password had been wrong - an attacker cannot tell the trap was triggered.\n\n'
              'This is irreversible: the file cannot be recovered afterwards, even with the correct password.',
          '如果你可能被强迫交出密码，可预先设置胁迫密码。\n\n'
              '解密时输入胁迫密码，.VCT 文件将被永久销毁。此后应用的表现与“密码错误”完全一致，攻击者无法察觉陷阱已被触发。\n\n'
              '此操作不可逆：即使之后拿到正确密码，文件也无法恢复。',
          "Si vous risquez d'être contraint de remettre un mot de passe, armez à l'avance un mot de passe de contrainte.\n\n"
              "Le saisir pendant le déchiffrement DÉTRUIT DÉFINITIVEMENT le fichier .VCT. L'application se comporte alors exactement comme si le mot de passe était faux - un attaquant ne peut pas savoir que le piège s'est déclenché.\n\n"
              "C'est irréversible : le fichier ne pourra plus être récupéré, même avec le bon mot de passe.",
          'Wenn Sie gezwungen werden könnten, ein Passwort herauszugeben, legen Sie vorab ein Zwangs-Passwort fest.\n\n'
              'Seine Eingabe beim Entschlüsseln VERNICHTET die .VCT-Datei DAUERHAFT. Die App verhält sich danach genau wie bei einem falschen Passwort - ein Angreifer kann nicht erkennen, dass die Falle ausgelöst wurde.\n\n'
              'Das ist unwiderruflich: Die Datei ist danach nicht mehr wiederherstellbar, auch nicht mit dem richtigen Passwort.',
          'Nếu có thể bị ép giao mật khẩu, hãy đặt trước mật khẩu cưỡng bức.\n\n'
              'Nhập nó khi giải mã sẽ PHÁ HỦY VĨNH VIỄN tệp .VCT. Ứng dụng sau đó hành xử y như mật khẩu sai - kẻ tấn công không thể biết bẫy đã kích hoạt.\n\n'
              'Không thể đảo ngược: tệp không thể khôi phục, kể cả với mật khẩu đúng.',
        ),
      ),
      _HelpEntry(
        Icons.delete_forever_outlined,
        _p(lang, 'Secure shred', '安全擦除', 'Écrasement sécurisé',
            'Sicheres Überschreiben', 'Xóa an toàn'),
        _p(
          lang,
          'Enable "Shred original after encryption" to overwrite the original file with one pass of random data, then delete it, so undelete tools find nothing useful.\n\n'
              'Honest limits: on SSDs, snapshots and copy-on-write filesystems the overwrite cannot be guaranteed to reach the original physical blocks - encryption is the real protection.\n\n'
              'Shredding only runs after the encrypted output has been verified - if encryption fails, your original stays intact.',
          '开启“加密后安全擦除原文件”，会用随机数据单遍覆写原文件后再删除，恢复工具只能看到噪声。\n\n'
              '诚实的边界：在 SSD、快照与写时复制文件系统上，无法保证覆写到原始物理块——真正的保护是加密本身。\n\n'
              '只有加密产物校验通过后才会执行擦除；若加密失败，原文件保持原样。',
          'Activez « Écraser l’original après chiffrement » pour écraser le fichier d’origine avec une passe de données aléatoires, puis le supprimer, afin que les outils de récupération ne trouvent rien d’utile.\n\n'
              'Limites honnêtes : sur SSD, instantanés et systèmes copy-on-write, l’écrasement ne peut pas garantir d’atteindre les blocs physiques d’origine - le chiffrement est la vraie protection.\n\n'
              'L’écrasement n’a lieu qu’après vérification de la sortie chiffrée - en cas d’échec, votre original reste intact.',
          'Aktivieren Sie Original nach dem Verschlüsseln überschreiben, um die Originaldatei mit einer Runde Zufallsdaten zu überschreiben und dann zu löschen, sodass Wiederherstellungstools nichts Brauchbares finden.\n\n'
              'Ehrliche Grenzen: Auf SSDs, Snapshots und Copy-on-Write-Dateisystemen kann das Überschreiben die ursprünglichen physischen Blöcke nicht garantieren - der Schutz ist die Verschlüsselung selbst.\n\n'
              'Überschrieben wird erst, nachdem die verschlüsselte Ausgabe geprüft wurde - schlägt die Verschlüsselung fehl, bleibt Ihr Original erhalten.',
          'Bật Xóa an toàn tệp gốc sau khi mã hóa để ghi đè tệp gốc bằng một lượt dữ liệu ngẫu nhiên rồi xóa, khiến công cụ khôi phục không tìm thấy gì hữu ích.\n\n'
              'Giới hạn trung thực: trên SSD, snapshot và hệ thống copy-on-write, không thể đảm bảo ghi đè tới các khối vật lý gốc - mã hóa mới là bảo vệ thật sự.\n\n'
              'Chỉ xóa sau khi đầu ra mã hóa đã được kiểm chứng - nếu mã hóa thất bại, tệp gốc vẫn nguyên.',
        ),
      ),
      _HelpEntry(
        Icons.timer_outlined,
        _p(lang, 'Auto-lock & panic lock', '自动锁定与紧急锁定',
            'Verrouillage auto et d’urgence', 'Auto- und Panik-Sperre',
            'Tự khóa và khóa hoảng loạn'),
        _p(
          lang,
          'Auto-lock (Settings → Security) clears every entered password after a period of inactivity: 1, 5, 10 or 30 minutes, or off.\n\n'
              'Need to clear everything RIGHT NOW? Tap the shield button in the toolbar of the Encrypt or Decrypt screen - the panic lock wipes all password fields app-wide instantly and also clears any decrypted result from those screens.',
          '自动锁定（设置 → 安全）在空闲一段时间后自动清空所有已输入的密码：1 / 5 / 10 / 30 分钟可选，也可关闭。\n\n'
              '需要立即清空？点加密或解密页顶栏的盾牌按钮——紧急锁定会瞬间清空全应用的密码输入框，并同时清除这两个页面上已解密的结果。',
          "Le verrouillage automatique (Paramètres → Sécurité) efface tous les mots de passe saisis après une période d'inactivité : 1, 5, 10 ou 30 minutes, ou désactivé.\n\n"
              "Besoin de tout effacer TOUT DE SUITE ? Appuyez sur le bouclier dans la barre d'outils des écrans Chiffrer ou Déchiffrer - le verrouillage d'urgence efface instantanément tous les champs et les résultats déchiffrés de ces écrans.",
          'Die automatische Sperre (Einstellungen → Sicherheit) löscht alle eingegebenen Passwörter nach einer Ruhepause: 1, 5, 10 oder 30 Minuten, oder aus.\n\n'
              'Alles SOFORT löschen? Tippen Sie auf das Schild in der Symbolleiste von Verschlüsseln oder Entschlüsseln - die Panik-Sperre löscht sofort alle Passwortfelder und die entschlüsselten Ergebnisse dieser Bildschirme.',
          'Tự khóa (Cài đặt → Bảo mật) xóa mọi mật khẩu đã nhập sau một khoảng không hoạt động: 1, 5, 10 hoặc 30 phút, hoặc tắt.\n\n'
              'Cần xóa NGAY? Nhấn nút khiên trên thanh công cụ của màn hình Mã hóa hoặc Giải mã - khóa hoảng loạn xóa ngay mọi trường mật khẩu và cả kết quả đã giải mã trên các màn hình đó.',
        ),
      ),
      _HelpEntry(
        Icons.casino_outlined,
        _p(lang, 'Password generator', '密码生成器', 'Générateur de mots de passe',
            'Passwortgenerator', 'Trình tạo mật khẩu'),
        _p(
          lang,
          'The dice button next to each password field opens the generator: 8-64 characters, four character classes, optional exclusion of look-alike characters (0O1lI).\n\n'
              'The strength meter estimates how hard the password is to guess - aim for "Strong" (90+ bits) for anything important.\n\n'
              'Copied passwords can be wiped from the clipboard automatically (Settings → Personalization → Clipboard auto-clear).\n\n'
              'How the wipe works: the countdown timer runs inside the VCTCrypt process. It is honest engineering, so know its limits - if you force-quit the app or the system kills it before the timer fires, the wipe never happens and the clipboard keeps the password until something else overwrites it.\n\n'
              'Exposure reality check: on Android 10+ apps cannot read the clipboard while in the background, so only apps you deliberately open could see it; on iOS any app you open can read it, but iOS 14+ shows a banner whenever an app reads the pasteboard. Safest habit: paste right away, then open VCTCrypt and copy any single character (or use panic lock) to overwrite it.',
          '密码框旁的骰子按钮打开生成器：8-64 位长度、四类字符、可选排除易混淆字符（0O1lI）。\n\n'
              '强度估算条会显示密码被猜中的难度——重要文件建议达到“强”（90 位以上）。\n\n'
              '复制的密码可自动从剪贴板清除（设置 → 个性化 → 剪贴板自动清除）。\n\n'
              '清除的原理：倒计时定时器运行在 VCTCrypt 进程内。这是诚实的工程实现，所以要知道它的边界——如果你在定时器触发前强杀应用或系统回收了进程，清除不会发生，剪贴板会一直保留密码，直到被其他内容覆盖。\n\n'
              '实际风险评估：Android 10+ 上应用在后台无法读取剪贴板，只有你主动打开的 App 才可能看到；iOS 上任何打开的 App 都能读，但 iOS 14+ 会在 App 读取剪贴板时弹横幅提示。最安全的习惯：复制后立即粘贴使用，然后回到 VCTCrypt 随便复制一个字符（或用紧急锁定）把它覆盖掉。',
          "Le bouton dé à côté de chaque champ ouvre le générateur : 8 à 64 caractères, quatre classes, exclusion optionnelle des caractères ambigus (0O1lI).\n\n"
              "L'indicateur estime la difficulté à deviner - visez « Fort » (90+ bits) pour tout ce qui compte.\n\n"
              'Les mots de passe copiés peuvent être effacés automatiquement du presse-papiers (Paramètres → Personnalisation → Effacement auto).\n\n'
              'Comment cela marche : le compte à rebours tourne dans le processus VCTCrypt. C’est de l’ingénierie honnête, donc connaissez ses limites - si vous forcez la fermeture avant, l’effacement n’a pas lieu et le presse-papiers garde le mot de passe.\n\n'
              "Réalité de l'exposition : sous Android 10+, les applis en arrière-plan ne peuvent pas lire le presse-papiers ; sous iOS, toute app ouverte peut le lire, mais iOS 14+ affiche une bannière. Le plus sûr : coller tout de suite, puis copier un caractère quelconque dans VCTCrypt (ou verrouiller) pour l'écraser.",
          'Die Würfelschaltfläche neben jedem Passwortfeld öffnet den Generator: 8-64 Zeichen, vier Zeichenklassen, optional ohne ähnliche Zeichen (0O1lI).\n\n'
              'Die Stärkeanzeige schätzt, wie schwer das Passwort zu erraten ist - für Wichtiges Stark (90+ Bit) anstreben.\n\n'
              'Kopierte Passwörter können automatisch aus der Zwischenablage gelöscht werden (Einstellungen → Personalisierung → Automatisch löschen).\n\n'
              'So funktioniert es: Der Countdown läuft im VCTCrypt-Prozess. Das ist ehrliche Technik, kennen Sie die Grenzen - beenden Sie die App vorher hart, wird nicht gelöscht und das Passwort bleibt in der Zwischenablage.\n\n'
              'Realitätscheck: Unter Android 10+ können Apps im Hintergrund die Zwischenablage nicht lesen; unter iOS kann jede geöffnete App sie lesen, aber iOS 14+ zeigt ein Banner. Am sichersten: sofort einfügen, dann in VCTCrypt ein beliebiges Zeichen kopieren (oder die Sperre nutzen), um es zu überschreiben.',
          'Nút xúc xắc cạnh mỗi trường mở trình tạo: 8-64 ký tự, bốn nhóm ký tự, tùy chọn loại bỏ ký tự dễ nhầm (0O1lI).\n\n'
              'Thanh đo ước lượng độ khó đoán - với việc quan trọng hãy đạt Mạnh (90+ bit).\n\n'
              'Mật khẩu đã sao chép có thể tự xóa khỏi clipboard (Cài đặt → Cá nhân hóa → Tự xóa clipboard).\n\n'
              'Cách hoạt động: bộ đếm chạy trong tiến trình VCTCrypt. Đây là kỹ thuật trung thực, hãy biết giới hạn - nếu bạn buộc đóng ứng dụng trước khi hết giờ, việc xóa không xảy ra và clipboard vẫn giữ mật khẩu.\n\n'
              'Thực tế: trên Android 10+, ứng dụng nền không đọc được clipboard; trên iOS mọi ứng dụng bạn mở đều đọc được, nhưng iOS 14+ hiện banner. Thói quen an toàn nhất: dán ngay, rồi mở VCTCrypt sao chép một ký tự bất kỳ (hoặc khóa) để ghi đè.',
        ),
      ),
      _HelpEntry(
        Icons.info_outline,
        _p(lang, 'File inspector', '文件检查器', 'Inspecteur de fichier',
            'Datei-Inspektor', 'Trình kiểm tra tệp'),
        _p(
          lang,
          'After selecting a .VCT file on the Decrypt tab, tap "File Info" to read its header metadata without any password: format version, sizes, header length, cipher and modification time.\n\n'
              'The inspector only exposes format-level facts. V4 files always contain all three slots, so it can never reveal whether a decoy or duress password is set. The real payload length is shown by design (see the README security notes).',
          '在解密页选中 .VCT 文件后，点“文件信息”即可无需密码读取头部元数据：格式版本、大小、头部长度、算法与修改时间。\n\n'
              '检查器只展示格式级信息。V4 文件始终包含全部三个分区，因此永远无法判断是否设置了伪装或胁迫密码。真实负载长度按设计会显示（见 README 安全说明）。',
          "Après avoir choisi un fichier .VCT dans l'onglet Déchiffrer, appuyez sur Infos fichier pour lire ses métadonnées d'en-tête sans mot de passe : version de format, tailles, longueur d'en-tête, chiffrement et date de modification.\n\n"
              "L'inspecteur n'expose que des faits de format. Les fichiers V4 contiennent toujours les trois emplacements, il ne peut donc jamais révéler si un leurre ou un mot de passe de contrainte existe. La longueur réelle est affichée par conception (voir les notes de sécurité du README).",
          'Nach Auswahl einer .VCT-Datei im Tab Entschlüsseln zeigt Datei-Info die Kopf-Metadaten ohne Passwort: Formatversion, Größen, Kopflänge, Verfahren und Änderungszeit.\n\n'
              'Der Inspektor zeigt nur Formatfakten. V4-Dateien enthalten immer alle drei Slots, daher kann er nie verraten, ob ein Täusch- oder Zwangs-Passwort gesetzt ist. Die echte Nutzlastlänge wird bewusst angezeigt (siehe Sicherheitshinweise im README).',
          'Sau khi chọn tệp .VCT trong tab Giải mã, nhấn Thông tin tệp để đọc siêu dữ liệu phần đầu mà không cần mật khẩu: phiên bản định dạng, kích thước, độ dài phần đầu, thuật toán và thời gian sửa.\n\n'
              'Trình kiểm tra chỉ hiển thị thông tin định dạng. Tệp V4 luôn có đủ ba vị trí nên không thể cho biết có mật khẩu mồi hay cưỡng bức hay không. Độ dài nội dung thật được hiển thị theo thiết kế (xem ghi chú bảo mật trong README).',
        ),
      ),
      _HelpEntry(
        Icons.library_add_outlined,
        _p(lang, 'Batch encryption', '批量加密', 'Chiffrement par lot',
            'Stapelverschlüsselung', 'Mã hóa hàng loạt'),
        _p(
          lang,
          'Select multiple files at once on the Encrypt tab. All of them are encrypted sequentially with the same password; the result card shows per-file outcomes and the total size.\n\n'
              'The decoy partition is unavailable in batch mode - encrypt files one by one if you need one. Duress passwords and shredding work normally.\n\n'
              'If some files fail, your password is kept so you can retry.',
          '在加密页可一次选择多个文件，全部按同一密码依次加密；结果卡片会显示每个文件的结果与总大小。\n\n'
              '批量模式不支持伪装分区——如需伪装请逐个加密。胁迫密码与安全擦除可正常使用。\n\n'
              '如有失败文件，密码会保留以便重试。',
          "Sélectionnez plusieurs fichiers dans l'onglet Chiffrer. Tous sont chiffrés séquentiellement avec le même mot de passe ; la carte de résultat montre le résultat par fichier et la taille totale.\n\n"
              "La partition leurre n'est pas disponible en mode lot - chiffrez un par un si nécessaire. Les mots de passe de contrainte et l'écrasement fonctionnent normalement.\n\n"
              'En cas d’échec partiel, le mot de passe est conservé pour réessayer.',
          'Wählen Sie im Tab Verschlüsseln mehrere Dateien. Alle werden nacheinander mit demselben Passwort verschlüsselt; die Ergebniskarte zeigt jedes Ergebnis und die Gesamtgröße.\n\n'
              'Die Täusch-Partition ist im Stapelmodus nicht verfügbar - verschlüsseln Sie bei Bedarf einzeln. Zwangs-Passwörter und Überschreiben funktionieren normal.\n\n'
              'Schlagen Dateien fehl, bleibt das Passwort für einen neuen Versuch erhalten.',
          'Chọn nhiều tệp trong tab Mã hóa. Tất cả được mã hóa tuần tự với cùng mật khẩu; thẻ kết quả hiển thị kết quả từng tệp và tổng dung lượng.\n\n'
              'Phân vùng mồi không khả dụng ở chế độ hàng loạt - hãy mã hóa từng tệp nếu cần. Mật khẩu cưỡng bức và xóa an toàn vẫn hoạt động.\n\n'
              'Nếu một số tệp thất bại, mật khẩu được giữ để thử lại.',
        ),
      ),
      _HelpEntry(
        Icons.vpn_key_outlined,
        _p(lang, 'Recipient keys (ML-KEM-768)', '收件人密钥（ML-KEM-768）',
            'Clés destinataire (ML-KEM-768)', 'Empfänger-Schlüssel (ML-KEM-768)',
            'Khóa người nhận (ML-KEM-768)'),
        _p(
          lang,
          'v1.6.0 adds optional post-quantum encryption. On the Keys tab you can generate a key pair: a .vctpub PUBLIC key to share freely, and a .vctkey PRIVATE key stored password-protected.\n\n'
              'To encrypt TO someone: on the Encrypt tab, expand "Encrypt to a Public Key", choose their .vctpub and switch the option on. The password becomes optional - leave it empty for a key-only file, or set one for a dual-channel file (opens with EITHER the password OR the private key).\n\n'
              'To open a file encrypted to you: on the Decrypt tab, expand "Unlock with Private Key", pick your .vctkey and enter its protection password.\n\n'
              'ML-KEM-768 is the NIST FIPS 203 standard (NIST level 3). The private key password only protects the key FILE - losing it loses every file encrypted to that key.',
          'v1.6.0 新增可选的后量子加密。在“密钥”页可生成密钥对：.vctpub 公钥可放心分享，.vctkey 私钥以密码保护形式存储。\n\n'
              '向某人加密：在“加密”页展开“使用公钥加密”，选择对方的 .vctpub 并打开开关。此时密码变为可选——留空生成仅限私钥解开的文件，填写则生成双通道文件（密码或私钥任一即可解开）。\n\n'
              '解开发给你的文件：在“解密”页展开“使用私钥解锁”，选择你的 .vctkey 并输入其保护密码。\n\n'
              'ML-KEM-768 是 NIST FIPS 203 标准（NIST 第 3 级）。私钥保护密码只保护密钥文件本身——忘记它将无法解开用该密钥加密的所有文件。',
          'v1.6.0 ajoute un chiffrement post-quantique optionnel. Dans l’onglet Clés, générez une paire : une clé PUBLIQUE .vctpub à partager librement et une clé PRIVÉE .vctkey protégée par mot de passe.\n\n'
              'Pour chiffrer VERS quelqu’un : dans Chiffrer, ouvrez « Chiffrer vers une clé publique », choisissez son .vctpub et activez l’option. Le mot de passe devient facultatif - laissez vide pour un fichier à clé seule, ou définissez-en un pour un fichier à double canal (s’ouvre avec le mot de passe OU la clé privée).\n\n'
              'Pour ouvrir un fichier qui vous est destiné : dans Déchiffrer, ouvrez « Déverrouiller avec une clé privée », choisissez votre .vctkey et saisissez son mot de passe.\n\n'
              'ML-KEM-768 est la norme NIST FIPS 203 (niveau 3). Le mot de passe de la clé ne protège que le FICHIER de clé - le perdre fait perdre tous les fichiers chiffrés vers cette clé.',
          'v1.6.0 ergänzt optionale Post-Quanten-Verschlüsselung. Im Tab Schlüssel erzeugen Sie ein Paar: einen ÖFFENTLICHEN .vctpub-Schlüssel zum freien Teilen und einen PRIVATEN .vctkey, passwortgeschützt gespeichert.\n\n'
              'Um AN jemanden zu verschlüsseln: in Verschlüsseln „Mit öffentlichem Schlüssel verschlüsseln“ öffnen, dessen .vctpub wählen und die Option einschalten. Das Passwort wird optional - leer für eine reine Schlüsseldatei, oder gesetzt für eine Doppelkanal-Datei (öffnet mit Passwort ODER privatem Schlüssel).\n\n'
              'Um eine an Sie verschlüsselte Datei zu öffnen: in Entschlüsseln „Mit privatem Schlüssel entsperren“ öffnen, Ihre .vctkey wählen und deren Passwort eingeben.\n\n'
              'ML-KEM-768 ist der NIST-Standard FIPS 203 (NIST-Stufe 3). Das Schlüsselpasswort schützt nur die Schlüsseldatei - geht sie verloren, sind alle damit verschlüsselten Dateien verloren.',
          'v1.6.0 thêm mã hóa hậu lượng tử tùy chọn. Trong tab Khóa, tạo một cặp: khóa CÔNG KHAI .vctpub để chia sẻ tự do và khóa RIÊNG .vctkey được bảo vệ bằng mật khẩu.\n\n'
              'Để mã hóa GỬI ai đó: trong Mã hóa, mở “Mã hóa tới khóa công khai”, chọn .vctpub của họ và bật tùy chọn. Mật khẩu trở thành tùy chọn - để trống cho tệp chỉ dùng khóa, hoặc đặt để có tệp hai kênh (mở bằng mật khẩu HOẶC khóa riêng).\n\n'
              'Để mở tệp gửi cho bạn: trong Giải mã, mở “Mở khóa bằng khóa riêng”, chọn .vctkey và nhập mật khẩu bảo vệ.\n\n'
              'ML-KEM-768 là chuẩn NIST FIPS 203 (mức 3). Mật khẩu khóa chỉ bảo vệ TỆP khóa - mất nó là mất mọi tệp mã hóa tới khóa đó.',
        ),
      ),
      _HelpEntry(
        Icons.description_outlined,
        _p(lang, 'File formats & compatibility', '文件格式与兼容性',
            'Formats et compatibilité', 'Formate und Kompatibilität',
            'Định dạng và tương thích'),
        _p(
          lang,
          'V1 (classic): the original triple-GCM format, byte-compatible with the VCTCrypt CLI releases.\n\n'
              'V3 (hybrid): the ML-KEM-768 envelope used for recipient-key files.\n\n'
              'V4 (current advanced): a 334-byte authenticated header with always-present decoy and duress slots. Used when you enable advanced options, and the only format whose decoy slot is bound into the real partition (v2.7.10+).\n\n'
              'Every format decrypts everywhere; files encrypted without advanced options keep using V1 for maximum compatibility.',
          'V1（经典）：原始三重 GCM 格式，与 VCTCrypt 命令行版完全兼容。\n\n'
              'V3（混合）：用于收件人密钥文件的 ML-KEM-768 信封。\n\n'
              'V4（当前高级）：334 字节的认证头部，始终包含伪装与胁迫分区。启用高级选项时使用；自 v2.7.10 起，其伪装分区被绑定进真实分区。\n\n'
              '所有格式均可正常解密；未启用高级选项时仍使用 V1，以获得最大兼容性。',
          'V1 (classique) : le format triple-GCM d’origine, compatible octet pour octet avec les versions CLI de VCTCrypt.\n\n'
              'V3 (hybride) : l’enveloppe ML-KEM-768 utilisée pour les fichiers à clé destinataire.\n\n'
              'V4 (avancé actuel) : un en-tête authentifié de 334 octets avec emplacements leurre et contrainte toujours présents. Utilisé quand vous activez les options avancées ; depuis v2.7.10 son emplacement leurre est lié à la partition réelle.\n\n'
              'Tous les formats se déchiffrent partout ; les fichiers chiffrés sans options avancées restent en V1 pour une compatibilité maximale.',
          'V1 (klassisch): das ursprüngliche Triple-GCM-Format, byte-kompatibel mit den VCTCrypt-CLI-Versionen.\n\n'
              'V3 (hybrid): der ML-KEM-768-Umschlag für Empfänger-Schlüsseldateien.\n\n'
              'V4 (aktuell erweitert): ein authentifizierter 334-Byte-Kopf mit stets vorhandenen Täusch- und Zwangs-Slots. Wird bei erweiterten Optionen verwendet; seit v2.7.10 ist sein Täusch-Slot an die echte Partition gebunden.\n\n'
              'Jedes Format lässt sich überall entschlüsseln; ohne erweiterte Optionen bleibt es bei V1 für maximale Kompatibilität.',
          'V1 (cổ điển): định dạng triple-GCM gốc, tương thích từng byte với các bản CLI của VCTCrypt.\n\n'
              'V3 (lai): phong bì ML-KEM-768 dùng cho tệp khóa người nhận.\n\n'
              'V4 (nâng cao hiện tại): phần đầu được xác thực 334 byte với các vị trí mồi và cưỡng bức luôn hiện diện. Dùng khi bật tùy chọn nâng cao; từ v2.7.10, vị trí mồi được ràng buộc vào phân vùng thật.\n\n'
              'Mọi định dạng đều giải mã được ở mọi nơi; tệp không dùng tùy chọn nâng cao vẫn ở V1 để tương thích tối đa.',
        ),
      ),
      _HelpEntry(
        Icons.help_outline,
        _p(lang, 'I forgot my password', '忘记密码怎么办',
            'J’ai oublié mon mot de passe', 'Passwort vergessen',
            'Tôi quên mật khẩu'),
        _p(
          lang,
          'There is no recovery option - and that is by design. The keys never leave your head, so nobody (including the author) can decrypt the file without the password.\n\n'
              'Keep important passwords in a password manager or written down somewhere safe.',
          '没有任何找回途径——这是有意为之的设计。密钥只存在于你的头脑中，任何人（包括作者）都无法在没有密码的情况下解密文件。\n\n'
              '请用密码管理器或安全的纸质记录保管重要密码。',
          'Aucune récupération n’est possible - c’est voulu. Les clés ne quittent jamais votre tête : personne (pas même l’auteur) ne peut déchiffrer sans le mot de passe.\n\n'
              'Conservez les mots de passe importants dans un gestionnaire ou un endroit sûr.',
          'Es gibt keine Wiederherstellung - das ist Absicht. Die Schlüssel verlassen nie Ihren Kopf, niemand (auch nicht der Autor) kann ohne Passwort entschlüsseln.\n\n'
              'Bewahren Sie wichtige Passwörter in einem Passwortmanager oder an einem sicheren Ort auf.',
          'Không có cách khôi phục - đó là thiết kế có chủ đích. Khóa không bao giờ rời khỏi đầu bạn, nên không ai (kể cả tác giả) giải mã được nếu không có mật khẩu.\n\n'
              'Hãy giữ mật khẩu quan trọng trong trình quản lý mật khẩu hoặc nơi an toàn.',
        ),
      ),
      _HelpEntry(
        Icons.error_outline,
        _p(lang, '"Wrong password" causes', '“密码错误”的常见原因',
            'Causes de « mot de passe incorrect »', 'Ursachen für „falsches Passwort“',
            'Nguyên nhân “sai mật khẩu”'),
        _p(
          lang,
          '1. A typo - passwords are case-sensitive.\n'
              '2. A duress password was entered and the file has been destroyed (indistinguishable from a wrong password by design).\n'
              '3. The file is corrupted or was truncated during transfer.\n'
              '4. A V3 file has extra bytes after the encrypted body (shown as a separate error).\n\n'
              'Check the file size against the original, and try the password in a plain text editor first to rule out typos.',
          '1. 输入有误——密码区分大小写。\n'
              '2. 输入了胁迫密码，文件已被销毁（设计上与密码错误的表现完全一致）。\n'
              '3. 文件损坏或传输时被截断。\n'
              '4. V3 文件在加密正文后有多余字节（会显示为单独的错误）。\n\n'
              '可先对比文件大小是否与原始一致，并在纯文本编辑器里核对密码排除输入错误。',
          '1. Une faute de frappe - les mots de passe sont sensibles à la casse.\n'
              '2. Un mot de passe de contrainte a été saisi et le fichier a été détruit (indiscernable d’un mauvais mot de passe par conception).\n'
              '3. Le fichier est corrompu ou a été tronqué pendant le transfert.\n'
              '4. Un fichier V3 contient des octets supplémentaires après le corps (erreur distincte).\n\n'
              'Comparez la taille avec l’original et vérifiez le mot de passe dans un éditeur de texte pour écarter une faute.',
          '1. Ein Tippfehler - Passwörter sind groß-/kleinschreibungsabhängig.\n'
              '2. Ein Zwangs-Passwort wurde eingegeben und die Datei vernichtet (bewusst nicht von einem falschen Passwort unterscheidbar).\n'
              '3. Die Datei ist beschädigt oder bei der Übertragung abgeschnitten.\n'
              '4. Eine V3-Datei enthält zusätzliche Bytes nach dem Körper (separate Meldung).\n\n'
              'Vergleichen Sie die Größe mit dem Original und prüfen Sie das Passwort zuerst in einem Texteditor.',
          '1. Gõ sai - mật khẩu phân biệt chữ hoa chữ thường.\n'
              '2. Đã nhập mật khẩu cưỡng bức và tệp đã bị phá hủy (theo thiết kế không thể phân biệt với sai mật khẩu).\n'
              '3. Tệp bị hỏng hoặc bị cắt khi truyền.\n'
              '4. Tệp V3 có thêm byte sau phần nội dung (hiện lỗi riêng).\n\n'
              'Hãy so kích thước với bản gốc và kiểm tra mật khẩu trong trình soạn thảo văn bản trước.',
        ),
      ),
      _HelpEntry(
        Icons.phone_iphone,
        _p(lang, 'Where are my files on mobile?', '手机上文件在哪里？',
            'Où sont mes fichiers sur mobile ?', 'Wo sind meine Dateien mobil?',
            'Tệp của tôi ở đâu trên di động?'),
        _p(
          lang,
          'After encrypting or decrypting, a full-width Share button appears on the result card - this is the most reliable way to export: it opens the system share sheet, where you can save to Files, send via AirDrop / nearby share, or hand off to any app.\n\n'
              'Files are also written to the VCTCrypt folder. On Android, open Documents/VCTCrypt in any file manager. On iOS the system Files app sometimes fails to refresh its "On My iPhone → VCTCrypt" view - pull down to refresh, or simply use the Share button.\n\n'
              'Tip: for short text, the Notes tab can share the decrypted content directly without touching the file system at all.',
          '加密或解密完成后，结果卡片上会出现一个通栏“分享”按钮——这是最可靠的导出方式：它会调起系统分享面板，可以存到“文件”、通过隔空投送/邻近分享发送，或交给任意 App。\n\n'
              '文件同时也会写入 VCTCrypt 文件夹。Android 上可在任意文件管理器打开 Documents/VCTCrypt；iOS 的系统“文件”App 有时不刷新“我的 iPhone → VCTCrypt”视图——下拉刷新即可，或直接使用分享按钮。\n\n'
              '提示：短文本可用“笔记”页，解密内容可直接分享，完全不经文件系统。',
          'Après chiffrement ou déchiffrement, un bouton Partager pleine largeur apparaît sur la carte de résultat - c’est le moyen d’export le plus fiable : il ouvre la feuille de partage système, où vous pouvez enregistrer dans Fichiers, envoyer par AirDrop / partage à proximité, ou confier à n’importe quelle app.\n\n'
              'Les fichiers sont aussi écrits dans le dossier VCTCrypt. Sous Android, ouvrez Documents/VCTCrypt dans un gestionnaire de fichiers. Sous iOS, l’app Fichiers ne rafraîchit parfois pas « Sur mon iPhone → VCTCrypt » - tirez vers le bas, ou utilisez Partager.\n\n'
              'Astuce : pour du texte court, l’onglet Notes peut partager le contenu déchiffré sans passer par le système de fichiers.',
          'Nach dem Ver- oder Entschlüsseln erscheint eine breite Teilen-Schaltfläche auf der Ergebniskarte - der zuverlässigste Export: Sie öffnet das System-Teilen, wo Sie in Dateien sichern, per AirDrop / Umgebungsteilen senden oder an jede App übergeben können.\n\n'
              'Dateien werden zusätzlich im VCTCrypt-Ordner gespeichert. Unter Android finden Sie Documents/VCTCrypt in jedem Dateimanager. Unter iOS aktualisiert die Dateien-App manchmal „Auf meinem iPhone → VCTCrypt“ nicht - nach unten ziehen oder Teilen nutzen.\n\n'
              'Tipp: Für kurzen Text kann der Tab Notizen den entschlüsselten Inhalt direkt teilen, ganz ohne Dateisystem.',
          'Sau khi mã hóa hoặc giải mã, nút Chia sẻ rộng xuất hiện trên thẻ kết quả - cách xuất đáng tin nhất: mở bảng chia sẻ hệ thống, nơi bạn có thể lưu vào Tệp, gửi qua AirDrop / chia sẻ lân cận, hoặc chuyển cho ứng dụng bất kỳ.\n\n'
              'Tệp cũng được ghi vào thư mục VCTCrypt. Trên Android, mở Documents/VCTCrypt trong trình quản lý tệp. Trên iOS, ứng dụng Tệp đôi khi không làm mới mục “Trên iPhone của tôi → VCTCrypt” - kéo xuống để làm mới, hoặc dùng nút Chia sẻ.\n\n'
              'Mẹo: với văn bản ngắn, tab Ghi chú có thể chia sẻ nội dung đã giải mã trực tiếp, không qua hệ thống tệp.',
        ),
      ),
      _HelpEntry(
        Icons.privacy_tip_outlined,
        _p(lang, 'Privacy', '隐私说明', 'Confidentialité', 'Datenschutz',
            'Quyền riêng tư'),
        _p(
          lang,
          'VCTCrypt contains no analytics, no ads and no network code. Keys are derived on-device and never stored.\n\n'
              'Usage statistics (Settings) are aggregate counters kept only in local storage - no file names, no paths, no passwords.',
          'VCTCrypt 不含任何统计、广告或联网代码。密钥在本机派生，从不存储。\n\n'
              '使用统计（设置页）只是保存在本地的聚合计数——不含文件名、路径或密码。',
          'VCTCrypt ne contient ni analyse, ni publicité, ni code réseau. Les clés sont dérivées sur l’appareil et jamais stockées.\n\n'
              'Les statistiques d’usage (Paramètres) sont des compteurs agrégés conservés uniquement en local - aucun nom de fichier, chemin ou mot de passe.',
          'VCTCrypt enthält keine Analyse, keine Werbung und keinen Netzwerkcode. Schlüssel werden auf dem Gerät abgeleitet und nie gespeichert.\n\n'
              'Nutzungsstatistiken (Einstellungen) sind aggregierte Zähler nur im lokalen Speicher - keine Dateinamen, Pfade oder Passwörter.',
          'VCTCrypt không có phân tích, quảng cáo hay mã mạng. Khóa được tạo trên thiết bị và không bao giờ được lưu.\n\n'
              'Thống kê sử dụng (Cài đặt) chỉ là bộ đếm tổng hợp lưu cục bộ - không có tên tệp, đường dẫn hay mật khẩu.',
        ),
      ),
    ];
  }
}

class _HelpEntry {
  final IconData icon;
  final String title;
  final String body;

  const _HelpEntry(this.icon, this.title, this.body);
}
