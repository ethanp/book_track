import 'dart:io';

import 'package:books/data_model.dart';
import 'package:books/data_model/library_book_format.dart';
import 'package:books/riverpods.dart';
import 'package:books/sync/library_providers.dart';
import 'package:books/sync/library_repository.dart';
import 'package:books/sync/progress_events_repository.dart';
import 'package:books/ui/common/book_cover.dart';
import 'package:books/ui/library_book_presentation.dart';
import 'package:books/ui/pages/library_book/library_book_page.dart';
import 'package:clock/clock.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_ui/testing.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

// The app's date captions read the real clock's year, not this one, so tests
// expect captions through the same getters instead of spelling out the year.
final _today = DateTime(2026, 10, 31);

void main() {
  setUpAll(ETheme.loadAssetsForWidgetTests);

  group('finish forecast', () {
    test('days without reading push the date back from the last log', () {
      withClock(Clock.fixed(_today), () {
        final book = _audiobook([
          (DateTime(2026, 9, 1), 30),
          (DateTime(2026, 9, 10), 180),
        ]);

        expect(book.finishForecastWhenLastRead?.sameDate(2026, 9, 25), isTrue);
        expect(book.averageReadingPace?.eta?.sameDate(2027, 2, 10), isTrue);
        expect(book.hasGoneQuiet, isTrue);
        expect(book.lastReadCaption, '7 weeks ago');
      });
    });

    test('one sitting is too short for an earlier forecast', () {
      final book = _audiobook([
        (DateTime(2026, 9, 1, 20), 0),
        (DateTime(2026, 9, 1, 21), 60),
      ]);

      expect(book.finishForecastWhenLastRead, isNull);
    });

    test('a book goes quiet at two weeks, and only while reading', () {
      withClock(Clock.fixed(_today), () {
        final started = (DateTime(2026, 10, 1), 30);
        expect(
          _audiobook([started, (DateTime(2026, 10, 18), 60)]).hasGoneQuiet,
          isFalse,
        );
        expect(
          _audiobook([started, (DateTime(2026, 10, 17), 60)]).hasGoneQuiet,
          isTrue,
        );
        expect(
          _audiobook([started, (DateTime(2026, 10, 2), 436)]).hasGoneQuiet,
          isFalse,
        );
      });
    });
  });

  test('pace reads in units per day and percent per week', () {
    withClock(Clock.fixed(_today), () {
      final AverageReadingPace? pace = _audiobook([
        (DateTime(2026, 10, 1), 0),
        (DateTime(2026, 10, 29), 218),
      ]).averageReadingPace;

      expect(pace?.paceLabel, '7.3 min/day');
      // Half of the book in 30 days.
      expect(pace?.percentPerWeekLabel, '12%/wk');
    });
  });

  group("book page at Ethan's phone size", () {
    testWidgets('a book in progress shows its start and pace', (tester) async {
      await _showBookPage(
        tester,
        _audiobook([(DateTime(2026, 10, 1), 0), (DateTime(2026, 10, 29), 218)]),
      );

      expect(
        find.text(
          'Started ${DateTime(2026, 10, 1).monthDayCaption}, read 2 days ago',
        ),
        findsOneWidget,
      );
      expect(find.text('7.3 min/day, 12%/wk'), findsOneWidget);
    });

    testWidgets('progress is logged from the page', (tester) async {
      final library = _RecordingLibrary();
      await _showBookPage(
        tester,
        _audiobook([(DateTime(2026, 10, 1), 30)]),
        library: library,
      );
      final Finder logButton = find.widgetWithText(FilledButton, 'Log');
      expect(tester.widget<FilledButton>(logButton).enabled, isFalse);

      await tester.enterText(find.byType(TextField).first, '2');
      await tester.enterText(find.byType(TextField).last, '15');
      await tester.pump();
      await tester.tap(logButton);
      await tester.pumpAndSettle();

      expect(library.progress.logged, ['audio 135 minutes at null']);
      expect(tester.widget<FilledButton>(logButton).enabled, isFalse);

      await tester.tap(find.text('%'));
      await tester.pump();
      await tester.enterText(find.byType(TextField), '40');
      await tester.pump();
      await tester.tap(logButton);
      await tester.pumpAndSettle();

      expect(library.progress.logged.last, 'audio 40 percent at null');
    });

    testWidgets('the log button stays above the keyboard', (tester) async {
      await _showBookPage(tester, _audiobook([(DateTime(2026, 10, 1), 30)]));
      const keyboardHeight = 336.0;
      tester.view.viewInsets = FakeViewPadding(
        bottom: keyboardHeight * tester.view.devicePixelRatio,
      );
      await tester.showKeyboard(find.byType(TextField).first);
      await tester.pumpAndSettle();

      expect(
        tester.getBottomLeft(find.widgetWithText(FilledButton, 'Log')).dy,
        lessThan(932 - keyboardHeight),
      );
    });

    testWidgets('the top bar opens the details', (tester) async {
      await _showBookPage(tester, _audiobook([(DateTime(2026, 10, 30), 30)]));
      expect(find.text('Remove'), findsNothing);

      await tester.tap(find.text('Susanna Clarke'));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Edit author'), findsOneWidget);
      expect(find.byTooltip('Edit length'), findsOneWidget);
      expect(find.text('Remove'), findsOneWidget);
    });

    testWidgets('the cover in the details zooms', (tester) async {
      final Uint8List coverArt = File(
        'test/readme_screenshot_covers/piranesi.jpg',
      ).readAsBytesSync();
      await _showBookPage(
        tester,
        _audiobook([(DateTime(2026, 10, 30), 30)], coverArt: coverArt),
      );
      await tester.tap(find.text('Susanna Clarke'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BookCover).last);
      await tester.pumpAndSettle();

      final Finder viewer = find.byType(InteractiveViewer);
      double scale() => tester
          .widget<InteractiveViewer>(viewer)
          .transformationController!
          .value
          .getMaxScaleOnAxis();
      expect(scale(), 1);

      await tester.tap(viewer);
      await tester.pump(kDoubleTapMinTime);
      await tester.tap(viewer);
      await tester.pumpAndSettle();
      expect(scale(), greaterThan(2));

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(viewer, findsNothing);
      expect(find.byTooltip('Edit author'), findsOneWidget);
    });

    testWidgets('an abandoned book can be resumed', (tester) async {
      await _showBookPage(
        tester,
        _audiobook([
          (DateTime(2026, 3, 1), 30),
          (DateTime(2026, 3, 18), 180),
        ], abandonedAt: DateTime(2026, 3, 20)),
      );

      expect(
        find.text('Abandoned ${DateTime(2026, 3, 20).monthDayCaption}'),
        findsOneWidget,
      );
      expect(find.text('Resume reading'), findsOneWidget);
      expect(find.text('Log progress'), findsNothing);
    });

    testWidgets('a finished book shows when it was finished', (tester) async {
      await _showBookPage(
        tester,
        _audiobook([(DateTime(2026, 4, 10), 30), (DateTime(2026, 5, 2), 436)]),
      );

      expect(
        find.text('Finished ${DateTime(2026, 5, 2).monthDayCaption}'),
        findsOneWidget,
      );
      expect(find.text('Log progress'), findsNothing);
    });
  });
}

class _RecordingLibrary() implements LibraryRepository {
  @override
  final _RecordingProgressEvents progress = _RecordingProgressEvents();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingProgressEvents() implements ProgressEventsRepository {
  final List<String> logged = [];

  @override
  Future<void> addProgressEvent({
    required String libraryBookId,
    required String formatId,
    required int newValue,
    required ProgressEventFormat format,
    DateTime? end,
  }) async => logged.add('$formatId $newValue ${format.name} at $end');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

extension on DateTime {
  bool sameDate(int year, int month, int day) =>
      this.year == year && this.month == month && this.day == day;
}

Future<void> _showBookPage(
  WidgetTester tester,
  LibraryBook book, {
  LibraryRepository? library,
}) {
  return withClock(Clock.fixed(_today), () async {
    EScreenFixture.ethansIphone.apply(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userLibraryProvider.overrideWith((ref) async => [book]),
          if (library != null)
            libraryRepositoryProvider.overrideWith((ref) async => library),
        ],
        child: MaterialApp(
          theme: ETheme.material3Dark,
          home: LibraryBookPage(book.id),
        ),
      ),
    );
    await tester.pumpAndSettle();
    debugDefaultTargetPlatformOverride = null;
  });
}

LibraryBook _audiobook(
  List<(DateTime, int)> minutesByLogTime, {
  DateTime? abandonedAt,
  Uint8List? coverArt,
}) {
  return LibraryBook(
    '1',
    Book('1', 'Piranesi', 'Susanna Clarke', 2020, null, coverArt),
    [
      for (final (index, (at, minutes)) in minutesByLogTime.indexed)
        ProgressEvent(
          id: '$index',
          formatId: 'audio',
          end: at,
          progress: minutes,
          format: ProgressEventFormat.minutes,
        ),
    ],
    const [
      LibraryBookFormat(
        id: 'audio',
        libraryBookId: '1',
        format: BookFormat.audiobook,
        length: 436,
      ),
    ],
    false,
    abandonedAt,
  );
}
