import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/category_model.dart';
import '../models/task_model.dart';
import 'notification_service.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final NotificationService _notifications = NotificationService();

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');
    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> get _tasksRef =>
      _db.collection('users').doc(_uid).collection('tasks');

  CollectionReference<Map<String, dynamic>> get _categoriesRef =>
      _db.collection('users').doc(_uid).collection('categories');

  Stream<List<TaskModel>> streamTasks() {
    return _tasksRef
        .orderBy('dueDateTime', descending: false)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => TaskModel.fromMap(doc.id, doc.data()))
            .toList());
  }

  Stream<List<CategoryModel>> streamCategories() {
    return _categoriesRef.snapshots().map((snap) => snap.docs
        .map((doc) => CategoryModel.fromMap(doc.id, doc.data()))
        .toList());
  }

  Future<void> addTask(TaskModel task) async {
    final docRef = await _tasksRef.add(task.toMap());
    final savedTask = task.copyWith(id: docRef.id);
    await _notifications.scheduleTaskReminder(savedTask);
  }

  Future<void> updateTask(TaskModel task) async {
    await _tasksRef.doc(task.id).update(task.toMap());
    await _notifications.cancelTaskReminder(task.id);
    if (!task.isCompleted) {
      await _notifications.scheduleTaskReminder(task);
    }
  }

  Future<void> toggleTaskCompletion(TaskModel task, bool isCompleted) async {
    await _tasksRef.doc(task.id).update({'isCompleted': isCompleted});

    if (isCompleted) {
      await _notifications.cancelTaskReminder(task.id);
      if (task.recurrence != 'none') {
        DateTime nextDue = task.dueDateTime;
        switch (task.recurrence) {
          case 'daily':
            nextDue = nextDue.add(const Duration(days: 1));
            break;
          case 'weekly':
            nextDue = nextDue.add(const Duration(days: 7));
            break;
          case 'monthly':
            nextDue = DateTime(
              nextDue.year,
              nextDue.month + 1,
              nextDue.day,
              nextDue.hour,
              nextDue.minute,
            );
            break;
          case 'custom':
            nextDue = nextDue.add(Duration(days: task.customIntervalDays));
            break;
        }

        final nextReminder = task.reminderAt != null
            ? nextDue.subtract(task.dueDateTime.difference(task.reminderAt!))
            : null;

        await addTask(
          task.copyWith(
            id: '',
            dueDateTime: nextDue,
            reminderAt: nextReminder,
            isCompleted: false,
            createdAt: DateTime.now(),
          ),
        );
      }
    } else {
      await _notifications.scheduleTaskReminder(
        task.copyWith(isCompleted: false),
      );
    }
  }

  Future<void> deleteTask(String taskId) async {
    await _notifications.cancelTaskReminder(taskId);
    await _tasksRef.doc(taskId).delete();
  }

  Future<void> addCategory(CategoryModel category) async {
    await _categoriesRef.add(category.toMap());
  }

  Future<void> deleteCategory(String categoryId) async {
    await _categoriesRef.doc(categoryId).delete();
  }
}
