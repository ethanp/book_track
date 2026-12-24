import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';

/// Marks today and the projected finish date on a book's chart and, for a book
/// gone quiet, captions the stretch without reading and the finish date it was
/// heading for.
///
/// Finish dates sit above the plot, clear of its lines, each over the end of
/// its own projection. A chart with a [finish] needs [finishCaptionRoom] as its
/// top padding.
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
    _paintFinishDatesAbovePlot(canvas, plot);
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
    caption.paint(
      canvas,
      Offset(
        _leftBesideToday(plot, caption),
        _fitsBelowProgress(plot, caption, lines: 2)
            ? plot.bottom - caption.height - _captionGap
            : plot.top + caption.height + _captionGap,
      ),
    );
  }

  /// To the right of today's line, or to its left when the plot ends too soon.
  double _leftBesideToday(EChartPlot plot, TextPainter caption) {
    final double todayX = plot.xForDate(today);
    return todayX + _captionGap + caption.width <= plot.right
        ? todayX + _captionGap
        : todayX - _captionGap - caption.width;
  }

  void _paintFinishDatesAbovePlot(Canvas canvas, EChartPlot plot) {
    final DateTime? finishDate = finish;
    if (finishDate == null) return;
    final TextPainter finishCaption = _captionIn(
      EText.label.medium.withColor(EColors.success),
      'Finish ${finishDate.monthDayCaption}',
    );
    final double finishLeft = plot.xForDate(finishDate) - finishCaption.width;
    final double captionsBottom = plot.top - _captionGap / 2;
    finishCaption.paint(
      canvas,
      Offset(finishLeft, captionsBottom - finishCaption.height),
    );

    final DateTime? earlierForecast = forecastBeforeQuiet;
    if (earlierForecast == null) return;
    final TextPainter earlierCaption = _caption(
      'was ${earlierForecast.monthDayCaption}',
      EColors.textTertiary,
    );
    final double centeredLeft =
        plot.xForDate(earlierForecast) - earlierCaption.width / 2;
    final double rightmostLeft =
        finishLeft - _captionGap * 2 - earlierCaption.width;
    earlierCaption.paint(
      canvas,
      Offset(
        centeredLeft > rightmostLeft ? rightmostLeft : centeredLeft,
        captionsBottom - earlierCaption.height,
      ),
    );
  }

  /// Under the quiet stretch when it is wide enough to hold the caption, else
  /// under where the stretch meets today.
  void _paintQuiet(Canvas canvas, EChartPlot plot) {
    final DateTime? since = quietSince;
    final String? text = quietCaption;
    if (since == null || text == null) return;
    final TextPainter caption = _caption(text, EColors.warning);
    final double sinceX = plot.xForDate(since);
    final double quietWidth = plot.xForDate(today) - sinceX;
    final double lineY = plot.yForValue(latestPercent);

    if (!_fitsBelowProgress(plot, caption, lines: 1)) {
      // Top left, over today's caption: a book barely begun leaves that empty.
      caption.paint(
        canvas,
        Offset(_leftBesideToday(plot, caption), plot.top + _captionGap / 2),
      );
      return;
    }
    if (caption.width <= quietWidth) {
      caption.paint(
        canvas,
        Offset(sinceX + (quietWidth - caption.width) / 2, lineY + _captionGap),
      );
      return;
    }
    final double left = _leftBesideToday(plot, caption);
    if (left > plot.xForDate(today)) {
      // Right of today the projection only rises, so below the line is clear.
      caption.paint(canvas, Offset(left, lineY + _captionGap));
      return;
    }
    // Left of today the caption reaches back under the climb to the latest
    // log. Taking that climb as straight says how far down it is clear.
    final double climbDepthAtLeft =
        (plot.bottom - lineY) * (sinceX - left) / (sinceX - plot.left);
    final double lowestTop = plot.bottom - (caption.height + _captionGap) * 2;
    final double clearTop = lineY + climbDepthAtLeft + _captionGap;
    caption.paint(
      canvas,
      Offset(left, clearTop > lowestTop ? lowestTop : clearTop),
    );
  }

  bool _fitsBelowProgress(
    EChartPlot plot,
    TextPainter caption, {
    required int lines,
  }) =>
      plot.yForValue(latestPercent) + (caption.height + _captionGap) * lines <
      plot.bottom;

  TextPainter _caption(String text, Color color) =>
      _captionIn(EText.label.small.withColor(color), text);

  TextPainter _captionIn(TextStyle style, String text) => TextPainter(
    text: TextSpan(text: text, style: style.inChartFont),
    textDirection: TextDirection.ltr,
  )..layout();
}
