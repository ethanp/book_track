import 'dart:math' show max;

import 'package:books/data_model.dart';
import 'package:books/ui/common/design.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';

class const FormatBreakdownCard({
  required final List<LibraryBook> books,
  required final DateTime? periodCutoff,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cutoff = periodCutoff;
    final booksInPeriod = books
        .where(
          (book) =>
              cutoff == null ||
              book.progressHistory.any((event) => event.end.isAfter(cutoff)),
        )
        .toList();

    return ECard(
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _title(),
          ELayout.vSpace.sm,
          if (booksInPeriod.isEmpty)
            _emptyState()
          else
            _chartContent(booksInPeriod),
          ELayout.vSpace.lg,
        ],
      ),
    );
  }

  Widget _title() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(
          top: ELayout.spaceLg,
          bottom: ELayout.spaceMd,
          left: ELayout.spaceLg,
        ),
        child: Text('Reading by format', style: EText.sectionTitle),
      ),
    );
  }

  Widget _emptyState() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.menu_book, size: 40, color: EColors.surfaceRaised),
          ELayout.vSpace.sm,
          Text('No books in this period', style: AppTextStyles.bodySecondary),
        ],
      ),
    );
  }

  Widget _chartContent(List<LibraryBook> booksInPeriod) {
    final progressByFormat = _progressByFormat(booksInPeriod);
    if (progressByFormat.isEmpty) return _emptyState();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: ELayout.spaceLg),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(height: 150, child: _donut(progressByFormat)),
          ),
          _legend(progressByFormat),
        ],
      ),
    );
  }

  Map<BookFormat, double> _progressByFormat(List<LibraryBook> books) {
    final progress = <BookFormat, double>{};
    for (final book in books) {
      if (!book.hasProgress || book.formats.isEmpty) continue;
      final sorted = book.progressHistory.toList()
        ..sort((a, b) => a.end.compareTo(b.end));
      final cutoff = periodCutoff;
      for (int eventIdx = 0; eventIdx < sorted.length; eventIdx++) {
        final event = sorted[eventIdx];
        if (cutoff != null && event.end.isBefore(cutoff)) continue;
        final format = book.formatById(event.formatId);
        if (format == null || !format.hasLength) continue;
        final currPercent = book.progressPercentAt(event) ?? 0;
        final prevPercent = eventIdx > 0
            ? (book.progressPercentAt(sorted[eventIdx - 1]) ?? 0)
            : 0.0;
        final percentDelta = max(0.0, currPercent - prevPercent);
        if (percentDelta > 0) {
          progress[format.format] =
              (progress[format.format] ?? 0) + percentDelta;
        }
      }
    }
    return progress;
  }

  Widget _donut(Map<BookFormat, double> data) {
    return EDonut(
      slices: data.entries.mapL(
        (entry) => EDonutSlice(value: entry.value, color: entry.key.color),
      ),
    );
  }

  Widget _legend(Map<BookFormat, double> data) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: data.keys.mapL((format) => _legendItem(format, data)),
    );
  }

  Widget _legendItem(BookFormat format, Map<BookFormat, double> data) {
    final formatValue = data[format] ?? 0;
    final total = data.values.sum;
    final share = total > 0 ? (formatValue / total * 100) : 0.0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: ELayout.spaceXs),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: format.color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          ELayout.hSpace.sm,
          Text(
            '${format.label} (${share.round()}%)',
            style: AppTextStyles.caption.inChartFont,
          ),
        ],
      ),
    );
  }
}
