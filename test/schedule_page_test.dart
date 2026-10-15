import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ioternak_app/core/services/storage_service.dart';
import 'package:ioternak_app/core/services/api_service.dart';
import 'package:ioternak_app/features/3_schedule/view/schedule_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('SchedulePage displays device username and open dialog has rotation slider', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'pakan_id': 'IOPAKAN_001',
      'pakan_name': 'IoPakan Kandang Utama',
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
          home: SchedulePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify title is IoPakan and device username is displayed
    expect(find.text('IoPakan'), findsOneWidget);
    expect(find.text('IoPakan Kandang Utama'), findsOneWidget);

    // Tap '+ Tambah Jadwal Pakan' button at bottom to open dialog
    final tambahBtn = find.text('Tambah Jadwal Pakan');
    expect(tambahBtn, findsOneWidget);
    await tester.ensureVisible(tambahBtn);
    await tester.tap(tambahBtn);
    await tester.pumpAndSettle();

    // Verify slider & putaran label exist in dialog
    expect(find.text('Jumlah Putaran'), findsOneWidget);
    expect(find.textContaining('Putaran'), findsWidgets);
    expect(find.byType(Slider), findsOneWidget);
  });
}
