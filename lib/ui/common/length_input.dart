import 'dart:math' as math;

import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';

/// Input mode for length/progress entry.
enum LengthInputMode() {
  audiobook,
  pages,
  percent,
}

/// Controller for length/duration input that handles audiobook (hours:minutes),
/// page-based, and percent input. Manages text controllers, focus nodes, and parsing.
class LengthInputController({
  required final LengthInputMode mode,
  int? initialValue,
}) {
  this {
    if (initialValue != null && initialValue > 0) {
      setMinutes(initialValue);
    }
  }

  /// Convenience constructor for simple audiobook/pages forms.
  new fromAudiobook({required bool isAudiobook, int? initialValue})
    : this(
        mode: isAudiobook ? LengthInputMode.audiobook : LengthInputMode.pages,
        initialValue: initialValue,
      );

  bool get isAudiobook => mode == LengthInputMode.audiobook;
  bool get isPages => mode == LengthInputMode.pages;
  bool get isPercent => mode == LengthInputMode.percent;

  final _hoursController = TextEditingController();
  final _minutesController = TextEditingController();
  final _pagesController = TextEditingController();
  final _percentController = TextEditingController();

  final _hoursFocus = FocusNode();
  final _minutesFocus = FocusNode();
  final _pagesFocus = FocusNode();
  final _percentFocus = FocusNode();

  TextEditingController get hoursController => _hoursController;
  TextEditingController get minutesController => _minutesController;
  TextEditingController get pagesController => _pagesController;
  TextEditingController get percentController => _percentController;

  FocusNode get hoursFocus => _hoursFocus;
  FocusNode get minutesFocus => _minutesFocus;
  FocusNode get pagesFocus => _pagesFocus;
  FocusNode get percentFocus => _percentFocus;

  static const _hoursDigits = 3;
  static const _minutesDigits = 2;
  static const _pagesDigits = 4;
  static const _percentDigits = 3;

  /// This mode's fields, in the order they are filled in.
  late final List<_DigitField> _fields = switch (mode) {
    LengthInputMode.audiobook => [
      _DigitField(_hoursController, _hoursFocus, _hoursDigits),
      _DigitField(_minutesController, _minutesFocus, _minutesDigits),
    ],
    LengthInputMode.pages => [
      _DigitField(_pagesController, _pagesFocus, _pagesDigits),
    ],
    LengthInputMode.percent => [
      _DigitField(_percentController, _percentFocus, _percentDigits),
    ],
  };

  /// The field the keypad last typed in, until the keypad leaves it.
  _DigitField? _fieldBeingTyped;

  void unfocus() {
    _fieldBeingTyped = null;
    for (final _DigitField field in _fields) {
      field.focus.unfocus();
    }
  }

  void focusFirstField() => _fields.first.focusToTypeOver();

  /// Fires when another field, or none, gets the focus.
  late final Listenable focusChanges = Listenable.merge([
    for (final _DigitField field in _fields) field.focus,
  ]);

  /// The first field when none is focused.
  int get _focusedIndex =>
      math.max(0, _fields.indexWhere((field) => field.focus.hasFocus));

  bool get hasNextField => _focusedIndex < _fields.length - 1;

  /// Goes to the field after the focused one; only while [hasNextField]. What is
  /// there is selected, as the next digit replaces it.
  void focusNextField() {
    _fieldBeingTyped = null;
    _fields[_focusedIndex + 1].focusToTypeOver();
  }

  /// Types into the focused field, or the first one when none is focused, as a
  /// key on an in-app keypad. The first digit after coming to a field replaces
  /// its number. A digit that does not fit is ignored.
  void typeDigit(int digit) {
    final _DigitField field = _focusedOrFirstField();
    final String typedSoFar = field == _fieldBeingTyped ? field.text.text : '';
    if (typedSoFar.length == field.maxDigits) return;
    _fieldBeingTyped = field;
    field.showTyped('$typedSoFar$digit');
  }

  /// Deletes the last digit of the focused field, or all of it while it is
  /// selected. In an empty field, goes back to the end of the one before.
  void backspace() {
    final int fieldIndex = _focusedIndex;
    _DigitField field = _focusedOrFirstField();
    if (field.text.text.isEmpty) {
      if (fieldIndex == 0) return;
      field = _fields[fieldIndex - 1]..focus.requestFocus();
      _fieldBeingTyped = field;
      field.showTyped(field.text.text);
      return;
    }
    _fieldBeingTyped = field;
    final TextSelection selection = field.text.selection;
    final bool isSelected = selection.isValid && !selection.isCollapsed;
    field.showTyped(
      isSelected
          ? ''
          : field.text.text.substring(0, field.text.text.length - 1),
    );
  }

  _DigitField _focusedOrFirstField() {
    final _DigitField field = _fields[_focusedIndex];
    if (!field.focus.hasFocus) field.focusToTypeOver();
    return field;
  }

  /// Sets the audiobook value (total minutes) by splitting into hours:minutes.
  void setMinutes(int totalMinutes) {
    _hoursController.text = totalMinutes.hours.toString();
    _minutesController.text = totalMinutes.minutes.toString();
  }

  /// Sets the pages or percent value.
  void setPages(int pages) => _pagesController.text = pages.toString();
  void setPercent(int percent) => _percentController.text = percent.toString();

  void clear() {
    _hoursController.clear();
    _minutesController.clear();
    _pagesController.clear();
    _percentController.clear();
  }

  /// Parses input to total value based on mode.
  /// Returns null if input is invalid or empty.
  int? get value {
    switch (mode) {
      case LengthInputMode.audiobook:
        final hours = int.tryParse(_hoursController.text) ?? 0;
        final minutes = int.tryParse(_minutesController.text) ?? 0;
        final total = hours * 60 + minutes;
        return total > 0 ? total : null;
      case LengthInputMode.pages:
        return int.tryParse(_pagesController.text);
      case LengthInputMode.percent:
        return int.tryParse(_percentController.text);
    }
  }

  /// Returns the first empty field's focus node for Fill button behavior.
  /// Returns null if all fields are filled.
  FocusNode? get firstEmptyField {
    switch (mode) {
      case LengthInputMode.audiobook:
        if (_hoursController.text.isEmpty) return _hoursFocus;
        if (_minutesController.text.isEmpty) return _minutesFocus;
        return null;
      case LengthInputMode.pages:
        if (_pagesController.text.isEmpty) return _pagesFocus;
        return null;
      case LengthInputMode.percent:
        if (_percentController.text.isEmpty) return _percentFocus;
        return null;
    }
  }

  bool get hasEmptyField => firstEmptyField != null;

  /// Handles Fill/Submit button logic: focuses empty field if any, else calls [onLengthSubmitted].
  void fillOrSubmit(VoidCallback onLengthSubmitted) {
    if (hasEmptyField) {
      firstEmptyField?.requestFocus();
    } else {
      onLengthSubmitted();
    }
  }

  /// Returns "Fill" if there's an empty field, otherwise "Save".
  String get saveLabel => hasEmptyField ? 'Fill' : 'Save';

  /// Standard Cancel/Save dialog actions for length input forms.
  List<Widget> dialogActions(
    BuildContext context,
    VoidCallback onLengthSubmitted,
  ) => [
    TextButton(
      onPressed: () => Navigator.pop(context),
      child: const Text('Cancel'),
    ),
    TextButton(
      onPressed: () => fillOrSubmit(onLengthSubmitted),
      child: Text(saveLabel),
    ),
  ];

  void dispose() {
    _hoursController.dispose();
    _minutesController.dispose();
    _pagesController.dispose();
    _percentController.dispose();
    _hoursFocus.dispose();
    _minutesFocus.dispose();
    _pagesFocus.dispose();
    _percentFocus.dispose();
  }
}

/// One number box of a [LengthInputController].
class const _DigitField(
  final TextEditingController text,
  final FocusNode focus,
  final int maxDigits,
) {
  void focusToTypeOver() {
    focus.requestFocus();
    text.selection = TextSelection(
      baseOffset: 0,
      extentOffset: text.text.length,
    );
  }

  void showTyped(String digits) => text.value = TextEditingValue(
    text: digits,
    selection: TextSelection.collapsed(offset: digits.length),
  );
}

/// Widget that renders length/duration input based on controller's mode.
/// Shows hours:minutes for audiobooks, pages field, or percent field.
class const LengthInput({
  required final LengthInputController controller,
  final bool autofocus = false,
  final bool showLabel = true,
  final VoidCallback? onChanged,

  /// Keeps the system keyboard away, for a form that shows its own keypad.
  final bool hidesSystemKeyboard = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return switch (controller.mode) {
      LengthInputMode.audiobook => _audiobookInput(),
      LengthInputMode.pages => _pagesInput(),
      LengthInputMode.percent => _percentInput(),
    };
  }

  Widget _audiobookInput() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _digitField(
          controller: controller.hoursController,
          focusNode: controller.hoursFocus,
          digitCount: LengthInputController._hoursDigits,
          suffix: 'hrs',
          autofocus: autofocus,
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: Text(':'),
        ),
        _digitField(
          controller: controller.minutesController,
          focusNode: controller.minutesFocus,
          digitCount: LengthInputController._minutesDigits,
          suffix: 'min',
        ),
      ],
    );
  }

  Widget _pagesInput() {
    return _digitField(
      controller: controller.pagesController,
      focusNode: controller.pagesFocus,
      digitCount: LengthInputController._pagesDigits,
      suffix: 'pages',
      autofocus: autofocus,
      showSuffix: showLabel,
    );
  }

  Widget _percentInput() {
    return _digitField(
      controller: controller.percentController,
      focusNode: controller.percentFocus,
      digitCount: LengthInputController._percentDigits,
      suffix: '%',
      autofocus: autofocus,
      showSuffix: showLabel,
    );
  }

  Widget _digitField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required int digitCount,
    required String suffix,
    bool autofocus = false,
    bool showSuffix = true,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ETextField(
          digitCount: digitCount,
          controller: controller,
          focusNode: focusNode,
          autofocus: autofocus,
          keyboardType: hidesSystemKeyboard
              ? TextInputType.none
              : TextInputType.number,
          textAlign: TextAlign.center,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: (_) => onChanged?.call(),
        ),
        if (showSuffix) ...[const SizedBox(width: 8), Text(suffix)],
      ],
    );
  }
}
