// lib/screens/calendar_picker_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/goal.dart';
import '../models/task.dart';
import '../providers/providers.dart';
import '../services/google_calendar_service.dart';

class CalendarPickerScreen extends ConsumerStatefulWidget {
  final Task task;
  final Goal goal;

  const CalendarPickerScreen({
    super.key,
    required this.task,
    required this.goal,
  });

  @override
  ConsumerState<CalendarPickerScreen> createState() =>
      _CalendarPickerScreenState();
}

class _CalendarPickerScreenState
    extends ConsumerState<CalendarPickerScreen> {
  List<CalendarInfo>? _calendars;
  String? _selectedCalendarId;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCalendars();
  }

  Future<void> _loadCalendars() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final service = ref.read(googleCalendarServiceProvider);
      final cals = await service.listCalendars();
      setState(() {
        _calendars = cals;
        if (cals.isNotEmpty) _selectedCalendarId = cals.first.id;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Googleカレンダーへの接続に失敗しました。\nネットワーク接続を確認してください。';
        _loading = false;
      });
    }
  }

  Future<void> _add() async {
    if (_selectedCalendarId == null) return;
    setState(() => _saving = true);

    try {
      final service = ref.read(googleCalendarServiceProvider);
      String eventId;

      if (widget.task.gcalEventId != null) {
        try {
          await service.patchEvent(widget.task, widget.goal);
          eventId = widget.task.gcalEventId!;
        } catch (e) {
          // 404 の場合は insert にフォールバック
          eventId =
              await service.insertEvent(widget.task, widget.goal, _selectedCalendarId!);
        }
      } else {
        eventId = await service.insertEvent(
            widget.task, widget.goal, _selectedCalendarId!);
      }

      await ref
          .read(taskListProvider.notifier)
          .updateGcalEventId(widget.task, eventId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('カレンダーに追加しました')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  'Googleカレンダーへの接続に失敗しました。\nネットワーク接続を確認してください。')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('カレンダーを選択')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _loadCalendars,
                        icon: const Icon(Icons.refresh),
                        label: const Text('再試行'),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: ListView.builder(
                        itemCount: _calendars?.length ?? 0,
                        itemBuilder: (ctx, i) {
                          final cal = _calendars![i];
                          return RadioListTile<String>(
                            title: Text(cal.summary),
                            value: cal.id,
                            groupValue: _selectedCalendarId,
                            onChanged: (v) =>
                                setState(() => _selectedCalendarId = v),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _saving
                                  ? null
                                  : () => Navigator.pop(context),
                              child: const Text('キャンセル'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              onPressed: _saving ? null : _add,
                              child: _saving
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    )
                                  : const Text('追加'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}
