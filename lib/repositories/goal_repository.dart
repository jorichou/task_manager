// lib/repositories/goal_repository.dart

import '../models/goal.dart';
import '../utils/database_helper.dart';

abstract class GoalRepository {
  Future<List<Goal>> findAll();
  Future<Goal?> findById(int id);
  Future<int> insert(Goal goal);
  Future<void> update(Goal goal);
  Future<void> delete(int id);
}

class GoalRepositoryImpl implements GoalRepository {
  @override
  Future<List<Goal>> findAll() async {
    final db = await DatabaseHelper.database;
    final rows = await db.query('goals', orderBy: 'created_at ASC');
    return rows.map(Goal.fromMap).toList();
  }

  @override
  Future<Goal?> findById(int id) async {
    final db = await DatabaseHelper.database;
    final rows = await db.query('goals', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Goal.fromMap(rows.first);
  }

  @override
  Future<int> insert(Goal goal) async {
    final db = await DatabaseHelper.database;
    return db.insert('goals', goal.toMap());
  }

  @override
  Future<void> update(Goal goal) async {
    final db = await DatabaseHelper.database;
    await db.update('goals', goal.toMap(),
        where: 'id = ?', whereArgs: [goal.id]);
  }

  @override
  Future<void> delete(int id) async {
    final db = await DatabaseHelper.database;
    await db.delete('goals', where: 'id = ?', whereArgs: [id]);
  }
}
