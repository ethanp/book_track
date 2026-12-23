import 'package:books/data_model.dart';
import 'package:books/sync/library_providers.dart';
import 'package:books/ui/common/confirmation_dialog.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'book_properties_editor.dart';
import 'formats_section.dart';

/// Author, formats, cover and removal: upkeep that says nothing about where
/// the book is heading, so it stays folded until asked for.
class const BookDetailsDisclosure(final LibraryBook book)
    extends ConsumerStatefulWidget {
  @override
  ConsumerState<BookDetailsDisclosure> createState() =>
      _BookDetailsDisclosureState();
}

class _BookDetailsDisclosureState()
    extends ConsumerState<BookDetailsDisclosure> {
  bool _isOpen = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            ELayout.spaceLg,
            ELayout.spaceMd,
            ELayout.spaceLg,
            0,
          ),
          child: _toggle(),
        ),
        if (_isOpen) ...[
          BookPropertiesEditor(widget.book),
          FormatsSection(widget.book),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: ELayout.spaceLg),
            child: _removeButton(),
          ),
        ],
      ],
    );
  }

  Widget _toggle() {
    return EListRow(
      onActivated: () => setState(() => _isOpen = !_isOpen),
      leading: Text('Author, formats, cover', style: EText.label.medium),
      trailing: Icon(
        _isOpen ? Icons.expand_less : Icons.expand_more,
        color: EColors.textMuted,
        size: 20,
      ),
    );
  }

  Widget _removeButton() {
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
            '"${widget.book.book.title}" from your library?',
        actionName: 'remove',
        onConfirm: _remove,
      ),
    );
  }

  /// The page pops itself once the book is gone from the library.
  Future<void> _remove() async {
    final libraryRepository = await ref.read(libraryRepositoryProvider.future);
    await libraryRepository.remove(widget.book);
  }
}
