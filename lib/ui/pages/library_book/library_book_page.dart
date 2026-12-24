import 'package:books/data_model.dart';
import 'package:books/riverpods.dart';
import 'package:books/ui/common/design.dart';
import 'package:books/ui/common/book_cover.dart';
import 'package:books/ui/common/digit_keypad.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'book_detail_buttons.dart';
import 'book_details_sheet.dart';
import 'event_timeline.dart';
import 'progress_chart/progress_chart.dart';
import 'reading_so_far.dart';

class const LibraryBookPage(final String bookId)
    extends ConsumerStatefulWidget {
  @override
  ConsumerState<LibraryBookPage> createState() => _LibraryBookPageState();
}

class _LibraryBookPageState() extends ConsumerState<LibraryBookPage> {
  bool _isKeypadUp = false;

  @override
  Widget build(BuildContext context) {
    final libraryAsync = ref.watch(userLibraryProvider);
    return libraryAsync.when(
      loading: () => const EScaffoldShell(
        contentMaxWidth: double.infinity,
        appBar: EAppHeader(title: 'Book'),
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => EScaffoldShell(
        contentMaxWidth: double.infinity,
        appBar: const EAppHeader(title: 'Book'),
        body: Center(
          child: Text(
            'Error: $error',
            style: AppTextStyles.body.copyWith(color: EColors.danger),
          ),
        ),
      ),
      data: (books) {
        final LibraryBook? book = books
            .where((book) => book.id == widget.bookId)
            .firstOrNull;
        if (book == null) {
          _popDetailOnceBookIsGone(context);
          return const SizedBox.shrink();
        }
        return _bookPage(context, book);
      },
    );
  }

  void _popDetailOnceBookIsGone(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      final ModalRoute<Object?>? route = ModalRoute.of(context);
      if (route == null || !route.isCurrent) return;
      final NavigatorState navigator = Navigator.of(context);
      if (!navigator.canPop()) return;
      navigator.pop();
    });
  }

  Widget _bookPage(BuildContext context, LibraryBook book) {
    return EScaffoldShell(
      contentMaxWidth: double.infinity,
      appBar: _headerOpeningDetails(context, book),
      body: SafeArea(
        bottom: false,
        child: EPageScrollView(
          padding: EdgeInsets.zero,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ReadingSoFar(book),
              ProgressChart(book),
              BookDetailButtons(
                book,
                onKeypadToggled: (isKeypadUp) =>
                    setState(() => _isKeypadUp = isKeypadUp),
              ),
              EventTimeline(book),
              if (_isKeypadUp) SizedBox(height: DigitKeypad.heightIn(context)),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _headerOpeningDetails(
    BuildContext context,
    LibraryBook book,
  ) {
    final header = EAppHeader(
      title: book.book.title,
      subtitle: book.book.author,
      actions: [_coverThumbnail(book)],
    );
    return PreferredSize(
      preferredSize: header.preferredSize,
      child: Semantics(
        button: true,
        hint: 'Edit author, formats and cover',
        child: InkWell(
          onTap: () => BookDetailsSheet.show(context, book),
          child: header,
        ),
      ),
    );
  }

  Widget _coverThumbnail(LibraryBook book) {
    const height = 48.0;
    return BookCover(
      width: height * BookCover.aspectRatioOf(book.book.coverArt),
      height: height,
      bytes: book.book.coverArt,
      borderRadius: 4,
    );
  }
}
