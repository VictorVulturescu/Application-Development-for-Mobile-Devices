import 'package:admd/models/todo.dart';

void main() {
  final a = Todo.fromJson({
    'userId': 1,
    'id': 1,
    'title': 'Read lab 4',
    'completed': false,
  });
  final b = Todo.fromJson(a.toJson());
  // Console output is the purpose of this lab demonstration.
  // ignore: avoid_print
  print(a == b); // true: separate instances with identical fields.
}
