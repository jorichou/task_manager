// lib/screens/main_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/goal.dart';
import '../models/task.dart';
import '../providers/providers.dart';
import '../services/task_service.dart';
import '../utils/color_utils.dart';
import '../widgets/priority_badge.dart';
import 'calendar_picker_screen.dart';
import 'calendar_view_screen.dart';
import 'gantt_view_screen.dart';
import 'goal_edit_screen.dart';
import 'settings_screen.dart';
import 'task_edit_screen.dart';

class MainScreen extends ConsumerWidget {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(
      builder: (ctx, constraints) {
        final isWide = constraints.maxWidth >= 720;
        return isWide
            ? const _WideLayout()
            : const _NarrowLayout();
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// デスクトップ向け 2カラムレイアウト
// ─────────────────────────────────────────────────────────────────────────────

class _WideLayout extends ConsumerWidget {
  const _WideLayout();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('課題管理'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: const Row(
        children: [
          SizedBox(width: 280, child: _GoalPane()),
          VerticalDivider(width: 1),
          Expanded(child: _TaskPane()),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// スマホ向け 1カラムレイアウト（Phase 2 用）
// ─────────────────────────────────────────────────────────────────────────────

class _NarrowLayout extends ConsumerStatefulWidget {
  const _NarrowLayout();

  @override
  ConsumerState<_NarrowLayout> createState() => _NarrowLayoutState();
}

class _NarrowLayoutState extends ConsumerState<_NarrowLayout> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final selectedGoalId = ref.watch(selectedGoalIdProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('課題管理'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          const _GoalPane(),
          selectedGoalId != null
              ? const _TaskPane()
              : const Center(child: Text('目標を選択してください')),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.flag), label: '目標'),
          NavigationDestination(icon: Icon(Icons.task), label: 'タスク'),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 目標一覧ペイン
// ─────────────────────────────────────────────────────────────────────────────

class _GoalPane extends ConsumerWidget {
  const _GoalPane();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goalsAsync = ref.watch(goalListProvider);
    final selectedId = ref.watch(selectedGoalIdProvider);

    return Scaffold(
      body: goalsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('エラー: $e')),
        data: (goals) => goals.isEmpty
            ? _EmptyGoalHint(
                onAdd: () => _openGoalEdit(context, ref, null),
              )
            : ListView.builder(
                itemCount: goals.length,
                itemBuilder: (ctx, i) {
                  final goal = goals[i];
                  final isSelected = goal.id == selectedId;
                  return _GoalTile(
                    goal: goal,
                    isSelected: isSelected,
                    onTap: () => ref
                        .read(selectedGoalIdProvider.notifier)
                        .state = goal.id,
                    onEdit: () => _openGoalEdit(context, ref, goal),
                    onDelete: () =>
                        _confirmDeleteGoal(context, ref, goal),
                  );
                },
              ),
      ),
      floatingActionButton: FloatingActionButton.small(
        heroTag: 'add_goal',
        onPressed: () => _openGoalEdit(context, ref, null),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _openGoalEdit(BuildContext context, WidgetRef ref, Goal? goal) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => GoalEditScreen(initialGoal: goal)),
    );
  }

  Future<void> _confirmDeleteGoal(
      BuildContext context, WidgetRef ref, Goal goal) async {
    final count =
        await ref.read(goalListProvider.notifier).taskCount(goal.id!);

    if (!context.mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('目標を削除'),
        content: Text(
            '「${goal.name}」を削除します。\n紐付くタスク $count 件もすべて削除されます。\nこの操作は元に戻せません。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('削除'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(goalListProvider.notifier).remove(goal.id!);
    }
  }
}

class _GoalTile extends StatelessWidget {
  final Goal goal;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _GoalTile({
    required this.goal,
    required this.isSelected,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onSecondaryTapUp: (details) =>
          _showContextMenu(context, details.globalPosition),
      onLongPress: () =>
          _showContextMenu(context, Offset.zero),
      child: ListTile(
        selected: isSelected,
        selectedTileColor:
            Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3),
        leading: CircleAvatar(
          backgroundColor: hexToColor(goal.colorLabel),
          radius: 10,
        ),
        title: Text(goal.name,
            maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: goal.category != null ? Text(goal.category!) : null,
        onTap: onTap,
      ),
    );
  }

  void _showContextMenu(BuildContext context, Offset position) async {
    final box = context.findRenderObject() as RenderBox;
    final pos = box.localToGlobal(Offset.zero);

    await showMenu(
      context: context,
      position: RelativeRect.fromLTRB(
        pos.dx, pos.dy, pos.dx + box.size.width, pos.dy + box.size.height,
      ),
      items: [
        const PopupMenuItem(value: 'edit', child: Text('編集')),
        const PopupMenuItem(
          value: 'delete',
          child: Text('削除', style: TextStyle(color: Colors.red)),
        ),
      ],
    ).then((value) {
      if (value == 'edit') onEdit();
      if (value == 'delete') onDelete();
    });
  }
}

class _EmptyGoalHint extends StatelessWidget {
  final VoidCallback onAdd;

  const _EmptyGoalHint({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.flag_outlined,
              size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          const Text('目標がありません'),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: const Text('目標を追加'),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// タスクペイン（リスト / カレンダー / ガントの TabBar を含む）
// ─────────────────────────────────────────────────────────────────────────────

class _TaskPane extends ConsumerStatefulWidget {
  const _TaskPane();

  @override
  ConsumerState<_TaskPane> createState() => _TaskPaneState();
}

class _TaskPaneState extends ConsumerState<_TaskPane>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final goalId = ref.watch(selectedGoalIdProvider);
    if (goalId == null) {
      return const Center(child: Text('目標を選択してください'));
    }

    final goals = ref.watch(goalListProvider).valueOrNull ?? [];
    final goal = goals.firstWhere(
      (g) => g.id == goalId,
      orElse: () => goals.first,
    );

    return Scaffold(
      body: Column(
        children: [
          // 進捗バー
          _ProgressBar(goalId: goalId),

          // ソート・フィルタヘッダー
          _TaskListHeader(goal: goal),

          // タブバー
          TabBar(
            controller: _tabCtrl,
            tabs: const [
              Tab(icon: Icon(Icons.list), text: 'リスト'),
              Tab(icon: Icon(Icons.calendar_month), text: 'カレンダー'),
              Tab(icon: Icon(Icons.view_timeline), text: 'ガント'),
            ],
          ),

          // タブビュー
          Expanded(
            child: TabBarView(
              controller: _tabCtrl,
              children: const [
                _TaskListView(),
                CalendarViewScreen(),
                GanttViewScreen(),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'add_task',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => TaskEditScreen(goalId: goalId)),
        ),
        child: const Icon(Icons.add),
      ),
    );
  }
}

// 進捗バー
class _ProgressBar extends ConsumerWidget {
  final int goalId;

  const _ProgressBar({required this.goalId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // フィルタなしで全タスクを取得するため別プロバイダー的に取得
    final tasksAsync = ref.watch(taskListProvider);
    return tasksAsync.when(
      loading: () => const SizedBox(),
      error: (_, __) => const SizedBox(),
      data: (tasks) {
        // フィルタ適用前の全タスクを再取得（表示用）
        final total = tasks.length;
        final done = tasks.where((t) => t.status == TaskStatus.done).length;
        final progress = total == 0 ? 0.0 : done / total;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('進捗', style: Theme.of(context).textTheme.bodySmall),
                  Text('$done / $total',
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
              const SizedBox(height: 4),
              LinearProgressIndicator(
                value: progress,
                backgroundColor: Colors.grey.shade200,
              ),
            ],
          ),
        );
      },
    );
  }
}

// ソート・フィルタヘッダー
class _TaskListHeader extends ConsumerWidget {
  final Goal goal;

  const _TaskListHeader({required this.goal});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sort = ref.watch(sortModeProvider);
    final filter = ref.watch(filterModeProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: [
          // 目標カラーバッジ + 名前
          Container(
            width: 4,
            height: 20,
            decoration: BoxDecoration(
              color: hexToColor(goal.colorLabel),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              goal.name,
              style: Theme.of(context).textTheme.titleSmall,
              overflow: TextOverflow.ellipsis,
            ),
          ),

          // ソートボタン
          PopupMenuButton<SortMode>(
            tooltip: '並び替え',
            icon: const Icon(Icons.sort, size: 18),
            initialValue: sort,
            onSelected: (v) =>
                ref.read(sortModeProvider.notifier).state = v,
            itemBuilder: (_) => [
              CheckedPopupMenuItem(
                value: SortMode.priority,
                checked: sort == SortMode.priority,
                child: const Text('優先度順'),
              ),
              CheckedPopupMenuItem(
                value: SortMode.date,
                checked: sort == SortMode.date,
                child: const Text('日付順'),
              ),
            ],
          ),

          // フィルタボタン
          PopupMenuButton<FilterMode>(
            tooltip: 'フィルタ',
            icon: const Icon(Icons.filter_list, size: 18),
            initialValue: filter,
            onSelected: (v) =>
                ref.read(filterModeProvider.notifier).state = v,
            itemBuilder: (_) => [
              CheckedPopupMenuItem(
                value: FilterMode.all,
                checked: filter == FilterMode.all,
                child: const Text('すべて'),
              ),
              CheckedPopupMenuItem(
                value: FilterMode.todo,
                checked: filter == FilterMode.todo,
                child: const Text('TODO のみ'),
              ),
              CheckedPopupMenuItem(
                value: FilterMode.done,
                checked: filter == FilterMode.done,
                child: const Text('完了のみ'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// タスクリストビュー
class _TaskListView extends ConsumerWidget {
  const _TaskListView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksAsync = ref.watch(taskListProvider);

    return tasksAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('エラー: $e')),
      data: (tasks) => tasks.isEmpty
          ? const Center(child: Text('タスクがありません'))
          : ListView.separated(
              padding: const EdgeInsets.only(bottom: 80),
              itemCount: tasks.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final task = tasks[i];
                return _TaskTile(task: task);
              },
            ),
    );
  }
}

// タスク行
class _TaskTile extends ConsumerWidget {
  final Task task;

  const _TaskTile({super.key, required this.task});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goalId = ref.watch(selectedGoalIdProvider);
    final goals = ref.watch(goalListProvider).valueOrNull ?? [];
    final goal = goals.firstWhere(
      (g) => g.id == task.goalId,
      orElse: () => goals.isNotEmpty ? goals.first : goals.first,
    );

    final isDone = task.status == TaskStatus.done;

    return GestureDetector(
      onSecondaryTapUp: (details) =>
          _showContextMenu(context, ref, details.globalPosition),
      onLongPress: () => _showContextMenu(context, ref, Offset.zero),
      child: ListTile(
        leading: Checkbox(
          value: isDone,
          onChanged: (_) =>
              ref.read(taskListProvider.notifier).toggle(task),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                task.title,
                style: TextStyle(
                  decoration: isDone ? TextDecoration.lineThrough : null,
                  color: isDone ? Colors.grey : null,
                ),
              ),
            ),
            const SizedBox(width: 8),
            PriorityBadge(priority: task.priority),
          ],
        ),
        subtitle: Row(
          children: [
            Icon(
              task.taskType == TaskType.period
                  ? Icons.date_range
                  : Icons.flag,
              size: 12,
              color: Colors.grey,
            ),
            const SizedBox(width: 4),
            Text(task.dateLabel,
                style: const TextStyle(fontSize: 11)),
          ],
        ),
        trailing: task.gcalEventId != null
            ? const Tooltip(
                message: 'カレンダー追加済み',
                child: Icon(Icons.event_available,
                    size: 18, color: Colors.green),
              )
            : IconButton(
                icon: const Icon(Icons.calendar_today, size: 18),
                tooltip: 'カレンダーに追加',
                onPressed: () => _addToCalendar(context, ref, task, goal),
              ),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                TaskEditScreen(initialTask: task, goalId: task.goalId),
          ),
        ),
      ),
    );
  }

  Future<void> _addToCalendar(
      BuildContext context, WidgetRef ref, Task task, Goal goal) async {
    final service = ref.read(googleCalendarServiceProvider);

    // 未認証なら先にサインイン
    final isSignedIn = await service.isSignedIn();
    if (!isSignedIn) {
      try {
        await service.signIn();
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Googleサインインに失敗しました')),
          );
        }
        return;
      }
    }

    if (!context.mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            CalendarPickerScreen(task: task, goal: goal),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('タスクを削除'),
        content: Text(
            '「${task.title}」を削除します。\nこの操作は元に戻せません。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('削除'),
          ),
        ],
      ),
    );
    if (confirmed == true && task.id != null) {
      await ref.read(taskListProvider.notifier).remove(task.id!);
    }
  }

  void _showContextMenu(
      BuildContext context, WidgetRef ref, Offset position) async {
    final box = context.findRenderObject() as RenderBox;
    final pos = box.localToGlobal(Offset.zero);

    await showMenu(
      context: context,
      position: RelativeRect.fromLTRB(
        pos.dx, pos.dy, pos.dx + box.size.width, pos.dy + box.size.height,
      ),
      items: [
        const PopupMenuItem(value: 'edit', child: Text('編集')),
        const PopupMenuItem(
          value: 'delete',
          child: Text('削除', style: TextStyle(color: Colors.red)),
        ),
      ],
    ).then((value) {
      if (value == 'edit') {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                TaskEditScreen(initialTask: task, goalId: task.goalId),
          ),
        );
      }
      if (value == 'delete') _confirmDelete(context, ref);
    });
  }
}
