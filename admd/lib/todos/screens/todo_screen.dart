import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/todo.dart';
import '../bloc/todo_bloc.dart';
import '../bloc/todo_event.dart';
import '../bloc/todo_state.dart';

class TodoScreen extends StatefulWidget {
  const TodoScreen({super.key});

  @override
  State<TodoScreen> createState() => _TodoScreenState();
}

class _TodoScreenState extends State<TodoScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  void _add() {
    if (_input.text.trim().isEmpty) return;
    context.read<TodoBloc>().add(AddTodo(_input.text));
    _input.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  void _remove(Todo todo) {
    final bloc = context.read<TodoBloc>();
    bloc.add(RemoveTodo(todo.id));
    final messenger = ScaffoldMessenger.of(context);
    messenger.removeCurrentSnackBar();
    messenger
        .showSnackBar(
          SnackBar(
            content: Text('Deleted "${todo.title}"'),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () {
                if (!bloc.isClosed) bloc.add(UndoRemoveTodo(todo.id));
              },
            ),
          ),
        )
        .closed
        .then((_) {
          if (!bloc.isClosed) bloc.add(ForgetRemovedTodo(todo.id));
        });
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TodoBloc, TodoState>(
      builder: (context, state) => Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: state.loading
                        ? null
                        : () => context.read<TodoBloc>().add(LoadTodos()),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Load todos'),
                  ),
                  TextButton(
                    onPressed: state.loading
                        ? null
                        : () => context.read<TodoBloc>().add(
                            LoadTodos(demoFailure: true),
                          ),
                    child: const Text('Demo failed request'),
                  ),
                ],
              ),
              if (state.loading) const LinearProgressIndicator(),
              if (state.error != null)
                Text(state.error!, style: const TextStyle(color: Colors.red)),
              if (state.logs.isNotEmpty)
                SizedBox(
                  height: 120,
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: state.logs.map((line) => Text(line)).toList(),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _input,
                  decoration: const InputDecoration(
                    labelText: 'New todo',
                    hintText: 'What do you need to do?',
                    border: OutlineInputBorder(),
                  ),
                  textInputAction: TextInputAction.done,
                  enabled: !state.loading,
                  onSubmitted: (_) => _add(),
                ),
              ),
              Expanded(
                child: state.todos.isEmpty
                    ? const Center(
                        child: Text(
                          'No todos yet. Tap Load todos or add your first task.',
                        ),
                      )
                    : ListView.builder(
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                        itemCount: state.todos.length,
                        itemBuilder: (context, index) {
                          final todo = state.todos[index];
                          return Dismissible(
                            key: ValueKey(todo.id),
                            direction: DismissDirection.endToStart,
                            onDismissed: (_) => _remove(todo),
                            background: Container(
                              alignment: AlignmentDirectional.centerEnd,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                              ),
                              color: Colors.red,
                              child: const Icon(
                                Icons.delete,
                                color: Colors.white,
                              ),
                            ),
                            child: TodoTile(todo: todo),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: state.loading ? null : _add,
          tooltip: 'Add todo',
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}

class TodoTile extends StatelessWidget {
  const TodoTile({super.key, required this.todo});
  final Todo todo;

  @override
  Widget build(BuildContext context) => Card(
    child: CheckboxListTile(
      value: todo.completed,
      onChanged: (_) => context.read<TodoBloc>().add(ToggleTodo(todo.id)),
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(
        todo.title,
        style: TextStyle(
          decoration: todo.completed ? TextDecoration.lineThrough : null,
        ),
      ),
    ),
  );
}
