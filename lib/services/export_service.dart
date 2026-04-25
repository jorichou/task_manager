// lib/services/export_service.dart

import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';

import '../models/goal.dart';
import '../models/task.dart';

class ExportService {
  Future<void> exportCsv(List<Goal> goals, List<Task> tasks) async {
    final rows = <List<dynamic>>[
      [
        'id', 'goal_name', 'title', 'task_type',
        'start_date', 'end_date', 'deadline_date',
        'status', 'priority', 'memo', 'gcal_event_id', 'created_at',
      ]
    ];

    for (final task in tasks) {
      final goal = goals.firstWhere(
        (g) => g.id == task.goalId,
        orElse: () => Goal(
          name: '', colorLabel: '#000000',
          createdAt: '', updatedAt: '',
        ),
      );
      rows.add([
        task.id ?? '',
        goal.name,
        task.title,
        task.taskType.value,
        task.startDate ?? '',
        task.endDate ?? '',
        task.deadlineDate ?? '',
        task.status.value,
        task.priority.value,
        task.memo ?? '',
        task.gcalEventId ?? '',
        task.createdAt,
      ]);
    }

    final csv = const ListToCsvConverter().convert(rows);
    await _saveFile('tasks_export.csv', csv);
  }

  Future<void> exportJson(List<Goal> goals, List<Task> tasks) async {
    final data = {
      'exportedAt': DateTime.now().toIso8601String(),
      'goals': goals.map((g) {
        final goalTasks = tasks.where((t) => t.goalId == g.id).toList();
        return {
          'id': g.id,
          'name': g.name,
          'deadline': g.deadline ?? '',
          'category': g.category ?? '',
          'colorLabel': g.colorLabel,
          'tasks': goalTasks.map((t) => {
            'id': t.id,
            'title': t.title,
            'taskType': t.taskType.value,
            'startDate': t.startDate ?? '',
            'endDate': t.endDate ?? '',
            'deadlineDate': t.deadlineDate ?? '',
            'status': t.status.value,
            'priority': t.priority.value,
            'memo': t.memo ?? '',
            'gCalEventId': t.gcalEventId ?? '',
          }).toList(),
        };
      }).toList(),
    };

    final json = const JsonEncoder.withIndent('  ').convert(data);
    await _saveFile('tasks_export.json', json);
  }

  Future<void> _saveFile(String defaultName, String content) async {
    String? outputPath = await FilePicker.platform.saveFile(
      dialogTitle: 'エクスポート先を選択',
      fileName: defaultName,
    );

    if (outputPath == null) return;
    final file = File(outputPath);
    await file.writeAsString(content, encoding: utf8);
  }
}
