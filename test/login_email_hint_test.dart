import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_expense_tracker/login_page.dart';

void main() {
  testWidgets('login placeholders follow focus, typing, clearing, and validation',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: LoginPage(),
      ),
    );

    final emailFinder = find.byType(TextFormField).first;
    final passwordFinder = find.byType(TextFormField).at(1);
    TextFormField emailField() => tester.widget<TextFormField>(emailFinder);
    EditableText passwordInput() =>
        tester.widget<EditableText>(find.byType(EditableText).at(1));
    InputDecoration decorationFor(int index) =>
        tester.widget<InputDecorator>(find.byType(InputDecorator).at(index))
            .decoration;

    expect(decorationFor(0).hintText, 'Email Address');
    expect(decorationFor(0).labelText, isNull);
    expect(decorationFor(1).hintText, 'Password');
    expect(decorationFor(1).labelText, isNull);

    await tester.tap(emailFinder);
    await tester.pump();
    expect(decorationFor(0).hintText, isNull);

    await tester.enterText(emailFinder, 'person@example.com');
    await tester.pump();
    expect(emailField().controller?.text, 'person@example.com');
    expect(decorationFor(0).hintText, isNull);

    await tester.enterText(emailFinder, '');
    await tester.pump();
    expect(decorationFor(0).hintText, isNull);

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(decorationFor(0).hintText, 'Email Address');
    expect(decorationFor(0).labelText, isNull);

    await tester.tap(passwordFinder);
    await tester.pump();
    expect(decorationFor(1).hintText, isNull);
    await tester.enterText(passwordFinder, 'safePass123');
    await tester.pump();
    expect(passwordInput().controller.text, 'safePass123');
    expect(passwordInput().obscureText, isTrue);

    await tester.tap(find.byIcon(Icons.visibility_off));
    await tester.pump();
    expect(passwordInput().obscureText, isFalse);

    await tester.enterText(emailFinder, '');
    await tester.enterText(passwordFinder, '');
    await tester.tap(find.text('LOGIN'));
    await tester.pump();
    expect(find.text('Please enter your email address'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);
  });
}
