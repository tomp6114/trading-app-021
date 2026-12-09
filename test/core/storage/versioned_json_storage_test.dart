import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/storage/versioned_json_storage.dart';

void main() {
  group('SharedPreferencesJsonStorage', () {
    test('saves and loads versioned JSON payloads', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = SharedPreferencesJsonStorage(prefs);

      await storage.save(
        key: 'sample_v1',
        version: 1,
        data: {'balancePaise': 100000000},
      );

      final loaded = storage.load<int>(
        key: 'sample_v1',
        expectedVersion: 1,
        fromJson: (data) => data['balancePaise'] as int,
        fallback: () => -1,
      );

      expect(loaded, 100000000);
    });

    test('falls back safely when key is missing, corrupt, or wrong version', () async {
      SharedPreferences.setMockInitialValues({
        'corrupt_json': '{not-valid-json',
        'wrong_root': '[1, 2, 3]',
        'wrong_version': '{"version": 2, "data": {"value": 42}}',
        'missing_data': '{"version": 1, "data": "bad"}',
        'bad_field': '{"version": 1, "data": {"value": "not-int"}}',
      });
      final prefs = await SharedPreferences.getInstance();
      final storage = SharedPreferencesJsonStorage(prefs);

      int readOrZero(String key) {
        return storage.load<int>(
          key: key,
          expectedVersion: 1,
          fromJson: (data) {
            final value = data['value'];
            if (value is! int) {
              throw const FormatException('Expected int');
            }
            return value;
          },
          fallback: () => 0,
        );
      }

      expect(readOrZero('missing_key'), 0);
      expect(readOrZero('corrupt_json'), 0);
      expect(readOrZero('wrong_root'), 0);
      expect(readOrZero('wrong_version'), 0);
      expect(readOrZero('missing_data'), 0);
      expect(readOrZero('bad_field'), 0);
    });
  });
}
