import 'package:books/data_model.dart';
import 'package:books/ui/common/books_progress_chart/books_progress_chart.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';

class const ReadLinesCard({
  required final List<LibraryBook> books,
  required final DateTime? periodCutoff,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return EPanel(title: 'Read lines', child: _chart());
  }

  Widget _chart() {
    return SizedBox(
      height: BooksProgressChart.height,
      child: Padding(
        padding: const EdgeInsets.only(
          left: ELayout.spaceSm,
          right: ELayout.spaceLg,
          top: ELayout.spaceSm,
        ),
        child: BooksProgressChart(books: books, periodCutoff: periodCutoff),
      ),
    );
  }
}
