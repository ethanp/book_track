import 'package:books/data_model.dart';
import 'package:books/data_model/library_book_format.dart';
import 'package:books/sync/library_providers.dart';
import 'package:books/sync/library_repository.dart';
import 'package:books/ui/common/confirmation_dialog.dart';
import 'package:books/ui/pages/update_progress_dialog/progress_form.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What to do about where the book is heading.
class const BookDetailButtons(
  final LibraryBook book, {
  required final ValueChanged<bool> onKeypadToggled,
}) extends ConsumerWidget {
  /// A card's shadow takes up part of the gap below it, so this looks the same
  /// as [ELayout.spaceLg] below a button.
  static const _gapUnderCard = ELayout.spaceXl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        ELayout.spaceLg,
        _gapUnderCard,
        ELayout.spaceLg,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: switch (book.readingStatus) {
          ReadingStatus.reading => [
            _progressForm(),
            const SizedBox(height: _gapUnderCard),
            Row(
              children: [
                Expanded(child: _finish(ref)),
                ELayout.hSpace.md,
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

  Widget _progressForm() {
    return ESurface(
      kind: ESurfaceKind.panel,
      padding: const EdgeInsets.all(ProgressForm.panelPadding),
      selectable: false,
      child: ProgressForm(book: book, onKeypadToggled: onKeypadToggled),
    );
  }

  Widget _finish(WidgetRef ref) {
    return _secondary('Finished it', tint: EColors.success, () async {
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
    return _secondary('Abandon', tint: EColors.danger, () async {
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

  /// [tint] hints at the outcome in the label, border and a faint fill.
  Widget _secondary(String title, VoidCallback onActivated, {Color? tint}) {
    return OutlinedButton(
      onPressed: onActivated,
      style: tint == null
          ? null
          : OutlinedButton.styleFrom(
              foregroundColor: Color.lerp(EColors.textSecondary, tint, 0.65),
              backgroundColor: tint.withValues(alpha: 0.06),
              side: BorderSide(color: tint.withValues(alpha: 0.35)),
            ),
      child: FittedBox(fit: BoxFit.scaleDown, child: Text(title)),
    );
  }
}
