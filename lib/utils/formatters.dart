const List<String> kArabicMonths = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

const List<String> kArabicWeekdaysFull = [
  'الإثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

const List<String> kArabicWeekdaysShort = [
  'إثن',
  'ثلا',
  'أرب',
  'خمي',
  'جمع',
  'سبت',
  'أحد',
];

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

bool isSameMonth(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month;

String monthKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}';

String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Returns the Saturday starting the Arab/Egyptian week containing [date].
DateTime weekStartSaturday(DateTime date) {
  final d = dateOnly(date);
  // Dart weekday: Mon=1 .. Fri=5, Sat=6, Sun=7
  // Days since Saturday: Sat->0, Sun->1, Mon->2, ..., Fri->6
  final offset = (d.weekday + 1) % 7;
  return d.subtract(Duration(days: offset));
}

/// Returns all 7 days from Saturday to Friday for the week starting at [saturday].
List<DateTime> weekDaysFrom(DateTime saturday) {
  final base = dateOnly(saturday);
  return List.generate(7, (i) => base.add(Duration(days: i)));
}

int daysInMonth(DateTime d) => DateTime(d.year, d.month + 1, 0).day;

String weekdayName(DateTime d) => kArabicWeekdaysFull[d.weekday - 1];

String weekdayShort(DateTime d) => kArabicWeekdaysShort[d.weekday - 1];

String monthName(DateTime d) => kArabicMonths[d.month - 1];

String formatMonthYear(DateTime d) => '${monthName(d)} ${d.year}';

String formatDayShort(DateTime d) => '${d.day} ${monthName(d)}';

String formatDayFull(DateTime d, {DateTime? now}) {
  final today = dateOnly(now ?? DateTime.now());
  final target = dateOnly(d);
  final diff = target.difference(today).inDays;
  if (diff == 0) return 'اليوم · ${weekdayName(d)} ${formatDayShort(d)}';
  if (diff == -1) return 'أمس · ${weekdayName(d)} ${formatDayShort(d)}';
  return '${weekdayName(d)} ${formatDayShort(d)}';
}

String formatWeekRange(DateTime weekStart) {
  final end = weekStart.add(const Duration(days: 6));
  if (weekStart.month == end.month) {
    return '${weekStart.day} - ${end.day} ${monthName(end)}';
  }
  return '${formatDayShort(weekStart)} - ${formatDayShort(end)}';
}

String formatWeekLabel(DateTime weekStart, {DateTime? now}) {
  final currentStart = weekStartSaturday(now ?? DateTime.now());
  final diffDays = dateOnly(weekStart).difference(currentStart).inDays;
  if (diffDays == 0) return 'هذا الأسبوع';
  if (diffDays == -7) return 'الأسبوع الماضي';
  if (diffDays == 7) return 'الأسبوع القادم';
  return formatWeekRange(weekStart);
}

String formatTime(DateTime d) {
  final hour24 = d.hour;
  final minute = d.minute.toString().padLeft(2, '0');
  final period = hour24 >= 12 ? 'م' : 'ص';
  final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  return '$hour12:$minute $period';
}

String formatNumber(double value) {
  final isNegative = value < 0;
  final absVal = value.abs();
  final hasDecimals = (absVal - absVal.truncateToDouble()).abs() >= 0.005;
  final fixed = hasDecimals ? absVal.toStringAsFixed(2) : absVal.round().toString();
  final parts = fixed.split('.');
  final intPart = parts[0];
  final buffer = StringBuffer();
  for (var i = 0; i < intPart.length; i++) {
    if (i > 0 && (intPart.length - i) % 3 == 0) {
      buffer.write(',');
    }
    buffer.write(intPart[i]);
  }
  if (parts.length > 1) {
    // Strip trailing zeros after decimal
    var dec = parts[1].replaceAll(RegExp(r'0+$'), '');
    if (dec.isNotEmpty) {
      buffer.write('.$dec');
    }
  }
  return isNegative ? '-${buffer.toString()}' : buffer.toString();
}

String formatMoney(double value, String currency) =>
    '${formatNumber(value)} $currency';
