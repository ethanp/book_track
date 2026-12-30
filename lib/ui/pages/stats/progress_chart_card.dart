import 'package:books/data_model.dart';
import 'package:books/ui/pages/stats/progress_by_period_chart.dart';
import 'package:books/ui/pages/stats/rolling_average_chart.dart';
import 'package:books/ui/pages/stats/stats_providers.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';

class const ProgressChartCard({
  required final List<LibraryBook> books,
  required final StatsPeriod period,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return EPanel(
      title: 'Reading progress',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _chartAndCaptionPanel(
            'Rolling average',
            RollingAverageChart(books: books, periodCutoff: period.cutoffDate),
          ),
          _chartAndCaptionPanel(
            period.chartAggregation.name.capitalize,
            ProgressByPeriodChart(books: books, period: period),
          ),
        ],
      ),
    );
  }

  Widget _chartAndCaptionPanel(String label, Widget chart) {
    return Container(
      margin: const EdgeInsets.only(bottom: ELayout.spaceSm),
      padding: const EdgeInsets.only(top: ELayout.spaceSm),
      decoration: BoxDecoration(
        color: EColors.surfaceInset,
        borderRadius: ELayout.borderRadiusMd,
        border: Border.all(color: EColors.border),
      ),
      child: Column(
        children: [
          Text(label, style: EText.cardTitle),
          ELayout.vSpace.xs,
          SizedBox(
            height: 180,
            child: Padding(
              padding: const EdgeInsets.only(left: 18, right: 35, bottom: 14),
              child: chart,
            ),
          ),
        ],
      ),
    );
  }
}
