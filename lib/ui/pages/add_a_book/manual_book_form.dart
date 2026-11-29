import 'package:book_track/data_model.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:book_track/riverpods.dart';
import 'package:book_track/sync/library_providers.dart';
import 'package:book_track/ui/common/design.dart';
import 'package:book_track/ui/common/length_input.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class const ManualBookForm({required final VoidCallback onBackActivated})
    extends ConsumerStatefulWidget {
  @override
  ConsumerState<ManualBookForm> createState() => _ManualBookFormState();
}

class _ManualBookFormState() extends ConsumerState<ManualBookForm> {
  final _titleController = TextEditingController();
  final _authorController = TextEditingController();
  final _yearController = TextEditingController();
  late LengthInputController _lengthController;

  BookFormat _selectedFormat = BookFormat.paperback;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _lengthController = LengthInputController.fromAudiobook(isAudiobook: false);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _yearController.dispose();
    _lengthController.dispose();
    super.dispose();
  }

  bool get isAudiobook => _selectedFormat == BookFormat.audiobook;

  bool get canSave =>
      _titleController.text.isNotEmpty && (_lengthController.value ?? 0) > 0;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header(),
          const SizedBox(height: 24),
          textField(
            controller: _titleController,
            label: 'Title',
            placeholder: 'Book title (required)',
          ),
          textField(
            controller: _authorController,
            label: 'Author',
            placeholder: 'Author name',
          ),
          textField(
            controller: _yearController,
            label: 'Year Published',
            placeholder: 'e.g. 2024',
            keyboardType: TextInputType.number,
          ),
          formatSelector(),
          lengthField(),
          const SizedBox(height: 32),
          saveButton(),
        ],
      ),
    );
  }

  Widget header() {
    return Row(
      children: [
        IconButton(
          onPressed: widget.onBackActivated,
          icon: const Icon(Icons.arrow_back),
        ),
        Expanded(
          child: Text(
            'Add book manually',
            style: EText.sectionTitle,
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(width: 44),
      ],
    );
  }

  Widget textField({
    required TextEditingController controller,
    required String label,
    required String placeholder,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.h4),
          const SizedBox(height: 4),
          TextField(
            controller: controller,
            keyboardType: keyboardType,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: placeholder,
              filled: true,
              fillColor: EColors.surfaceInset,
              contentPadding: const EdgeInsets.all(ELayout.spaceMd),
              border: OutlineInputBorder(
                borderRadius: ELayout.borderRadiusSm,
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget formatSelector() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Format', style: AppTextStyles.h4),
          const SizedBox(height: 8),
          Row(children: BookFormat.values.mapL(formatButton)),
        ],
      ),
    );
  }

  Widget formatButton(BookFormat format) {
    final isSelected = _selectedFormat == format;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: FilledButton(
          onPressed: () => selectFormat(format),
          style: FilledButton.styleFrom(
            backgroundColor: isSelected ? format.color : EColors.surfaceRaised,
            foregroundColor: isSelected
                ? EColors.textPrimary
                : EColors.textPrimary,
            padding: const EdgeInsets.symmetric(vertical: 8),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            format.label,
            style: AppTextStyles.caption.copyWith(
              color: isSelected ? EColors.textPrimary : EColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }

  void selectFormat(BookFormat format) {
    if (format == _selectedFormat) return;
    setState(() {
      _selectedFormat = format;
      _lengthController.dispose();
      _lengthController = LengthInputController.fromAudiobook(
        isAudiobook: isAudiobook,
      );
    });
  }

  Widget lengthField() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isAudiobook ? 'Length (h:mm)' : 'Pages',
            style: AppTextStyles.h4,
          ),
          const SizedBox(height: 4),
          LengthInput(
            controller: _lengthController,
            showLabel: !isAudiobook,
            onChanged: () => setState(() {}),
          ),
        ],
      ),
    );
  }

  Widget saveButton() {
    return FilledButton(
      onPressed: canSave && !_saving ? save : null,
      child: _saving
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: EColors.textPrimary,
              ),
            )
          : const Text('Add to Library'),
    );
  }

  Future<void> save() async {
    setState(() => _saving = true);
    try {
      final year = int.tryParse(_yearController.text);
      final libraryRepository = await ref.read(
        libraryRepositoryProvider.future,
      );
      await libraryRepository.addManualBook(
        title: _titleController.text.trim(),
        author: _authorController.text.trim().nullIfEmpty,
        yearPublished: year,
        format: _selectedFormat,
        length: _lengthController.value!,
      );
      if (mounted) {
        ref.invalidate(userLibraryProvider);
        context.popUntilFirst();
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

extension on String {
  String? get nullIfEmpty => isEmpty ? null : this;
}
