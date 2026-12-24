import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_expense_tracker/widgets/focus_aware_text_form_field.dart';

void main() {
  testWidgets('shared text field shows error and validated success states',
      (WidgetTester tester) async {
    final formKey = GlobalKey<FormState>();
    final controller = TextEditingController();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Form(
            key: formKey,
            child: Column(
              children: [
                FocusAwareTextFormField(
                  label: 'Name',
                  controller: controller,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == 'MoneyNest'
                      ? null
                      : 'Enter a valid name',
                ),
                ElevatedButton(
                  onPressed: () => formKey.currentState!.validate(),
                  child: const Text('Validate'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    InputDecoration fieldDecoration() =>
        tester.widget<InputDecorator>(find.byType(InputDecorator)).decoration;

    expect(find.byIcon(Icons.error), findsNothing);
    expect(find.byIcon(Icons.check_circle), findsNothing);

    await tester.tap(find.text('Validate'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid name'), findsOneWidget);
    expect(find.byIcon(Icons.error), findsOneWidget);
    expect(fieldDecoration().errorBorder?.borderSide.color,
        const Color(0xFFB94A48));
    expect(fieldDecoration().errorStyle?.fontSize, 12);
    expect(fieldDecoration().errorStyle?.color, const Color(0xFFB94A48));
    expect(
      tester.widget<Icon>(find.byIcon(Icons.error)).color,
      const Color(0xFFB94A48),
    );

    await tester.enterText(find.byType(TextFormField), 'MoneyNest');
    await tester.tap(find.text('Validate'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid name'), findsNothing);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(fieldDecoration().enabledBorder?.borderSide.color,
        const Color(0xFF248A55));
    expect(
      tester.widget<Icon>(find.byIcon(Icons.check_circle)).color,
      const Color(0xFF248A55),
    );

    controller.dispose();
  });
}
