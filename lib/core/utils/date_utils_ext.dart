import 'package:intl/intl.dart';

class DateUtilsExt {
  DateUtilsExt._();

  static String toYearMonth(DateTime date) {
    return DateFormat('yyyy-MM').format(date);
  }

  static String toIsoDate(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }

  static DateTime parseYearMonth(String yearMonth) {
    final parts = yearMonth.split('-');
    if (parts.length != 2) return DateTime.now();
    final year = int.tryParse(parts[0]) ?? DateTime.now().year;
    final month = int.tryParse(parts[1]) ?? DateTime.now().month;
    return DateTime(year, month, 1);
  }

  static String formatMonthLabel(String yearMonth) {
    final date = parseYearMonth(yearMonth);
    return DateFormat('MMMM yyyy').format(date);
  }

  static String formatShortMonthLabel(String yearMonth) {
    final date = parseYearMonth(yearMonth);
    return DateFormat('MMM yyyy').format(date);
  }

  static String formatDisplayDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (date.year == now.year) {
      return DateFormat('d MMM').format(date);
    }
    return DateFormat('d MMM yyyy').format(date);
  }

  static String previousYearMonth(String yearMonth) {
    final dt = parseYearMonth(yearMonth);
    final prev = DateTime(dt.year, dt.month - 1, 1);
    return toYearMonth(prev);
  }

  static String nextYearMonth(String yearMonth) {
    final dt = parseYearMonth(yearMonth);
    final next = DateTime(dt.year, dt.month + 1, 1);
    return toYearMonth(next);
  }

  static int daysInMonth(String yearMonth) {
    final dt = parseYearMonth(yearMonth);
    return DateTime(dt.year, dt.month + 1, 0).day;
  }

  static List<String> monthsBetweenInclusive(String startYm, String endYm) {
    final start = parseYearMonth(startYm);
    final end = parseYearMonth(endYm);
    final result = <String>[];
    var cursor = DateTime(start.year, start.month, 1);
    while (!cursor.isAfter(end)) {
      result.add(toYearMonth(cursor));
      cursor = DateTime(cursor.year, cursor.month + 1, 1);
    }
    return result;
  }
}
