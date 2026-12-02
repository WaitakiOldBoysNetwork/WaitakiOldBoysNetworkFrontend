import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../core/constants/app_colors.dart';
import '../core/utils/responsive.dart';
import '../models/profile.dart';
import '../services/auth_service.dart';
import '../services/directory_service.dart';
import '../services/feed_service.dart';
import '../services/profile_service.dart';
import '../services/supabase_service.dart';
import '../services/theme_service.dart';
import 'directory/directory_screen.dart';
import 'feed/feed_screen.dart';
import 'feed/widgets/create_post_dialog.dart';
import 'legal/legal_screens.dart';
import 'network/connections_screen.dart';
import 'onboarding/onboarding_wizard_screen.dart';
import 'profile/profile_screen.dart';

class HomeNavigationScreen extends StatefulWidget {
  final int initialIndex;
  @visibleForTesting
  final int? initialPendingCount;

  const HomeNavigationScreen({
    super.key,
    this.initialIndex = 0,
    this.initialPendingCount,
  });

  @override
  State<HomeNavigationScreen> createState() => _HomeNavigationScreenState();
}

class _HomeNavigationScreenState extends State<HomeNavigationScreen> {
  static const List<String> _tabRoutes = [
    '/feed',
    '/directory',
    '/network',
    '/profile',
  ];

  late int _currentIndex;
  final List<int> _tabHistory = [];
  int _pendingCount = 0;
  bool _isCollapsed = false;
  Profile? _currentProfile;
  bool _hasIncompleteOnboarding = false;
  int _incompleteStep = 2;

  final _directoryService = DirectoryService();
  final _profileService = ProfileService();
  final _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pendingCount = widget.initialPendingCount ?? 0;
    _tabHistory.add(_currentIndex);
    DirectoryService.connectionsVersion.addListener(_onConnectionsChanged);
    ProfileService.profileVersion.addListener(_onProfileChanged);
    _checkPendingRequests();
    _loadProfile();
  }

  @override
  void dispose() {
    DirectoryService.connectionsVersion.removeListener(_onConnectionsChanged);
    ProfileService.profileVersion.removeListener(_onProfileChanged);
    super.dispose();
  }

  void _onConnectionsChanged() {
    if (mounted) {
      _checkPendingRequests();
    }
  }

  void _onProfileChanged() {
    if (mounted) {
      _loadProfile(forceRefresh: true);
    }
  }

  Future<void> _checkPendingRequests() async {
    if (widget.initialPendingCount != null && !SupabaseService.isInitialized) {
      return;
    }
    try {
      final count = await _directoryService.getPendingRequestCount();
      if (mounted) {
        setState(() {
          _pendingCount = count;
        });
      }
    } catch (_) {}
  }

  Future<void> _loadProfile({bool forceRefresh = false}) async {
    try {
      final profile = await _profileService.getCurrentProfile(
        forceRefresh: forceRefresh,
      );
      if (mounted && profile != null) {
        final hasName = (profile.firstName != null &&
                profile.firstName!.trim().isNotEmpty) ||
            (profile.lastName != null &&
                profile.lastName!.trim().isNotEmpty);
        final hasAge = profile.age != null;
        final hasPhone =
            profile.phone != null && profile.phone!.trim().isNotEmpty;
        final hasHouse =
            profile.house != null && profile.house!.trim().isNotEmpty;

        final isCompleted = profile.isOnboarded == true ||
            (hasName && hasAge && hasPhone) ||
            (hasName && hasHouse);

        final step = profile.onboardingStep ?? 1;

        setState(() {
          _currentProfile = profile;
          _hasIncompleteOnboarding = !isCompleted;
          _incompleteStep = step;
        });

        // If user accessed /directory directly while onboarding is incomplete, reset tab and redirect immediately
        if (!isCompleted && _currentIndex == 1) {
          setState(() {
            _currentIndex = 0;
            _tabHistory
              ..clear()
              ..add(0);
          });
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _resumeOnboarding();
          });
        }
      }
    } catch (_) {}
  }

  void _resumeOnboarding() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OnboardingWizardScreen(
          initialEmail: _currentProfile?.email,
          initialPhone: _currentProfile?.phone,
          initialStep: _incompleteStep,
          backButtonLabel: 'Back to Feed',
          onCompleted: () {
            Navigator.of(context).pop();
            setState(() {
              _hasIncompleteOnboarding = false;
              _currentIndex = 0;
              _tabHistory
                ..clear()
                ..add(0);
            });
            _loadProfile();
          },
        ),
      ),
    );
  }

  void _navigateToIndex(int index, {bool recordHistory = true}) {
    if (index == 1 && _hasIncompleteOnboarding) {
      // Protect /directory route
      _resumeOnboarding();
      return;
    }

    if (index != _currentIndex) {
      setState(() => _currentIndex = index);
      if (recordHistory) {
        _tabHistory.add(index);
        if (_tabHistory.length > 50) {
          _tabHistory.removeAt(0);
        }
        try {
          SystemNavigator.routeInformationUpdated(
            uri: Uri(path: _tabRoutes[index]),
            replace: false,
          );
        } catch (_) {}
      }
    }
    if (index == 2) {
      _checkPendingRequests();
    }
    if (index == 3) {
      _loadProfile();
    }
  }

  void _popTabHistory() {
    if (_tabHistory.length <= 1) return;
    setState(() {
      _tabHistory.removeLast();
      _currentIndex = _tabHistory.last;
    });
    try {
      SystemNavigator.routeInformationUpdated(
        uri: Uri(path: _tabRoutes[_currentIndex]),
        replace: true,
      );
    } catch (_) {}
    if (_currentIndex == 2) {
      _checkPendingRequests();
    }
    if (_currentIndex == 3) {
      _loadProfile();
    }
  }

  Future<void> _openCreatePost() async {
    final created = await CreatePostDialog.show(context);
    if (created == true) {
      FeedService.notifyFeedChanged();
      _navigateToIndex(0);
    }
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.danger(ctx).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.logout_rounded,
                color: AppColors.danger(ctx),
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Sign Out',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.heading(ctx),
              ),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to sign out of the Waitaki Old Boys Network?',
          style: TextStyle(color: AppColors.subtext(ctx), fontSize: 14),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.subtext(ctx),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.crimson,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Sign Out',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _authService.signOut();
    }
  }

  Future<void> _confirmDeleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.danger(ctx).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.delete_forever_rounded,
                color: AppColors.danger(ctx),
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Delete Account?',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: AppColors.heading(ctx),
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'This action is irreversible. All of your profile details, Waitaki heritage information, posts, comments, likes, and connections will be permanently wiped.',
          style: TextStyle(fontSize: 13.5, color: AppColors.subtext(ctx), height: 1.4),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.crimson,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            child: const Text(
              'Permanently Delete',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _profileService.deleteAccount();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Your account has been permanently deleted.'),
              backgroundColor: AppColors.navyDark,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to delete account: $e'),
              backgroundColor: AppColors.crimson,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);
    final isAutoCompact = Responsive.isTablet(context);
    final isCompact = isAutoCompact || _isCollapsed;

    final screens = [
      FeedScreen(
        onNavigateToProfile: () => _navigateToIndex(3),
        onNavigateToDirectory: () => _navigateToIndex(1),
        onNavigateToNetwork: () => _navigateToIndex(2),
      ),
      DirectoryScreen(
        appBarActions:
            isMobile ? [_buildAccountMenuButton(showLabel: false)] : null,
      ),
      ConnectionsScreen(
        onPendingCountChanged: (count) {
          if (mounted && _pendingCount != count) {
            setState(() => _pendingCount = count);
          }
        },
        appBarActions:
            isMobile ? [_buildAccountMenuButton(showLabel: false)] : null,
      ),
      const ProfileScreen(),
    ];

    if (isMobile) {
      return PopScope(
        canPop: _tabHistory.length <= 1,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _popTabHistory();
        },
        child: Scaffold(
          backgroundColor: AppColors.bg(context),
          appBar: _currentIndex == 0 ? _buildMobileFeedAppBar() : null,
          body: Column(
            children: [
              if (_hasIncompleteOnboarding)
                _buildIncompleteOnboardingBanner(isMobile: true),
              Expanded(
                child: IndexedStack(
                  index: _currentIndex,
                  children: screens,
                ),
              ),
            ],
          ),
          floatingActionButton: _currentIndex == 0
              ? FloatingActionButton(
                  onPressed: _openCreatePost,
                  backgroundColor: AppColors.navyPrimary,
                  foregroundColor: AppColors.goldAccent,
                  tooltip: 'Share Post',
                  child: const Icon(Icons.add_rounded),
                )
              : null,
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: AppColors.line(context), width: 1),
              ),
            ),
            child: NavigationBar(
              selectedIndex: _currentIndex,
              onDestinationSelected: _navigateToIndex,
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.feed_outlined),
                  selectedIcon: Icon(Icons.feed_rounded),
                  label: 'Feed',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.people_outline_rounded),
                  selectedIcon: Icon(Icons.people_alt_rounded),
                  label: 'Directory',
                ),
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: _pendingCount > 0,
                    label: Text('$_pendingCount'),
                    backgroundColor: AppColors.crimson,
                    child: const Icon(Icons.handshake_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: _pendingCount > 0,
                    label: Text('$_pendingCount'),
                    backgroundColor: AppColors.crimson,
                    child: const Icon(Icons.handshake_rounded),
                  ),
                  label: 'Network',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(Icons.person_rounded),
                  label: 'Profile',
                ),
              ],
            ),
          ),
        ),
      );
    }

    return PopScope(
      canPop: _tabHistory.length <= 1,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _popTabHistory();
      },
      child: Scaffold(
        backgroundColor: AppColors.bg(context),
        body: FocusTraversalGroup(
          policy: OrderedTraversalPolicy(),
          child: Row(
            children: [
              // 1. Clean Left Sidebar
              FocusTraversalOrder(
                order: const NumericFocusOrder(1),
                child: FocusTraversalGroup(
                  policy: WidgetOrderTraversalPolicy(),
                  child: _buildSidebar(isCompact, isAutoCompact),
                ),
              ),

              // 2. Main View
              Expanded(
                child: FocusTraversalOrder(
                  order: const NumericFocusOrder(2),
                  child: FocusTraversalGroup(
                    child: Column(
                      children: [
                        if (_hasIncompleteOnboarding)
                          _buildIncompleteOnboardingBanner(isMobile: false),
                        Expanded(
                          child: IndexedStack(
                            index: _currentIndex,
                            children: screens,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildMobileFeedAppBar() {
    final isDark = AppColors.isDark(context);

    return AppBar(
      titleSpacing: 16,
      title: Row(
        children: [
          Image.asset(
            'assets/images/logo.png',
            height: 30,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Waitaki Old Boys',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.heading(context),
                letterSpacing: -0.3,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: Icon(
            isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
          ),
          tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
          onPressed: () => ThemeService().toggleTheme(),
        ),
        _buildAccountMenuButton(showLabel: false),
      ],
    );
  }

  Widget _buildIncompleteOnboardingBanner({required bool isMobile}) {
    final banner = Container(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 16,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: AppColors.danger(context).withValues(alpha: 0.08),
        border: Border(
          bottom: BorderSide(color: AppColors.danger(context), width: 1.5),
        ),
      ),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.danger(context),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Finish setting up your profile to access the directory',
                        style: TextStyle(
                          color: AppColors.heading(context),
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                    onPressed: _resumeOnboarding,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.crimson,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Complete Setup',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ],
            )
          : Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.danger(context),
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Finish setting up your profile to access the directory',
                    style: TextStyle(
                      color: AppColors.heading(context),
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _resumeOnboarding,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.crimson,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Complete Setup',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
    );

    if (isMobile && _currentIndex != 0) {
      return SafeArea(bottom: false, child: banner);
    }
    return banner;
  }

  Widget _buildSidebar(bool isCompact, bool isAutoCompact) {
    final sidebarWidth = isCompact ? 76.0 : 260.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      width: sidebarWidth,
      decoration: BoxDecoration(
        color: AppColors.card(context),
        border: Border(
          right: BorderSide(color: AppColors.line(context), width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: AppColors.isDark(context) ? 0.2 : 0.04),
            blurRadius: 12,
            offset: const Offset(2, 0),
          ),
        ],
      ),
      child: ClipRect(
        child: OverflowBox(
          alignment: AlignmentDirectional.topStart,
          minWidth: sidebarWidth,
          maxWidth: sidebarWidth,
          child: Column(
            crossAxisAlignment:
                isCompact ? CrossAxisAlignment.center : CrossAxisAlignment.start,
            children: [
              // 1. Top Branding: "Waitaki Old Boys Network"
              _buildTopBranding(isCompact, isAutoCompact),

              Divider(height: 1, thickness: 1, color: AppColors.line(context)),
              const SizedBox(height: 12),

              // 2. Navigation Items
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    _buildNavItem(
                      index: 0,
                      title: 'Feed',
                      icon: Icons.feed_outlined,
                      activeIcon: Icons.feed_rounded,
                      isCompact: isCompact,
                    ),
                    _buildNavItem(
                      index: 1,
                      title: 'Directory',
                      icon: Icons.people_outline_rounded,
                      activeIcon: Icons.people_alt_rounded,
                      isCompact: isCompact,
                    ),
                    _buildNavItem(
                      index: 2,
                      title: 'My Network',
                      icon: Icons.handshake_outlined,
                      activeIcon: Icons.handshake_rounded,
                      badgeCount: _pendingCount,
                      isCompact: isCompact,
                    ),
                    _buildNavItem(
                      index: 3,
                      title: 'My Profile',
                      icon: Icons.person_outline_rounded,
                      activeIcon: Icons.person_rounded,
                      isCompact: isCompact,
                    ),

                    const SizedBox(height: 16),

                    // 3. Quick Action: Share Post
                    if (!isCompact)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: ElevatedButton.icon(
                          onPressed: _openCreatePost,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.navyPrimary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: const Icon(
                            Icons.add_rounded,
                            size: 19,
                            color: AppColors.goldAccent,
                          ),
                          label: const Text(
                            'Share Post',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                      )
                    else
                      Center(
                        child: Tooltip(
                          message: 'Share Post',
                          child: InkWell(
                            onTap: _openCreatePost,
                            borderRadius: BorderRadius.circular(14),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: AppColors.navyPrimary,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.navyPrimary
                                              .withValues(alpha: 0.25),
                                          blurRadius: 6,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: const Center(
                                      child: Icon(
                                        Icons.add_rounded,
                                        size: 22,
                                        color: AppColors.goldAccent,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Post',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.body(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // 3.5 Theme Toggle (Light / Dark Mode)
              _buildThemeToggle(isCompact),

              // 4. User Profile Footer
              _buildUserFooter(isCompact),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThemeToggle(bool isCompact) {
    final isDark = AppColors.isDark(context);
    if (isCompact) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Center(
          child: Tooltip(
            message: isDark ? 'Switch to light mode' : 'Switch to dark mode',
            child: IconButton(
              onPressed: () => ThemeService().toggleTheme(),
              icon: Icon(
                isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                color: AppColors.subtext(context),
                size: 21,
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => ThemeService().toggleTheme(),
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                Icon(
                  isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                  color: AppColors.subtext(context),
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    isDark ? 'Light Mode' : 'Dark Mode',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.body(context),
                    ),
                  ),
                ),
                Switch(
                  value: isDark,
                  onChanged: (_) => ThemeService().toggleTheme(),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBranding(bool isCompact, bool isAutoCompact) {
    if (isCompact) {
      return SizedBox(
        width: 76.0,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Semantics(
                button: true,
                label: 'Waitaki Old Boys Network Home',
                excludeSemantics: true,
                child: Tooltip(
                  message: 'Waitaki Old Boys Network',
                  child: InkWell(
                    onTap: () => _navigateToIndex(0),
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(
                      'assets/images/logo.png',
                      height: 46,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              if (!isAutoCompact) ...[
                const SizedBox(height: 8),
                Center(
                  child: IconButton(
                    icon: Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: AppColors.muted(context),
                    ),
                    tooltip: 'Expand sidebar',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                    onPressed: () => setState(() => _isCollapsed = false),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
      child: Row(
        children: [
          // WBHS Crest Logo Container
          Semantics(
            button: true,
            label: 'Waitaki Old Boys Network Home',
            excludeSemantics: true,
            child: InkWell(
              onTap: () => _navigateToIndex(0),
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/images/logo.png',
                height: 46,
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Brand Title: "Waitaki Old Boys Network"
          Expanded(
            child: InkWell(
              onTap: () => _navigateToIndex(0),
              borderRadius: BorderRadius.circular(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Waitaki Old Boys',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.heading(context),
                      letterSpacing: -0.3,
                      height: 1.15,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Network',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.isDark(context)
                                ? AppColors.goldAccent
                                : AppColors.goldDark,
                            letterSpacing: 0.5,
                          ),
                        ),
                        TextSpan(
                          text: ' • Est. 1883',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: AppColors.muted(context),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),

          // Collapse Toggle Button
          if (!isAutoCompact)
            IconButton(
              icon: Icon(
                Icons.chevron_left_rounded,
                size: 20,
                color: AppColors.muted(context),
              ),
              tooltip: 'Collapse sidebar',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              onPressed: () => setState(() => _isCollapsed = true),
            ),
        ],
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required String title,
    required IconData icon,
    required IconData activeIcon,
    required bool isCompact,
    int? badgeCount,
  }) {
    final isSelected = _currentIndex == index;

    if (isCompact) {
      final compactLabel = switch (title) {
        'My Network' => 'Network',
        'My Profile' => 'Profile',
        _ => title,
      };
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Tooltip(
            message: title,
            child: InkWell(
              onTap: () => _navigateToIndex(index),
              borderRadius: BorderRadius.circular(12),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 64,
                padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.brand(context).withValues(alpha: 0.12)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Badge(
                      isLabelVisible: (badgeCount ?? 0) > 0,
                      label: Text('$badgeCount'),
                      backgroundColor: AppColors.crimson,
                      child: Icon(
                        isSelected ? activeIcon : icon,
                        color: isSelected
                            ? AppColors.brand(context)
                            : AppColors.subtext(context),
                        size: 21,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      compactLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w600,
                        color: isSelected
                            ? AppColors.brand(context)
                            : AppColors.subtext(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final content = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isSelected
            ? AppColors.brand(context).withValues(alpha: 0.12)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Icon(
            isSelected ? activeIcon : icon,
            color: isSelected
                ? AppColors.brand(context)
                : AppColors.subtext(context),
            size: 21,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: isSelected
                    ? AppColors.heading(context)
                    : AppColors.body(context),
                letterSpacing: -0.2,
              ),
            ),
          ),
          if ((badgeCount ?? 0) > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.crimson,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$badgeCount',
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: InkWell(
        onTap: () => _navigateToIndex(index),
        borderRadius: BorderRadius.circular(10),
        child: content,
      ),
    );
  }

  void _handleAccountMenuAction(String val) {
    if (val == 'profile') {
      _navigateToIndex(3);
    } else if (val == 'toggle_theme') {
      ThemeService().toggleTheme();
    } else if (val == 'text_size') {
      ThemeService().cycleTextScale();
    } else if (val == 'terms') {
      TermsAndConditionsScreen.show(context);
    } else if (val == 'privacy') {
      PrivacyPolicyScreen.show(context);
    } else if (val == 'signout') {
      _confirmSignOut();
    } else if (val == 'delete_account') {
      _confirmDeleteAccount();
    }
  }

  List<PopupMenuEntry<String>> _buildAccountMenuItems(BuildContext ctx) {
    final isDark = AppColors.isDark(ctx);
    final themeService = ThemeService();
    return [
      PopupMenuItem<String>(
        value: 'profile',
        height: 38,
        child: Row(
          children: [
            Icon(
              Icons.person_outline_rounded,
              size: 17,
              color: AppColors.subtext(ctx),
            ),
            const SizedBox(width: 10),
            const Flexible(
              child: Text(
                'My Profile',
                style: TextStyle(fontSize: 13),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      PopupMenuItem<String>(
        value: 'toggle_theme',
        height: 38,
        child: Row(
          children: [
            Icon(
              isDark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
              size: 17,
              color: AppColors.subtext(ctx),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                isDark ? 'Light Mode' : 'Dark Mode',
                style: const TextStyle(fontSize: 13),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      PopupMenuItem<String>(
        value: 'text_size',
        height: 38,
        child: Row(
          children: [
            Icon(
              Icons.text_fields_rounded,
              size: 17,
              color: AppColors.subtext(ctx),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                'Text Size: ${themeService.textScaleLabel}',
                style: const TextStyle(fontSize: 13),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      PopupMenuItem<String>(
        value: 'terms',
        height: 38,
        child: Row(
          children: [
            Icon(
              Icons.gavel_rounded,
              size: 17,
              color: AppColors.subtext(ctx),
            ),
            const SizedBox(width: 10),
            const Flexible(
              child: Text(
                'Terms & Conditions',
                style: TextStyle(fontSize: 13),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      PopupMenuItem<String>(
        value: 'privacy',
        height: 38,
        child: Row(
          children: [
            Icon(
              Icons.privacy_tip_outlined,
              size: 17,
              color: AppColors.subtext(ctx),
            ),
            const SizedBox(width: 10),
            const Flexible(
              child: Text(
                'Privacy Policy',
                style: TextStyle(fontSize: 13),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      const PopupMenuDivider(height: 1),
      PopupMenuItem<String>(
        value: 'signout',
        height: 38,
        child: Row(
          children: [
            Icon(
              Icons.logout_rounded,
              size: 17,
              color: AppColors.heading(ctx),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                'Sign Out',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.heading(ctx),
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      const PopupMenuDivider(height: 1),
      PopupMenuItem<String>(
        value: 'delete_account',
        height: 38,
        child: Row(
          children: [
            Icon(
              Icons.delete_forever_rounded,
              size: 17,
              color: AppColors.danger(ctx),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                'Delete Account',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.danger(ctx),
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _buildAccountMenuButton({
    bool showLabel = false,
    bool verticalCompact = false,
    Offset offset = Offset.zero,
  }) {
    final Widget buttonChild;
    if (!showLabel) {
      buttonChild = Padding(
        padding: const EdgeInsets.all(8),
        child: Icon(
          Icons.more_vert_rounded,
          size: 20,
          color: AppColors.subtext(context),
        ),
      );
    } else if (verticalCompact) {
      buttonChild = Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.cardMuted(context),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.line(context)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.more_vert_rounded,
              size: 16,
              color: AppColors.subtext(context),
            ),
            Text(
              'Menu',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppColors.subtext(context),
              ),
            ),
          ],
        ),
      );
    } else {
      buttonChild = Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.cardMuted(context),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.line(context)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.more_vert_rounded,
              size: 16,
              color: AppColors.subtext(context),
            ),
            const SizedBox(width: 2),
            Text(
              'Menu',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.subtext(context),
              ),
            ),
          ],
        ),
      );
    }

    return Semantics(
      button: true,
      label: 'Account Menu',
      child: PopupMenuButton<String>(
        tooltip: 'Account Menu',
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: AppColors.line(context)),
        ),
        offset: offset,
        onSelected: _handleAccountMenuAction,
        itemBuilder: _buildAccountMenuItems,
        child: buttonChild,
      ),
    );
  }

  Widget _buildUserFooter(bool isCompact) {
    final profile = _currentProfile;

    return Container(
      width: isCompact ? 76.0 : double.infinity,
      padding: EdgeInsets.all(isCompact ? 10 : 12),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.line(context), width: 1),
        ),
      ),
      child: isCompact
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  button: true,
                  label: 'View ${profile?.fullName ?? 'my'} profile',
                  excludeSemantics: true,
                  child: Tooltip(
                    message: profile?.fullName ?? 'My Profile',
                    child: InkWell(
                      onTap: () => _navigateToIndex(3),
                      borderRadius: BorderRadius.circular(20),
                      child: CircleAvatar(
                        radius: 17,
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
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.brand(context),
                                ),
                              )
                            : null,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                _buildAccountMenuButton(
                  showLabel: true,
                  verticalCompact: true,
                  offset: const Offset(68, -280),
                ),
              ],
            )
          : Row(
              children: [
                Semantics(
                  button: true,
                  label: 'View ${profile?.fullName ?? 'my'} profile',
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: () => _navigateToIndex(3),
                    borderRadius: BorderRadius.circular(20),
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
                                fontSize: 12,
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
                  child: InkWell(
                    onTap: () => _navigateToIndex(3),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          profile?.fullName ?? 'Waitakian Old Boy',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.heading(context),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          profile?.gradYear != null
                              ? 'Class of ${profile!.gradYear}'
                              : 'Alumni Network',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.muted(context),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
                _buildAccountMenuButton(
                  showLabel: true,
                  offset: const Offset(0, -280),
                ),
              ],
            ),
    );
  }
}
