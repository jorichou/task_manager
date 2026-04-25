// lib/screens/gantt_view_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/task.dart';
import '../providers/providers.dart';
import '../utils/color_utils.dart';
import '../utils/date_utils.dart';
import 'task_edit_screen.dart';

enum GanttRange { week, month, threeMonths }

class GanttViewScreen extends ConsumerStatefulWidget {
  const GanttViewScreen({super.key});

  @override
  ConsumerState<GanttViewScreen> createState() => _GanttViewScreenState();
}

class _GanttViewScreenState extends ConsumerState<GanttViewScreen> {
  GanttRange _range = GanttRange.month;
  DateTime _viewStart = DateTime.now().subtract(const Duration(days: 3));

  int get _days => switch (_range) {
        GanttRange.week => 7,
        GanttRange.month => 30,
        GanttRange.threeMonths => 90,
      };

  static const double _rowHeight = 40.0;
  static const double _labelWidth = 160.0;
  static const double _dayWidth = 28.0;

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(taskListProvider);
    final goals = ref.watch(goalListProvider).valueOrNull ?? [];

    return tasksAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('エラー: $e')),
      data: (tasks) {
        final dates =
            List.generate(_days, (i) => _viewStart.add(Duration(days: i)));

        return Column(
          children: [
            // ツールバー
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  SegmentedButton<GanttRange>(
                    segments: const [
                      ButtonSegment(value: GanttRange.week, label: Text('週')),
                      ButtonSegment(value: GanttRange.month, label: Text('月')),
                      ButtonSegment(
                          value: GanttRange.threeMonths, label: Text('3ヶ月')),
                    ],
                    selected: {_range},
                    onSelectionChanged: (s) =>
                        setState(() => _range = s.first),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => setState(() => _viewStart =
                        _viewStart.subtract(Duration(days: _days ~/ 2))),
                  ),
                  IconButton(
                    icon: const Icon(Icons.today),
                    onPressed: () => setState(() =>
                        _viewStart =
                            DateTime.now().subtract(const Duration(days: 3))),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () => setState(() =>
                        _viewStart =
                            _viewStart.add(Duration(days: _days ~/ 2))),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // ガントチャート本体
            Expanded(
              child: tasks.isEmpty
                  ? const Center(child: Text('タスクがありません'))
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // タスク名列（固定）
                        SizedBox(
                          width: _labelWidth,
                          child: Column(
                            children: [
                              // ヘッダー空白
                              Container(
                                height: _rowHeight,
                                decoration: BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                        color: Colors.grey.shade300),
                                    right: BorderSide(
                                        color: Colors.grey.shade300),
                                  ),
                                ),
                              ),
                              // タスク名
                              ...tasks.map((task) {
                                return GestureDetector(
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => TaskEditScreen(
                                        initialTask: task,
                                        goalId: task.goalId,
                                      ),
                                    ),
                                  ),
                                  child: Container(
                                    height: _rowHeight,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8),
                                    decoration: BoxDecoration(
                                      border: Border(
                                        bottom: BorderSide(
                                            color: Colors.grey.shade200),
                                        right: BorderSide(
                                            color: Colors.grey.shade300),
                                      ),
                                    ),
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        task.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: task.status == TaskStatus.done
                                              ? Colors.grey
                                              : null,
                                          decoration:
                                              task.status == TaskStatus.done
                                                  ? TextDecoration.lineThrough
                                                  : null,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),

                        // 日付グリッド（横スクロール）
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: SizedBox(
                              width: _dayWidth * _days,
                              child: Column(
                                children: [
                                  // 日付ヘッダー
                                  SizedBox(
                                    height: _rowHeight,
                                    child: Row(
                                      children: dates.map((d) {
                                        final isToday =
                                            AppDateUtils.formatDate(d) ==
                                                AppDateUtils.formatDate(
                                                    DateTime.now());
                                        return Container(
                                          width: _dayWidth,
                                          decoration: BoxDecoration(
                                            color: isToday
                                                ? Theme.of(context)
                                                    .colorScheme
                                                    .primaryContainer
                                                : null,
                                            border: Border(
                                              bottom: BorderSide(
                                                  color: Colors.grey.shade300),
                                              right: BorderSide(
                                                  color: Colors.grey.shade200),
                                            ),
                                          ),
                                          child: Center(
                                            child: Text(
                                              '${d.month}/${d.day}',
                                              style: TextStyle(
                                                fontSize: 9,
                                                fontWeight: isToday
                                                    ? FontWeight.bold
                                                    : null,
                                              ),
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ),

                                  // タスク行
                                  ...tasks.map((task) {
                                    final goal = goals.firstWhere(
                                      (g) => g.id == task.goalId,
                                      orElse: () => goals.first,
                                    );
                                    final barColor =
                                        task.status == TaskStatus.done
                                            ? Colors.grey.shade400
                                            : hexToColor(goal.colorLabel);

                                    return SizedBox(
                                      height: _rowHeight,
                                      child: Stack(
                                        children: [
                                          // グリッド線
                                          Row(
                                            children: dates.map((d) {
                                              return Container(
                                                width: _dayWidth,
                                                decoration: BoxDecoration(
                                                  border: Border(
                                                    bottom: BorderSide(
                                                        color: Colors
                                                            .grey.shade200),
                                                    right: BorderSide(
                                                        color: Colors
                                                            .grey.shade100),
                                                  ),
                                                ),
                                              );
                                            }).toList(),
                                          ),

                                          // タスクバー or ダイヤマーカー
                                          if (task.taskType == TaskType.period)
                                            _buildPeriodBar(
                                                task, dates, barColor)
                                          else
                                            _buildDeadlineMarker(
                                                task, dates, barColor),
                                        ],
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPeriodBar(Task task, List<DateTime> dates, Color color) {
    if (task.startDate == null || task.endDate == null) return const SizedBox();
    final start = DateTime.parse(task.startDate!);
    final end = DateTime.parse(task.endDate!);

    final viewEnd = dates.last;
    final clampedStart =
        start.isBefore(dates.first) ? dates.first : start;
    final clampedEnd = end.isAfter(viewEnd) ? viewEnd : end;

    if (clampedStart.isAfter(clampedEnd)) return const SizedBox();

    final leftDays = clampedStart.difference(dates.first).inDays;
    final widthDays = clampedEnd.difference(clampedStart).inDays + 1;

    return Positioned(
      left: leftDays * _dayWidth + 2,
      top: 10,
      height: 20,
      width: widthDays * _dayWidth - 4,
      child: Container(
        decoration: BoxDecoration(
          color: color.withOpacity(0.8),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Center(
          child: Text(
            task.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10, color: Colors.white),
          ),
        ),
      ),
    );
  }

  Widget _buildDeadlineMarker(Task task, List<DateTime> dates, Color color) {
    if (task.deadlineDate == null) return const SizedBox();
    final dl = DateTime.parse(task.deadlineDate!);

    if (dl.isBefore(dates.first) || dl.isAfter(dates.last)) {
      return const SizedBox();
    }

    final leftDays = dl.difference(dates.first).inDays;

    return Positioned(
      left: leftDays * _dayWidth + _dayWidth / 2 - 8,
      top: 11,
      child: Icon(Icons.diamond, size: 18, color: color),
    );
  }
}
