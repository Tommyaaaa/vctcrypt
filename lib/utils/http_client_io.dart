import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

/// An [http.Client] that never follows redirects.
///
/// The update check is a single GET to a hard-coded URL. Trusting a 3xx from
/// `api.github.com` would let a redirect target feed us JSON that looks like
/// the GitHub API, so a redirect must become a clear error instead of a
/// silent host change (audit Z-08).
///
/// We force [http.BaseRequest.followRedirects] to `false` on every request
/// rather than configuring the underlying `dart:io` [HttpClient]: the SDK we
/// build against only exposes the per-request toggle
/// ([HttpClientRequest.followRedirects]), and `IOClient` already maps
/// [http.BaseRequest.followRedirects] onto it.
class _NoRedirectClient extends IOClient {
  _NoRedirectClient() : super(HttpClient());

  @override
  send(http.BaseRequest request) {
    request.followRedirects = false;
    request.maxRedirects = 0;
    return super.send(request);
  }
}

http.Client newHttpClient() => _NoRedirectClient();
