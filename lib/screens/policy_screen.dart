/// VCTCrypt - Policies & Terms Screen (v2.0.0)
/// Two tabs: Privacy Policy and Terms of Use. Full offline text -
/// it ships inside the app so it is readable without any network.

import 'package:flutter/material.dart';

import '../i18n/strings.dart';
import '../main.dart';

class PolicyScreen extends StatelessWidget {
  const PolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = VCTCryptApp.of(context).strings;
    final privacy = _privacySections(strings);
    final terms = _termsSections(strings);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(strings.policyTitle),
          bottom: TabBar(
            tabs: [
              Tab(text: strings.policyPrivacyTab),
              Tab(text: strings.policyTermsTab),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _PolicyBody(sections: privacy),
            _PolicyBody(sections: terms),
          ],
        ),
      ),
    );
  }
}

/// One policy section: a bold heading plus paragraphs.
class _Section {
  final String heading;
  final List<String> paragraphs;
  const _Section(this.heading, this.paragraphs);
}

class _PolicyBody extends StatelessWidget {
  final List<_Section> sections;
  const _PolicyBody({super.key, required this.sections});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      itemCount: sections.length,
      itemBuilder: (context, i) {
        final s = sections[i];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.heading,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            for (final para in s.paragraphs) ...[
              Text(
                para,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 16),
          ],
        );
      },
    );
  }
}

// ---- Privacy Policy ----
List<_Section> _privacySections(AppStrings s) {
  switch (s.lang) {
    case AppLanguage.english:
      return [
        _Section('Data collection: none', [
          'VCTCrypt does not collect, transmit or store any user data. There is no background networking in the app: no telemetry, no analytics, no ads, no crash reporting, no account system. The only network request is the optional update check that you trigger yourself.',
          'The developer cannot learn what files you encrypt, which passwords you use, or which keys you generate. All encryption and decryption runs 100% on your device.',
        ]),
        _Section('Data stored on your device', [
          'App settings (language, theme, auto-lock interval, etc.) are kept in the system preferences store solely to restore your UI preferences.',
          'Usage statistics (counts of files encrypted/decrypted and byte totals) are local counters only: no file names, no paths, no timestamps, never leaving the device, and resettable at any time from Settings.',
        ]),
        _Section('Files and permissions', [
          'VCTCrypt reads a file only when you explicitly pick it; outputs are written to the location you choose or to the app Documents folder.',
          '.vctpub / .vctkey key files are ordinary files under your full control - sharing, backing up and deleting them works like any system file. Private keys are stored password-wrapped, and that password is never saved anywhere.',
        ]),
        _Section('Third parties and the cloud', [
          'No third-party analytics, advertising or cloud service is used, and no web views are embedded.',
          'The optional "Check for updates" action sends one GET to api.github.com for the latest release tag; it carries no identifiers and nothing is downloaded or installed automatically.',
          'The QR image on the Donate page ships inside the app bundle; it is not fetched from the network.',
          'An update download is optional and opens in your browser. It may use a third-party mirror (gh.dpik.top); the app itself never contacts it. Always verify the file against the SHA-256 shown in the app.',
        ]),
        _Section('Changes to this policy', [
          'If a future version changes this policy, the changelog will state it explicitly and this page is updated with the version.',
        ]),
        ];
    case AppLanguage.french:
      return [
        _Section('Collecte de données : aucune', [
          'VCTCrypt ne collecte, ne transmet ou ne stocke aucune donnée utilisateur. Il n\'y a aucun trafic réseau en arrière-plan : pas de télémétrie, pas d\'analyse, pas de publicité, pas de rapport de panne, pas de système de compte. La seule requête réseau est la vérification de mise à jour que vous déclenchez vous-même.',
          'Le développeur ne peut pas savoir quels fichiers vous cryptez, quels mots de passe vous utilisez ou quelles clés vous générez. Tout le chiffrement et le déchiffrement s\'exécutent à 100 % sur votre appareil.',
        ]),
        _Section('Données stockées sur votre appareil', [
          'Les paramètres de l\'application (langue, thème, intervalle de verrouillage automatique, etc.) sont conservés dans le magasin de préférences système uniquement pour restaurer vos préférences d\'interface utilisateur.',
          'Les statistiques d\'utilisation (nombre de fichiers chiffrés/déchiffrés et totaux d\'octets) sont uniquement des compteurs locaux : aucun nom de fichier, aucun chemin, aucun horodatage, ne quitte jamais l\'appareil et peut être réinitialisé à tout moment à partir des paramètres.',
        ]),
        _Section('Fichiers et autorisations', [
          'VCTCrypt lit un fichier uniquement lorsque vous le sélectionnez explicitement ; les sorties sont écrites à l\'emplacement que vous choisissez ou dans le dossier Documents de l\'application.',
          'Les fichiers clés .vctpub/.vctkey sont des fichiers ordinaires sous votre contrôle total - les partager, les sauvegarder et les supprimer fonctionne comme n\'importe quel fichier système. Les clés privées sont stockées sous forme de mot de passe, et ce mot de passe n\'est jamais enregistré nulle part.',
        ]),
        _Section('Les tiers et le cloud', [
          'Aucun service d\'analyse, de publicité ou de cloud tiers n\'est utilisé et aucune vue Web n\'est intégrée.',
          'L\'action facultative « Vérifier les mises à jour » envoie une requête GET à api.github.com pour connaître la dernière version ; elle ne porte aucun identifiant et rien n\'est téléchargé ou installé automatiquement.',
          'L\'image QR sur la page Faire un don est expédiée à l\'intérieur de l\'ensemble d\'applications ; elle n\'est pas récupérée du réseau.',
          'Le téléchargement d\'une mise à jour est facultatif et s\'ouvre dans votre navigateur. Il peut passer par un miroir tiers (gh.dpik.top) ; l\'application ne le contacte jamais elle-même. Vérifiez toujours le fichier avec le SHA-256 affiché dans l\'application.',
        ]),
        _Section('Modifications de la présente politique', [
          'Si une version future modifie cette politique, le changelog l\'indiquera explicitement et cette page sera mise à jour avec la version.',
        ]),
        ];
    case AppLanguage.german:
      return [
        _Section('Datenerhebung: keine', [
          'VCTCrypt erhebt, überträgt oder speichert keine Benutzerdaten. Es gibt keinen Hintergrund-Netzwerkverkehr: keine Telemetrie, keine Analysen, keine Werbung, keine Absturzberichte, kein Kontosystem. Die einzige Netzwerkanfrage ist die optionale Update-Prüfung, die Sie selbst auslösen.',
          'Der Entwickler kann nicht erfahren, welche Dateien Sie verschlüsseln, welche Passwörter Sie verwenden oder welche Schlüssel Sie generieren. Alle Ver- und Entschlüsselungen laufen zu 100 % auf Ihrem Gerät.',
        ]),
        _Section('Auf Ihrem Gerät gespeicherte Daten', [
          'App-Einstellungen (Sprache, Thema, automatisches Sperrintervall usw.) werden im Systempräferenzspeicher ausschließlich zur Wiederherstellung Ihrer UI-Einstellungen gespeichert.',
          'Nutzungsstatistiken (Anzahl der verschlüsselten/entschlüsselten Dateien und Bytesummen) sind nur lokale Zähler: keine Dateinamen, keine Pfade, keine Zeitstempel, kein Verlassen des Geräts und jederzeit über die Einstellungen zurücksetzbar.',
        ]),
        _Section('Dateien und Berechtigungen', [
          'VCTCrypt liest eine Datei nur, wenn Sie sie explizit auswählen; Ausgaben werden an den von Ihnen gewählten Speicherort oder in den Ordner App Documents geschrieben.',
          '.vctpub / .vctkey Schlüsseldateien sind gewöhnliche Dateien unter Ihrer vollen Kontrolle - das Teilen, Sichern und Löschen funktioniert wie jede Systemdatei. Private Schlüssel werden passwortgeschützt gespeichert, und dieses Passwort wird nirgendwo gespeichert.',
        ]),
        _Section('Dritte und die Cloud', [
          'Es werden keine Analysen, Werbung oder Cloud-Dienste von Drittanbietern verwendet und keine Webansichten eingebettet.',
          'Die optionale Aktion „Nach Updates suchen“ sendet eine GET-Anfrage an api.github.com, um die neueste Version zu lesen; sie enthält keine Kennungen und nichts wird automatisch geladen oder installiert.',
          'Das QR-Bild auf der Spendenseite wird innerhalb des App-Pakets geliefert; es wird nicht aus dem Netzwerk abgerufen.',
          'Der Download eines Updates ist optional und öffnet sich in Ihrem Browser. Er kann einen Drittanbieter-Spiegel (gh.dpik.top) nutzen; die App selbst kontaktiert ihn nie. Prüfen Sie die Datei stets anhand der in der App angezeigten SHA-256.',
        ]),
        _Section('Änderungen dieser Richtlinie', [
          'Wenn eine zukünftige Version diese Richtlinie ändert, wird dies im Änderungsprotokoll explizit angegeben und diese Seite wird mit der Version aktualisiert.',
        ]),
        ];
    case AppLanguage.vietnamese:
      return [
        _Section('Thu thập dữ liệu: không', [
          'VCTCrypt không thu thập, truyền hay lưu bất kỳ dữ liệu người dùng nào. Không có telemetry, phân tích, quảng cáo, báo cáo sự cố hay hệ thống tài khoản.',
          'Nhà phát triển không thể biết bạn mã hóa tệp nào, dùng mật khẩu nào hay tạo khóa nào. Mọi mã hóa và giải mã chạy 100% trên thiết bị của bạn.',
        ]),
        _Section('Dữ liệu lưu trên thiết bị', [
          'Cài đặt ứng dụng (ngôn ngữ, giao diện, thời gian tự khóa, v.v.) được giữ trong kho tùy chọn hệ thống chỉ để khôi phục giao diện của bạn.',
          'Thống kê sử dụng (số tệp mã hóa/giải mã và tổng byte) chỉ là bộ đếm cục bộ: không tên tệp, không đường dẫn, không dấu thời gian, không rời khỏi thiết bị và có thể đặt lại bất cứ lúc nào trong Cài đặt.',
        ]),
        _Section('Tệp và quyền', [
          'VCTCrypt chỉ đọc tệp khi bạn chủ động chọn; đầu ra được ghi vào vị trí bạn chọn hoặc thư mục Documents của ứng dụng.',
          'Tệp khóa .vctpub / .vctkey là tệp thường do bạn toàn quyền quản lý — chia sẻ, sao lưu và xóa giống mọi tệp hệ thống. Khóa riêng được lưu dưới dạng bọc mật khẩu, và mật khẩu đó không bao giờ được lưu ở đâu.',
        ]),
        _Section('Bên thứ ba và đám mây', [
          'Không dùng dịch vụ phân tích, quảng cáo hay đám mây của bên thứ ba, và không nhúng chế độ xem web nào.',
          'Tính năng Kiểm tra cập nhật chỉ chạy khi bạn bấm: nó gửi một yêu cầu GET tới api.github.com để đọc bản phát hành mới nhất, không gửi định danh, không tải hay cài đặt gì tự động.',
          'Hình QR trên trang Ủng hộ nằm trong gói ứng dụng; không được lấy từ mạng.',
          'Việc tải bản cập nhật là tùy chọn và mở trong trình duyệt của bạn. Nó có thể dùng gương của bên thứ ba (gh.dpik.top); ứng dụng không bao giờ tự liên hệ với nó. Luôn kiểm tra tệp bằng SHA-256 hiển thị trong ứng dụng.',
        ]),
        _Section('Thay đổi chính sách này', [
          'Nếu phiên bản tương lai thay đổi chính sách này, lịch sử thay đổi sẽ nêu rõ và trang này được cập nhật theo phiên bản.',
        ]),
        ];
    default:
      return [
        _Section('数据收集：无', [
          'VCTCrypt 不收集、不传输、不存储任何用户数据。应用没有后台网络活动：没有遥测、没有分析、没有广告、没有崩溃报告、没有账号系统。唯一的网络请求是你主动点击“检查更新”时发出的。',
          '开发者无法得知你加密了什么文件、用了什么密码、生成了什么密钥。所有加解密运算 100% 在你的设备上完成。',
        ]),
        _Section('存储在本机的数据', [
          '应用设置（语言、主题、自动锁定时长等）保存在系统应用偏好存储中，仅用于恢复你的界面偏好。',
          '使用统计（加密/解密次数与字节数）仅是本机计数器：不含文件名、不含路径、不含时间戳，也绝不离开设备，可随时在设置页清零。',
        ]),
        _Section('文件与权限', [
          'VCTCrypt 只在你主动选择文件时读取它；输出文件写入你选择的位置或应用文档目录。',
          '.vctpub / .vctkey 密钥文件是普通文件，由你全权管理：分享、备份、删除均与系统文件一致。私钥以密码保护形式存储，该密码不保存在任何地方。',
        ]),
        _Section('第三方与云端', [
          '不使用任何第三方分析、广告或云服务，也未嵌入任何网页组件。',
          '唯一联网行为是你在设置中主动点击“检查更新”时向 api.github.com 读取最新版本号；不发送标识信息，也不会自动下载或安装。',
          '捐赠页面展示的收款码图片打包在应用内部，不联网获取。',
          '更新下载为可选，且在你点击后由浏览器打开。它可能经由第三方镜像站（gh.dpik.top）下载；应用本身不会访问该站。请务必用应用内显示的 SHA-256 校验所下载的文件。',
        ]),
        _Section('隐私政策变更', [
          '若未来版本变更本政策，更新日志会明确列出，本页面内容也随版本更新。',
        ]),
        ];
  }
}


// ---- Terms of Use ----
List<_Section> _termsSections(AppStrings s) {
  switch (s.lang) {
    case AppLanguage.english:
      return [
        _Section('Acceptance', [
          'By using VCTCrypt you agree to these terms. If you do not agree, stop using and delete the app.',
        ]),
        _Section('Free and open source', [
          'VCTCrypt is released under the AGPL-3.0 license - free and ad-free. You are free to use, study, modify and redistribute it; modified versions must be released under the same license, and if you offer it as a network service you must make the source code available to those users. See the LICENSE file in the repository root.',
        ]),
        _Section('No warranty; disclaimers', [
          'The software is provided "as is", without warranty of any kind, express or implied, including but not limited to the warranties of merchantability, fitness for a particular purpose and noninfringement.',
          'Irrecoverability is part of the security design: if you forget a password or lose a .vctkey private key, nobody - including the author - can recover the file contents. Back up passwords and keys carefully.',
          'You assume all consequences of using the duress wipe, decoy partition and secure shred features. The author is not liable for any direct or indirect loss of data.',
        ]),
        _Section('Compliance notice', [
          'Some jurisdictions restrict the possession, use or export of encryption software. It is your responsibility to verify and comply with the laws applicable where you live.',
        ]),
        _Section('Donations', [
          'Donations are entirely voluntary, unlock no features, and create no service contract or support obligation.',
        ]),
        ];
    case AppLanguage.french:
      return [
        _Section('Acceptation', [
          'En utilisant VCTCrypt, vous acceptez ces conditions. Si vous n\'êtes pas d\'accord, arrêtez d\'utiliser et supprimez l\'application.',
        ]),
        _Section('Gratuit et open source', [
          'VCTCrypt est publié sous la licence AGPL-3.0 - gratuitement et sans publicité. Vous êtes libre de l\'utiliser, de l\'étudier, de le modifier et de le redistribuer ; les versions modifiées doivent être publiées sous la même licence, et si vous l\'offrez en tant que service réseau, vous devez mettre le code source à la disposition de ces utilisateurs. Voir le fichier LICENSE dans la racine du référentiel.',
        ]),
        _Section('Exclusions de garanties', [
          'LE PROGRAMME EST FOURNI EN L\'ÉTAT, SANS GARANTIE D\'AUCUNE SORTE, EXPLICITE OU IMPLICITE, Y COMPRIS LES GARANTIES DE COMMERCIALISATION OU D\'ADAPTATION DANS UN BUT PARTICULIER ET L\'ABSENCE DE CONTREFAÇON.',
          'L\'irrécupérabilité fait partie de la conception de la sécurité : si vous oubliez un mot de passe ou perdez une clé privée .vctkey, personne - y compris l\'auteur - ne peut récupérer le contenu du fichier. Sauvegardez soigneusement les mots de passe et les clés.',
          'Vous assumez toutes les conséquences de l\'utilisation de l\'effacement sous contrainte, de la partition leurre et des fonctions de destruction sécurisée. L\'auteur n\'est pas responsable de toute perte directe ou indirecte de données.',
        ]),
        _Section('AVIS DE CONFORMITÉ', [
          'Certaines juridictions limitent la possession, l\'utilisation ou l\'exportation de logiciels de cryptage. Il est de votre responsabilité de vérifier et de vous conformer aux lois applicables là où vous vivez.',
        ]),
        _Section('Dons', [
          'Les dons sont entièrement volontaires, ne débloquent aucune fonctionnalité et ne créent aucun contrat de service ou obligation de soutien.',
        ]),
        ];
    case AppLanguage.german:
      return [
        _Section('Akzeptanz', [
          'Durch die Verwendung von VCTCrypt stimmen Sie diesen Bedingungen zu. Wenn Sie nicht einverstanden sind, beenden Sie die Nutzung und löschen Sie die App.',
        ]),
        _Section('Gratis und Open-Source', [
          'VCTCrypt wird unter der AGPL-3.0-Lizenz veröffentlicht - kostenlos und werbefrei. Es steht Ihnen frei, es zu verwenden, zu studieren, zu modifizieren und weiterzugeben; modifizierte Versionen müssen unter derselben Lizenz veröffentlicht werden, und wenn Sie es als Netzwerkdienst anbieten, müssen Sie den Quellcode diesen Benutzern zur Verfügung stellen. Siehe LICENSE-Datei im Repository-Stammverzeichnis.',
        ]),
        _Section('Haftungsausschlüsse', [
          'Die Software wird "wie besehen" bereitgestellt, ohne jegliche Garantie, weder ausdrücklich noch stillschweigend, einschließlich der Garantien der Marktgängigkeit, der Eignung für einen bestimmten Zweck und der Nichtverletzung von Rechten Dritter.',
          'Unwiederherstellbarkeit ist Teil des Sicherheitsdesigns: Wenn Sie ein Passwort vergessen oder einen privaten .vctkey-Schlüssel verlieren, kann niemand - einschließlich des Autors - den Dateiinhalt wiederherstellen. Sichern Sie Passwörter und Schlüssel sorgfältig.',
          'Sie übernehmen alle Konsequenzen der Verwendung des Zwangslöschens, der Decoy-Partition und der sicheren Shredder-Funktion. Der Autor haftet nicht für direkte oder indirekte Datenverluste.',
        ]),
        _Section('Compliance-Hinweis', [
          'Einige Gerichtsbarkeiten beschränken den Besitz, die Verwendung oder den Export von Verschlüsselungssoftware. Es liegt in Ihrer Verantwortung, die in Ihrem Wohnort geltenden Gesetze zu überprüfen und einzuhalten.',
        ]),
        _Section('Spenden', [
          'Spenden sind völlig freiwillig, schalten keine Funktionen frei und begründen keinen Servicevertrag oder eine Supportverpflichtung.',
        ]),
        ];
    case AppLanguage.vietnamese:
      return [
        _Section('Chấp nhận', [
          'Khi dùng VCTCrypt, bạn đồng ý với các điều khoản này. Nếu không đồng ý, hãy ngừng dùng và xóa ứng dụng.',
        ]),
        _Section('Miễn phí và mã nguồn mở', [
          'VCTCrypt được phát hành theo giấy phép AGPL-3.0 — miễn phí và không quảng cáo. Bạn được tự do dùng, nghiên cứu, sửa đổi và phân phối lại; bản sửa đổi phải phát hành theo cùng giấy phép, và nếu cung cấp như dịch vụ mạng thì phải công bố mã nguồn cho người dùng đó. Xem tệp LICENSE ở gốc kho lưu trữ.',
        ]),
        _Section('Không bảo hành; miễn trừ trách nhiệm', [
          'Phần mềm được cung cấp "nguyên trạng", không kèm bảo hành nào, dù rõ ràng hay ngụ ý, bao gồm nhưng không giới hạn bảo hành về khả năng thương mại, phù hợp cho một mục đích cụ thể và không xâm phạm quyền.',
          'Không thể khôi phục là một phần của thiết kế bảo mật: nếu bạn quên mật khẩu hoặc mất khóa riêng .vctkey, không ai — kể cả tác giả — có thể khôi phục nội dung tệp. Hãy sao lưu mật khẩu và khóa cẩn thận.',
          'Bạn tự chịu mọi hậu quả khi dùng tính năng xóa do ép buộc, phân vùng mồi và xóa an toàn. Tác giả không chịu trách nhiệm cho bất kỳ mất mát dữ liệu trực tiếp hay gián tiếp nào.',
        ]),
        _Section('Thông báo tuân thủ', [
          'Một số khu vực pháp lý hạn chế việc sở hữu, sử dụng hoặc xuất khẩu phần mềm mã hóa. Bạn có trách nhiệm kiểm tra và tuân thủ luật áp dụng tại nơi bạn sống.',
        ]),
        _Section('Ủng hộ', [
          'Ủng hộ là hoàn toàn tự nguyện, không mở khóa tính năng nào và không tạo hợp đồng dịch vụ hay nghĩa vụ hỗ trợ.',
        ]),
        ];
    default:
      return [
        _Section('接受条款', [
          '使用 VCTCrypt 即表示你同意本条款。若不同意，请停止使用并删除本应用。',
        ]),
        _Section('免费开源', [
          'VCTCrypt 以 AGPL-3.0 开源协议发布，免费、无广告。你可以自由使用、研究、修改和分发，但衍生作品须以相同协议开源；若将其作为网络服务提供，也须向使用者提供源代码。详见仓库根目录的 LICENSE 文件。',
        ]),
        _Section('无担保与免责', [
          '本软件按“现状”提供，不提供任何明示或默示的担保，包括对适商性、特定用途适用性和非侵权的担保。',
          '加密的不可恢复性是安全设计的一部分：忘记密码或丢失 .vctkey 私钥，任何人都无法（包括作者）恢复文件内容。请务必妥善备份密码与密钥。',
          '使用胁迫销毁、伪装分区、安全粉碎等功能造成的任何数据损失，由使用者自行承担。作者不对任何直接或间接损失负责。',
        ]),
        _Section('合规提示', [
          '部分国家和地区对加密软件的持有、使用或出口有法律限制。你有责任确认并遵守所在司法管辖区的相关法律法规。',
        ]),
        _Section('捐赠', [
          '捐赠完全出于自愿，不会解锁任何功能，也不构成任何服务合同或支持承诺。',
        ]),
        ];
  }
}

