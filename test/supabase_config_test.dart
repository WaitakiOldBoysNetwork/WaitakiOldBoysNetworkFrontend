import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:waitaki_network/core/constants/supabase_config.dart';
import 'package:waitaki_network/services/supabase_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SupabaseConfig', () {
    test('publishableKey and deprecated anonKey return matching value', () {
      expect(SupabaseConfig.publishableKey, isNotEmpty);
      // ignore: deprecated_member_use_from_same_package
      expect(SupabaseConfig.anonKey, equals(SupabaseConfig.publishableKey));
    });

    test('a server address saved in the browser is ignored', () async {
      SharedPreferences.setMockInitialValues({
        'sp_supabase_url': 'https://evil.example.com',
        'sp_supabase_publishable_key': 'evil_key',
      });

      await SupabaseService.initialize();

      expect(SupabaseConfig.url, isNot(contains('evil')));
      expect(SupabaseService.client.rest.url, startsWith(SupabaseConfig.url));
    });

    test('desktop and web platform helpers and authCallbackUrl return valid values', () {
      expect(SupabaseConfig.authCallbackUrl, isNotEmpty);
      expect(SupabaseConfig.isWeb, isA<bool>());
      expect(SupabaseConfig.isDesktop, isA<bool>());
    });
  });
}
