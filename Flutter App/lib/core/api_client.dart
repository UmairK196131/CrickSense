import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../config/api_config.dart';
import 'api_exception.dart';
import 'token_storage.dart';

/// The single place where the app talks to the backend.
///
/// * adds the "Authorization: Bearer <token>" header to every request
/// * turns network and server errors into [ApiException] with a clear message
/// * calls [onUnauthorized] when the server says the token is invalid/expired
class ApiClient {
  ApiClient(this._tokens, {Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: ApiConfig.baseUrl,
              connectTimeout: ApiConfig.connectTimeout,
              receiveTimeout: ApiConfig.receiveTimeout,
              contentType: Headers.jsonContentType,
            )) {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = _cachedToken ?? await _tokens.read();
        _cachedToken = token;
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
    ));
  }

  final Dio _dio;
  final TokenStorage _tokens;
  String? _cachedToken;

  /// Set by AuthProvider so an expired token logs the user out everywhere.
  void Function()? onUnauthorized;

  String? get token => _cachedToken;

  Future<void> setToken(String? token) async {
    _cachedToken = token;
    if (token == null) {
      await _tokens.clear();
    } else {
      await _tokens.save(token);
    }
  }

  Future<String?> loadToken() async => _cachedToken = await _tokens.read();

  /// Headers for widgets that load files themselves (images, video player).
  Map<String, String> get authHeaders => _cachedToken == null ? {} : {'Authorization': 'Bearer $_cachedToken'};

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => _dio.get(path, queryParameters: _clean(query)));

  Future<dynamic> post(String path, {Object? body}) => _send(() => _dio.post(path, data: body));

  Future<dynamic> put(String path, {Object? body}) => _send(() => _dio.put(path, data: body));

  Future<dynamic> delete(String path) => _send(() => _dio.delete(path));

  /// Multipart upload with progress (0.0 - 1.0).
  Future<dynamic> upload(String path, FormData form, {void Function(double progress)? onProgress}) => _send(
        () => _dio.post(
          path,
          data: form,
          options: Options(contentType: 'multipart/form-data', sendTimeout: ApiConfig.uploadTimeout, receiveTimeout: ApiConfig.uploadTimeout),
          onSendProgress: (sent, total) {
            if (onProgress != null && total > 0) onProgress(sent / total);
          },
        ),
      );

  /// Download raw bytes (used for the PDF report).
  Future<Uint8List> getBytes(String path, {Map<String, dynamic>? query}) async {
    final data = await _send(
      () => _dio.get<List<int>>(path, queryParameters: _clean(query), options: Options(responseType: ResponseType.bytes)),
    );
    return Uint8List.fromList(data as List<int>);
  }

  Map<String, dynamic>? _clean(Map<String, dynamic>? query) {
    if (query == null) return null;
    return Map.of(query)..removeWhere((_, value) => value == null || (value is String && value.isEmpty));
  }

  Future<dynamic> _send(Future<Response> Function() request) async {
    try {
      final response = await request();
      return response.data;
    } on DioException catch (error) {
      throw _toApiException(error);
    }
  }

  ApiException _toApiException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiException('The server took too long to respond. Please try again.', isNetworkError: true);
      case DioExceptionType.connectionError:
        return ApiException(
          'Cannot reach the CrickSense server at ${ApiConfig.baseUrl}. Check your internet connection and that the backend is running.',
          isNetworkError: true,
        );
      case DioExceptionType.cancel:
        return ApiException('The request was cancelled.');
      default:
        break;
    }
    final status = error.response?.statusCode;
    if (status == 401 && onUnauthorized != null) onUnauthorized!();
    return ApiException(_detailMessage(error.response?.data) ?? 'Something went wrong (error $status).', statusCode: status);
  }

  /// FastAPI errors look like {"detail": "text"} or {"detail": [{"msg": "...", "loc": [...]}]}.
  static String? _detailMessage(dynamic data) {
    if (data is Map && data['detail'] != null) {
      final detail = data['detail'];
      if (detail is String) return detail;
      if (detail is List && detail.isNotEmpty) {
        final first = detail.first;
        if (first is Map && first['msg'] != null) {
          final msg = first['msg'].toString().replaceFirst('Value error, ', '');
          final loc = first['loc'];
          final field = loc is List && loc.length > 1 ? loc.last.toString().replaceAll('_', ' ') : null;
          return field == null ? msg : '$field: $msg';
        }
      }
    }
    return null;
  }
}
