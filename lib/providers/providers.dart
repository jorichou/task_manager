// lib/providers/providers.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/goal.dart';
import '../models/task.dart';
import '../repositories/goal_repository.dart';
import '../repositories/task_repository.dart';
import '../services/export_service.dart';
import '../services/goal_service.dart';
import '../services/google_calendar_service.dart';
import '../services/secure_token_storage.dart';
import '../services/task_service.dart';

// ─── インフラ層 ──────────────────────────────────────────────

final goalRepositoryProvider = Provider<GoalRepository>((_) => GoalRepositoryImpl());
final taskRepositoryProvider = Provider<TaskRepository>((_) => TaskRepositoryImpl());

// ─── サービス層 ──────────────────────────────────────────────

final goalServiceProvider = Provider<GoalService>((ref) {
  return GoalService(
    ref.read(goalRepositoryProvider),
    ref.read(taskRepositoryProvider),
  );
});

final taskServiceProvider = Provider<TaskService>((ref) {
  return TaskService(ref.read(taskRepositoryProvider));
});

final secureTokenStorageProvider =
    Provider<SecureTokenStorage>((_) => SecureTokenStorage());

final googleCalendarServiceProvider = Provider<GoogleCalendarService>((ref) {
  return GoogleCalendarService(ref.read(secureTokenStorageProvider));
});

final exportServiceProvider = Provider<ExportService>((_) => ExportService());

// ─── UI 状態 ─────────────────────────────────────────────────

/// 選択中の目標 ID
final selectedGoalIdProvider = StateProvider<int?>((ref) => null);

/// タスク一覧のソートモード
final sortModeProvider = StateProvider<SortMode>((ref) => SortMode.priority);

/// タスク一覧のフィルタモード
final filterModeProvider = StateProvider<FilterMode>((ref) => FilterMode.all);

/// ダークモード設定 ('system' / 'light' / 'dark')
final themeModeProvider = StateProvider<String>((ref) => 'system');

// ─── 目標一覧 ────────────────────────────────────────────────

class GoalListNotifier extends AsyncNotifier<List<Goal>> {
  @override
  Future<List<Goal>> build() async {
    return ref.read(goalServiceProvider).getAll();
  }

  Future<void> add(Goal goal) async {
    final created = await ref.read(goalServiceProvider).create(goal);
    state = AsyncData([...state.valueOrNull ?? [], created]);
  }

  Future<void> edit(Goal goal) async {
    final updated = await ref.read(goalServiceProvider).update(goal);
    state = AsyncData(
      (state.valueOrNull ?? []).map((g) => g.id == updated.id ? updated : g).toList(),
    );
  }

  Future<void> remove(int goalId) async {
    await ref.read(goalServiceProvider).deleteWithTasks(goalId);
    state = AsyncData(
      (state.valueOrNull ?? []).where((g) => g.id != goalId).toList(),
    );
    // 選択中の目標が削除された場合は選択解除
    if (ref.read(selectedGoalIdProvider) == goalId) {
      ref.read(selectedGoalIdProvider.notifier).state = null;
    }
  }

  Future<int> taskCount(int goalId) =>
      ref.read(goalServiceProvider).taskCount(goalId);
}

final goalListProvider =
    AsyncNotifierProvider<GoalListNotifier, List<Goal>>(GoalListNotifier.new);

// ─── タスク一覧 ──────────────────────────────────────────────

class TaskListNotifier extends AsyncNotifier<List<Task>> {
  @override
  Future<List<Task>> build() async {
    final goalId = ref.watch(selectedGoalIdProvider);
    final sort = ref.watch(sortModeProvider);
    final filter = ref.watch(filterModeProvider);

    if (goalId == null) return [];
    return ref
        .read(taskServiceProvider)
        .getByGoalId(goalId, sort: sort, filter: filter);
  }

  Future<void> add(Task task) async {
    final created = await ref.read(taskServiceProvider).create(task);
    state = AsyncData([...state.valueOrNull ?? [], created]);
    _resort();
  }

  Future<void> edit(Task task) async {
    final updated = await ref.read(taskServiceProvider).update(task);
    state = AsyncData(
      (state.valueOrNull ?? []).map((t) => t.id == updated.id ? updated : t).toList(),
    );
    _resort();
  }

  Future<void> toggle(Task task) async {
    final updated = await ref.read(taskServiceProvider).toggleStatus(task);
    state = AsyncData(
      (state.valueOrNull ?? []).map((t) => t.id == updated.id ? updated : t).toList(),
    );
  }

  Future<void> remove(int taskId) async {
    await ref.read(taskServiceProvider).delete(taskId);
    state = AsyncData(
      (state.valueOrNull ?? []).where((t) => t.id != taskId).toList(),
    );
  }

  Future<void> updateGcalEventId(Task task, String eventId) async {
    await ref.read(taskServiceProvider).saveGcalEventId(task, eventId);
    final updated = task.copyWith(gcalEventId: eventId);
    state = AsyncData(
      (state.valueOrNull ?? []).map((t) => t.id == updated.id ? updated : t).toList(),
    );
  }

  void _resort() {
    final sort = ref.read(sortModeProvider);
    final filter = ref.read(filterModeProvider);
    var tasks = List<Task>.from(state.valueOrNull ?? []);

    if (filter == FilterMode.todo) {
      tasks = tasks.where((t) => t.status == TaskStatus.todo).toList();
    } else if (filter == FilterMode.done) {
      tasks = tasks.where((t) => t.status == TaskStatus.done).toList();
    }

    tasks.sort((a, b) {
      if (sort == SortMode.priority) {
        final cmp = a.priority.order.compareTo(b.priority.order);
        if (cmp != 0) return cmp;
        return (a.sortDate ?? '').compareTo(b.sortDate ?? '');
      } else {
        return (a.sortDate ?? '').compareTo(b.sortDate ?? '');
      }
    });

    state = AsyncData(tasks);
  }
}

final taskListProvider =
    AsyncNotifierProvider<TaskListNotifier, List<Task>>(TaskListNotifier.new);
