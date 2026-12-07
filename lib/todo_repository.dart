import 'package:cloud_firestore/cloud_firestore.dart';

class TodoTask {
  const TodoTask({
    required this.id,
    required this.title,
    required this.createdAt,
  });

  final String id;
  final String title;
  final DateTime createdAt;
}

abstract interface class TaskRepository {
  Stream<List<TodoTask>> watchTasks();

  Future<void> addTask(String title);

  Future<void> updateTask(String id, String title);

  Future<void> deleteTask(String id);
}

class FirestoreTaskRepository implements TaskRepository {
  FirestoreTaskRepository(FirebaseFirestore firestore)
    : _tasks = firestore.collection('tasks');

  final CollectionReference<Map<String, dynamic>> _tasks;

  @override
  Stream<List<TodoTask>> watchTasks() {
    return _tasks.snapshots().map((snapshot) {
      final tasks = snapshot.docs.map((document) {
        final data = document.data();
        final timestamp = data['createdAt'];
        return TodoTask(
          id: document.id,
          title: data['title'] as String,
          // Server timestamps can be null in the first local snapshot.
          createdAt: timestamp is Timestamp
              ? timestamp.toDate()
              : DateTime.fromMillisecondsSinceEpoch(0),
        );
      }).toList();
      // Local sorting avoids requiring an additional Firestore index.
      tasks.sort((first, second) => first.createdAt.compareTo(second.createdAt));
      return tasks;
    });
  }

  @override
  Future<void> addTask(String title) async {
    await _tasks.add({
      'title': title,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> updateTask(String id, String title) {
    return _tasks.doc(id).update({'title': title});
  }

  @override
  Future<void> deleteTask(String id) {
    return _tasks.doc(id).delete();
  }
}
