// lib/models/date_filter.dart
enum DateFilterType {
  day,
  week,
  month,
  custom,
  all,
}

class DateFilter {
  final DateFilterType type;
  final DateTime? startDate;
  final DateTime? endDate;

  DateFilter({
    required this.type,
    this.startDate,
    this.endDate,
  });

  static DateFilter today() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return DateFilter(
      type: DateFilterType.day,
      startDate: today,
      endDate: today.add(const Duration(days: 1)),
    );
  }

  static DateFilter thisWeek() {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final start = DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day);
    final end = start.add(const Duration(days: 7));
    return DateFilter(
      type: DateFilterType.week,
      startDate: start,
      endDate: end,
    );
  }

  static DateFilter thisMonth() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, 1);
    final end = DateTime(now.year, now.month + 1, 1);
    return DateFilter(
      type: DateFilterType.month,
      startDate: start,
      endDate: end,
    );
  }

  static DateFilter custom(DateTime start, DateTime end) {
    return DateFilter(
      type: DateFilterType.custom,
      startDate: start,
      endDate: end,
    );
  }

  static DateFilter all() {
    return DateFilter(type: DateFilterType.all);
  }

  String get displayText {
    switch (type) {
      case DateFilterType.day:
        return 'Hoy';
      case DateFilterType.week:
        return 'Esta semana';
      case DateFilterType.month:
        return 'Este mes';
      case DateFilterType.custom:
        return 'Personalizado';
      case DateFilterType.all:
        return 'Todo';
    }
  }

  bool isInRange(DateTime date) {
    if (type == DateFilterType.all) return true;
    if (startDate == null || endDate == null) return true;
    return date.isAfter(startDate!.subtract(const Duration(seconds: 1))) &&
        date.isBefore(endDate!);
  }
}