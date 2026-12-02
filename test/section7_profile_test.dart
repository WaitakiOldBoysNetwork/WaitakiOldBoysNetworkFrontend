import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:waitaki_network/models/profile.dart';
import 'package:waitaki_network/screens/profile/edit_profile_screen.dart';
import 'package:waitaki_network/screens/profile/profile_screen.dart';
import 'package:waitaki_network/services/feed_service.dart';
import 'package:waitaki_network/services/profile_service.dart';

Widget _wrap(Widget child, {Size size = const Size(1280, 900)}) {
  return MediaQuery(
    data: MediaQueryData(size: size),
    child: MaterialApp(home: child),
  );
}

void main() {
  group('Section 7 Reactivity & Validators (Issues 42, 48, 49)', () {
    test('Issue 42: ProfileService.notifyProfileChanged increments version and clears feed author cache', () {
      FeedService.setCachedAuthorForTest(
        'u1',
        Profile(id: 'u1', firstName: 'Wiremu', lastName: 'Ngata'),
      );
      expect(FeedService.authorCacheSize, greaterThan(0));

      final before = ProfileService.profileVersion.value;
      ProfileService.notifyProfileChanged();
      expect(ProfileService.profileVersion.value, before + 1);
      expect(FeedService.authorCacheSize, 0);
    });

    test('Issue 49: EditProfileScreen validators explain Grad Year range, House list, and Age range', () {
      expect(EditProfileScreen.validateGradYear('2040'),
          'Enter a year between 1920 and 2035');
      expect(EditProfileScreen.validateGradYear('1910'),
          'Enter a year between 1920 and 2035');
      expect(EditProfileScreen.validateGradYear('2015'), isNull);
      expect(EditProfileScreen.validateGradYear(''), isNull);

      expect(
        EditProfileScreen.validateHouse('Hogwarts'),
        'Choose a Waitaki house: Don, Founders, Forrester, Lee, Harkness, Milner, or Sutherland',
      );
      expect(EditProfileScreen.validateHouse('Don House'), isNull);
      expect(EditProfileScreen.validateHouse('forrester'), isNull);
      expect(EditProfileScreen.normalizeHouse('forrester house'), 'Forrester');

      expect(
        EditProfileScreen.validateAge('10'),
        'Enter an age between 13 and 100',
      );
      expect(EditProfileScreen.validateAge('60'), isNull);
    });
  });

  group('Section 7 ProfileScreen Display, Mobile Wrap & Privacy (Issues 43, 44, 45)', () {
    testWidgets('Issue 43: Mobile 390x844 wraps full name and Class of YYYY without horizontal overflow', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final tama = Profile(
        id: 'tama-id',
        userId: 'tama-uid',
        firstName: 'Tama',
        lastName: 'Kereopa',
        gradYear: 2019,
        headline: 'Qualified Sparky & Apprentice Mentor',
        city: 'Oamaru',
      );

      await tester.pumpWidget(
        _wrap(
          ProfileScreen(
            userId: 'tama-uid',
            initialProfile: tama,
            currentUserIdOverride: 'tama-uid',
          ),
          size: const Size(390, 844),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tama Kereopa'), findsOneWidget);
      expect(find.text('Class of 2019'), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text('Tama Kereopa'),
          matching: find.byType(Wrap),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Issue 44 & 45: Self profile shows private email/phone indicators, Age, and actual openToHelping text', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final arthurSelf = Profile(
        id: 'arthur-id',
        userId: 'arthur-uid',
        firstName: 'Arthur',
        lastName: 'McCulloch',
        age: 60,
        email: 'arthur@waitakioldboys.co.nz',
        phone: '021 555 0160',
        sharePhoneOnProfile: false,
        shareEmailOnProfile: false,
        openToHelping: 'Career advice & WBHS history',
        lookingFor: 'Reconnecting with 1984 classmates',
      );

      await tester.pumpWidget(
        _wrap(
          ProfileScreen(
            userId: 'arthur-uid',
            initialProfile: arthurSelf,
            currentUserIdOverride: 'arthur-uid',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('60 years old'), findsOneWidget);
      expect(find.text('Career advice & WBHS history'), findsOneWidget);
      expect(find.text('Open to helping fellow Old Boys'), findsNothing);
      expect(find.text('Reconnecting with 1984 classmates'), findsOneWidget);
      expect(find.text('arthur@waitakioldboys.co.nz'), findsOneWidget);
      expect(find.text('021 555 0160'), findsOneWidget);
      expect(find.text('Private — only visible to you'), findsNWidgets(2));
    });

    testWidgets('Issue 44: Other user profile respects independent Email vs Phone sharing toggles', (tester) async {
      final grantEmailOnly = Profile(
        id: 'grant-id',
        userId: 'grant-uid',
        firstName: 'Grant',
        lastName: 'Henderson',
        email: 'grant@waitakioldboys.co.nz',
        phone: '022 555 0103',
        shareEmailOnProfile: true,
        sharePhoneOnProfile: false,
      );

      await tester.pumpWidget(
        _wrap(
          ProfileScreen(
            userId: 'grant-uid',
            initialProfile: grantEmailOnly,
            currentUserIdOverride: 'wiremu-uid',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('grant@waitakioldboys.co.nz'), findsOneWidget);
      expect(find.text('022 555 0103'), findsNothing);
      expect(find.text('Private — only visible to you'), findsNothing);
    });
  });

  group('Section 7 EditProfileScreen Guards, Missing Fields & Validation (Issues 44-49)', () {
    testWidgets('Issue 44, 45, 46, 48, 49: Shows independent privacy toggles, Age/Mentoring/LookingFor, inclusive Industry Other prompt, and unsaved discard dialog', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final profile = Profile(
        id: 'leo-id',
        userId: 'leo-uid',
        firstName: 'Leo',
        lastName: 'Thompson',
        age: 15,
        gradYear: 2027,
        house: 'Lee',
        openToHelping: 'Student study tips',
        lookingFor: 'University engineering mentors',
        shareEmailOnProfile: true,
        sharePhoneOnProfile: false,
      );

      await tester.pumpWidget(
        _wrap(
          Scaffold(
            body: Builder(
              builder: (ctx) => Center(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(ctx).push(
                      MaterialPageRoute(
                        builder: (_) => EditProfileScreen(profile: profile),
                      ),
                    );
                  },
                  child: const Text('Open Edit'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Edit'));
      await tester.pumpAndSettle();

      // Issue 44: independent email & phone toggles
      expect(find.text('Share my contact info'), findsOneWidget);
      expect(find.text('Share email address'), findsOneWidget);
      expect(find.text('Share phone number'), findsOneWidget);

      // Issue 45: Age, Mentoring & Support, Looking For fields present with values
      expect(find.widgetWithText(TextFormField, 'Age'), findsOneWidget);
      expect(find.text('15'), findsOneWidget);
      expect(find.text('Student study tips'), findsOneWidget);
      expect(find.text('University engineering mentors'), findsOneWidget);

      // Issue 48: Industry dropdown includes Student / High School & Retired, and Other prompts custom entry
      final industryBtn = find.byTooltip('Select industry sector');
      await tester.ensureVisible(industryBtn);
      await tester.tap(industryBtn);
      await tester.pumpAndSettle();
      expect(find.text('Student / High School'), findsOneWidget);
      expect(find.text('Retired'), findsOneWidget);
      await tester.tap(find.text('Other'));
      await tester.pumpAndSettle();
      expect(
        find.text('Type your custom industry, study area, or activity'),
        findsOneWidget,
      );

      // Issue 49: Grad Year range & House validation messages
      final gradYearField =
          find.widgetWithText(TextFormField, 'Final Year / Class of');
      await tester.ensureVisible(gradYearField);
      await tester.enterText(gradYearField, '2040');
      final houseField = find.widgetWithText(TextFormField, 'School House');
      await tester.ensureVisible(houseField);
      await tester.enterText(houseField, 'UnknownHouse');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Enter a year between 1920 and 2035'), findsOneWidget);
      expect(
        find.text(
          'Choose a Waitaki house: Don, Founders, Forrester, Lee, Harkness, Milner, or Sutherland',
        ),
        findsOneWidget,
      );

      // Issue 46: Tapping Back with unsaved changes opens Discard confirmation dialog
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Discard unsaved changes?'), findsOneWidget);

      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.byType(EditProfileScreen), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.byType(EditProfileScreen), findsNothing);
    });

    testWidgets('Issue 47: Mobile 390x844 and 412x915 render EditProfileScreen with zero overflow', (tester) async {
      for (final viewport in const [Size(390, 844), Size(412, 915)]) {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          _wrap(
            EditProfileScreen(
              key: ValueKey(viewport),
              profile: Profile(
                id: 'grant-id',
                userId: 'grant-uid',
                firstName: 'Grant',
                lastName: 'Henderson',
                company: 'Henderson Contracting',
                industry: 'Agriculture & Technology',
              ),
            ),
            size: viewport,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  });
}
