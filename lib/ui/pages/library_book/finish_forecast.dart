import 'package:books/data_model.dart';
import 'package:books/ui/library_book_presentation.dart';
import 'package:clock/clock.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Where the book is heading: the finish date first, then why it is that date.
class const FinishForecast(final LibraryBook book) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final String? detail = _detail;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        ELayout.spaceLg,
        ELayout.spaceLg,
        ELayout.spaceLg,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(_lead, style: EText.body.small),
          _headline(),
          if (detail != null) ...[
            ELayout.vSpace.xs,
            Text(
              detail,
              style: EText.label.medium.semibold.withColor(
                book.hasGoneQuiet ? EColors.warning : EColors.textTertiary,
              ),
            ),
          ],
          if (book.hasProgress) ...[ELayout.vSpace.md, _progress()],
        ],
      ),
    );
  }

  DateTime? get _headlineDate =>
      book.readingEndedAt ?? book.averageReadingPace?.eta;

  String get _lead {
    if (book.isFinished) return 'You finished';
    if (book.isAbandoned) return 'You abandoned it';
    if (_headlineDate == null) return 'Finish date';
    return 'At this rate you finish';
  }

  Widget _headline() {
    final DateTime? date = _headlineDate;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        date == null ? 'Not enough logged yet' : _fullDate(date),
        style: date == null ? EText.headline.medium : EText.headline.large,
      ),
    );
  }

  String? get _detail {
    if (!book.isReading) {
      final DateTime? startedOn = book.startedOn;
      return startedOn == null ? null : 'Started ${startedOn.monthDayCaption}';
    }
    final AverageReadingPace? pace = book.averageReadingPace;
    if (book.hasGoneQuiet) return _quietDetail;
    if (pace == null) return 'Log progress to see where this is heading';
    return '${pace.paceLabel}, last read ${book.lastReadCaption}';
  }

  String get _quietDetail {
    final DateTime? forecastThen = book.finishForecastWhenLastRead;
    if (forecastThen == null) return 'Last read ${book.lastReadCaption}';
    const noBreakSpace = '\u00A0';
    return 'Was ${_fullDate(forecastThen)} when you last read, '
        '${book.lastReadCaption.replaceAll(' ', noBreakSpace)}';
  }

  Widget _progress() {
    return EProgressMeter(
      value: book.progressPercentage / 100,
      leadingLabel: '${book.progressPercentage}%',
      trailingLabel: book.currentBookProgressString,
      tone: EStatusTone.success,
    );
  }

  static String _fullDate(DateTime date) {
    final bool isThisYear = date.year == clock.now().year;
    return DateFormat(isThisYear ? 'MMMM d' : 'MMMM d, y').format(date);
  }
}
