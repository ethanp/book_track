import 'package:clock/clock.dart';

import 'dart:math';

import 'package:ethan_utils/ethan_utils.dart';

import 'dart:typed_data';

import 'package:books/data_model/library_book_format.dart';

class LibraryBook(
  final String id,
  final Book book,
  List<ProgressEvent> progressHistory,

  /// All formats (editions) of this book the user owns.
  /// Sorted alphabetically by format name.
  final List<LibraryBookFormat> formats,
  final bool archived,
  final DateTime? abandonedAt,
) {
  final List<ProgressEvent> progressHistory = List.unmodifiable(
    progressHistory,
  );

  /// Get format by ID.
  LibraryBookFormat? formatById(String formatId) =>
      formats.where((format) => format.id == formatId).firstOrNull;

  /// Primary format (first alphabetically, or first added).
  LibraryBookFormat? get primaryFormat => formats.firstOrNull;

  /// Check if this is primarily an audiobook (based on primary format).
  bool get isAudiobook => primaryFormat?.isAudiobook ?? false;

  /// Get the format used by a specific progress event.
  LibraryBookFormat? formatForEvent(ProgressEvent event) =>
      formatById(event.formatId);

  /// Get the last-used format (from most recent progress event).
  LibraryBookFormat? get lastUsedFormat {
    if (progressHistory.isEmpty) return primaryFormat;
    return formatById(progressHistory.last.formatId) ?? primaryFormat;
  }

  /// Time of the first recorded progress event. Not an explicit "started" date.
  DateTime? get firstLoggedProgressAt => progressHistory.firstOrNull?.end;

  DateTime? get lastLoggedProgressAt => progressHistory.lastOrNull?.end;

  /// Sort key when a book has no logs yet.
  DateTime get firstLoggedProgressAtOrEpoch =>
      firstLoggedProgressAt ?? DateTime.fromMillisecondsSinceEpoch(0);

  /// Calculate book progress percentage from an event.
  double? progressPercentAt(ProgressEvent event) {
    final format = formatById(event.formatId);
    if (format == null) return null;
    if (event.format == ProgressEventFormat.percent) {
      return event.progress.toDouble();
    }
    return format.progressToPercent(event.progress);
  }

  int intPercentProgressAt(ProgressEvent p) =>
      (progressPercentAt(p) ?? 0).floor();

  ProgressSincePrevious? progressSincePrevious(ProgressEvent event) {
    final LibraryBookFormat? format = formatById(event.formatId);
    if (format == null) return null;

    final ProgressEvent? previous = _previousProgressEvent(event);
    final double currentPercent = progressPercentAt(event) ?? 0;
    final double previousPercent;
    final int previousDisplayedPercent;
    if (previous == null) {
      previousPercent = 0;
      previousDisplayedPercent = 0;
    } else {
      previousPercent = progressPercentAt(previous) ?? 0;
      previousDisplayedPercent = intPercentProgressAt(previous);
    }
    final int percentGained = max(
      0,
      intPercentProgressAt(event) - previousDisplayedPercent,
    );

    int unitsGained = 0;
    if (format.hasLength) {
      unitsGained = max(
        0,
        format.percentToProgress(currentPercent) -
            format.percentToProgress(previousPercent),
      );
    }

    return ProgressSincePrevious(
      percent: percentGained,
      units: unitsGained,
      isAudiobook: format.isAudiobook,
      hasLength: format.hasLength,
    );
  }

  ProgressEvent? _previousProgressEvent(ProgressEvent event) {
    final int index = progressHistory.indexWhere(
      (historyEvent) => historyEvent.id == event.id,
    );
    if (index <= 0) return null;
    return progressHistory[index - 1];
  }

  List<ProgressEventDay> get progressEventDays {
    if (progressHistory.isEmpty) return const [];
    final List<ProgressEventDay> days = [];
    DateTime? day;
    List<ProgressEvent> dayEvents = [];
    for (final ProgressEvent event in progressHistory) {
      final DateTime eventDay = event.end.startOfDay;
      if (day != null && !eventDay.sameDayAs(day)) {
        days.add(_progressEventDay(day, dayEvents));
        dayEvents = [];
      }
      day = eventDay;
      dayEvents.add(event);
    }
    days.add(_progressEventDay(day!, dayEvents));
    return days;
  }

  ProgressEventDay _progressEventDay(DateTime day, List<ProgressEvent> events) {
    return ProgressEventDay(
      day: day,
      events: List.unmodifiable(events),
      progressGained: _sumProgressSincePrevious(events),
    );
  }

  ProgressSincePrevious? _sumProgressSincePrevious(List<ProgressEvent> events) {
    int percent = 0;
    int units = 0;
    bool? isAudiobook;
    bool hasLength = false;
    bool mixedUnits = false;
    bool anyGain = false;
    for (final ProgressEvent event in events) {
      final ProgressSincePrevious? gain = progressSincePrevious(event);
      if (gain == null) continue;
      anyGain = true;
      percent += gain.percent;
      if (!gain.hasLength) continue;
      if (isAudiobook == null) {
        isAudiobook = gain.isAudiobook;
        units = gain.units;
        hasLength = true;
      } else if (isAudiobook == gain.isAudiobook) {
        units += gain.units;
      } else {
        mixedUnits = true;
      }
    }
    if (!anyGain) return null;
    if (mixedUnits) {
      return ProgressSincePrevious(
        percent: percent,
        units: 0,
        isAudiobook: false,
        hasLength: false,
      );
    }
    return ProgressSincePrevious(
      percent: percent,
      units: units,
      isAudiobook: isAudiobook ?? false,
      hasLength: hasLength,
    );
  }

  /// Overall book progress (max % across all events with known lengths).
  double? get overallProgressPercent {
    double? maxPercent;
    for (final event in progressHistory) {
      final percent = progressPercentAt(event);
      if (percent != null) {
        maxPercent = maxPercent == null ? percent : max(maxPercent, percent);
      }
    }
    return maxPercent;
  }

  int get progressPercentage => (overallProgressPercent ?? 0).floor();

  /// Get last event's percentage (for "continue from" calculation).
  double? get lastProgressPercent {
    if (progressHistory.isEmpty) return null;
    final lastEvent = progressHistory.last;
    return progressPercentAt(lastEvent);
  }

  /// Suggest starting position in a different format.
  int? suggestPositionIn(LibraryBookFormat targetFormat) {
    final percent = lastProgressPercent;
    if (percent == null) return null;
    return targetFormat.percentToProgress(percent);
  }

  /// Derives reading status from progress and abandonedAt field.
  ReadingStatus get readingStatus {
    if (abandonedAt != null) return ReadingStatus.abandoned;
    final percent = overallProgressPercent;
    if (percent != null && percent >= 100) return ReadingStatus.finished;
    return ReadingStatus.reading;
  }

  bool get hasProgress => progressHistory.isNotEmpty;

  bool get isFinished => readingStatus == ReadingStatus.finished;

  bool get isAbandoned => readingStatus == ReadingStatus.abandoned;

  bool get isReading => readingStatus == ReadingStatus.reading;

  /// When the book left [ReadingStatus.reading], if it has.
  DateTime? get readingEndedAt {
    if (isAbandoned) return abandonedAt;
    if (isFinished) return lastLoggedProgressAt;
    return null;
  }

  /// Get progress events for a specific format.
  List<ProgressEvent> progressForFormat(LibraryBookFormat format) =>
      progressHistory.whereL((event) => event.formatId == format.id);

  /// Format the current book progress as a string.
  String? get currentBookProgressString {
    if (progressHistory.isEmpty || primaryFormat == null) return null;
    final lastEvent = progressHistory.last;
    final format = formatById(lastEvent.formatId);
    if (format == null) return null;

    final progressStr = bookProgressString(lastEvent);
    final totalStr = format.hasLength ? format.lengthDisplay : 'unknown';
    return '$progressStr / $totalStr';
  }

  String bookProgressString(ProgressEvent ev) {
    final format = formatById(ev.formatId);
    if (format == null) return '${ev.progress}';

    if (ev.format == ProgressEventFormat.percent && format.hasLength) {
      final actualProgress = (ev.progress / 100.0 * format.length!).toInt();
      return format.isAudiobook
          ? actualProgress.minsToHhMm
          : actualProgress.toString();
    }

    return format.isAudiobook ? ev.progress.minsToHhMm : ev.progress.toString();
  }

  String get bookLengthStringWSuffix {
    final format = primaryFormat;
    if (format == null || !format.hasLength) return 'unknown';
    final suffix = format.isAudiobook ? 'h:m' : 'pgs';
    return '${format.lengthDisplay} $suffix';
  }

  int? parseLengthText(String text) {
    if (primaryFormat?.isAudiobook == true) {
      final int? hoursMins = _tryParseAudiobookLength(text);
      if (hoursMins != null) return hoursMins;
    }
    return int.tryParse(text);
  }

  static int? _tryParseAudiobookLength(String text) {
    final List<String> split = text.split(':');
    if (split.length < 2) return null;
    final int? hrs = int.tryParse(split[0]);
    final int? mins = int.tryParse(split[1]);
    if (hrs == null || mins == null) return null;
    return hrs * 60 + mins;
  }

  /// Progress percentage delta at each event, sorted by date. Cached.
  late final List<MapEntry<DateTime, double>> progressDiffs = formats.isEmpty
      ? []
      : progressHistory.zipWithDiff(1, (prev, curr) {
          final prevPercent = progressPercentAt(prev) ?? 0;
          final currPercent = progressPercentAt(curr) ?? 0;
          return MapEntry(curr.end, currPercent - prevPercent);
        }).toList();

  double pagesAt(ProgressEvent event) {
    final format = formatById(event.formatId);
    if (format == null || !format.hasLength) return 0;
    if (event.format == ProgressEventFormat.pageNum) {
      return event.progress.toDouble();
    }
    if (event.format == ProgressEventFormat.percent) {
      return event.progress / 100.0 * format.length!;
    }
    // Minutes to pages doesn't make sense, return 0
    return 0;
  }

  double minutesAt(ProgressEvent event) {
    final format = formatById(event.formatId);
    if (format == null || !format.hasLength) return 0;
    if (event.format == ProgressEventFormat.minutes) {
      return event.progress.toDouble();
    }
    if (event.format == ProgressEventFormat.percent) {
      return event.progress / 100.0 * format.length!;
    }
    // Pages to minutes doesn't make sense, return 0
    return 0;
  }

  /// Average reading pace from the first progress event's time to the pace end.
  ///
  /// Uses progress *gained* since the first marker (so a partway start isn't
  /// counted as pages already read). Finished/abandoned books end at the final
  /// marker's time; in-progress books end now, as if the latest progress were
  /// logged now. The ETA continues from now at that pace.
  AverageReadingPace? get averageReadingPace {
    if (progressHistory.isEmpty) return null;
    return _paceAsOf(isReading ? clock.now() : progressHistory.last.end);
  }

  /// The finish date forecast at the moment of the latest log, before any days
  /// without reading pushed it back.
  ///
  /// Null when every log is within one day: a single sitting is too short to
  /// say when the book would have finished.
  DateTime? get finishForecastWhenLastRead {
    if (progressHistory.isEmpty) return null;
    final DateTime lastReadAt = progressHistory.last.end;
    if (lastReadAt.difference(progressHistory.first.end) <
        const Duration(days: 1)) {
      return null;
    }
    return _paceAsOf(lastReadAt)?.eta;
  }

  /// A book in progress has gone quiet after this many days without a log.
  static const quietAfterDays = 14;

  int? get daysSinceLastRead {
    final DateTime? lastReadAt = lastLoggedProgressAt;
    final DateTime now = clock.now();
    if (lastReadAt == null) return null;
    if (lastReadAt.isAfter(now)) return 0;
    return now.calendarDayDiff(lastReadAt);
  }

  bool get hasGoneQuiet =>
      isReading && (daysSinceLastRead ?? 0) >= quietAfterDays;

  AverageReadingPace? _paceAsOf(DateTime paceEnd) {
    if (progressHistory.length < 2) return null;

    final ProgressEvent firstEvent = progressHistory.first;
    final ProgressEvent lastEvent = progressHistory.last;
    final LibraryBookFormat? format = formatById(lastEvent.formatId);
    if (format == null || !format.hasLength) return null;

    final double? startPercent = progressPercentAt(firstEvent);
    final double? endPercent = progressPercentAt(lastEvent);
    if (startPercent == null || endPercent == null) return null;

    final double percentGained = endPercent - startPercent;
    if (percentGained <= 0) return null;

    final double amount = format.percentToProgress(percentGained).toDouble();
    if (amount <= 0) return null;

    final Duration elapsed = paceEnd.difference(firstEvent.end);
    if (elapsed <= Duration.zero) return null;
    final double unitsPerDay =
        amount * Duration.microsecondsPerDay / elapsed.inMicroseconds;

    DateTime? eta;
    if (isReading) {
      final double remainingPercent = (100 - endPercent).clamp(0.0, 100.0);
      if (remainingPercent > 0) {
        final double remainingUnits = format
            .percentToProgress(remainingPercent)
            .toDouble();
        final double daysRemaining = remainingUnits / unitsPerDay;
        eta = paceEnd.add(
          Duration(
            microseconds: (daysRemaining * Duration.microsecondsPerDay).round(),
          ),
        );
      }
    }

    return AverageReadingPace(
      unitsPerDay: unitsPerDay,
      percentPerDay:
          percentGained / (elapsed.inMicroseconds / Duration.microsecondsPerDay),
      isAudiobook: format.isAudiobook,
      eta: eta,
    );
  }
}

class const ProgressEventDay({
  required final DateTime day,
  required final List<ProgressEvent> events,
  final ProgressSincePrevious? progressGained,
});

class const ProgressSincePrevious({
  required final int percent,
  required final int units,
  required final bool isAudiobook,
  required final bool hasLength,
}) {
  bool get isZero => percent <= 0 && units <= 0;

  String get plusUnitsCaption {
    if (!hasLength) return '';
    return '+${isAudiobook ? units.minsToHhMm : '$units pgs'}';
  }

  String get plusPercentCaption => '+$percent%';

  String get plusCaption {
    if (plusUnitsCaption.isEmpty) return plusPercentCaption;
    return '$plusUnitsCaption $plusPercentCaption';
  }
}

class const AverageReadingPace({
  required final double unitsPerDay,
  required final double percentPerDay,
  required final bool isAudiobook,
  final DateTime? eta,
}) {
  String get unitLabel => isAudiobook ? 'min' : 'pages';

  String get paceLabel => '${_wholeFromTen(unitsPerDay)} $unitLabel/day';

  String get percentPerWeekLabel => '${_wholeFromTen(percentPerDay * 7)}%/wk';

  /// Whole numbers from 10 up, one decimal below.
  static String _wholeFromTen(double amount) =>
      amount >= 10 ? amount.round().toString() : amount.toStringAsFixed(1);

  String? get etaCaption {
    final DateTime? finishDate = eta;
    if (finishDate == null) return null;
    return 'ETA ${finishDate.monthDayCaption}';
  }
}

class const ProgressEvent({
  required final String id,

  /// FK to LibraryBookFormat - identifies which format this progress was logged in.
  required final String formatId,
  required final DateTime end,
  required final int progress,

  /// How the progress value should be interpreted (pages, minutes, or percent).
  required final ProgressEventFormat format,
}) {
  DateTime get dateTime => end;

  int get dateTimeMillis => dateTime.millisecondsSinceEpoch;

  @override
  String toString() =>
      '{progress: $progress, formatId: $formatId, end: $end, format: $format}';

  String get stringWSuffix => switch (format) {
    ProgressEventFormat.pageNum => '$progress pgs',
    ProgressEventFormat.percent => '$progress %',
    ProgressEventFormat.minutes =>
      '${progress.hours}:${progress.minutes} hh:mm',
  };
}

enum ProgressEventFormat() {
  pageNum,
  percent,
  minutes;

  static final map = {for (final v in ProgressEventFormat.values) v.name: v};
}

class const Book(
  final String id,
  final String title,
  final String? author,
  final int? yearFirstPublished,
  final int? openLibCoverId,
  final Uint8List? coverArt,
);

enum BookFormat({final String? _label}) {
  audiobook(),
  eBook(label: 'eBook'),
  paperback(),
  hardcover();

  String get label => _label ?? name.capitalize;
}

enum ReadingStatus() {
  reading,
  abandoned,
  finished,
}
