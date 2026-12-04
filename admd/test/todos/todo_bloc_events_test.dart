import 'package:admd/models/todo.dart';
import 'package:admd/todos/bloc/todo_bloc.dart';
import 'package:admd/todos/bloc/todo_event.dart';
import 'package:admd/todos/bloc/todo_state.dart';
import 'package:admd/todos/todo_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeRepository extends TodoRepository {
  @override
  Future<List<Todo>> fetchTodos({
    bool demoFailure = false,
    void Function(String)? onLog,
  }) async => [
    const Todo(userId: 1, id: 200, title: 'API task', completed: true),
  ];
}

void main() {
  test('Events add, toggle, remove and restore in order', () async {
    final bloc = TodoBloc(FakeRepository());
    addTearDown(bloc.close);
    const todo = Todo(userId: 1, id: 1, title: 'Milk', completed: false);
    final expectation = expectLater(
      bloc.stream.take(4),
      emitsInOrder([
        TodoState(todos: [todo]),
        TodoState(todos: [todo.copyWith(completed: true)]),
        TodoState(),
        TodoState(todos: [todo.copyWith(completed: true)]),
      ]),
    );
    bloc
      ..add(AddTodo(' Milk '))
      ..add(ToggleTodo(1))
      ..add(RemoveTodo(1))
      ..add(UndoRemoveTodo(1));
    await expectation;
  });

  test('Load event uses the repository then allocates unique IDs', () async {
    final bloc = TodoBloc(FakeRepository());
    addTearDown(bloc.close);
    final loaded = bloc.stream.firstWhere(
      (s) => !s.loading && s.todos.isNotEmpty,
    );
    bloc.add(LoadTodos());
    expect((await loaded).todos.single.id, 200);
    final added = bloc.stream.firstWhere((s) => s.todos.length == 2);
    bloc.add(AddTodo('Local'));
    expect((await added).todos.last.id, 201);
  });
}
