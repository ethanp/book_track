import 'package:books/data_model.dart';
import 'package:books/ui/common/design.dart';
import 'package:books/ui/pages/stats/summary_stats.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';

class const SummaryStatsCard({
  required final List<LibraryBook> books,
  required final DateTime? periodCutoff,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return _card(SummaryStats.calculate(books, periodCutoff));
  }

  Widget _card(SummaryStats stats) {
    return EPanel(
      title: 'Your reading stats',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _statusRow(stats),
          _totalsRow(stats),
        ],
      ),
    );
  }

  Widget _statusRow(SummaryStats stats) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: ELayout.spaceSm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: ReadingStatus.values.mapL(
          (status) => _statTile(
            stats.statusCounts[status].toString(),
            status.nameAsCapitalizedWords,
          ),
        ),
      ),
    );
  }

  Widget _totalsRow(SummaryStats stats) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: ELayout.spaceSm),
      child: Row(
        children: [
          Expanded(
            child: _statTile(stats.totalPages.asCompactCount, 'pages read'),
          ),
          Expanded(child: _statTile('${stats.totalHours}h', 'listened')),
        ],
      ),
    );
  }

  Widget _statTile(String statValue, String label) {
    return Column(
      children: [
        Text(
          statValue,
          textAlign: TextAlign.center,
          style: EText.body.large.bold.accent,
        ),
        ELayout.vSpace.xs,
        Text(label, textAlign: TextAlign.center, style: AppTextStyles.caption),
      ],
    );
  }
}
