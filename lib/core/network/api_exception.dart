/// Error raised for API failures, normalised from the TemanUT API envelope.
class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.status,
    this.code,
    this.requestId,
    this.errors,
  });

  final String message;
  final int? status;
  final String? code;
  final String? requestId;
  final Map<String, dynamic>? errors;

  bool get isUnauthorized => status == 401;

  /// Builds the error from the server payload:
  /// `{ message, code, errors, request_id }`.
  factory ApiException.fromPayload(dynamic payload, {int? status}) {
    if (payload is! Map) {
      return ApiException(
        status == null
            ? 'Terjadi kesalahan. Coba lagi.'
            : 'Permintaan gagal ($status).',
        status: status,
      );
    }

    final errors = payload['errors'];
    final validationMessage = _firstValidationMessage(errors);
    final message = validationMessage ??
        _asString(payload['message']) ??
        (status == null
            ? 'Terjadi kesalahan. Coba lagi.'
            : 'Permintaan gagal ($status).');

    return ApiException(
      message,
      status: status,
      code: _asString(payload['code']),
      requestId: _asString(payload['request_id']),
      errors: errors is Map ? Map<String, dynamic>.from(errors) : null,
    );
  }

  factory ApiException.network(Object error) {
    return ApiException(
      'Tidak dapat terhubung ke server. Periksa koneksi internetmu.',
      code: 'NETWORK_ERROR',
    );
  }

  static String? _firstValidationMessage(dynamic errors) {
    if (errors is! Map) return null;

    for (final value in errors.values) {
      if (value is String && value.trim().isNotEmpty) {
        return value;
      }

      if (value is Iterable) {
        for (final entry in value) {
          if (entry is String && entry.trim().isNotEmpty) {
            return entry;
          }
        }
      }
    }

    return null;
  }

  static String? _asString(dynamic value) {
    if (value is String && value.trim().isNotEmpty) return value;
    return null;
  }

  @override
  String toString() => message;
}
