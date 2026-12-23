/// Domain-level error classification so the UI can show actionable copy
/// (e.g., offline icon vs server error) without parsing raw exceptions.
enum AppErrorType {
  noInternet,
  timeout,
  server,
  notFound,
  parsing,
  unknown,
}

class AppException implements Exception {
  const AppException({
    required this.type,
    required this.message,
    this.statusCode,
  });

  final AppErrorType type;
  final String message;
  final int? statusCode;

  bool get isNetworkIssue =>
      type == AppErrorType.noInternet || type == AppErrorType.timeout;

  @override
  String toString() => 'AppException($type, statusCode: $statusCode): $message';
}

