import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/expense.dart';
import '../utils/formatters.dart';

class MasroofiStore extends ChangeNotifier {
  static const _kOnboardedKey = 'masroofi_onboarded_v1';
  static const _kDefaultSalaryKey = 'masroofi_default_salary_v1';
  static const _kCurrencyKey = 'masroofi_currency_v1';
  static const _kSalaryByMonthKey = 'masroofi_salary_by_month_v1';
  static const _kExpensesKey = 'masroofi_expenses_v1';

  SharedPreferences? _prefs;

  bool _isLoaded = false;
  bool _isOnboarded = false;
  double _defaultSalary = 0;
  String _currency = 'ج.م';
  Map<String, double> _salaryByMonth = {};
  List<Expense> _expenses = [];

  bool get isLoaded => _isLoaded;
  bool get isOnboarded => _isOnboarded;
  double get defaultSalary => _defaultSalary;
  String get currency => _currency;
  List<Expense> get expenses => List.unmodifiable(_expenses);

  Future<void> init({SharedPreferences? preferences}) async {
    _prefs = preferences ?? await SharedPreferences.getInstance();
    _isOnboarded = _prefs!.getBool(_kOnboardedKey) ?? false;
    _defaultSalary = _prefs!.getDouble(_kDefaultSalaryKey) ?? 0;
    _currency = _prefs!.getString(_kCurrencyKey) ?? 'ج.م';

    final salaryJson = _prefs!.getString(_kSalaryByMonthKey);
    if (salaryJson != null && salaryJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(salaryJson) as Map<String, dynamic>;
        _salaryByMonth = decoded.map(
          (k, v) => MapEntry(k, (v as num).toDouble()),
        );
      } catch (_) {
        _salaryByMonth = {};
      }
    }

    final expensesJson = _prefs!.getString(_kExpensesKey);
    if (expensesJson != null && expensesJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(expensesJson) as List<dynamic>;
        _expenses = decoded
            .whereType<Map<String, dynamic>>()
            .map(Expense.fromJson)
            .toList()
          ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
      } catch (_) {
        _expenses = [];
      }
    }

    _isLoaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = _prefs;
    if (prefs == null) return;
    await prefs.setBool(_kOnboardedKey, _isOnboarded);
    await prefs.setDouble(_kDefaultSalaryKey, _defaultSalary);
    await prefs.setString(_kCurrencyKey, _currency);
    await prefs.setString(_kSalaryByMonthKey, jsonEncode(_salaryByMonth));
    await prefs.setString(
      _kExpensesKey,
      jsonEncode(_expenses.map((e) => e.toJson()).toList()),
    );
  }

  double salaryForMonth(DateTime month) {
    final key = monthKey(month);
    return _salaryByMonth[key] ?? _defaultSalary;
  }

  bool hasCustomSalaryForMonth(DateTime month) =>
      _salaryByMonth.containsKey(monthKey(month));

  Future<void> completeOnboarding({
    required double salary,
    required String currency,
    bool withSampleData = false,
  }) async {
    final now = DateTime.now();
    _defaultSalary = salary;
    _currency = currency;
    _salaryByMonth[monthKey(now)] = salary;
    _isOnboarded = true;
    if (withSampleData) {
      _expenses = _generateSampleExpenses(now);
    }
    notifyListeners();
    await _persist();
  }

  Future<void> setSalary(double salary, {DateTime? forMonth}) async {
    final target = forMonth ?? DateTime.now();
    _salaryByMonth[monthKey(target)] = salary;
    if (isSameMonth(target, DateTime.now()) || _defaultSalary <= 0) {
      _defaultSalary = salary;
    }
    notifyListeners();
    await _persist();
  }

  Future<void> setCurrency(String currency) async {
    _currency = currency;
    notifyListeners();
    await _persist();
  }

  Future<void> addExpense(Expense expense) async {
    _expenses.add(expense);
    _sortExpenses();
    notifyListeners();
    await _persist();
  }

  Future<void> updateExpense(Expense updated) async {
    final idx = _expenses.indexWhere((e) => e.id == updated.id);
    if (idx != -1) {
      _expenses[idx] = updated;
      _sortExpenses();
      notifyListeners();
      await _persist();
    }
  }

  Future<Expense?> deleteExpense(String id) async {
    final idx = _expenses.indexWhere((e) => e.id == id);
    if (idx == -1) return null;
    final removed = _expenses.removeAt(idx);
    notifyListeners();
    await _persist();
    return removed;
  }

  Future<void> restoreExpense(Expense expense) async {
    if (_expenses.any((e) => e.id == expense.id)) return;
    _expenses.add(expense);
    _sortExpenses();
    notifyListeners();
    await _persist();
  }

  Future<void> loadSampleData() async {
    final now = DateTime.now();
    if (_defaultSalary <= 0) {
      _defaultSalary = 12000;
      _salaryByMonth[monthKey(now)] = 12000;
    }
    _expenses = _generateSampleExpenses(now);
    _sortExpenses();
    notifyListeners();
    await _persist();
  }

  Future<void> clearExpenses() async {
    _expenses = [];
    notifyListeners();
    await _persist();
  }

  Future<void> resetAll() async {
    _isOnboarded = false;
    _defaultSalary = 0;
    _salaryByMonth = {};
    _expenses = [];
    notifyListeners();
    await _persist();
  }

  void _sortExpenses() {
    _expenses.sort((a, b) => b.dateTime.compareTo(a.dateTime));
  }

  List<Expense> expensesForDay(DateTime day) {
    return _expenses.where((e) => isSameDay(e.dateTime, day)).toList()
      ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
  }

  List<Expense> expensesForWeek(DateTime weekStart) {
    final start = dateOnly(weekStart);
    final end = start.add(const Duration(days: 7));
    return _expenses
        .where((e) => !e.dateTime.isBefore(start) && e.dateTime.isBefore(end))
        .toList()
      ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
  }

  List<Expense> expensesForMonth(DateTime month) {
    return _expenses.where((e) => isSameMonth(e.dateTime, month)).toList()
      ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
  }

  double totalOf(Iterable<Expense> items) =>
      items.fold(0.0, (sum, e) => sum + e.amount);

  double totalForDay(DateTime day) => totalOf(expensesForDay(day));

  double totalForWeek(DateTime weekStart) => totalOf(expensesForWeek(weekStart));

  double totalForMonth(DateTime month) => totalOf(expensesForMonth(month));

  double remainingForMonth(DateTime month) =>
      salaryForMonth(month) - totalForMonth(month);

  /// Calculates suggested safe spending per remaining day of [month]
  /// (including [referenceDay] if viewing the current month).
  double suggestedDailyBudget(DateTime month, {DateTime? now}) {
    final today = dateOnly(now ?? DateTime.now());
    final remaining = remainingForMonth(month);
    if (remaining <= 0) return 0;

    if (isSameMonth(month, today)) {
      final totalDays = daysInMonth(month);
      final daysLeft = (totalDays - today.day + 1).clamp(1, totalDays);
      return remaining / daysLeft;
    }
    return remaining / daysInMonth(month);
  }

  /// Returns category totals sorted descending.
  List<MapEntry<ExpenseCategory, double>> categoryBreakdown(
    Iterable<Expense> items,
  ) {
    final map = <ExpenseCategory, double>{};
    for (final e in items) {
      map[e.category] = (map[e.category] ?? 0) + e.amount;
    }
    return map.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  }

  /// Generates a clean shareable Arabic weekly report.
  String buildWeeklySummaryText(DateTime weekStart) {
    final days = weekDaysFrom(weekStart);
    final items = expensesForWeek(weekStart);
    final total = totalOf(items);
    final buffer = StringBuffer();
    buffer.writeln('تقرير مصروفي الأسبوعي (${formatWeekRange(weekStart)})');
    buffer.writeln('الإجمالي: ${formatMoney(total, _currency)}');
    buffer.writeln('عدد المصاريف: ${items.length}');
    buffer.writeln('---');
    for (final day in days) {
      final dayItems = expensesForDay(day);
      if (dayItems.isEmpty) continue;
      final dayTotal = totalOf(dayItems);
      buffer.writeln(
        '${weekdayName(day)} (${formatDayShort(day)}): ${formatMoney(dayTotal, _currency)}',
      );
      for (final item in dayItems) {
        buffer.writeln('  • ${item.title}: ${formatMoney(item.amount, _currency)}');
      }
    }
    final monthRemaining = remainingForMonth(weekStart);
    buffer.writeln('---');
    buffer.writeln('المتبقي من مرتب الشهر: ${formatMoney(monthRemaining, _currency)}');
    return buffer.toString().trim();
  }

  List<Expense> _generateSampleExpenses(DateTime now) {
    final base = dateOnly(now);
    final samples = <Expense>[];
    var idCounter = 1;

    void add(int daysAgo, int hour, int min, String title, double amount, ExpenseCategory cat) {
      final dt = base.subtract(Duration(days: daysAgo)).add(Duration(hours: hour, minutes: min));
      samples.add(
        Expense(
          id: 'sample_${idCounter++}',
          title: title,
          amount: amount,
          category: cat,
          dateTime: dt,
        ),
      );
    }

    add(0, 9, 30, 'فطار وقهوة الصبح', 85, ExpenseCategory.food);
    add(0, 14, 15, 'مواصلات للعمل', 45, ExpenseCategory.transport);
    add(1, 13, 0, 'غداء مع زمايل الشغل', 210, ExpenseCategory.food);
    add(1, 19, 40, 'طلبات السوبرماركت', 460, ExpenseCategory.family);
    add(2, 10, 20, 'اشتراك الموبايل والإنترنت', 320, ExpenseCategory.bills);
    add(2, 20, 10, 'أدوية من الصيدلية', 145, ExpenseCategory.health);
    add(3, 18, 0, 'بنزين السيارة', 280, ExpenseCategory.transport);
    add(4, 21, 15, 'خروجة وقهوة مع الأصدقاء', 260, ExpenseCategory.fun);
    add(5, 16, 30, 'قميص جديد', 550, ExpenseCategory.shopping);
    add(6, 15, 0, 'فاكهة وخضار للبيت', 310, ExpenseCategory.family);

    return samples;
  }
}
