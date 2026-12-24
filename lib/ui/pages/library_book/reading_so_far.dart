import 'package:books/data_model.dart';
import 'package:books/ui/library_book_presentation.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';

/// How far along the book is, since when, and how fast. The chart below it
/// says when that finishes.
class const ReadingSoFar(final LibraryBook book) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        ELayout.spaceLg,
        ELayout.spaceMd,
        ELayout.spaceLg,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EProgressMeter(
            value: book.progressPercentage / 100,
            leadingLabel: '${book.progressPercentage}%',
            trailingLabel: book.currentBookProgressString,
            tone: EStatusTone.success,
          ),
          ELayout.vSpace.xs,
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: ELayout.spaceMd,
            children: [
              if (_since.isNotEmpty) Text(_since, style: EText.caption),
              Text(_paceOrOutcome, style: EText.label.medium.secondary),
            ],
          ),
        ],
      ),
    );
  }

  String get _since {
    final DateTime? startedOn = book.startedOn;
    if (startedOn == null) return '';
    final String started = 'Started ${startedOn.monthDayCaption}';
    // The chart already says how long a quiet book has been quiet.
    if (!book.isReading || book.hasGoneQuiet) return started;
    return '$started, read ${book.lastReadCaption}';
  }

  String get _paceOrOutcome {
    final DateTime? endedAt = book.readingEndedAt;
    if (endedAt != null) {
      return '${book.isFinished ? 'Finished' : 'Abandoned'} '
          '${endedAt.monthDayCaption}';
    }
    final AverageReadingPace? pace = book.averageReadingPace;
    if (pace == null) return 'No pace yet';
    return '${pace.paceLabel}, ${pace.percentPerWeekLabel}';
  }
}
