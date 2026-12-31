/// VCTCrypt - Help & Usage screen (v1.3.0)
/// Expandable FAQ-style documentation for every feature.
///
/// v2.8.0: the content used to be English-or-Chinese only, so French,
/// German and Vietnamese users always got Chinese. Every title, body and
/// banner is now selected per [AppLanguage].

import 'package:flutter/material.dart';

import '../i18n/strings.dart';
import '../main.dart';

String _p(
    AppLanguage lang, String en, String zh, String fr, String de, String vi) {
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
        _p(lang, 'Password strength meter', '密码强度指示条', 'Indicateur de force',
            'Passwortstärke', 'Đo độ mạnh mật khẩu'),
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
              'This is irreversible: the file cannot be recovered afterwards, even with the correct password.\n\n'
              'Honest limits: duress destruction is a quick wipe - it overwrites only the first 4 KB of the container and then deletes it, so on SSDs or copy-on-write filesystems most ciphertext may remain in free space until overwritten. The duress tag also depends on the Argon2id parameters stored in the header: if someone rewrites those parameters within the accepted range (8-64 MiB, 1-3 passes), the trap will not fire and the file becomes unreadable with every password. Appending/truncating bytes or flipping flags/version still triggers destruction. Duress cannot be combined with recipient keys.',
          '如果你可能被强迫交出密码，可预先设置胁迫密码。\n\n'
              '解密时输入胁迫密码，.VCT 文件将被永久销毁。此后应用的表现与“密码错误”完全一致，攻击者无法察觉陷阱已被触发。\n\n'
              '此操作不可逆：即使之后拿到正确密码，文件也无法恢复。\n\n'
              '诚实的边界：胁迫销毁是快速擦除——只覆写容器前 4 KB 再删除，因此在 SSD 或写时复制文件系统上，大部分密文可能仍留在空闲空间，直到被系统覆盖。另外，胁迫标签依赖文件头中保存的 Argon2id 参数：若有人在允许范围内（8–64 MiB、1–3 轮）改写这些参数，陷阱不会触发，且文件用任何密码都无法解开。追加/截断字节或修改 flags/版本仍会触发销毁。胁迫密码不能与收件人公钥同时使用。',
          "Si vous risquez d'être contraint de remettre un mot de passe, armez à l'avance un mot de passe de contrainte.\n\n"
              "Le saisir pendant le déchiffrement DÉTRUIT DÉFINITIVEMENT le fichier .VCT. L'application se comporte alors exactement comme si le mot de passe était faux - un attaquant ne peut pas savoir que le piège s'est déclenché.\n\n"
              "C'est irréversible : le fichier ne pourra plus être récupéré, même avec le bon mot de passe.\n\n"
              "Limites honnêtes : la destruction est un effacement rapide - seuls les 4 premiers Ko du conteneur sont écrasés avant suppression ; sur SSD ou systèmes copy-on-write, la majeure partie du chiffré peut subsister dans l'espace libre. La balise de contrainte dépend aussi des paramètres Argon2id inscrits dans l'en-tête : si quelqu'un les réécrit dans la plage acceptée (8-64 Mio, 1-3 passes), le piège ne se déclenche pas et le fichier devient illisible avec tous les mots de passe. Ajouter/tronquer des octets ou modifier les drapeaux/la version déclenche toujours la destruction. La contrainte ne peut pas être combinée avec des clés de destinataire.",
          'Wenn Sie gezwungen werden könnten, ein Passwort herauszugeben, legen Sie vorab ein Zwangs-Passwort fest.\n\n'
              'Seine Eingabe beim Entschlüsseln VERNICHTET die .VCT-Datei DAUERHAFT. Die App verhält sich danach genau wie bei einem falschen Passwort - ein Angreifer kann nicht erkennen, dass die Falle ausgelöst wurde.\n\n'
              'Das ist unwiderruflich: Die Datei ist danach nicht mehr wiederherstellbar, auch nicht mit dem richtigen Passwort.\n\n'
              'Ehrliche Grenzen: Die Zwangslöschung ist ein Schnelllöschen - nur die ersten 4 KB des Containers werden überschrieben und dann gelöscht; auf SSDs oder Copy-on-Write-Dateisystemen kann der größte Teil des Chiffrats im freien Speicher verbleiben. Das Zwangs-Tag hängt außerdem von den Argon2id-Parametern im Header ab: Werden diese innerhalb des zulässigen Bereichs (8-64 MiB, 1-3 Durchläufe) umgeschrieben, löst die Falle nicht aus und die Datei ist mit keinem Passwort mehr lesbar. Anhängen/Kürzen von Bytes oder Ändern von Flags/Version löst weiterhin die Zerstörung aus. Zwang lässt sich nicht mit Empfängerschlüsseln kombinieren.',
          'Nếu có thể bị ép giao mật khẩu, hãy đặt trước mật khẩu cưỡng bức.\n\n'
              'Nhập nó khi giải mã sẽ PHÁ HỦY VĨNH VIỄN tệp .VCT. Ứng dụng sau đó hành xử y như mật khẩu sai - kẻ tấn công không thể biết bẫy đã kích hoạt.\n\n'
              'Không thể đảo ngược: tệp không thể khôi phục, kể cả với mật khẩu đúng.\n\n'
              'Giới hạn trung thực: xóa cưỡng bức là xóa nhanh - chỉ ghi đè 4 KB đầu của tệp rồi xóa, nên trên SSD hoặc hệ thống copy-on-write phần lớn bản mã có thể còn trong không gian trống. Thẻ cưỡng bức cũng phụ thuộc vào tham số Argon2id trong header: nếu ai đó sửa các tham số trong phạm vi hợp lệ (8-64 MiB, 1-3 vòng), bẫy sẽ không kích hoạt và tệp không mở được bằng bất kỳ mật khẩu nào. Thêm/cắt byte hoặc đổi cờ/phiên bản vẫn kích hoạt hủy. Không thể kết hợp cưỡng bức với khóa người nhận.',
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
        _p(
            lang,
            'Auto-lock & panic lock',
            '自动锁定与紧急锁定',
            'Verrouillage auto et d’urgence',
            'Auto- und Panik-Sperre',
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
              'The inspector only exposes format-level facts. V5 files always contain real and decoy bodies of identical length (CSPRNG filler when no decoy is set) and older formats always contain all advanced slots, so it can never reveal whether a decoy or duress password is set. The real payload length is shown by design (see the README security notes).',
          '在解密页选中 .VCT 文件后，点“文件信息”即可无需密码读取头部元数据：格式版本、大小、头部长度、算法与修改时间。\n\n'
              '检查器只展示格式级信息。V5 文件始终包含等长的真实与伪装数据区（未设伪装时为 CSPRNG 随机填充），旧格式也始终包含全部高级分区，因此永远无法判断是否设置了伪装或胁迫密码。真实负载长度按设计会显示（见 README 安全说明）。',
          "Après avoir choisi un fichier .VCT dans l'onglet Déchiffrer, appuyez sur Infos fichier pour lire ses métadonnées d'en-tête sans mot de passe : version de format, tailles, longueur d'en-tête, chiffrement et date de modification.\n\n"
              "L'inspecteur n'expose que des faits de format. Les fichiers V5 contiennent toujours des partitions réelle et leurre de même longueur (remplissage CSPRNG sans leurre) et les formats plus anciens contiennent tous les emplacements avancés, il ne peut donc jamais révéler si un leurre ou un mot de passe de contrainte existe. La longueur réelle est affichée par conception (voir les notes de sécurité du README).",
          'Nach Auswahl einer .VCT-Datei im Tab Entschlüsseln zeigt Datei-Info die Kopf-Metadaten ohne Passwort: Formatversion, Größen, Kopflänge, Verfahren und Änderungszeit.\n\n'
              'Der Inspektor zeigt nur Formatfakten. V5-Dateien enthalten immer gleich lange Echt- und Täusch-Partitionen (CSPRNG-Füller ohne Täuschung) und ältere Formate immer alle erweiterten Slots, daher kann er nie verraten, ob ein Täusch- oder Zwangs-Passwort gesetzt ist. Die echte Nutzlastlänge wird bewusst angezeigt (siehe Sicherheitshinweise im README).',
          'Sau khi chọn tệp .VCT trong tab Giải mã, nhấn Thông tin tệp để đọc siêu dữ liệu phần đầu mà không cần mật khẩu: phiên bản định dạng, kích thước, độ dài phần đầu, thuật toán và thời gian sửa.\n\n'
              'Trình kiểm tra chỉ hiển thị thông tin định dạng. Tệp V5 luôn chứa phần thật và phần mồi dài bằng nhau (khi không có mồi thì lấp bằng CSPRNG) và định dạng cũ luôn có đủ mọi vị trí nâng cao, nên không thể cho biết có mật khẩu mồi hay cưỡng bức hay không. Độ dài nội dung thật được hiển thị theo thiết kế (xem ghi chú bảo mật trong README).',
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
        _p(
            lang,
            'Recipient keys (ML-KEM-768)',
            '收件人密钥（ML-KEM-768）',
            'Clés destinataire (ML-KEM-768)',
            'Empfänger-Schlüssel (ML-KEM-768)',
            'Khóa người nhận (ML-KEM-768)'),
        _p(
          lang,
          'On the Keys tab you can generate a key pair: a .vctpub PUBLIC key to share freely, and a .vctkey PRIVATE key stored protected.\n\n'
              'To encrypt TO one or more people: on the Encrypt tab, expand "Recipient keys", add their .vctpub files (up to 32) and confirm the fingerprints. The password becomes optional - leave it empty for a key-only file, or set one for a dual-channel file (opens with EITHER the password OR any listed private key).\n\n'
              'To open a file encrypted to you: on the Decrypt tab, expand "Unlock with Private Key" and pick your .vctkey. Password-protected keys ask for the wrap password; keychain keys (v3.0.0) are wrapped by a device key in Keychain / Keystore / TPM and unlock with Face ID / Touch ID / Windows Hello.\n\n'
              'ML-KEM-768 is the NIST FIPS 203 standard (NIST level 3). The wrap password only protects the key FILE - losing it (or deleting the keychain device key) loses every file encrypted to that key.',
          '在“密钥”页可生成密钥对：.vctpub 公钥可放心分享，.vctkey 私钥受保护存储。\n\n'
              '向一个或多个人加密：在“加密”页展开“收件人密钥”，添加对方的 .vctpub（最多 32 个）并确认指纹。密码变为可选——留空生成仅限密钥解开的文件，填写则生成双通道文件（密码或任意一把私钥均可解开）。\n\n'
              '解开发给你的文件：在“解密”页展开“使用私钥解锁”并选择你的 .vctkey。密码保护的密钥需要输入包裹密码；系统钥匙串密钥（v3.0.0）由 Keychain / Keystore / TPM 中的设备密钥包裹，用 Face ID / Touch ID / Windows Hello 解锁。\n\n'
              'ML-KEM-768 是 NIST FIPS 203 标准（NIST 第 3 级）。包裹密码只保护密钥文件本身——丢失它（或删除钥匙串设备密钥）将无法解开用该密钥加密的所有文件。',
          'Dans l’onglet Clés, générez une paire : une clé PUBLIQUE .vctpub à partager librement et une clé PRIVÉE .vctkey stockée protégée.\n\n'
              'Pour chiffrer VERS une ou plusieurs personnes : dans Chiffrer, ouvrez « Clés destinataire », ajoutez leurs .vctpub (jusqu’à 32) et confirmez les empreintes. Le mot de passe devient facultatif - laissez vide pour un fichier à clé seule, ou définissez-en un pour un fichier à double canal (s’ouvre avec le mot de passe OU n’importe quelle clé privée listée).\n\n'
              'Pour ouvrir un fichier qui vous est destiné : dans Déchiffrer, ouvrez « Déverrouiller avec une clé privée » et choisissez votre .vctkey. Les clés protégées par mot de passe demandent ce mot de passe ; les clés en trousseau système (v3.0.0) sont protégées par une clé d’appareil dans Keychain / Keystore / TPM et s’ouvrent avec Face ID / Touch ID / Windows Hello.\n\n'
              'ML-KEM-768 est la norme NIST FIPS 203 (niveau 3). Le mot de passe ne protège que le FICHIER de clé - le perdre (ou supprimer la clé d’appareil) fait perdre tous les fichiers chiffrés vers cette clé.',
          'Im Tab Schlüssel erzeugen Sie ein Paar: einen ÖFFENTLICHEN .vctpub-Schlüssel zum freien Teilen und einen PRIVATEN .vctkey, geschützt gespeichert.\n\n'
              'Um AN eine oder mehrere Personen zu verschlüsseln: in Verschlüsseln „Empfänger-Schlüssel“ öffnen, deren .vctpub hinzufügen (bis zu 32) und die Fingerabdrücke bestätigen. Das Passwort wird optional - leer für eine reine Schlüsseldatei, oder gesetzt für eine Doppelkanal-Datei (öffnet mit Passwort ODER einem beliebigen aufgeführten privaten Schlüssel).\n\n'
              'Um eine an Sie verschlüsselte Datei zu öffnen: in Entschlüsseln „Mit privatem Schlüssel entsperren“ öffnen und Ihre .vctkey wählen. Passwortgeschützte Schlüssel fragen nach dem Passwort; Schlüsselbund-Schlüssel (v3.0.0) werden von einem Geräteschlüssel in Keychain / Keystore / TPM geschützt und mit Face ID / Touch ID / Windows Hello entsperrt.\n\n'
              'ML-KEM-768 ist der NIST-Standard FIPS 203 (Stufe 3). Das Passwort schützt nur die Schlüsseldatei - geht sie verloren (oder der Geräteschlüssel wird gelöscht), sind alle damit verschlüsselten Dateien verloren.',
          'Trong tab Khóa, tạo một cặp: khóa CÔNG KHAI .vctpub để chia sẻ tự do và khóa RIÊNG .vctkey được lưu có bảo vệ.\n\n'
              'Để mã hóa GỬI một hoặc nhiều người: trong Mã hóa, mở “Khóa người nhận”, thêm các tệp .vctpub của họ (tối đa 32) và xác nhận vân tay. Mật khẩu trở thành tùy chọn - để trống cho tệp chỉ dùng khóa, hoặc đặt để có tệp hai kênh (mở bằng mật khẩu HOẶC bất kỳ khóa riêng nào trong danh sách).\n\n'
              'Để mở tệp gửi cho bạn: trong Giải mã, mở “Mở khóa bằng khóa riêng” và chọn .vctkey. Khóa bảo vệ bằng mật khẩu sẽ hỏi mật khẩu; khóa trong chuỗi khóa hệ thống (v3.0.0) được bọc bằng khóa thiết bị trong Keychain / Keystore / TPM và mở bằng Face ID / Touch ID / Windows Hello.\n\n'
              'ML-KEM-768 là chuẩn NIST FIPS 203 (mức 3). Mật khẩu chỉ bảo vệ TỆP khóa - mất nó (hoặc xóa khóa thiết bị) là mất mọi tệp mã hóa tới khóa đó.',
        ),
      ),
      _HelpEntry(
        Icons.description_outlined,
        _p(
            lang,
            'File formats & compatibility',
            '文件格式与兼容性',
            'Formats et compatibilité',
            'Formate und Kompatibilität',
            'Định dạng và tương thích'),
        _p(
          lang,
          'V5 (current, v3.0.0): streaming 1 MiB AES-256-GCM chunks, Argon2id password wraps, up to 32 ML-KEM-768 recipient slots, real/decoy/duress partitions of equal length. This is what the app and CLI write by default.\n\n'
              'V4 (legacy advanced): 334-byte authenticated header with always-present decoy and duress slots.\n\n'
              'V3 (legacy hybrid): ML-KEM-768 envelope for old recipient-key files.\n\n'
              'V1 (classic): the original triple-GCM format, byte-compatible with the first CLI releases.\n\n'
              'All formats decrypt everywhere; V1–V4 files open unchanged. The byte-level V5 specification ships as docs/V5_SPEC.md.',
          'V5（当前，v3.0.0）：流式 1 MiB AES-256-GCM 分块、Argon2id 密码包裹、最多 32 个 ML-KEM-768 收件人槽，以及等长的真实/伪装/胁迫分区。应用与 CLI 默认写入此格式。\n\n'
              'V4（旧版高级）：334 字节认证头部，始终包含伪装与胁迫分区。\n\n'
              'V3（旧版混合）：用于旧收件人密钥文件的 ML-KEM-768 信封。\n\n'
              'V1（经典）：原始三重 GCM 格式，与最初命令行版字节兼容。\n\n'
              '所有格式均可正常解密；V1–V4 文件保持不变仍可打开。V5 字节级规范见 docs/V5_SPEC.md。',
          'V5 (actuel, v3.0.0) : blocs AES-256-GCM de 1 Mio en streaming, enveloppes de mot de passe Argon2id, jusqu’à 32 emplacements destinataire ML-KEM-768, partitions réelle/leurre/contrainte de même longueur. C’est ce que l’app et le CLI écrivent par défaut.\n\n'
              'V4 (ancien avancé) : en-tête authentifié de 334 octets avec emplacements leurre et contrainte toujours présents.\n\n'
              'V3 (ancien hybride) : enveloppe ML-KEM-768 des anciens fichiers à clé destinataire.\n\n'
              'V1 (classique) : le format triple-GCM d’origine, compatible octet pour octet avec les premières versions CLI.\n\n'
              'Tous les formats se déchiffrent partout ; les fichiers V1–V4 s’ouvrent inchangés. La spécification octet par octet de V5 est dans docs/V5_SPEC.md.',
          'V5 (aktuell, v3.0.0): gestreamte 1-MiB-AES-256-GCM-Blöcke, Argon2id-Passworthüllen, bis zu 32 ML-KEM-768-Empfänger-Slots, gleich lange Echt-/Täusch-/Zwangs-Partitionen. Dies schreiben App und CLI standardmäßig.\n\n'
              'V4 (alt erweitert): authentifizierter 334-Byte-Kopf mit stets vorhandenen Täusch- und Zwangs-Slots.\n\n'
              'V3 (alt hybrid): ML-KEM-768-Umschlag für alte Empfänger-Schlüsseldateien.\n\n'
              'V1 (klassisch): das ursprüngliche Triple-GCM-Format, byte-kompatibel mit den ersten CLI-Versionen.\n\n'
              'Jedes Format lässt sich überall entschlüsseln; V1–V4-Dateien öffnen unverändert. Die Byte-Spezifikation von V5 liegt in docs/V5_SPEC.md.',
          'V5 (hiện tại, v3.0.0): các khối AES-256-GCM 1 MiB theo luồng, bọc mật khẩu Argon2id, tối đa 32 vị trí người nhận ML-KEM-768, các phân vùng thật/mồi/cưỡng bức dài bằng nhau. Đây là định dạng ứng dụng và CLI ghi mặc định.\n\n'
              'V4 (nâng cao cũ): phần đầu xác thực 334 byte với vị trí mồi và cưỡng bức luôn hiện diện.\n\n'
              'V3 (lai cũ): phong bì ML-KEM-768 cho tệp khóa người nhận cũ.\n\n'
              'V1 (cổ điển): định dạng triple-GCM gốc, tương thích từng byte với các bản CLI đầu tiên.\n\n'
              'Mọi định dạng đều giải mã được ở mọi nơi; tệp V1–V4 mở không đổi. Đặc tả từng byte của V5 nằm ở docs/V5_SPEC.md.',
        ),
      ),
      _HelpEntry(
        Icons.stream_outlined,
        _p(
            lang,
            'Streaming V5 container',
            '流式 V5 容器',
            'Conteneur V5 en streaming',
            'V5-Streaming-Container',
            'Vùng chứa V5 theo luồng'),
        _p(
          lang,
          'V5 encrypts the file in fixed-size chunks (1 MiB by default) instead of loading it whole. Memory use is constant, so the old 64 MB limit is gone: multi-gigabyte videos, virtual-machine images and photo archives now work.\n\n'
              'Every chunk authenticates its index, length, final flag and the header MAC in its AAD - reordering, truncating or splicing chunks is detected. A wrong file length (truncated or trailing bytes) is rejected before decryption.\n\n'
              'Passwords use Argon2id (OWASP profile: 19 MiB, t=2, p=1). Decryption always performs the real, decoy and duress derivations with identical work, so timing reveals nothing.\n\n'
              'With no decoy configured the decoy body is a CSPRNG keystream (OS-seeded AES-256-CTR) of the same length, keeping the file shape uniform and indistinguishable from ciphertext.',
          'V5 以固定大小分块（默认 1 MiB）加密文件，而不是整文件载入。内存占用恒定，因此旧的 64 MB 上限消失：数 GB 的视频、虚拟机镜像与相册归档现在都可以处理。\n\n'
              '每个分块都在 AAD 中认证块序号、长度、末块标志与头部 MAC——重排、截断或拼接分块都会被检测。文件长度不符（被截断或尾部有多余字节）会在解密前被拒绝。\n\n'
              '密码使用 Argon2id（OWASP 配置：19 MiB、t=2、p=1）。解密始终以相同工作量执行真实、伪装与胁迫三路派生，因此耗时不会泄露任何信息。\n\n'
              '未设置伪装时，伪装正文是与真实正文等长的 CSPRNG 密钥流（系统随机种子 + AES-256-CTR），文件外形保持一致，与密文不可区分。',
          'V5 chiffre le fichier par blocs de taille fixe (1 Mio par défaut) au lieu de le charger en entier. La mémoire utilisée est constante, la limite de 64 Mo disparaît : vidéos de plusieurs Go, images de machines virtuelles et archives photo fonctionnent désormais.\n\n'
              'Chaque bloc authentifie son index, sa longueur, le drapeau de dernier bloc et le MAC d’en-tête dans son AAD - réordonner, tronquer ou recoller des blocs est détecté. Une taille de fichier incorrecte (tronqué ou octets en trop) est rejetée avant le déchiffrement.\n\n'
              'Les mots de passe utilisent Argon2id (profil OWASP : 19 Mio, t=2, p=1). Le déchiffrement effectue toujours les dérivations réelle, leurre et contrainte avec le même travail, donc le temps ne révèle rien.\n\n'
              'Sans leurre configuré, le corps leurre est un flux CSPRNG (AES-256-CTR amorcé par l’OS) de même longueur, gardant la forme du fichier uniforme et indistinguable du chiffré.',
          'V5 verschlüsselt die Datei in festen Blöcken (standardmäßig 1 MiB), statt sie komplett zu laden. Der Speicherbedarf ist konstant, die alte 64-MB-Grenze entfällt: Videos mit mehreren GB, VM-Images und Fotoarchive funktionieren jetzt.\n\n'
              'Jeder Block authentifiziert Index, Länge, Letzter-Block-Flag und den Header-MAC in seinem AAD - Umsortieren, Kürzen oder Zusammenfügen wird erkannt. Eine falsche Dateilänge (abgeschnitten oder überzählige Bytes) wird vor dem Entschlüsseln abgelehnt.\n\n'
              'Passwörter nutzen Argon2id (OWASP-Profil: 19 MiB, t=2, p=1). Beim Entschlüsseln laufen die echte, Täusch- und Zwangs-Ableitung stets mit gleichem Aufwand, daher verrät die Dauer nichts.\n\n'
              'Ohne Täusch-Passwort ist der Täusch-Körper ein gleich langer CSPRNG-Keystream (OS-gespeistes AES-256-CTR), damit die Dateiform gleich bleibt und vom Chiffrat nicht unterscheidbar ist.',
          'V5 mã hóa tệp theo các khối kích thước cố định (mặc định 1 MiB) thay vì nạp toàn bộ. Bộ nhớ dùng không đổi, giới hạn 64 MB cũ biến mất: video nhiều GB, ảnh máy ảo và kho ảnh giờ đều dùng được.\n\n'
              'Mỗi khối xác thực chỉ số, độ dài, cờ khối cuối và MAC phần đầu trong AAD - đổi thứ tự, cắt ngắn hay ghép khối đều bị phát hiện. Sai kích thước tệp (bị cắt hoặc thừa byte) bị từ chối trước khi giải mã.\n\n'
              'Mật khẩu dùng Argon2id (hồ sơ OWASP: 19 MiB, t=2, p=1). Giải mã luôn chạy ba dẫn xuất thật, mồi và cưỡng bức với cùng công sức, nên thời gian không tiết lộ gì.\n\n'
              'Khi không đặt mồi, phần thân mồi là dòng khóa CSPRNG (AES-256-CTR với hạt giống từ OS) cùng độ dài, giữ hình dạng tệp đồng nhất và không thể phân biệt với bản mã.',
        ),
      ),
      _HelpEntry(
        Icons.terminal,
        _p(
            lang,
            'Command-line tool (CLI)',
            '命令行工具（CLI）',
            'Outil en ligne de commande (CLI)',
            'Kommandozeilen-Werkzeug (CLI)',
            'Công cụ dòng lệnh (CLI)'),
        _p(
          lang,
          'VCTCrypt 3.0.4 ships a pure-Dart CLI that links the same core library as the GUI (releases include Linux, macOS and Windows builds).\n\n'
              'vctcrypt encrypt <file> [--key pub.vctpub ...] [-o out] [--decoy-password ... --decoy-file ...] [--duress-password ...] [--shred]\n'
              'vctcrypt decrypt <file.VCT> [-o out]\n'
              'vctcrypt decrypt <file.VCT> --key priv.vctkey [-o out]\n'
              'vctcrypt keygen <name> [-o dir]\n'
              'vctcrypt info <file.VCT>\n\n'
              'Passwords are prompted with echo disabled (or read from piped stdin) by default, keeping them out of shell history and ps. For automation use VCTCRYPT_PASSWORD, VCTCRYPT_KEY_PASSWORD, VCTCRYPT_DECOY_PASSWORD or VCTCRYPT_DURESS_PASSWORD. Every subcommand accepts --help. --shred overwrites and deletes the input (and the decoy source) after verification - best effort only on SSD/COW/FUSE.',
          'VCTCrypt 3.0.4 附带纯 Dart 命令行工具，与 GUI 共用同一核心库（发布包提供 Linux、macOS 与 Windows 版本）。\n\n'
              'vctcrypt encrypt <文件> [--key pub.vctpub ...] [-o 输出] [--decoy-password ... --decoy-file ...] [--duress-password ...] [--shred]\n'
              'vctcrypt decrypt <文件.VCT> [-o 输出]\n'
              'vctcrypt decrypt <文件.VCT> --key priv.vctkey [-o 输出]\n'
              'vctcrypt keygen <名称> [-o 目录]\n'
              'vctcrypt info <文件.VCT>\n\n'
              '默认以隐藏输入方式提示密码（或读取管道首行），不会进入 shell 历史或 ps。自动化请使用环境变量 VCTCRYPT_PASSWORD、VCTCRYPT_KEY_PASSWORD、VCTCRYPT_DECOY_PASSWORD、VCTCRYPT_DURESS_PASSWORD。每个子命令都支持 --help。--shred 在校验后覆盖并删除输入文件（及伪装源文件）——在 SSD/COW/FUSE 上仅为尽力而为。',
          'VCTCrypt 3.0.4 fournit un CLI en Dart pur qui partage la même bibliothèque que l’interface (versions Linux, macOS et Windows dans les releases).\n\n'
              'vctcrypt encrypt <fichier> [--key pub.vctpub ...] [-o sortie] [--decoy-password ... --decoy-file ...] [--duress-password ...] [--shred]\n'
              'vctcrypt decrypt <fichier.VCT> [-o sortie]\n'
              'vctcrypt decrypt <fichier.VCT> --key priv.vctkey [-o sortie]\n'
              'vctcrypt keygen <nom> [-o dossier]\n'
              'vctcrypt info <fichier.VCT>\n\n'
              'Les mots de passe sont demandés sans écho (ou lus sur l’entrée standard) par défaut, hors historique shell et ps. Pour l’automatisation : VCTCRYPT_PASSWORD, VCTCRYPT_KEY_PASSWORD, VCTCRYPT_DECOY_PASSWORD, VCTCRYPT_DURESS_PASSWORD. Chaque sous-commande accepte --help. --shred écrase et supprime l’entrée (et la source leurre) après vérification - au mieux seulement sur SSD/COW/FUSE.',
          'VCTCrypt 3.0.4 enthält ein CLI in reinem Dart, das dieselbe Kernbibliothek wie die GUI nutzt (Releases für Linux, macOS und Windows).\n\n'
              'vctcrypt encrypt <datei> [--key pub.vctpub ...] [-o ziel] [--decoy-password ... --decoy-file ...] [--duress-password ...] [--shred]\n'
              'vctcrypt decrypt <datei.VCT> [-o ziel]\n'
              'vctcrypt decrypt <datei.VCT> --key priv.vctkey [-o ziel]\n'
              'vctcrypt keygen <name> [-o ordner]\n'
              'vctcrypt info <datei.VCT>\n\n'
              'Passwörter werden standardmäßig ohne Echo abgefragt (oder aus gepiptem stdin gelesen) und landen nicht in Shell-Historie oder ps. Für Automatisierung: VCTCRYPT_PASSWORD, VCTCRYPT_KEY_PASSWORD, VCTCRYPT_DECOY_PASSWORD, VCTCRYPT_DURESS_PASSWORD. Jeder Unterbefehl kennt --help. --shred überschreibt und löscht die Eingabe (und die Täuschungsquelle) nach der Prüfung - auf SSD/COW/FUSE nur nach bestem Bemühen.',
          'VCTCrypt 3.0.4 có CLI thuần Dart dùng chung thư viện lõi với giao diện (bản phát hành gồm Linux, macOS và Windows).\n\n'
              'vctcrypt encrypt <tệp> [--key pub.vctpub ...] [-o đầu-ra] [--decoy-password ... --decoy-file ...] [--duress-password ...] [--shred]\n'
              'vctcrypt decrypt <tệp.VCT> [-o đầu-ra]\n'
              'vctcrypt decrypt <tệp.VCT> --key priv.vctkey [-o đầu-ra]\n'
              'vctcrypt keygen <tên> [-o thư-mục]\n'
              'vctcrypt info <tệp.VCT>\n\n'
              'Mặc định mật khẩu được nhắc nhập ẩn (hoặc đọc dòng đầu từ stdin), không vào lịch sử shell hay ps. Cho tự động hóa: VCTCRYPT_PASSWORD, VCTCRYPT_KEY_PASSWORD, VCTCRYPT_DECOY_PASSWORD, VCTCRYPT_DURESS_PASSWORD. Mọi lệnh con hỗ trợ --help. --shred ghi đè và xóa tệp đầu vào (và tệp gốc mồi) sau khi xác minh - chỉ là nỗ lực tốt nhất trên SSD/COW/FUSE.',
        ),
      ),
      _HelpEntry(
        Icons.integration_instructions_outlined,
        _p(
            lang,
            'Desktop & mobile integration',
            '桌面与移动端集成',
            'Intégration bureau et mobile',
            'Desktop- & Mobil-Integration',
            'Tích hợp máy tính & di động'),
        _p(
          lang,
          'Windows: unzip VCTCrypt-Windows-x64.zip and run windows_context_menu.ps1 (right-click -> Run with PowerShell). "Encrypt with VCTCrypt" and "Decrypt with VCTCrypt" then appear on every file; the app opens on the matching tab with the file loaded. Run with -Uninstall to remove them.\n\n'
              'macOS: open the DMG and run "Install Quick Actions.command"; Finder -> Services then offers Encrypt / Decrypt with VCTCrypt.\n\n'
              'Android: share any file to VCTCrypt from another app - it lands on the Encrypt tab (.VCT files land on Decrypt).\n\n'
              'You can also pass a path on the command line: vctcrypt <file> or vctcrypt --decrypt <file.VCT>.',
          'Windows：解压 VCTCrypt-Windows-x64.zip 后运行 windows_context_menu.ps1（右键 → 使用 PowerShell 运行）。之后每个文件的右键菜单都会出现“Encrypt with VCTCrypt”与“Decrypt with VCTCrypt”，应用会切到对应页面并载入该文件。加 -Uninstall 可移除。\n\n'
              'macOS：打开 DMG 并运行“Install Quick Actions.command”，随后在访达 → 服务中即可使用 Encrypt / Decrypt with VCTCrypt。\n\n'
              'Android：在任意应用中把文件分享给 VCTCrypt——会进入加密页（.VCT 文件进入解密页）。\n\n'
              '也可通过命令行传入路径：vctcrypt <文件> 或 vctcrypt --decrypt <文件.VCT>。',
          'Windows : décompressez VCTCrypt-Windows-x64.zip et exécutez windows_context_menu.ps1 (clic droit -> Exécuter avec PowerShell). « Encrypt with VCTCrypt » et « Decrypt with VCTCrypt » apparaissent alors sur chaque fichier ; l’app s’ouvre sur le bon onglet avec le fichier chargé. Utilisez -Uninstall pour les retirer.\n\n'
              'macOS : ouvrez le DMG et exécutez « Install Quick Actions.command » ; Finder -> Services propose alors Encrypt / Decrypt with VCTCrypt.\n\n'
              'Android : partagez n’importe quel fichier vers VCTCrypt depuis une autre app - il arrive dans l’onglet Chiffrer (les .VCT dans Déchiffrer).\n\n'
              'Vous pouvez aussi passer un chemin en ligne de commande : vctcrypt <fichier> ou vctcrypt --decrypt <fichier.VCT>.',
          'Windows: entpacken Sie VCTCrypt-Windows-x64.zip und führen Sie windows_context_menu.ps1 aus (Rechtsklick -> Mit PowerShell ausführen). Danach erscheinen „Encrypt with VCTCrypt“ und „Decrypt with VCTCrypt“ an jeder Datei; die App öffnet im passenden Tab mit geladener Datei. Mit -Uninstall entfernen.\n\n'
              'macOS: DMG öffnen und „Install Quick Actions.command“ ausführen; Finder -> Dienste bietet dann Encrypt / Decrypt with VCTCrypt.\n\n'
              'Android: Teilen Sie eine Datei aus einer anderen App an VCTCrypt - sie landet im Tab Verschlüsseln (.VCT-Dateien im Tab Entschlüsseln).\n\n'
              'Sie können auch einen Pfad auf der Kommandozeile übergeben: vctcrypt <datei> oder vctcrypt --decrypt <datei.VCT>.',
          'Windows: giải nén VCTCrypt-Windows-x64.zip và chạy windows_context_menu.ps1 (chuột phải -> Chạy bằng PowerShell). Sau đó mọi tệp có mục “Encrypt with VCTCrypt” và “Decrypt with VCTCrypt”; ứng dụng mở đúng tab với tệp đã nạp. Dùng -Uninstall để gỡ.\n\n'
              'macOS: mở DMG và chạy “Install Quick Actions.command”; Finder -> Dịch vụ sẽ có Encrypt / Decrypt with VCTCrypt.\n\n'
              'Android: chia sẻ tệp bất kỳ tới VCTCrypt từ ứng dụng khác - tệp vào tab Mã hóa (tệp .VCT vào tab Giải mã).\n\n'
              'Bạn cũng có thể truyền đường dẫn trên dòng lệnh: vctcrypt <tệp> hoặc vctcrypt --decrypt <tệp.VCT>.',
        ),
      ),
      _HelpEntry(
        Icons.help_outline,
        _p(
            lang,
            'I forgot my password',
            '忘记密码怎么办',
            'J’ai oublié mon mot de passe',
            'Passwort vergessen',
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
        _p(
            lang,
            '"Wrong password" causes',
            '“密码错误”的常见原因',
            'Causes de « mot de passe incorrect »',
            'Ursachen für „falsches Passwort“',
            'Nguyên nhân “sai mật khẩu”'),
        _p(
          lang,
          '1. A typo - passwords are case-sensitive.\n'
              '2. A duress password was entered: the first attempt looks exactly like a wrong password, and the container is destroyed (it is gone on later attempts by design).\n'
              '3. The file is corrupted or was truncated during transfer.\n'
              '4. A file has extra bytes after the encrypted body (shown as a separate error).\n\n'
              'Check the file size against the original, and try the password in a plain text editor first to rule out typos.',
          '1. 输入有误——密码区分大小写。\n'
              '2. 输入了胁迫密码：首次尝试与密码错误的表现完全一致，同时容器被销毁（之后再次尝试时文件已不存在，这是设计使然）。\n'
              '3. 文件损坏或传输时被截断。\n'
              '4. 文件在加密正文后有多余字节（会显示为单独的错误）。\n\n'
              '可先对比文件大小是否与原始一致，并在纯文本编辑器里核对密码排除输入错误。',
          '1. Une faute de frappe - les mots de passe sont sensibles à la casse.\n'
              '2. Un mot de passe de contrainte a été saisi : la première tentative ressemble exactement à un mauvais mot de passe et le conteneur est détruit (absent aux tentatives suivantes, par conception).\n'
              '3. Le fichier est corrompu ou a été tronqué pendant le transfert.\n'
              '4. Un fichier contient des octets supplémentaires après le corps (erreur distincte).\n\n'
              'Comparez la taille avec l’original et vérifiez le mot de passe dans un éditeur de texte pour écarter une faute.',
          '1. Ein Tippfehler - Passwörter sind groß-/kleinschreibungsabhängig.\n'
              '2. Ein Zwangs-Passwort wurde eingegeben: Der erste Versuch sieht genau wie ein falsches Passwort aus, dabei wird der Container vernichtet (bei späteren Versuchen fehlt er – beabsichtigt).\n'
              '3. Die Datei ist beschädigt oder bei der Übertragung abgeschnitten.\n'
              '4. Eine Datei enthält zusätzliche Bytes nach dem Körper (separate Meldung).\n\n'
              'Vergleichen Sie die Größe mit dem Original und prüfen Sie das Passwort zuerst in einem Texteditor.',
          '1. Gõ sai - mật khẩu phân biệt chữ hoa chữ thường.\n'
              '2. Đã nhập mật khẩu cưỡng bức: lần thử đầu trông y hệt sai mật khẩu và vùng chứa bị phá hủy (các lần sau tệp đã biến mất theo thiết kế).\n'
              '3. Tệp bị hỏng hoặc bị cắt khi truyền.\n'
              '4. Tệp có thêm byte sau phần nội dung (hiện lỗi riêng).\n\n'
              'Hãy so kích thước với bản gốc và kiểm tra mật khẩu trong trình soạn thảo văn bản trước.',
        ),
      ),
      _HelpEntry(
        Icons.phone_iphone,
        _p(
            lang,
            'Where are my files on mobile?',
            '手机上文件在哪里？',
            'Où sont mes fichiers sur mobile ?',
            'Wo sind meine Dateien mobil?',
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
