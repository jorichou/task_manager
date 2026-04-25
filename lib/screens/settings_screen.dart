// lib/screens/settings_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/providers.dart';
import '../services/export_service.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String? _signedInEmail;
  bool _loadingAuth = true;

  @override
  void initState() {
    super.initState();
    _loadEmail();
  }

  Future<void> _loadEmail() async {
    final service = ref.read(googleCalendarServiceProvider);
    final email = await service.getSignedInEmail();
    if (mounted) setState(() {
      _signedInEmail = email;
      _loadingAuth = false;
    });
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Googleアカウントの連携解除'),
        content: const Text('Googleアカウントの連携を解除しますか？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('ログアウト'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await ref.read(googleCalendarServiceProvider).signOut();
    if (mounted) setState(() => _signedInEmail = null);
  }

  Future<void> _exportCsv() async {
    final goals = ref.read(goalListProvider).valueOrNull ?? [];
    final tasks = ref.read(taskListProvider).valueOrNull ?? [];
    try {
      await ref.read(exportServiceProvider).exportCsv(goals, tasks);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('エクスポートが完了しました')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('エクスポートに失敗しました')),
        );
      }
    }
  }

  Future<void> _exportJson() async {
    final goals = ref.read(goalListProvider).valueOrNull ?? [];
    final tasks = ref.read(taskListProvider).valueOrNull ?? [];
    try {
      await ref.read(exportServiceProvider).exportJson(goals, tasks);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('エクスポートが完了しました')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('エクスポートに失敗しました')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('設定')),
      body: ListView(
        children: [
          // ─── 表示 ───────────────────────────────────────
          const _SectionHeader(title: '表示'),

          ListTile(
            title: const Text('ダークモード'),
            trailing: DropdownButton<String>(
              value: themeMode,
              underline: const SizedBox(),
              items: const [
                DropdownMenuItem(value: 'system', child: Text('システム設定に従う')),
                DropdownMenuItem(value: 'light', child: Text('ライト')),
                DropdownMenuItem(value: 'dark', child: Text('ダーク')),
              ],
              onChanged: (v) {
                if (v != null) {
                  ref.read(themeModeProvider.notifier).state = v;
                }
              },
            ),
          ),

          const Divider(),

          // ─── Googleアカウント ─────────────────────────────
          const _SectionHeader(title: 'Googleカレンダー連携'),

          _loadingAuth
              ? const ListTile(
                  title: Text('読み込み中...'),
                  trailing: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : _signedInEmail != null
                  ? ListTile(
                      leading: const Icon(Icons.account_circle),
                      title: const Text('Googleアカウント'),
                      subtitle: Text(_signedInEmail!),
                      trailing: TextButton(
                        onPressed: _signOut,
                        child: const Text('ログアウト'),
                      ),
                    )
                  : ListTile(
                      leading: const Icon(Icons.account_circle_outlined),
                      title: const Text('未連携'),
                      subtitle: const Text('タスクをカレンダーに追加すると連携されます'),
                    ),

          const Divider(),

          // ─── エクスポート ─────────────────────────────────
          const _SectionHeader(title: 'データエクスポート'),

          ListTile(
            leading: const Icon(Icons.table_chart_outlined),
            title: const Text('CSV でエクスポート'),
            onTap: _exportCsv,
          ),
          ListTile(
            leading: const Icon(Icons.data_object),
            title: const Text('JSON でエクスポート'),
            onTap: _exportJson,
          ),

          const Divider(),

          // ─── アプリ情報 ───────────────────────────────────
          const _SectionHeader(title: 'アプリ情報'),
          const ListTile(
            title: Text('バージョン'),
            trailing: Text('1.0.0'),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}
