// lib/screens/task_edit_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/task.dart';
import '../providers/providers.dart';
import '../utils/date_utils.dart';
import '../utils/validators.dart';

class TaskEditScreen extends ConsumerStatefulWidget {
  final Task? initialTask;
  final int goalId;

  const TaskEditScreen({super.key, this.initialTask, required this.goalId});

  @override
  ConsumerState<TaskEditScreen> createState() => _TaskEditScreenState();
}

class _TaskEditScreenState extends ConsumerState<TaskEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _memoCtrl;

  TaskType _taskType = TaskType.deadline;
  Priority _priority = Priority.medium;
  DateTime? _startDate;
  DateTime? _endDate;
  DateTime? _deadlineDate;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final t = widget.initialTask;
    _titleCtrl = TextEditingController(text: t?.title ?? '');
    _memoCtrl = TextEditingController(text: t?.memo ?? '');
    if (t != null) {
      _taskType = t.taskType;
      _priority = t.priority;
      _startDate = AppDateUtils.parseDate(t.startDate);
      _endDate = AppDateUtils.parseDate(t.endDate);
      _deadlineDate = AppDateUtils.parseDate(t.deadlineDate);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _memoCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate(String field) async {
    DateTime initial;
    if (field == 'start') initial = _startDate ?? DateTime.now();
    else if (field == 'end') initial = _endDate ?? _startDate ?? DateTime.now();
    else initial = _deadlineDate ?? DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (field == 'start') _startDate = picked;
      else if (field == 'end') _endDate = picked;
      else _deadlineDate = picked;
    });
  }

  String _fmt(DateTime? d) =>
      d != null ? DateFormat('yyyy年MM月dd日').format(d) : '未選択';

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    // 日付バリデーション
    if (_taskType == TaskType.period) {
      final startErr = Validators.startDate(
          _startDate != null ? AppDateUtils.formatDate(_startDate!) : null);
      if (startErr != null) {
        _showError(startErr);
        return;
      }
      final endErr = Validators.endDate(
        _endDate != null ? AppDateUtils.formatDate(_endDate!) : null,
        _startDate != null ? AppDateUtils.formatDate(_startDate!) : null,
      );
      if (endErr != null) {
        _showError(endErr);
        return;
      }
    } else {
      final dlErr = Validators.deadlineDate(
          _deadlineDate != null ? AppDateUtils.formatDate(_deadlineDate!) : null);
      if (dlErr != null) {
        _showError(dlErr);
        return;
      }
    }

    setState(() => _saving = true);

    final now = AppDateUtils.nowIso();
    final task = Task(
      id: widget.initialTask?.id,
      goalId: widget.goalId,
      title: _titleCtrl.text.trim(),
      taskType: _taskType,
      startDate: _taskType == TaskType.period && _startDate != null
          ? AppDateUtils.formatDate(_startDate!)
          : null,
      endDate: _taskType == TaskType.period && _endDate != null
          ? AppDateUtils.formatDate(_endDate!)
          : null,
      deadlineDate: _taskType == TaskType.deadline && _deadlineDate != null
          ? AppDateUtils.formatDate(_deadlineDate!)
          : null,
      status: widget.initialTask?.status ?? TaskStatus.todo,
      priority: _priority,
      memo: _memoCtrl.text.trim().isEmpty ? null : _memoCtrl.text.trim(),
      gcalEventId: widget.initialTask?.gcalEventId,
      createdAt: widget.initialTask?.createdAt ?? now,
      updatedAt: now,
    );

    try {
      if (widget.initialTask == null) {
        await ref.read(taskListProvider.notifier).add(task);
      } else {
        await ref.read(taskListProvider.notifier).edit(task);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存に失敗しました: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initialTask != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'タスクを編集' : 'タスクを追加'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // タイトル
            TextFormField(
              controller: _titleCtrl,
              maxLength: 200,
              decoration: const InputDecoration(
                labelText: 'タイトル *',
                border: OutlineInputBorder(),
              ),
              validator: Validators.taskTitle,
            ),
            const SizedBox(height: 16),

            // 種別
            const Text('種別 *', style: TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 8),
            SegmentedButton<TaskType>(
              segments: const [
                ButtonSegment(
                  value: TaskType.deadline,
                  label: Text('締切タスク'),
                  icon: Icon(Icons.flag),
                ),
                ButtonSegment(
                  value: TaskType.period,
                  label: Text('期間タスク'),
                  icon: Icon(Icons.date_range),
                ),
              ],
              selected: {_taskType},
              onSelectionChanged: (s) => setState(() => _taskType = s.first),
            ),
            const SizedBox(height: 16),

            // 日付入力（種別に応じて切替）
            if (_taskType == TaskType.period) ...[
              _DateField(
                label: '開始日 *',
                value: _fmt(_startDate),
                onTap: () => _pickDate('start'),
                onClear: _startDate != null ? () => setState(() => _startDate = null) : null,
              ),
              const SizedBox(height: 12),
              _DateField(
                label: '終了日 *',
                value: _fmt(_endDate),
                onTap: () => _pickDate('end'),
                onClear: _endDate != null ? () => setState(() => _endDate = null) : null,
              ),
            ] else ...[
              _DateField(
                label: '締切日 *',
                value: _fmt(_deadlineDate),
                onTap: () => _pickDate('deadline'),
                onClear: _deadlineDate != null ? () => setState(() => _deadlineDate = null) : null,
              ),
            ],
            const SizedBox(height: 16),

            // 優先度
            DropdownButtonFormField<Priority>(
              value: _priority,
              decoration: const InputDecoration(
                labelText: '優先度 *',
                border: OutlineInputBorder(),
              ),
              items: Priority.values
                  .map((p) => DropdownMenuItem(value: p, child: Text(p.label)))
                  .toList(),
              onChanged: (v) => setState(() => _priority = v!),
            ),
            const SizedBox(height: 16),

            // メモ
            TextFormField(
              controller: _memoCtrl,
              maxLength: 500,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'メモ',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 24),

            // ボタン
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    child: const Text('キャンセル'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('保存'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (onClear != null)
                IconButton(icon: const Icon(Icons.clear, size: 18), onPressed: onClear),
              const Icon(Icons.calendar_today, size: 18),
              const SizedBox(width: 8),
            ],
          ),
        ),
        child: Text(value),
      ),
    );
  }
}
