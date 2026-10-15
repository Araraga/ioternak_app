import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ioternak_app/core/services/storage_service.dart';
import 'package:ioternak_app/core/services/api_service.dart';
import 'package:ioternak_app/features/4_profile/view/profile_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('ProfilePage renders user identity, devices section, and support', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'user_name': 'Budi Peternak',
      'user_phone': '081234567890',
      'user_city': 'Banyumas',
    });
    final storageService = StorageService();
    await storageService.init();
    final apiService = ApiService();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<StorageService>.value(value: storageService),
          Provider<ApiService>.value(value: apiService),
        ],
        child: const MaterialApp(
          home: ProfilePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify elements exist
    expect(find.text('Budi Peternak'), findsOneWidget);
    expect(find.text('Perangkat Saya'), findsOneWidget);
    expect(find.text('Bantuan WhatsApp'), findsOneWidget);
  });
}
