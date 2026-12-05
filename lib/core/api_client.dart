import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../shared/repositories.dart';

typedef AccessSession = ({String observerId, String token});

abstract interface class AccessTokenSource {
  AccessSession? get currentSession;
  Future<AccessSession?> renew(AccessSession rejected);
  Future<void> discard(AccessSession rejected);
}

class NoAccessToken implements AccessTokenSource {
  const NoAccessToken();
  @override
  AccessSession? get currentSession => null;

  @override
  Future<AccessSession?> renew(AccessSession rejected) async => null;

  @override
  Future<void> discard(AccessSession rejected) async {}
}

class ApiPage<T> {
  const ApiPage({required this.items, this.nextCursor});
  final List<T> items;
  final String? nextCursor;
}

final apiBaseUrlProvider = Provider<String>(
  (ref) => const String.fromEnvironment('ASTROGAZE_API_BASE_URL'),
);

final accessTokenProvider = Provider<AccessTokenSource>(
  (ref) => const NoAccessToken(),
);
final apiClientProvider = Provider((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: ref.watch(apiBaseUrlProvider),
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
    String? observerId,
  }) async {
    if (_dio.options.baseUrl.isEmpty) {
      throw const FeatureException('API base URL is unavailable.');
    }
    if (observerId != null &&
        (!path.startsWith('/') || path.startsWith('//'))) {
      throw ArgumentError.value(path, 'path', 'Expected a relative API route.');
    }
    var session = observerId == null ? null : _tokens.currentSession;
    if (observerId != null && session?.observerId != observerId) {
      throw const FeatureException('Sign in again to continue.');
    }

    Future<Response<Object?>> send(AccessSession? session) =>
        _dio.request<Object?>(
          path,
          data: body,
          queryParameters: query,
          cancelToken: cancelToken,
          options: Options(
            method: method,
            followRedirects: session == null,
            headers: {
              if (session != null) 'Authorization': 'Bearer ${session.token}',
            },
          ),
        );

    try {
      Response<Object?> response;
      try {
        response = await send(session);
      } on DioException catch (error) {
        final rejected = session;
        if (error.response?.statusCode != 401 || rejected == null) rethrow;
        session = await _tokens.renew(rejected);
        if (session?.observerId != observerId) rethrow;
        response = await send(session);
      }
      return decode(response.data);
    } on DioException catch (error) {
      final rejected = session;
      if (error.response?.statusCode == 401 && rejected != null) {
        await _tokens.discard(rejected);
      }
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
        _ when error.response?.statusCode == 404 => const FeatureException(
          'This item is unavailable to your account.',
        ),
        _ when error.response?.statusCode == 503 => const FeatureException(
          'The service is temporarily unavailable. Try again.',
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
