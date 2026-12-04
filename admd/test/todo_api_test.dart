import 'dart:convert';
import 'dart:typed_data';

import 'package:admd/api/todo_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.status);
  final int status;
  int calls = 0;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    return ResponseBody.fromString(
      jsonEncode(
        status == 200
            ? [
                {'userId': 1, 'id': 7, 'title': 'From API', 'completed': true},
              ]
            : {},
      ),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('Fetch maps JSON and normal 404 stops immediately', () async {
    final adapter = FakeAdapter(200);
    final dio = Dio()..httpClientAdapter = adapter;
    final api = TodoApi(dio: dio);
    final todos = await api.fetchTodos();
    expect(todos.single.id, 7);
    expect(todos.single.completed, isTrue);
    final missing = FakeAdapter(404);
    dio.httpClientAdapter = missing;
    await expectLater(api.fetchTodos(), throwsA(isA<DioException>()));
    expect(missing.calls, 1);
  });

  test('Retry is bounded and delays grow with jitter', () async {
    var calls = 0;
    final delays = <Duration>[];
    await expectLater(
      withRetry<void>(
        () async {
          calls++;
          throw StateError('temporary failure');
        },
        shouldRetry: (_) => true,
        sleep: (delay) async {
          delays.add(delay);
        },
      ),
      throwsStateError,
    );
    expect(calls, 5);
    expect(delays.length, 4);
    for (var i = 0; i < delays.length; i++) {
      final base = 400 * (1 << i);
      expect(delays[i].inMilliseconds, inInclusiveRange(base, base * 2 - 1));
    }
  });
}
