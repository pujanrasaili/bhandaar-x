import 'package:flutter/material.dart';

import '../models/day_total.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';

/// Bar chart of sales for the last 7 days, drawn with plain widgets (no chart package).
class WeeklySalesChart extends StatelessWidget {
  const WeeklySalesChart({super.key, required this.days});

  /// Oldest first; the last item is today.
  final List<DayTotal> days;

  static const double _barAreaHeight = 120;

  @override
  Widget build(BuildContext context) {
    final maxPaisa = days.fold<int>(0, (m, d) => d.paisa > m ? d.paisa : m);
    final totalPaisa = days.fold<int>(0, (sum, d) => sum + d.paisa);
    final text = Theme.of(context).textTheme;
    // One sentence for screen readers instead of seven loose numbers
    final spoken = days
        .map((d) => '${weekdayShort(d.date)} ${formatRs(d.total)}')
        .join(', ');

    return Semantics(
      label: 'Sales for the last 7 days. $spoken',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Last 7 days', style: text.titleMedium),
              const SizedBox(height: 2),
              Text(
                totalPaisa == 0
                    ? 'No sales in the last 7 days'
                    : 'Total ${formatRs(totalPaisa / 100)}',
                style: text.bodySmall,
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < days.length; i++)
                    Expanded(
                      child: _Bar(
                        day: days[i],
                        maxPaisa: maxPaisa,
                        isToday: i == days.length - 1,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.day,
    required this.maxPaisa,
    required this.isToday,
  });
  final DayTotal day;
  final int maxPaisa;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final ratio = maxPaisa == 0 ? 0.0 : day.paisa / maxPaisa;
    // A day with no sales gets a thin stub so the day is still visible
    final barHeight = day.paisa == 0
        ? 3.0
        : 8 + ratio * (WeeklySalesChart._barAreaHeight - 8);
    final color = isToday
        ? AppColors.teal
        : Theme.of(context).colorScheme.primary.withValues(alpha: 0.75);
    // Today is marked with a word as well as a colour
    final label = isToday ? 'Today' : weekdayShort(day.date);
    final sales = day.saleCount == 1 ? '1 sale' : '${day.saleCount} sales';

    return Tooltip(
      triggerMode: TooltipTriggerMode.tap, // tap a bar to see the exact amount
      message:
          '${weekdayShort(day.date)} ${formatDay(day.date)}\n${formatRs(day.total)} · $sales',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            day.paisa == 0 ? '–' : formatShort(day.total),
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: WeeklySalesChart._barAreaHeight,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: 22,
                height: barHeight,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(6),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
