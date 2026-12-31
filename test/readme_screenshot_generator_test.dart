import 'dart:io';

import 'package:books/data_model.dart';
import 'package:books/data_model/library_book_format.dart';
import 'package:books/riverpods.dart';
import 'package:books/ui/pages/library_book/library_book_page.dart';
import 'package:books/ui/pages/my_library/my_library_page.dart';
import 'package:clock/clock.dart';
import 'package:ethan_sync/ethan_sync.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_ui/testing.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _phoneSize = Size(390, 844);

/// Pace and ETA count days up to today, so the screenshots pin it.
final _screenshotToday = DateTime(2026, 10, 31);

void main() {
  setUpAll(() async {
    await ETheme.loadAssetsForWidgetTests();
    _OverviewJackets.load();
  });

  testWidgetsAtScreenshotMoment('writes library overview for README', (tester) async {
    await _writeReadmeScreenshot(
      tester,
      home: const MyLibraryPage(),
      screenshotFilename: 'homescreen.png',
    );
  });

  testWidgetsAtScreenshotMoment('writes book progress for README', (tester) async {
    await _writeReadmeScreenshot(
      tester,
      home: const LibraryBookPage('4'),
      screenshotFilename: 'book-progress.png',
    );
  });
}

Future<void> _writeReadmeScreenshot(
  WidgetTester tester, {
  required Widget home,
  required String screenshotFilename,
}) {
  return withClock(
    Clock.fixed(_screenshotToday),
    () => _writeReadmeScreenshotNow(
      tester,
      home: home,
      screenshotFilename: screenshotFilename,
    ),
  );
}

Future<void> _writeReadmeScreenshotNow(
  WidgetTester tester, {
  required Widget home,
  required String screenshotFilename,
}) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.binding.setSurfaceSize(_phoneSize);

  try {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userLibraryProvider.overrideWith((ref) async => _overviewLibrary()),
          // The header's sync icon reads live PowerSync state; show it synced.
          syncStatusDetailsProvider.overrideWithValue(
            SyncStatusDetails(
              phase: SyncPhase.synced,
              caption: 'Synced',
              connected: true,
            ),
          ),
        ],
        child: MaterialApp(
          theme: ETheme.material3Dark,
          debugShowCheckedModeBanner: false,
          home: home,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      for (final imageElement in find.byType(Image).evaluate()) {
        final Image image = imageElement.widget as Image;
        await precacheImage(image.image, imageElement);
      }
    });
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/$screenshotFilename'),
    );
  } finally {
    debugDefaultTargetPlatformOverride = null;
  }
}

List<LibraryBook> _overviewLibrary() {
  return [
    LibraryBook(
      '1',
      Book('1', 'The Left Hand of Darkness', 'Ursula K. Le Guin', 1969, null, _OverviewJackets.leftHandOfDarkness),
      [
        ProgressEvent(
          id: '11',
          formatId: '101',
          end: DateTime(2026, 6, 2),
          progress: 12,
          format: ProgressEventFormat.pageNum,
        ),
        ProgressEvent(
          id: '12',
          formatId: '101',
          end: DateTime(2026, 6, 20),
          progress: 88,
          format: ProgressEventFormat.pageNum,
        ),
        ProgressEvent(
          id: '13',
          formatId: '101',
          end: DateTime(2026, 7, 8),
          progress: 164,
          format: ProgressEventFormat.pageNum,
        ),
        ProgressEvent(
          id: '14',
          formatId: '101',
          end: DateTime(2026, 8, 1),
          progress: 210,
          format: ProgressEventFormat.pageNum,
        ),
      ],
      const [
        LibraryBookFormat(
          id: '101',
          libraryBookId: '1',
          format: BookFormat.paperback,
          length: 304,
        ),
      ],
      false,
      null,
    ),
    LibraryBook(
      '2',
      Book('2', 'Project Hail Mary', 'Andy Weir', 2021, null, _OverviewJackets.projectHailMary),
      [
        ProgressEvent(
          id: '21',
          formatId: '201',
          end: DateTime(2026, 4, 10),
          progress: 40,
          format: ProgressEventFormat.pageNum,
        ),
        ProgressEvent(
          id: '22',
          formatId: '201',
          end: DateTime(2026, 5, 2),
          progress: 476,
          format: ProgressEventFormat.pageNum,
        ),
      ],
      const [
        LibraryBookFormat(
          id: '201',
          libraryBookId: '2',
          format: BookFormat.hardcover,
          length: 476,
        ),
      ],
      false,
      null,
    ),
    LibraryBook(
      '3',
      Book('3', 'A Psalm for the Wild-Built', 'Becky Chambers', 2021, null, _OverviewJackets.psalmForTheWildBuilt),
      [
        ProgressEvent(
          id: '31',
          formatId: '301',
          end: DateTime(2026, 3, 1),
          progress: 10,
          format: ProgressEventFormat.pageNum,
        ),
        ProgressEvent(
          id: '32',
          formatId: '301',
          end: DateTime(2026, 3, 18),
          progress: 60,
          format: ProgressEventFormat.pageNum,
        ),
      ],
      const [
        LibraryBookFormat(
          id: '301',
          libraryBookId: '3',
          format: BookFormat.eBook,
          length: 160,
        ),
      ],
      false,
      DateTime(2026, 3, 18),
    ),
    LibraryBook(
      '4',
      Book('4', 'Piranesi', 'Susanna Clarke', 2020, null, _OverviewJackets.piranesi),
      [
        ProgressEvent(
          id: '41',
          formatId: '401',
          end: DateTime(2026, 9, 1),
          progress: 30,
          format: ProgressEventFormat.minutes,
        ),
        ProgressEvent(
          id: '42',
          formatId: '401',
          end: DateTime(2026, 9, 10),
          progress: 180,
          format: ProgressEventFormat.minutes,
        ),
      ],
      const [
        LibraryBookFormat(
          id: '401',
          libraryBookId: '4',
          format: BookFormat.audiobook,
          length: 436,
        ),
      ],
      false,
      null,
    ),
  ];
}

abstract final class _OverviewJackets() {
  static late final Uint8List leftHandOfDarkness;
  static late final Uint8List projectHailMary;
  static late final Uint8List psalmForTheWildBuilt;
  static late final Uint8List piranesi;

  static void load() {
    leftHandOfDarkness = _jpeg('left_hand_of_darkness.jpg');
    projectHailMary = _jpeg('project_hail_mary.jpg');
    psalmForTheWildBuilt = _jpeg('psalm_for_the_wild_built.jpg');
    piranesi = _jpeg('piranesi.jpg');
  }

  static Uint8List _jpeg(String filename) =>
      File('test/readme_screenshot_covers/$filename').readAsBytesSync();
}
