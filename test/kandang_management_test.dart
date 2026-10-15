import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ioternak_app/core/services/storage_service.dart';
import 'package:ioternak_app/features/5_kandang_management/view/kandang_management_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('KandangManagementPage renders overview and aspect cards', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final storageService = StorageService();
    await storageService.init();

    await tester.pumpWidget(
      MaterialApp(
        home: KandangManagementPage(storageService: storageService),
      ),
    );
    await tester.pumpAndSettle();

    // Verify page renders management aspects
    expect(find.text('Manajemen Kandang'), findsOneWidget);
    expect(find.text('Pakan'), findsWidgets);
  });
}
