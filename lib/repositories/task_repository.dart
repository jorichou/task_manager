// lib/repositories/task_repository.dart

import '../models/task.dart';
import '../utils/database_helper.dart';

abstract class TaskRepository {
  Future<List<Task>> findByGoalId(int goalId);
  Future<Task?> findById(int id);
  Future<int> insert(Task task);
  Future<void> update(Task task);
  Future<void> delete(int id);
  Future<void> deleteByGoalId(int goalId);
  Future<int> countByGoalId(int goalId);
}

class TaskRepositoryImpl implements TaskRepository {
  @override
  Future<List<Task>> findByGoalId(int goalId) async {
    final db = await DatabaseHelper.database;
    final rows = await db.query(
      'tasks',
      where: 'goal_id = ?',
      whereArgs: [goalId],
    );
    return rows.map(Task.fromMap).toList();
  }

  @override
  Future<Task?> findById(int id) async {
    final db = await DatabaseHelper.database;
    final rows = await db.query('tasks', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Task.fromMap(rows.first);
  }

  @override
  Future<int> insert(Task task) async {
    final db = await DatabaseHelper.database;
    return db.insert('tasks', task.toMap());
  }

  @override
  Future<void> update(Task task) async {
    final db = await DatabaseHelper.database;
    await db.update('tasks', task.toMap(),
        where: 'id = ?', whereArgs: [task.id]);
  }

  @override
  Future<void> delete(int id) async {
    final db = await DatabaseHelper.database;
    await db.delete('tasks', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> deleteByGoalId(int goalId) async {
    final db = await DatabaseHelper.database;
    await db.delete('tasks', where: 'goal_id = ?', whereArgs: [goalId]);
  }

  @override
  Future<int> countByGoalId(int goalId) async {
    final db = await DatabaseHelper.database;
    final result = await db.rawQuery(
        'SELECT COUNT(*) as cnt FROM tasks WHERE goal_id = ?', [goalId]);
    return result.first['cnt'] as int;
  }
}
