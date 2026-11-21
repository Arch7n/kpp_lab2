import 'package:flutter/material.dart';

/// Full width rounded button. Size and shape come from the app theme
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.tonal = false,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// Light tonal variant (e.g. "Додати файл")
  final bool tonal;

  /// Loading state indicator
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = isLoading ? null : onPressed;

    Widget child;
    if (isLoading) {
      child = const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
        ),
      );
    } else {
      child = Text(label);
    }

    final iconData = icon;
    if (iconData == null || isLoading) {
      return tonal
          ? FilledButton.tonal(onPressed: effectiveOnPressed, child: child)
          : FilledButton(onPressed: effectiveOnPressed, child: child);
    }
    return tonal
        ? FilledButton.tonalIcon(
            onPressed: effectiveOnPressed,
            icon: Icon(iconData),
            label: child,
          )
        : FilledButton.icon(
            onPressed: effectiveOnPressed,
            icon: Icon(iconData),
            label: child,
          );
  }
}
