import 'dart:math';

import 'package:dio/dio.dart';

import '../models/todo.dart';

typedef RetryLog = void Function(String message);

Future<T> withRetry<T>(
  Future<T> Function() operation, {
  required bool Function(Object error) shouldRetry,
  RetryLog? onLog,
  int maxAttempts = 5,
  Random? random,
  Future<void> Function(Duration)? sleep,
}) async {
  if (maxAttempts < 1) throw ArgumentError.value(maxAttempts, 'maxAttempts');
  final jitter = random ?? Random();
  final wait = sleep ?? Future<void>.delayed;
  for (var attempt = 1; ; attempt++) {
    onLog?.call('Attempt $attempt/$maxAttempts');
    try {
      final result = await operation();
      onLog?.call('Success on attempt $attempt');
      return result;
    } catch (error) {
      if (attempt == maxAttempts || !shouldRetry(error)) {
        onLog?.call('Stopped after attempt $attempt: $error');
        rethrow;
      }
      final base = 400 * (1 << (attempt - 1));
      final delay = base + jitter.nextInt(base);
      onLog?.call('Attempt $attempt failed; retry in $delay ms');
      await wait(Duration(milliseconds: delay));
    }
  }
}

class TodoApi {
  TodoApi({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: 'https://jsonplaceholder.typicode.com',
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 10),
            ),
          );

  final Dio _dio;

  Future<List<Todo>> fetchTodos({
    bool demoFailure = false,
    RetryLog? onLog,
    CancelToken? cancelToken,
  }) async {
    final path = demoFailure ? '/nope' : '/todos';
    onLog?.call('GET $path${demoFailure ? ' (404 retry demonstration)' : ''}');
    final response = await withRetry(
      () => _dio.get<List<dynamic>>(path, cancelToken: cancelToken),
      onLog: onLog,
      shouldRetry: (error) {
        if (error is! DioException || CancelToken.isCancel(error)) return false;
        final status = error.response?.statusCode;
        // Retrying 404 is deliberately enabled only for the lab demo.
        if (demoFailure && status == 404) return true;
        return error.type == DioExceptionType.connectionError ||
            error.type == DioExceptionType.connectionTimeout ||
            error.type == DioExceptionType.sendTimeout ||
            error.type == DioExceptionType.receiveTimeout ||
            status == 408 ||
            status == 429 ||
            (status != null && status >= 500);
      },
    );
    return response.data!
        .map((json) => Todo.fromJson(json as Map<String, dynamic>))
        .toList();
  }
}
