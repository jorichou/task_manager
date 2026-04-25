// lib/services/task_service.dart

import '../models/task.dart';
import '../repositories/task_repository.dart';
import '../utils/date_utils.dart';

enum SortMode { priority, date }

enum FilterMode { all, todo, done }

class TaskService {
  final TaskRepository _taskRepo;

  TaskService(this._taskRepo);

  Future<List<Task>> getByGoalId(
    int goalId, {
    SortMode sort = SortMode.priority,
    FilterMode filter = FilterMode.all,
  }) async {
    var tasks = await _taskRepo.findByGoalId(goalId);

    // フィルタ
    if (filter == FilterMode.todo) {
      tasks = tasks.where((t) => t.status == TaskStatus.todo).toList();
    } else if (filter == FilterMode.done) {
      tasks = tasks.where((t) => t.status == TaskStatus.done).toList();
    }

    // ソート
    tasks.sort((a, b) {
      if (sort == SortMode.priority) {
        final cmp = a.priority.order.compareTo(b.priority.order);
        if (cmp != 0) return cmp;
        return (a.sortDate ?? '').compareTo(b.sortDate ?? '');
      } else {
        final cmp = (a.sortDate ?? '').compareTo(b.sortDate ?? '');
        if (cmp != 0) return cmp;
        return a.priority.order.compareTo(b.priority.order);
      }
    });

    return tasks;
  }

  Future<Task> create(Task task) async {
    final now = AppDateUtils.nowIso();
    final newTask = task.copyWith(createdAt: now, updatedAt: now);
    final id = await _taskRepo.insert(newTask);
    return newTask.copyWith(id: id);
  }

  Future<Task> update(Task task) async {
    final updated = task.copyWith(updatedAt: AppDateUtils.nowIso());
    await _taskRepo.update(updated);
    return updated;
  }

  Future<Task> toggleStatus(Task task) async {
    final newStatus =
        task.status == TaskStatus.todo ? TaskStatus.done : TaskStatus.todo;
    final updated = task.copyWith(
      status: newStatus,
      updatedAt: AppDateUtils.nowIso(),
    );
    await _taskRepo.update(updated);
    return updated;
  }

  Future<void> delete(int taskId) => _taskRepo.delete(taskId);

  Future<void> saveGcalEventId(Task task, String eventId) async {
    final updated = task.copyWith(
      gcalEventId: eventId,
      updatedAt: AppDateUtils.nowIso(),
    );
    await _taskRepo.update(updated);
  }
}
