enum AccountingPeriodUnit { month, quarter, year }

class AccountingPeriodBounds {
  const AccountingPeriodBounds({
    required this.start,
    required this.end,
    required this.anchor,
    required this.label,
    required this.quarterNumber,
    required this.fiscalYear,
  });

  final DateTime start;
  final DateTime end;
  final DateTime anchor;
  final String label;
  final int quarterNumber;
  final int fiscalYear;

  static AccountingPeriodBounds resolve({
    required DateTime date,
    required AccountingPeriodUnit unit,
    bool useCustomCalendar = false,
    int cycleStartDay = 1,
    int fiscalYearStartMonth = 1,
  }) {
    final startDay = cycleStartDay.clamp(1, 28).toInt();
    final startMonth = fiscalYearStartMonth.clamp(1, 12).toInt();

    if (!useCustomCalendar) {
      return _natural(date: date, unit: unit);
    }

    final currentMonthStart = _monthStartFor(date, startDay);
    final fiscalStart = _fiscalYearStartFor(
      currentMonthStart,
      startMonth,
      startDay,
    );
    final monthOffset = _monthDistance(fiscalStart, currentMonthStart);
    final quarterNumber = monthOffset ~/ 3 + 1;

    switch (unit) {
      case AccountingPeriodUnit.month:
        final start = currentMonthStart;
        final end = _exclusiveMonthStart(start, 1, startDay)
            .subtract(const Duration(microseconds: 1));
        return AccountingPeriodBounds(
          start: start,
          end: end,
          anchor: start,
          label: '${start.year}年${start.month}月账期',
          quarterNumber: quarterNumber,
          fiscalYear: fiscalStart.year,
        );
      case AccountingPeriodUnit.quarter:
        final start = DateTime(
          fiscalStart.year,
          fiscalStart.month + (quarterNumber - 1) * 3,
          startDay,
        );
        final end = _exclusiveMonthStart(start, 3, startDay)
            .subtract(const Duration(microseconds: 1));
        return AccountingPeriodBounds(
          start: start,
          end: end,
          anchor: start,
          label: '${fiscalStart.year}财年第$quarterNumber季度',
          quarterNumber: quarterNumber,
          fiscalYear: fiscalStart.year,
        );
      case AccountingPeriodUnit.year:
        final start = fiscalStart;
        final end = _exclusiveMonthStart(start, 12, startDay)
            .subtract(const Duration(microseconds: 1));
        return AccountingPeriodBounds(
          start: start,
          end: end,
          anchor: start,
          label: '${fiscalStart.year}财年',
          quarterNumber: quarterNumber,
          fiscalYear: fiscalStart.year,
        );
    }
  }

  static AccountingPeriodBounds _natural({
    required DateTime date,
    required AccountingPeriodUnit unit,
  }) {
    switch (unit) {
      case AccountingPeriodUnit.month:
        final start = DateTime(date.year, date.month);
        return AccountingPeriodBounds(
          start: start,
          end: DateTime(start.year, start.month + 1)
              .subtract(const Duration(microseconds: 1)),
          anchor: start,
          label: '${start.year}年${start.month}月',
          quarterNumber: ((start.month - 1) ~/ 3) + 1,
          fiscalYear: start.year,
        );
      case AccountingPeriodUnit.quarter:
        final quarter = ((date.month - 1) ~/ 3) + 1;
        final start = DateTime(date.year, (quarter - 1) * 3 + 1);
        return AccountingPeriodBounds(
          start: start,
          end: DateTime(start.year, start.month + 3)
              .subtract(const Duration(microseconds: 1)),
          anchor: start,
          label: '${start.year}年第$quarter季度',
          quarterNumber: quarter,
          fiscalYear: start.year,
        );
      case AccountingPeriodUnit.year:
        final start = DateTime(date.year);
        return AccountingPeriodBounds(
          start: start,
          end: DateTime(start.year + 1)
              .subtract(const Duration(microseconds: 1)),
          anchor: start,
          label: '${start.year}年',
          quarterNumber: ((date.month - 1) ~/ 3) + 1,
          fiscalYear: start.year,
        );
    }
  }

  static DateTime _monthStartFor(DateTime date, int startDay) {
    final candidate = DateTime(date.year, date.month, startDay);
    if (!date.isBefore(candidate)) return candidate;
    return DateTime(date.year, date.month - 1, startDay);
  }

  static DateTime _fiscalYearStartFor(
    DateTime monthStart,
    int fiscalStartMonth,
    int startDay,
  ) {
    final candidate = DateTime(
      monthStart.year,
      fiscalStartMonth,
      startDay,
    );
    if (!monthStart.isBefore(candidate)) return candidate;
    return DateTime(monthStart.year - 1, fiscalStartMonth, startDay);
  }

  static DateTime _exclusiveMonthStart(
    DateTime start,
    int monthDelta,
    int startDay,
  ) =>
      DateTime(start.year, start.month + monthDelta, startDay);

  static int _monthDistance(DateTime from, DateTime to) =>
      (to.year - from.year) * 12 + to.month - from.month;
}
