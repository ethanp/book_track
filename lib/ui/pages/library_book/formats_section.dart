import 'package:books/data_model.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:books/data_model/library_book_format.dart';
import 'package:books/sync/library_providers.dart';
import 'package:books/sync/library_repository.dart';
import 'package:books/ui/common/design.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'add_format_sheet.dart';
import 'edit_format_length_dialog.dart';
import 'format_row.dart';
import 'reassign_events_sheet.dart';

class const FormatsSection(final LibraryBook libraryBook)
    extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final formats = libraryBook.formats;
    if (formats.length == 1) return const SizedBox.shrink();
    return _formatsColumn(context, ref, formats);
  }

  static Future<void> showAddFormat(
    BuildContext context,
    WidgetRef ref,
    LibraryBook libraryBook,
  ) async {
    final existingTypes = libraryBook.formats.map((f) => f.format).toSet();

    final Future<LibraryRepository> libraryRepositoryFuture = ref.read(
      libraryRepositoryProvider.future,
    );
    final addedFormat = await showDialog<(BookFormat, int)?>(
      context: context,
      builder: (context) => AddFormatSheet(existingTypes: existingTypes),
    );

    if (addedFormat == null) return;
    final LibraryRepository libraryRepository = await libraryRepositoryFuture;
    await libraryRepository.formats.addFormat(
      libraryBookId: libraryBook.id,
      format: addedFormat.$1,
      length: addedFormat.$2,
    );
  }

  void _editFormatLength(
    BuildContext context,
    WidgetRef ref,
    LibraryBookFormat format,
  ) {
    EditFormatLengthDialog.show(
      context: context,
      libraryRepositoryFuture: ref.read(libraryRepositoryProvider.future),
      format: format,
    );
  }

  Widget _formatsColumn(
    BuildContext context,
    WidgetRef ref,
    List<LibraryBookFormat> formats,
  ) {
    return Padding(
      padding: const EdgeInsets.all(ELayout.spaceLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Formats', style: EText.sectionTitle),
              IconButton(
                tooltip: 'Add format',
                onPressed: () => showAddFormat(context, ref, libraryBook),
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (formats.isEmpty)
            Text('No formats added', style: AppTextStyles.bodySecondary)
          else
            ...formats.mapL(
              (format) => FormatRow(
                format: format,
                libraryBook: libraryBook,
                onLengthEditActivated: () =>
                    _editFormatLength(context, ref, format),
                onDeleteActivated: () =>
                    _confirmDeleteFormat(context, ref, format),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteFormat(
    BuildContext context,
    WidgetRef ref,
    LibraryBookFormat format,
  ) async {
    final hasEvents = libraryBook.progressForFormat(format).isNotEmpty;

    if (hasEvents) {
      // Need to reassign events first
      final otherFormats = libraryBook.formats.whereL(
        (otherFormat) => otherFormat.id != format.id,
      );
      if (otherFormats.isEmpty) return; // Can't delete last format

      final Future<LibraryRepository> libraryRepositoryFuture = ref.read(
        libraryRepositoryProvider.future,
      );
      final targetFormat = await showDialog<LibraryBookFormat?>(
        context: context,
        builder: (context) =>
            ReassignEventsSheet(format: format, otherFormats: otherFormats),
      );

      if (targetFormat != null) {
        final LibraryRepository libraryRepository =
            await libraryRepositoryFuture;
        await libraryRepository.formats.reassignEvents(
          format.id,
          targetFormat.id,
        );
        await libraryRepository.formats.deleteFormat(format.id);
      }
    } else {
      // No events, just confirm deletion
      final Future<LibraryRepository> libraryRepositoryFuture = ref.read(
        libraryRepositoryProvider.future,
      );
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Delete Format'),
          content: Text('Remove ${format.format.label} from this book?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text('Delete', style: EText.section.danger),
            ),
          ],
        ),
      );

      if (confirmed == true) {
        final LibraryRepository libraryRepository =
            await libraryRepositoryFuture;
        await libraryRepository.formats.deleteFormat(format.id);
      }
    }
  }
}
