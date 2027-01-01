import 'dart:io';

import 'package:books/data_model.dart';
import 'package:books/data_model/library_book_format.dart';
import 'package:books/riverpods.dart';
import 'package:books/sync/library_providers.dart';
import 'package:books/sync/library_repository.dart';
import 'package:books/sync/progress_events_repository.dart';
import 'package:books/ui/common/book_cover.dart';
import 'package:books/ui/common/digit_keypad.dart';
import 'package:books/ui/library_book_presentation.dart';
import 'package:books/ui/pages/library_book/library_book_page.dart';
import 'package:books/ui/pages/update_progress_dialog/progress_form.dart';
import 'package:books/ui/pages/update_progress_dialog/update_progress_dialog_page.dart';
import 'package:clock/clock.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_ui/testing.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The day the app reads as today, so that ages, forecasts and whether a date
/// caption carries its year do not change with the calendar.
final _today = DateTime(2026, 10, 31);

void _testWidgetsToday(String description, WidgetTesterCallback body) =>
    testWidgets(
      description,
      (tester) => withClock(Clock.fixed(_today), () => body(tester)),
    );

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
        expect(book.lastReadCaption, '7w ago');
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
    _testWidgetsToday('a book in progress shows its start and pace', (
      tester,
    ) async {
      await _showBookPage(
        tester,
        _audiobook([(DateTime(2026, 10, 1), 0), (DateTime(2026, 10, 29), 218)]),
      );

      expect(find.text('Started Oct 1, read 2d ago'), findsOneWidget);
      expect(find.text('7.3 min/day, 12%/wk'), findsOneWidget);
    });

    _testWidgetsToday('progress is logged from the keypad', (tester) async {
      final library = _RecordingLibrary();
      await _showBookPage(
        tester,
        _audiobook([(DateTime(2026, 10, 1), 30)]),
        library: library,
      );
      final Finder hours = find.byType(TextField).first;
      final Finder minutes = find.byType(TextField).last;
      String typedIn(Finder field) =>
          tester.widget<TextField>(field).controller!.text;
      Future<void> press(String key) async {
        await tester.tap(
          find.descendant(
            of: find.byType(DigitKeypad),
            matching: switch (key) {
              'next' => find.byIcon(Icons.keyboard_tab),
              'backspace' => find.byIcon(Icons.backspace_outlined),
              _ => find.text(key),
            },
          ),
        );
        await tester.pumpAndSettle();
      }

      expect(find.byType(DigitKeypad), findsNothing);
      await tester.tap(hours);
      await tester.pumpAndSettle();
      expect(tester.testTextInput.setClientArgs?['inputType'], {
        'name': 'TextInputType.none',
        'signed': null,
        'decimal': null,
        'password': null,
      });
      expect(find.text('Log'), findsNothing, reason: 'minutes come first');
      await press('2');
      await press('next');
      expect(find.byIcon(Icons.keyboard_tab), findsNothing);
      await press('1');
      await press('5');
      await press('3');
      expect(typedIn(minutes), '15', reason: 'a third digit does not fit');
      await press('backspace');
      await press('0');
      expect(typedIn(minutes), '10');

      await press('backspace');
      await press('backspace');
      expect(typedIn(minutes), isEmpty);
      await press('backspace');
      expect(typedIn(hours), '2');
      await press('backspace');
      expect(typedIn(hours), isEmpty, reason: 'went back to the hours');
      await press('4');
      await press('next');
      await press('3');
      await press('Log');
      expect(library.progress.logged, ['audio 243 minutes at null']);
      expect(find.byType(DigitKeypad), findsNothing);
      expect(typedIn(hours), isEmpty);

      await tester.tap(minutes);
      await tester.pumpAndSettle();
      await press('Log');
      expect(library.progress.logged, hasLength(1), reason: 'nothing typed');
      await press('9');
      await press('Log');
      expect(library.progress.logged.last, 'audio 9 minutes at null');

      await tester.tap(hours);
      await tester.pumpAndSettle();
      await press('5');
      await press('next');
      await press('Log');
      expect(library.progress.logged.last, 'audio 300 minutes at null');

      await tester.tap(hours);
      await tester.pumpAndSettle();
      await press('1');
      await press('2');
      await press('next');
      await tester.tap(hours);
      await tester.pumpAndSettle();
      await press('8');
      expect(typedIn(hours), '8', reason: 'typed over after tapping back');

      await tester.tap(find.text('%'));
      await tester.pumpAndSettle();
      await press('4');
      await press('0');
      await press('Log');
      expect(library.progress.logged.last, 'audio 40 percent at null');
    });

    _testWidgetsToday(
      'the keypad comes up right under the fields, over the finish '
      'and abandon buttons',
      (tester) async {
        await _showBookPage(tester, _audiobook([(DateTime(2026, 10, 1), 30)]));
        final Finder panel = find.byType(ProgressForm);
        for (final double scrolledBy in [0, 150]) {
          await tester.drag(
            find.byType(SingleChildScrollView).first,
            Offset(0, -scrolledBy),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byType(TextField).first);
          await tester.pumpAndSettle();

          final double keypadTop = tester.getRect(find.byType(DigitKeypad)).top;
          expect(
            tester.getRect(panel).bottom,
            moreOrLessEquals(keypadTop - ELayout.spaceLg),
          );
          expect(
            tester.getRect(find.text('Abandon')).top,
            greaterThan(keypadTop),
          );

          await tester.tapAt(tester.getTopLeft(panel) - const Offset(0, 30));
          await tester.pumpAndSettle();
          expect(find.byType(DigitKeypad), findsNothing);
        }
      },
    );

    _testWidgetsToday(
      'an old entry can be saved after tapping beside its fields',
      (tester) async {
        await _showBookPage(tester, _audiobook([(DateTime(2026, 10, 1), 30)]));
        await tester.ensureVisible(find.byIcon(Icons.edit).last);
        await tester.tap(find.byIcon(Icons.edit).last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit log'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(UpdateProgressDialogPage),
            matching: find.textContaining('12:00AM'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cancel').last);
        await tester.pumpAndSettle();

        expect(find.byType(DigitKeypad), findsOneWidget);
        await tester.tap(
          find.descendant(
            of: find.byType(DigitKeypad),
            matching: find.text('2'),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<TextField>(
                find
                    .descendant(
                      of: find.byType(UpdateProgressDialogPage),
                      matching: find.byType(TextField),
                    )
                    .first,
              )
              .controller!
              .text,
          '2',
        );

        await tester.tap(find.byIcon(Icons.keyboard_tab));
        await tester.pumpAndSettle();
        expect(find.text('Save'), findsOneWidget);

        final Rect keypad = tester.getRect(find.byType(DigitKeypad));
        await tester.tapAt(keypad.topLeft + const Offset(4, 4));
        await tester.pumpAndSettle();
        expect(
          find.text('Edit log'),
          findsOneWidget,
          reason: 'beside the keys',
        );
        await tester.tapAt(const Offset(200, 200));
        await tester.pumpAndSettle();
        expect(find.text('Edit log'), findsNothing);
        expect(find.byType(DigitKeypad), findsNothing);
      },
    );

    _testWidgetsToday('the keypad covers a tab bar', (tester) async {
      EScreenFixture.ethansIphone.apply(tester);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: ETheme.material3Dark,
            home: EScaffoldShell(
              bottomBar: const SizedBox(height: 90, child: Text('Library')),
              body: Navigator(
                onGenerateRoute: (_) => MaterialPageRoute<void>(
                  builder: (_) => Center(
                    child: ProgressForm(
                      book: _audiobook([(DateTime(2026, 10, 1), 30)]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextField).first);
      await tester.pumpAndSettle();
      expect(find.text('Library').hitTestable(), findsNothing);
      expect(
        tester.getRect(find.byType(DigitKeypad)).bottom,
        tester.getRect(find.byType(MaterialApp)).bottom,
      );
      expect(
        tester.getRect(find.byIcon(Icons.keyboard_tab)).bottom,
        greaterThan(tester.getRect(find.text('Library')).top),
      );
      debugDefaultTargetPlatformOverride = null;
    });

    _testWidgetsToday(
      'Edit log sits as far above the keypad as Log progress does, '
      'on a phone with a home indicator',
      (tester) async {
        const FakeViewPadding phoneInsets = FakeViewPadding(
          top: 177,
          bottom: 102,
        );
        tester.view.padding = phoneInsets;
        tester.view.viewPadding = phoneInsets;
        await _showBookPage(tester, _audiobook([(DateTime(2026, 10, 1), 30)]));
        await tester.tap(find.byIcon(Icons.edit).last);
        await tester.pumpAndSettle();
        expect(
          tester
              .getRect(
                find.descendant(
                  of: find.byType(UpdateProgressDialogPage),
                  matching: find.byType(ESurface),
                ),
              )
              .bottom,
          moreOrLessEquals(
            tester.getRect(find.byType(DigitKeypad)).top -
                ProgressForm.gapAboveKeypad,
          ),
        );
      },
    );

    _testWidgetsToday('screen readers keep working through Edit log', (
      tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await _showBookPage(tester, _audiobook([(DateTime(2026, 10, 1), 30)]));
      expect(find.semantics.byLabel('Abandon'), findsOne);

      await tester.tap(find.byIcon(Icons.edit).last);
      await tester.pumpAndSettle();
      expect(find.semantics.byLabel('Edit log'), findsOne);
      expect(find.semantics.byLabel('Next field'), findsOne);
      expect(find.semantics.byLabel('7'), findsOne);

      await tester.tapAt(const Offset(200, 200));
      await tester.pumpAndSettle();
      expect(find.semantics.byLabel('Abandon'), findsOne);

      await tester.tap(find.byType(TextField).first);
      await tester.pumpAndSettle();
      expect(find.semantics.byLabel('Backspace'), findsOne);
      semantics.dispose();
    });

    _testWidgetsToday('the top bar opens the details', (tester) async {
      await _showBookPage(tester, _audiobook([(DateTime(2026, 10, 30), 30)]));
      expect(find.text('Remove'), findsNothing);

      await tester.tap(find.text('Susanna Clarke'));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Edit author'), findsOneWidget);
      expect(find.byTooltip('Edit length'), findsOneWidget);
      expect(find.text('Remove'), findsOneWidget);
    });

    _testWidgetsToday('the cover in the details zooms', (tester) async {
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

    _testWidgetsToday('an abandoned book can be resumed', (tester) async {
      await _showBookPage(
        tester,
        _audiobook([
          (DateTime(2026, 3, 1), 30),
          (DateTime(2026, 3, 18), 180),
        ], abandonedAt: DateTime(2026, 3, 20)),
      );

      expect(find.text('Abandoned Mar 20'), findsOneWidget);
      expect(find.text('Resume reading'), findsOneWidget);
      expect(find.text('Log progress'), findsNothing);
    });

    _testWidgetsToday('a finished book shows when it was finished', (
      tester,
    ) async {
      await _showBookPage(
        tester,
        _audiobook([(DateTime(2026, 4, 10), 30), (DateTime(2026, 5, 2), 436)]),
      );

      expect(find.text('Finished May 2'), findsOneWidget);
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
}) async {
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
