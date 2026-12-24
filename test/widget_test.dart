import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_expense_tracker/splash_screen.dart';

void main() {
  testWidgets('MoneyNest splash shows the supplied artwork without overlays',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: SplashScreen(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 900));

    expect(find.byType(SplashScreen), findsOneWidget);
    final splashImage = tester.widget<Image>(find.byType(Image));
    expect(splashImage.image, isA<AssetImage>());
    expect((splashImage.image as AssetImage).assetName,
        'assets/moneynest_splash3.png');
    expect(find.text('MoneyNest'), findsNothing);
    expect(find.text('Manage Your Money Smartly'), findsNothing);
    expect(tester.takeException(), isNull);

    // Dispose the splash before its three-second AuthGate handoff.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });
}
