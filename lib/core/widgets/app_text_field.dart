import 'package:flutter/material.dart';

/// Outlined text field used on every form of the app
///
/// Stateful only because a password field keeps its own "visible / hidden"
/// state, which is toggled with setState()
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.isPassword = false,
    this.showVisibilityToggle = true,
    this.helperText,
    this.suffixIcon,
    this.prefixIcon,
    this.onChanged,
    this.validator,
    this.enabled = true,
    this.onFieldSubmitted,
    this.autovalidateMode,
    this.textCapitalization = TextCapitalization.none,
    this.errorText,
  });

  final String label;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final bool isPassword;

  /// Shows the eye icon for password fields
  final bool showVisibilityToggle;
  final String? helperText;

  /// Custom trailing widget; replaces the eye icon when provided
  final Widget? suffixIcon;
  final Widget? prefixIcon;
  final ValueChanged<String>? onChanged;
  final String? Function(String?)? validator;
  final bool enabled;
  final ValueChanged<String>? onFieldSubmitted;
  final AutovalidateMode? autovalidateMode;
  final TextCapitalization textCapitalization;
  final String? errorText;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _obscured = true;

  Widget? _buildSuffix() {
    if (widget.suffixIcon != null) return widget.suffixIcon;
    if (!widget.isPassword || !widget.showVisibilityToggle) return null;
    return IconButton(
      tooltip: _obscured ? 'Показати пароль' : 'Сховати пароль',
      icon: Icon(
        _obscured ? Icons.visibility_off_outlined : Icons.visibility_outlined,
      ),
      onPressed: () => setState(() => _obscured = !_obscured),
    );
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      enabled: widget.enabled,
      keyboardType: widget.isPassword
          ? TextInputType.visiblePassword
          : widget.keyboardType,
      textInputAction: widget.textInputAction,
      obscureText: widget.isPassword && _obscured,
      enableSuggestions: !widget.isPassword,
      autocorrect: !widget.isPassword,
      textCapitalization: widget.textCapitalization,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onFieldSubmitted,
      validator: widget.validator,
      autovalidateMode: widget.autovalidateMode ??
          (widget.validator != null
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled),
      decoration: InputDecoration(
        labelText: widget.label,
        helperText: widget.helperText,
        errorText: widget.errorText,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        prefixIcon: widget.prefixIcon,
        suffixIcon: _buildSuffix(),
      ),
    );
  }
}
