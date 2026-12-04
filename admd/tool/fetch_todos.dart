import 'package:admd/api/todo_api.dart';

Future<void> main(List<String> args) async {
  final todos = await TodoApi().fetchTodos(
    demoFailure: args.contains('--fail'),
    // ignore: avoid_print
    onLog: print,
  );
  // ignore: avoid_print
  print('Loaded ${todos.length} todos; first: ${todos.first.title}');
}
