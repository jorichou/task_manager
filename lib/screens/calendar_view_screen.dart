// lib/screens/calendar_view_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';

import '../models/task.dart';
import '../providers/providers.dart';
import '../utils/color_utils.dart';
import '../utils/date_utils.dart';
import 'task_edit_screen.dart';

class CalendarViewScreen extends ConsumerStatefulWidget {
  const CalendarViewScreen({super.key});

  @override
  ConsumerState<CalendarViewScreen> createState() => _CalendarViewScreenState();
}

class _CalendarViewScreenState extends ConsumerState<CalendarViewScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  Widget build(BuildContext context) {
    final goalId = ref.watch(selectedGoalIdProvider);
    final tasksAsync = ref.watch(taskListProvider);
    final goals = ref.watch(goalListProvider).valueOrNull ?? [];
    final goal = goals.firstWhere(
      (g) => g.id == goalId,
      orElse: () => goals.isNotEmpty ? goals.first : goals.firstOrNull!,
    );

    return tasksAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('エラー: $e')),
      data: (tasks) {
        final selectedTasks = _selectedDay != null
            ? _tasksForDay(tasks, _selectedDay!)
            : [];

        return Column(
          children: [
            TableCalendar(
              firstDay: DateTime(2020),
              lastDay: DateTime(2030),
              focusedDay: _focusedDay,
              selectedDayPredicate: (d) => isSameDay(_selectedDay, d),
              onDaySelected: (selected, focused) {
                setState(() {
                  _selectedDay = selected;
                  _focusedDay = focused;
                });
              },
              eventLoader: (day) => _tasksForDay(tasks, day),
              calendarBuilders: CalendarBuilders(
                markerBuilder: (ctx, day, events) {
                  if (events.isEmpty) return null;
                  return Positioned(
                    bottom: 2,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: events.take(3).map((e) {
                        final t = e as Task;
                        final color = goals.any((g) => g.id == t.goalId)
                            ? hexToColor(goals
                                .firstWhere((g) => g.id == t.goalId)
                                .colorLabel)
                            : Colors.blue;
                        return Container(
                          width: 6,
                          height: 6,
                          margin: const EdgeInsets.symmetric(horizontal: 1),
                          decoration: BoxDecoration(
                            color: t.status == TaskStatus.done
                                ? Colors.grey
                                : color,
                            shape: BoxShape.circle,
                          ),
                        );
                      }).toList(),
                    ),
                  );
                },
              ),
              headerStyle: const HeaderStyle(formatButtonVisible: false),
              calendarStyle: CalendarStyle(
                selectedDecoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const Divider(),
            Expanded(
              child: selectedTasks.isEmpty
                  ? const Center(child: Text('この日のタスクはありません'))
                  : ListView.builder(
                      itemCount: selectedTasks.length,
                      itemBuilder: (ctx, i) {
                        final task = selectedTasks[i] as Task;
                        return ListTile(
                          leading: Icon(
                            task.taskType == TaskType.period
                                ? Icons.date_range
                                : Icons.flag,
                            color: task.status == TaskStatus.done
                                ? Colors.grey
                                : Theme.of(context).colorScheme.primary,
                          ),
                          title: Text(
                            task.title,
                            style: TextStyle(
                              decoration: task.status == TaskStatus.done
                                  ? TextDecoration.lineThrough
                                  : null,
                              color: task.status == TaskStatus.done
                                  ? Colors.grey
                                  : null,
                            ),
                          ),
                          subtitle: Text(task.dateLabel),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => TaskEditScreen(
                                initialTask: task,
                                goalId: task.goalId,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  List<Object> _tasksForDay(List<Task> tasks, DateTime day) {
    final dayStr = AppDateUtils.formatDate(day);
    return tasks.where((task) {
      if (task.taskType == TaskType.deadline) {
        return task.deadlineDate == dayStr;
      } else {
        if (task.startDate == null || task.endDate == null) return false;
        final start = DateTime.parse(task.startDate!);
        final end = DateTime.parse(task.endDate!);
        return !day.isBefore(start) && !day.isAfter(end);
      }
    }).toList();
  }
}
