import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class ApiSession {
  String _key = const String.fromEnvironment('NINJAS_API_KEY');

  String get apiKey => _key.trim();
  bool get hasKey => apiKey.isNotEmpty;

  void setKey(String value) => _key = value.trim();
}

class NetworkInterceptor extends Interceptor {
  NetworkInterceptor(this.session);

  final ApiSession session;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (!session.hasKey) {
      handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.cancel,
          error: 'Не указан API-ключ',
        ),
      );
      return;
    }
    options.headers['X-Api-Key'] = session.apiKey;
    if (kDebugMode) {
      debugPrint('REQUEST[${options.method}] => PATH: ${options.path}');
    }
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint(
        'RESPONSE[${response.statusCode}] => PATH: ${response.requestOptions.path}',
      );
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint(
        'ERROR[${err.response?.statusCode ?? err.type.name}] => PATH: ${err.requestOptions.path}',
      );
    }
    handler.next(err);
  }
}
