import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../api/todo_api.dart';
import '../../models/todo.dart';
import 'todo_state.dart';

class TodoCubit extends Cubit<TodoState> {
  TodoCubit({TodoApi? api}) : _api = api ?? TodoApi(), super(TodoState());

  final TodoApi _api;
  final _cancel = CancelToken();
  final _removed = <int, Todo>{};
  int _nextId = 1;

  Future<void> load({bool demoFailure = false}) async {
    if (isClosed || state.loading) return;
    emit(state.copyWith(loading: true, clearError: true, logs: []));
    try {
      final todos = await _api.fetchTodos(
        demoFailure: demoFailure,
        cancelToken: _cancel,
        onLog: (message) {
          if (!isClosed) emit(state.copyWith(logs: [...state.logs, message]));
        },
      );
      if (isClosed) return;
      for (final todo in todos) {
        if (_nextId <= todo.id) _nextId = todo.id + 1;
      }
      _removed.clear();
      emit(state.copyWith(todos: todos, loading: false));
    } catch (_) {
      if (!isClosed) {
        emit(
          state.copyWith(
            loading: false,
            error: 'Could not load todos. Try again.',
          ),
        );
      }
    }
  }

  void add(String title) {
    if (state.loading || title.trim().isEmpty) return;
    emit(
      state.copyWith(
        todos: [
          ...state.todos,
          Todo(userId: 1, id: _nextId++, title: title.trim(), completed: false),
        ],
      ),
    );
  }

  void toggle(int id) => emit(
    state.copyWith(
      todos: [
        for (final todo in state.todos)
          if (todo.id == id)
            todo.copyWith(completed: !todo.completed)
          else
            todo,
      ],
    ),
  );

  void remove(int id) {
    final matches = state.todos.where((todo) => todo.id == id);
    if (matches.isEmpty) return;
    _removed[id] = matches.first;
    emit(
      state.copyWith(
        todos: state.todos.where((todo) => todo.id != id).toList(),
      ),
    );
  }

  void undo(int id) {
    final todo = _removed.remove(id);
    if (todo == null) return;
    final todos = [...state.todos];
    final next = todos.indexWhere((item) => item.id > id);
    todos.insert(next < 0 ? todos.length : next, todo);
    emit(state.copyWith(todos: todos));
  }

  void forgetRemoved(int id) => _removed.remove(id);

  @override
  Future<void> close() {
    _cancel.cancel('Todo cubit closed');
    return super.close();
  }
}
