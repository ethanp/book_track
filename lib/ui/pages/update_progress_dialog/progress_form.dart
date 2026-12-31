import 'package:books/data_model.dart';
import 'package:books/data_model/library_book_format.dart';
import 'package:books/sync/library_providers.dart';
import 'package:books/sync/library_repository.dart';
import 'package:books/ui/common/digit_keypad.dart';
import 'package:books/ui/common/length_input.dart';
import 'package:books/ui/common/progress_event_date_caption.dart';
import 'package:clock/clock.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'update_format_selector.dart';

const _log = ELogger('ProgressForm');

/// Logs how far [book] has been read, or corrects [eventToUpdate]. Focusing a
/// field brings up a keypad over the bottom of the screen, whose last key
/// submits.
/// After a new log the form empties itself, ready for the next one.
///
/// A new log is timed when it is submitted, unless another time was picked.
class const ProgressForm({
  required final LibraryBook book,
  final ProgressEvent? eventToUpdate,

  /// Starts out typing, with the keypad always there right below the form, for a
  /// dialog that is only this form: the keypad has its one submit key.
  final bool keepsKeypadUp = false,
  final VoidCallback? onSaved,

  /// Called with whether the keypad is now up, so that a scrolling page can make
  /// room below its content for the form to scroll clear of it.
  final ValueChanged<bool>? onKeypadToggled,
}) extends ConsumerStatefulWidget {
  /// Between the panel and the keypad, once typing starts.
  static const gapAboveKeypad = ELayout.spaceLg;

  @override
  ConsumerState<ProgressForm> createState() => _ProgressFormState();
}

class _ProgressFormState() extends ConsumerState<ProgressForm> {
  late final _FieldControllers _fieldControllers = _FieldControllers(
    widget.eventToUpdate,
  );
  late String? _pickedFormatId = widget.eventToUpdate?.formatId;
  late ProgressEventFormat? _pickedUnit = widget.eventToUpdate?.format;
  late DateTime? _pickedTimestamp = widget.eventToUpdate?.end;
  bool _isSaving = false;
  final _keypad = OverlayPortalController();

  /// Null only when the book has no formats.
  LibraryBookFormat? get _format {
    final String? pickedId = _pickedFormatId;
    return (pickedId == null ? null : widget.book.formatById(pickedId)) ??
        widget.book.lastUsedFormat ??
        widget.book.primaryFormat ??
        widget.book.formats.firstOrNull;
  }

  ProgressEventFormat _unitFor(LibraryBookFormat format) {
    final ProgressEventFormat? unit = _pickedUnit ?? _lastUsedUnit;
    if (unit == ProgressEventFormat.percent ||
        unit == format.lengthProgressFormat) {
      return unit!;
    }
    return format.defaultProgressFormat;
  }

  /// The 0 logged when a book is added is not a unit choice, so it does not
  /// count as last used.
  ProgressEventFormat? get _lastUsedUnit => widget.book.progressHistory.reversed
      .where((event) => event.progress > 0)
      .firstOrNull
      ?.format;

  void _showKeypadWhileTyping(bool isTyping) {
    if (widget.keepsKeypadUp) return;
    isTyping ? _keypad.show() : _keypad.hide();
    widget.onKeypadToggled?.call(isTyping);
    if (isTyping) {
      // The room the page makes for the keypad is there from the next frame.
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollOntoKeypad());
    }
  }

  /// Scrolls the page so that the form sits just above the keypad.
  void _scrollOntoKeypad() {
    if (!mounted) return;
    final ScrollPosition? page = Scrollable.maybeOf(context)?.position;
    if (page == null) return;
    final form = context.findRenderObject()! as RenderBox;
    final double formBottom =
        form.localToGlobal(Offset(0, form.size.height)).dy +
        ProgressForm.gapAboveKeypad;
    final double keypadTop =
        MediaQuery.sizeOf(context).height - DigitKeypad.heightIn(context);
    page.animateTo(
      (page.pixels + formBottom - keypadTop).clamp(
        page.minScrollExtent,
        page.maxScrollExtent,
      ),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _fieldControllers.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final LibraryBookFormat? format = _format;
    if (format == null) {
      return const Text('Add a format to this book to log progress.');
    }
    final ProgressEventFormat unit = _unitFor(format);
    if (widget.keepsKeypadUp) return _panelOnKeypad(format, unit);
    return TapRegion(
      groupId: this,
      onTapOutside: (_) => _fieldControllers.unfocus(),
      child: OverlayPortal(
        controller: _keypad,
        // The root overlay, to cover the tab bar as a system keyboard would.
        overlayLocation: OverlayChildLocation.rootOverlay,
        overlayChildBuilder: (_) => Align(
          alignment: Alignment.bottomCenter,
          child: TapRegion(groupId: this, child: _digitKeypad(format, unit)),
        ),
        child: _panel(format, unit),
      ),
    );
  }

  Widget _panelOnKeypad(LibraryBookFormat format, ProgressEventFormat unit) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: ELayout.spaceLg),
            child: Material(
              // The outlined panel has no fill, so back it with the page's
              // color to look as it does on the page.
              color: EColors.background,
              borderRadius: ELayout.borderRadius(ESurface.outlineRadius),
              child: _panel(format, unit),
            ),
          ),
        ),
        const SizedBox(height: ProgressForm.gapAboveKeypad),
        _digitKeypad(format, unit),
      ],
    );
  }

  Widget _panel(LibraryBookFormat format, ProgressEventFormat unit) {
    return ESurface(
      kind: ESurfaceKind.panel,
      padding: const EdgeInsets.all(ELayout.spaceLg),
      selectable: false,
      child: _fields(format, unit),
    );
  }

  Widget _fields(LibraryBookFormat format, ProgressEventFormat unit) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _spreadRow([
          Text(
            widget.eventToUpdate == null ? 'Log progress' : 'Edit log',
            style: EText.cardTitle,
          ),
          UpdateFormatSelector(
            currentlySelectedFormat: unit,
            onSelected: _switchUnit,
            bookFormat: format,
          ),
        ]),
        if (widget.book.formats.length > 1) ...[
          ELayout.vSpace.md,
          _formatPicker(format),
        ],
        ELayout.vSpace.md,
        _spreadRow([
          Focus(
            canRequestFocus: false,
            skipTraversal: true,
            onFocusChange: _showKeypadWhileTyping,
            child: LengthInput(
              controller: _fieldControllers.forFormat(unit),
              autofocus: widget.keepsKeypadUp,
              hidesSystemKeyboard: true,
              onChanged: () => setState(() {}),
            ),
          ),
          _timestampButton(),
        ]),
      ],
    );
  }

  Widget _digitKeypad(LibraryBookFormat format, ProgressEventFormat unit) {
    final LengthInputController input = _fieldControllers.forFormat(unit);
    final int? position = input.value;
    return ListenableBuilder(
      listenable: input.focusChanges,
      builder: (_, _) => DigitKeypad(
        onDigitTyped: (digit) => setState(() => input.typeDigit(digit)),
        onBackspaced: () => setState(input.backspace),
        onNextFieldRequested: input.hasNextField ? input.focusNextField : null,
        submitLabel: widget.eventToUpdate == null ? 'Log' : 'Save',
        onSubmitted: position == null || _isSaving
            ? null
            : () => _save(format, unit, position),
      ),
    );
  }

  /// Ends of one row, or two lines when there is no room for both.
  Widget _spreadRow(List<Widget> children) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: ELayout.spaceSm,
    runSpacing: ELayout.spaceXs,
    children: children,
  );

  /// Keeps the keypad up when it already was, now typing in the new unit.
  void _switchUnit(ProgressEventFormat unit) {
    final bool wasTyping = widget.keepsKeypadUp || _keypad.isShowing;
    setState(() => _pickedUnit = unit);
    if (wasTyping) _fieldControllers.forFormat(unit).focusFirstField();
  }

  Widget _formatPicker(LibraryBookFormat selectedFormat) {
    return SegmentedButton<String>(
      showSelectedIcon: false,
      style: UpdateFormatSelector.segmentStyle,
      selected: {selectedFormat.id},
      segments: widget.book.formats.mapL(
        (format) => ButtonSegment(
          value: format.id,
          label: Text(format.format.label, style: EText.label.small.primary),
        ),
      ),
      onSelectionChanged: (selection) => _switchFormat(selection.first),
    );
  }

  /// Starts the new format's input at the same place in the book.
  void _switchFormat(String formatId) {
    final LibraryBookFormat? format = widget.book.formatById(formatId);
    if (format == null) {
      _log.error('Format not found for ID: $formatId');
      return;
    }
    setState(() {
      _pickedFormatId = format.id;
      _pickedUnit = format.defaultProgressFormat;
      final int? samePosition = widget.book.suggestPositionIn(format);
      if (samePosition == null) return;
      _fieldControllers.fill(format.lengthProgressFormat, samePosition);
    });
  }

  Widget _timestampButton() {
    return TextButton(
      onPressed: _pickTimestamp,
      style: TextButton.styleFrom(
        padding: EdgeInsets.zero,
        minimumSize: const Size(0, 36),
      ),
      child: Text(
        _pickedTimestamp?.slashMonthDayYearOverTime ?? 'Now',
        textAlign: TextAlign.end,
      ),
    );
  }

  Future<void> _pickTimestamp() async {
    final DateTime now = clock.now();
    final DateTime initialTimestamp = _pickedTimestamp ?? now;
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: initialTimestamp,
      firstDate: now.copyWith(year: now.year - 20),
      lastDate: now.shiftedByDays(12),
    );
    if (pickedDate == null || !mounted) return;
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialTimestamp),
    );
    if (pickedTime == null || !mounted) return;
    setState(() {
      _pickedTimestamp = pickedDate.copyWith(
        hour: pickedTime.hour,
        minute: pickedTime.minute,
      );
    });
  }

  Future<void> _save(
    LibraryBookFormat format,
    ProgressEventFormat unit,
    int position,
  ) async {
    setState(() => _isSaving = true);
    try {
      final LibraryRepository library = await ref.read(
        libraryRepositoryProvider.future,
      );
      final ProgressEvent? eventToUpdate = widget.eventToUpdate;
      if (eventToUpdate == null) {
        await library.progress.addProgressEvent(
          libraryBookId: widget.book.id,
          formatId: format.id,
          newValue: position,
          format: unit,
          end: _pickedTimestamp,
        );
      } else {
        await library.progress.updateProgressEvent(
          preexistingEvent: eventToUpdate,
          updatedValue: position,
          format: unit,
          formatId: format.id,
          end: _pickedTimestamp ?? eventToUpdate.end,
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
    if (!mounted) return;
    if (widget.eventToUpdate == null) _emptyForNextLog();
    widget.onSaved?.call();
  }

  void _emptyForNextLog() {
    _fieldControllers.unfocus();
    setState(() {
      _fieldControllers.clear();
      _pickedTimestamp = null;
    });
  }
}

/// One input per unit, so switching units keeps what was typed in each.
class _FieldControllers(ProgressEvent? eventToUpdate) {
  this {
    if (eventToUpdate == null) return;
    fill(eventToUpdate.format, eventToUpdate.progress);
  }

  final _minutes = LengthInputController(mode: LengthInputMode.audiobook);
  final _pages = LengthInputController(mode: LengthInputMode.pages);
  final _percent = LengthInputController(mode: LengthInputMode.percent);

  LengthInputController forFormat(ProgressEventFormat format) =>
      switch (format) {
        ProgressEventFormat.minutes => _minutes,
        ProgressEventFormat.pageNum => _pages,
        ProgressEventFormat.percent => _percent,
      };

  void fill(ProgressEventFormat format, int progress) {
    switch (format) {
      case ProgressEventFormat.minutes:
        _minutes.setMinutes(progress);
      case ProgressEventFormat.pageNum:
        _pages.setPages(progress);
      case ProgressEventFormat.percent:
        _percent.setPercent(progress);
    }
  }

  void clear() {
    _minutes.clear();
    _pages.clear();
    _percent.clear();
  }

  void unfocus() {
    _minutes.unfocus();
    _pages.unfocus();
    _percent.unfocus();
  }

  void dispose() {
    _minutes.dispose();
    _pages.dispose();
    _percent.dispose();
  }
}
