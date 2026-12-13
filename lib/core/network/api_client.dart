import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../storage/session_storage.dart';
import 'api_exception.dart';

/// Parsed TemanUT API envelope (`{ data, meta }`).
class ApiEnvelope {
  const ApiEnvelope(this.data, this.meta);

  final dynamic data;
  final Map<String, dynamic> meta;

  Map<String, dynamic> get dataMap =>
      data is Map ? Map<String, dynamic>.from(data as Map) : const {};
}

class ApiClient {
  ApiClient(this._sessionStorage)
      : _dio = Dio(
          BaseOptions(
            baseUrl: AppConfig.resolvedApiBaseUrl,
            connectTimeout: const Duration(seconds: 20),
            receiveTimeout: const Duration(seconds: 30),
            sendTimeout: const Duration(seconds: 30),
            headers: const {'Accept': 'application/json'},
            responseType: ResponseType.json,
          ),
        ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = _sessionStorage.token;
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) {
          final status = error.response?.statusCode;
          final path = error.requestOptions.path;
          final isAuthEndpoint = path.startsWith('/api/v1/auth/');

          if (status == 401 && !isAuthEndpoint) {
            onUnauthorized?.call();
          }

          handler.next(error);
        },
      ),
    );
  }

  final SessionStorage _sessionStorage;
  final Dio _dio;

  /// Invoked when an authenticated request is rejected with HTTP 401.
  void Function()? onUnauthorized;

  Future<ApiEnvelope> get(
    String path, {
    Map<String, dynamic>? query,
  }) {
    return _request(path, method: 'GET', query: query);
  }

  Future<ApiEnvelope> post(String path, {Object? body}) {
    return _request(path, method: 'POST', body: body);
  }

  Future<ApiEnvelope> put(String path, {Object? body}) {
    return _request(path, method: 'PUT', body: body);
  }

  Future<ApiEnvelope> patch(String path, {Object? body}) {
    return _request(path, method: 'PATCH', body: body);
  }

  Future<ApiEnvelope> delete(String path) {
    return _request(path, method: 'DELETE');
  }

  /// Uploads a single file as multipart form data under [field].
  Future<ApiEnvelope> upload(
    String path, {
    required String filePath,
    required String fileName,
    String field = 'file',
    Map<String, dynamic>? fields,
  }) async {
    final formData = FormData();

    if (fields != null) {
      for (final entry in fields.entries) {
        formData.fields.add(MapEntry(entry.key, '${entry.value}'));
      }
    }

    formData.files.add(
      MapEntry(
        field,
        await MultipartFile.fromFile(filePath, filename: fileName),
      ),
    );

    return _request(path, method: 'POST', body: formData);
  }

  Future<ApiEnvelope> _request(
    String path, {
    required String method,
    Object? body,
    Map<String, dynamic>? query,
  }) async {
    try {
      final response = await _dio.request<dynamic>(
        path,
        data: body,
        queryParameters: query,
        options: Options(method: method),
      );

      if (response.statusCode == 204) {
        return const ApiEnvelope(null, {});
      }

      final payload = response.data;

      if (payload is! Map || !payload.containsKey('data')) {
        throw const ApiException(
          'Response API tidak mengikuti envelope { data, meta }.',
          code: 'INVALID_ENVELOPE',
        );
      }

      final meta = payload['meta'];
      return ApiEnvelope(
        payload['data'],
        meta is Map ? Map<String, dynamic>.from(meta) : const {},
      );
    } on DioException catch (error) {
      final payload = error.response?.data;
      final status = error.response?.statusCode;

      if (payload != null) {
        throw ApiException.fromPayload(payload, status: status);
      }

      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          error.type == DioExceptionType.connectionError) {
        throw ApiException.network(error);
      }

      throw ApiException(
        status == null
            ? 'Terjadi kesalahan. Coba lagi.'
            : 'Permintaan gagal ($status).',
        status: status,
      );
    }
  }
}
