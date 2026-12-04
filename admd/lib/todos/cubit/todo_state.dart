import 'package:equatable/equatable.dart';

import '../../models/todo.dart';

class TodoState extends Equatable {
  TodoState({
    List<Todo> todos = const [],
    this.loading = false,
    this.error,
    List<String> logs = const [],
  }) : todos = List.unmodifiable(todos),
       logs = List.unmodifiable(logs);

  final List<Todo> todos;
  final bool loading;
  final String? error;
  final List<String> logs;

  TodoState copyWith({
    List<Todo>? todos,
    bool? loading,
    String? error,
    bool clearError = false,
    List<String>? logs,
  }) => TodoState(
    todos: todos ?? this.todos,
    loading: loading ?? this.loading,
    error: clearError ? null : error ?? this.error,
    logs: logs ?? this.logs,
  );

  @override
  List<Object?> get props => [todos, loading, error, logs];
}
