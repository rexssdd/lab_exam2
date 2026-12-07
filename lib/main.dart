import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'todo_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    runApp(
      MyApp(repository: FirestoreTaskRepository(FirebaseFirestore.instance)),
    );
  } catch (error) {
    runApp(MyApp(firebaseError: error));
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.repository, this.firebaseError});

  final TaskRepository? repository;
  final Object? firebaseError;

  @override
  Widget build(BuildContext context) {
    const teal = Color(0xFF126D85);
    return MaterialApp(
      title: 'To-Do List',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: teal,
          primary: teal,
          surface: const Color(0xFFF7F9FA),
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F9FA),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF7F9FA),
          foregroundColor: Color(0xFF20272B),
          elevation: 0,
          centerTitle: false,
        ),
        useMaterial3: true,
      ),
      home: repository != null
          ? TaskPage(repository: repository!)
          : FirebaseSetupPage(error: firebaseError),
    );
  }
}

class TaskPage extends StatefulWidget {
  const TaskPage({super.key, required this.repository});

  final TaskRepository repository;

  @override
  State<TaskPage> createState() => _TaskPageState();
}

class _TaskPageState extends State<TaskPage> {
  final _taskController = TextEditingController();
  late final Stream<List<TodoTask>> _tasksStream;
  TodoTask? _editingTask;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _tasksStream = widget.repository.watchTasks();
  }

  @override
  void dispose() {
    _taskController.dispose();
    super.dispose();
  }

  Future<void> _saveTask() async {
    final title = _taskController.text.trim();
    if (title.isEmpty) {
      _showMessage('Please enter a task.');
      return;
    }

    setState(() => _isSaving = true);
    try {
      final taskBeingEdited = _editingTask;
      if (taskBeingEdited == null) {
        await widget.repository.addTask(title);
      } else {
        await widget.repository.updateTask(taskBeingEdited.id, title);
      }
      if (!mounted) return;
      _showMessage(taskBeingEdited == null ? 'Task added.' : 'Task updated.');
      _taskController.clear();
      setState(() => _editingTask = null);
    } catch (error) {
      _showMessage('Could not save task: $error');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _startEditing(TodoTask task) {
    setState(() {
      _editingTask = task;
      _taskController.text = task.title;
    });
  }

  void _cancelEditing() {
    setState(() {
      _editingTask = null;
      _taskController.clear();
    });
  }

  Future<void> _deleteTask(TodoTask task) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Are you sure you want to delete this task?'),
        content: Text('“${task.title}” will be permanently deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (shouldDelete != true) return;

    try {
      await widget.repository.deleteTask(task.id);
      if (!mounted) return;
      if (_editingTask?.id == task.id) _cancelEditing();
      _showMessage('Selected Task is deleted.');
    } catch (error) {
      _showMessage('Error: Could not delete task: $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final editing = _editingTask != null;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Labexam2_Lusica',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _taskController,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _isSaving ? null : _saveTask(),
                      decoration: InputDecoration(
                        hintText: editing
                            ? 'Update your task...'
                            : 'Add a new task...',
                        filled: true,
                        fillColor: const Color(0xFFEEF2F4),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Tooltip(
                    message: editing ? 'Update task' : 'Add task',
                    child: SizedBox(
                      height: 48,
                      width: 48,
                      child: FilledButton(
                        onPressed: _isSaving ? null : _saveTask,
                        style: FilledButton.styleFrom(
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(editing ? Icons.check : Icons.add, size: 25),
                      ),
                    ),
                  ),
                  if (editing) ...[
                    const SizedBox(width: 4),
                    IconButton(
                      onPressed: _isSaving ? null : _cancelEditing,
                      tooltip: 'Cancel edit',
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 22),
              Expanded(
                child: StreamBuilder<List<TodoTask>>(
                  stream: _tasksStream,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return _MessageState(
                        icon: Icons.cloud_off_outlined,
                        title: 'Error: Could not load tasks',
                        detail: '${snapshot.error}',
                      );
                    }
                    if (snapshot.connectionState == ConnectionState.waiting &&
                        !snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final tasks = snapshot.data ?? const <TodoTask>[];
                    if (tasks.isEmpty) {
                      return const _MessageState(
                        icon: Icons.checklist_rounded,
                        title: 'No tasks yet',
                        detail: 'Add a task above to get started.',
                      );
                    }
                    return ListView.separated(
                      itemCount: tasks.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final task = tasks[index];
                        return _TaskTile(
                          task: task,
                          onEdit: () => _startEditing(task),
                          onDelete: () => _deleteTask(task),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TaskTile extends StatelessWidget {
  const _TaskTile({
    required this.task,
    required this.onEdit,
    required this.onDelete,
  });

  final TodoTask task;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: const Color(0xFFF1F6F8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                task.title,
                style: const TextStyle(fontSize: 14, color: Color(0xFF384248)),
              ),
            ),
            IconButton(
              onPressed: onEdit,
              tooltip: 'Edit ${task.title}',
              color: const Color(0xFF78858A),
              icon: const Icon(Icons.edit_outlined, size: 20),
            ),
            IconButton(
              onPressed: onDelete,
              tooltip: 'Delete ${task.title}',
              color: const Color(0xFFE24B4B),
              icon: const Icon(Icons.delete_outline, size: 21),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 42, color: const Color(0xFF789098)),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              detail,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class FirebaseSetupPage extends StatelessWidget {
  const FirebaseSetupPage({super.key, this.error});

  final Object? error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('To-Do List')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_outlined, size: 48),
                const SizedBox(height: 16),
                Text(
                  'Firebase is not configured',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Add the Firebase platform configuration for this project. '
                  'See README.md for setup steps.',
                  textAlign: TextAlign.center,
                ),
                if (error != null) ...[
                  const SizedBox(height: 16),
                  SelectableText(
                    'Initialization error: $error',
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
