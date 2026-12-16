import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:http/http.dart' as http;
// ignore: depend_on_referenced_packages
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:waitaki_network/screens/auth/auth_screen.dart';
import 'package:waitaki_network/screens/onboarding/onboarding_wizard_screen.dart';

void main() {
  testWidgets('a phone number with an account never opens signup',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(() => Supabase.initialize(
          url: 'https://example.test',
          publishableKey: 'test',
          authOptions: const FlutterAuthClientOptions(detectSessionInUri: false),
          httpClient: MockClient((request) async {
            expect(request.url.path, '/rest/v1/rpc/account_status');
            return http.Response(
              '{"has_account":true,"onboarded":false}',
              200,
              headers: {'content-type': 'application/json'},
              request: request,
            );
          }),
        ));

    await tester.pumpWidget(const MaterialApp(home: AuthScreen()));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '021 123 4567');
    await tester.tap(find.text('Continue'));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(OnboardingWizardScreen), findsNothing);
    expect(find.textContaining('enter the email address'), findsOneWidget);
  });
}
