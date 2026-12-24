import 'dart:math' as math;

import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Digits three wide and four high. Beside 0 are backspace and, on the right,
/// one key that goes to the next field while there is one, and then submits.
/// Takes the place of the system number pad, which cannot do either of those.
///
/// Its keys never take focus, so the field being typed in keeps it.
class const DigitKeypad({
  required final ValueChanged<int> onDigitTyped,
  required final VoidCallback onBackspaced,

  /// Null in the last field, where the submit key takes its place.
  required final VoidCallback? onNextFieldRequested,
  required final String submitLabel,

  /// Null while there is nothing to submit.
  required final VoidCallback? onSubmitted,
}) extends StatelessWidget {
  static const _keyGap = ELayout.spaceSm;

  /// The bottom half of the screen: easy to tap, and always the same size.
  static double heightIn(BuildContext context) =>
      MediaQuery.sizeOf(context).height / 2;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: EColors.surface,
      child: SizedBox(
        height: heightIn(context),
        child: Padding(
          // Not SafeArea: its inset includes the tab bar, which this covers.
          padding: const EdgeInsets.all(ELayout.spaceLg).copyWith(
            bottom: math.max(
              ELayout.spaceLg,
              MediaQuery.viewPaddingOf(context).bottom,
            ),
          ),
          child: Column(
            spacing: _keyGap,
            children: [
              for (final firstDigit in const [1, 4, 7])
                _keyRow([
                  for (var column = 0; column < 3; column++)
                    _digitKey(firstDigit + column),
                ]),
              _keyRow([
                _backspaceKey(),
                _digitKey(0),
                onNextFieldRequested == null ? _submitKey() : _nextFieldKey(),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _keyRow(List<Widget> keys) => Expanded(
    child: Row(
      spacing: _keyGap,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [for (final Widget key in keys) Expanded(child: key)],
    ),
  );

  Widget _digitKey(int digit) => _key(
    onActivated: () => onDigitTyped(digit),
    color: EColors.surfaceRaised,
    child: Text('$digit', style: EText.headline.medium),
  );

  Widget _backspaceKey() => _key(
    onActivated: onBackspaced,
    color: EColors.surfaceInset,
    child: const Icon(
      Icons.backspace_outlined,
      color: EColors.textSecondary,
      semanticLabel: 'Backspace',
    ),
  );

  Widget _nextFieldKey() => _key(
    onActivated: onNextFieldRequested,
    color: EColors.surfaceInset,
    child: const Icon(
      Icons.keyboard_tab,
      color: EColors.textSecondary,
      semanticLabel: 'Next field',
    ),
  );

  Widget _submitKey() => _key(
    onActivated: onSubmitted,
    color: onSubmitted == null ? EColors.surfaceInset : EColors.accent,
    child: Text(
      submitLabel,
      style: EText.label.large.withColor(
        onSubmitted == null ? EColors.textMuted : EColors.textPrimary,
      ),
    ),
  );

  Widget _key({
    required VoidCallback? onActivated,
    required Color color,
    required Widget child,
  }) {
    return Material(
      color: color,
      borderRadius: ELayout.borderRadiusMd,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        canRequestFocus: false,
        onTap: onActivated == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onActivated();
              },
        child: Center(child: child),
      ),
    );
  }
}
