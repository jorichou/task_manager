// lib/utils/date_utils.dart

class AppDateUtils {
  static String nowIso() => DateTime.now().toIso8601String();

  static String formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static DateTime? parseDate(String? s) {
    if (s == null || s.isEmpty) return null;
    return DateTime.tryParse(s);
  }

  /// Google Calendar API 用: 終日イベントの end.date は翌日
  static String calendarEndDate(String dateStr) {
    final d = DateTime.parse(dateStr);
    final next = d.add(const Duration(days: 1));
    return formatDate(next);
  }
}
