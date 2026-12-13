import 'package:ethan_ui/ethan_ui.dart';
import 'package:books/data_model/library_book_format.dart';
import 'package:books/sync/library_repository.dart';
import 'package:books/ui/common/length_input.dart';
import 'package:material_ui/material_ui.dart';

class const EditFormatLengthDialog({required final LibraryBookFormat format})
    extends StatefulWidget {
  static Future<void> show({
    required BuildContext context,
    required Future<LibraryRepository> libraryRepositoryFuture,
    required LibraryBookFormat format,
  }) async {
    final int? length = await showDialog<int>(
      context: context,
      builder: (context) => EditFormatLengthDialog(format: format),
    );
    if (length == null) return;
    final LibraryRepository libraryRepository = await libraryRepositoryFuture;
    await libraryRepository.formats.updateLength(format.id, length);
  }

  @override
  State<EditFormatLengthDialog> createState() => _EditFormatLengthDialogState();
}

class _EditFormatLengthDialogState() extends State<EditFormatLengthDialog> {
  late final LengthInputController _controller;

  @override
  void initState() {
    super.initState();
    _controller = LengthInputController.fromAudiobook(
      isAudiobook: widget.format.isAudiobook,
      initialValue: widget.format.length,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submitEditedLength() {
    final int? length = _controller.value;
    if (length != null && length > 0) {
      Navigator.pop(context, length);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Edit ${widget.format.format.label} length'),
      content: Padding(
        padding: const EdgeInsets.only(top: ELayout.spaceLg),
        child: LengthInput(
          controller: _controller,
          onChanged: () => setState(() {}),
        ),
      ),
      actions: _controller.dialogActions(context, _submitEditedLength),
    );
  }
}
