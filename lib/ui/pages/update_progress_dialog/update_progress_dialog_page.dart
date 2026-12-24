import 'package:books/data_model.dart';
import 'package:books/ui/common/digit_keypad.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'progress_form.dart';

/// [ProgressForm] in a dialog, for where the form is not already on the page:
/// a swipe in the library, or correcting an earlier log.
class const UpdateProgressDialogPage({
  required final LibraryBook book,
  final ProgressEvent? eventToUpdate,
}) extends StatelessWidget {
  static Future<bool> show(BuildContext context, LibraryBook book) async {
    await showDialog<void>(
      context: context,
      builder: (context) => UpdateProgressDialogPage(book: book),
    );
    return false; // <- This means *don't* remove the book from the ListView.
  }

  static Future<void> update(
    BuildContext context,
    LibraryBook libraryBook,
    ProgressEvent progressEvent,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (context) => UpdateProgressDialogPage(
        book: libraryBook,
        eventToUpdate: progressEvent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      alignment: Alignment.bottomCenter,
      insetPadding: const EdgeInsets.all(ELayout.spaceLg).copyWith(
        bottom: DigitKeypad.heightIn(context) + ProgressForm.gapAboveKeypad,
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: ProgressForm(
            book: book,
            eventToUpdate: eventToUpdate,
            keepsKeypadUp: true,
            onSaved: () => context.pop(),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
