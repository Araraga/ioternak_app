import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ioternak_app/core/services/storage_service.dart';
import 'package:ioternak_app/features/0_splash/view/onboarding_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('OnboardingPage renders Lewati button and slider headline', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final storageService = StorageService();
    await storageService.init();

    await tester.pumpWidget(
      Provider<StorageService>.value(
        value: storageService,
        child: const MaterialApp(
          home: OnboardingPage(),
        ),
      ),
    );
    await tester.pump();

    // Verify 'Lewati' button exists
    expect(find.text('Lewati'), findsOneWidget);
    // Verify first slide headline text exists
    expect(find.textContaining('Semua Urusan'), findsOneWidget);
  });
}
