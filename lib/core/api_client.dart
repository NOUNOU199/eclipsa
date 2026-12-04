import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../shared/repositories.dart';

abstract interface class AccessTokenSource {
  Future<String?> currentToken();
}

class NoAccessToken implements AccessTokenSource {
  const NoAccessToken();
  @override
  Future<String?> currentToken() async => null;
}

class ApiPage<T> {
  const ApiPage({required this.items, this.nextCursor});
  final List<T> items;
  final String? nextCursor;
}

final accessTokenProvider = Provider<AccessTokenSource>(
  (ref) => const NoAccessToken(),
);
final apiClientProvider = Provider((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: const String.fromEnvironment('ASTROGAZE_API_BASE_URL'),
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 20),
      sendTimeout: const Duration(seconds: 20),
      responseType: ResponseType.json,
      headers: {'Accept': 'application/json'},
    ),
  );
  ref.onDispose(dio.close);
  return ApiClient(dio, ref.watch(accessTokenProvider));
});

class ApiClient {
  ApiClient(this._dio, this._tokens);
  final Dio _dio;
  final AccessTokenSource _tokens;

  Future<T> request<T>(
    String path,
    T Function(Object? body) decode, {
    String method = 'GET',
    Object? body,
    Map<String, dynamic>? query,
    CancelToken? cancelToken,
  }) async {
    if (_dio.options.baseUrl.isEmpty) {
      throw const FeatureException('API base URL is unavailable.');
    }
    final token = await _tokens.currentToken();
    try {
      final response = await _dio.request<Object?>(
        path,
        data: body,
        queryParameters: query,
        cancelToken: cancelToken,
        options: Options(
          method: method,
          headers: {if (token != null) 'Authorization': 'Bearer $token'},
        ),
      );
      return decode(response.data);
    } on DioException catch (error) {
      throw switch (error.type) {
        DioExceptionType.connectionError => const FeatureException(
          'Could not reach the service.',
          offline: true,
        ),
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout => const FeatureException(
          'The request timed out. Try again.',
        ),
        DioExceptionType.cancel => const FeatureException(
          'The request was cancelled.',
        ),
        _ when error.response?.statusCode == 401 => const FeatureException(
          'Sign in again to continue.',
        ),
        _ => const FeatureException(
          'The service could not complete the request.',
        ),
      };
    } on FormatException {
      throw const FeatureException(
        'The service returned data in an unexpected format.',
      );
    } on TypeError {
      throw const FeatureException(
        'The service returned data in an unexpected format.',
      );
    }
  }
}
