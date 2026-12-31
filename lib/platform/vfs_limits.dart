/// Shared platform-limit exception (v3.0.1, AF-05d).
///
/// The web filesystem is memory-backed, so its streaming writer cannot grow
/// without bound. Throwing this lets the V5 engine surface a clean
/// `FILE_TOO_LARGE` error instead of crashing the tab.
class VfsLimitException implements Exception {
  final String code;
  const VfsLimitException(this.code);
  @override
  String toString() => 'VfsLimitException($code)';
}
