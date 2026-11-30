import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:waitaki_network/models/post.dart';
import 'package:waitaki_network/models/profile.dart';
import 'package:waitaki_network/screens/feed/widgets/post_card.dart';
import 'package:waitaki_network/screens/home_navigation_screen.dart';
import 'package:waitaki_network/screens/onboarding/onboarding_wizard_screen.dart';
import 'package:waitaki_network/screens/profile/profile_screen.dart';
import 'package:waitaki_network/services/theme_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ThemeService().resetForTest();
  });

  tearDown(() {
    ThemeService().resetForTest();
  });

  group('Issue 11: Compact & Mobile Account Menu and Rail Labels', () {
    testWidgets(
      'Compact tablet rail displays labels and Account Menu opens cleanly at 800x900',
      (tester) async {
        tester.view.physicalSize = const Size(800, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: HomeNavigationScreen()),
        );
        await tester.pump();

        expect(find.text('Feed'), findsOneWidget);
        expect(find.text('Directory'), findsOneWidget);
        expect(find.text('Network'), findsOneWidget);
        expect(find.text('Profile'), findsOneWidget);
        expect(find.text('Post'), findsOneWidget);
        expect(find.text('Menu'), findsOneWidget);
        expect(find.byTooltip('Account Menu'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byTooltip('Account Menu'));
        await tester.pumpAndSettle();

        expect(find.text('Sign Out'), findsOneWidget);
        expect(find.text('Delete Account'), findsOneWidget);
        expect(find.text('Terms & Conditions'), findsWidgets);
        expect(find.text('Privacy Policy'), findsWidgets);
        expect(find.text('Text Size: Normal'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Manually collapsed desktop sidebar retains Menu button and labels',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: HomeNavigationScreen()),
        );
        await tester.pump();

        await tester.tap(find.byTooltip('Collapse sidebar'));
        await tester.pumpAndSettle();

        expect(find.text('Post'), findsOneWidget);
        expect(find.text('Menu'), findsOneWidget);
        expect(find.byTooltip('Account Menu'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Mobile Directory and Network tabs expose Account Menu in AppBar at 390x844',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: HomeNavigationScreen()),
        );
        await tester.pump();

        expect(find.byTooltip('Account Menu'), findsOneWidget);

        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text('Directory'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byTooltip('Account Menu'), findsWidgets);
        expect(tester.takeException(), isNull);

        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text('Network'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byTooltip('Account Menu'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Issue 12: Tab Back History & Onboarding Return Label', () {
    testWidgets(
      'Popping route steps backwards through visited shell tabs before exiting',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: HomeNavigationScreen()),
        );
        await tester.pumpAndSettle();

        expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 0);

        await tester.tap(find.text('Directory'));
        await tester.pumpAndSettle();
        expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 1);

        await tester.tap(find.text('My Network'));
        await tester.pumpAndSettle();
        expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 2);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 1);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 0);
      },
    );

    testWidgets(
      'OnboardingWizardScreen supports custom backButtonLabel',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: OnboardingWizardScreen(
              backButtonLabel: 'Back to Feed',
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Back to Feed'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Issue 13: Responsive Feed Hierarchy & Legal Links Visibility', () {
    testWidgets(
      '390x844 mobile places feed stream above WBHS Noticeboard and shows footer links',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: HomeNavigationScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.text('No Posts on the Network Yet'), findsOneWidget);
        expect(find.text('WBHS Noticeboard'), findsOneWidget);
        expect(find.textContaining('Waitaki Heritage'), findsOneWidget);
        expect(find.text('Terms & Conditions'), findsOneWidget);

        final feedY =
            tester.getTopLeft(find.text('No Posts on the Network Yet')).dy;
        final noticeY = tester.getTopLeft(find.text('WBHS Noticeboard')).dy;
        expect(feedY, lessThan(noticeY));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '768x1024 tablet places feed stream above Noticeboard and shows footer links',
      (tester) async {
        tester.view.physicalSize = const Size(768, 1024);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: HomeNavigationScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.text('No Posts on the Network Yet'), findsOneWidget);
        expect(find.text('WBHS Noticeboard'), findsOneWidget);
        expect(find.text('Terms & Conditions'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '900x800 uses two-column layout showing Heritage, Suggestions, Noticeboard, and Legal links',
      (tester) async {
        tester.view.physicalSize = const Size(900, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: HomeNavigationScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.text('Waitaki Heritage'), findsOneWidget);
        expect(find.text('Old Boys to Connect With'), findsOneWidget);
        expect(find.text('WBHS Noticeboard'), findsOneWidget);
        expect(find.text('Terms & Conditions'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Issue 14: Web Zoom Unblocked & In-App Text Scaling', () {
    test('web/index.html enables pinch-zoom and avoids user-scalable=no', () {
      final html = File('web/index.html').readAsStringSync();
      final viewportMatch = RegExp(
        r'<meta\s+name="viewport"\s+content="([^"]+)"',
      ).firstMatch(html);
      expect(viewportMatch, isNotNull);
      final viewportContent = viewportMatch!.group(1)!;
      expect(viewportContent, isNot(contains('user-scalable=no')));
      expect(viewportContent, isNot(contains('maximum-scale=1.0')));
      expect(viewportContent, contains('user-scalable=yes'));
      expect(html, contains('pinch-zoom'));
    });

    test('ThemeService cycles and persists textScaleFactor across reloads',
        () async {
      final service = ThemeService();
      expect(service.textScaleFactor, 1.0);
      expect(service.textScaleLabel, 'Normal');

      await service.cycleTextScale();
      expect(service.textScaleFactor, 1.15);
      expect(service.textScaleLabel, 'Large');

      await service.cycleTextScale();
      expect(service.textScaleFactor, 1.3);
      expect(service.textScaleLabel, 'Extra Large');

      service.resetForTest();
      expect(service.textScaleFactor, 1.0);
      await service.loadSavedTheme();
      expect(service.textScaleFactor, 1.3);

      await service.cycleTextScale();
      expect(service.textScaleFactor, 1.0);
    });

    testWidgets('Selecting Text Size in Account Menu cycles ThemeService scale',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MaterialApp(home: HomeNavigationScreen()),
      );
      await tester.pump();

      await tester.tap(find.byTooltip('Account Menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Text Size: Normal'));
      await tester.pumpAndSettle();

      expect(ThemeService().textScaleFactor, 1.15);
      expect(ThemeService().textScaleLabel, 'Large');
    });
  });

  group('Issue 15: Keyboard Traversal Order & Avatar Accessibility', () {
    testWidgets(
      'HomeNavigationScreen separates sidebar and main content into OrderedTraversalPolicy groups',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(home: HomeNavigationScreen()),
        );
        await tester.pump();

        final groups = tester.widgetList<FocusTraversalGroup>(
          find.byType(FocusTraversalGroup),
        );
        expect(
          groups.any((g) => g.policy is OrderedTraversalPolicy),
          isTrue,
        );
        expect(find.byType(FocusTraversalOrder), findsWidgets);
        expect(
          find.bySemanticsLabel('Waitaki Old Boys Network Home'),
          findsOneWidget,
        );
      },
    );

    testWidgets('PostCard author avatar has labelled button semantics',
        (tester) async {
      final post = Post(
        id: 'post-1',
        authorId: 'u-1',
        content: 'Hello Waitaki Old Boys!',
        createdAt: DateTime(2026, 5, 1),
        author: Profile(
          id: 'u-1',
          firstName: 'Hamish',
          lastName: 'MacKenzie',
          gradYear: 2012,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PostCard(
              post: post,
              onPostUpdated: () {},
              onPostDeleted: () {},
            ),
          ),
        ),
      );
      await tester.pump();

      expect(
        find.bySemanticsLabel('View Hamish MacKenzie profile'),
        findsOneWidget,
      );
    });
  });

  group('Issue 16: ProfileScreen Explicit Text Labels & Semantics', () {
    for (final size in const [Size(1280, 720), Size(390, 844)]) {
      testWidgets(
        'Pushed self ProfileScreen renders Back, Sign Out, and Photo labels at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() => tester.view.resetPhysicalSize());
          final semanticsHandle = tester.ensureSemantics();

          await tester.pumpWidget(
            MaterialApp(
              home: Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const ProfileScreen(),
                          ),
                        );
                      },
                      child: const Text('Open Profile'),
                    ),
                  ),
                ),
              ),
            ),
          );

          await tester.tap(find.text('Open Profile'));
          await tester.pumpAndSettle();

          expect(find.text('Back'), findsOneWidget);
          expect(find.text('Sign Out'), findsOneWidget);
          expect(find.text('Photo'), findsOneWidget);
          expect(find.byTooltip('Change profile photo'), findsOneWidget);
          expect(
            find.bySemanticsLabel('Change profile photo'),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
          semanticsHandle.dispose();
        },
      );
    }
  });
}
