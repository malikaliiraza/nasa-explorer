/// Application-level failure surfaced to the UI.
///
/// Transport problems (no network, timeout, bad status, malformed JSON)
/// are mapped to this stable type by [ApiClient] so widgets never have
/// to interpret raw HTTP or socket errors.
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'ApiException($statusCode): $message';
}
