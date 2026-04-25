// lib/screens/goal_edit_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/goal.dart';
import '../providers/providers.dart';
import '../utils/color_utils.dart' as color_utils;
import '../utils/date_utils.dart';
import '../utils/validators.dart';

class GoalEditScreen extends ConsumerStatefulWidget {
  final Goal? initialGoal;

  const GoalEditScreen({super.key, this.initialGoal});

  @override
  ConsumerState<GoalEditScreen> createState() => _GoalEditScreenState();
}

class _GoalEditScreenState extends ConsumerState<GoalEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _memoCtrl;

  String? _category;
  DateTime? _deadline;
  Color _color = const Color(0xFF1A56A0);
  bool _saving = false;

  static const _categories = ['資格試験', '進路', '開発', 'その他'];

  @override
  void initState() {
    super.initState();
    final g = widget.initialGoal;
    _nameCtrl = TextEditingController(text: g?.name ?? '');
    _memoCtrl = TextEditingController(text: g?.memo ?? '');
    _category = g?.category;
    _deadline = AppDateUtils.parseDate(g?.deadline);
    if (g != null) _color = color_utils.hexToColor(g.colorLabel);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _memoCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _deadline = picked);
  }

  Future<void> _pickColor() async {
    Color tmp = _color;
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('色を選択'),
        content: SingleChildScrollView(
          child: ColorPicker(
            pickerColor: _color,
            onColorChanged: (c) => tmp = c,
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('キャンセル')),
          FilledButton(
            onPressed: () {
              setState(() => _color = tmp);
              Navigator.pop(context);
            },
            child: const Text('決定'),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final goal = Goal(
      id: widget.initialGoal?.id,
      name: _nameCtrl.text.trim(),
      deadline:
          _deadline != null ? AppDateUtils.formatDate(_deadline!) : null,
      category: _category,
      memo: _memoCtrl.text.trim().isEmpty ? null : _memoCtrl.text.trim(),
      colorLabel: colorToHex(_color),
      createdAt: widget.initialGoal?.createdAt ?? AppDateUtils.nowIso(),
      updatedAt: AppDateUtils.nowIso(),
    );

    try {
      if (widget.initialGoal == null) {
        await ref.read(goalListProvider.notifier).add(goal);
      } else {
        await ref.read(goalListProvider.notifier).edit(goal);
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

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initialGoal != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? '目標を編集' : '目標を追加'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // 目標名
            TextFormField(
              controller: _nameCtrl,
              maxLength: 100,
              decoration: const InputDecoration(
                labelText: '目標名 *',
                border: OutlineInputBorder(),
              ),
              validator: Validators.goalName,
            ),
            const SizedBox(height: 16),

            // カテゴリ
            DropdownButtonFormField<String>(
              value: _categories.contains(_category) ? _category : null,
              decoration: const InputDecoration(
                labelText: 'カテゴリ',
                border: OutlineInputBorder(),
              ),
              items: _categories
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) => setState(() => _category = v),
            ),
            const SizedBox(height: 16),

            // 最終締切日
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('最終締切日'),
              subtitle: Text(_deadline != null
                  ? DateFormat('yyyy年MM月dd日').format(_deadline!)
                  : '未設定'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_deadline != null)
                    IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(() => _deadline = null),
                    ),
                  IconButton(
                    icon: const Icon(Icons.calendar_today),
                    onPressed: _pickDeadline,
                  ),
                ],
              ),
            ),
            const Divider(),
            const SizedBox(height: 8),

            // 色ラベル
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('色ラベル *'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: _color,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: _pickColor,
                    child: const Text('変更'),
                  ),
                ],
              ),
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
