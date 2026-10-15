import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ioternak_app/core/services/storage_service.dart';
import 'package:ioternak_app/core/services/api_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('StorageService Device Name Tests', () {
    late StorageService storage;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      storage = StorageService();
      await storage.init();
    });

    test('getPakanName returns default fallback if not set', () {
      expect(storage.getPakanName(), 'IoPakan');
    });

    test('setPakanName and getPakanName persist custom name', () async {
      await storage.setPakanName('Mesin Pakan Belakang');
      expect(storage.getPakanName(), 'Mesin Pakan Belakang');
    });

    test('getSensorName returns default fallback if not set', () {
      expect(storage.getSensorName(), 'IoPeka');
    });

    test('setSensorName and getSensorName persist custom name', () async {
      await storage.setSensorName('Sensor Kandang 1');
      expect(storage.getSensorName(), 'Sensor Kandang 1');
    });
  });

  group('ApiService Device Name Tests', () {
    test('updateDeviceName method exists on ApiService', () {
      final api = ApiService();
      expect(api.updateDeviceName, isNotNull);
    });
  });
}
