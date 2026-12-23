import 'package:dio/dio.dart';

import 'api_exception.dart';

typedef Json = Map<String, dynamic>;

/// Sends JSON to the backend and turns every failure into an [ApiException].
class ApiClient {
  ApiClient({
    required String baseUrl,
    String? token,
    this.onUnauthorized,
    Dio? dio,
  }) : _dio = dio ?? Dio() {
    _dio.options
      ..baseUrl = baseUrl
      ..connectTimeout = const Duration(seconds: 8)
      ..sendTimeout = const Duration(seconds: 8)
      ..receiveTimeout = const Duration(seconds: 8)
      ..headers = {if (token != null) 'Authorization': 'Bearer $token'};
  }

  final Dio _dio;

  /// Called when the backend no longer accepts the token.
  final void Function()? onUnauthorized;

  Future<T> get<T>(String path, T Function(Json json) parse) =>
      _send('GET', path, null, parse);

  Future<T> post<T>(String path, Json body, T Function(Json json) parse) =>
      _send('POST', path, body, parse);

  void close() => _dio.close();

  Future<T> _send<T>(
    String method,
    String path,
    Json? body,
    T Function(Json json) parse,
  ) async {
    try {
      final response = await _dio.request<dynamic>(
        path,
        data: body,
        options: Options(method: method),
      );
      final data = response.data;
      return parse(data is Json ? data : const {});
    } on DioException catch (error) {
      final failure = _toApiException(error);
      if (failure.isUnauthorized) onUnauthorized?.call();
      throw failure;
    } on TypeError {
      throw const ApiException('The server sent an unexpected reply.');
    } on FormatException {
      throw const ApiException('The server sent an unexpected reply.');
    }
  }

  ApiException _toApiException(DioException error) {
    final response = error.response;
    if (response == null) {
      return const ApiException(
        'Cannot reach the server. Check your connection and the server address.',
      );
    }
    final data = response.data;
    final details = data is Json ? data['error'] : null;
    if (details is! Json) {
      return ApiException(
        'The server could not handle this request (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }
    // For a rejected form, the first field's message says more than the summary.
    final fields = details['fields'];
    final firstField = fields is List && fields.isNotEmpty
        ? fields.first
        : null;
    return ApiException(
      (firstField is Json ? firstField['message'] : details['message'])
          as String,
      code: details['code'] as String?,
      statusCode: response.statusCode,
    );
  }
}
