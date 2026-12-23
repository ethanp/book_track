import 'package:books/data_model.dart';
import 'package:books/data_model/library_book_format.dart';
import 'package:books/riverpods.dart';
import 'package:books/ui/pages/my_library/my_library_page.dart';
import 'package:ethan_sync/ethan_sync.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_ui/testing.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a long library ends above the tab bar', (tester) async {
    EScreenFixture.ethansIphone.apply(tester);
    try {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userLibraryProvider.overrideWith((ref) async => _shelf()),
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
            home: const EMainTabScreen(
              tabs: [
                EMainTab(
                  icon: Icons.menu_book,
                  label: 'Library',
                  screen: MyLibraryPage(),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectPageEndClearsBottomBar(tester);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}

List<LibraryBook> _shelf() => [
  for (var number = 1; number <= 20; number++)
    LibraryBook(
      '$number',
      Book('$number', 'Book $number', 'Author', 2020, null, null),
      [],
      [
        LibraryBookFormat(
          id: 'format-$number',
          libraryBookId: '$number',
          format: BookFormat.paperback,
          length: 300,
        ),
      ],
      false,
      null,
    ),
];
