# Graph Report - WaitakiOldBoysNetworkFrontend  (2026-12-18)

## Corpus Check
- 169 files · ~79,894 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 56 file(s) not represented in the graph (top: .xcconfig 8, (none) 7, .xml 7)
- WARNING: 56 of 225 files seen (25%) have no supported extractor and are missing from this graph entirely. It may look complete while representing only part of the codebase.

## Summary
- 1726 nodes · 2424 edges · 87 communities (70 shown, 17 thin omitted)
- Extraction: 97% EXTRACTED · 3% INFERRED · 0% AMBIGUOUS · INFERRED: 71 edges (avg confidence: 0.9)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- Edit Profile Screen
- Feed Screen
- Supabase Backend Schema
- App Color Palette
- README and Agent Docs
- Apple Platform Runners
- Home Navigation Shell
- Onboarding Screen
- Linux Plugin Registration
- Windows Runner Headers
- Onboarding Wizard
- Post Card Widget
- Connections Screen
- Directory Screen
- Profile Screen
- Create Post Dialog
- Create Post Screen
- Profile Model
- Stock Flutter App Icons
- Onboarding Flow Screen
- Unified Auth Service
- Auth Service
- Pubspec Dependencies
- Profile Service
- Web Deploy Workflow
- Directory Numeric Filter
- Auth Gate
- Auth Screen Widgets
- Directory Service and Cache
- Auth Screen
- Member Cards
- Unified Auth Screen
- Agent Workflow Docs
- Feed Service
- Windows Flutter Window
- Feed and Directory Tests
- Comments Sheet
- OTP Verification Screen
- Theme Service
- Connection Model
- Desktop Header
- Legal and Shared Widgets
- Old Boy Card
- Win32 Window Class
- App Router
- Post Composer Helpers
- Navigation and Theme Tests
- Responsive Breakpoints
- Win32 Window Lifecycle
- Post Model
- Auth Widget Tests
- Profile and Onboarding Tests
- Win32 Geometry and Theme
- School Notice Model
- Supabase Config
- Supabase Service
- App Entry Point
- Post Comment Model
- Screen Route Navigation
- Delete Account Dialog
- Post and Profile Tests
- Config and Auth Tests
- Windows CMake Build
- Win32 Message Handling
- Network Screen Tests
- Windows Plugin Registration
- Snackbar Helper
- App Theme
- Error Formatter
- Dart Analysis Options
- Date Formatter
- Test Cache Hooks
- Responsive Layout Tests
- Android Main Activity
- Change Notifier Services
- iOS Launch Images
- iOS Launch Assets README
- Onboarding Flow State
- Edit Profile State
- School Notices Migration
- Network Crest Logo

## God Nodes (most connected - your core abstractions)
1. `_` - 31 edges
2. `Win32Window` - 27 edges
3. `public.profiles` - 26 edges
4. `Waitaki Old Boys' Network README` - 24 edges
5. `Profile` - 17 edges
6. `iOS app icon 1024x1024@1x: stock Flutter logo (1024x1024)` - 17 edges
7. `FlutterWindow` - 12 edges
8. `Waitaki Old Boys' Network App` - 12 edges
9. `dependencies` - 11 edges
10. `Numbered Supabase Migrations (01-12)` - 11 edges

## Surprising Connections (you probably didn't know these)
- `Auth & Session Gate` --references--> `AuthGate`  [EXTRACTED]
  README.md → lib/screens/auth/auth_gate.dart
- `Old Boys Directory` --references--> `DirectoryScreen`  [EXTRACTED]
  README.md → lib/screens/directory/directory_screen.dart
- `Old Boys Feed` --references--> `FeedScreen`  [EXTRACTED]
  README.md → lib/screens/feed/feed_screen.dart
- `My Network (Connections)` --references--> `ConnectionsScreen`  [EXTRACTED]
  README.md → lib/screens/network/connections_screen.dart
- `My Profile` --references--> `ProfileScreen`  [EXTRACTED]
  README.md → lib/screens/profile/profile_screen.dart

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **Supabase Member Data Protection** — readme_publishable_key, readme_secret_key, readme_row_level_security, readme_member_profiles, readme_numbered_migrations [INFERRED 0.85]
- **Canonical Triage Roles** — docs_agents_triage_labels_needs_triage, docs_agents_triage_labels_needs_info, docs_agents_triage_labels_ready_for_agent, docs_agents_triage_labels_ready_for_human, docs_agents_triage_labels_wontfix [EXTRACTED 1.00]
- **Stock Flutter logo app icons across platforms** — android_app_src_main_res_mipmap_xxxhdpi_ic_launcher, ios_runner_assets_xcassets_appicon_appiconset_icon_app_1024x1024_1x, macos_runner_assets_xcassets_appicon_appiconset_app_icon_1024, web_icons_icon_512, web_icons_icon_maskable_512, web_favicon [INFERRED 0.95]
- **iOS blank launch image set** — ios_runner_assets_xcassets_launchimage_imageset_launchimage, ios_runner_assets_xcassets_launchimage_imageset_launchimage_2x, ios_runner_assets_xcassets_launchimage_imageset_launchimage_3x [INFERRED 0.95]

## Communities (87 total, 17 thin omitted)

### Community 0 - "Edit Profile Screen"
Cohesion: 0.03
Nodes (61): _ageController, _allControllers, _bannerUrl, _bioController, build, _buildResponsiveFieldPair, _cityController, _commonIndustries (+53 more)

### Community 1 - "Feed Screen"
Cohesion: 0.04
Nodes (51): _allSuggestedCandidates, build, _buildComposerQuickActions, _buildDesktopComposerCard, _buildDesktopFooter, _buildEmptyFeedCard, _buildErrorView, _buildHeritageLinksCard (+43 more)

### Community 2 - "Supabase Backend Schema"
Cohesion: 0.06
Nodes (40): idx_connections_recipient, idx_connections_requester, idx_post_comments_post_id, idx_post_comments_user_id, idx_post_likes_post_id, idx_post_likes_user_id, idx_posts_author_id, idx_posts_created_at (+32 more)

### Community 3 - "App Color Palette"
Cohesion: 0.04
Nodes (49): AppColors, background, bg, body, border, borderDarker, brand, brandLink (+41 more)

### Community 4 - "README and Agent Docs"
Cohesion: 0.08
Nodes (46): UX Tester Dave Agent, Auditor's Report Artifact, Dave Persona (52, Non-Tech-Savvy), Dave Usability Evaluation Criteria, anonKey, SupabaseConfig, Waitaki Old Boys' Network README, Pre-imported Record Account Linking (+38 more)

### Community 5 - "Apple Platform Runners"
Cohesion: 0.05
Nodes (18): app_links, Cocoa, file_selector_macos, Flutter, FlutterMacOS, Foundation, AppDelegate, SceneDelegate (+10 more)

### Community 6 - "Home Navigation Shell"
Cohesion: 0.05
Nodes (38): _authService, build, _buildAccountMenuButton, _buildAccountMenuItems, _buildIncompleteOnboardingBanner, _buildMobileFeedAppBar, _buildNavItem, _buildSidebar (+30 more)

### Community 7 - "Onboarding Screen"
Cohesion: 0.05
Nodes (41): _avatarUrl, _bioController, build, _buildQuickYearChip, _buildStep1Heritage, _buildStep2LocationAndJob, _buildStep3StoryAndPhoto, _buildStepPill (+33 more)

### Community 8 - "Linux Plugin Registration"
Cohesion: 0.07
Nodes (23): Linux Project CMake Build, APPLY_STANDARD_SETTINGS (Linux), Linux Install Bundle, waitaki_network Linux Executable, Linux Flutter-Level CMake Build, flutter Interface Library (Linux), flutter_assemble Target (Linux), GTK 3 System Dependency (+15 more)

### Community 9 - "Windows Runner Headers"
Cohesion: 0.06
Nodes (19): canResendOtp, copyWith, email, errorMessage, isAuthenticated, isEmailMode, isLoading, isOtpSent (+11 more)

### Community 10 - "Onboarding Wizard"
Cohesion: 0.05
Nodes (37): _ageController, _authService, backButtonLabel, build, _buildFirstNameField, _buildHeader, _buildInputDecoration, _buildLastNameField (+29 more)

### Community 11 - "Post Card Widget"
Cohesion: 0.06
Nodes (34): PostComment, build, _buildCommentItem, _commentController, _commentError, _comments, _commentsCount, _confirmAndDeletePost (+26 more)

### Community 12 - "Connections Screen"
Cohesion: 0.05
Nodes (34): _acceptedConnections, appBarActions, build, _buildAvatar, _buildConnectedActions, _buildConnectionsTab, _buildMemberSummary, _buildPendingTab (+26 more)

### Community 13 - "Directory Screen"
Cohesion: 0.06
Nodes (32): appBarActions, build, _buildAgeFilterChip, _buildFilterBadge, _buildGradYearFilterChip, _buildHouseFilterChip, _buildResultsView, _clearFilters (+24 more)

### Community 14 - "Profile Screen"
Cohesion: 0.06
Nodes (33): _authService, _buildInfoRow, _buildOtherUserActionButton, _buildProfileDetailsCard, _connection, _connectionStatus, createState, currentUserIdOverride (+25 more)

### Community 15 - "Create Post Dialog"
Cohesion: 0.06
Nodes (30): build, _contentController, CreatePostDialog, _CreatePostDialogState, createState, _currentProfile, dispose, _errorMessage (+22 more)

### Community 16 - "Create Post Screen"
Cohesion: 0.06
Nodes (29): build, _contentController, CreatePostScreen, _CreatePostScreenState, createState, _currentProfile, dispose, _errorMessage (+21 more)

### Community 17 - "Profile Model"
Cohesion: 0.06
Nodes (32): age, avatarUrl, bannerUrl, bio, canShareEmail, canSharePhone, city, company (+24 more)

### Community 18 - "Stock Flutter App Icons"
Cohesion: 0.06
Nodes (32): Android launcher icon mipmap-hdpi: stock Flutter logo (72x72), Android launcher icon mipmap-mdpi: stock Flutter logo (48x48), Android launcher icon mipmap-xhdpi: stock Flutter logo (96x96), Android launcher icon mipmap-xxhdpi: stock Flutter logo (144x144), Android launcher icon mipmap-xxxhdpi: stock Flutter logo (192x192), iOS app icon 1024x1024@1x: stock Flutter logo (1024x1024), iOS app icon 20x20@1x: stock Flutter logo (20x20), iOS app icon 20x20@2x: stock Flutter logo (40x40) (+24 more)

### Community 19 - "Onboarding Flow Screen"
Cohesion: 0.06
Nodes (29): _authService, _avatarPresets, build, _buildPermissionCard, _buildStep1ProfileBasics, _buildStep2Interests, _buildStep3Permissions, _completeFlow (+21 more)

### Community 20 - "Unified Auth Service"
Cohesion: 0.06
Nodes (26): ProfileService, _authService, _checkNeedsOnboarding, _client, completeOnboarding, _countdownTimer, dispose, _formatErrorMessage (+18 more)

### Community 21 - "Auth Service"
Cohesion: 0.06
Nodes (25): AccountStatusResult, AuthService, authStateChanges, checkAccountAndOnboardingStatus, checkEmailExists, checkOnboardingCompleted, _client, currentUser (+17 more)

### Community 22 - "Pubspec Dependencies"
Cohesion: 0.06
Nodes (30): dependencies, cached_network_image, cupertino_icons, flutter, go_router, google_fonts, image_picker, intl (+22 more)

### Community 23 - "Profile Service"
Cohesion: 0.07
Nodes (26): _cachedCurrentProfile, _cacheDuration, _cachedUserId, _cacheTimestamp, _client, completeOnboarding, deleteAccount, getCurrentProfile (+18 more)

### Community 24 - "Web Deploy Workflow"
Cohesion: 0.07
Nodes (27): concurrency, cancel-in-progress, group, environment, runs-on, steps, name, url (+19 more)

### Community 25 - "Directory Numeric Filter"
Cohesion: 0.08
Nodes (25): _, build, cleared, clearLabel, createState, currentValue, DirectoryNumericFilterDialog, _DirectoryNumericFilterDialogState (+17 more)

### Community 26 - "Auth Gate"
Cohesion: 0.08
Nodes (18): AuthGate, _AuthGateState, _authSubscription, _backfillProfileIfNeeded, build, createState, _currentUserId, dispose (+10 more)

### Community 27 - "Auth Screen Widgets"
Cohesion: 0.11
Nodes (22): AuthScreen, _AuthScreenState, MagicLinkConfirmationDialog, _MagicLinkConfirmationDialogState, OtpVerificationScreen, _OtpVerificationScreenState, UnifiedAuthScreen, _UnifiedAuthScreenState (+14 more)

### Community 28 - "Directory Service and Cache"
Cohesion: 0.08
Nodes (20): _cachedConnections, _cachedUserId, _client, _connectionsCacheDuration, _connectionsTimestamp, connectionsVersion, DirectoryService, _fetchProfilesByIds (+12 more)

### Community 29 - "Auth Screen"
Cohesion: 0.08
Nodes (23): _authService, build, _buildStepRow, createState, dispose, email, _formKey, _handleForgotPassword (+15 more)

### Community 30 - "Member Cards"
Cohesion: 0.10
Nodes (17): ConnectionStatus, build, _buildActionButton, connectionStatus, isConnecting, isSelf, onConnectPressed, onTapProfile (+9 more)

### Community 31 - "Unified Auth Screen"
Cohesion: 0.09
Nodes (17): _authService, build, createState, dispose, _formKey, _handleForgotPassword, _handleMagicLink, _handlePasswordLogin (+9 more)

### Community 32 - "Agent Workflow Docs"
Cohesion: 0.16
Nodes (20): CLAUDE.md Agent Skills Config, Domain Docs Guide, Architecture Decision Records (docs/adr), /domain-modeling Skill, GLOSSARY-MAP.md (Multi-Context Index), GLOSSARY.md (Domain Vocabulary), Issue Tracker Guide (GitHub), Frontier Query (+12 more)

### Community 33 - "Feed Service"
Cohesion: 0.10
Nodes (13): addComment, _authorCache, authorCacheSize, clearCache, _client, createPost, deletePost, FeedService (+5 more)

### Community 34 - "Windows Flutter Window"
Cohesion: 0.11
Nodes (6): FlutterWindow::OnDestroy(), FlutterWindow, flutter_controller_, FlutterWindow::FlutterWindow(), project_, Win32Window::OnDestroy()

### Community 35 - "Feed and Directory Tests"
Cohesion: 0.12
Nodes (6): main, _wrapForTest, main, _wrap, main, _wrap

### Community 36 - "Comments Sheet"
Cohesion: 0.11
Nodes (15): build, _commentController, _commentError, _comments, createState, dispose, _feedService, _handleCommentDraftChanged (+7 more)

### Community 37 - "OTP Verification Screen"
Cohesion: 0.11
Nodes (16): _authService, build, _controllers, createState, _currentOtp, dispose, _focusNodes, _formatMaskedPhone (+8 more)

### Community 38 - "Theme Service"
Cohesion: 0.11
Nodes (13): cycleTextScale, _instance, isDark, loadSavedTheme, _prefsKey, setTextScale, setThemeMode, _textScaleFactor (+5 more)

### Community 39 - "Connection Model"
Cohesion: 0.11
Nodes (17): Connection, createdAt, fromJson, fromString, id, isIncomingFor, isOutgoingFor, none (+9 more)

### Community 40 - "Desktop Header"
Cohesion: 0.11
Nodes (16): _authService, build, _buildNavItem, createState, currentIndex, currentProfile, DesktopHeader, _DesktopHeaderState (+8 more)

### Community 41 - "Legal and Shared Widgets"
Cohesion: 0.13
Nodes (12): EmailConfirmationDialog, AlumniCard, OldBoyGridCard, ComposerErrorBanner, build, _buildLegalHeader, _buildSection, LegalLinksFooter (+4 more)

### Community 42 - "Old Boy Card"
Cohesion: 0.12
Nodes (16): AlumniCard, build, _buildActionButton, _buildAvatar, _buildDetails, connectionStatus, isConnecting, isIncomingRequest (+8 more)

### Community 43 - "Win32 Window Class"
Cohesion: 0.14
Nodes (6): Win32Window::GetClientArea(), Win32Window::Show(), EnableNonClientDpiScaling, WindowClassRegistrar, class_registered_, instance_

### Community 44 - "App Router"
Cohesion: 0.12
Nodes (4): AppRouter, rootNavigatorKey, _routeGuard, router

### Community 45 - "Post Composer Helpers"
Cohesion: 0.12
Nodes (14): achievementTag, build, buildFinalPostContent, confirmDiscardDraft, containsHashtag, hintTextForPreset, initialContentForPreset, message (+6 more)

### Community 46 - "Navigation and Theme Tests"
Cohesion: 0.17
Nodes (3): main, main, main

### Community 47 - "Responsive Breakpoints"
Cohesion: 0.13
Nodes (12): isDesktop, isDesktopWidth, isMobile, isMobileWidth, isTablet, isTabletWidth, layoutOf, mobileBreakpoint (+4 more)

### Community 48 - "Win32 Window Lifecycle"
Cohesion: 0.17
Nodes (7): FlutterWindow::OnCreate(), Win32Window::Destroy(), Win32Window::OnCreate(), Win32Window, child_content_, quit_on_close_, window_handle_

### Community 49 - "Post Model"
Cohesion: 0.14
Nodes (13): author, authorId, commentsCount, content, copyWith, createdAt, fromJson, id (+5 more)

### Community 50 - "Auth Widget Tests"
Cohesion: 0.15
Nodes (3): main, main, main

### Community 51 - "Profile and Onboarding Tests"
Cohesion: 0.16
Nodes (5): main, testProfile, main, main, _wrap

### Community 52 - "Win32 Geometry and Theme"
Cohesion: 0.14
Nodes (8): Scale(), Point, x, y, Size, height, width, Win32Window::Win32Window()

### Community 53 - "School Notice Model"
Cohesion: 0.15
Nodes (11): badge, defaultNotices, fromJson, id, imageUrl, publishedAt, SchoolNotice, snippet (+3 more)

### Community 54 - "Supabase Config"
Cohesion: 0.15
Nodes (11): avatarFolder, bannerFolder, _defaultPublishableKey, _defaultUrl, isWeb, postFolder, productionWebUrl, publishableKey (+3 more)

### Community 55 - "Supabase Service"
Cohesion: 0.17
Nodes (6): client, currentUser, currentUserId, initialize, isAuthenticated, SupabaseService

### Community 56 - "App Entry Point"
Cohesion: 0.20
Nodes (5): build, initialize, main, WaitakiAlumniApp, WaitakiOldBoysApp

### Community 57 - "Post Comment Model"
Cohesion: 0.18
Nodes (9): author, content, createdAt, fromJson, id, postId, toJson, userId (+1 more)

### Community 58 - "Screen Route Navigation"
Cohesion: 0.18
Nodes (10): _handleIdentifierContinue, _handleIdentifierContinue, _buildCard, _buildMobileSuggestionsStrip, _buildSuggestionItem, _navigateToAuthorProfile, _resumeOnboarding, show (+2 more)

### Community 59 - "Delete Account Dialog"
Cohesion: 0.22
Nodes (8): build, _confirmController, createState, DeleteAccountDialog, _DeleteAccountDialogState, dispose, _isConfirmed, show

### Community 60 - "Post and Profile Tests"
Cohesion: 0.22
Nodes (3): main, main, main

### Community 62 - "Windows CMake Build"
Cohesion: 0.51
Nodes (10): Windows Project CMake Build, APPLY_STANDARD_SETTINGS (Windows), Windows Install Bundle, waitaki_network Windows Executable, Windows Flutter-Level CMake Build, flutter Interface Library (Windows), flutter_assemble Target (Windows), flutter_wrapper_app Static Library (+2 more)

### Community 64 - "Network Screen Tests"
Cohesion: 0.22
Nodes (7): arthurProfile, grantProfile, hamishProfile, main, tamaProfile, wiremuUid, _wrap

### Community 66 - "Snackbar Helper"
Cohesion: 0.29
Nodes (5): _show, showError, showInfo, showSuccess, SnackbarHelper

### Community 67 - "App Theme"
Cohesion: 0.29
Nodes (4): AppTheme, _buildTextTheme, fontFamily, fontFamilyFallback

### Community 68 - "Error Formatter"
Cohesion: 0.29
Nodes (6): ErrorFormatter, friendlyMessage, _isNetworkError, networkUnavailableMessage, permissionDeniedMessage, sessionExpiredMessage

### Community 69 - "Dart Analysis Options"
Cohesion: 0.33
Nodes (5): analyzer, exclude, include, linter, rules

### Community 70 - "Date Formatter"
Cohesion: 0.33
Nodes (4): DateFormatter, formatGradYear, shortGradYear, timeAgo

### Community 71 - "Test Cache Hooks"
Cohesion: 0.40
Nodes (4): setCachedConnectionsForTest, setCachedAuthorForTest, setCachedProfileForTest, resetForTest

### Community 75 - "iOS Launch Images"
Cohesion: 0.67
Nodes (3): iOS launch image LaunchImage.png: blank 1x1 transparent placeholder, iOS launch image LaunchImage@2x.png: blank 1x1 transparent placeholder, iOS launch image LaunchImage@3x.png: blank 1x1 transparent placeholder

## Knowledge Gaps
- **1014 isolated node(s):** `AppColors`, `navyPrimary`, `navyDark`, `navyLight`, `navyMuted` (+1009 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1228 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **17 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Waitaki Old Boys' Network App` connect `README and Agent Docs` to `Linux Plugin Registration`, `Windows CMake Build`?**
  _High betweenness centrality (0.084) - this node is a cross-community bridge._
- **What connects `AppColors`, `navyPrimary`, `navyDark` to the rest of the system?**
  _1014 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Edit Profile Screen` be split into smaller, more focused modules?**
  _Cohesion score 0.03125 - nodes in this community are weakly interconnected._
- **Why does `Numbered Supabase Migrations (01-12)` connect `README and Agent Docs` to `Supabase Backend Schema`?**
  _High betweenness centrality (0.053) - this node is a cross-community bridge._
- **Should `Feed Screen` be split into smaller, more focused modules?**
  _Cohesion score 0.03508771929824561 - nodes in this community are weakly interconnected._
- **Why does `waitaki_network Linux Executable` connect `Linux Plugin Registration` to `README and Agent Docs`?**
  _High betweenness centrality (0.045) - this node is a cross-community bridge._
- **Should `Supabase Backend Schema` be split into smaller, more focused modules?**
  _Cohesion score 0.06464646464646465 - nodes in this community are weakly interconnected._