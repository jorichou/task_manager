// lib/app.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers/providers.dart';
import 'screens/main_screen.dart';

class TaskManagerApp extends ConsumerWidget {
  const TaskManagerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeModeSetting = ref.watch(themeModeProvider);

    final themeMode = switch (themeModeSetting) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };

    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF1A56A0),
    );
    final darkColorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF1A56A0),
      brightness: Brightness.dark,
    );

    return MaterialApp(
      title: '課題管理',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: ThemeData(
        colorScheme: colorScheme,
        useMaterial3: true,
        fontFamily: 'NotoSansJP',
      ),
      darkTheme: ThemeData(
        colorScheme: darkColorScheme,
        useMaterial3: true,
        fontFamily: 'NotoSansJP',
      ),
      home: const MainScreen(),
    );
  }
}
