import 'package:books/sync/powersync_schema.dart';
import 'package:books/ui/pages/my_library/my_library_page.dart';
import 'package:books/ui/pages/stats/stats_page.dart';
import 'package:ethan_sync/ethan_sync.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';

const _log = ELogger('BooksSync');

const _mainTabs = <EMainTab>[
  EMainTab(
    icon: Icons.menu_book_outlined,
    label: 'Library',
    screen: MyLibraryPage(),
  ),
  EMainTab(icon: Icons.bar_chart_outlined, label: 'Stats', screen: StatsPage()),
];

void main() {
  SyncedAppLaunch(
    appName: 'Books',
    syncConfig: (preferences) => DotEnvSyncBootstrap.build(
      preferences: preferences,
      appName: 'books',
      // Pre-rename name: keeps the on-device PowerSync file and queued uploads.
      localDatabaseStem: 'book_track',
      powersyncPort: 8087,
      postgrestPort: 3010,
      schema: booksSchema,
      upload: UploadSettings(
        strategy: TieredBatchUploadStrategy(
          dependencies: const {
            'books': {},
            'library_books': {'books'},
            'library_book_formats': {'library_books'},
            'progress_events': {'library_books', 'library_book_formats'},
          },
        ),
      ),
      onSyncError: _log.warn,
    ),
    home: const EMainTabScreen(tabs: _mainTabs),
  ).launch();
}
