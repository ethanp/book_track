import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';

/// Marks today and the projected finish date on a book's chart and, for a book
/// gone quiet, captions the stretch without reading and the finish date it was
/// heading for.
///
/// The finish date sits above the plot, over the end of the projection. A
/// chart with a [finish] needs [finishCaptionRoom] as its top padding.
class const ForecastAnnotation({
  required final DateTime today,
  required final double latestPercent,
  final DateTime? finish,
  final DateTime? quietSince,
  final String? quietCaption,
  final DateTime? forecastBeforeQuiet,
}) implements EChartAnnotation {
  static const finishCaptionRoom = 26.0;
  static const _captionGap = 5.0;

  @override
  void paint(Canvas canvas, EChartPlot plot) {
    _paintToday(canvas, plot);
    _paintFinishAbovePlot(canvas, plot);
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
    _paintBesideToday(canvas, plot, [
      _caption('today', EColors.textSecondary),
      if (_quietCaption case final TextPainter caption
          when caption.width > _quietWidth(plot))
        caption,
    ]);
  }

  /// Stacks [captions] to the right of today's line, or to its left when the
  /// plot ends too soon.
  void _paintBesideToday(
    Canvas canvas,
    EChartPlot plot,
    List<TextPainter> captions,
  ) {
    final double todayX = plot.xForDate(today);
    final double width = captions.map((caption) => caption.width).max;
    final double height = captions.map((caption) => caption.height).sum;
    final double left = todayX + _captionGap + width > plot.right
        ? todayX - _captionGap - width
        : todayX + _captionGap;
    var top = _hasRoomBelowProgress(plot, captions.first)
        ? plot.bottom - height - _captionGap
        : plot.top + captions.first.height + _captionGap * 2;
    for (final TextPainter caption in captions) {
      caption.paint(canvas, Offset(left, top));
      top += caption.height;
    }
  }

  void _paintFinishAbovePlot(Canvas canvas, EChartPlot plot) {
    final DateTime? finishDate = finish;
    if (finishDate == null) return;
    final TextPainter caption = _captionIn(
      EText.label.medium.withColor(EColors.success),
      'Finish ${finishDate.monthDayCaption}',
    );
    caption.paint(
      canvas,
      Offset(
        plot.xForDate(finishDate) - caption.width,
        plot.top - caption.height - _captionGap / 2,
      ),
    );
  }

  void _paintForecastBeforeQuiet(Canvas canvas, EChartPlot plot) {
    final DateTime? forecast = forecastBeforeQuiet;
    if (forecast == null) return;
    _paintCaption(
      canvas,
      plot,
      _caption('was ${forecast.monthDayCaption}', EColors.textTertiary),
      Offset(plot.xForDate(forecast) + _captionGap, plot.top + _captionGap),
    );
  }

  /// Along the quiet stretch, when it is wide enough to hold the caption.
  /// Otherwise the caption stands beside today's.
  void _paintQuiet(Canvas canvas, EChartPlot plot) {
    final DateTime? since = quietSince;
    final TextPainter? caption = _quietCaption;
    if (since == null || caption == null) return;
    final double quietWidth = _quietWidth(plot);
    if (caption.width > quietWidth) return;
    final double lineY = plot.yForValue(latestPercent);
    caption.paint(
      canvas,
      Offset(
        plot.xForDate(since) + (quietWidth - caption.width) / 2,
        _hasRoomBelowProgress(plot, caption)
            ? lineY + _captionGap
            : lineY - caption.height - _captionGap,
      ),
    );
  }

  double _quietWidth(EChartPlot plot) =>
      plot.xForDate(today) - plot.xForDate(quietSince ?? today);

  TextPainter? get _quietCaption => switch (quietCaption) {
    null => null,
    final String text => _caption(text, EColors.warning),
  };

  /// Room for the quiet caption and, beneath it, today's.
  bool _hasRoomBelowProgress(EChartPlot plot, TextPainter caption) =>
      plot.yForValue(latestPercent) + (caption.height + _captionGap) * 2 <
      plot.bottom;

  TextPainter _caption(String text, Color color) =>
      _captionIn(EText.label.small.withColor(color), text);

  TextPainter _captionIn(TextStyle style, String text) => TextPainter(
    text: TextSpan(text: text, style: style.inChartFont),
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
