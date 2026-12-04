sealed class TodoEvent {}

class LoadTodos extends TodoEvent {
  LoadTodos({this.demoFailure = false});
  final bool demoFailure;
}

class AddTodo extends TodoEvent {
  AddTodo(this.title);
  final String title;
}

class ToggleTodo extends TodoEvent {
  ToggleTodo(this.id);
  final int id;
}

class RemoveTodo extends TodoEvent {
  RemoveTodo(this.id);
  final int id;
}

class UndoRemoveTodo extends TodoEvent {
  UndoRemoveTodo(this.id);
  final int id;
}

class ForgetRemovedTodo extends TodoEvent {
  ForgetRemovedTodo(this.id);
  final int id;
}
