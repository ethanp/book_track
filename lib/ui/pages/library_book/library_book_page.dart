import 'package:books/data_model.dart';
import 'package:books/riverpods.dart';
import 'package:books/ui/common/design.dart';
import 'package:books/ui/common/book_cover.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'book_detail_buttons.dart';
import 'book_details_disclosure.dart';
import 'event_timeline.dart';
import 'finish_forecast.dart';
import 'progress_chart/progress_chart.dart';

class const LibraryBookPage(final String bookId) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
            .where((book) => book.id == bookId)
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
      appBar: EAppHeader(
        title: book.book.title,
        subtitle: book.book.author,
        actions: [_coverThumbnail(book)],
      ),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.zero.plusBottomInset(context),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FinishForecast(book),
              ProgressChart(book),
              BookDetailButtons(book),
              BookDetailsDisclosure(book),
              EventTimeline(book),
            ],
          ),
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
