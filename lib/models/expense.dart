import 'package:flutter/material.dart';

enum ExpenseCategory {
  food(
    label: 'أكل ومشروبات',
    shortLabel: 'أكل',
    icon: Icons.restaurant_rounded,
    color: Color(0xFFEA580C),
  ),
  transport(
    label: 'مواصلات',
    shortLabel: 'مواصلات',
    icon: Icons.directions_bus_rounded,
    color: Color(0xFF0284C7),
  ),
  bills(
    label: 'فواتير واشتراكات',
    shortLabel: 'فواتير',
    icon: Icons.receipt_long_rounded,
    color: Color(0xFF0F766E),
  ),
  shopping(
    label: 'تسوق وملابس',
    shortLabel: 'تسوق',
    icon: Icons.shopping_bag_rounded,
    color: Color(0xFFD97706),
  ),
  health(
    label: 'صحة وصيدلية',
    shortLabel: 'صحة',
    icon: Icons.medical_services_rounded,
    color: Color(0xFFDC2626),
  ),
  fun(
    label: 'ترفيه وخروج',
    shortLabel: 'ترفيه',
    icon: Icons.coffee_rounded,
    color: Color(0xFF0891B2),
  ),
  family(
    label: 'أسرة ومنزل',
    shortLabel: 'منزل',
    icon: Icons.home_rounded,
    color: Color(0xFF16A34A),
  ),
  other(
    label: 'أخرى',
    shortLabel: 'أخرى',
    icon: Icons.more_horiz_rounded,
    color: Color(0xFF64748B),
  );

  const ExpenseCategory({
    required this.label,
    required this.shortLabel,
    required this.icon,
    required this.color,
  });

  final String label;
  final String shortLabel;
  final IconData icon;
  final Color color;

  static ExpenseCategory fromName(String? value) {
    return ExpenseCategory.values.firstWhere(
      (c) => c.name == value,
      orElse: () => ExpenseCategory.other,
    );
  }
}

class Expense {
  const Expense({
    required this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.dateTime,
  });

  final String id;
  final String title;
  final double amount;
  final ExpenseCategory category;
  final DateTime dateTime;

  Expense copyWith({
    String? id,
    String? title,
    double? amount,
    ExpenseCategory? category,
    DateTime? dateTime,
  }) {
    return Expense(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      dateTime: dateTime ?? this.dateTime,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'amount': amount,
        'category': category.name,
        'dateTime': dateTime.toIso8601String(),
      };

  factory Expense.fromJson(Map<String, dynamic> json) {
    return Expense(
      id: (json['id'] as String?) ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: (json['title'] as String?) ?? 'مصروف',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      category: ExpenseCategory.fromName(json['category'] as String?),
      dateTime: DateTime.tryParse((json['dateTime'] as String?) ?? '') ?? DateTime.now(),
    );
  }
}

class CurrencyOption {
  const CurrencyOption({required this.code, required this.label});
  final String code;
  final String label;
}

const List<CurrencyOption> kCurrencyOptions = [
  CurrencyOption(code: 'ج.م', label: 'جنيه مصري (ج.م)'),
  CurrencyOption(code: 'ر.س', label: 'ريال سعودي (ر.س)'),
  CurrencyOption(code: 'د.إ', label: 'درهم إماراتي (د.إ)'),
  CurrencyOption(code: 'د.ك', label: 'دينار كويتي (د.ك)'),
  CurrencyOption(code: 'د.أ', label: 'دينار أردني (د.أ)'),
  CurrencyOption(code: '\$', label: 'دولار أمريكي (\$)'),
];
