import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ioternak_app/core/services/storage_service.dart';
import 'package:ioternak_app/core/services/api_service.dart';
import 'package:ioternak_app/features/2_Dashboard/view/home_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('HomePage displays device username on device cards', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'pakan_id': 'IOPAKAN_001',
      'sensor_id': 'IOPEKA_001',
      'pakan_name': 'IoPakan Kandang 1',
      'sensor_name': 'Sensor Utama',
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
          home: HomePage(),
        ),
      ),
    );
    await tester.pump();

    // Verify largest title ioPakan/ioPeka and custom device usernames appear
    expect(find.text('ioPakan'), findsOneWidget);
    expect(find.text('ioPeka'), findsOneWidget);
    expect(find.textContaining('IoPakan Kandang 1'), findsOneWidget);
    expect(find.textContaining('Sensor Utama'), findsOneWidget);
  });
}
