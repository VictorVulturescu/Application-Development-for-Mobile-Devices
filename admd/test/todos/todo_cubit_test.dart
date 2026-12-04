import 'dart:async';

import 'package:admd/api/todo_api.dart';
import 'package:admd/models/todo.dart';
import 'package:admd/todos/cubit/todo_cubit.dart';
import 'package:admd/todos/cubit/todo_state.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class PendingApi extends TodoApi {
  final response = Completer<List<Todo>>();
  @override
  Future<List<Todo>> fetchTodos({
    bool demoFailure = false,
    RetryLog? onLog,
    CancelToken? cancelToken,
  }) => response.future;
}

void main() {
  test('States compare by value and protect their list', () {
    final a = TodoState(
      todos: [const Todo(userId: 1, id: 1, title: 'Milk', completed: false)],
    );
    final b = TodoState(todos: [Todo.fromJson(a.todos.single.toJson())]);
    expect(a, b);
    expect(a, isNot(a.copyWith(loading: true)));
    expect(() => a.todos.clear(), throwsUnsupportedError);
  });

  test('Add, toggle, remove and undo emit new immutable states', () async {
    final cubit = TodoCubit();
    addTearDown(cubit.close);
    cubit.add('   ');
    expect(cubit.state.todos, isEmpty);
    cubit.add(' Milk ');
    final beforeToggle = cubit.state;
    final id = beforeToggle.todos.single.id;
    cubit.toggle(id);
    expect(beforeToggle.todos.single.completed, isFalse);
    expect(cubit.state.todos.single.completed, isTrue);
    expect(cubit.state.todos.single.title, 'Milk');
    cubit.remove(id);
    expect(cubit.state.todos, isEmpty);
    cubit.undo(id);
    expect(cubit.state.todos.single.completed, isTrue);
  });

  test(
    'Load emits loading, maps data and allocates unique local IDs',
    () async {
      final api = PendingApi();
      final cubit = TodoCubit(api: api);
      addTearDown(cubit.close);
      final load = cubit.load();
      expect(cubit.state.loading, isTrue);
      api.response.complete([
        const Todo(userId: 1, id: 200, title: 'API', completed: true),
      ]);
      await load;
      expect(cubit.state.loading, isFalse);
      expect(cubit.state.todos.single.completed, isTrue);
      cubit.add('Local');
      expect(cubit.state.todos.last.id, 201);
    },
  );

  test('Failed load preserves todos and reports an error', () async {
    final api = PendingApi();
    final cubit = TodoCubit(api: api)..add('Keep me');
    addTearDown(cubit.close);
    final load = cubit.load();
    api.response.completeError(StateError('offline'));
    await load;
    expect(cubit.state.todos.single.title, 'Keep me');
    expect(cubit.state.error, isNotNull);
    expect(cubit.state.loading, isFalse);
  });

  test('A load finishing after close does not emit', () async {
    final api = PendingApi();
    final cubit = TodoCubit(api: api);
    final load = cubit.load();
    await cubit.close();
    api.response.complete([]);
    await load;
    expect(cubit.isClosed, isTrue);
  });
}
