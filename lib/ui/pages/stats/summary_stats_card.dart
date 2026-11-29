import 'package:book_track/data_model.dart';
import 'package:book_track/ui/common/design.dart';
import 'package:book_track/ui/pages/stats/summary_stats.dart';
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
    return ECard(
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _title(),
          _statusRow(stats),
          _totalsAndStreakRow(stats),
          ELayout.vSpace.lg,
        ],
      ),
    );
  }

  Widget _title() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(
          top: ELayout.spaceLg,
          bottom: ELayout.spaceLg,
          left: ELayout.spaceLg,
        ),
        child: Text('Your reading stats', style: EText.sectionTitle),
      ),
    );
  }

  Widget _statusRow(SummaryStats stats) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ELayout.spaceLg,
        vertical: ELayout.spaceSm,
      ),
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

  Widget _totalsAndStreakRow(SummaryStats stats) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ELayout.spaceLg,
        vertical: ELayout.spaceSm,
      ),
      child: Row(
        children: [
          Expanded(
            child: _statTile(stats.totalPages.asCompactCount, 'pages read'),
          ),
          Expanded(child: _statTile('${stats.totalHours}h', 'listened')),
          Expanded(
            child: _streakTile('Current Streak', stats.currentStreak, null),
          ),
          Expanded(
            child: _streakTile(
              'Longest Streak',
              stats.longestStreak,
              stats.longestStreakDateRange,
            ),
          ),
        ],
      ),
    );
  }

  Widget _streakTile(String label, int days, String? dateRange) {
    return Column(
      children: [
        Text(
          '$days days',
          textAlign: TextAlign.center,
          style: EText.body.large.bold,
        ),
        Text(label, textAlign: TextAlign.center, style: AppTextStyles.caption),
        if (dateRange != null && dateRange.isNotEmpty)
          Text(
            dateRange,
            textAlign: TextAlign.center,
            style: EText.body.tiny.tertiary,
          ),
      ],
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
