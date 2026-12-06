/// Factory for an [http.Client] whose redirect policy matches the platform.
///
/// Native builds disable automatic redirects so a 3xx from `api.github.com`
/// cannot silently fetch (and trust) a response from another host (audit
/// Z-08). The browser build cannot control redirects, but the CSP
/// `connect-src` already restricts every fetch to `api.github.com`.
export 'http_client_io.dart'
    if (dart.library.html) 'http_client_web.dart';
