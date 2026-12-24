import 'package:books/data_model.dart';
import 'package:books/riverpods.dart';
import 'package:books/sync/library_providers.dart';
import 'package:books/sync/library_repository.dart';
import 'package:books/ui/common/confirmation_dialog.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'book_properties_editor.dart';
import 'formats_section.dart';

/// Author, formats, cover and removal: upkeep that says nothing about where
/// the book is heading, so it stays off the page until asked for.
class const BookDetailsSheet(final String bookId) extends ConsumerWidget {
  static void show(BuildContext context, LibraryBook book) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => BookDetailsSheet(book.id),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LibraryBook? book = ref
        .watch(userLibraryProvider)
        .value
        ?.where((book) => book.id == bookId)
        .firstOrNull;
    if (book == null) return const SizedBox.shrink();
    return Container(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      decoration: const BoxDecoration(
        color: EColors.background,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(ELayout.radiusLg),
        ),
      ),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.zero.plusBottomInset(context),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                ELayout.spaceLg,
                ELayout.spaceLg,
                ELayout.spaceLg,
                0,
              ),
              child: Text(book.book.title, style: EText.sectionTitle),
            ),
            BookPropertiesEditor(book),
            FormatsSection(book),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                ELayout.spaceLg,
                0,
                ELayout.spaceLg,
                ELayout.spaceLg,
              ),
              child: _removeButton(context, ref, book),
            ),
          ],
        ),
      ),
    );
  }

  Widget _removeButton(BuildContext context, WidgetRef ref, LibraryBook book) {
    return ETintedAction.compact(
      title: 'Remove',
      subtitle: 'Delete the book and its history',
      icon: Icons.delete,
      accent: EColors.danger,
      onActivated: () => ConfirmationDialog.show(
        context: context,
        title: 'Remove Book',
        text:
            'Are you sure you want to remove '
            '"${book.book.title}" from your library?',
        actionName: 'remove',
        onConfirm: () => _closeAndRemove(context, ref, book),
      ),
    );
  }

  /// Closes the sheet first: the book page pops itself once the book is gone,
  /// but only while it is the top route.
  Future<void> _closeAndRemove(
    BuildContext context,
    WidgetRef ref,
    LibraryBook book,
  ) async {
    final Future<LibraryRepository> libraryRepositoryFuture = ref.read(
      libraryRepositoryProvider.future,
    );
    Navigator.pop(context);
    final LibraryRepository libraryRepository = await libraryRepositoryFuture;
    await libraryRepository.remove(book);
  }
}
