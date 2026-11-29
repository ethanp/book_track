import 'package:book_track/data_model.dart';
import 'package:book_track/ui/pages/stats/calendar_heatmap.dart';
import 'package:book_track/ui/pages/stats/library_progress_calendar.dart';
import 'package:book_track/ui/pages/stats/reading_activity_data.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';

class const ActivityCalendarCard({
  required final List<LibraryBook> books,
  required final DateTime? periodCutoff,
}) extends StatefulWidget {
  @override
  State<ActivityCalendarCard> createState() => _ActivityCalendarCardState();
}

class _ActivityCalendarCardState() extends State<ActivityCalendarCard> {
  bool _showCharts = false;

  @override
  Widget build(BuildContext context) {
    return _card(
      ReadingActivityData.fromProgress(
        widget.books,
        periodCutoff: widget.periodCutoff,
      ),
    );
  }

  Widget _card(ReadingActivityData data) {
    return ECard(
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _titleRow(),
          if (_showCharts)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: ELayout.spaceMd),
              child: ECalendarCharts(
                dailyMeasures: LibraryProgressCalendar.allTimeDailyMeasures(
                  activityByDay: data.activityByDay,
                  today: DateTime.now().startOfDay,
                  periodCutoff: widget.periodCutoff,
                ),
                measureTitle: 'library-progress points',
                formatMeasure: (quantity) => '${quantity.round()}pp',
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: ELayout.spaceMd),
              child: CalendarHeatmap(
                activityByDay: data.activityByDay,
                books: widget.books,
                periodCutoff: widget.periodCutoff,
              ),
            ),
          ELayout.vSpace.md,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: ELayout.spaceMd),
            child: EHeatmapLegend(
              scale: LibraryProgressCalendar.scaleFor(
                data.activityByDay.values,
              ),
            ),
          ),
          ELayout.vSpace.lg,
        ],
      ),
    );
  }

  Widget _titleRow() {
    return Padding(
      padding: const EdgeInsets.only(
        top: ELayout.spaceLg,
        bottom: ELayout.spaceMd,
        left: ELayout.spaceLg,
        right: ELayout.spaceMd,
      ),
      child: Row(
        children: [
          Expanded(child: Text('Reading activity', style: EText.sectionTitle)),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Grid')),
              ButtonSegment(value: true, label: Text('Charts')),
            ],
            selected: {_showCharts},
            onSelectionChanged: (selected) {
              setState(() => _showCharts = selected.single);
            },
          ),
        ],
      ),
    );
  }
}
