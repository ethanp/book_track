import 'package:ethan_ui/ethan_ui.dart';
import 'package:book_track/riverpods.dart';
import 'package:book_track/services/book_universe_service.dart';
import 'package:book_track/ui/common/book_cover.dart';
import 'package:book_track/ui/common/design.dart';
import 'package:book_track/ui/pages/search_result_detail/search_result_detail_page.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'results_count.dart';

class const SearchResults() extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final BookSearchResults searchResult = ref.watch(bookSearchResultsProvider);
    if (searchResult.isLoading) {
      return const SizedBox(
        height: 400,
        child: Center(
          child: SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    if (searchResult.failure != null) {
      return Column(
        children: [
          Text(
            'Request to OpenLibrary failed. Please search again.',
            style: AppTextStyles.h4,
          ),
          Text('\n${searchResult.failure}', style: AppTextStyles.bodySecondary),
        ],
      );
    }
    return Expanded(
      child: Column(
        children: [
          ResultsCount(searchResult),
          Expanded(
            child: ListView(
              children: searchResult.books.mapL(
                (book) => _resultBook(book, ref),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultBook(OpenLibraryBook book, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 1),
      child: ListTile(
        leading: _coverArt(book),
        title: Text(book.title, maxLines: 3, style: AppTextStyles.h5),
        subtitle: Text(
          book.firstAuthor,
          style: AppTextStyles.bodySecondary.copyWith(
            fontStyle: FontStyle.italic,
          ),
        ),
        onTap: () => Navigator.of(ref.context).push(
          MaterialPageRoute<void>(builder: (_) => SearchResultDetailPage(book)),
        ),
      ),
    );
  }

  Widget _coverArt(OpenLibraryBook book) {
    return BookCover(
      width: 45,
      height: 60,
      bytes: book.coverArt,
      borderRadius: ELayout.radiusSm,
    );
  }
}
