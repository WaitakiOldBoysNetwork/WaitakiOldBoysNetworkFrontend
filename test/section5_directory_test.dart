import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:waitaki_network/models/connection.dart';
import 'package:waitaki_network/models/profile.dart';
import 'package:waitaki_network/screens/directory/directory_screen.dart';
import 'package:waitaki_network/screens/directory/widgets/old_boy_card.dart';
import 'package:waitaki_network/screens/profile/profile_screen.dart';
import 'package:waitaki_network/services/directory_service.dart';

Widget _wrap(Widget child, {Size size = const Size(1280, 800)}) {
  return MediaQuery(
    data: MediaQueryData(size: size),
    child: MaterialApp(home: child),
  );
}

void main() {
  group('Section 5 Directory Filtering & Sorting (Issues 30, 31, 33)', () {
    final sampleProfiles = [
      Profile(
        id: 'leo',
        userId: 'leo-uid',
        firstName: 'Leo',
        lastName: 'Thompson',
        age: 15,
        house: 'Lee',
        gradYear: 2027,
        industry: 'Secondary Education',
        city: 'Oamaru',
        headline: 'Year 11 Student & Debating Captain',
      ),
      Profile(
        id: 'hamish',
        userId: 'hamish-uid',
        firstName: 'Hamish',
        lastName: 'MacKenzie',
        age: 30,
        house: 'Don',
        gradYear: 2014,
        industry: 'Agriculture & Technology',
        company: 'Waitaki AgriTech',
        city: 'Oamaru',
        headline: 'AgriTech Founder & Merino Farming Director',
      ),
      Profile(
        id: 'arthur',
        userId: 'arthur-uid',
        firstName: 'Arthur',
        lastName: 'McCulloch',
        age: 60,
        house: 'Don',
        gradYear: 1984,
        industry: 'Civil Engineering',
        city: 'Dunedin',
        headline: 'Retired Structural Advisor',
      ),
      Profile(
        id: 'david',
        userId: null,
        firstName: 'David',
        lastName: 'Sutherland',
        age: 54,
        house: 'Sutherland',
        gradYear: 1990,
        industry: 'Pastoral Farming',
        city: 'Kurow',
      ),
      Profile(
        id: 'blank',
        userId: 'blank-uid',
        firstName: '',
        lastName: '',
        age: 25,
      ),
    ];

    test('Issue 30: exact Age filter matches 15, 30, and 60 accurately', () {
      expect(
        DirectoryService.filterDirectoryProfiles(
          profiles: sampleProfiles,
          age: 15,
        ).map((p) => p.id).toList(),
        ['leo'],
      );
      expect(
        DirectoryService.filterDirectoryProfiles(
          profiles: sampleProfiles,
          age: 30,
        ).map((p) => p.id).toList(),
        ['hamish'],
      );
      expect(
        DirectoryService.filterDirectoryProfiles(
          profiles: sampleProfiles,
          age: 60,
        ).map((p) => p.id).toList(),
        ['arthur'],
      );
      expect(
        DirectoryService.filterDirectoryProfiles(
          profiles: sampleProfiles,
          age: 99,
        ),
        isEmpty,
      );
    });

    test('Issue 31: search matches House, Industry, Company, City, and multi-token queries', () {
      expect(
        DirectoryService.filterDirectoryProfiles(
          profiles: sampleProfiles,
          query: 'Don',
        ).map((p) => p.id).toList(),
        ['arthur', 'hamish'],
      );
      expect(
        DirectoryService.filterDirectoryProfiles(
          profiles: sampleProfiles,
          query: 'Agriculture',
        ).map((p) => p.id).toList(),
        ['hamish'],
      );
      expect(
        DirectoryService.filterDirectoryProfiles(
          profiles: sampleProfiles,
          query: 'Oamaru',
        ).map((p) => p.id).toList(),
        ['hamish', 'leo'],
      );
      expect(
        DirectoryService.filterDirectoryProfiles(
          profiles: sampleProfiles,
          query: 'Oamaru Don',
        ).map((p) => p.id).toList(),
        ['hamish'],
      );
    });

    test('Issue 33: blank "Old Boy" accounts are excluded and registered accounts sort first', () {
      final results = DirectoryService.filterDirectoryProfiles(
        profiles: sampleProfiles,
      );
      expect(results.any((p) => p.id == 'blank'), isFalse);
      expect(results.last.id, 'david');
    });
  });

  group('Section 5 Directory Filters & Cards (Issues 32, 33, 34, 35)', () {
    testWidgets(
      'Issue 32: Searchable Grad Year and Age pickers work and chips stay unclipped on 390x844, 412x915, 768x1024',
      (tester) async {
        for (final size in const [
          Size(390, 844),
          Size(412, 915),
          Size(768, 1024),
        ]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            _wrap(DirectoryScreen(key: ValueKey(size)), size: size),
          );
          await tester.pumpAndSettle();

          expect(find.text('House'), findsOneWidget);
          expect(find.text('Grad Year'), findsOneWidget);
          expect(find.text('Age'), findsOneWidget);

          expect(tester.getRect(find.text('Age')).right <= size.width, isTrue);

          // Open searchable Age picker and select 60 years old via quick range
          await tester.tap(find.text('Age'));
          await tester.pumpAndSettle();
          expect(find.text('Filter by Age'), findsOneWidget);

          await tester.tap(find.text('60+'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('60 years old'));
          await tester.pumpAndSettle();

          expect(find.text('Age: 60'), findsOneWidget);
          expect(find.text('Clear Filters'), findsOneWidget);
          expect(
            tester.getRect(find.text('Clear Filters')).right <= size.width,
            isTrue,
          );
          expect(tester.takeException(), isNull);
        }

        // Open Grad Year searchable picker and jump via decade chip
        await tester.tap(find.text('Grad Year'));
        await tester.pumpAndSettle();
        expect(find.text('Filter by Graduation Year'), findsOneWidget);
        await tester.tap(find.text('1980s'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Class of 1984'));
        await tester.pumpAndSettle();
        expect(find.text('Class of 1984'), findsOneWidget);

        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      },
    );

    testWidgets('Issue 33 & 34: OldBoyCard renders full names clearly and disables Connect for unregistered accounts', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final unregistered = Profile(
        id: 'imported-1',
        userId: null,
        firstName: 'David',
        lastName: 'Sutherland',
        gradYear: 1990,
        city: 'Kurow',
      );
      final registered = Profile(
        id: 'reg-1',
        userId: 'reg-uid',
        firstName: 'Arthur',
        lastName: 'McCulloch',
        gradYear: 1984,
        headline: 'Civil Engineer',
      );

      await tester.pumpWidget(
        _wrap(
          Scaffold(
            body: ListView(
              children: [
                OldBoyCard(
                  profile: unregistered,
                  connectionStatus: ConnectionStatus.none,
                ),
                OldBoyCard(
                  profile: registered,
                  connectionStatus: ConnectionStatus.none,
                ),
              ],
            ),
          ),
          size: const Size(390, 844),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('David Sutherland'), findsOneWidget);
      expect(find.text('Arthur McCulloch'), findsOneWidget);
      expect(find.text('Not yet joined'), findsOneWidget);
      expect(find.text('Connect'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Issue 35: OldBoyCard shows Accept & Ignore for incoming requests and Request Sent for outgoing requests', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      var accepted = false;
      var ignored = false;

      final incomingProfile = Profile(
        id: 'grant',
        userId: 'grant-uid',
        firstName: 'Grant',
        lastName: 'Henderson',
        gradYear: 1995,
      );
      final outgoingProfile = Profile(
        id: 'tama',
        userId: 'tama-uid',
        firstName: 'Tama',
        lastName: 'Kereopa',
        gradYear: 2019,
      );

      await tester.pumpWidget(
        _wrap(
          Scaffold(
            body: ListView(
              children: [
                OldBoyCard(
                  profile: incomingProfile,
                  connectionStatus: ConnectionStatus.pending,
                  isIncomingRequest: true,
                  onAcceptPressed: () => accepted = true,
                  onIgnorePressed: () => ignored = true,
                ),
                OldBoyCard(
                  profile: outgoingProfile,
                  connectionStatus: ConnectionStatus.pending,
                  isIncomingRequest: false,
                ),
              ],
            ),
          ),
          size: const Size(390, 844),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Accept'), findsOneWidget);
      expect(find.text('Ignore'), findsOneWidget);
      expect(find.text('Request Sent'), findsOneWidget);

      await tester.tap(find.text('Accept'));
      await tester.tap(find.text('Ignore'));
      expect(accepted, isTrue);
      expect(ignored, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Issues 34 & 35: ProfileScreen renders Not yet joined for unregistered profile and Accept/Ignore for incoming request', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final unregistered = Profile(
        id: 'imported-1',
        userId: null,
        firstName: 'David',
        lastName: 'Sutherland',
        gradYear: 1990,
      );
      await tester.pumpWidget(
        _wrap(
          ProfileScreen(
            userId: 'imported-1',
            initialProfile: unregistered,
            currentUserIdOverride: 'wiremu-uid',
          ),
          size: const Size(390, 844),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Not yet joined'), findsOneWidget);
      expect(find.text('Connect'), findsNothing);
      expect(tester.takeException(), isNull);

      final grant = Profile(
        id: 'grant',
        userId: 'grant-uid',
        firstName: 'Grant',
        lastName: 'Henderson',
        gradYear: 1995,
      );
      final incomingConn = Connection(
        id: 'conn-1',
        requesterId: 'grant-uid',
        recipientId: 'arthur-uid',
        status: ConnectionStatus.pending,
      );

      await tester.pumpWidget(
        _wrap(
          ProfileScreen(
            userId: 'grant-uid',
            initialProfile: grant,
            initialConnection: incomingConn,
            currentUserIdOverride: 'arthur-uid',
          ),
          size: const Size(390, 844),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Accept'), findsOneWidget);
      expect(find.text('Ignore'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Outgoing request from Arthur -> Grant renders Request Sent
      final outgoingConn = Connection(
        id: 'conn-2',
        requesterId: 'arthur-uid',
        recipientId: 'grant-uid',
        status: ConnectionStatus.pending,
      );
      await tester.pumpWidget(
        _wrap(
          ProfileScreen(
            userId: 'grant-uid',
            initialProfile: grant,
            initialConnection: outgoingConn,
            currentUserIdOverride: 'arthur-uid',
          ),
          size: const Size(390, 844),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Request Sent'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
