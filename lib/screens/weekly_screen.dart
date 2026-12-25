import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../services/storage_service.dart';
import '../utils/formatters.dart';
import '../widgets/category_breakdown.dart';
import '../widgets/expense_tile.dart';
import '../widgets/weekly_bar_chart.dart';

class WeeklyScreen extends StatefulWidget {
  const WeeklyScreen({
    super.key,
    required this.store,
    required this.onEditExpense,
    required this.onDeleteExpense,
  });

  final MasroofiStore store;
  final ValueChanged<Expense> onEditExpense;
  final ValueChanged<Expense> onDeleteExpense;

  @override
  State<WeeklyScreen> createState() => _WeeklyScreenState();
}

class _WeeklyScreenState extends State<WeeklyScreen> {
  late DateTime _weekStart;
  DateTime? _filterDay;

  @override
  void initState() {
    super.initState();
    _weekStart = weekStartSaturday(DateTime.now());
  }

  void _shiftWeek(int delta) {
    setState(() {
      _weekStart = _weekStart.add(Duration(days: delta * 7));
      _filterDay = null;
    });
  }

  Future<void> _copyReport() async {
    final text = widget.store.buildWeeklySummaryText(_weekStart);
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم نسخ تقرير الأسبوع، تقدر تلصقه في واتساب أو الملاحظات'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final store = widget.store;

    final days = weekDaysFrom(_weekStart);
    final dayTotals = days.map(store.totalForDay).toList();
    final weekExpenses = store.expensesForWeek(_weekStart);
    final weekTotal = store.totalOf(weekExpenses);
    final avgPerDay = weekTotal / 7.0;

    final salaryRef = store.salaryForMonth(_weekStart);
    final weekPct = salaryRef > 0 ? ((weekTotal / salaryRef) * 100).round() : 0;

    // Highest spending day
    int peakIdx = -1;
    double peakVal = 0;
    for (var i = 0; i < dayTotals.length; i++) {
      if (dayTotals[i] > peakVal) {
        peakVal = dayTotals[i];
        peakIdx = i;
      }
    }

    final breakdown = store.categoryBreakdown(weekExpenses);
    final displayDays = _filterDay != null ? [_filterDay!] : days.reversed.toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        // Week Navigator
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
                onPressed: () => _shiftWeek(-1),
                tooltip: 'الأسبوع السابق',
                icon: const Icon(Icons.chevron_right_rounded),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      formatWeekLabel(_weekStart),
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      formatWeekRange(_weekStart),
                      style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _shiftWeek(1),
                tooltip: 'الأسبوع التالي',
                icon: const Icon(Icons.chevron_left_rounded),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Summary Card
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'إجمالي مصاريف الأسبوع',
                            style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            formatMoney(weekTotal, store.currency),
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w900,
                              color: cs.primary,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: weekExpenses.isEmpty ? null : _copyReport,
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text('نسخ التقرير'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _MiniStat(
                        label: 'متوسط اليوم',
                        value: formatMoney(avgPerDay, store.currency),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MiniStat(
                        label: 'أعلى يوم صرف',
                        value: peakIdx >= 0 ? weekdayName(days[peakIdx]) : '—',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MiniStat(
                        label: 'من المرتب',
                        value: '$weekPct%',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // 7-day Interactive Bar Chart
        Card(
          elevation: 0,
          color: cs.surfaceContainerLow,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'رسم مصاريف أيام الأسبوع',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    if (_filterDay != null)
                      TextButton(
                        onPressed: () => setState(() => _filterDay = null),
                        child: const Text('عرض الكل'),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'اضغط على أي يوم لعرض تفاصيله فقط',
                  style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                WeeklyBarChart(
                  days: days,
                  totals: dayTotals,
                  selectedDay: _filterDay,
                  onSelectDay: (d) => setState(() => _filterDay = d),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Weekly Category Breakdown
        CategoryBreakdownCard(
          title: 'راحت فين فلوس الأسبوع؟',
          entries: breakdown,
          total: weekTotal,
          currency: store.currency,
        ),
        const SizedBox(height: 16),

        // Day-by-Day Review
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _filterDay != null
                  ? 'تفاصيل يوم ${weekdayName(_filterDay!)}'
                  : 'مراجعة يوم بيوم',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(
              '${weekExpenses.length} عملية',
              style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ),
        const SizedBox(height: 10),

        if (weekExpenses.isEmpty)
          Card(
            elevation: 0,
            color: cs.surfaceContainerLowest,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.5)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'مفيش أي مصاريف مسجلة في الأسبوع ده.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
            ),
          )
        else
          ...displayDays.map((day) {
            final items = store.expensesForDay(day);
            if (items.isEmpty && _filterDay == null) {
              return const SizedBox.shrink();
            }
            final dayTotal = store.totalOf(items);
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          formatDayFull(day),
                          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          formatMoney(dayTotal, store.currency),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: dayTotal > 0 ? cs.error : cs.onSurfaceVariant,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (items.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                      child: Text(
                        'مفيش مصاريف في اليوم ده.',
                        style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    )
                  else
                    ...items.map(
                      (e) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ExpenseTile(
                          expense: e,
                          currency: store.currency,
                          onTap: () => widget.onEditExpense(e),
                          onDelete: () => widget.onDeleteExpense(e),
                        ),
                      ),
                    ),
                ],
              ),
            );
          }),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
