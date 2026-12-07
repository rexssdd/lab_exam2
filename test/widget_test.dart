import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lab_exam2/main.dart';
import 'package:lab_exam2/todo_repository.dart';

void main() {
  testWidgets('validates input and supports task create, edit, and delete', (
    tester,
  ) async {
    final repository = MemoryTaskRepository();
    addTearDown(repository.dispose);
    await tester.pumpWidget(MyApp(repository: repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add task'));
    await tester.pump();
    expect(find.text('Please enter a task.'), findsOneWidget);
    expect(repository.tasks, isEmpty);

    await tester.enterText(find.byType(TextField), 'Buy groceries');
    await tester.tap(find.byTooltip('Add task'));
    await tester.pumpAndSettle();
    expect(find.text('Buy groceries'), findsOneWidget);
    expect(repository.tasks, hasLength(1));

    await tester.tap(find.byTooltip('Edit Buy groceries'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Buy oat milk');
    await tester.tap(find.byTooltip('Update task'));
    await tester.pumpAndSettle();
    expect(find.text('Buy oat milk'), findsOneWidget);
    expect(find.text('Buy groceries'), findsNothing);
    expect(repository.tasks.single.title, 'Buy oat milk');

    await tester.tap(find.byTooltip('Delete Buy oat milk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(repository.tasks, isEmpty);
    expect(find.text('No tasks yet'), findsOneWidget);
  });
}

class MemoryTaskRepository implements TaskRepository {
  final List<TodoTask> tasks = [];
  final StreamController<List<TodoTask>> _updates =
      StreamController<List<TodoTask>>.broadcast();
  var _nextId = 0;

  @override
  Stream<List<TodoTask>> watchTasks() async* {
    yield List.unmodifiable(tasks);
    yield* _updates.stream;
  }

  void _notify() => _updates.add(List.unmodifiable(tasks));

  @override
  Future<void> addTask(String title) async {
    tasks.add(
      TodoTask(id: '${_nextId++}', title: title, createdAt: DateTime.now()),
    );
    _notify();
  }

  @override
  Future<void> updateTask(String id, String title) async {
    final index = tasks.indexWhere((task) => task.id == id);
    final currentTask = tasks[index];
    tasks[index] = TodoTask(
      id: currentTask.id,
      title: title,
      createdAt: currentTask.createdAt,
    );
    _notify();
  }

  @override
  Future<void> deleteTask(String id) async {
    tasks.removeWhere((task) => task.id == id);
    _notify();
  }

  Future<void> dispose() => _updates.close();
}
