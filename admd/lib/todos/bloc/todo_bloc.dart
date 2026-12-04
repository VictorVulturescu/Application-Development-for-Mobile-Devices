import 'package:flutter_bloc/flutter_bloc.dart';

import '../todo_repository.dart';
import 'todo_event.dart';
import '../../models/todo.dart';
import 'todo_state.dart';

class TodoBloc extends Bloc<TodoEvent, TodoState> {
  TodoBloc(this._repo) : super(TodoState()) {
    on<LoadTodos>(_onLoad);
    on<AddTodo>(_onAdd);
    on<ToggleTodo>(_onToggle);
    on<RemoveTodo>(_onRemove);
    on<UndoRemoveTodo>(_onUndo);
    on<ForgetRemovedTodo>((event, emit) => _removed.remove(event.id));
  }

  final TodoRepository _repo;
  final _removed = <int, Todo>{};
  int _nextId = 1;

  Future<void> _onLoad(LoadTodos event, Emitter<TodoState> emit) async {
    if (isClosed || state.loading) return;
    emit(state.copyWith(loading: true, clearError: true, logs: []));
    try {
      final todos = await _repo.fetchTodos(
        demoFailure: event.demoFailure,
        onLog: (message) {
          if (!isClosed && !emit.isDone) {
            emit(state.copyWith(logs: [...state.logs, message]));
          }
        },
      );
      if (isClosed || emit.isDone) return;
      for (final todo in todos) {
        if (_nextId <= todo.id) _nextId = todo.id + 1;
      }
      _removed.clear();
      emit(state.copyWith(todos: todos, loading: false));
    } catch (_) {
      if (!isClosed && !emit.isDone) {
        emit(
          state.copyWith(
            loading: false,
            error: 'Could not load todos. Try again.',
          ),
        );
      }
    }
  }

  void _onAdd(AddTodo event, Emitter<TodoState> emit) {
    final title = event.title;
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

  void _onToggle(ToggleTodo event, Emitter<TodoState> emit) => emit(
    state.copyWith(
      todos: [
        for (final todo in state.todos)
          if (todo.id == event.id)
            todo.copyWith(completed: !todo.completed)
          else
            todo,
      ],
    ),
  );

  void _onRemove(RemoveTodo event, Emitter<TodoState> emit) {
    final id = event.id;
    final matches = state.todos.where((todo) => todo.id == id);
    if (matches.isEmpty) return;
    _removed[id] = matches.first;
    emit(
      state.copyWith(
        todos: state.todos.where((todo) => todo.id != id).toList(),
      ),
    );
  }

  void _onUndo(UndoRemoveTodo event, Emitter<TodoState> emit) {
    final id = event.id;
    final todo = _removed.remove(id);
    if (todo == null) return;
    final todos = [...state.todos];
    final next = todos.indexWhere((item) => item.id > id);
    todos.insert(next < 0 ? todos.length : next, todo);
    emit(state.copyWith(todos: todos));
  }

  @override
  Future<void> close() {
    _repo.cancelRequests();
    return super.close();
  }
}
