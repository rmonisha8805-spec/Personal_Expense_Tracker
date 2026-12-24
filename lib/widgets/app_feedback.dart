import 'package:material_ui/material_ui.dart';

enum AppFeedbackType { error, success, warning, info }

/// Consistent application-level feedback styling for SnackBars, banners,
/// and feedback messages shown inside dialogs.
abstract final class AppFeedback {
  static const Color _errorColor = Color(0xFFB3261E);
  static const Color _successColor = Color(0xFF1B5E20);
  static const Color _warningColor = Color(0xFF7A4B00);
  static const Color _infoColor = Color(0xFF182B59);

  static Color _background(AppFeedbackType type) => switch (type) {
        AppFeedbackType.error => _errorColor,
        AppFeedbackType.success => _successColor,
        AppFeedbackType.warning => _warningColor,
        AppFeedbackType.info => _infoColor,
      };

  static SnackBar snackBar(
    String message, {
    required AppFeedbackType type,
  }) {
    return SnackBar(
      backgroundColor: _background(type),
      content: Text(
        message,
        style: const TextStyle(color: Colors.white),
      ),
    );
  }

  static MaterialBanner banner(
    String message, {
    required AppFeedbackType type,
    required List<Widget> actions,
  }) {
    return MaterialBanner(
      backgroundColor: _background(type),
      content: Text(message, style: const TextStyle(color: Colors.white)),
      actions: actions,
    );
  }

  /// Use as AlertDialog.content for an application feedback message.
  static Widget dialogMessage(
    String message, {
    required AppFeedbackType type,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: _background(type),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Text(message, style: const TextStyle(color: Colors.white)),
      ),
    );
  }
}
