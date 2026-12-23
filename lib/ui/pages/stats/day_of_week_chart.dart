import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';

class const DayOfWeekChart({required final Map<int, double> activityByDay})
    extends StatelessWidget {
  static const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const double barWidth = 30.0;
  static const double maxBarHeight = 120.0;

  @override
  Widget build(BuildContext context) {
    final maxValue = activityByDay.values.isEmpty
        ? 1.0
        : activityByDay.values.max;

    return Row(
      // Top-aligned: the bar areas are equally tall, so the baselines line up
      // even when one column's labels are scaled smaller than its neighbor's.
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(7, (index) {
        final weekday = index + 1;
        final dayValue = activityByDay[weekday] ?? 0;
        return Expanded(child: _dayBar(dayNames[index], dayValue, maxValue));
      }),
    );
  }

  Widget _dayBar(String day, double dayValue, double maxValue) {
    final fraction = maxValue > 0 ? dayValue / maxValue : 0.0;
    final barHeight = maxBarHeight * fraction;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Every column reserves the full bar area, so the chart keeps one
        // height for any data and the labels take whatever their text needs.
        Container(
          height: maxBarHeight,
          alignment: Alignment.bottomCenter,
          child: Container(
            width: barWidth,
            height: barHeight > 0 ? barHeight : 0,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  EColors.success.withValues(alpha: 0.4),
                  EColors.success.withValues(alpha: 0.8),
                ],
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(4),
                bottom: Radius.circular(4),
              ),
            ),
          ),
        ),
        ELayout.vSpace.xs,
        _fittedToColumn(Text(day, style: EText.body.tiny.tertiary.inChartFont)),
        const SizedBox(height: 2),
        _fittedToColumn(
          Text(
            '${dayValue.round()}%',
            style: EText.body.tiny.tertiary.semibold.inChartFont,
          ),
        ),
      ],
    );
  }

  Widget _fittedToColumn(Widget label) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: FittedBox(fit: BoxFit.scaleDown, child: label),
    );
  }
}
