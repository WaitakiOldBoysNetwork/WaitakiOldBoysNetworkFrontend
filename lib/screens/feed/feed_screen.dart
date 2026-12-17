import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/error_formatter.dart';
import '../../core/utils/responsive.dart';
import '../../core/utils/snackbar_helper.dart';
import '../../models/connection.dart';
import '../../models/post.dart';
import '../../models/profile.dart';
import '../../models/school_notice.dart';
import '../../services/directory_service.dart';
import '../../services/feed_service.dart';
import '../../services/profile_service.dart';
import '../../services/supabase_service.dart';
import '../legal/legal_screens.dart';
import '../profile/profile_screen.dart';
import 'widgets/create_post_dialog.dart';
import 'widgets/post_card.dart';
import '../../core/constants/app_tokens.dart';

/// Counts only accepted network connections for profile summary stats.
int countAcceptedConnections(Map<String, Connection> connections) {
  return connections.values
      .where((c) => c.status == ConnectionStatus.accepted)
      .length;
}

/// Filters suggested Old Boys to exclude self, pending/accepted connections,
/// unlinked imported records without a registered userId, and blank/placeholder
/// names.
List<Profile> filterSuggestedOldBoys({
  required List<Profile> profiles,
  required Map<String, Connection> connections,
  required String? currentUserId,
  int limit = 4,
}) {
  return profiles.where((p) {
    final userId = p.userId?.trim();
    if (userId == null || userId.isEmpty) return false;
    if (userId == currentUserId || p.id == currentUserId) return false;

    final fullName = p.fullName.trim();
    if (fullName.isEmpty || fullName.toLowerCase() == 'old boy') return false;

    final conn = connections[userId] ?? connections[p.id];
    return conn == null || conn.status == ConnectionStatus.none;
  }).take(limit).toList();
}

class FeedScreen extends StatefulWidget {
  final VoidCallback? onNavigateToProfile;
  final VoidCallback? onNavigateToDirectory;
  final VoidCallback? onNavigateToNetwork;

  const FeedScreen({
    super.key,
    this.onNavigateToProfile,
    this.onNavigateToDirectory,
    this.onNavigateToNetwork,
  });

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final _feedService = FeedService();
  final _profileService = ProfileService();
  final _directoryService = DirectoryService();

  List<Post> _posts = [];
  Profile? _currentProfile;
  List<Profile> _allSuggestedCandidates = [];
  List<Profile> _suggestedOldBoys = [];
  Map<String, Connection> _myConnections = {};
  final Set<String> _connectingIds = {};
  List<SchoolNotice> _notices = SchoolNotice.defaultNotices;

  bool _isLoading = true;
  bool _isRefreshing = false;
  bool _showAllNoticesMobile = false;
  String? _errorMessage;
  int _lastHandledFeedVersion = FeedService.feedVersion.value;
  int _lastHandledConnectionsVersion =
      DirectoryService.connectionsVersion.value;
  int _lastHandledProfileVersion = ProfileService.profileVersion.value;

  @override
  void initState() {
    super.initState();
    FeedService.feedVersion.addListener(_onExternalFeedChanged);
    DirectoryService.connectionsVersion.addListener(_onExternalConnectionsChanged);
    ProfileService.profileVersion.addListener(_onExternalProfileChanged);
    _loadData();
  }

  @override
  void dispose() {
    FeedService.feedVersion.removeListener(_onExternalFeedChanged);
    DirectoryService.connectionsVersion
        .removeListener(_onExternalConnectionsChanged);
    ProfileService.profileVersion.removeListener(_onExternalProfileChanged);
    super.dispose();
  }

  void _onExternalFeedChanged() {
    final currentVersion = FeedService.feedVersion.value;
    if (!mounted || currentVersion == _lastHandledFeedVersion) return;
    _lastHandledFeedVersion = currentVersion;
    _loadData(silent: true);
  }

  void _onExternalConnectionsChanged() {
    final currentVersion = DirectoryService.connectionsVersion.value;
    if (!mounted || currentVersion == _lastHandledConnectionsVersion) return;
    _lastHandledConnectionsVersion = currentVersion;
    _refreshConnections();
  }

  void _onExternalProfileChanged() {
    final currentVersion = ProfileService.profileVersion.value;
    if (!mounted || currentVersion == _lastHandledProfileVersion) return;
    _lastHandledProfileVersion = currentVersion;
    _loadData(silent: true);
  }

  Future<void> _refreshConnections() async {
    try {
      final conns = await _directoryService.getMyConnections();
      if (!mounted) return;
      final curId = SupabaseService.currentUserId;
      setState(() {
        _myConnections = conns;
        _suggestedOldBoys = filterSuggestedOldBoys(
          profiles: _allSuggestedCandidates,
          connections: conns,
          currentUserId: curId,
          limit: 4,
        );
      });
    } catch (_) {}
  }

  Future<void> _loadData({bool silent = false}) async {
    setState(() {
      if (silent) {
        _isRefreshing = true;
      } else {
        _isLoading = true;
      }
      _errorMessage = null;
    });

    _loadSchoolNotices();

    try {
      final results = await Future.wait([
        _feedService.getPosts(),
        _profileService.getCurrentProfile(),
        _directoryService.searchOldBoys(limit: 20),
        _directoryService.getMyConnections(),
      ]);

      if (mounted) {
        final allProfiles = results[2] as List<Profile>;
        final conns = results[3] as Map<String, Connection>;
        final curId = SupabaseService.currentUserId;

        final candidates = filterSuggestedOldBoys(
          profiles: allProfiles,
          connections: conns,
          currentUserId: curId,
          limit: 20,
        );

        setState(() {
          _posts = results[0] as List<Post>;
          _currentProfile = results[1] as Profile?;
          _allSuggestedCandidates = candidates;
          _suggestedOldBoys = candidates.take(4).toList();
          _myConnections = conns;
          _isLoading = false;
          _isRefreshing = false;
          _lastHandledFeedVersion = FeedService.feedVersion.value;
          _lastHandledConnectionsVersion =
              DirectoryService.connectionsVersion.value;
        });
      }
    } catch (e) {
      if (mounted) {
        final friendly = ErrorFormatter.friendlyMessage(
          e,
          fallback: silent
              ? 'Could not refresh the feed right now. Please try again.'
              : 'Could not load the feed right now. Please try again.',
        );
        setState(() {
          if (!silent) {
            _errorMessage = friendly;
          }
          _isLoading = false;
          _isRefreshing = false;
        });
        if (silent) {
          SnackbarHelper.showError(context, friendly);
        }
      }
    }
  }

  Future<void> _openCreatePost([
    PostComposerPreset preset = PostComposerPreset.standard,
  ]) async {
    final versionBefore = FeedService.feedVersion.value;
    final created = await CreatePostDialog.show(context, preset: preset);
    if (created == true && FeedService.feedVersion.value == versionBefore) {
      _loadData(silent: true);
    }
  }

  void _handlePostCommentAdded(String postId) {
    final index = _posts.indexWhere((p) => p.id == postId);
    if (index == -1) return;
    setState(() {
      final existing = _posts[index];
      _posts[index] = existing.copyWith(
        commentsCount: existing.commentsCount + 1,
      );
    });
  }

  Future<void> _handleConnect(Profile profile) async {
    final targetId = profile.userId ?? profile.id;
    setState(() => _connectingIds.add(targetId));

    try {
      await _directoryService.sendConnectionRequest(targetId);
      if (mounted) {
        SnackbarHelper.showSuccess(
          context,
          'Connection request sent to ${profile.fullName}!',
        );
        final conns = await _directoryService.getMyConnections();
        final curId = SupabaseService.currentUserId;
        if (!mounted) return;
        setState(() {
          _myConnections = conns;
          _allSuggestedCandidates
              .removeWhere((p) => (p.userId ?? p.id) == targetId);
          _suggestedOldBoys = filterSuggestedOldBoys(
            profiles: _allSuggestedCandidates,
            connections: conns,
            currentUserId: curId,
            limit: 4,
          );
          _lastHandledConnectionsVersion =
              DirectoryService.connectionsVersion.value;
        });
      }
    } catch (e) {
      if (mounted) {
        if (DirectoryService.isDuplicateConnectionError(e)) {
          SnackbarHelper.showInfo(
            context,
            'Connection request already pending or sent.',
          );
          _allSuggestedCandidates
              .removeWhere((p) => (p.userId ?? p.id) == targetId);
          await _refreshConnections();
        } else {
          SnackbarHelper.showError(
            context,
            'Could not send connection request right now. Please try again.',
          );
        }
      }
    } finally {
      if (mounted) setState(() => _connectingIds.remove(targetId));
    }
  }

  Future<void> _loadSchoolNotices() async {
    if (!SupabaseService.isInitialized) return;
    try {
      final response = await SupabaseService.client
          .from('school_notices')
          .select('id, title, snippet, badge, url, image_url, published_at')
          .order('published_at', ascending: false)
          .limit(5);

      if (mounted && response.isNotEmpty) {
        setState(() {
          _notices = response
              .map<SchoolNotice>((item) => SchoolNotice.fromJson(item))
              .toList();
        });
      }
    } catch (_) {
      // Gracefully retains SchoolNotice.defaultNotices
    }
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else if (mounted) {
        SnackbarHelper.showError(context, 'Could not open link: $url');
      }
    } catch (_) {
      if (mounted) {
        SnackbarHelper.showError(context, 'Could not open link: $url');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg(context),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isMobile = Responsive.isMobileWidth(constraints.maxWidth);
          final isWide = constraints.maxWidth >= 1000;
          final showRight = constraints.maxWidth >= 760;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1240),
              child: RefreshIndicator(
                onRefresh: _loadData,
                color: AppColors.brand(context),
                child: _isLoading
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(40),
                          child: CircularProgressIndicator(
                              color: AppColors.brand(context)),
                        ),
                      )
                    : _errorMessage != null
                        ? _buildErrorView()
                        : SingleChildScrollView(
                            padding: isMobile
                                ? const EdgeInsets.fromLTRB(12, 12, 12, 88)
                                : const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 24,
                                  ),
                            child: FocusTraversalGroup(
                              policy: OrderedTraversalPolicy(),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // 1. Left Column (Desktop Profile & Heritage)
                                  if (isWide) ...[
                                    FocusTraversalOrder(
                                      order: const NumericFocusOrder(1),
                                      child: FocusTraversalGroup(
                                        child: SizedBox(
                                          width: 250,
                                          child: Column(
                                            children: [
                                              _buildLeftProfileCard(),
                                              const SizedBox(height: 16),
                                              _buildHeritageLinksCard(),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 20),
                                  ],

                                  // 2. Center Column (Composer & Feed Stream)
                                  Expanded(
                                    child: FocusTraversalOrder(
                                      order: const NumericFocusOrder(2),
                                      child: FocusTraversalGroup(
                                        child: Column(
                                          children: [
                                            isMobile
                                                ? _buildMobileComposerCard()
                                                : _buildDesktopComposerCard(),
                                            SizedBox(
                                                height: isMobile ? 10 : 12),
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Text(
                                                  'Recent Updates',
                                                  style: TextStyle(
                                                    fontSize: AppFontSize.callout,
                                                    fontWeight: FontWeight.w700,
                                                    color: AppColors.heading(
                                                      context,
                                                    ),
                                                  ),
                                                ),
                                                TextButton.icon(
                                                  onPressed: _isRefreshing
                                                      ? null
                                                      : () => _loadData(
                                                          silent: true,
                                                        ),
                                                  icon: _isRefreshing
                                                      ? const SizedBox(
                                                          width: 14,
                                                          height: 14,
                                                          child:
                                                              CircularProgressIndicator(
                                                            strokeWidth: 2,
                                                          ),
                                                        )
                                                      : const Icon(
                                                          Icons.refresh,
                                                          size: 16,
                                                        ),
                                                  label: Text(
                                                    _isRefreshing
                                                        ? 'Refreshing...'
                                                        : 'Refresh',
                                                  ),
                                                  style: TextButton.styleFrom(
                                                    visualDensity:
                                                        VisualDensity.compact,
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 10,
                                                      vertical: 4,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            SizedBox(
                                                height: isMobile ? 6 : 8),
                                            if (_posts.isEmpty) ...[
                                              _buildEmptyFeedCard(),
                                              if (!showRight &&
                                                  _suggestedOldBoys
                                                      .isNotEmpty) ...[
                                                const SizedBox(height: 12),
                                                _buildMobileSuggestionsStrip(),
                                              ],
                                            ] else ...[
                                              PostCard(
                                                key: ValueKey(_posts.first.id),
                                                post: _posts.first,
                                                onPostUpdated: () =>
                                                    _handlePostCommentAdded(
                                                  _posts.first.id,
                                                ),
                                                onPostDeleted: () {
                                                  setState(() {
                                                    _posts.removeWhere((p) =>
                                                        p.id ==
                                                        _posts.first.id);
                                                  });
                                                },
                                              ),
                                              if (!showRight &&
                                                  _suggestedOldBoys
                                                      .isNotEmpty) ...[
                                                const SizedBox(height: 4),
                                                _buildMobileSuggestionsStrip(),
                                                const SizedBox(height: 12),
                                              ],
                                              ..._posts.skip(1).map(
                                                    (post) => PostCard(
                                                      key: ValueKey(post.id),
                                                      post: post,
                                                      onPostUpdated: () =>
                                                          _handlePostCommentAdded(
                                                        post.id,
                                                      ),
                                                      onPostDeleted: () {
                                                        setState(() {
                                                          _posts.removeWhere(
                                                              (p) =>
                                                                  p.id ==
                                                                  post.id);
                                                        });
                                                      },
                                                    ),
                                                  ),
                                            ],
                                            if (!showRight) ...[
                                              const SizedBox(height: 12),
                                              _buildNoticeboardCard(
                                                  compact: true),
                                              const SizedBox(height: 12),
                                              _buildMobileFooterCard(),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),

                                  // 3. Right Column (Recommendations, Notices, and collapsed Heritage)
                                  if (showRight) ...[
                                    const SizedBox(width: 20),
                                    FocusTraversalOrder(
                                      order: const NumericFocusOrder(3),
                                      child: FocusTraversalGroup(
                                        child: SizedBox(
                                          width: isWide ? 280 : 264,
                                          child: Column(
                                            children: [
                                              if (!isWide) ...[
                                                _buildLeftProfileCard(),
                                                const SizedBox(height: 16),
                                              ],
                                              _buildRightSuggestionsCard(),
                                              const SizedBox(height: 16),
                                              _buildNoticeboardCard(),
                                              if (!isWide) ...[
                                                const SizedBox(height: 16),
                                                _buildHeritageLinksCard(),
                                              ],
                                              const SizedBox(height: 16),
                                              _buildDesktopFooter(),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
              ),
            ),
          );
        },
      ),
    );
  }

  // Left Column: User Profile Card
  Widget _buildLeftProfileCard() {
    final profile = _currentProfile;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Navy Banner
          Container(
            height: 68,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.navyDark, AppColors.navyPrimary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -32),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  // Avatar
                  GestureDetector(
                    onTap: widget.onNavigateToProfile,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: AppColors.card(context), width: 3),
                      ),
                      child: CircleAvatar(
                        radius: 34,
                        backgroundColor:
                            AppColors.brand(context).withValues(alpha: 0.12),
                        backgroundImage: (profile?.avatarUrl != null &&
                                profile!.avatarUrl!.isNotEmpty)
                            ? CachedNetworkImageProvider(profile.avatarUrl!)
                            : null,
                        child: (profile?.avatarUrl == null ||
                                profile!.avatarUrl!.isEmpty)
                            ? Text(
                                profile?.initials ?? 'OB',
                                style: TextStyle(
                                  fontSize: AppFontSize.headline,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.brand(context),
                                ),
                              )
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    profile?.fullName ?? 'Waitakian Old Boy',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: AppFontSize.headline,
                      fontWeight: FontWeight.bold,
                      color: AppColors.heading(context),
                    ),
                  ),
                  if (profile?.gradYear != null) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.goldAccent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Text(
                        'Class of ${profile!.gradYear}',
                        style: TextStyle(
                          fontSize: AppFontSize.caption2,
                          fontWeight: FontWeight.bold,
                          color: AppColors.isDark(context)
                              ? AppColors.goldAccent
                              : AppColors.goldDark,
                        ),
                      ),
                    ),
                  ],
                  if (profile?.headline != null &&
                      profile!.headline!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      profile.headline!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: AppFontSize.caption,
                        color: AppColors.subtext(context),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 14),
                  const Divider(height: 1),
                  const SizedBox(height: 10),
                  // Quick stats
                  InkWell(
                    onTap: widget.onNavigateToNetwork,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'My Network',
                            style: TextStyle(
                              fontSize: AppFontSize.footnote,
                              color: AppColors.subtext(context),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            '${countAcceptedConnections(_myConnections)}',
                            style: TextStyle(
                              fontSize: AppFontSize.footnote,
                              fontWeight: FontWeight.bold,
                              color: AppColors.brand(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: widget.onNavigateToProfile,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        visualDensity: VisualDensity.compact,
                      ),
                      child: const Text('View Full Profile'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Left Column: Heritage Links Card
  Widget _buildHeritageLinksCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.account_balance_rounded,
                  color: AppColors.brand(context),
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Waitaki Heritage',
                    style: TextStyle(
                      fontSize: AppFontSize.callout,
                      fontWeight: FontWeight.bold,
                      color: AppColors.heading(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Quanti Est Sapere • Est. 1883\nOamaru, North Otago',
              style: TextStyle(
                fontSize: AppFontSize.caption,
                color: AppColors.subtext(context),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 8),
            _buildQuickLink(
              icon: Icons.people_outline,
              label: 'Browse Directory',
              onTap: widget.onNavigateToDirectory,
            ),
            _buildQuickLink(
              icon: Icons.public,
              label: 'Official WBHS Website',
              onTap: () => _openUrl('https://www.waitakibhs.school.nz'),
              isExternal: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickLink({
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
    bool isExternal = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
        child: Row(
          children: [
            Icon(icon, size: 16, color: AppColors.brand(context)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: AppFontSize.footnote,
                  fontWeight: FontWeight.w500,
                  color: AppColors.body(context),
                ),
              ),
            ),
            Icon(
              isExternal ? Icons.open_in_new : Icons.chevron_right,
              size: isExternal ? 13 : 16,
              color: AppColors.muted(context),
            ),
          ],
        ),
      ),
    );
  }

  // Center Column: Compact Mobile Composer Card
  Widget _buildComposerQuickActions({bool compact = false}) {
    final textStyle = TextStyle(
      fontWeight: FontWeight.w600,
      fontSize: compact ? AppFontSize.footnote : AppFontSize.callout,
    );
    final padding = compact
        ? const EdgeInsets.symmetric(horizontal: 10, vertical: 6)
        : const EdgeInsets.symmetric(horizontal: 12, vertical: 8);

    return Wrap(
      spacing: compact ? 4 : 8,
      runSpacing: 4,
      alignment: WrapAlignment.spaceEvenly,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        TextButton.icon(
          onPressed: () => _openCreatePost(PostComposerPreset.photo),
          style: TextButton.styleFrom(
            padding: padding,
            visualDensity: compact ? VisualDensity.compact : null,
          ),
          icon: Icon(
            Icons.image_outlined,
            size: compact ? 17 : 19,
            color: AppColors.brand(context),
          ),
          label: Text('Photo', style: textStyle),
        ),
        TextButton.icon(
          onPressed: () => _openCreatePost(PostComposerPreset.reunion),
          style: TextButton.styleFrom(
            padding: padding,
            visualDensity: compact ? VisualDensity.compact : null,
          ),
          icon: Icon(
            Icons.event_note_outlined,
            size: compact ? 17 : 19,
            color: AppColors.isDark(context)
                ? AppColors.goldAccent
                : AppColors.goldDark,
          ),
          label: Text('Reunion / Event', style: textStyle),
        ),
        TextButton.icon(
          onPressed: () => _openCreatePost(PostComposerPreset.achievement),
          style: TextButton.styleFrom(
            padding: padding,
            visualDensity: compact ? VisualDensity.compact : null,
          ),
          icon: Icon(
            Icons.article_outlined,
            size: compact ? 17 : 19,
            color: AppColors.danger(context),
          ),
          label: Text('Achievement', style: textStyle),
        ),
      ],
    );
  }

  Widget _buildMobileComposerCard() {
    final profile = _currentProfile;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
        child: Column(
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: widget.onNavigateToProfile,
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor:
                        AppColors.brand(context).withValues(alpha: 0.12),
                    backgroundImage: (profile?.avatarUrl != null &&
                            profile!.avatarUrl!.isNotEmpty)
                        ? CachedNetworkImageProvider(profile.avatarUrl!)
                        : null,
                    child: (profile?.avatarUrl == null ||
                            profile!.avatarUrl!.isEmpty)
                        ? Text(
                            profile?.initials ?? 'OB',
                            style: TextStyle(
                              fontSize: AppFontSize.caption2,
                              fontWeight: FontWeight.bold,
                              color: AppColors.brand(context),
                            ),
                          )
                        : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: () => _openCreatePost(PostComposerPreset.standard),
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.cardMuted(context),
                        borderRadius: BorderRadius.circular(AppRadius.xl),
                        border: Border.all(color: AppColors.line(context)),
                      ),
                      child: Text(
                        'Share an update with Old Boys...',
                        style: TextStyle(
                          fontSize: AppFontSize.footnote,
                          color: AppColors.muted(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  onPressed: () => _openCreatePost(PostComposerPreset.photo),
                  tooltip: 'Share Photo',
                  icon: Icon(
                    Icons.image_outlined,
                    color: AppColors.brand(context),
                    size: 22,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Divider(height: 1),
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: _buildComposerQuickActions(compact: true),
            ),
          ],
        ),
      ),
    );
  }

  // Center Column: Desktop Composer Card
  Widget _buildDesktopComposerCard() {
    final profile = _currentProfile;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor:
                      AppColors.brand(context).withValues(alpha: 0.12),
                  backgroundImage: (profile?.avatarUrl != null &&
                          profile!.avatarUrl!.isNotEmpty)
                      ? CachedNetworkImageProvider(profile.avatarUrl!)
                      : null,
                  child: (profile?.avatarUrl == null ||
                          profile!.avatarUrl!.isEmpty)
                      ? Text(
                          profile?.initials ?? 'OB',
                          style: TextStyle(
                            fontSize: AppFontSize.caption,
                            fontWeight: FontWeight.bold,
                            color: AppColors.brand(context),
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () => _openCreatePost(PostComposerPreset.standard),
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.cardMuted(context),
                        borderRadius: BorderRadius.circular(AppRadius.xl),
                        border: Border.all(color: AppColors.line(context)),
                      ),
                      child: Text(
                        'Share an update, news, or milestone with fellow Old Boys...',
                        style: TextStyle(
                          fontSize: AppFontSize.callout,
                          color: AppColors.muted(context),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: _buildComposerQuickActions(),
            ),
          ],
        ),
      ),
    );
  }

  // Right Column: Suggested Old Boys
  Widget _buildRightSuggestionsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Old Boys to Connect With',
                    style: TextStyle(
                      fontSize: AppFontSize.callout,
                      fontWeight: FontWeight.bold,
                      color: AppColors.heading(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                InkWell(
                  onTap: widget.onNavigateToDirectory,
                  child: Text(
                    'View all',
                    style: TextStyle(
                      fontSize: AppFontSize.caption,
                      fontWeight: FontWeight.w600,
                      color: AppColors.brand(context),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (_suggestedOldBoys.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'All caught up with suggestions!',
                  style: TextStyle(fontSize: AppFontSize.caption, color: AppColors.muted(context)),
                ),
              )
            else
              ..._suggestedOldBoys.map(
                (p) => _buildSuggestionItem(p),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionItem(Profile profile) {
    final targetId = profile.userId ?? profile.id;
    final isConnecting = _connectingIds.contains(targetId);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            button: true,
            label: 'View ${profile.fullName} profile',
            excludeSemantics: true,
            child: InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ProfileScreen(
                      userId: targetId,
                      initialProfile: profile,
                    ),
                  ),
                );
              },
              child: CircleAvatar(
                radius: 18,
                backgroundColor:
                    AppColors.brand(context).withValues(alpha: 0.12),
                backgroundImage: (profile.avatarUrl != null &&
                        profile.avatarUrl!.isNotEmpty)
                    ? CachedNetworkImageProvider(profile.avatarUrl!)
                    : null,
                child: (profile.avatarUrl == null || profile.avatarUrl!.isEmpty)
                    ? Text(
                        profile.initials,
                        style: TextStyle(
                          fontSize: AppFontSize.caption2,
                          fontWeight: FontWeight.bold,
                          color: AppColors.brand(context),
                        ),
                      )
                    : null,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ProfileScreen(
                          userId: targetId,
                          initialProfile: profile,
                        ),
                      ),
                    );
                  },
                  child: Text(
                    profile.fullName,
                    style: TextStyle(
                      fontSize: AppFontSize.footnote,
                      fontWeight: FontWeight.w700,
                      color: AppColors.heading(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (profile.gradYear != null)
                  Text(
                    'Class of ${profile.gradYear}',
                    style: TextStyle(
                      fontSize: AppFontSize.caption2,
                      color: AppColors.isDark(context)
                          ? AppColors.goldAccent
                          : AppColors.goldDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                if (profile.headline != null && profile.headline!.isNotEmpty)
                  Text(
                    profile.headline!,
                    style: TextStyle(
                      fontSize: AppFontSize.caption2,
                      color: AppColors.subtext(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 28,
                  child: OutlinedButton.icon(
                    onPressed: isConnecting ? null : () => _handleConnect(profile),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: isConnecting
                        ? const SizedBox(
                            width: 10,
                            height: 10,
                            child: CircularProgressIndicator(strokeWidth: 1.5),
                          )
                        : const Icon(Icons.person_add_alt_1, size: 13),
                    label: const Text(
                      'Connect',
                      style: TextStyle(fontSize: AppFontSize.caption, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Mobile Horizontal Suggested Old Boys Strip
  Widget _buildMobileSuggestionsStrip() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Old Boys to Connect With',
                style: TextStyle(
                  fontSize: AppFontSize.callout,
                  fontWeight: FontWeight.bold,
                  color: AppColors.heading(context),
                ),
              ),
              InkWell(
                onTap: widget.onNavigateToDirectory,
                borderRadius: BorderRadius.circular(AppRadius.xs),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Text(
                    'View all',
                    style: TextStyle(
                      fontSize: AppFontSize.footnote,
                      fontWeight: FontWeight.w600,
                      color: AppColors.brand(context),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 172,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _suggestedOldBoys.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final profile = _suggestedOldBoys[index];
              final targetId = profile.userId ?? profile.id;
              final isConnecting = _connectingIds.contains(targetId);

              return SizedBox(
                width: 160,
                child: Card(
                  margin: EdgeInsets.zero,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProfileScreen(
                            userId: targetId,
                            initialProfile: profile,
                          ),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: AppColors.brand(context)
                                .withValues(alpha: 0.12),
                            backgroundImage: (profile.avatarUrl != null &&
                                    profile.avatarUrl!.isNotEmpty)
                                ? CachedNetworkImageProvider(profile.avatarUrl!)
                                : null,
                            child: (profile.avatarUrl == null ||
                                    profile.avatarUrl!.isEmpty)
                                ? Text(
                                    profile.initials,
                                    style: TextStyle(
                                      fontSize: AppFontSize.caption,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.brand(context),
                                    ),
                                  )
                                : null,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            profile.fullName,
                            style: TextStyle(
                              fontSize: AppFontSize.footnote,
                              fontWeight: FontWeight.w700,
                              color: AppColors.heading(context),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                          ),
                          if (profile.gradYear != null)
                            Text(
                              'Class of ${profile.gradYear}',
                              style: TextStyle(
                                fontSize: AppFontSize.caption2,
                                color: AppColors.isDark(context)
                                    ? AppColors.goldAccent
                                    : AppColors.goldDark,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                            )
                          else if (profile.headline != null &&
                              profile.headline!.isNotEmpty)
                            Text(
                              profile.headline!,
                              style: TextStyle(
                                fontSize: AppFontSize.caption2,
                                color: AppColors.subtext(context),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          const Spacer(),
                          SizedBox(
                            width: double.infinity,
                            height: 28,
                            child: OutlinedButton(
                              onPressed: isConnecting
                                  ? null
                                  : () => _handleConnect(profile),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                              child: isConnecting
                                  ? const SizedBox(
                                      width: 12,
                                      height: 12,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 1.5,
                                      ),
                                    )
                                  : const Text(
                                      'Connect',
                                      style: TextStyle(
                                        fontSize: AppFontSize.caption,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // Right Column: Noticeboard
  Widget _buildNoticeboardCard({bool compact = false}) {
    final visibleCount =
        compact && !_showAllNoticesMobile && _notices.length > 2
            ? 2
            : _notices.length;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(compact ? 14 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.campaign_rounded,
                  color: AppColors.danger(context),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'WBHS Noticeboard',
                    style: TextStyle(
                      fontSize: AppFontSize.callout,
                      fontWeight: FontWeight.bold,
                      color: AppColors.heading(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                InkWell(
                  onTap: () => _openUrl('https://hail.to/waitaki-boys-high-school'),
                  borderRadius: BorderRadius.circular(AppRadius.xs),
                  child: Tooltip(
                    message: 'Open WBHS on Hail.to',
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'hail.to',
                            style: TextStyle(
                              fontSize: AppFontSize.caption2,
                              fontWeight: FontWeight.bold,
                              color: AppColors.brand(context),
                            ),
                          ),
                          const SizedBox(width: 3),
                          Icon(
                            Icons.open_in_new,
                            size: 11,
                            color: AppColors.brand(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (int i = 0; i < visibleCount; i++) ...[
              if (i > 0) const Divider(height: 16),
              _buildNoticeItem(
                title: _notices[i].title,
                snippet: _notices[i].snippet,
                badge: _notices[i].badge,
                url: _notices[i].url,
              ),
            ],
            if (compact && _notices.length > 2) ...[
              const SizedBox(height: 8),
              Center(
                child: TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _showAllNoticesMobile = !_showAllNoticesMobile;
                    });
                  },
                  icon: Icon(
                    _showAllNoticesMobile
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 18,
                  ),
                  label: Text(
                    _showAllNoticesMobile
                        ? 'Show less'
                        : 'Show all (${_notices.length})',
                  ),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            InkWell(
              onTap: () => _openUrl('https://hail.to/waitaki-boys-high-school'),
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                decoration: BoxDecoration(
                  color: AppColors.brand(context).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(
                    color: AppColors.brand(context).withValues(alpha: 0.18),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.newspaper_rounded,
                      size: 14,
                      color: AppColors.brand(context),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Browse all articles on Hail.to',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: AppFontSize.caption,
                          fontWeight: FontWeight.w600,
                          color: AppColors.brand(context),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.open_in_new,
                      size: 11,
                      color: AppColors.brand(context),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileFooterCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.account_balance_rounded,
                  color: AppColors.brand(context),
                  size: 17,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Waitaki Heritage • Quanti Est Sapere',
                    style: TextStyle(
                      fontSize: AppFontSize.footnote,
                      fontWeight: FontWeight.bold,
                      color: AppColors.heading(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _buildQuickLink(
              icon: Icons.public,
              label: 'Official WBHS Website',
              onTap: () => _openUrl('https://www.waitakibhs.school.nz'),
              isExternal: true,
            ),
            const Divider(height: 16),
            const LegalLinksFooter(
              textAlign: TextAlign.start,
              showPrefixText: false,
            ),
            const SizedBox(height: 6),
            Text(
              '© 2026 Waitaki Boys\' High School Old Boys\' Association.',
              style: TextStyle(
                fontSize: AppFontSize.caption2,
                color: AppColors.muted(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoticeItem({
    required String title,
    required String snippet,
    required String badge,
    String? url,
  }) {
    return InkWell(
      onTap: url != null ? () => _openUrl(url) : null,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.brand(context).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(
                      fontSize: AppFontSize.caption2,
                      fontWeight: FontWeight.bold,
                      color: AppColors.brand(context),
                    ),
                  ),
                ),
                if (url != null) ...[
                  const Spacer(),
                  Icon(
                    Icons.open_in_new,
                    size: 12,
                    color: AppColors.subtext(context),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: AppFontSize.footnote,
                fontWeight: FontWeight.bold,
                color: AppColors.heading(context),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              snippet,
              style: TextStyle(
                fontSize: AppFontSize.caption,
                color: AppColors.subtext(context),
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Right Column: Desktop Footer
  Widget _buildDesktopFooter() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quanti Est Sapere — "How great it is to be wise"',
            style: TextStyle(
              fontSize: AppFontSize.caption,
              fontStyle: FontStyle.italic,
              color: AppColors.muted(context),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          const LegalLinksFooter(
            textAlign: TextAlign.start,
            showPrefixText: false,
          ),
          const SizedBox(height: 6),
          Text(
            '© 2026 Waitaki Boys\' High School Old Boys\' Association. All rights reserved.',
            style: TextStyle(
              fontSize: AppFontSize.caption2,
              color: AppColors.muted(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyFeedCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.mark_chat_unread_outlined,
                size: 54,
                color: AppColors.muted(context),
              ),
              const SizedBox(height: 16),
              Text(
                'No Posts on the Network Yet',
                style: TextStyle(
                  fontSize: AppFontSize.headline,
                  fontWeight: FontWeight.bold,
                  color: AppColors.heading(context),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Be the first to share a post, school memory, student update, or reunion news with fellow Waitakians!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: AppFontSize.callout,
                  color: AppColors.subtext(context),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _openCreatePost,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Create First Post'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline,
                size: 48, color: AppColors.danger(context)),
            const SizedBox(height: 16),
            const Text(
              'Error Loading Feed',
              style: TextStyle(fontSize: AppFontSize.headline, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.subtext(context)),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _loadData,
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}
