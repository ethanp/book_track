import 'package:books/ui/pages/stats/day_of_week_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<double> chartHeight(
    WidgetTester tester,
    Map<int, double> activityByDay, {
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: 260,
                child: DayOfWeekChart(activityByDay: activityByDay),
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    return tester.getSize(find.byType(DayOfWeekChart)).height;
  }

  testWidgets('day labels fit a narrow card at any text size', (tester) async {
    for (final double textScale in [1, 1.3, 2]) {
      await chartHeight(tester, {
        for (int weekday = 1; weekday <= 7; weekday++) weekday: 2109,
      }, textScale: textScale);
    }
  });

  testWidgets('bars share a baseline when labels differ in length', (
    tester,
  ) async {
    await chartHeight(tester, {1: 5, 2: 2109});

    double labelTop(String day) => tester.getTopLeft(find.text(day)).dy;

    for (final String day in DayOfWeekChart.dayNames) {
      expect(labelTop(day), labelTop('Mon'));
    }
  });

  testWidgets('chart renders with no activity', (tester) async {
    await chartHeight(tester, {});
  });
}
