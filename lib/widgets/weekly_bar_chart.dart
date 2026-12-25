import 'package:flutter/material.dart';

import '../utils/formatters.dart';

class WeeklyBarChart extends StatelessWidget {
  const WeeklyBarChart({
    super.key,
    required this.days,
    required this.totals,
    required this.selectedDay,
    required this.onSelectDay,
  });

  final List<DateTime> days;
  final List<double> totals;
  final DateTime? selectedDay;
  final ValueChanged<DateTime?> onSelectDay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final maxVal = totals.fold<double>(0, (m, v) => v > m ? v : m);
    final scaleMax = maxVal <= 0 ? 100.0 : maxVal;
    final today = dateOnly(DateTime.now());

    return SizedBox(
      height: 170,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(days.length, (i) {
          final day = days[i];
          final value = totals[i];
          final ratio = (value / scaleMax).clamp(0.0, 1.0);
          final isSelected = selectedDay != null && isSameDay(selectedDay!, day);
          final isToday = isSameDay(day, today);
          final hasSpend = value > 0;

          final barColor = isSelected
              ? cs.primary
              : hasSpend
                  ? cs.primary.withValues(alpha: 0.45)
                  : cs.surfaceContainerHighest;

          return Expanded(
            child: InkWell(
              onTap: () => onSelectDay(isSelected ? null : day),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    SizedBox(
                      height: 18,
                      child: hasSpend
                          ? FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                value >= 1000
                                    ? '${(value / 1000).toStringAsFixed(1)}k'
                                    : value.round().toString(),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                  color: isSelected ? cs.primary : cs.onSurfaceVariant,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final h = (constraints.maxHeight * ratio)
                              .clamp(hasSpend ? 10.0 : 6.0, constraints.maxHeight);
                          return Align(
                            alignment: Alignment.bottomCenter,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 280),
                              curve: Curves.easeOutCubic,
                              width: 24,
                              height: h,
                              decoration: BoxDecoration(
                                color: barColor,
                                borderRadius: BorderRadius.circular(8),
                                border: isToday && !isSelected
                                    ? Border.all(color: cs.primary, width: 1.5)
                                    : null,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      weekdayShort(day),
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: (isSelected || isToday) ? FontWeight.w800 : FontWeight.w500,
                        color: isSelected
                            ? cs.primary
                            : isToday
                                ? cs.onSurface
                                : cs.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      '${day.day}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        color: isSelected ? cs.primary : cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
