import 'package:books/data_model.dart';
import 'package:books/ui/pages/stats/calendar_heatmap.dart';
import 'package:books/ui/pages/stats/library_progress_calendar.dart';
import 'package:books/ui/pages/stats/reading_activity_data.dart';
import 'package:clock/clock.dart';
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
    return EPanel(
      title: 'Reading activity',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _viewSwitch(),
          ELayout.vSpace.sm,
          if (_showCharts)
            ECalendarCharts(
              dailyMeasures: LibraryProgressCalendar.allTimeDailyMeasures(
                activityByDay: data.activityByDay,
                today: clock.now().startOfDay,
                periodCutoff: widget.periodCutoff,
              ),
              measureTitle: 'library-progress points',
              formatMeasure: (quantity) => '${quantity.round()}pp',
            )
          else
            CalendarHeatmap(
              activityByDay: data.activityByDay,
              books: widget.books,
              periodCutoff: widget.periodCutoff,
            ),
          ELayout.vSpace.md,
          EHeatmapLegend(
            scale: LibraryProgressCalendar.scaleFor(data.activityByDay.values),
          ),
        ],
      ),
    );
  }

  Widget _viewSwitch() {
    return Align(
      alignment: Alignment.centerRight,
      child: SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Grid')),
              ButtonSegment(value: true, label: Text('Charts')),
            ],
            selected: {_showCharts},
            onSelectionChanged: (selected) {
              setState(() => _showCharts = selected.single);
            },
          ),
    );
  }
}
