import 'package:book_track/data_model.dart';
import 'package:book_track/riverpods.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class const ReadingProgressIndicator(final LibraryBook book)
    extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(userLibraryProvider);
    return SizedBox(
      width: 80,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${book.progressPercentage}%',
              style: EText.label.medium.copyWith(fontWeight: FontWeight.w400),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: SizedBox(width: 80, child: _progressBar()),
            ),
            Text(
              book.currentBookProgressString ?? '',
              style: EText.body.tiny.secondary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _progressBar() {
    return LinearProgressIndicator(
      borderRadius: BorderRadius.circular(6),
      minHeight: 6,
      color: EColors.success,
      backgroundColor: EColors.surfaceRaised,
      value: book.progressPercentage.toDouble() / 100,
    );
  }
}
