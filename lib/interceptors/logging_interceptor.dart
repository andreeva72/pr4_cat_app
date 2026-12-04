import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class LoggingInterceptor extends Interceptor {
  LoggingInterceptor(this.token);
  String token;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (token.trim().isEmpty) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: 'Добавьте свой ключ через кнопку «Ключ API».',
        ),
      );
      return;
    }
    options.headers['X-Api-Key'] = token.trim();
    if (kDebugMode) {
      debugPrint('REQUEST[${options.method}] => PATH: ${options.path}');
    }
    super.onRequest(options, handler);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint(
        'RESPONSE[${response.statusCode}] => PATH: ${response.requestOptions.path}',
      );
    }
    super.onResponse(response, handler);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint(
        'ERROR[${err.response?.statusCode ?? err.type.name}] => PATH: ${err.requestOptions.path}',
      );
    }
    super.onError(err, handler);
  }
}
