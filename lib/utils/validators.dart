// lib/utils/validators.dart

class Validators {
  static String? goalName(String? value) {
    if (value == null || value.trim().isEmpty) return '目標名を入力してください';
    if (value.trim().length > 100) return '100文字以内で入力してください';
    return null;
  }

  static String? taskTitle(String? value) {
    if (value == null || value.trim().isEmpty) return 'タイトルを入力してください';
    if (value.trim().length > 200) return '200文字以内で入力してください';
    return null;
  }

  static String? startDate(String? value) {
    if (value == null || value.isEmpty) return '開始日を選択してください';
    return null;
  }

  static String? endDate(String? value, String? startDate) {
    if (value == null || value.isEmpty) return '終了日を選択してください';
    if (startDate != null && startDate.isNotEmpty) {
      final start = DateTime.parse(startDate);
      final end = DateTime.parse(value);
      if (end.isBefore(start)) return '終了日は開始日以降の日付を選択してください';
    }
    return null;
  }

  static String? deadlineDate(String? value) {
    if (value == null || value.isEmpty) return '締切日を選択してください';
    return null;
  }

  static bool isValidColorLabel(String color) {
    final regex = RegExp(r'^#[0-9A-Fa-f]{6}$');
    return regex.hasMatch(color);
  }
}
