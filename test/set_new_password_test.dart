import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:waitaki_network/screens/auth/set_new_password_screen.dart';

void main() {
  testWidgets('rejects short and mismatched passwords before submitting',
      (tester) async {
    var done = false;
    await tester.pumpWidget(MaterialApp(
      home: SetNewPasswordScreen(onDone: () => done = true),
    ));

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '123');
    await tester.tap(find.text('Update password'));
    await tester.pump();
    expect(find.text('Password must be at least 6 characters'), findsOneWidget);

    await tester.enterText(fields.at(0), 'longenough');
    await tester.enterText(fields.at(1), 'different');
    await tester.tap(find.text('Update password'));
    await tester.pump();
    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(done, isFalse);
  });
}
