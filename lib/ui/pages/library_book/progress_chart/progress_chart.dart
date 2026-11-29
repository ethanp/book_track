import 'package:book_track/data_model.dart';
import 'package:book_track/extensions.dart';
import 'package:book_track/ui/common/books_progress_chart/books_progress_chart.dart';
import 'package:book_track/ui/common/design.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract final class _BookProgressPlot() {
  static const height = BooksProgressChart.plotHeight * 0.6;
}

class const ProgressChart(final LibraryBook initialBook)
    extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.userLibrary((library) {
      final LibraryBook? latestBook = library
          .where((book) => book.id == initialBook.id)
          .singleOrNull;
      if (latestBook == null) {
        return Text(
          'The book ${initialBook.book.title} '
          'has been deleted from your library. '
          'We probably have to pop this screen now?',
        );
      }
      if (!latestBook.formats.any((format) => format.hasLength)) {
        return Padding(
          padding: const EdgeInsets.all(ELayout.spaceLg),
          child: Text(
            "Set a length for at least one format to see progress chart.",
            style: AppTextStyles.bodySecondary,
          ),
        );
      }
      return _chartCard(latestBook);
    });
  }

  Widget _chartCard(LibraryBook latestBook) {
    return Container(
      margin: const EdgeInsets.only(
        left: ELayout.spaceLg,
        right: ELayout.spaceLg,
        top: ELayout.spaceXl,
      ),
      decoration: BoxDecoration(
        color: EColors.surface,
        borderRadius: ELayout.borderRadiusMd,
        boxShadow: const [AppShadows.card],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: ELayout.spaceSm,
          vertical: ELayout.spaceXs,
        ),
        child: Column(
          children: [
            _header(latestBook),
            !latestBook.hasProgress
                ? Text(
                    'No progress logged yet',
                    style: AppTextStyles.bodySecondary,
                  )
                : SizedBox(
                    height: _BookProgressPlot.height,
                    child: _chart(latestBook),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _header(LibraryBook latestBook) {
    final String? paceDisplay = latestBook.averagePaceDisplay;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ELayout.spaceSm,
        vertical: ELayout.spaceXs,
      ),
      child: Row(
        children: [
          Text('Progress', style: EText.sectionTitle),
          if (paceDisplay != null) ...[
            const Spacer(),
            Text(
              paceDisplay,
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: EColors.success,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _chart(LibraryBook latestBook) => Padding(
    padding: const EdgeInsets.only(
      right: ELayout.spaceXl,
      bottom: ELayout.spaceMd,
      left: ELayout.spaceXs,
      top: ELayout.spaceSm,
    ),
    child: BooksProgressChart(
      books: [latestBook],
      colorByFormat: true,
      showSelectedBookCard: false,
      smoothProgress: true,
      showPaceProjection: true,
    ),
  );
}
