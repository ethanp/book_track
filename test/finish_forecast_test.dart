import 'package:books/data_model.dart';
import 'package:books/data_model/library_book_format.dart';
import 'package:books/riverpods.dart';
import 'package:books/ui/library_book_presentation.dart';
import 'package:books/ui/pages/library_book/library_book_page.dart';
import 'package:clock/clock.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_ui/testing.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:flutter/foundation.dart';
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

  group("book page at Ethan's phone size", () {
    testWidgets('a quiet book leads with where it is heading', (tester) async {
      await _showBookPage(
        tester,
        _audiobook([(DateTime(2026, 9, 1), 30), (DateTime(2026, 9, 10), 180)]),
      );

      expect(
        find.text(DateTime(2027, 2, 10).fullDateOmittingCurrentYear),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          'Was ${DateTime(2026, 9, 25).fullDateOmittingCurrentYear} when you last read',
        ),
        findsOneWidget,
      );
      expect(find.text('Log progress'), findsOneWidget);
      expect(find.text('Remove'), findsNothing);
    });

    testWidgets('details open on request', (tester) async {
      await _showBookPage(tester, _audiobook([(DateTime(2026, 10, 30), 30)]));

      expect(find.text('Not enough logged yet'), findsOneWidget);
      final Finder toggle = find.text('Author, formats, cover');
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pumpAndSettle();

      expect(find.byTooltip('Edit author'), findsOneWidget);
      expect(find.byTooltip('Edit length'), findsOneWidget);
      expect(find.text('Remove'), findsOneWidget);
    });

    testWidgets('an abandoned book can be resumed', (tester) async {
      await _showBookPage(
        tester,
        _audiobook([
          (DateTime(2026, 3, 1), 30),
          (DateTime(2026, 3, 18), 180),
        ], abandonedAt: DateTime(2026, 3, 20)),
      );

      expect(find.text('You abandoned it'), findsOneWidget);
      expect(
        find.text(DateTime(2026, 3, 20).fullDateOmittingCurrentYear),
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

      expect(find.text('You finished'), findsOneWidget);
      expect(
        find.text(DateTime(2026, 5, 2).fullDateOmittingCurrentYear),
        findsWidgets,
      );
    });
  });
}

extension on DateTime {
  bool sameDate(int year, int month, int day) =>
      this.year == year && this.month == month && this.day == day;
}

Future<void> _showBookPage(WidgetTester tester, LibraryBook book) {
  return withClock(Clock.fixed(_today), () async {
    EScreenFixture.ethansIphone.apply(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userLibraryProvider.overrideWith((ref) async => [book]),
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
}) {
  return LibraryBook(
    '1',
    const Book('1', 'Piranesi', 'Susanna Clarke', 2020, null, null),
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
