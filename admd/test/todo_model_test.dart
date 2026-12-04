import 'package:admd/models/todo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const json = <String, dynamic>{
    'userId': 1,
    'id': 2,
    'title': 'Read lab 4',
    'completed': false,
  };

  test('Generated JSON preserves every API field', () {
    final todo = Todo.fromJson(json);
    expect(todo.userId, 1);
    expect(todo.id, 2);
    expect(todo.title, 'Read lab 4');
    expect(todo.completed, isFalse);
    expect(todo.toJson(), json);
    expect(Todo.fromJson(todo.toJson()), todo);
  });

  test('Equality includes every field', () {
    final a = Todo.fromJson(json);
    final b = Todo.fromJson(Map<String, dynamic>.of(json));
    expect(identical(a, b), isFalse);
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    for (final entry in <String, dynamic>{
      'userId': 3,
      'id': 4,
      'title': 'Another task',
      'completed': true,
    }.entries) {
      expect(Todo.fromJson({...json, entry.key: entry.value}), isNot(a));
    }
  });
}
