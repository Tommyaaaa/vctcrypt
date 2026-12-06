import 'package:http/http.dart' as http;

http.Client newHttpClient() {
  // Browsers do not let page script disable redirect following, but the CSP
  // `connect-src` (see web/_headers) already permits only `'self'`, `blob:`
  // and `https://api.github.com`, so any redirect off that host is blocked.
  return http.Client();
}
