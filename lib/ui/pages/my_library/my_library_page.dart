import 'dart:ui' show ImageFilter;

import 'package:book_track/data_model.dart';
import 'package:book_track/riverpods.dart';
import 'package:book_track/ui/common/design.dart';
import 'package:ethan_sync/ethan_sync.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'add_book_sheet.dart';
import 'archived_books_page.dart';
import 'archived_books_section.dart';
import 'book_tile.dart';

const _log = ELogger('MyLibraryPage');

class const MyLibraryPage() extends ConsumerStatefulWidget {
  @override
  ConsumerState createState() => _MyLibraryPageState();
}

class _MyLibraryPageState() extends ConsumerState<MyLibraryPage> {
  _LibraryOrder _libraryOrder = _LibraryOrder.eta;

  @override
  Widget build(BuildContext context) {
    return EScaffoldShell(
      contentMaxWidth: double.infinity,
      appBar: EAppHeader(title: 'Library', actions: [const ESyncPhaseIcon()]),
      floatingActionButton: _addBookButton(),
      body: _pageBody(),
    );
  }

  Widget _addBookButton() {
    // The frosted tab bar is drawn over this screen's body by the outer
    // scaffold, so this scaffold's own button position does not clear it.
    final BorderRadius pillRadius = BorderRadius.circular(26);
    return Padding(
      padding: EdgeInsets.only(
        right: ELayout.spaceMd,
        bottom: MediaQuery.paddingOf(context).bottom + ELayout.spaceSm,
      ),
      child: ClipRRect(
        borderRadius: pillRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Material(
            color: EColors.accentDeep.withValues(alpha: 0.78),
            shape: RoundedRectangleBorder(
              borderRadius: pillRadius,
              side: BorderSide(
                color: EColors.accentGlow.withValues(alpha: 0.55),
              ),
            ),
            child: InkWell(
              onTap: () => AddBookSheet.show(context),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add, size: 18, color: EColors.textPrimary),
                    SizedBox(width: 6),
                    Text(
                      'Add book',
                      style: TextStyle(
                        color: EColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pageBody() {
    return SafeArea(
      bottom: false,
      child: ref
          .watch(userLibraryProvider)
          .when(
            loading: _loadingScreen,
            error: _errorScreen,
            data: (library) {
              if (library.isEmpty &&
                  !ref.watch(hasCompletedFirstDownloadProvider)) {
                return _waitingForFirstDownload();
              }
              return _libraryScreen(library);
            },
          ),
    );
  }

  Widget _libraryScreen(List<LibraryBook> library) {
    library.sortOn(
      _libraryOrder.compareFn,
      descending: _libraryOrder.descending,
    );
    return CustomScrollView(
      slivers: [
        SliverPadding(
          // Extra room so the last book scrolls clear of the Add book button.
          padding:
              ELayout.pagePadding.plusBottomInset(context) +
              const EdgeInsets.only(bottom: 64),
          sliver: SliverMainAxisGroup(
            slivers: [
              SliverToBoxAdapter(child: _sortSelector()),
              ..._liveStatusSlivers(library.where((book) => !book.archived)),
              ..._archivedSlivers(library.whereL((book) => book.archived)),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _liveStatusSlivers(Iterable<LibraryBook> liveBooks) {
    return [
      for (final readingStatus in ReadingStatus.values)
        ..._statusSlivers(
          readingStatus.name,
          liveBooks.whereL((book) => book.readingStatus == readingStatus),
        ),
    ];
  }

  List<Widget> _statusSlivers(String name, List<LibraryBook> books) {
    if (books.isEmpty) return [];
    return [
      SliverToBoxAdapter(child: _statusTitle(name, books.length)),
      SliverList.builder(
        itemCount: books.length,
        itemBuilder: (context, index) => BookTile(books[index]),
      ),
      const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.lg)),
    ];
  }

  List<Widget> _archivedSlivers(List<LibraryBook> archivedBooks) {
    if (archivedBooks.isEmpty) return [];
    return [
      SliverToBoxAdapter(
        child: ArchivedBooksSection(
          onActivated: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const ArchivedBooksPage()),
          ),
        ),
      ),
    ];
  }

  Widget _sortSelector() {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Center(
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: _LibraryOrder.values.mapL(
            (orderValue) => EFilterChip(
              label: orderValue.label,
              color: EColors.accentGlow,
              selected: _libraryOrder == orderValue,
              onActivated: () => setState(() => _libraryOrder = orderValue),
            ),
          ),
        ),
      ),
    );
  }

  Widget _errorScreen(Object err, StackTrace stack) {
    _log.error('Error loading your library $err $stack');
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: EColors.danger,
              size: 40,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Something went wrong loading your library.',
              style: AppTextStyles.body.copyWith(color: EColors.danger),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _waitingForFirstDownload() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: AppSpacing.md),
            Text(
              ref.watch(syncStatusCaptionProvider),
              style: AppTextStyles.bodySecondary,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _loadingScreen() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: AppSpacing.md),
            Text('Loading your library...', style: AppTextStyles.bodySecondary),
          ],
        ),
      ),
    );
  }

  Widget _statusTitle(String name, int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.sm,
        horizontal: AppSpacing.xs,
      ),
      child: Text('${name.capitalize} ($count)', style: EText.sectionTitle),
    );
  }
}

enum _LibraryOrder(
  final Comparable Function(LibraryBook) compareFn, {
  required final bool descending,
  final String? _label,
}) {
  eta(bookEta, descending: false, label: 'ETA'),
  pace(bookPace, descending: true),
  progress(bookProgress, descending: true),
  startDate(bookStartTime, descending: true);

  String get label => _label ?? nameAsCapitalizedWords;

  static Comparable bookProgress(LibraryBook book) => book.progressPercentage;

  static Comparable bookStartTime(LibraryBook book) =>
      book.firstLoggedProgressAtOrEpoch;

  static Comparable bookPace(LibraryBook book) =>
      book.averageReadingPace?.unitsPerDay ?? 0;

  /// Soonest ETA first; books without an ETA sort last.
  static Comparable bookEta(LibraryBook book) =>
      book.averageReadingPace?.eta ??
      DateTime.fromMillisecondsSinceEpoch(8640000000000000);
}
