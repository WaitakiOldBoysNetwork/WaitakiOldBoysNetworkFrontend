import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart' hide ErrorFormatter;
import 'package:waitaki_network/core/utils/error_formatter.dart';
import 'package:waitaki_network/core/utils/snackbar_helper.dart';
import 'package:waitaki_network/models/connection.dart';
import 'package:waitaki_network/models/profile.dart';
import 'package:waitaki_network/screens/auth/auth_screen.dart';
import 'package:waitaki_network/screens/directory/directory_screen.dart';
import 'package:waitaki_network/screens/feed/feed_screen.dart';
import 'package:waitaki_network/screens/legal/legal_screens.dart';
import 'package:waitaki_network/screens/network/connections_screen.dart';
import 'package:waitaki_network/screens/profile/edit_profile_screen.dart';
import 'package:waitaki_network/screens/profile/profile_screen.dart';

Widget _wrap(Widget child, {Size size = const Size(1280, 900)}) {
  return MediaQuery(
    data: MediaQueryData(size: size),
    child: MaterialApp(home: child),
  );
}

void main() {
  group('Section 8 Delete Safeguard & Legal Routes (Issues 50, 51)', () {
    testWidgets('Issue 50: Delete Account dialog disables Permanently Delete until DELETE is typed', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final profile = Profile(
        id: 'grant-id',
        userId: 'grant-uid',
        firstName: 'Grant',
        lastName: 'Henderson',
      );

      await tester.pumpWidget(_wrap(EditProfileScreen(profile: profile)));
      await tester.pumpAndSettle();

      final deleteBtn = find.text('Delete Account');
      await tester.ensureVisible(deleteBtn);
      await tester.tap(deleteBtn);
      await tester.pumpAndSettle();

      expect(find.text('Delete Account?'), findsOneWidget);
      expect(find.text('Type DELETE to confirm'), findsOneWidget);

      ElevatedButton confirmBtn() => tester.widget<ElevatedButton>(
            find.widgetWithText(ElevatedButton, 'Permanently Delete'),
          );

      // Initially disabled
      expect(confirmBtn().onPressed, isNull);

      // Wrong/partial text stays disabled
      await tester.enterText(
        find.widgetWithText(TextField, 'Type DELETE to confirm'),
        'DEL',
      );
      await tester.pump();
      expect(confirmBtn().onPressed, isNull);

      // Typing DELETE enables the button
      await tester.enterText(
        find.widgetWithText(TextField, 'Type DELETE to confirm'),
        'delete',
      );
      await tester.pump();
      expect(confirmBtn().onPressed, isNotNull);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Delete Account?'), findsNothing);
    });

    testWidgets('Issue 51: Legal routes dismiss active SnackBars and Privacy Policy lists accurate deletion steps', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        _wrap(
          Scaffold(
            body: Builder(
              builder: (ctx) => Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton(
                    onPressed: () => SnackbarHelper.showError(
                      ctx,
                      'Please enter a valid phone number or email address',
                    ),
                    child: const Text('Show Error'),
                  ),
                  ElevatedButton(
                    onPressed: () => PrivacyPolicyScreen.show(ctx),
                    child: const Text('Open Privacy'),
                  ),
                  ElevatedButton(
                    onPressed: () => TermsAndConditionsScreen.show(ctx),
                    child: const Text('Open Terms'),
                  ),
                ],
              ),
            ),
          ),
          size: const Size(390, 844),
        ),
      );

      await tester.tap(find.text('Show Error'));
      await tester.pump();
      expect(find.byType(SnackBar), findsOneWidget);

      await tester.tap(find.text('Open Privacy'));
      await tester.pumpAndSettle();
      expect(find.byType(PrivacyPolicyScreen), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(
        find.textContaining('My Profile → Edit Profile → Danger Zone → Delete Account'),
        findsOneWidget,
      );
      expect(find.textContaining('Profile settings'), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Show Error'));
      await tester.pump();
      expect(find.byType(SnackBar), findsOneWidget);

      await tester.tap(find.text('Open Terms'));
      await tester.pumpAndSettle();
      expect(find.byType(TermsAndConditionsScreen), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('Section 8 Friendly Errors, Motto & Inclusive Terminology (Issues 52, 53, 54)', () {
    test('Issue 52: ErrorFormatter strips raw ClientException URLs and exposes plain-language copy', () {
      final formatted = ErrorFormatter.friendlyMessage(
        Exception(
          'ClientException: Failed to fetch, uri=http://127.0.0.1:18425/rest/v1/posts?select=*',
        ),
      );
      expect(formatted, ErrorFormatter.networkUnavailableMessage);
      expect(formatted.contains('http'), isFalse);
      expect(formatted.contains('ClientException'), isFalse);
      expect(formatted.contains('rest/v1'), isFalse);
    });

    testWidgets('Issue 52: ConnectionsScreen preserves pending badge and shows Retry banner when refresh fails', (tester) async {
      final countUpdates = <int>[];
      final incoming = Connection(
        id: 'conn-1',
        requesterId: 'arthur-uid',
        recipientId: 'wiremu-uid',
        status: ConnectionStatus.pending,
        requester: Profile(
          id: 'arthur-id',
          userId: 'arthur-uid',
          firstName: 'Arthur',
          lastName: 'McCulloch',
        ),
      );

      await tester.pumpWidget(
        _wrap(
          ConnectionsScreen(
            currentUserIdOverride: 'wiremu-uid',
            initialPendingRequests: [incoming],
            initialConnections: const {},
            onPendingCountChanged: countUpdates.add,
            onRefreshOverride: () async {
              throw Exception(
                'ClientException: Failed to fetch, uri=http://127.0.0.1:18425/rest/v1/connections',
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(countUpdates, [1]);

      await tester.tap(find.byTooltip('Refresh network'));
      await tester.pumpAndSettle();

      expect(find.text(ErrorFormatter.networkUnavailableMessage), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('Arthur McCulloch'), findsOneWidget);
      expect(countUpdates, [1]);
    });

    testWidgets('Issue 53: Motto is spelled Quanti Est Sapere across AuthScreen, ProfileScreen, and TermsAndConditionsScreen', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(_wrap(const AuthScreen()));
      await tester.pumpAndSettle();
      expect(find.textContaining('Quanti Est Sapere'), findsOneWidget);
      expect(find.textContaining('Qaunti'), findsNothing);

      await tester.pumpWidget(
        _wrap(
          ProfileScreen(
            userId: 'arthur-uid',
            initialProfile: Profile(
              id: 'arthur-id',
              userId: 'arthur-uid',
              firstName: 'Arthur',
              lastName: 'McCulloch',
            ),
            currentUserIdOverride: 'arthur-uid',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Quanti Est Sapere'), findsOneWidget);
      expect(find.textContaining('Qaunti'), findsNothing);

      await tester.pumpWidget(_wrap(const TermsAndConditionsScreen()));
      await tester.pumpAndSettle();
      expect(find.textContaining('Quanti Est Sapere'), findsOneWidget);
      expect(find.textContaining('Qaunti'), findsNothing);
    });

    testWidgets('Issue 54: DirectoryScreen and FeedScreen include student-inclusive and motto guidance', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(_wrap(const DirectoryScreen()));
      await tester.pumpAndSettle();
      expect(
        find.text('Connect with past pupils ("Old Boys") and current Waitaki Boys\' students.'),
        findsOneWidget,
      );

      await tester.pumpWidget(_wrap(const FeedScreen()));
      await tester.pumpAndSettle();
      expect(find.textContaining('How great it is to be wise'), findsOneWidget);
      expect(
        find.text('Be the first to share a post, school memory, student update, or reunion news with fellow Waitakians!'),
        findsOneWidget,
      );
    });
  });
}
