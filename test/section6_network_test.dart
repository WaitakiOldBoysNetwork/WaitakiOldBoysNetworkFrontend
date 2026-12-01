import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:waitaki_network/models/connection.dart';
import 'package:waitaki_network/models/profile.dart';
import 'package:waitaki_network/screens/home_navigation_screen.dart';
import 'package:waitaki_network/screens/network/connections_screen.dart';
import 'package:waitaki_network/screens/profile/profile_screen.dart';

Widget _wrap(Widget child, {Size size = const Size(1440, 900)}) {
  return MediaQuery(
    data: MediaQueryData(size: size),
    child: MaterialApp(home: child),
  );
}

void main() {
  const wiremuUid = 'wiremu-uid';

  final arthurProfile = Profile(
    id: 'arthur-id',
    userId: 'arthur-uid',
    firstName: 'Arthur',
    lastName: 'McCulloch',
    gradYear: 1984,
    headline: 'Retired Structural Advisor',
  );
  final tamaProfile = Profile(
    id: 'tama-id',
    userId: 'tama-uid',
    firstName: 'Tama',
    lastName: 'Kereopa',
    gradYear: 2019,
    headline: 'Qualified Sparky & Apprentice Mentor',
  );
  final hamishProfile = Profile(
    id: 'hamish-id',
    userId: 'hamish-uid',
    firstName: 'Hamish',
    lastName: 'MacKenzie',
    gradYear: 2014,
    headline: 'AgriTech Founder & Merino Farming Director',
  );
  final grantProfile = Profile(
    id: 'grant-id',
    userId: 'grant-uid',
    firstName: 'Grant',
    lastName: 'Henderson',
    gradYear: 1995,
    headline: 'Rural Contracting Director',
  );

  group('Section 6 Sidebar Badge & Sync (Issues 36, 37)', () {
    testWidgets('Issue 36: Expanded desktop sidebar renders a single pending badge on My Network', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        _wrap(
          const HomeNavigationScreen(initialPendingCount: 2),
          size: const Size(1440, 900),
        ),
      );
      await tester.pumpAndSettle();

      final navItem = find
          .ancestor(
            of: find.byIcon(Icons.handshake_outlined),
            matching: find.byType(AnimatedContainer),
          )
          .first;
      expect(find.descendant(of: navItem, matching: find.text('My Network')), findsOneWidget);
      expect(find.descendant(of: navItem, matching: find.text('2')), findsOneWidget);
      expect(find.descendant(of: navItem, matching: find.byType(Badge)), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Issue 37: Accepting and ignoring invitations updates tab count and notifies shell badge', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final countUpdates = <int>[];
      final responded = <String, ConnectionStatus>{};

      final incomingArthur = Connection(
        id: 'conn-arthur',
        requesterId: 'arthur-uid',
        recipientId: wiremuUid,
        status: ConnectionStatus.pending,
        requester: arthurProfile,
      );
      final incomingTama = Connection(
        id: 'conn-tama',
        requesterId: 'tama-uid',
        recipientId: wiremuUid,
        status: ConnectionStatus.pending,
        requester: tamaProfile,
      );

      await tester.pumpWidget(
        _wrap(
          ConnectionsScreen(
            currentUserIdOverride: wiremuUid,
            initialPendingRequests: [incomingArthur, incomingTama],
            initialConnections: const {},
            onPendingCountChanged: countUpdates.add,
            onRespondOverride: (id, status) async {
              responded[id] = status;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('2'), findsOneWidget);
      expect(countUpdates, [2]);

      await tester.tap(find.text('Accept').first);
      await tester.pumpAndSettle();
      expect(responded['conn-arthur'], ConnectionStatus.accepted);
      expect(find.text('1'), findsOneWidget);
      expect(countUpdates.last, 1);

      await tester.tap(find.text('Ignore').first);
      await tester.pumpAndSettle();
      expect(responded['conn-tama'], ConnectionStatus.rejected);
      expect(find.text('No pending connection requests'), findsOneWidget);
      expect(countUpdates.last, 0);
      expect(tester.takeException(), isNull);
    });
  });

  group('Section 6 Hydrated Cards, Profile Navigation, Sent & Remove (Issues 38, 39, 40, 41)', () {
    testWidgets('Issues 38, 39, 40, 41: Real names, tappable cards, Sent Cancel Request, and Connections Remove work cleanly on desktop and 390x844 mobile', (tester) async {
      final removedIds = <String>[];

      final acceptedConn = Connection(
        id: 'conn-hamish',
        requesterId: wiremuUid,
        recipientId: 'hamish-uid',
        status: ConnectionStatus.accepted,
        recipient: hamishProfile,
      );
      final sentConn = Connection(
        id: 'conn-grant-sent',
        requesterId: wiremuUid,
        recipientId: 'grant-uid',
        status: ConnectionStatus.pending,
        recipient: grantProfile,
      );
      final incomingConn = Connection(
        id: 'conn-arthur-in',
        requesterId: 'arthur-uid',
        recipientId: wiremuUid,
        status: ConnectionStatus.pending,
        requester: arthurProfile,
      );

      for (final viewport in const [Size(390, 844), Size(1440, 900)]) {
        removedIds.clear();
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          _wrap(
            ConnectionsScreen(
              key: ValueKey(viewport),
              currentUserIdOverride: wiremuUid,
              initialPendingRequests: [incomingConn],
              initialConnections: {
                'hamish-uid': acceptedConn,
                'grant-uid': sentConn,
              },
              onRemoveOverride: (id) async {
                removedIds.add(id);
              },
            ),
            size: viewport,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Invitations'), findsOneWidget);
        expect(find.text('Sent'), findsOneWidget);
        expect(find.text('Connections'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Issue 39: tap invitation card -> opens Arthur's ProfileScreen
        await tester.tap(find.text('Arthur McCulloch'));
        await tester.pumpAndSettle();
        expect(find.byType(ProfileScreen), findsOneWidget);
        expect(find.text('Arthur McCulloch'), findsWidgets);
        await tester.pageBack();
        await tester.pumpAndSettle();

        // Issue 38 & 40: Connections tab shows real name, headline, grad year (never "Connected Old Boy")
        await tester.tap(find.text('Connections'));
        await tester.pumpAndSettle();
        expect(find.text('Connected Old Boy'), findsNothing);
        expect(find.text('Hamish MacKenzie'), findsOneWidget);
        expect(find.text('Connected'), findsOneWidget);
        expect(find.text('Remove'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Confirm remove connection
        await tester.tap(find.text('Remove'));
        await tester.pumpAndSettle();
        expect(find.text('Remove connection?'), findsOneWidget);
        await tester.tap(find.text('Remove').last);
        await tester.pumpAndSettle();
        expect(removedIds, contains('conn-hamish'));
        expect(find.text('No active connections yet.'), findsOneWidget);

        // Issue 41: Sent tab lists outgoing request and supports Cancel Request
        await tester.tap(find.text('Sent'));
        await tester.pumpAndSettle();
        expect(find.text('Grant Henderson'), findsOneWidget);
        expect(find.text('Pending'), findsOneWidget);
        expect(find.text('Cancel Request'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Cancel Request'));
        await tester.pumpAndSettle();
        expect(removedIds, contains('conn-grant-sent'));
        expect(find.text('No sent connection requests'), findsOneWidget);
      }

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    testWidgets('Issues 40 & 41: ProfileScreen supports Disconnect with confirmation and Cancel on sent requests', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final removedIds = <String>[];
      final acceptedConn = Connection(
        id: 'conn-hamish',
        requesterId: wiremuUid,
        recipientId: 'hamish-uid',
        status: ConnectionStatus.accepted,
        recipient: hamishProfile,
      );

      await tester.pumpWidget(
        _wrap(
          ProfileScreen(
            userId: 'hamish-uid',
            initialProfile: hamishProfile,
            initialConnection: acceptedConn,
            currentUserIdOverride: wiremuUid,
            onRemoveConnectionOverride: (id) async {
              removedIds.add(id);
            },
          ),
          size: const Size(390, 844),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Connected'), findsOneWidget);
      expect(find.text('Disconnect'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Disconnect'));
      await tester.pumpAndSettle();
      expect(find.text('Remove connection?'), findsOneWidget);

      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(removedIds, ['conn-hamish']);
      expect(find.text('Connect'), findsOneWidget);

      // Outgoing pending Cancel on ProfileScreen
      final outgoingConn = Connection(
        id: 'conn-grant-out',
        requesterId: wiremuUid,
        recipientId: 'grant-uid',
        status: ConnectionStatus.pending,
        recipient: grantProfile,
      );

      await tester.pumpWidget(
        _wrap(
          ProfileScreen(
            key: const ValueKey('grant-outgoing'),
            userId: 'grant-uid',
            initialProfile: grantProfile,
            initialConnection: outgoingConn,
            currentUserIdOverride: wiremuUid,
            onRemoveConnectionOverride: (id) async {
              removedIds.add(id);
            },
          ),
          size: const Size(390, 844),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Request Sent'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(removedIds, ['conn-hamish', 'conn-grant-out']);
      expect(find.text('Connect'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
