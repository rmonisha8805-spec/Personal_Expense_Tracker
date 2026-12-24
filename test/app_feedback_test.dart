import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_expense_tracker/widgets/app_feedback.dart';

void main() {
  test('feedback surfaces use distinct readable status colours', () {
    final error = AppFeedback.snackBar(
      'Invalid email or password.',
      type: AppFeedbackType.error,
    );
    final success = AppFeedback.snackBar(
      'Profile updated successfully.',
      type: AppFeedbackType.success,
    );
    final warning = AppFeedback.snackBar(
      'Review this change.',
      type: AppFeedbackType.warning,
    );
    final info = AppFeedback.snackBar(
      'Your account is ready.',
      type: AppFeedbackType.info,
    );

    expect(error.backgroundColor, const Color(0xFFB3261E));
    expect((error.content as Text).style?.color, Colors.white);
    expect(success.backgroundColor, const Color(0xFF1B5E20));
    expect((success.content as Text).style?.color, Colors.white);
    expect(warning.backgroundColor, const Color(0xFF7A4B00));
    expect(info.backgroundColor, const Color(0xFF182B59));

    final banner = AppFeedback.banner(
      'Could not continue.',
      type: AppFeedbackType.error,
      actions: const [SizedBox.shrink()],
    );
    expect(banner.backgroundColor, const Color(0xFFB3261E));
    expect((banner.content as Text).style?.color, Colors.white);

    final dialogMessage = AppFeedback.dialogMessage(
      'Saved successfully.',
      type: AppFeedbackType.success,
    ) as DecoratedBox;
    expect(dialogMessage.decoration, isA<BoxDecoration>());
    expect((dialogMessage.decoration as BoxDecoration).color,
        const Color(0xFF1B5E20));
  });
}
