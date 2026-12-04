import 'package:dio/dio.dart';

import '../api/todo_api.dart';
import '../models/todo.dart';

/// The feature's network boundary, reusing Lab 4's HTTP and retry code.
class TodoRepository {
  TodoRepository({TodoApi? api}) : _api = api ?? TodoApi();
  final TodoApi _api;
  final _cancel = CancelToken();

  Future<List<Todo>> fetchTodos({
    bool demoFailure = false,
    void Function(String)? onLog,
  }) => _api.fetchTodos(
    demoFailure: demoFailure,
    onLog: onLog,
    cancelToken: _cancel,
  );

  void cancelRequests() => _cancel.cancel('Todo feature closed');
}
