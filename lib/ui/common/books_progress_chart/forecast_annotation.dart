import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';

/// Marks today on a book's chart and, for a book gone quiet, captions the
/// stretch without reading (when it is wide enough to hold the caption) and
/// the finish date it was heading for.
class const ForecastAnnotation({
  required final DateTime today,
  required final double latestPercent,
  final DateTime? quietSince,
  final String? quietCaption,
  final DateTime? forecastBeforeQuiet,
}) implements EChartAnnotation {
  static const _captionGap = 5.0;

  @override
  void paint(Canvas canvas, EChartPlot plot) {
    _paintToday(canvas, plot);
    _paintForecastBeforeQuiet(canvas, plot);
    _paintQuiet(canvas, plot);
  }

  void _paintToday(Canvas canvas, EChartPlot plot) {
    const dashLength = 3.0;
    final double todayX = plot.xForDate(today);
    final paint = Paint()
      ..color = EColors.textMuted
      ..strokeWidth = 1;
    for (var y = plot.top; y < plot.bottom; y += dashLength * 2) {
      canvas.drawLine(
        Offset(todayX, y),
        Offset(todayX, (y + dashLength).clamp(plot.top, plot.bottom)),
        paint,
      );
    }
    final TextPainter caption = _caption('today', EColors.textSecondary);
    _paintCaption(
      canvas,
      plot,
      caption,
      Offset(
        todayX + _captionGap,
        _hasRoomBelowProgress(plot, caption)
            ? plot.bottom - caption.height - _captionGap
            : plot.top + caption.height + _captionGap * 2,
      ),
    );
  }

  void _paintForecastBeforeQuiet(Canvas canvas, EChartPlot plot) {
    final DateTime? forecast = forecastBeforeQuiet;
    if (forecast == null) return;
    _paintCaption(
      canvas,
      plot,
      _caption(forecast.monthDayCaption, EColors.textTertiary),
      Offset(plot.xForDate(forecast) + _captionGap, plot.top + _captionGap),
    );
  }

  void _paintQuiet(Canvas canvas, EChartPlot plot) {
    final DateTime? since = quietSince;
    final String? text = quietCaption;
    if (since == null || text == null) return;
    final TextPainter caption = _caption(text, EColors.warning);
    final double sinceX = plot.xForDate(since);
    final double quietWidth = plot.xForDate(today) - sinceX;
    if (caption.width > quietWidth) return;
    final double lineY = plot.yForValue(latestPercent);
    _paintCaption(
      canvas,
      plot,
      caption,
      Offset(
        sinceX + (quietWidth - caption.width) / 2,
        _hasRoomBelowProgress(plot, caption)
            ? lineY + _captionGap
            : lineY - caption.height - _captionGap,
      ),
    );
  }

  /// Room for the quiet caption and, beneath it, today's.
  bool _hasRoomBelowProgress(EChartPlot plot, TextPainter caption) =>
      plot.yForValue(latestPercent) + (caption.height + _captionGap) * 2 <
      plot.bottom;

  TextPainter _caption(String text, Color color) => TextPainter(
    text: TextSpan(
      text: text,
      style: EText.label.small.semibold.withColor(color),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  /// Slides a caption left when it would run past the plot's right edge.
  void _paintCaption(
    Canvas canvas,
    EChartPlot plot,
    TextPainter caption,
    Offset offset,
  ) {
    final double rightmost = plot.right - caption.width;
    caption.paint(
      canvas,
      Offset(offset.dx > rightmost ? rightmost : offset.dx, offset.dy),
    );
  }
}
