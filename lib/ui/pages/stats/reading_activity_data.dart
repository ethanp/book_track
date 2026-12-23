import 'package:ethan_utils/ethan_utils.dart';

import 'package:books/data_model.dart';

/// Data class for reading activity statistics.
class const ReadingActivityData({
  required final Map<DateTime, int> activityByDay,
}) {
  /// Calculate reading activity based on progress percentage made per day.
  factory fromProgress(List<LibraryBook> books, {DateTime? periodCutoff}) {
    final activityByDay = <DateTime, int>{};
    final cutoffDate = periodCutoff.map((d) => d.startOfDay);

    for (final book in books) {
      // Use percentage mode to get % deltas directly
      final diffs = book.progressDiffs;
      for (final diff in diffs) {
        final date = diff.key.startOfDay;

        // Filter by period cutoff
        if (cutoffDate != null && date.isBefore(cutoffDate)) continue;

        final percentDelta = diff.value;
        if (percentDelta > 0) {
          activityByDay[date] =
              (activityByDay[date] ?? 0) + percentDelta.round();
        }
      }
    }

    return ReadingActivityData(activityByDay: activityByDay);
  }
}
