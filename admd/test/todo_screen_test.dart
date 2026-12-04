import 'package:admd/api/todo_api.dart';
import 'package:admd/todos/bloc/todo_bloc.dart';
import 'package:admd/todos/todo_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:admd/models/todo.dart';
import 'package:dio/dio.dart';
import 'package:admd/screens/todo_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class EmptyTodoApi extends TodoApi {
  @override
  Future<List<Todo>> fetchTodos({
    bool demoFailure = false,
    RetryLog? onLog,
    CancelToken? cancelToken,
  }) async => [];
}

class LoadedTodoApi extends TodoApi {
  @override
  Future<List<Todo>> fetchTodos({
    bool demoFailure = false,
    RetryLog? onLog,
    CancelToken? cancelToken,
  }) async {
    onLog?.call('Attempt 1/5');
    if (demoFailure) throw StateError('Demo failed');
    return [
      const Todo(userId: 1, id: 1, title: 'Loaded task', completed: true),
    ];
  }
}

void main() {
  testWidgets('Loaded todos render and failed demo preserves them', (
    tester,
  ) async {
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => TodoBloc(TodoRepository(api: LoadedTodoApi())),
        child: const MaterialApp(home: TodoScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Loaded task'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await tester.tap(find.text('Load todos'));
    await tester.pumpAndSettle();
    expect(find.text('Loaded task'), findsOneWidget);
    expect(
      tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
      isTrue,
    );
    await tester.tap(find.text('Demo failed request'));
    await tester.pumpAndSettle();
    expect(find.text('Could not load todos. Try again.'), findsOneWidget);
    expect(find.text('Loaded task'), findsOneWidget);
    expect(find.text('Attempt 1/5'), findsOneWidget);
    await tester.tap(find.text('Load todos'));
    await tester.pumpAndSettle();
    expect(find.text('Could not load todos. Try again.'), findsNothing);
    expect(find.text('Loaded task'), findsOneWidget);
  });
  // SnackBar may also use a Dismissible internally; count only todo rows.
  final todoRows = find.ancestor(
    of: find.byType(TodoTile),
    matching: find.byType(Dismissible),
  );
  testWidgets('Todo tab adds trimmed tasks and toggles them independently', (
    tester,
  ) async {
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => TodoBloc(TodoRepository(api: EmptyTodoApi())),
        child: const MaterialApp(home: TodoScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('No todos yet. Tap Load todos or add your first task.'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), '   ');
    await tester.tap(find.byTooltip('Add todo'));
    await tester.pumpAndSettle();
    expect(find.byType(CheckboxListTile), findsNothing);

    for (final title in ['  Read lab 3  ', 'Try DevTools']) {
      await tester.enterText(find.byType(TextField), title);
      await tester.tap(find.byTooltip('Add todo'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Read lab 3'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '',
    );
    await tester.tap(find.text('Read lab 3'));
    await tester.pump();
    final tiles = tester
        .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
        .toList();
    expect(tiles[0].value, isTrue);
    expect(tiles[1].value, isFalse);
    await tester.tap(find.text('Read lab 3'));
    await tester.pump();
    expect(
      tester
          .widget<CheckboxListTile>(find.byType(CheckboxListTile).first)
          .value,
      isFalse,
    );
  });
  testWidgets('Swipe and undo preserve row order and checked state', (
    tester,
  ) async {
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => TodoBloc(TodoRepository(api: EmptyTodoApi())),
        child: const MaterialApp(home: TodoScreen()),
      ),
    );
    await tester.pumpAndSettle();
    for (final title in ['First', 'Middle', 'Last']) {
      await tester.enterText(find.byType(TextField), title);
      await tester.tap(find.byTooltip('Add todo'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Middle'));
    await tester.pump();
    final middle = find.ancestor(
      of: find.text('Middle'),
      matching: find.byType(Dismissible),
    );
    await tester.drag(middle, const Offset(600, 0));
    await tester.pumpAndSettle();
    expect(todoRows, findsNWidgets(3));
    await tester.drag(middle, const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text('Middle'), findsNothing);
    expect(todoRows, findsNWidgets(2));
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    final tiles = tester
        .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
        .toList();
    expect(tiles.map((tile) => (tile.title! as Text).data), [
      'First',
      'Middle',
      'Last',
    ]);
    expect(tiles[1].value, isTrue);
    for (final title in ['First', 'Middle', 'Last']) {
      await tester.drag(
        find.ancestor(of: find.text(title), matching: find.byType(Dismissible)),
        const Offset(-600, 0),
      );
      await tester.pumpAndSettle();
    }
    expect(
      find.text('No todos yet. Tap Load todos or add your first task.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Last'), findsOneWidget);
    expect(todoRows, findsOneWidget);
  });
}
