import 'package:bhandaarx/models/day_total.dart';
import 'package:bhandaarx/widgets/weekly_sales_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('DayTotal keeps money in whole paisa', () {
    final d = DayTotal(
      date: DateTime(2026, 12, 5),
      total: 299.97,
      saleCount: 1,
    );
    expect(d.paisa, 29997);
  });

  testWidgets('shows seven days, marks today and shortens amounts', (
    tester,
  ) async {
    // 29 Nov 2026 is a Sunday, so the last day (5 Dec) is a Saturday
    final days = [
      for (var i = 0; i < 7; i++)
        DayTotal(
          date: DateTime(2026, 11, 29 + i),
          total: i == 6 ? 0 : 1480.0 + i * 100,
          saleCount: 2,
        ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: WeeklySalesChart(days: days)),
      ),
    );

    expect(find.text('Last 7 days'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Sat'), findsNothing); // the last day is labelled "Today"
    expect(find.text('Sun'), findsOneWidget);
    expect(find.text('1.5k'), findsOneWidget);
    expect(find.text('–'), findsOneWidget); // a day with no sales
  });
}
