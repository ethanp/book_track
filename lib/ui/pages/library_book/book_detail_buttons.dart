import 'package:books/data_model.dart';
import 'package:books/data_model/library_book_format.dart';
import 'package:books/sync/library_providers.dart';
import 'package:books/sync/library_repository.dart';
import 'package:books/ui/common/confirmation_dialog.dart';
import 'package:books/ui/pages/update_progress_dialog/update_progress_dialog_page.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What to do about where the book is heading.
class const BookDetailButtons(final LibraryBook book) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        ELayout.spaceLg,
        ELayout.spaceLg,
        ELayout.spaceLg,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: switch (book.readingStatus) {
          ReadingStatus.reading => [
            _logProgress(context),
            ELayout.vSpace.sm,
            Row(
              children: [
                Expanded(child: _finish(ref)),
                ELayout.hSpace.sm,
                Expanded(child: _abandon(ref)),
              ],
            ),
          ],
          ReadingStatus.abandoned => [
            _resume(ref),
            ELayout.vSpace.sm,
            _archive(context, ref),
          ],
          ReadingStatus.finished => [_archive(context, ref)],
        },
      ),
    );
  }

  Widget _logProgress(BuildContext context) {
    return FilledButton(
      onPressed: () => UpdateProgressDialogPage.show(context, book),
      child: const Text('Log progress'),
    );
  }

  Widget _finish(WidgetRef ref) {
    return _secondary('Finished it', () async {
      final LibraryBookFormat? format =
          book.lastUsedFormat ?? book.primaryFormat;
      if (format == null) return;
      final LibraryRepository library = await ref.read(
        libraryRepositoryProvider.future,
      );
      await library.progress.addProgressEvent(
        libraryBookId: book.id,
        formatId: format.id,
        newValue: 100,
        format: ProgressEventFormat.percent,
      );
    });
  }

  Widget _abandon(WidgetRef ref) {
    return _secondary('Abandon', () async {
      final LibraryRepository library = await ref.read(
        libraryRepositoryProvider.future,
      );
      await library.setAbandoned(book, abandoned: true);
    });
  }

  Widget _resume(WidgetRef ref) {
    return FilledButton(
      onPressed: () async {
        final LibraryRepository library = await ref.read(
          libraryRepositoryProvider.future,
        );
        await library.setAbandoned(book, abandoned: false);
      },
      child: const Text('Resume reading'),
    );
  }

  Widget _archive(BuildContext context, WidgetRef ref) {
    final String actionName = book.archived ? 'unarchive' : 'archive';
    return _secondary(
      actionName.capitalize,
      () => ConfirmationDialog.show(
        context: context,
        title: '${actionName.capitalize} Book',
        text:
            'Are you sure you want to $actionName '
            '"${book.book.title}" from your library?',
        actionName: actionName,
        onConfirm: () async {
          final LibraryRepository library = await ref.read(
            libraryRepositoryProvider.future,
          );
          await library.archive(book);
          if (context.mounted) context.pop();
        },
      ),
    );
  }

  Widget _secondary(String title, VoidCallback onActivated) {
    return OutlinedButton(
      onPressed: onActivated,
      child: FittedBox(fit: BoxFit.scaleDown, child: Text(title)),
    );
  }
}
