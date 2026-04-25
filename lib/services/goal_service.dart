// lib/services/goal_service.dart

import '../models/goal.dart';
import '../repositories/goal_repository.dart';
import '../repositories/task_repository.dart';
import '../utils/date_utils.dart';

class GoalService {
  final GoalRepository _goalRepo;
  final TaskRepository _taskRepo;

  GoalService(this._goalRepo, this._taskRepo);

  Future<List<Goal>> getAll() => _goalRepo.findAll();

  Future<Goal> create(Goal goal) async {
    final now = AppDateUtils.nowIso();
    final newGoal = goal.copyWith(createdAt: now, updatedAt: now);
    final id = await _goalRepo.insert(newGoal);
    return newGoal.copyWith(id: id);
  }

  Future<Goal> update(Goal goal) async {
    final updated = goal.copyWith(updatedAt: AppDateUtils.nowIso());
    await _goalRepo.update(updated);
    return updated;
  }

  Future<void> deleteWithTasks(int goalId) async {
    await _taskRepo.deleteByGoalId(goalId);
    await _goalRepo.delete(goalId);
  }

  Future<int> taskCount(int goalId) => _taskRepo.countByGoalId(goalId);
}
