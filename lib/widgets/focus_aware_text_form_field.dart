import 'package:material_ui/material_ui.dart';

const _validationErrorColor = Color(0xFFB94A48);
const _validationSuccessColor = Color(0xFF248A55);

/// Text form field whose placeholder disappears while the field has focus.
class FocusAwareTextFormField extends StatefulWidget {
  const FocusAwareTextFormField({
    super.key,
    required this.label,
    required this.controller,
    required this.decoration,
    this.validator,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.obscureText = false,
    this.enabled = true,
    this.autofocus = false,
  });

  final String label;
  final TextEditingController controller;
  final InputDecoration decoration;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final bool obscureText;
  final bool enabled;
  final bool autofocus;

  @override
  State<FocusAwareTextFormField> createState() =>
      _FocusAwareTextFormFieldState();
}

class _FocusAwareTextFormFieldState extends State<FocusAwareTextFormField> {
  final FocusNode _focusNode = FocusNode();
  bool _hasValidationResult = false;
  String? _lastValidationError;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
    widget.controller.addListener(_handleControllerChange);
  }

  @override
  void didUpdateWidget(covariant FocusAwareTextFormField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleControllerChange);
      widget.controller.addListener(_handleControllerChange);
      _hasValidationResult = false;
      _lastValidationError = null;
    }
    if (oldWidget.validator != widget.validator) {
      _hasValidationResult = false;
      _lastValidationError = null;
    }
  }

  void _handleControllerChange() {
    if (!_hasValidationResult) return;
    if (_lastValidationError == null) {
      _hasValidationResult = false;
      if (mounted) setState(() {});
    }
  }

  void _handleFocusChange() {
    if (mounted) setState(() {});
  }

  String? _validate(String? value) {
    final error = widget.validator?.call(value);
    final resultChanged =
        !_hasValidationResult || _lastValidationError != error;
    _hasValidationResult = widget.validator != null;
    _lastValidationError = error;
    if (widget.validator != null && resultChanged) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
    return error;
  }

  InputBorder _borderWithSide(InputBorder? border, BorderSide side) {
    if (border is OutlineInputBorder) {
      return border.copyWith(borderSide: side);
    }
    if (border is UnderlineInputBorder) {
      return border.copyWith(borderSide: side);
    }
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: side,
    );
  }

  Widget? _statusSuffix({required bool hasError, required bool isValid}) {
    final existingSuffix = widget.decoration.suffixIcon;
    if (!hasError && !isValid) return existingSuffix;

    final statusIcon = hasError
        ? const Icon(Icons.error, color: _validationErrorColor, size: 19)
        : const Icon(Icons.check_circle, color: _validationSuccessColor, size: 19);
    final statusDescription = hasError ? 'Invalid input' : 'Valid input';

    return Semantics(
      label: statusDescription,
      child: Padding(
        padding: const EdgeInsets.only(right: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (existingSuffix != null) ...[
              existingSuffix,
              const SizedBox(width: 4),
            ],
            statusIcon,
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    widget.controller.removeListener(_handleControllerChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasError = _hasValidationResult && _lastValidationError != null;
    final isValid = _hasValidationResult &&
        _lastValidationError == null &&
        widget.controller.text.isNotEmpty;
    final baseBorder = widget.decoration.enabledBorder ??
        widget.decoration.border ??
        Theme.of(context).inputDecorationTheme.border;
    final focusBorder = widget.decoration.focusedBorder ?? baseBorder;
    const errorSide = BorderSide(color: _validationErrorColor, width: 1);
    const successSide = BorderSide(color: _validationSuccessColor, width: 1);

    return Semantics(
      label: widget.label,
      textField: true,
      child: TextFormField(
        controller: widget.controller,
        focusNode: _focusNode,
        keyboardType: widget.keyboardType,
        textCapitalization: widget.textCapitalization,
        obscureText: widget.obscureText,
        enabled: widget.enabled,
        autofocus: widget.autofocus,
        decoration: widget.decoration.copyWith(
          hintText: _focusNode.hasFocus ? null : widget.label,
          floatingLabelBehavior: FloatingLabelBehavior.never,
          errorStyle: const TextStyle(
            color: _validationErrorColor,
            fontSize: 12,
            height: 1.25,
          ),
          enabledBorder: isValid
              ? _borderWithSide(baseBorder, successSide)
              : widget.decoration.enabledBorder,
          focusedBorder: isValid
              ? _borderWithSide(focusBorder, successSide)
              : widget.decoration.focusedBorder,
          errorBorder: _borderWithSide(
            widget.decoration.errorBorder ?? baseBorder,
            errorSide,
          ),
          focusedErrorBorder: _borderWithSide(
            widget.decoration.focusedErrorBorder ??
                widget.decoration.errorBorder ??
                focusBorder,
            errorSide,
          ),
          suffixIcon: _statusSuffix(hasError: hasError, isValid: isValid),
        ),
        validator: widget.validator == null ? null : _validate,
      ),
    );
  }
}
