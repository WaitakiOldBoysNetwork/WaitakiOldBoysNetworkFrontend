import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:waitaki_network/core/utils/snackbar_helper.dart';
import 'package:waitaki_network/models/connection.dart';
import 'package:waitaki_network/models/post.dart';
import 'package:waitaki_network/models/profile.dart';
import 'package:waitaki_network/screens/directory/directory_screen.dart';
import 'package:waitaki_network/screens/feed/create_post_screen.dart';
import 'package:waitaki_network/screens/feed/feed_screen.dart';
import 'package:waitaki_network/screens/feed/widgets/comments_sheet.dart';
import 'package:waitaki_network/screens/feed/widgets/create_post_dialog.dart';
import 'package:waitaki_network/screens/feed/widgets/post_card.dart';
import 'package:waitaki_network/screens/feed/widgets/post_composer_helpers.dart';
import 'package:waitaki_network/services/directory_service.dart';
import 'package:waitaki_network/services/feed_service.dart';

Widget _wrapForTest(Widget child, {Size size = const Size(1280, 800)}) {
  return MediaQuery(
    data: MediaQueryData(size: size),
    child: MaterialApp(home: child),
  );
}

void main() {
  group('Section 4 Pure Helpers (Issues 19, 22, 23, 27, 28)', () {
    test('toggleHashtagText toggles cleanly without duplicate tags or extra spaces', () {
      expect(
        PostComposerHelpers.toggleHashtagText('', '#Reunion2026'),
        '#Reunion2026',
      );
      expect(
        PostComposerHelpers.toggleHashtagText('#Reunion2026', '#Reunion2026'),
        '',
      );
      expect(
        PostComposerHelpers.toggleHashtagText('See you there!', '#Reunion2026'),
        'See you there! #Reunion2026',
      );
      expect(
        PostComposerHelpers.toggleHashtagText(
          'See you there! #Reunion2026',
          '#Reunion2026',
        ),
        'See you there!',
      );
    });

    test('buildFinalPostContent prepends optional reunion event details cleanly', () {
      expect(
        PostComposerHelpers.buildFinalPostContent(
          content: 'Looking forward to catching up! #Reunion2026',
          eventDate: 'Oct 24, 6pm',
          eventLocation: 'Oamaru Opera House',
        ),
        'Event Details (Date: Oct 24, 6pm | Location: Oamaru Opera House)\n\nLooking forward to catching up! #Reunion2026',
      );
      expect(
        PostComposerHelpers.buildFinalPostContent(content: '  Plain update  '),
        'Plain update',
      );
    });

    test('countAcceptedConnections counts only accepted connections', () {
      final conns = <String, Connection>{
        'u1': Connection(
          id: 'c1',
          requesterId: 'me',
          recipientId: 'u1',
          status: ConnectionStatus.accepted,
        ),
        'u2': Connection(
          id: 'c2',
          requesterId: 'me',
          recipientId: 'u2',
          status: ConnectionStatus.pending,
        ),
        'u3': Connection(
          id: 'c3',
          requesterId: 'u3',
          recipientId: 'me',
          status: ConnectionStatus.rejected,
        ),
        'u4': Connection(
          id: 'c4',
          requesterId: 'u4',
          recipientId: 'me',
          status: ConnectionStatus.accepted,
        ),
      };
      expect(countAcceptedConnections(conns), 2);
    });

    test('filterSuggestedOldBoys excludes self, connected, blank, and null-userId profiles', () {
      final profiles = [
        Profile(id: 'me', userId: 'me', firstName: 'Current', lastName: 'User'),
        Profile(id: 'u1', userId: 'u1', firstName: 'Connected', lastName: 'Mate'),
        Profile(id: 'u2', userId: 'u2', firstName: 'Pending', lastName: 'Mate'),
        Profile(id: 'imported', userId: null, firstName: 'Imported', lastName: 'Only'),
        Profile(id: 'blank', userId: 'blank', firstName: '', lastName: ''),
        Profile(id: 'valid1', userId: 'valid1', firstName: 'Hamish', lastName: 'Reid'),
        Profile(id: 'valid2', userId: 'valid2', firstName: 'Tama', lastName: 'Patel'),
      ];
      final connections = {
        'u1': Connection(
          id: 'c1',
          requesterId: 'me',
          recipientId: 'u1',
          status: ConnectionStatus.accepted,
        ),
        'u2': Connection(
          id: 'c2',
          requesterId: 'me',
          recipientId: 'u2',
          status: ConnectionStatus.pending,
        ),
      };

      final filtered = filterSuggestedOldBoys(
        profiles: profiles,
        connections: connections,
        currentUserId: 'me',
        limit: 4,
      );

      expect(filtered.map((p) => p.id).toList(), ['valid1', 'valid2']);
    });

    test('service notifiers and duplicate-connection detector work', () {
      final beforeFeed = FeedService.feedVersion.value;
      FeedService.notifyFeedChanged();
      expect(FeedService.feedVersion.value, beforeFeed + 1);

      final beforeConn = DirectoryService.connectionsVersion.value;
      DirectoryService.invalidateConnectionsCache();
      expect(DirectoryService.connectionsVersion.value, beforeConn + 1);

      expect(
        DirectoryService.isDuplicateConnectionError(
          Exception('PostgrestException(code: 23505, message: duplicate key value)'),
        ),
        isTrue,
      );
      expect(
        DirectoryService.isDuplicateConnectionError(Exception('Network timeout')),
        isFalse,
      );
    });
  });

  group('Section 4 Composer Dialog & Screen (Issues 17, 19, 20, 21, 22)', () {
    testWidgets('CreatePostDialog fits cleanly at 390x844 and validates inline', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(_wrapForTest(const CreatePostDialog(), size: const Size(390, 844)));
      await tester.pumpAndSettle();

      expect(find.text('Publish Post'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Issue 20: inline validation banner shown when empty
      await tester.tap(find.text('Publish Post'));
      await tester.pumpAndSettle();
      expect(
        find.text('Please write something or attach a photo before publishing.'),
        findsOneWidget,
      );
      expect(find.byType(SnackBar), findsNothing);

      // Typing clears validation error
      await tester.enterText(find.byType(TextField).first, 'Hello Waitaki!');
      await tester.pumpAndSettle();
      expect(
        find.text('Please write something or attach a photo before publishing.'),
        findsNothing,
      );
    });

    testWidgets('CreatePostDialog Reunion button toggles tag idempotently and Cancel guards draft', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        _wrapForTest(
          Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => CreatePostDialog.show(ctx),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Issue 22: toggle Reunion twice -> adds then removes cleanly without duplicates
      await tester.tap(find.text('Reunion'));
      await tester.pumpAndSettle();
      var tf = tester.widget<TextField>(find.byType(TextField).last);
      expect(tf.controller?.text, '#Reunion2026');
      expect(find.text('Event date or time (optional)'), findsOneWidget);

      await tester.tap(find.text('Reunion'));
      await tester.pumpAndSettle();
      tf = tester.widget<TextField>(find.byType(TextField).last);
      expect(tf.controller?.text, '');

      // Issue 21: typing text and clicking Cancel prompts Discard draft?
      await tester.enterText(find.byType(TextField).first, 'Draft update');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Discard draft?'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.text('Draft update'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.byType(CreatePostDialog), findsNothing);
    });

    testWidgets('CreatePostDialog honors photo, reunion, and achievement presets', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        _wrapForTest(const CreatePostDialog(preset: PostComposerPreset.achievement)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Share an Achievement'), findsOneWidget);
      final tf = tester.widget<TextField>(find.byType(TextField).first);
      expect(tf.controller?.text, '#WaitakiAchievement');

      await tester.pumpWidget(
        _wrapForTest(const CreatePostDialog(preset: PostComposerPreset.photo)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Share a Photo'), findsOneWidget);
      expect(find.text('Add a caption for your photo...'), findsOneWidget);
    });

    testWidgets('CreatePostScreen shows inline error on empty publish and confirms discard on Close', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        _wrapForTest(const CreatePostScreen(), size: const Size(390, 844)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Post'));
      await tester.pumpAndSettle();
      expect(
        find.text('Please write something or attach a photo before publishing.'),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField).first, 'Mobile draft text');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Discard draft?'), findsOneWidget);
    });
  });

  group('Section 4 Feed, Comments, Directory & Snackbar (Issues 18, 24, 25, 26, 29)', () {
    testWidgets('FeedScreen composer buttons do not clip on 390x844 and shows Refresh control', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        _wrapForTest(const FeedScreen(), size: const Size(390, 844)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Photo'), findsOneWidget);
      expect(find.text('Reunion / Event'), findsOneWidget);
      expect(find.text('Achievement'), findsOneWidget);
      expect(find.text('Recent Updates'), findsOneWidget);
      expect(find.text('Refresh'), findsOneWidget);

      final achievementRect = tester.getRect(find.text('Achievement'));
      expect(achievementRect.right <= 390, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('DirectoryScreen exposes explicit Refresh button in AppBar', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(_wrapForTest(const DirectoryScreen()));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Refresh directory'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('PostCard renders long author name cleanly on 390x844 and validates empty inline comments', (tester) async {
      final post = Post(
        id: 'p1',
        authorId: 'a1',
        content: 'Sample Waitaki update from overseas.',
        createdAt: DateTime.now(),
        author: Profile(
          id: 'a1',
          userId: 'a1',
          firstName: 'Bartholomew',
          lastName: 'MacGillicuddy-Henderson',
          headline: 'Principal Structural Engineer & Alumni Chapter Lead at Waitaki Old Boys Southern District',
          gradYear: 2004,
        ),
        likesCount: 3,
        commentsCount: 0,
      );

      // Mobile author layout check (390x844)
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpWidget(
        _wrapForTest(
          Scaffold(body: SingleChildScrollView(child: PostCard(post: post))),
          size: const Size(390, 844),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Bartholomew MacGillicuddy-Henderson'), findsOneWidget);
      expect(find.text("'04"), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Tablet/Desktop inline comment validation (Issue 25)
      tester.view.physicalSize = const Size(1024, 800);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        _wrapForTest(
          Scaffold(body: SingleChildScrollView(child: PostCard(post: post))),
          size: const Size(1024, 800),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Comment'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Post comment'));
      await tester.pumpAndSettle();

      expect(
        find.text('Please enter a comment before posting.'),
        findsOneWidget,
      );
    });

    testWidgets('CommentsSheet validates empty comment submission inline', (tester) async {
      await tester.pumpWidget(
        _wrapForTest(
          Scaffold(
            body: CommentsSheet(
              postId: 'p1',
              onCommentAdded: () {},
            ),
          ),
          size: const Size(390, 844),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Post comment'));
      await tester.pumpAndSettle();
      expect(
        find.text('Please enter a comment before posting.'),
        findsOneWidget,
      );
    });

    testWidgets('SnackbarHelper uses constrained centered width on wide viewports and edge margin on mobile', (tester) async {
      // Desktop viewport (1280x800) -> width: 420, margin: null
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        _wrapForTest(
          Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => SnackbarHelper.showSuccess(ctx, 'Saved cleanly'),
                child: const Text('Toast'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Toast'));
      await tester.pump();
      final wideSnack = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(wideSnack.width, 420);
      expect(wideSnack.margin, isNull);

      // Mobile viewport (390x844) -> width: null, margin: 16
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpWidget(
        _wrapForTest(
          Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => SnackbarHelper.showSuccess(ctx, 'Saved mobile'),
                child: const Text('ToastMobile'),
              ),
            ),
          ),
          size: const Size(390, 844),
        ),
      );
      await tester.tap(find.text('ToastMobile'));
      await tester.pump();
      final mobileSnack = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(mobileSnack.width, isNull);
      expect(mobileSnack.margin, const EdgeInsets.all(16));
    });
  });
}
