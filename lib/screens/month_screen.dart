import 'package:flutter/material.dart';

import '../models/expense.dart';
import '../services/storage_service.dart';
import '../utils/formatters.dart';
import '../widgets/category_breakdown.dart';

class MonthScreen extends StatefulWidget {
  const MonthScreen({
    super.key,
    required this.store,
    required this.onEditSalary,
    required this.onJumpToDay,
  });

  final MasroofiStore store;
  final ValueChanged<DateTime> onEditSalary;
  final ValueChanged<DateTime> onJumpToDay;

  @override
  State<MonthScreen> createState() => _MonthScreenState();
}

class _MonthScreenState extends State<MonthScreen> {
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month, 1);
  }

  void _shiftMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta, 1);
    });
  }

  Future<void> _changeCurrency() async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'اختار العملة',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
              ...kCurrencyOptions.map(
                (opt) => ListTile(
                  title: Text(opt.label),
                  trailing: opt.code == widget.store.currency
                      ? const Icon(Icons.check_circle_rounded)
                      : null,
                  onTap: () => Navigator.pop(ctx, opt.code),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
    if (chosen != null) {
      await widget.store.setCurrency(chosen);
    }
  }

  Future<void> _confirmAction({
    required String title,
    required String message,
    required String confirmLabel,
    required Future<void> Function() action,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(confirmLabel),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await action();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final store = widget.store;

    final salary = store.salaryForMonth(_month);
    final items = store.expensesForMonth(_month);
    final spent = store.totalOf(items);
    final remaining = salary - spent;
    final saveRate = salary > 0 ? ((remaining / salary) * 100).round() : 0;
    final usedRatio = salary > 0 ? (spent / salary).clamp(0.0, 1.0) : 0.0;
    final breakdown = store.categoryBreakdown(items);

    // Group expenses by day descending
    final byDay = <DateTime, double>{};
    for (final e in items) {
      final d = dateOnly(e.dateTime);
      byDay[d] = (byDay[d] ?? 0) + e.amount;
    }
    final activeDays = byDay.keys.toList()..sort((a, b) => b.compareTo(a));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        // Month Navigator
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: () => _shiftMonth(-1),
                tooltip: 'الشهر السابق',
                icon: const Icon(Icons.chevron_right_rounded),
              ),
              Expanded(
                child: Text(
                  formatMonthYear(_month),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                onPressed: () => _shiftMonth(1),
                tooltip: 'الشهر التالي',
                icon: const Icon(Icons.chevron_left_rounded),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Monthly Salary Card
        Card(
          elevation: 0,
          color: cs.surfaceContainerLow,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'ملخص المرتب والمصاريف',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => widget.onEditSalary(_month),
                      icon: const Icon(Icons.edit_rounded, size: 16),
                      label: const Text('تعديل المرتب'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _RowMetric(
                  label: 'مرتب ${monthName(_month)}',
                  value: formatMoney(salary, store.currency),
                  color: cs.onSurface,
                ),
                const SizedBox(height: 8),
                _RowMetric(
                  label: 'إجمالي المصاريف (${items.length} عملية)',
                  value: formatMoney(spent, store.currency),
                  color: cs.error,
                ),
                const Divider(height: 22),
                _RowMetric(
                  label: remaining >= 0 ? 'المتبقي / المدخر' : 'العجز عن المرتب',
                  value: formatMoney(remaining, store.currency),
                  color: remaining >= 0 ? const Color(0xFF16A34A) : cs.error,
                  bold: true,
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: usedRatio,
                    minHeight: 8,
                    backgroundColor: cs.surfaceContainerHighest,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      usedRatio >= 0.95 ? cs.error : cs.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  remaining >= 0
                      ? 'وفرت حوالي $saveRate% من مرتب الشهر حتى الآن.'
                      : 'مصاريفك تجاوزت المرتب بنسبة ${(-saveRate)}%.',
                  style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Category breakdown
        CategoryBreakdownCard(
          title: 'توزيع مصاريف الشهر',
          entries: breakdown,
          total: spent,
          currency: store.currency,
        ),
        const SizedBox(height: 14),

        // Active days history
        if (activeDays.isNotEmpty) ...[
          Card(
            elevation: 0,
            color: cs.surfaceContainerLow,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'سجل أيام الصرف',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  ...activeDays.map(
                    (day) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: cs.primaryContainer,
                        foregroundColor: cs.onPrimaryContainer,
                        child: Text(
                          '${day.day}',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      title: Text(
                        formatDayFull(day),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            formatMoney(byDay[day]!, store.currency),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: cs.error,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          const Icon(Icons.chevron_left_rounded, size: 18),
                        ],
                      ),
                      onTap: () => widget.onJumpToDay(day),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],

        // Settings Card
        Card(
          elevation: 0,
          color: cs.surfaceContainerLow,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.currency_exchange_rounded),
                title: const Text('العملة'),
                subtitle: Text(store.currency),
                trailing: const Icon(Icons.chevron_left_rounded),
                onTap: _changeCurrency,
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.auto_awesome_outlined),
                title: const Text('تحميل بيانات تجريبية'),
                subtitle: const Text('استبدال المصاريف بأمثلة جاهزة للمراجعة'),
                onTap: () => _confirmAction(
                  title: 'تحميل بيانات تجريبية؟',
                  message: 'هيتم استبدال المصاريف الحالية بأمثلة لأخر 7 أيام عشان تجرب مراجعة الأسبوع.',
                  confirmLabel: 'تحميل',
                  action: store.loadSampleData,
                ),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: Icon(Icons.delete_sweep_outlined, color: cs.error),
                title: Text('مسح كل المصاريف', style: TextStyle(color: cs.error)),
                subtitle: const Text('هيبقي المرتب زي ما هو'),
                onTap: () => _confirmAction(
                  title: 'مسح كل المصاريف؟',
                  message: 'متأكد إنك عايز تمسح جميع المصاريف المسجلة؟',
                  confirmLabel: 'مسح',
                  action: store.clearExpenses,
                ),
              ),
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: const Icon(Icons.restart_alt_rounded),
                title: const Text('إعادة ضبط التطبيق'),
                subtitle: const Text('الرجوع لشاشة إدخال المرتب من الأول'),
                onTap: () => _confirmAction(
                  title: 'إعادة ضبط التطبيق؟',
                  message: 'هيتم مسح المرتب والمصاريف والرجوع لشاشة البداية.',
                  confirmLabel: 'إعادة ضبط',
                  action: store.resetAll,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RowMetric extends StatelessWidget {
  const _RowMetric({
    required this.label,
    required this.value,
    required this.color,
    this.bold = false,
  });

  final String label;
  final String value;
  final Color color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
            fontSize: bold ? 15 : 14,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: bold ? 17 : 15,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
