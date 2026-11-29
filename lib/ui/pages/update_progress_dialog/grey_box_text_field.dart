import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class const GreyBoxTextField({
  required final void Function(String) textChanged,
  final String? initialValue,
}) extends ConsumerStatefulWidget {
  @override
  ConsumerState createState() => _GreyBoxTextFieldState();
}

class _GreyBoxTextFieldState() extends ConsumerState<GreyBoxTextField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue,
  );
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    // Add a listener to trigger a rebuild when the focus state changes
    // to update the fillColor.
    _focusNode.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(ELayout.spaceLg),
      child: TextField(
        focusNode: _focusNode,
        enableSuggestions: false,
        controller: _controller,
        onChanged: widget.textChanged,
        decoration: InputDecoration(
          hintText: 'Enter progress here',
          filled: true,
          fillColor: _focusNode.hasFocus
              ? EColors.surfaceRaised
              : EColors.surfaceInset,
          contentPadding: const EdgeInsets.all(ELayout.spaceMd),
          border: OutlineInputBorder(
            borderRadius: ELayout.borderRadiusSm,
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: ELayout.borderRadiusSm,
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: ELayout.borderRadiusSm,
            borderSide: const BorderSide(
              color: EColors.textSecondary,
              width: 1.5,
            ),
          ),
        ),
      ),
    );
  }
}
