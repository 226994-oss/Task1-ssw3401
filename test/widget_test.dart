import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ssw3401/auth_page.dart';
import 'package:ssw3401/camera_page.dart';
import 'package:ssw3401/main.dart';

void main() {
  testWidgets('AuthPage switches between login and register modes',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp(homeOverride: AuthPage()));

    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);

    await tester.tap(find.text('Need an account? Register'));
    await tester.pumpAndSettle();

    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Confirm Password'), findsOneWidget);
  });

  testWidgets('CameraPage renders initial state', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const MyApp(homeOverride: CameraPage()));
    await tester.pumpAndSettle();

    expect(find.text('GeoPhoto Tag'), findsOneWidget);
    expect(find.text('No photo captured yet'), findsOneWidget);
    expect(find.text('Take Photo'), findsOneWidget);
  });
}
